# ModAVD FlutterUI · 开发约定

这里是 ModAVD 的独立 Flutter 桌面端界面（Windows、Linux 和 Apple Silicon 本机预览版），通过上游 `ModAVDManager` 的标准化本机 HTTP API v1（`api_version: 1`）与管理器后端通信。保留随包字体和依赖的许可声明。

## 集成边界

- 不自带 Go 后端，不依赖父进程管道或私有引导协议。
- 严格遵循上游 `ModAVDManager` 的第三方界面接入规范：通过 `--root <dir> --no-window` 启动目标根目录中的 `ModAVD.exe` / `modavd-gui` / [macOS HTTP Manager](../../docs/macos-flutter.md)，扫描 `ui-*.json` 发现并校验本机监听进程与根目录归属，通过 `GET /api/info` 校验 `api_version == 1`，断线或 401 时重新扫描 `ui-*.json` 自动重连。
- `lib/backend.dart` 统一加 `/api` 前缀，调用方传 `/instances` 等相对路由。

## 代码与界面

- 在 `lib/domain/` 将响应转为有类型的状态，在 `lib/application/` 编排操作，按功能放入 `lib/features/`。用稳定的实例 ID 和状态码判断逻辑，不用列表位置或翻译后的文字。
- 新文案同步更新 `lib/l10n/app_en.arb` 和 `app_zh.arb`，用同名键和带类型的占位符。运行 `flutter gen-l10n` 并提交生成结果，不手改 `lib/l10n/generated/`。
- 普通界面显示状态和可执行的下一步，不直接弹出 JSON。缺值不冒充零值。保留键盘焦点提示，鼠标操作不残留焦点框。
- 复用现有动效组件，尊重系统减少动画设置。首页选中行和右侧详情共用时间线，避免套用较长的设置页转场。检查连续切换、反向切换和最终状态。

## 验证

在当前 `ui/flutter` 目录执行。独立客户端构建入口是仓库根目录的 `build-flutterui.ps1`（Windows）、`build.sh`（Linux）和 `scripts/macos/build.py`（macOS）。首次使用或依赖变化后先运行 `flutter pub get`。

- 改 Dart 代码：`flutter analyze --no-pub`，再运行相关测试或全量测试 `flutter test --no-pub --concurrency=4`。
- 预览动效：`flutter run -d windows -t tool/motion_preview.dart` 使用模拟数据，无需启动模拟器。

## Git 提交

遵循 [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)。标题写成 `<type>(<scope>): <description>`；范围可省略，英文冒号后留一个空格。类型用小写，短句写清具体变化。
