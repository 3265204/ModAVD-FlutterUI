#!/usr/bin/env bash
# Build the standalone Linux x64 FlutterUI desktop client.
set -euo pipefail
cd -- "$(dirname -- "$0")"
out=${OUT_DIR:-out/flutter-linux-x64}
mkdir -p "$out/ui/flutter"

(
    cd ui/flutter
    flutter pub get --enforce-lockfile
    if [[ -n "${FLUTTERUI_VERSION:-}" ]]; then
        flutter build linux --release --no-pub "--dart-define=FLUTTERUI_VERSION=${FLUTTERUI_VERSION}"
    else
        flutter build linux --release --no-pub
    fi
)

cp -a ui/flutter/build/linux/x64/release/bundle/. "$out/ui/flutter/"
cat >"$out/modavd-flutterui" <<'LAUNCHER'
#!/usr/bin/env bash
set -euo pipefail
dir=$(cd -P -- "$(dirname -- "$0")" && pwd)
exec "$dir/ui/flutter/modavd_fluent" "$@"
LAUNCHER
chmod 755 "$out/modavd-flutterui"
install -m 755 scripts/install-desktop.sh "$out/install-desktop.sh"
cp LICENSE NOTICE "$out/"
echo "FlutterUI Linux standalone bundle: $out (launch via ./modavd-flutterui)."
