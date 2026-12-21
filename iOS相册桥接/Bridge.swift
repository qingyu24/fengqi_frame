// The bridge watches only the Godot sandbox. No PHPhotoLibrary access,
// asset enumeration, authorization request, or networking is required.
import Foundation
import Dispatch
import Darwin
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

@available(iOS 14.0, macOS 11.0, *)
enum WindFarmPhotoJPEG {
    static let maxSide = 1600

    // ImageIO subsamples large HEIC/JPEG assets before rasterizing. Redrawing
    // in sRGB also flattens alpha and discards all source metadata, including GPS.
    static func make(from bytes: Data) -> Data? {
        autoreleasepool {
            let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
            guard !bytes.isEmpty,
                  let source = CGImageSourceCreateWithData(bytes as CFData, sourceOptions),
                  CGImageSourceGetCount(source) > 0 else { return nil }
            let options = [
                kCGImageSourceThumbnailMaxPixelSize: maxSide,
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: false,
                kCGImageSourceShouldCacheImmediately: true
            ] as CFDictionary
            let primary = CGImageSourceGetPrimaryImageIndex(source)
            guard primary < CGImageSourceGetCount(source),
                  let thumb = CGImageSourceCreateThumbnailAtIndex(source, primary, options),
                  thumb.width > 0, thumb.height > 0,
                  max(thumb.width, thumb.height) <= maxSide,
                  let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
            // Normalize all eight EXIF orientations ourselves. ImageIO does
            // not consistently honor PNG eXIf orientation on thumbnail decode.
            let meta = CGImageSourceCopyPropertiesAtIndex(source, primary, nil) as NSDictionary?
            let direction = (meta?[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1
            let quarterTurn = (5...8).contains(direction)
            let width = quarterTurn ? thumb.height : thumb.width
            let height = quarterTurn ? thumb.width : thumb.height
            guard let context = CGContext(data: nil, width: width, height: height,
                        bitsPerComponent: 8, bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
            context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: width, height: height))
            let w = CGFloat(thumb.width), h = CGFloat(thumb.height)
            let transform: CGAffineTransform
            switch direction {
            case 2: transform = .init(a: -1, b: 0, c: 0, d: 1, tx: w, ty: 0)
            case 3: transform = .init(a: -1, b: 0, c: 0, d: -1, tx: w, ty: h)
            case 4: transform = .init(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: h)
            case 5: transform = .init(a: 0, b: -1, c: -1, d: 0, tx: h, ty: w)
            case 6: transform = .init(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: w)
            case 7: transform = .init(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0)
            case 8: transform = .init(a: 0, b: 1, c: -1, d: 0, tx: h, ty: 0)
            default: transform = .identity
            }
            context.concatenate(transform)
            context.draw(thumb, in: CGRect(x: 0, y: 0, width: w, height: h))
            let output = NSMutableData()
            guard let image = context.makeImage(),
                  let destination = CGImageDestinationCreateWithData(
                    output, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
            let encoding = [kCGImageDestinationLossyCompressionQuality: 0.87] as CFDictionary
            CGImageDestinationAddImage(destination, image, encoding)
            guard CGImageDestinationFinalize(destination), output.length > 0 else { return nil }
            return output as Data
        }
    }
}

// All filesystem state is private to a serial queue. A directory change wakes
// the source, including when Godot publishes a request by renaming a temp file.
// No repeating timer, frame callback, or photo-library observer is involved.
final class WindFarmPhotoMailbox: @unchecked Sendable {
    private let queue = DispatchQueue(label: "studio.windfarm.photo.mailbox", qos: .userInitiated)
    private let directory: URL
    private let changed: (String?) -> Void
    private var source: DispatchSourceFileSystemObject?
    private var active: String?
    private var receipt: String?
    private var started = false

    private var request: URL { directory.appendingPathComponent("windfarm_pick.request") }
    private var marker: URL { directory.appendingPathComponent(".windfarm_pick.receipt") }
    private var staging: URL { directory.appendingPathComponent(".windfarm_pick.staging") }

    init(directory: URL, changed: @escaping (String?) -> Void) {
        self.directory = directory
        self.changed = changed
    }

    private func result(_ id: String, _ suffix: String) -> URL {
        directory.appendingPathComponent("windfarm_pick.\(id).\(suffix)")
    }

    // Restrict filenames to short ASCII-decimal tokens, even with a malformed
    // or partially written Godot request. Refuse symlinks and special files.
    private func token(_ url: URL) -> String? {
        let descriptor = open(url.path, O_RDONLY | O_NOFOLLOW | O_NONBLOCK | O_CLOEXEC)
        guard descriptor >= 0 else { return nil }
        defer { close(descriptor) }
        var info = stat()
        guard fstat(descriptor, &info) == 0,
              (info.st_mode & S_IFMT) == S_IFREG,
              info.st_size > 0, info.st_size <= 64 else { return nil }
        var data = [UInt8](repeating: 0, count: Int(info.st_size))
        let count = data.withUnsafeMutableBytes { read(descriptor, $0.baseAddress, $0.count) }
        guard count == data.count, data.allSatisfy({ (48...57).contains($0) }) else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    private func discard(_ id: String) {
        try? FileManager.default.removeItem(at: result(id, "jpg"))
        try? FileManager.default.removeItem(at: result(id, "cancel"))
        try? FileManager.default.removeItem(at: marker)
        receipt = nil
    }

    func start() {
        queue.async { [self] in
            guard !started else { return }
            started = true
            // A game process never reopens a picker requested by a prior run.
            // Clean up only the single response tracked by our own receipt.
            if let stale = token(marker) { discard(stale) }
            try? FileManager.default.removeItem(at: staging)
            try? FileManager.default.removeItem(at: request)
            arm()
        }
    }

    private func arm() {
        guard started, source == nil else { return }
        let descriptor = open(directory.path, O_EVTONLY | O_CLOEXEC)
        guard descriptor >= 0 else { return }
        let watch = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor, eventMask: [.write, .rename, .delete], queue: queue)
        watch.setEventHandler { [weak self] in self?.inspect() }
        watch.setCancelHandler { close(descriptor) }
        source = watch
        watch.activate()
        inspect()
    }

    func resume() {
        queue.async { [self] in
            guard started else { return }
            arm()
            inspect()
        }
    }

    private func inspect() {
        guard started else { return }
        if let id = receipt, !FileManager.default.fileExists(atPath: result(id, "jpg").path),
           !FileManager.default.fileExists(atPath: result(id, "cancel").path) {
            try? FileManager.default.removeItem(at: marker)
            receipt = nil
        }
        let next = token(request)
        if next == nil && FileManager.default.fileExists(atPath: request.path) {
            // One coalesced follow-up for a non-atomic create followed by write.
            // Invalid bytes never cause a presentation or a repeating retry.
            queue.asyncAfter(deadline: .now() + .milliseconds(45)) { [weak self] in
                guard let self = self, self.started else { return }
                self.update(self.token(self.request))
            }
            return
        }
        update(next)
    }

    private func update(_ next: String?) {
        guard next != active else { return }
        active = next
        if let id = receipt, next != nil { discard(id) }
        changed(next)
    }

    private func publish(_ data: Data, to destination: URL) throws {
        var url = staging
        defer { try? FileManager.default.removeItem(at: url) }
        #if os(iOS)
        try data.write(to: url, options: [.atomic, .completeFileProtection])
        #else
        try data.write(to: url, options: .atomic)
        #endif
        var properties = URLResourceValues()
        properties.isExcludedFromBackup = true
        try url.setResourceValues(properties)
        guard rename(url.path, destination.path) == 0 else {
            throw CocoaError(.fileWriteUnknown)
        }
    }

    func finish(_ id: String, jpeg: Data?) {
        queue.async { [self] in
            guard started, active == id, token(request) == id else { return }
            // Record the token before publishing, so a process kill between
            // publish and consumption leaves no untracked temporary photo.
            do {
                try publish(Data(id.utf8), to: marker)
                receipt = id
                if let image = jpeg, !image.isEmpty {
                    try publish(image, to: result(id, "jpg"))
                } else {
                    try publish(Data(), to: result(id, "cancel"))
                }
            } catch {
                // Even a failed backup-exclusion or JPEG write reports cancel.
                try? Data().write(to: result(id, "cancel"), options: .atomic)
            }
            if token(request) == id {
                try? FileManager.default.removeItem(at: request)
            }
            active = nil
            changed(nil)
            // A single expiry protects against a UI being closed mid-import.
            queue.asyncAfter(deadline: .now() + 600) { [weak self] in
                if let self = self, self.receipt == id { self.discard(id) }
            }
        }
    }

    func stop() {
        queue.async { [self] in
            guard started else { return }
            started = false
            source?.cancel()
            source = nil
            if let id = receipt { discard(id) }
            if let id = active, token(request) == id {
                try? FileManager.default.removeItem(at: request)
            }
            active = nil
            changed(nil)
        }
    }
}

#if os(iOS)
import UIKit
import PhotosUI

@available(iOS 14.0, *)
@MainActor
private final class WindFarmPhotoPicker: NSObject, PHPickerViewControllerDelegate,
                                         UIAdaptivePresentationControllerDelegate {
    static let shared = WindFarmPhotoPicker()
    private var mailbox: WindFarmPhotoMailbox?
    private var pending: String?
    private var picker: PHPickerViewController?
    private var transfer: Progress?
    private var dismissing = false
    private var converting = false
    private let decoder = DispatchQueue(label: "studio.windfarm.photo.resize", qos: .userInitiated)

    func start() {
        guard mailbox == nil,
              let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let box = WindFarmPhotoMailbox(directory: docs) { [weak self] id in
            DispatchQueue.main.async { self?.accept(id) }
        }
        mailbox = box
        NotificationCenter.default.addObserver(self, selector: #selector(activeAgain),
            name: UIApplication.didBecomeActiveNotification, object: nil)
        box.start()
    }

    func stop() {
        NotificationCenter.default.removeObserver(self)
        mailbox?.stop()
        mailbox = nil
        accept(nil)
    }

    @objc private func activeAgain() {
        mailbox?.resume()
        presentIfReady()
    }

    private func accept(_ id: String?) {
        guard pending != id else { return }
        pending = id
        transfer?.cancel()
        transfer = nil
        converting = false
        if let old = picker {
            picker = nil
            dismissing = true
            old.dismiss(animated: true) { [weak self] in
                self?.dismissing = false
                self?.presentIfReady()
            }
        } else {
            presentIfReady()
        }
    }

    private func presentIfReady() {
        guard let id = pending, picker == nil, !dismissing, !converting,
              UIApplication.shared.applicationState == .active else { return }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }.flatMap { $0.windows }
        guard let window = windows.first(where: { $0.isKeyWindow }) ??
                windows.first(where: { !$0.isHidden && $0.windowLevel == .normal }),
              var controller = window.rootViewController else {
            mailbox?.finish(id, jpeg: nil)
            return
        }
        while let child = controller.presentedViewController, !child.isBeingDismissed {
            controller = child
        }
        guard controller.viewIfLoaded?.window != nil, !controller.isBeingDismissed,
              controller.presentedViewController == nil else {
            mailbox?.finish(id, jpeg: nil)
            return
        }
        var configuration = PHPickerConfiguration()
        configuration.selectionLimit = 1
        configuration.filter = .images
        configuration.preferredAssetRepresentationMode = .current
        let dialog = PHPickerViewController(configuration: configuration)
        dialog.delegate = self
        dialog.modalPresentationStyle = .formSheet
        dialog.presentationController?.delegate = self
        picker = dialog
        controller.present(dialog, animated: true)
        // No hanging request if a racing transition rejects presentation.
        if dialog.presentingViewController == nil {
            picker = nil
            mailbox?.finish(id, jpeg: nil)
        }
    }

    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) {
        guard let dialog = picker, presentationController.presentedViewController === dialog,
              let id = pending else { return }
        picker = nil
        converting = true
        mailbox?.finish(id, jpeg: nil)
    }

