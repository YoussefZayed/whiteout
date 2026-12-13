#!/usr/bin/env bash
# Exercise both lines, checkpoint recovery, momentum and endless play.
# Compare each active campaign trial with holding sprint alone.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="${GODOT:-godot}"
rate="${1:-60}"
"$engine" --headless --import >/dev/null
for stage in {0..5}; do
  if ! checks=$("$engine" --headless -- check "$stage" "$rate" 2>&1); then
    printf '%s\n' "$checks" >&2
    exit 1
  fi
  printf '%s\n' "$checks"
  grep -Eq '^CHECKS [0-9]+ PASS' <<<"$checks"
  if grep -Eq 'ERROR|CHECK FAILED' <<<"$checks"; then exit 1; fi
  if ((stage == 5)); then continue; fi
  results=$("$engine" --headless -- trial "$stage" "$rate" 2>&1)
  printf '%s\n' "$results"
  grep -q 'END true won' <<<"$results"
  grep -q 'END false lost' <<<"$results"
  if grep -Eq 'ERROR|BAD CHECKPOINT' <<<"$results"; then exit 1; fi
done
"$engine" --headless --script tools/footing.gd
"$engine" --headless --script tools/pacing.gd
"$engine" --headless --script tools/prologue_checks.gd -- prologue title
systems=$("$engine" --headless -- huntcheck 0 "$rate" systems 2>&1)
printf '%s\n' "$systems"
grep -Eq '^PACK CHECKS [0-9]+ passed  0 failed' <<<"$systems"
if grep -q 'ERROR' <<<"$systems"; then exit 1; fi
for district in {0..2}; do
  ghost=$("$engine" --headless -- huntcheck "$district" "$rate" ghostcheck 2>&1)
  printf '%s\n' "$ghost"
  grep -Eq '^GHOST CHECKS [0-9]+ passed  0 failed' <<<"$ghost"
  if grep -q 'ERROR' <<<"$ghost"; then exit 1; fi
  for order in main reverse roofs; do
    log=$("$engine" --headless -- huntcheck "$district" "$rate" "$order" 2>&1)
    printf '%s\n' "$log"
    grep -q "^HUNT END stage=$district won " <<<"$log"
    if [[ "$order" == roofs ]]; then grep -Eq ' gaps=[1-9]' <<<"$log"; fi
    if [[ "$district" == 1 && "$order" == main ]]; then grep -Eq ' pulls=[1-9]' <<<"$log"; fi
    if grep -q 'ERROR' <<<"$log"; then exit 1; fi
  done
done
