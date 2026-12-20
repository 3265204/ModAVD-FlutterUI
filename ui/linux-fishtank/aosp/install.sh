#!/usr/bin/env bash
# Package an installed AOSP player alongside the manager or the standalone SDK.
set -euo pipefail
here=$(cd -- "$(dirname -- "$0")" && pwd)
src=$(realpath "${1:?expected the installed AOSP fishtank directory}")
dest=${2:?expected a destination directory}
for file in fishtank lib/ca-bundle.pem lib64/libandroid-emu-protos.so \
    lib64/qt/lib/libQt6WidgetsAndroidEmu.so.6 lib64/qt/plugins/platforms/libqxcbAndroidEmu.so; do
    [[ -f "$src/$file" ]] || { echo "Missing $src/$file" >&2; exit 1; }
done
mkdir -p "$dest/fonts"
cp -a "$src"/{lib,lib64} "$dest/"
install -m 644 "$here/fonts.conf" "$here"/../{NOTICE,LICENSE.Apache-2.0} "$dest/"
install -m 644 "$here"/../../flutter/assets/fonts/{GoogleSans.ttf,googlesans-OFL.txt} "$dest/fonts/"
font=NotoSansCJK-Regular.ttc
license=NotoSansCJK-LICENSE.txt
if [[ -f "$src/fonts/$font" && -f "$src/fonts/$license" ]]; then
    install -m 644 "$src/fonts/$font" "$src/fonts/$license" "$dest/fonts/"
elif [[ -f "/usr/share/fonts/noto-cjk/$font" && -f /usr/share/licenses/noto-fonts-cjk/LICENSE ]]; then
    install -m 644 "/usr/share/fonts/noto-cjk/$font" "$dest/fonts/"
    install -m 644 /usr/share/licenses/noto-fonts-cjk/LICENSE "$dest/fonts/$license"
else
    echo 'Using system fonts for CJK text' >&2
fi
install -m 755 "$src/fishtank" "$dest/fishtank"
