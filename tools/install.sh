#!/usr/bin/env bash
# Install the local release and its own MIME association. GIO only matches
# the exact launcher header. The desktop entry takes no external arguments.
set -euo pipefail
cd "$(dirname -- "$0")/.."
target="$HOME/Documents/Whiteout"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
mkdir -p "$target" "$data/applications" "$data/mime/packages"
test -x build/Whiteout
tempfile=$(mktemp "$target/.install.XXXXXXXX")
trap 'if [[ -e "$tempfile" ]]; then unlink -- "$tempfile"; fi' EXIT
install -m 755 build/Whiteout "$tempfile"
mv -T -- "$tempfile" "$target/Whiteout.x86_64"
install -m 755 tools/desktop/Whiteout "$target/Whiteout"
install -m 644 docs/controls.md "$target/README.md"
install -m 644 LICENSE THIRD_PARTY.txt art/mark.svg art/*-license.txt "$target/"
install -m 644 tools/desktop/whiteout-launcher.xml "$data/mime/packages/"
cat > "$data/applications/whiteout.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Whiteout
GenericName=Alpine parkour game
Comment=Run with the pack and escape the avalanche
Exec="$target/Whiteout"
TryExec=$target/Whiteout
Icon=$target/mark.svg
Terminal=false
MimeType=application/x-whiteout-launcher;
Categories=Game;ActionGame;
StartupNotify=false
EOF
update-mime-database "$data/mime"
update-desktop-database "$data/applications"
if command -v desktop-file-validate >/dev/null; then
  desktop-file-validate "$data/applications/whiteout.desktop"
fi
gio mime application/x-whiteout-launcher
printf 'Installed %s/Whiteout\n' "$target"
