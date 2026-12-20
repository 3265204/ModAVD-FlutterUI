# Linux Next 独立窗口（实验版）

[English](README.en.md)

这是 Fishtank 的精简 Linux 移植。它连接已启动的无窗口实例，显示主屏，把键鼠事件和映射生成的触点发给 Android。关闭窗口会断开连接，实例继续运行。现有管理器和默认窗口的启动方式不变。

## 使用

在仓库根目录编译。需要 C++20、CMake、Ninja、pkg-config、Qt 6 Widgets、gRPC++、grpc_cpp_plugin、Protobuf 和 protoc。Arch 的依赖包包括 base-devel、cmake、ninja、qt6-base、grpc、protobuf。使用运行实例的 Linux SDK，本机验证版本为 37.3.10。

```bash
ANDROID_SDK_ROOT=/path/to/sdk ./build.sh fishtank
```

把下面的 ROOT 换成含 mas-avd.json 的安装目录，N 换成实例编号。第一条命令用于已关机的实例。若实例已经无窗口运行，直接执行第二条。

```bash
ROOT=/path/to/ModAVD
N=0
"$ROOT/modavd" --root "$ROOT" start "$N" --headless
./out/linux-fishtank/modavd-fishtank --root "$ROOT" --instance "$N" --keymap ui/linux-fishtank/example.json
```

省略 --keymap 时读取实例目录 avd/mas_N.avd/modavd-keymap.json。默认只读并支持热重载。使用 --root 和 --instance 启动且未指定 --keymap 时，可添加 `--editor-cli "$ROOT/modavd"` 打开编辑器。保存通过管理器 CLI 的 keymap save 校验版本和绑定。可用以下命令检查格式。

```bash
"$ROOT/modavd" --root "$ROOT" keymap validate < ui/linux-fishtank/example.json
```

## 每个应用单独映射

[示例](example.json) 适用于横屏 1280×720、旋转 0°，同宽高比可缩放。按住 F 时，设置在画面宽度的 25%、高度的 24% 处按下，系统文件选择器在 75%、60% 处按下。桌面收到原始按键。测试时注意触点可能激活界面控件。

复制一份示例，按应用修改 application.packageName、唯一的方案 id、viewport 和 bindings。保留 enabled 总开关。已匹配包只有一套方案时自动采用。有多套时只采用属于该包的 activeProfileId，无法唯一确定就暂停。没有包名的方案不自动使用。格式沿用[实例文档](../../internal/keymap/README.md)。

## 边界

- 仅在本窗口接收输入。焦点切换由私有 ADB 的 events 日志触发，异步查询主屏 mCurrentFocus 确认，每 5 秒重新核对一次。焦点不明、失焦或画面变化会取消映射动作。ADB 通知有延迟，释放旧触点仍可能触发原界面的点击。
- 显示走 streamScreenshot 和 /dev/shm 中的 RGB888 映射，按帧复制到 Qt。输入走独立的 streamInputEvent。像素上限为 4096×2160。未验证高刷游戏延迟、实体多键冲突和所有旋转组合。
- 支持左键拖动、常用键盘映射和右键、侧键绑定。未接入 Windows 工具栏、输入法感知、guestKey、鼠标锁定和手柄。未配置的键盘键按 evdev 透传。窗口标题显示当前方案或暂停状态。
- 来源见 [NOTICE](NOTICE)。

## AOSP 窗口和本地体验包

[aosp](aosp) 包含另一种构建方式，直接将同一份按键映射和编辑器接入 AOSP Fishtank。它使用官方 Emulator 37.3.10 作为无窗口后端。该版本的 Fishtank 使用 X11 或 XWayland，精简窗口可直接用 Wayland。

在 Linux x86_64 的 QEMU 基准 f0c183f1cc7456ecd6f3607f2f47893768ae4334 上顺序应用 ModAVD 0.53.0 的 0178、0180、0185 补丁及 [linux-input.patch](aosp/linux-input.patch)。在本目录执行下面的命令，MODAVD_UPSTREAM 指向 NOTICE 中注明的 ModAVD/ModAVD 源码目录，QEMU 指向已打补丁的 external/qemu 目录。脚本从上游提取 Windows 版 Qt 组件，再应用 [Linux 适配补丁](aosp/lean/port.patch)。使用对应版本的 AOSP 依赖和无 WebEngine 的 Qt 预编译包编译 fishtank 目标并安装同名组件。该过程独立于 build.sh fishtank。

```bash
./aosp/lean/import.sh "$MODAVD_UPSTREAM" "$QEMU/android/android-ui/apps/fishtank"
```

复制 [bundle](aosp/bundle) 到可写目录，加入 fishtank/ 安装目录及 fishtank/fonts.conf、管理器 CLI modavd、精简窗口 modavd-fishtank 及其 lib/ 运行库。将管理器的 ui/flutter/assets/fonts/ 下的 GoogleSans.ttf 和 googlesans-OFL.txt 复制到 fishtank/fonts/。默认采用深色主题，用 MODAVD_THEME=light ./run.sh 切换浅色。在 sdk/ 下放入 emulator、platform-tools 和 system-images/android-37.0/default/x86_64。模板固定使用独立实例 mas_0、端口 28800 至 28802 和 ADB 28850。执行 ./run.sh，或用 ./run.sh --wayland 选择精简窗口。关闭窗口会停止该包启动的实例。

默认的 X11/XWayland 窗口复用 ModAVD 标题栏、应用标签和按键编辑器。点击标签切换应用，点 × 关闭对应 Android 任务。按 F10 或点键盘按钮，编辑打开面板时的前台应用。未配置的应用会自动创建草稿。面板贴着主窗口右侧向外展开，移动时跟随。右侧空间不足时优先放在左侧，两侧都放不下时会覆盖画面右侧。右键点击画面空白处即可添加点按，随后按键盘绑定。其他动作可从“添加控件”中选择。画面和列表都可左键选中后按键盘改键，右键删除，误删可撤销。选中时保留键名，用珊瑚色描边标记。摇杆默认使用 WASD，点任一方向的键帽即可修改。拖动键位只调整位置，等待按键时按 Esc 取消本次修改。点“保存并启用”生效。方案管理和暂停在方案旁的“⋯”菜单。F9 切换提示。暂停和提示设置对整个实例生效。模板预置设置和 com.android.documentsui 两套 F 键方案。可选的原生 Wayland 精简窗口保留底栏，没有应用标签。

## 在 Flutter 管理器中使用 AOSP 窗口

在仓库根目录执行下方命令。变量指向已安装的 AOSP 窗口目录，里面应有 fishtank、lib 和 lib64。构建脚本通过 [install.sh](aosp/install.sh) 将窗口和字体复制到管理器的 ui/fishtank/。若要随包提供中文字体，把 NotoSansCJK-Regular.ttc 和 NotoSansCJK-LICENSE.txt 放进源目录的 fonts/，或安装 Arch 的 noto-fonts-cjk。未打包中文字体时使用系统字体。

```bash
MODAVD_FISHTANK_DIR=/path/to/fishtank ./build.sh flutter
```

从管理器启动 Linux Next 实例时，有这个组件就使用无窗口后端和独立的 ModAVD 窗口。未安装组件时仍使用 SDK 自带窗口。
