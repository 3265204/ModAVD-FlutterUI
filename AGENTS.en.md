# ModAVD-FlutterUI Maintenance Rules

[简体中文](AGENTS.md) | **English**

<!-- AGENTS.md and AGENTS.en.md mirror each other section by section: update both in the same PR. -->

This repository is the standalone Flutter desktop frontend (Windows, Linux and a local Apple Silicon preview) for ModAVD. It contains no Go backend code; all backend operations communicate with an upstream [ModAVDManager](https://github.com/ModAVD/ModAVDManager) over the standardized local HTTP API v1 (`GET /api/info` `api_version == 1`).

## Layout

- `ui/flutter/`: Flutter desktop app source (Dart + Windows/Linux/macOS native runners) and tests. See `ui/flutter/AGENTS.md` for frontend conventions.
- `build-flutterui.ps1`: Standalone Windows x64 build script (outputs `out\flutterui\`).
- `scripts/macos/build.py` builds the local Apple Silicon preview. See the [macOS guide](docs/macos-flutter.en.md).
- `build.sh`: Standalone Linux x64 build script (outputs `out/flutter-linux-x64/`).
- `scripts/install-desktop.sh` and `scripts/test_install_desktop.py`: Linux desktop launcher installer and test.

## Backend API Contract

- Do not reintroduce Go backend source or bypass the standardized HTTP API.
- Follow upstream `ModAVDManager`'s `internal/ui/API.en.md` ("Connecting a third-party front end"): launch `<manager> --root <dir> --no-window`, discover sessions by scanning `ui-*.json`, verify `api_version == 1` and root ownership, and re-read state files on disconnect or 401.
- Never call upstream internal-only endpoints and never log or pass session tokens via CLI arguments or environment variables.

## Verification

- After Dart changes, run `flutter analyze --no-pub` and `flutter test --no-pub --concurrency=4` in `ui/flutter/`.
- After localization edits, update both `ui/flutter/lib/l10n/app_en.arb` and `app_zh.arb` and run `flutter gen-l10n`.
- After Linux installer changes, run `python3 -I scripts/test_install_desktop.py`.
- Tests must use temporary directories or loopback mocks and never mutate production ModAVD user data.
