# Apple Silicon 上的 FlutterUI 本机预览版

**简体中文** | [English](macos-flutter.en.md)

## 连接工作区

需要 Apple Silicon、macOS 13 或更高版本、已准备的 [Next 工作区](https://github.com/ModAVD/ModAVD/tree/main/ports/macos) 和独立的 [ModAVDManager](https://github.com/ModAVD/ModAVDManager)。本机 DMG 提供 FlutterUI 与 Maa 适配器。Manager、NextDisplay、SDK、系统镜像、游戏和实例数据留在镜像外。

1. 将镜像中的 `ModAVD.app` 拖到“应用程序”。若工作区自带同名的 Manager 应用，请保留它。
2. 启动 FlutterUI，按 ⌘O 选择自己信任的工作区根目录。确认路径下有 `sdk`、`mas-avd.json` 和可用的 HTTP Manager 后，点击 **启动并连接**。也可给 FlutterUI 可执行文件传 `--root "$WORKSPACE"` 直接连接。
3. ⌘R 刷新列表，⌘N 新建实例。在概览中选择无头启动，或在已配置 NextDisplay 的环境中选择 **启动并打开窗口**。隐藏保留当前显示会话，分离关闭显示会话。两者均保留运行中的 Android。要停止实例，请在管理器中关机。

原生标题栏会随应用切换深浅色。下载 FlutterUI 和官方安装包时，系统浏览器会分别打开 [FlutterUI 发布页](https://github.com/ModAVD/ModAVD-FlutterUI/releases) 和 [ModAVD 发布页](https://github.com/ModAVD/ModAVD/releases)。

前端按顺序查找根目录下的 `ModAVD`、`ModAVD.app/Contents/MacOS/ModAVD`、`tools/modavd-manager` 和下文的本机配对入口。`tools/modavd` 只提供 CLI，无法提供所需的 HTTP 服务。启动参数为 `--root <目录> --no-window`。前端从 `~/Library/Application Support/ModAVD/ui-*.json` 发现已运行的服务，逐一核对候选程序，后续请求只认实际持有监听端口的那个程序。

**官方组件布局暂时只能无头启动。** FlutterUI 启动工作区内的 `ModAVD.app` 或 `tools/modavd-manager` 时不会传入 NextDisplay 配对。窗口协议 v1 使用签名角色 `org.modavd.cli`，本机配对步骤见下文。仅当 `GET /api/info` 返回 `game_sessions: true` 时，才提供窗口操作和游戏开窗选项。缺少此能力时，已保存的游戏仍可无头启动。

三个平台共用 `Backend`、`Manager` 和 `Shell`。客户端校验监听进程、根目录和 `GET /api/info` 的 `api_version == 1`，订阅 SSE 任务事件并通过二进制接口读取截图。重连不会重放写请求。显示和分离分别遵循 `engine_caps.window_show` 和 `window_detach`。旧版缺少对应字段时沿用 `game_sessions`。隐藏窗口需要 `engine_caps.window_hide`。欢迎页的主题和语言、上次选择的路径及快捷方式保存到 `~/Library/Application Support/ModAVDFluent`，连接后使用工作区的共享外观设置。

## 添加游戏

**要求免登录时，请保留并继续使用 PlayCover。** 当前三款游戏均未验证发行商支持的跨平台会话或私有存档交接。客户端不会读取登录凭据或游戏容器，也不会删除原应用。

1. 在实例的 **应用** 页选择 **添加游戏**。只有打开此对话框时，才会检查 PlayCover 的 Applications 目录下直接子应用的 `Info.plist`。识别依据为 bundle ID。也可以直接填写已安装安卓应用的名称与包名，可带 `/.MainActivity` 等启动页。
2. 选中 PlayCover 游戏后，独立安卓客户端选项默认为关闭。切换游戏会清空该选择及 APK 路径。愿意单独登录时，可从发行商网站取得官方 APK 并选择本地文件。
3. 手动填写的应用和已保存的快捷方式直接请求 Manager 启动，支持系统应用。仅从 PlayCover 添加游戏时查询安装列表。缺包时，只有 Manager 声明 `install_new_package` 且实例具有 `created_at` 才能确认首次安装。检查文件名、目标实例与包名。仅接受不超过 4 GiB 的单个 APK，拒绝符号链接、包名不符和覆盖安装。包名不能证明发布者身份。
4. **安装 APK** 是单独的普通安装入口，可能替换同名应用。游戏快捷方式仅在确认启动成功且具备创建标记后保存。快捷方式绑定工作区、编号和创建标记。删除或重建实例后，可到设置页移除失效快捷方式，即使列表已清空也适用。移除快捷方式不会卸载游戏。读取时跳过损坏的单条记录，下次修改时只写入有效记录。若文件整体无法解析，前端不会覆盖它。

| 游戏 | PlayCover 标识 | Android 包名 |
| --- | --- | --- |
| [明日方舟](https://ak.hypergryph.com/) | `com.hypergryph.arknights` | `com.hypergryph.arknights` |
| [明日方舟：终末地](https://endfield.hypergryph.com/) | `com.hypergryph.endfield` | `com.hypergryph.endfield` |
| [重返未来：1999](https://re.bluepoch.com/) | `com.bluepoch.m.reverse1999` | `com.shenlan.m.reverse1999` |

## Maa 连接

在已启动的实例中点击 **导出连接**。选择当前账户拥有、路径不含空格或特殊字符的本机目录。应用会新建私有子目录 `modavd-<脚本端口>-<实例编号>`，不会覆盖同名目录。文件含本机路径，仅交给可信的自动化工具。使用复制按钮取得同一次运行的路径和序列号。

- **maa-cli** 将目录内的同名 JSON 文件复制到 `maa dir config` 所示目录的 `profiles` 子目录。用 `-p` 选择该名称，不带扩展名。
- **MaaEnd、M9A** 新建 ADB 控制器，填入导出的 `adb` 绝对路径和 `emulator-…` 序列号。可用 Encode 截图与 AdbShell 输入。`MaaFramework.json` 仅供对照字段，保留原工具的其他配置。

保留整个导出目录。适配器每次调用读取一次工作区配置，检查目标实例创建时间、SDK、ADB 文件和端口，再固定到实例脚本服务与序列号。更改其他实例标题不影响连接。重建实例、更换 SDK 或修改端口后请重新导出。此适配器仅实现上述连接所需的 ADB 子集。连接成功不保证具体游戏脚本可用。

目录允许 `0700` 或 `0755` 等仅属主可写的权限。`connection.json` 必须保持 `0600`，不能是链接。移动目录后，配置中的绝对路径需要重新核对。

## 验证和构建

在仓库根目录执行。准备 Command Line Tools、Python 3.12 和 [固定版本的 Flutter](../scripts/flutter-sdk.env)，设置 `FLUTTER_ROOT`。宿主使用 Swift 编译器与 Flutter macOS AOT 框架。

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

编译时仅在一次性副本的 package config v2 中为插件注册文件提供 `package:modavd_generated/` 地址。当前 SDK 会把该文件的绝对路径写进 AOT。构建器核对生成的地址并拒绝残留的本机路径。升级 SDK 时需同时检查该假设与原生插件布局。

### 制作 DMG

设置独立的 `BUILD_ROOT`，确保输出目录尚不存在。上面的命令已填充 Flutter 缓存。`--offline` 适用于已备齐依赖的环境。版本默认来自 `pubspec.yaml`，也可传入不带 `v` 的版本号，例如 `--version 1.0.0-flutterui.1` 或 `--version 1.0.0-rc.1`。预发布标识可用点分段，每段仅含英文字母和数字。应用和镜像保留完整版本，macOS 的两个包版本字段只写入 `X.Y.Z`。省略 `--dmg` 可只构建应用。

```sh
python3 -m venv "$BUILD_ROOT/dmg-venv"
"$BUILD_ROOT/dmg-venv/bin/python" -m pip install --require-hashes --only-binary=:all: -r scripts/macos/dmg-requirements.txt
"$BUILD_ROOT/dmg-venv/bin/python" -B -I scripts/macos/build.py \
  --offline --output "$BUILD_ROOT/package" --dmg
(cd "$BUILD_ROOT/package" && shasum -a 256 -c *.dmg.sha256)
```

打包器只读挂载并核对文件清单与签名，再弹出镜像。产物使用本地 ad-hoc 签名，未经公证，仅供本机验证。CI 不下载 Android 组件，不发放开发配对，也不发布镜像。

### 可选的本机开发配对

默认构建不启用开发配对。若要让本机 ad-hoc 签名的 Manager 和 NextDisplay 相互验证，构建 FlutterUI 时显式加入 `--local-peer`。此选项不会生成配对文件。下列示例仅适用于缺少 HTTP Manager 的开发工作区。把两端程序放在当前用户的本地磁盘目录，外置盘只保存工作区和指向该目录的链接。

准备经审查的独立 Manager 源码副本 `MANAGER`、其要求的 Go 工具链、[Core](https://github.com/ModAVD/ModAVD/tree/main/ports/macos/next-display) 构建的发行型 `DISPLAY_APP`（窗口 v1，关闭测试开关）和现有工作区 `WORKSPACE`。使用绝对路径。保留各组件及依赖的许可文件。窗口协议要求本机配对中的 Manager 使用 `org.modavd.cli` 签名标识，构建入口仍为 HTTP 服务 `./cmd/modavd-gui`。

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

重复运行 `python3 -B -I scripts/macos/local_peer.py --root "$PROGRAM"` 会复用两端签名摘要均一致的私有记录。系统清理用户临时目录后，退出正在运行的 Manager，再运行该命令并重新连接即可。换版前关闭实例和 Manager，为旧程序执行同一命令并追加 `--retire`，只移除精确匹配的记录。不要复制临时记录到安装包或其他账户。
