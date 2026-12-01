#!/bin/sh
# Render the same playable-camera walk at a Git revision and in the working tree.
# Usage: sh tools/arena/compare_sector.sh <baseline commit>
# Requires Godot 4.7, ffmpeg (libx264) and rsvg-convert.
set -eu
test "$#" = 1 || { echo "Usage: $0 <baseline commit>" >&2; exit 2; }
root=$(git -C "$(dirname "$0")" rev-parse --show-toplevel)
cd "$root"
base=$(git rev-parse --verify "$1^{commit}")
engine=${GODOT_BIN:-/Applications/Godot.app/Contents/MacOS/Godot}
if ! test -x "$engine"; then engine=$(command -v godot); fi
mkdir -p .local build
work=$(mktemp -d "$root/.local/sector-render.XXXXXX")
mkdir -p "$work/baseline" "$work/before" "$work/after" "$work/tmp"
export TMPDIR="$work/tmp"
git archive --output="$work/base.tar" "$base"
tar -xf "$work/base.tar" -C "$work/baseline"
rm "$work/base.tar"
for pass in before after; do
	project="$root"
	if test "$pass" = before; then project="$work/baseline"; fi
	"$engine" --headless --path "$project" --import --log-file "$work/$pass-import.log" > "$work/$pass-import.console" 2>&1
	"$engine" --path "$project" --disable-render-loop --resolution 1120x700 --fixed-fps 30 --audio-driver Dummy \
		--script "$root/tools/arena/capture_sector.gd" --log-file "$work/$pass.log" -- "$work/$pass" "$root/tools/arena/sector_bolt.bin"
done
cmp "$work/before/trace.csv" "$work/after/trace.csv"

# Reconstruct the same ambience and original cues for both silent frame sequences.
ffmpeg -v error -y -stream_loop -1 -i art/sound/storm.wav -i art/sound/warning.wav -i art/sound/thunder.wav \
	-filter_complex '[0:a]volume=-7dB,atrim=duration=10[w];[1:a]volume=-7dB,adelay=3800[m];[2:a]volume=-2dB,adelay=5100[t];[w][m][t]amix=inputs=3:duration=first:normalize=0,afade=t=in:d=0.25,afade=t=out:st=9.6:d=0.4,alimiter=limit=0.9:latency=1[a]' \
	-map '[a]' -ac 2 -ar 48000 -c:a aac -b:a 160k -t 10 "$work/audio.m4a"

cat > "$work/labels.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="2240" height="746">
  <rect width="2240" height="46" fill="#171715"/>
  <g font-family="Helvetica Neue, Helvetica, sans-serif" font-weight="500" font-size="23" fill="#ece9e1">
    <text x="21" y="31">Before</text><text x="1141" y="31">After</text>
  </g>
  <path d="M1120 0V746" stroke="#302e29" stroke-width="2"/>
</svg>
SVG
rsvg-convert -o "$work/labels.png" "$work/labels.svg"
grade='scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p'
encode() {
	ffmpeg -v error -y "$@" -frames:v 300 -t 10 -c:v libx264 -crf 16 -preset fast \
		-color_range tv -color_primaries bt709 -color_trc bt709 -colorspace bt709 \
		-c:a copy -movflags +faststart "$work/$output_name"
}
for pass in before after; do
	output_name=arena-walk.mp4
	if test "$pass" = before; then output_name=arena-walk-before.mp4; fi
	encode -framerate 30 -i "$work/$pass/walk-%03d.jpg" -i "$work/audio.m4a" -map 0:v -map 1:a -vf "$grade,setsar=1"
done
output_name=arena-walk-comparison.mp4
encode -framerate 30 -i "$work/before/walk-%03d.jpg" -framerate 30 -i "$work/after/walk-%03d.jpg" \
	-i "$work/labels.png" -i "$work/audio.m4a" -filter_complex "[0:v]${grade}[l];[1:v]${grade}[r];[l][r]hstack,pad=2240:746:0:46[frames];[frames][2:v]overlay=0:0,setsar=1[v]" -map '[v]' -map 3:a
mv "$work"/arena-walk*.mp4 build/
echo "Clips in $root/build; frame sequences and camera traces in $work"
