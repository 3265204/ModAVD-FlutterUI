root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
export ANDROID_HOME="$root/sdk" ANDROID_SDK_ROOT="$root/sdk" ANDROID_AVD_HOME="$root/avd"
export ANDROID_SDK_HOME="$root/home" ANDROID_USER_HOME="$root/home/.android" ANDROID_EMULATOR_HOME="$root/home/.android"
export ANDROID_ADB_SERVER_PORT=28850 TMPDIR="$root/tmp"
unset ADB_SERVER_SOCKET ANDROID_ADB_SERVER_ADDRESS ANDROID_SERIAL
adb="$root/sdk/platform-tools/adb"
device() { "$adb" -P 28850 -s emulator-28800 "$@"; }
