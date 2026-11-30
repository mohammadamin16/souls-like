#!/bin/zsh
set -eu
cd -- "${0:A:h}"
mkdir -p .local/logs .local/tmp
export TMPDIR="$PWD/.local/tmp"
engine="${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine="$(command -v godot)"; fi
"$engine" --headless --path "$PWD" --log-file "$PWD/.local/logs/import.log" --import
exec "$engine" --path "$PWD" --log-file "$PWD/.local/logs/play.log"
