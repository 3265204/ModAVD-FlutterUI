# Linux Next standalone window (experimental)

[简体中文](README.md)

This focused Linux port of Fishtank attaches to a running headless instance, displays its primary screen, and sends input to Android. Closing the player detaches it and leaves the instance running. The existing manager and default launch behavior are unchanged.

## Usage

Build from the repository root with C++20, CMake, Ninja, pkg-config, Qt 6 Widgets, gRPC++, grpc_cpp_plugin, Protobuf and protoc. Arch packages include base-devel, cmake, ninja, qt6-base, grpc and protobuf. Use the same Linux SDK as the running instance. Tested with 37.3.10.

```bash
ANDROID_SDK_ROOT=/path/to/sdk ./build.sh fishtank
```

Set ROOT to the installation containing mas-avd.json and N to the instance number. Skip the start command if the instance is already running headless.

```bash
ROOT=/path/to/ModAVD
N=0
"$ROOT/modavd" --root "$ROOT" start "$N" --headless
./out/linux-fishtank/modavd-fishtank --root "$ROOT" --instance "$N" --keymap ui/linux-fishtank/example.json
```

Omit --keymap to use avd/mas_N.avd/modavd-keymap.json. The player is read-only by default and reloads changes. With --root and --instance and no --keymap, add `--editor-cli "$ROOT/modavd"` to enable editing. Saves use the CLI keymap save command for revision checks and validation. Validate a profile document with the CLI.

```bash
"$ROOT/modavd" --root "$ROOT" keymap validate < ui/linux-fishtank/example.json
```

## Per-app mapping

The [example](example.json) uses a 1280×720 landscape viewport with 0° rotation and scales to the same aspect ratio. Hold F to touch (25%, 24%) in Settings or (75%, 60%) in the system file picker. The launcher receives the original key. These touches can activate controls.

Copy the sample and change application.packageName, unique profile id, viewport and bindings for each app. The enabled flag applies to the whole document. A unique package match wins. For multiple matches, activeProfileId must identify one of them or mapping pauses. Profiles without a package are ignored. See the [instance format](../../internal/keymap/README.en.md).

## Scope

- Input is local to the window. Private ADB events trigger an asynchronous check of mCurrentFocus on the primary display, with a five-second recovery sweep. Uncertain focus, focus loss and viewport changes cancel mapped actions. ADB notifications can lag. Lifting a contact can still trigger a click in the previous app.
- Display uses streamScreenshot with RGB888 in /dev/shm and a per-frame copy into Qt. Input uses a separate streamInputEvent. The pixel budget is 4096×2160. High-refresh game latency, physical key rollover and all rotation combinations remain unverified.
- Left-button dragging, common keyboard bindings, right and side mouse bindings are available. The Windows toolbar, IME detection, guestKey, mouse capture and controllers are not included. Unmapped keyboard keys pass through as evdev events. The title shows the active profile or paused state.
- See [NOTICE](NOTICE) for source information.

## AOSP window and local bundle

[aosp](aosp) connects the same key mapping and editor to AOSP Fishtank with the official Emulator 37.3.10 as a headless backend. This Fishtank build uses X11 or XWayland. The smaller standalone player supports native Wayland.

On Linux x86_64 start from QEMU f0c183f1cc7456ecd6f3607f2f47893768ae4334. Apply ModAVD 0.53.0 patches 0178, 0180, 0185 and [linux-input.patch](aosp/linux-input.patch) in that order. From this directory run the importer below. MODAVD_UPSTREAM points to the ModAVD/ModAVD checkout listed in NOTICE and QEMU to the patched external/qemu directory. The importer extracts the shared Windows Qt components and applies [Linux changes](aosp/lean/port.patch). Build target fishtank and install component fishtank using matching AOSP dependencies and Qt without WebEngine. This is separate from build.sh fishtank.

```bash
./aosp/lean/import.sh "$MODAVD_UPSTREAM" "$QEMU/android/android-ui/apps/fishtank"
```

Copy [bundle](aosp/bundle) to a writable directory. Add the installed fishtank/ directory with fishtank/fonts.conf, manager CLI modavd, standalone modavd-fishtank and its runtime libraries in lib/. Copy GoogleSans.ttf and googlesans-OFL.txt from ui/flutter/assets/fonts/ to fishtank/fonts/. The default is dark. Run MODAVD_THEME=light ./run.sh for the light theme. Supply emulator, platform-tools and system-images/android-37.0/default/x86_64 under sdk/. The template uses a dedicated mas_0 instance, ports 28800 through 28802 and ADB port 28850. Run ./run.sh or choose the smaller player with ./run.sh --wayland. Closing the window stops the emulator started by this script.

The default X11/XWayland window uses the ModAVD title bar, app tabs and keymap editor. Click a tab to switch tasks or × to close that Android task. F10 or the keyboard button edits the app that was in focus when the editor opened. New apps start with a draft. The panel follows the main window and opens to its right. If space is limited, it moves to the left or overlaps the right edge when neither side fits. Right-click empty space in the view to add a tap, then press a key to bind it. Choose Add control for other actions. In the view or list, left-click to select a binding and press a keyboard key to change it. Right-click to delete it. Undo restores a deleted binding. Selection outlines the key in coral and keeps its label visible. Joysticks default to WASD. Click a direction to change its key. Dragging only moves a control. Esc cancels a pending binding. Choose Save and enable to apply changes. Profile actions and Pause are in the ⋯ menu beside the profile. F9 toggles hints. Pause and hint settings apply to the whole instance. The template maps F in Settings and com.android.documentsui. The optional native Wayland player retains the compact bottom bar and does not have app tabs.

## Use the AOSP window with the Flutter manager

Run the following command from the repository root. Point the variable at an installed AOSP player directory containing fishtank, lib and lib64. The build uses [install.sh](aosp/install.sh) to package the player and fonts under ui/fishtank/. To bundle a CJK font, put NotoSansCJK-Regular.ttc and NotoSansCJK-LICENSE.txt in the source fonts/ directory or install Arch's noto-fonts-cjk package. Otherwise the player uses system fonts for CJK text.

```bash
MODAVD_FISHTANK_DIR=/path/to/fishtank ./build.sh flutter
```

With this component installed, the manager starts Linux Next instances with a headless backend and a separate ModAVD window. Installations without the component use the SDK window.
