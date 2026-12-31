# ModAVD FlutterUI

[简体中文](README.md) | **English**

A standalone Flutter desktop frontend (Windows, Linux and a local Apple Silicon preview) for [ModAVD](https://github.com/ModAVD/ModAVD). It contains no Go backend code and communicates exclusively with an upstream [ModAVDManager](https://github.com/ModAVD/ModAVDManager) installation over the standardized local HTTP API v1 (`GET /api/info` `api_version: 1`).

## How it connects (Standardized HTTP API v1)

This frontend follows the upstream `ModAVDManager` [third-party front-end contract](https://github.com/ModAVD/ModAVDManager/blob/main/internal/ui/API.en.md#connecting-a-third-party-front-end):

1. **Launch & discovery**: Supports `--root <ModAVD-dir>`, automatic detection when placed inside a ModAVD root or `<root>/ui/flutter/`, and scanning `ui-*.json` state files (`%LOCALAPPDATA%\ModAVD` on Windows; `$XDG_CACHE_HOME/ModAVD` or `~/.cache/ModAVD` on Linux, `~/Library/Application Support/ModAVD` on macOS) for one-click connection to running managers. When the target root is not yet running, it launches `<manager> --root <dir> --no-window`.
2. **Contract verification**: Calls `GET /api/info` to verify `api_version == 1` and root ownership, sends `Cookie: modavd_ui_<port>=<token>` and `Origin: http://127.0.0.1:<port>`, and validates local loopback listener ownership.
3. **Automatic reconnect**: When the SSE stream drops, returns 401/403, or the upstream manager restarts on a new port/token after an update, the client automatically re-scans `ui-*.json` and reconnects seamlessly.

## Custom display size

If the connected manager reports `custom_resolution: true` in `GET /api/info`, choose **Custom** under Resolution in the creation form or the instance’s advanced settings. Older managers still offer the 720p and 1080p presets.

Enter the landscape canvas, for example 1600×900. Width and height must both be even numbers between 160 and 4096 inclusive, with width at least height. Use Orientation for portrait. The size takes effect at the next cold boot. Editing just DPI or orientation preserves the dimensions. To return to a preset, select 720p or 1080p and save.

## Single CCD affinity

A compatible Next manager on Windows x64 or Linux x64 returns `ccd_affinity` and the host’s shared L3 groups in the instance configuration. Open Configuration → Performance → Advanced settings, or Performance in the Classic UI. Choose the default policy, off, balanced, or a specific group. Manual and balanced modes affect only vCPU threads, using WHPX on Windows and KVM on Linux. Group IDs are local to each host. Check the CPU ranges after moving an instance. Shut down and start the instance when switching to or from the default. While running, use Refresh in Advanced settings to check the actual group and worker count.

The control stays hidden with older managers that omit this field. If a saved choice is unavailable on a new host, select the default policy.

## Build & Test

Use the Flutter version pinned in [scripts/flutter-sdk.env](scripts/flutter-sdk.env).

### macOS

See the [local Apple Silicon preview](docs/macos-flutter.en.md). Connect a separate Manager to control Next instances, add Android games and export Maa connections. PlayCover detection identifies games. Sessions and local saves remain in the original app.

### Windows

```powershell
Push-Location ui/flutter
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=4
Pop-Location

.\build-flutterui.ps1
```

### Linux

Requires `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`, `liblzma-dev`:

```bash
cd ui/flutter
flutter config --no-analytics --enable-linux-desktop
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=4
cd ../..

./build.sh
```

Inside the extracted Linux bundle, run `./install-desktop.sh` to install a desktop launcher (`./install-desktop.sh --uninstall` to remove it).

## License

Licensed under [Apache-2.0](LICENSE). See [NOTICE](NOTICE) for third-party notices.
