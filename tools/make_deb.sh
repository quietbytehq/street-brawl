#!/bin/bash
# Build build/street-brawl_<version>_amd64.deb from the Linux export.
# Usage: tools/make_deb.sh <version>   (needs build/linux/street-brawl.x86_64)
set -euo pipefail
cd "$(dirname "$0")/.."
VER="${1:-0.0.0}"
DEBVER="${VER//-/\~}"           # 1.0.0-dev -> 1.0.0~dev (sorts before the release)
R=build/deb
rm -rf "$R"
mkdir -p "$R/DEBIAN" "$R/opt/street-brawl" "$R/usr/bin" "$R/usr/share/applications" "$R/usr/share/icons/hicolor/256x256/apps"
cp build/linux/street-brawl.x86_64 "$R/opt/street-brawl/street-brawl"
chmod 755 "$R/opt/street-brawl/street-brawl"
ln -s /opt/street-brawl/street-brawl "$R/usr/bin/street-brawl"
cp art/ui/icon_256.png "$R/usr/share/icons/hicolor/256x256/apps/street-brawl.png"
cat > "$R/usr/share/applications/street-brawl.desktop" <<DESK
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
cat > "$R/DEBIAN/control" <<CTRL
Package: street-brawl
Version: ${DEBVER}
Section: games
Priority: optional
Architecture: amd64
Depends: libc6, libgl1, libasound2 | libasound2t64, libpulse0, libx11-6, libxcursor1, libxinerama1, libxrandr2, libxi6
Maintainer: Quiet Byte <quietbyte.2026@gmail.com>
Homepage: https://github.com/quietbytehq/street-brawl
Description: Arcade beat-'em-up for 1 or 2 players
 Side-scrolling brawler: three heroes, twelve stages, a train fight,
 an elevator fight and a car bonus round, solo or same-screen co-op.
CTRL
dpkg-deb --root-owner-group --build "$R" "build/street-brawl_${DEBVER}_amd64.deb"
echo "built build/street-brawl_${DEBVER}_amd64.deb"
