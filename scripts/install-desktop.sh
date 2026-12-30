#!/usr/bin/env bash
# Install a per-user launcher for this extracted Linux FlutterUI bundle.
set -euo pipefail
unset CDPATH
cd -P -- "$(dirname -- "$0")"
id=com.modavd.modavd_fluent
apps=${XDG_DATA_HOME:-"$HOME/.local/share"}/applications
entry=$apps/$id.desktop
icon=$PWD/ui/flutter/data/flutter_assets/assets/modavd-icon-256.png
marker=X-ModAVD-FlutterUI=true

if [[ $# -gt 1 || ( $# -eq 1 && $1 != --uninstall ) ]]; then
    echo 'Usage: ./install-desktop.sh [--uninstall]' >&2
    exit 2
fi
if [[ $apps != /* || $PWD == *[[:cntrl:]]* || $PWD == *=* ]]; then
    echo 'Use an absolute data directory and a bundle path without control characters or "=".' >&2
    exit 1
fi
if [[ -e $entry || -L $entry ]]; then
    if [[ -L $entry || ! -f $entry ]] || ! grep -Fxq "$marker" "$entry"; then
        echo "Refusing to replace an unrelated launcher: $entry" >&2
        exit 1
    fi
fi

# Escape the desktop entry string and the quoted Exec argument separately.
icon_value=${icon//\\/\\\\}
if [[ ${1:-} == --uninstall ]]; then
    if [[ -f $entry ]] && grep -Fxq "Icon=$icon_value" "$entry"; then
        rm -- "$entry"
        echo "Removed $entry"
    fi
    exit 0
fi
if [[ ! -x ./modavd-flutterui || ! -r $icon ]]; then
    echo 'Run the installer from a complete ModAVD FlutterUI bundle.' >&2
    exit 1
fi
# GIO checks the executable before expanding %% in arguments.
# Use env so even paths containing a literal percent sign can launch.
exe=$(printf '%s' "$PWD/modavd-flutterui" | sed 's/["$`\\]/\\&/g; s/\\/\\\\/g; s/%/%%/g')
mkdir -p -- "$apps"
tmp=$(mktemp "$apps/.$id.XXXXXXXX")
trap 'if [[ -f $tmp ]]; then rm -- "$tmp"; fi' EXIT
cat >"$tmp" <<DESKTOP
[Desktop Entry]
Type=Application
Name=ModAVD FlutterUI
Exec=env "$exe"
Icon=$icon_value
Terminal=false
Categories=Utility;
StartupWMClass=$id
$marker
DESKTOP
chmod 644 "$tmp"
mv -T -- "$tmp" "$entry"
echo "Installed $entry"
