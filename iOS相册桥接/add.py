#!/usr/bin/env python3
"""Wire the private PHPicker bridge into an exported Godot Apple Xcode project."""
from pathlib import Path
import argparse
import re
import os
import tempfile


def replace_section(text, tag, new):
    lo, hi = f"// BEGIN WINDFARM {tag}", f"// END WINDFARM {tag}"
    if text.count(lo) != text.count(hi) or text.count(lo) > 1:
        raise SystemExit(f"Invalid existing {tag} marker pair")
    block = f"{lo}\n{new.rstrip()}\n{hi}"
    if lo not in text:
        return text.rstrip() + "\n\n" + block + "\n"
    before, old = text.split(lo)
    if hi not in old:
        raise SystemExit(f"Out-of-order marker {tag}")
    return before + block + old.split(hi, 1)[1]


def hooks(text):
    for method, function in (("initialize", "start"), ("deinitialize", "stop")):
        symbol = f"windfarm_photo_{function}"
        call = f"\n\t{symbol}(); // WINDFARM PHPicker"
        text = text.replace(call, "")
        entry = rf"\bvoid\s+godot_apple_embedded_plugins_{method}\s*\(\s*(?:void)?\s*\)\s*\{{"
        found = list(re.finditer(entry, text))
        if len(found) != 1:
            raise SystemExit(f"Missing or ambiguous Godot plugin {method} entry point")
        end = found[0].end()
        text = text[:end] + call + text[end:]
    marker = "// BEGIN WINDFARM PHOTO DECLARATIONS"
    if marker not in text:
        first = re.search(r"\bvoid\s+godot_apple_embedded_plugins_initialize\s*\(", text)
        if not first:
            raise SystemExit("No Godot plugin entry point")
        section = replace_section("", "PHOTO DECLARATIONS",
             'extern "C" void windfarm_photo_start();\nextern "C" void windfarm_photo_stop();')
        text = text[:first.start()] + section.lstrip() + "\n" + text[first.start():]
    return text


def write_atomically(path, value):
    if path.read_text() == value:
        return
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", dir=path.parent,
                                     prefix=".windfarm.", delete=False) as temp:
        temp.write(value)
    result = Path(temp.name)
    try:
        result.chmod(path.stat().st_mode & 0o777)
        os.replace(result, path)
    finally:
        result.unlink(missing_ok=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("export", type=Path, help="Folder containing the exported .xcodeproj")
    root = parser.parse_args().export.resolve(strict=True)
    projects = list(root.glob("*.xcodeproj"))
    if len(projects) != 1:
        raise SystemExit("Expected one .xcodeproj in the export folder")
    code = root / projects[0].stem
    cpp, swift = code / "dummy.cpp", code / "dummy.swift"
    for path in (cpp, swift):
        if not path.is_file() or path.is_symlink() or code.is_symlink():
            raise SystemExit(f"Missing or unsupported Godot file {path}")
    pbx = (projects[0] / "project.pbxproj").read_text()
    if not all(f"{p.name} in Sources" in pbx for p in (cpp, swift)):
        raise SystemExit("Both Godot dummy files must be compiled by the Xcode target")
    source = Path(__file__).with_name("Bridge.swift").read_text()
    src_swift = replace_section(swift.read_text(), "PHOTO BRIDGE", source)
    src_cpp = hooks(cpp.read_text())
    write_atomically(swift, src_swift)
    write_atomically(cpp, src_cpp)
    print(f"PHPicker ready in {code}. Existing build, signing and privacy settings preserved.")


if __name__ == "__main__":
    main()
