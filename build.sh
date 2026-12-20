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
    CGO_ENABLED=0 go build -trimpath -o "$out/modavd" .
}

build_gui() {
    pkg-config --exists gtk+-3.0 webkit2gtk-4.1 || {
        echo 'Desktop GUI requires pkg-config, GTK 3 and WebKitGTK 4.1 development files.' >&2
        exit 1
    }
    CGO_ENABLED=1 go build -trimpath -tags gtk3 -o "$out/modavd-gui" ./cmd/modavd-gui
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
    if [[ -n ${MODAVD_FISHTANK_DIR:-} ]]; then
        bash ui/linux-fishtank/aosp/install.sh "$MODAVD_FISHTANK_DIR" "$out/ui/fishtank"
    fi
    install -m 755 scripts/install-desktop.sh "$out/install-desktop.sh"
    cp LICENSE NOTICE "$out/"
}

build_fishtank() {
    local dir=${OUT_DIR:-out/linux-fishtank}
    cmake -S ui/linux-fishtank -B "$dir" -G Ninja \
        -DSDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}" -DCMAKE_BUILD_TYPE=Release
    cmake --build "$dir" --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-3}"
    ctest --test-dir "$dir" --output-on-failure
}

case "${1:-all}" in
    fishtank) build_fishtank ;;
    flutter) build_flutter ;;
    all) build_cli; build_gui ;;
    cli) build_cli ;;
    gui) build_gui ;;
    browser) CGO_ENABLED=0 go build -trimpath -o "$out/modavd-gui-browser" ./cmd/modavd-gui ;;
    *) echo "Usage: $0 [all|cli|gui|browser|flutter|fishtank]" >&2; exit 2 ;;
esac
