#!/bin/bash
# Build build/StreetBrawl-<version>-x86_64.AppImage from the Linux export.
# Usage: tools/make_appimage.sh <version>   (needs build/linux/street-brawl.x86_64 and appimagetool)
set -euo pipefail
cd "$(dirname "$0")/.."
VER="${1:-dev}"
APPDIR=build/AppDir
rm -rf "$APPDIR"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/share/applications" "$APPDIR/usr/share/icons/hicolor/256x256/apps"
cp build/linux/street-brawl.x86_64 "$APPDIR/usr/bin/street-brawl"
chmod +x "$APPDIR/usr/bin/street-brawl"
cp art/ui/icon_256.png "$APPDIR/usr/share/icons/hicolor/256x256/apps/street-brawl.png"
cp art/ui/icon_256.png "$APPDIR/street-brawl.png"
cat > "$APPDIR/street-brawl.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=Street Brawl
Comment=Arcade beat-'em-up for 1 or 2 players
Exec=street-brawl
Icon=street-brawl
Terminal=false
Categories=Game;ArcadeGame;
StartupWMClass=Street Brawl
DESK
cp "$APPDIR/street-brawl.desktop" "$APPDIR/usr/share/applications/"
cat > "$APPDIR/AppRun" <<'RUN'
#!/bin/sh
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/street-brawl" "$@"
RUN
chmod +x "$APPDIR/AppRun"
TOOL="${APPIMAGETOOL:-appimagetool}"
ARCH=x86_64 "$TOOL" --no-appstream "$APPDIR" "build/StreetBrawl-${VER}-x86_64.AppImage"
echo "built build/StreetBrawl-${VER}-x86_64.AppImage"
