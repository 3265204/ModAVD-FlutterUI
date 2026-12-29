#!/usr/bin/env bash
# Build the standalone Linux x64 FlutterUI desktop client.
set -euo pipefail
cd -- "$(dirname -- "$0")"
out=${OUT_DIR:-out/flutter-linux-x64}
mkdir -p "$out"

(
    cd ui/flutter
    flutter pub get --enforce-lockfile
    flutter build linux --release --no-pub
)

cp -a ui/flutter/build/linux/x64/release/bundle/. "$out/"
install -m 755 scripts/install-desktop.sh "$out/install-desktop.sh"
cp LICENSE NOTICE "$out/"
echo "FlutterUI Linux standalone bundle: $out (requires an upstream ModAVDManager installation)."
