# Local Apple Silicon preview of FlutterUI

[简体中文](macos-flutter.md) | **English**

## Connect a workspace

Use Apple Silicon with macOS 13 or later, a prepared [Next workspace](https://github.com/ModAVD/ModAVD/tree/main/ports/macos) and a separate [ModAVDManager](https://github.com/ModAVD/ModAVDManager) installation. The local DMG supplies FlutterUI and the Maa adapter. Manager, NextDisplay, the SDK, system images, games and instance data stay outside it.

1. Drag `ModAVD.app` from the image to Applications. Keep any Manager app of the same name inside the workspace.
2. Start FlutterUI. Press ⌘O to select a trusted workspace root. Check that it contains `sdk`, `mas-avd.json` and a usable HTTP Manager. Click **Start and connect**. Passing `--root "$WORKSPACE"` to the FlutterUI executable connects directly.
3. Press ⌘R to refresh or ⌘N to create an instance. In the overview, start headless or choose **Start with window** if NextDisplay is configured. Hiding keeps the display session. Detaching ends that session. Android keeps running in both cases. Shut down the instance from the manager to stop it.

The native title bar follows the app’s light or dark theme. The download buttons open the [FlutterUI releases](https://github.com/ModAVD/ModAVD-FlutterUI/releases) and [official ModAVD releases](https://github.com/ModAVD/ModAVD/releases) in the default browser.

FlutterUI looks for `ModAVD`, `ModAVD.app/Contents/MacOS/ModAVD`, `tools/modavd-manager` and the development link described below, in that order under the root. The `tools/modavd` CLI cannot serve the required HTTP API. The client launches the manager with `--root <dir> --no-window`. It discovers running services via `~/Library/Application Support/ModAVD/ui-*.json`, checks each candidate and pins subsequent requests to the executable that owns the listener.

**The official component layout currently starts headless.** FlutterUI does not pass a NextDisplay pairing when it starts the workspace’s `ModAVD.app` or `tools/modavd-manager`. Window protocol v1 uses the `org.modavd.cli` signing role described below. Window actions and the game window option appear only when `GET /api/info` reports `game_sessions: true`. Saved games can still launch headless without this capability.

All three platforms share `Backend`, `Manager` and `Shell`. The client validates listener ownership, root and `api_version == 1` in `GET /api/info`. It consumes SSE job events and binary screenshots. Reconnecting never replays a write. Show and detach respect `engine_caps.window_show` and `window_detach` respectively. Each falls back to `game_sessions` if omitted by an older Manager. Hiding requires `engine_caps.window_hide`. Welcome screen theme and language, the last selected root and shortcuts live in `~/Library/Application Support/ModAVDFluent`. A connected client uses shared workspace appearance settings.

## Add a game

**Keep using PlayCover if you need your current session.** No publisher-supported transfer of sessions or private saves has been verified for these three titles. The client leaves credentials, game containers and original apps untouched.

1. Choose **Add game** on the instance's **Apps** tab. Opening this dialog triggers a scan of `Info.plist` files in direct child apps of PlayCover's Applications directory. Matching uses the bundle identifier. Alternatively, enter the name and exact package of an installed Android game, optionally with an activity such as `/.MainActivity`.
2. A detected game starts with the separate Android client option unchecked. Switching games clears that choice and any selected APK. If you accept a separate sign-in, obtain the official APK from the publisher and select the local file.
3. Manual entries and saved shortcuts go directly to the Manager launch endpoint, including system apps. Only adding a PlayCover game queries the package list. For a missing package, a first install requires both `install_new_package` support and an instance with `created_at`. Review the filename, target and package. Use a single APK up to 4 GiB. Symbolic links, mismatched packages and replacement installs are refused. A package name cannot prove publisher identity.
4. The separate **Install APK** action may replace an existing app. A shortcut is saved only after a successful game launch with an instance creation marker. It follows the workspace, slot and creation marker. Remove stale shortcuts in Settings even after deleting the last instance. Removing a shortcut leaves the game installed. Invalid records are skipped when reading shortcuts. The next edit saves only valid records. The client refuses to overwrite an unreadable file.

| Game | PlayCover identifier | Android package |
| --- | --- | --- |
| [Arknights](https://ak.hypergryph.com/) | `com.hypergryph.arknights` | `com.hypergryph.arknights` |
| [Arknights: Endfield](https://endfield.hypergryph.com/) | `com.hypergryph.endfield` | `com.hypergryph.endfield` |
| [Reverse: 1999](https://re.bluepoch.com/) | `com.bluepoch.m.reverse1999` | `com.shenlan.m.reverse1999` |

## Maa connections

Export a connection on a running instance. Select a local directory you own with no spaces or special characters in the path. The app creates a private `modavd-<script-port>-<slot>` directory and refuses to overwrite one. The files contain local paths. Share them only with trusted automation tools. The copy buttons expose the path and serial from the same boot.

- **maa-cli** Copy the JSON file named after the directory into the `profiles` subdirectory of the path reported by `maa dir config`. Select it with `-p` and its name without the extension.
- **MaaEnd and M9A** Create an ADB controller with the exported absolute `adb` path and `emulator-…` serial. Encode capture and AdbShell input can be used. Treat `MaaFramework.json` as a field reference. Preserve the other settings of your tool.

Keep the entire exported directory. On each call the adapter parses the workspace configuration once, checks instance creation time, SDK, ADB file and ports, then uses the instance’s script server and serial. Renaming another instance leaves this connection valid. Export again after recreating an instance, replacing the SDK or changing ports. The adapter implements a subset of ADB for these connections. Test game scripts separately.

The directory can use modes such as `0700` or `0755` with only owner write access. Keep `connection.json` at `0600` and never use a link for it. Recheck absolute paths in profiles after moving a directory.

## Test and build

Run from the repository root with Command Line Tools, Python 3.12 and the [pinned Flutter SDK](../scripts/flutter-sdk.env). Set `FLUTTER_ROOT`. The host uses the Swift compiler and Flutter macOS AOT frameworks.

```sh
. scripts/flutter-sdk.env
export PATH="$FLUTTER_ROOT/bin:$PATH"
test "$(git -C "$FLUTTER_ROOT" rev-parse HEAD)" = "$FLUTTER_REVISION"
(
  cd ui/flutter
  flutter --no-version-check precache --macos
  flutter --no-version-check pub get --enforce-lockfile
  flutter --no-version-check gen-l10n
  git diff --exit-code -- lib/l10n
  flutter --no-version-check analyze --no-pub
  flutter --no-version-check test --no-pub --concurrency=4
)
python3 -B -I -m unittest discover -s scripts/macos
python3 -B -I scripts/macos/build.py --native-tests
python3 -B -I scripts/macos/build.py --runner-test --offline
```

The current SDK embeds an absolute plugin registrant path in the AOT snapshot. Only in the disposable build copy, the builder gives that file a `package:modavd_generated/` URI using package config v2. It checks the resulting URI and rejects leaked local paths. Recheck this assumption and the native plugin layout when updating the SDK.

### Create a DMG

Set `BUILD_ROOT` to a separate build directory. Use a new output directory. The steps above populate the Flutter cache for `--offline`. The version defaults to `pubspec.yaml`. Pass the version without a leading `v`, for example `--version 1.0.0-flutterui.1` or `--version 1.0.0-rc.1`. Prerelease identifiers use dot-separated ASCII letters and digits. The app and disk image retain the full version. Both macOS bundle version fields use only `X.Y.Z`. Omit `--dmg` for the app alone.

```sh
python3 -m venv "$BUILD_ROOT/dmg-venv"
"$BUILD_ROOT/dmg-venv/bin/python" -m pip install --require-hashes --only-binary=:all: -r scripts/macos/dmg-requirements.txt
"$BUILD_ROOT/dmg-venv/bin/python" -B -I scripts/macos/build.py \
  --offline --output "$BUILD_ROOT/package" --dmg
(cd "$BUILD_ROOT/package" && shasum -a 256 -c *.dmg.sha256)
```

The builder mounts the disk image read-only, checks the inventory and signatures, then ejects it. The ad-hoc signed, unnotarized build is for local validation only. CI neither fetches Android components nor issues development pairings or publishes disk images.

### Optional local development pairing

Default builds disable development pairing. To authenticate locally ad-hoc signed builds of Manager and NextDisplay, pass `--local-peer` when building FlutterUI. That flag does not create a pairing file. The example below is for a development workspace lacking an HTTP Manager. Both programs reside on the user's local disk. The external drive holds the workspace and a directory link.

Use absolute paths for a reviewed, separate Manager source copy in `MANAGER`, the release-mode `DISPLAY_APP` built by [Core](https://github.com/ModAVD/ModAVD/tree/main/ports/macos/next-display) (window v1, test options off) and an existing `WORKSPACE`. Use the Go toolchain required by Manager and retain component and dependency notices. The window protocol expects the signing identifier `org.modavd.cli` for this local pairing. The executable is the `./cmd/modavd-gui` HTTP server.

```sh
PROGRAM="$HOME/Library/Application Support/ModAVD/Manager.noindex"
(
  set -eu
  : "${MANAGER:?}" "${WORKSPACE:?}" "${DISPLAY_APP:?}"
  test -f "$WORKSPACE/mas-avd.json"
  test ! -e "$WORKSPACE/.modavd-manager.noindex"
  test ! -L "$WORKSPACE/.modavd-manager.noindex"
  umask 077
  mkdir -p "$(dirname "$PROGRAM")"
  mkdir "$PROGRAM"
  mkdir "$PROGRAM/.modavd-window.noindex"
  (
    cd "$MANAGER"
    go run ./internal/tools/macosproxyd
    go build -mod=readonly -trimpath -buildvcs=false -ldflags="-s -w" \
      -o "$PROGRAM/ModAVD" ./cmd/modavd-gui
    cp LICENSE NOTICE "$PROGRAM/"
  )
  codesign --force --sign - --timestamp=none --identifier org.modavd.cli "$PROGRAM/ModAVD"
  ditto "$DISPLAY_APP" "$PROGRAM/.modavd-window.noindex/NextDisplay.app"
  python3 -B -I scripts/macos/local_peer.py --root "$PROGRAM"
  ln -s "$PROGRAM" "$WORKSPACE/.modavd-manager.noindex"
)
```

Repeated runs of `python3 -B -I scripts/macos/local_peer.py --root "$PROGRAM"` reuse a private record matching both signature digests. If the OS clears the user temporary directory, exit Manager, run the command again and reconnect. Before replacing either program, shut down instances and Manager, then add `--retire` to that command for the old pair. It removes only exact matches. Keep these temporary records out of installers and other accounts.
