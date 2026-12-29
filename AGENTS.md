# ModAVD-FlutterUI 维护规矩

**简体中文** | [English](AGENTS.en.md)

<!-- AGENTS.md 和 AGENTS.en.md 逐节对应：改了其中一份，请在同一个 PR 里把另一份也改了。 -->

本仓库是 ModAVD 的独立 Flutter 桌面端前端（Windows、Linux 和 Apple Silicon 本机预览版），不包含任何 Go 后端代码。所有后端能力均通过上游 [ModAVDManager](https://github.com/ModAVD/ModAVDManager) 的标准化本机 HTTP API v1（`GET /api/info` `api_version == 1`）调用。

## 目录

- `ui/flutter/`：Flutter 桌面应用源码（Dart + Windows/Linux/macOS 原生 Runner）与测试。详细开发约定见 `ui/flutter/AGENTS.md`。
- `build-flutterui.ps1`：Windows x64 独立客户端构建脚本（输出 `out\flutterui\`）。
- `scripts/macos/build.py` 构建 Apple Silicon 本机预览版，见 [macOS 指南](docs/macos-flutter.md)。
- `build.sh`：Linux x64 独立客户端构建脚本（输出 `out/flutter-linux-x64/`）。
- `scripts/install-desktop.sh` 与 `scripts/test_install_desktop.py`：Linux 桌面快捷方式安装器与测试。

## 后端接口约束

- 严禁重新引入 Go 源码或绕过标准化 HTTP API。
- 启动与连接严格遵循上游 `ModAVDManager` 的 `internal/ui/API.md`（第三方界面连接规范）：使用 `--root <dir> --no-window` 启动管理器、扫描 `ui-*.json` 发现会话、校验 `api_version == 1` 与根目录归属、断线或 401 时重新读取状态文件重连。
- 不调用上游标记为「内部」的接口，不将令牌写入命令行参数、环境变量或日志。

## 验证

- 改 Dart 代码后在 `ui/flutter/` 运行 `flutter analyze --no-pub` 与 `flutter test --no-pub --concurrency=4`。
- 改文案后同步更新 `ui/flutter/lib/l10n/app_en.arb` 和 `app_zh.arb` 并运行 `flutter gen-l10n`。
- 改 Linux 脚本后运行 `python3 -I scripts/test_install_desktop.py`。
- 测试使用临时目录或模拟服务端，不修改生产 ModAVD 安装目录中的真实用户数据。
