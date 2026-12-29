# Apple Silicon 上的 FlutterUI 本机预览版

**简体中文** | [English](macos-flutter.en.md)

## 打开工作区

本机预览版要求 Apple Silicon、macOS 13 或更高版本及已准备好的 [Next 工作区](https://github.com/ModAVD/ModAVD/tree/main/ports/macos)。构建机和使用者需相同。把镜像里的 `ModAVD.app` 拖到“应用程序”，启动后用 ⌘O 选择包含 `mas-avd.json` 的可信工作区。应用会使用该工作区的 SDK，实例数据留在原处。镜像不包含 Android SDK、镜像、账号、游戏或实例。

- ⌘R 刷新列表，⌘N 新建实例。配置修改若需重启，界面会提示。移除会删除实例数据，请先核对目标。
- **启动并打开窗口** 通过 Manager 打开 NextDisplay。隐藏和分离窗口都保留运行中的 Android。**关闭实例** 会请求同步关机，退出 FlutterUI 本身不会关机。
- **手动截图** 在列表下方显示一次画面。点击可以放大，关闭预览或切换实例可清除显示。应用不自动抓屏，不把截图写入偏好设置。
- **运行环境** 查看依赖、虚拟化、端口和存储情况。应用在当前账户的 `Library/Application Support/org.modavd.flutter/workspace.json` 保存工作区路径及身份、外观和快捷方式。移动工作区后请重新选择。

## 添加游戏

1. 在目标实例点击 **添加游戏**。对已经安装的 Android 客户端，填写显示名称和准确的包名，可追加 `/.MainActivity` 一类启动页。
2. 仅在打开此对话框时，应用会检查 PlayCover 的 Applications 目录下各个直接子应用的 `Info.plist`，按 bundle ID 识别三款国服客户端。未发现时仍可手动添加已安装的 Android 游戏。
3. **需要保留当前会话时请继续使用 PlayCover。** 尚未验证可跨平台迁移登录状态或本地存档。默认不允许启动独立安装。切换游戏会清除单独登录的选择和 APK 路径。应用不读取登录凭据或游戏数据，不会删除源应用。
4. 接受独立登录后，可从发行商网站取得单个官方 Android APK 并在本机选择。先精确查询包名，已安装时直接启动。缺包才会用 `install --new-package` 安装，要求支持该参数的 Manager，拒绝包名不符、符号链接和覆盖。**安装 APK** 是另一个需要确认的普通安装入口，可能覆盖同包名应用。请自行确认安装来源，包名不能证明发布者身份。

| 游戏 | PlayCover 标识 | Android 包名 |
| --- | --- | --- |
| [明日方舟](https://ak.hypergryph.com/) | `com.hypergryph.arknights` | `com.hypergryph.arknights` |
| [明日方舟：终末地](https://endfield.hypergryph.com/) | `com.hypergryph.endfield` | `com.hypergryph.endfield` |
| [重返未来：1999](https://re.bluepoch.com/) | `com.bluepoch.m.reverse1999` | `com.shenlan.m.reverse1999` |

启动成功后才保存快捷方式。工作区、实例编号和创建时间必须同时匹配。即使删除了最后一个实例，仍可清理无效快捷方式。清理快捷方式不会卸载游戏。

## Maa 连接

在已启动的实例中点击 **导出连接**。选择当前账户拥有、路径不含空格或特殊字符的本机目录。应用会新建私有子目录 `modavd-<脚本端口>-<实例编号>`，不会覆盖同名目录。文件含本机路径，仅交给可信的自动化工具。使用复制按钮取得同一次运行的路径和序列号。

- **maa-cli** 将目录内的同名 JSON 文件复制到 `maa dir config` 所示目录的 `profiles` 子目录。用 `-p` 选择该名称，不带扩展名。
- **MaaEnd、M9A** 新建 ADB 控制器，填入导出的 `adb` 绝对路径和 `emulator-…` 序列号。可用 Encode 截图与 AdbShell 输入。`MaaFramework.json` 仅供对照字段，保留原工具的其他配置。

保留整个导出目录。适配器每次调用读取一次工作区配置，检查目标实例创建时间、SDK、ADB 文件和端口，再固定到实例脚本服务与序列号。更改其他实例标题不影响连接。重建实例、更换 SDK 或修改端口后请重新导出。此适配器仅实现上述连接所需的 ADB 子集。连接成功不保证具体游戏脚本可用。

## 从源码验证与构建

在仓库根目录运行。准备 Apple Silicon 的 Command Line Tools、Python 3.12 和 Flutter 3.50.2，将 `FLUTTER_ROOT` 指向提交 `7ba05ddf9b7af365a5d690bd7c42718d74a17a75`。使用 Flutter 的 macOS AOT 产物和 Swift 命令行宿主，界面由现有 FlutterUI 绘制。Windows 和 Linux 的启动与会话交接路径保留。

### 运行测试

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

### 制作本地镜像

另备 Go 1.26.5、经审查的 [Manager](https://github.com/ModAVD/ModAVDManager/pull/747) 源码目录 `MANAGER` 和按 [Core 步骤](https://github.com/ModAVD/ModAVD/tree/main/ports/macos/next-display) 构建的发行型 `NextDisplay.app` 路径 `DISPLAY_APP`。要求 Manager JSON 协议 2 和窗口协议 1。禁用显示端测试开关。将 `BUILD_ROOT` 指向应用包和工作区之外的独立构建目录，输出目录必须尚不存在。

```sh
python3 -m venv "$BUILD_ROOT/dmg-venv"
"$BUILD_ROOT/dmg-venv/bin/python" -m pip install --require-hashes --only-binary=:all: -r scripts/macos/dmg-requirements.txt
"$BUILD_ROOT/dmg-venv/bin/python" -B -I scripts/macos/build.py \
  --manager "$MANAGER" --display "$DISPLAY_APP" --output "$BUILD_ROOT/package" --dmg
(cd "$BUILD_ROOT/package" && shasum -a 256 -c *.dmg.sha256)
```

省略 `--dmg` 可只生成应用包。打包器验证签名、资源清单和只读挂载的内容。测试配对仅登记在构建用户的系统临时目录中，镜像不携带配对文件。系统清理后，重新构建并使用新的应用包以恢复窗口模式。无配对时仍可无头运行。此版本为本机 ad-hoc 签名，未经公证，不用于分发。Developer ID 发行签名应移除本机配对分支。CI 仅检查代码、测试和链接，不下载 Android 组件，也不发布镜像。
