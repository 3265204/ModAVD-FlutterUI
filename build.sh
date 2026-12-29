#!/usr/bin/env bash
# Copyright 2026 3265204
# Build Linux x64 entry points separately. Only the desktop GUI needs GTK.
set -euo pipefail
cd -- "$(dirname -- "$0")"
out=${OUT_DIR:-out/linux-x64}
if [[ ${1:-all} == flutter ]]; then
    out=${OUT_DIR:-out/flutter-linux-x64}
fi
mkdir -p "$out"

build_cli() {
    # A split Linux build can pair this frontend with the matching Manager
    # checkout. Keep the embedded CLI as the standalone build default.
    if [[ -n ${MODAVD_MANAGER_SOURCE:-} ]]; then
        local target
        target="$(realpath "$out")/modavd"
        (cd -- "$MODAVD_MANAGER_SOURCE" && CGO_ENABLED=0 go build -trimpath -buildvcs=false -o "$target" .)
        return
    fi
    CGO_ENABLED=0 go build -trimpath -buildvcs=false -o "$out/modavd" .
}

build_gui() {
    pkg-config --exists gtk+-3.0 webkit2gtk-4.1 || {
        echo 'Desktop GUI requires pkg-config, GTK 3 and WebKitGTK 4.1 development files.' >&2
        exit 1
    }
    CGO_ENABLED=1 go build -trimpath -buildvcs=false -tags gtk3 -o "$out/modavd-gui" ./cmd/modavd-gui
}

build_flutter() {
    (
        cd ui/flutter
        flutter pub get --enforce-lockfile
        flutter build linux --release --no-pub
    )
    build_cli
    CGO_ENABLED=0 go build -trimpath -tags modavd_flutter -o "$out/modavd-gui" ./cmd/modavd-gui
    mkdir -p "$out/ui/flutter" "$out/sdk"
    cp -a ui/flutter/build/linux/x64/release/bundle/. "$out/ui/flutter/"
    install -m 755 scripts/install-desktop.sh "$out/install-desktop.sh"
    cp LICENSE NOTICE "$out/"
}

case "${1:-all}" in
    flutter) build_flutter ;;
    all) build_cli; build_gui ;;
    cli) build_cli ;;
    gui) build_gui ;;
    browser) CGO_ENABLED=0 go build -trimpath -buildvcs=false -o "$out/modavd-gui-browser" ./cmd/modavd-gui ;;
    *) echo "Usage: $0 [all|cli|gui|browser|flutter]" >&2; exit 2 ;;
esac
