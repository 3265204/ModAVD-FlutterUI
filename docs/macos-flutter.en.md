# Local FlutterUI preview for Apple Silicon

[简体中文](macos-flutter.md) | **English**

## Open a workspace

Use the local build on the same Mac and user account that built it. It requires Apple Silicon, macOS 13 or later and a prepared [Next workspace](https://github.com/ModAVD/ModAVD/tree/main/ports/macos). Drag `ModAVD.app` to Applications, open it and press ⌘O to select a trusted directory containing `mas-avd.json`. The app uses that workspace’s SDK and keeps the data there. The DMG excludes Android SDK files, system images, accounts, games and instances.

- ⌘R refreshes the list. ⌘N creates an instance. Changes that need a restart are marked. Check the target before removing an instance, as removal deletes its data.
- **Start with window** asks Manager to open NextDisplay. Hiding or detaching a window keeps Android running. Use the shutdown control to request a synchronized shutdown. Quitting FlutterUI leaves running instances alone.
- **Manual screenshot** shows a single frame under the list. Click to enlarge it. Close the preview or select another instance to clear it. The app never polls for frames or saves them in preferences.
- The environment dialog shows dependencies, virtualization, ports and storage. User settings in `Library/Application Support/org.modavd.flutter/workspace.json` store workspace identity and path, appearance and shortcuts. Reselect a workspace after moving it.

## Add a game

1. Choose **Add game** on the target instance. For an installed Android client, enter a display name and exact package, optionally followed by a launcher activity such as `/.MainActivity`.
2. Only when opening the dialog, the app checks `Info.plist` in direct child apps of the PlayCover Applications directory. It recognizes the three mainland China clients below by bundle ID. Manual entry remains available without PlayCover.
3. **Stay in PlayCover if you need the current session.** Cross-platform transfer of sign-in state or local saves has not been verified. Installing a separate client is disabled by default. Switching games clears the opt-in and APK selection. The app leaves the source installed and never reads credentials or game data.
4. If you accept signing in separately, get a single official Android APK from the publisher and choose it locally. An exact package query comes first. Existing clients launch directly. A missing package requires a Manager that supports `install --new-package`. The flow refuses package mismatches, symbolic links and replacement. The separate **Install APK** command asks for confirmation and can replace an existing package. Confirm the source yourself. Matching the package name does not establish publisher identity.

| Game | PlayCover identifier | Android package |
| --- | --- | --- |
| [Arknights](https://ak.hypergryph.com/) | `com.hypergryph.arknights` | `com.hypergryph.arknights` |
| [Arknights: Endfield](https://endfield.hypergryph.com/) | `com.hypergryph.endfield` | `com.hypergryph.endfield` |
| [Reverse: 1999](https://re.bluepoch.com/) | `com.bluepoch.m.reverse1999` | `com.shenlan.m.reverse1999` |

Only a confirmed launch creates a shortcut. Workspace, slot and instance creation time must match. Stale shortcuts can be removed even after deleting the last instance. Removing one leaves the game installed.

## Maa connections

Export a connection on a running instance. Select a local directory you own with no spaces or special characters in the path. The app creates a private `modavd-<script-port>-<slot>` directory and refuses to overwrite one. The files contain local paths. Share them only with trusted automation tools. The copy buttons expose the path and serial from the same boot.

- **maa-cli** Copy the JSON file named after the directory into the `profiles` subdirectory of the path reported by `maa dir config`. Select it with `-p` and its name without the extension.
- **MaaEnd and M9A** Create an ADB controller with the exported absolute `adb` path and `emulator-…` serial. Encode capture and AdbShell input can be used. Treat `MaaFramework.json` as a field reference. Preserve the other settings of your tool.

Keep the entire exported directory. On each call the adapter parses the workspace configuration once, checks instance creation time, SDK, ADB file and ports, then uses the instance’s script server and serial. Renaming another instance leaves this connection valid. Export again after recreating an instance, replacing the SDK or changing ports. The adapter implements a subset of ADB for these connections. Test game scripts separately.

## Build and test from source

Run from the repository root on Apple Silicon with Command Line Tools, Python 3.12 and Flutter 3.50.2. Point `FLUTTER_ROOT` at revision `7ba05ddf9b7af365a5d690bd7c42718d74a17a75`. A Swift command-line build hosts the existing FlutterUI using macOS AOT frameworks. The Windows and Linux startup and session handoffs remain in place.

### Verification

```sh
export PATH="$FLUTTER_ROOT/bin:$PATH"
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
python3 -B -I scripts/macos/build.py --runner-test
```

### Build a local disk image

Also prepare Go 1.26.5, a reviewed [Manager checkout](https://github.com/ModAVD/ModAVDManager/pull/747) at `MANAGER` and the release `NextDisplay.app` at `DISPLAY_APP` built using the [Core instructions](https://github.com/ModAVD/ModAVD/tree/main/ports/macos/next-display). Use Manager JSON protocol 2 and window protocol 1. Disable the display test flags. Set `BUILD_ROOT` to a separate build directory outside any app or workspace. The package output directory must be new.

```sh
python3 -m venv "$BUILD_ROOT/dmg-venv"
"$BUILD_ROOT/dmg-venv/bin/python" -m pip install --require-hashes --only-binary=:all: -r scripts/macos/dmg-requirements.txt
"$BUILD_ROOT/dmg-venv/bin/python" -B -I scripts/macos/build.py \
  --manager "$MANAGER" --display "$DISPLAY_APP" --output "$BUILD_ROOT/package" --dmg
(cd "$BUILD_ROOT/package" && shasum -a 256 -c *.dmg.sha256)
```

Omit `--dmg` for just the app. The builder verifies signatures, file inventory and the read-only mounted volume. Local pairing is registered only in the builder’s system temporary directory. The DMG carries no pairing file. If the OS clears it, rebuild and use the resulting app to restore window mode. Headless mode remains available. This ad-hoc build is unnotarized and for local testing only. Retire the local pairing path for a Developer ID release. CI checks the code, tests and runner link without downloading Android components or publishing an image.
