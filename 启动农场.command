#!/bin/zsh
set -e
cd "$(dirname "$0")"
godot=/Applications/Godot.app/Contents/MacOS/Godot
if [[ ! -f .godot/uid_cache.bin || ! -d .godot/imported ]]; then
  "$godot" --headless --import --path "$PWD"
fi
exec "$godot" --path "$PWD"
