#!/usr/bin/env bash
# Import only the shared UI files from an upstream ModAVD 0.53.0 patch checkout.
set -euo pipefail
base=$(realpath "$1/patches/qemu/0.53.0")
dest=$(realpath -m "$2")
src=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$dest/android"
tmp=$(mktemp -d)
trap 'rm -r -- "$tmp"' EXIT
cd "$tmp"
git init -q
for patch in "$base"/*.patch; do
    grep -qE '^diff --git .*/(lean-title-bar|lean-window-frame|modavd-keymap-(capture|editor|save)|app-tabs/)' "$patch" || continue
    git apply --whitespace=nowarn --include='*/lean-title-bar.*' --include='*/lean-title-bar-logic.*' \
        --include='*/lean-window-frame.*' --include='*/modavd-keymap-editor.*' \
        --include='*/modavd-keymap-capture.*' --include='*/modavd-keymap-save.h' \
        --include='*/app-tabs/*' "$patch"
done
mod=android/android-ui/modules
qt=$mod/aemu-ui-qt/src/android/skin/qt
mkdir -p port/android/skin/qt
cp "$qt"/* port/android/skin/qt/
cp "$mod"/aemu-ui-window/{src,include}/android/lean-* port/android/
cp -r android/android-ui/apps/fishtank/app-tabs port/
git apply --directory=port --whitespace=nowarn "$src/port.patch"
cp -r port/{android,app-tabs} "$dest/"
cp "$src"/../{attach.cpp,mapped-display.h,profile-store.cpp,keymap-style.h} "$dest/"
cp "$src"/../../{modavd-keymap.cpp,modavd-keymap.h,input.h,focus.h} "$dest/"
