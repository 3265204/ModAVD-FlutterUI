# ModAVD FlutterUI

**简体中文** | [English](README.en.md)

[ModAVD](https://github.com/ModAVD/ModAVD) 的独立 Flutter 桌面端前端（Windows、Linux 和 Apple Silicon 本机预览版），不包含 Go 后端代码，完全通过上游 [ModAVDManager](https://github.com/ModAVD/ModAVDManager) 的标准化本机 HTTP API v1（`GET /api/info` `api_version: 1`）与管理器通信。

## 连接方式（标准化 HTTP API v1）

本前端按上游 `ModAVDManager` 的[第三方界面接入规范](https://github.com/ModAVD/ModAVDManager/blob/main/internal/ui/API.md#%E7%AC%AC%E4%B8%89%E6%96%B9%E7%95%8C%E9%9D%A2%E6%80%8E%E4%B9%88%E8%BF%9E%E6%8E%A5)工作：

1. **启动与发现**：支持通过 `--root <ModAVD目录>` 启动、自动识别同目录或 `<根目录>/ui/flutter/` 旁的 ModAVD 安装，或在启动页自动扫描本机正在运行的 `ui-*.json` 会话（Windows：`%LOCALAPPDATA%\ModAVD`；Linux：`$XDG_CACHE_HOME/ModAVD` 或 `~/.cache/ModAVD`，macOS 使用 `~/Library/Application Support/ModAVD`）一键连接。若目标根目录尚未运行管理器，会自动以 `<管理器> --root <目录> --no-window` 拉起。
2. **协议校验**：连接后通过 `GET /api/info` 校验 `api_version == 1` 与根目录归属，并在所有请求中携带 `Cookie: modavd_ui_<port>=<token>` 与 `Origin: http://127.0.0.1:<port>`，同时校验本机监听进程归属。
3. **自动重连**：当事件流断开、返回 401/403 或上游管理器因更新重启更换端口和令牌时，自动重新扫描 `ui-*.json` 无缝重连。

## 自定义分辨率

连接的管理器在 `GET /api/info` 中返回 `custom_resolution: true` 时，新建实例的「显示与数据盘」以及单台实例的高级设置中，分辨率都可选「自定义」。连接旧管理器时仍可选 720p 和 1080p 预设。

按横向画布输入宽高，例如 1600×900。宽高均为 160 到 4096 的偶数，宽度不小于高度。需要竖屏时请改方向。修改在下次冷启动时生效。单独改 DPI 或方向会保留宽高。要恢复预设，选回 720p 或 1080p 并保存即可。

## 单 CCD 绑核

支持此功能的 Windows x64 和 Linux x64 新引擎管理器会在实例配置中返回 `ccd_affinity` 和本机可选的共享三级缓存组。在「配置 → 性能 → 高级设置」或经典界面的性能区选择默认、关闭、自动均衡或指定组。手动和均衡只调度虚拟核线程，Windows 使用 WHPX，Linux 使用 KVM。组号来自本机，换机后请核对处理器范围。切换到默认或离开默认时，关机后再启动实例。运行时可在高级设置中点「刷新」核对实际组号和线程数。

旧版管理器没有返回这个字段时隐藏入口。换电脑后如果原选择不可用，可以改回默认。

## 构建与测试

使用 [scripts/flutter-sdk.env](scripts/flutter-sdk.env) 固定的 Flutter 版本。

### macOS

参见 [Apple Silicon 本机预览版](docs/macos-flutter.md)。连接独立的 Manager 即可管理 Next 实例、添加安卓游戏和导出 Maa 连接。PlayCover 识别仅用于选择游戏，登录状态和本地存档留在原应用。

### Windows

```powershell
# 静态检查与全量测试
Push-Location ui/flutter
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=4
Pop-Location

# 构建独立 Windows 发行目录（输出 out\flutterui\）
.\build-flutterui.ps1
```

### Linux

需要 `clang`、`cmake`、`ninja-build`、`pkg-config`、`libgtk-3-dev`、`liblzma-dev`：

```bash
cd ui/flutter
flutter config --no-analytics --enable-linux-desktop
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=4
cd ../..

# 构建独立 Linux x64 发行目录（输出 out/flutter-linux-x64/）
./build.sh
```

在 Linux 发行包目录中可运行 `./install-desktop.sh` 安装桌面快捷方式（`./install-desktop.sh --uninstall` 卸载）。

## 许可

本项目采用 [Apache-2.0](LICENSE) 许可，第三方声明见 [NOTICE](NOTICE)。
