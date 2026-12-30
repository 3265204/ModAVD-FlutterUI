# ModAVD FlutterUI

[简体中文](README.md) | **English**

A standalone Flutter desktop frontend (Windows, Linux and a local Apple Silicon preview) for [ModAVD](https://github.com/ModAVD/ModAVD). It contains no Go backend code and communicates exclusively with an upstream [ModAVDManager](https://github.com/ModAVD/ModAVDManager) installation over the standardized local HTTP API v1 (`GET /api/info` `api_version: 1`).

## How it connects (Standardized HTTP API v1)

This frontend follows the upstream `ModAVDManager` [third-party front-end contract](https://github.com/ModAVD/ModAVDManager/blob/main/internal/ui/API.en.md#connecting-a-third-party-front-end):

1. **Launch & discovery**: Supports `--root <ModAVD-dir>`, automatic detection when placed inside a ModAVD root or `<root>/ui/flutter/`, and scanning `ui-*.json` state files (`%LOCALAPPDATA%\ModAVD` on Windows; `$XDG_CACHE_HOME/ModAVD` or `~/.cache/ModAVD` on Linux, `~/Library/Application Support/ModAVD` on macOS) for one-click connection to running managers. When the target root is not yet running, it launches `<manager> --root <dir> --no-window`.
2. **Contract verification**: Calls `GET /api/info` to verify `api_version == 1` and root ownership, sends `Cookie: modavd_ui_<port>=<token>` and `Origin: http://127.0.0.1:<port>`, and validates local loopback listener ownership.
3. **Automatic reconnect**: The event stream stays open while the window is hidden. If the stream drops or a request returns 401 or 403, the client scans `ui-*.json` again for the same installation without retrying writes. If the manager has stopped, select **Start and connect** at any time.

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

The Linux build requires an empty output directory to keep older managers out of the bundle. Use `OUT_DIR="$(mktemp -d)" ./build.sh` for a fresh directory on subsequent builds. The script leaves existing files intact.

Inside the extracted Linux bundle, run `./install-desktop.sh` to install a desktop launcher (`./install-desktop.sh --uninstall` to remove it).

## License

Licensed under [Apache-2.0](LICENSE). See [NOTICE](NOTICE) for third-party notices.
