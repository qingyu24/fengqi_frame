import Foundation
setbuf(stdout,nil)
import Dispatch
import ImageIO
import CoreGraphics
import UniformTypeIdentifiers

func synthetic(_ type: UTType, _ angle: Int, width: Int = 3100, height: Int = 1700) -> Data? {
    let context = CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(red:1,green:0,blue:0,alpha:1)
    context.fill(CGRect(x:0,y:0,width:width,height:height))
    context.setFillColor(red:0,green:0,blue:1,alpha:1)
    context.fill(CGRect(x:width/2,y:0,width:width/2,height:height))
    context.setFillColor(red:0,green:1,blue:0,alpha:1)
    context.fill(CGRect(x:0,y:0,width:width/2,height:height/2))
    context.setFillColor(red:1,green:1,blue:0,alpha:1)
    context.fill(CGRect(x:width/2,y:0,width:width/2,height:height/2))
    let data = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(data,type.identifier as CFString,1,nil) else{return nil}
    let opts=[kCGImagePropertyOrientation:angle,kCGImagePropertyGPSDictionary:[kCGImagePropertyGPSLatitude:31.15,kCGImagePropertyGPSLatitudeRef:"N"]] as CFDictionary
    CGImageDestinationAddImage(dest,context.makeImage()!,opts)
    guard CGImageDestinationFinalize(dest) else{return nil}
    return data as Data
}
var example=Data()
for type in [UTType.jpeg,.heic,.png] {
    for angle in 1...8 {
        guard let src=synthetic(type,angle) else{print("NO ENCODER",type); continue}
        let inputs=CGImageSourceCreateWithData(src as CFData,nil)!
        let props=CGImageSourceCopyPropertiesAtIndex(inputs,0,nil)! as NSDictionary
        let coded=(props[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1
        let jpeg=WindFarmPhotoJPEG.make(from:src)!
        let result=CGImageSourceCreateWithData(jpeg as CFData,nil)!
        let attrs=CGImageSourceCopyPropertiesAtIndex(result,0,nil)! as NSDictionary
        let image=CGImageSourceCreateImageAtIndex(result,0,nil)!
        print(type.identifier,"requested",angle,"coded",coded,"out",image.width,image.height,"bytes",jpeg.count)
        precondition(max(image.width,image.height)<=1600)
        precondition((image.width<image.height)==(coded>=5))
        precondition(attrs[kCGImagePropertyGPSDictionary]==nil)
        precondition(((attrs[kCGImagePropertyOrientation] as? NSNumber)?.intValue ?? 1)==1)
        let ctx = CGContext(data:nil,width:8,height:8,bitsPerComponent:8,bytesPerRow:32,space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)!
        ctx.draw(image,in:CGRect(x:0,y:0,width:8,height:8))
        let ptr=ctx.data!.bindMemory(to:UInt8.self,capacity:256)
        let expected=["","RBGY","BRYG","YGBR","GYRB","RGBY","GRYB","YBGR","BYRG"]
        var corners=""
        for y in [2,6] {
            for x in [2,6] {
                let offset=y*32+x*4
                let r=ptr[offset]>150, g=ptr[offset+1]>150, b=ptr[offset+2]>150
                corners += r && g ? "Y" : r ? "R" : g ? "G" : b ? "B" : "?"
            }
        }
        precondition(corners==expected[coded], "Incorrect corners: \(corners)")
        precondition(CGImageSourceGetType(result) as String?=="public.jpeg")
        example=jpeg
    }
}
precondition(WindFarmPhotoJPEG.make(from:Data([2,3,4,5]))==nil)
let small=WindFarmPhotoJPEG.make(from: synthetic(.jpeg,1,width:303,height:225)!)!
let smallSrc=CGImageSourceCreateWithData(small as CFData,nil)!
precondition(CGImageSourceCreateImageAtIndex(smallSrc,0,nil)!.width==303)
print("PASS rotation scaling privacy format and invalid data")
let base=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at:base) }
try FileManager.default.createDirectory(at:base,withIntermediateDirectories:true)
let req=base.appendingPathComponent("windfarm_pick.request")
func submit(_ s:String) {
    try! Data(s.utf8).write(to:req, options:.atomic)
}
let event=DispatchSemaphore(value:0)
var buffer:[String?]=[]
let lock=NSLock()
func check(_ expected:String?) {
    let ok=event.wait(timeout:.now()+3)
    if ok != .success {fatalError("missing event for \(String(describing: expected))")}
    lock.lock()
    let read=buffer.removeFirst()
    lock.unlock()
    precondition(read==expected)
}
let box=WindFarmPhotoMailbox(directory:base) { id in
    lock.lock()
    buffer.append(id)
    lock.unlock()
    event.signal()
}
submit("777")
box.start()
Thread.sleep(forTimeInterval:0.2)
precondition(!FileManager.default.fileExists(atPath:req.path))
submit("../abc")
Thread.sleep(forTimeInterval:0.08)
submit("12345678")
check("12345678")
box.finish("12345678",jpeg:example)
check(nil)
let result=base.appendingPathComponent("windfarm_pick.12345678.jpg")
let actual=try Data(contentsOf:result)
precondition(actual==example)
precondition(!FileManager.default.fileExists(atPath:req.path))
let vals=try result.resourceValues(forKeys:[.isExcludedFromBackupKey])
precondition(vals.isExcludedFromBackup == true)
try FileManager.default.removeItem(at:result)
submit("101")
check("101")
box.finish("101",jpeg:nil)
check(nil)
precondition(FileManager.default.fileExists(atPath:base.appendingPathComponent("windfarm_pick.101.cancel").path))
submit("102")
check("102")
try FileManager.default.removeItem(at:req)
check(nil)
box.finish("102",jpeg:example)
submit("103")
check("103")
submit("104")
check("104")
box.finish("103",jpeg:example)
box.finish("104",jpeg:example)
check(nil)
precondition(!FileManager.default.fileExists(atPath:base.appendingPathComponent("windfarm_pick.103.jpg").path))
precondition(FileManager.default.fileExists(atPath:base.appendingPathComponent("windfarm_pick.104.jpg").path))
box.stop()
check(nil)
precondition(!FileManager.default.fileExists(atPath:base.appendingPathComponent("windfarm_pick.104.jpg").path))
print("PASS idle stale malformed JPEG cancellation withdrawal supersession cleanup")
