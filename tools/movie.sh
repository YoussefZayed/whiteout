#!/usr/bin/env bash
# Capture with Godot and add chapter marks from the exact cut frames.
set -euo pipefail
cd "$(dirname -- "$0")/.."
mkdir -p build
stem=${1:-"$PWD/build/gameplay"}
output=${2:-"$PWD/build/Gameplay.mp4"}
engine=${GODOT:-godot}
if [[ -z ${1:-} ]]; then
  "$engine" --windowed --resolution 1920x1080 --disable-vsync \
    --fixed-fps 60 --write-movie "$stem.avi" -- reel | tee "$stem.log"
fi
test -s "$stem.avi"
grep -q '^HOME pass won rescued=3' "$stem.log"
grep -q '^HOME roofs .*gaps=2' "$stem.log"
grep -q '^HOME mantle .*climbs=1' "$stem.log"
grep -q '^HOME seam .*walls=1' "$stem.log"
grep -q '^HOME harbor .*pulls=1' "$stem.log"
grep -q '^HOME keep won rescued=5' "$stem.log"
grep -q '^INTRO Avalanche at ' "$stem.log"
grep -q '^READY Avalanche at ' "$stem.log"
grep -q '^OUT 5 .*steps=8$' "$stem.log"
grep -q '^OUT 4 .*crown=0 ' "$stem.log"
if grep -Eq 'ERROR|^contact |^OUT .* lost ' "$stem.log"; then exit 1; fi
frames=$(awk '/^DURATION /{print $2-1}' "$stem.log")
test "$frames" -gt 0
mapfile -t cuts < <(awk '/^INTRO Avalanche at|^DISTRICT (pass|roofs|mantle|harbor|keep) at|^CUT [0-4] at/{print $4-1} /^BRIEF Sky Steps at/{print $5-1}' "$stem.log")
test "${#cuts[@]}" -eq 12
marks=(0 "${cuts[@]}" "$frames")
titles=("Whiteout" "Avalanche Chase" "First Light" "The Narrows" "Split Sky" "Borealis" "Heart of Winter" "Lantern Pass" "Roof gaps" "Climbing and wall runs" "Glass Harbor" "The Sky Keep" "Free run – Sky Steps")
{
  printf ';FFMETADATA1\ntitle=Whiteout – Run with the Pack\n'
  printf 'comment=In-game footage using scripted controls. Includes a full rescue and highlights from the other routes.\n'
  for i in "${!titles[@]}"; do
    printf '[CHAPTER]\nTIMEBASE=1/60\nSTART=%d\nEND=%d\ntitle=%s\n' \
      "${marks[i]}" "${marks[i+1]}" "${titles[i]}"
  done
} > "$stem.meta"
vidend=$(awk -v n="$frames" 'BEGIN { printf "%.6f", n/60-.7 }')
audend=$(awk -v n="$frames" 'BEGIN { printf "%.6f", n/60-1.2 }')
length=$(awk -v n="$frames" 'BEGIN { printf "%.6f", n/60 }')
quality=(-preset fast -crf 17)
if [[ ${MOVIE_PROFILE:-master} == "share" ]]; then
  quality=(-preset medium -crf 21 -maxrate 16M -bufsize 32M)
fi
ffmpeg -nostdin -loglevel error -stats -y -i "$stem.avi" -f ffmetadata -i "$stem.meta" \
  -map 0:v:0 -map 0:a:0 -map_metadata 1 -map_chapters 1 -t "$length" \
  -vf "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,fade=t=in:d=0.25,fade=t=out:st=$vidend:d=0.7" \
  -color_primaries bt709 -colorspace bt709 -color_trc bt709 \
  -c:v libx264 "${quality[@]}" -threads "${MOVIE_THREADS:-12}" -g 120 \
  -af "volume=-0.5dB,afade=t=in:d=0.25,afade=t=out:st=$audend:d=1.2" \
  -c:a aac -b:a 224k -movflags +faststart "$output"
ffmpeg -v error -xerror -nostdin -i "$output" -map 0:v:0 -map 0:a:0 -f null -
ffprobe -v error -show_entries chapter=start_time:chapter_tags=title -of compact "$output"
if [[ -n ${MOVIE_INTRO:-} ]]; then
  start=$(awk '/^INTRO Avalanche at /{printf "%.7f",($4-1)/60}' "$stem.log")
  # The final call to _process has already drawn the starting controls.
  seconds=$(awk '/^INTRO Avalanche at /{f=$4} /^READY Avalanche at /{printf "%.7f",($4-f-1)/60}' "$stem.log")
  fade=$(awk -v n="$seconds" 'BEGIN { printf "%.7f", n-.35 }')
  ffmpeg -v error -nostdin -y -ss "$start" -i "$stem.avi" -t "$seconds" \
    -vf "scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p,fade=t=out:st=$fade:d=0.35" \
    -color_primaries bt709 -colorspace bt709 -color_trc bt709 \
    -c:v libx264 -preset medium -crf 18 -threads "${MOVIE_THREADS:-12}" -g 120 \
    -af "volume=-0.5dB,afade=t=out:st=13.3:d=0.45" -c:a aac -b:a 224k \
    -metadata title="Whiteout – Avalanche Chase" -movflags +faststart "$MOVIE_INTRO"
  ffmpeg -v error -xerror -nostdin -i "$MOVIE_INTRO" -map 0:v:0 -map 0:a:0 -f null -
fi
