#!/usr/bin/env bash
# Build the standalone Linux x64 FlutterUI desktop client.
set -euo pipefail
cd -- "$(dirname -- "$0")"
out=${OUT_DIR:-out/flutter-linux-x64}
mkdir -p -- "$out"

# A pre-split bundle can contain a manager that the client would auto-start.
# Leave existing files (including dotfiles and broken symlinks) untouched.
require_empty_output() {
    local first
    if ! first=$(cd -- "$out" && find . -mindepth 1 -print -quit) || [[ -n $first ]]; then
        echo "Cannot build into '$out'. Choose a new or empty OUT_DIR for the standalone client." >&2
        exit 1
    fi
}
require_empty_output

(
    cd ui/flutter
    flutter pub get --enforce-lockfile
    flutter build linux --release --no-pub
)

require_empty_output
cp -a -- ui/flutter/build/linux/x64/release/bundle/. "$out/"
install -m 755 -- scripts/install-desktop.sh "$out/install-desktop.sh"
cp -- LICENSE NOTICE "$out/"
echo "FlutterUI Linux standalone bundle: $out (requires an upstream ModAVDManager installation)."
