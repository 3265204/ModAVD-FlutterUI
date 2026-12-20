#!/usr/bin/env bash
set -euo pipefail
umask 077
cd -- "$(dirname -- "$0")"
source ./env.sh
mkdir -p "$TMPDIR" "$ANDROID_USER_HOME"
exec 9>run.lock
flock -n 9 || { echo 'ModAVD AOSP 已运行'; exit 1; }
if ss -H -ltn | awk '{print $4}' | grep -E ':(28800|28801|28802|28850)$'; then
    echo 'ModAVD AOSP 端口被占用'; exit 1
fi
printf 'avd.ini.encoding=UTF-8\npath=%s/mas_0.avd\ntarget=android-37.0\n' "$ANDROID_AVD_HOME" >avd/mas_0.ini
export HOME="$ANDROID_SDK_HOME"
if [[ -n "${DISPLAY:-}" ]]; then
    notify-send -a ModAVD -t 4500 'ModAVD AOSP' '正在启动 Android 17，进入窗口后按 F10 改键' 2>/dev/null || :
fi
"$adb" -P 28850 start-server 9>&-
cleanup() {
    if [[ -n "${engine:-}" ]] && kill -0 "$engine" 2>/dev/null; then
        timeout 4 "$adb" -P 28850 -s emulator-28800 emu kill >/dev/null 2>&1 || kill -TERM "$engine" 2>/dev/null || :
        wait "$engine" || :
    fi
    "$adb" -P 28850 kill-server || :
}
trap cleanup EXIT
trap 'exit 130' INT TERM
"$root/sdk/emulator/emulator" -avd mas_0 -no-window -no-snapshot -no-metrics -no-boot-anim -no-audio -gpu host \
    -ports 28800,28801 -grpc 28802 -grpc-use-token -feature -QuickbootFileBacked -feature -WiFiPacketStream \
    -feature -BluetoothEmulation -feature -Uwb >engine.log 2>&1 9>&- &
engine=$!
for (( i=0; i<160; i++ )); do
    kill -0 "$engine" 2>/dev/null || { echo "启动失败，详见 $root/engine.log"; exit 1; }
    boot=$(timeout 3 "$adb" -P 28850 -s emulator-28800 shell getprop sys.boot_completed 2>/dev/null || :)
    [[ "$boot" = 1 ]] && break
    sleep 1
done
[[ "$boot" = 1 ]] || { echo 'AOSP 启动超时'; exit 1; }
if [[ ! -e home/.initialized ]]; then
    device shell am start -W -a android.settings.SETTINGS
    touch home/.initialized
fi
if [[ "${1:-}" != "--wayland" && -n "${DISPLAY:-}" && -x "$root/fishtank/fishtank" ]]; then
    export MODAVD_INSTANCE_INDEX=0 MODAVD_WINDOW_CONSOLE=28800
    export MODAVD_FISHTANK_ROOT="$root" FONTCONFIG_FILE="$root/fishtank/fonts.conf"
    export QT_QPA_PLATFORM=xcb LC_ALL=zh_CN.UTF-8
    export LD_LIBRARY_PATH="$root/fishtank/lib64:$root/fishtank/lib64/qt/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    window=./fishtank/fishtank
    if [[ "${1:-}" = "--original" && -x ./fishtank/fishtank.original ]]; then
        window=./fishtank/fishtank.original
    fi
    MODAVD_THEME="${MODAVD_THEME:-dark}" "$window" -fishtank 28800 -no-metrics -no-snapshot -no-audio >window.log 2>&1 9>&-
    exit
fi
if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then export QT_QPA_PLATFORM=wayland; fi
LC_ALL=zh_CN.UTF-8 LD_LIBRARY_PATH="$root/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}" \
    ./modavd-fishtank --root "$root" --instance 0 --editor-cli "$root/modavd"
