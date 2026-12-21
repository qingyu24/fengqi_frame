"""Run WindFarm regression groups in a disposable copy of the working tree."""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
GROUPS = json.loads(Path(__file__).with_name("checks.json").read_text())
SMOKE = ["test", "storytest", "sticktest", "walk22"]
GODOT = (os.getenv("GODOT") or shutil.which("godot") or shutil.which("godot4")
         or "/Applications/Godot.app/Contents/MacOS/Godot")


def run(folder, args, expected):
    result = subprocess.run(
        [GODOT, "--headless", "--path", str(folder), "--log-file", str(folder / ".qa.log"), *args],
        cwd=folder, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, errors="replace", timeout=240)
    output = result.stdout
    found = Counter(re.findall(r"^([A-Z0-9_]+_OK)\b", output, re.M))
    missing = Counter(expected) - found
    if result.returncode or missing or re.search(r"(?:SCRIPT ERROR|ERROR|WARNING):", output):
        print(output[-6000:], file=sys.stderr)
        raise SystemExit(f"检查失败 {args}，退出码 {result.returncode}，缺少 {dict(missing)}")
    return sum(found.values())


def main():
    names = sys.argv[1:] or SMOKE
    if names == ["--all"]:
        names = list(GROUPS)
    if names == ["--list"]:
        print(" ".join(GROUPS))
        return
    if any(name not in GROUPS for name in names):
        raise SystemExit("请用 --list 查看可用测试组")
    with tempfile.TemporaryDirectory(prefix="windfarm-qa-") as temp:
        folder = Path(temp)
        saves = folder / "qa_saves"
        saves.mkdir()
        (saves / ".gdignore").touch()
        for asset in ROOT.iterdir():
            if not asset.is_file() or asset.is_symlink():
                continue
            if asset.suffix == ".gd":
                code = asset.read_text(encoding="utf-8").replace("user://", "res://qa_saves/")
                (folder / asset.name).write_text(code, encoding="utf-8")
            elif asset.suffix in {".uid", ".tscn", ".gdshader", ".gdshaderinc", ".png",
                                 ".svg", ".ttf", ".import"} or asset.name == "project.godot":
                shutil.copy2(asset, folder / asset.name)
        run(folder, ["--import"], [])
        total = 0
        for name in names:
            flags = [] if name in ("test", "storytest") else ["--storytest"]
            flags.append("--" + name)
            count = run(folder, ["--fixed-fps", "30", "--quit-after", "5200", "--", *flags], GROUPS[name])
            print(name, count, flush=True)
            total += count
        print(f"通过 {len(names)} 组，{total} 个成功标记")


if __name__ == "__main__":
    main()