    func picker(_ dialog: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        guard dialog === picker, let id = pending, let box = mailbox else { return }
        picker = nil
        dismissing = true
        converting = true
        dialog.dismiss(animated: true) { [weak self] in
            self?.dismissing = false
            self?.presentIfReady()
        }
        guard let provider = results.first?.itemProvider,
              let type = provider.registeredTypeIdentifiers.first(where: {
                  UTType($0)?.conforms(to: .image) == true
              }) else {
            box.finish(id, jpeg: nil)
            return
        }
        let work = decoder
        transfer = provider.loadFileRepresentation(forTypeIdentifier: type) { file, _ in
            // Provider URLs expire when this callback returns. Retain the file
            // by mapping its bytes here, then decode on a dedicated worker.
            guard let file = file, let bytes = try? Data(contentsOf: file, options: .alwaysMapped) else {
                box.finish(id, jpeg: nil)
                return
            }
            work.async {
                box.finish(id, jpeg: WindFarmPhotoJPEG.make(from: bytes))
            }
        }
    }
}
#endif

@_cdecl("windfarm_photo_start")
public func windfarm_photo_start() {
    #if os(iOS)
    if #available(iOS 14.0, *) {
        DispatchQueue.main.async { WindFarmPhotoPicker.shared.start() }
    }
    #endif
}

@_cdecl("windfarm_photo_stop")
public func windfarm_photo_stop() {
    #if os(iOS)
    if #available(iOS 14.0, *) {
        DispatchQueue.main.async { WindFarmPhotoPicker.shared.stop() }
    }
    #endif
}
