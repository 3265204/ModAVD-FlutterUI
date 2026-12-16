# ModAVD 管理器 · 开发约定

这里是准备合入 ModAVD 上游的 Windows Flutter 界面，不是独立启动器。不要另建品牌、发布流程或项目许可证。保留随包字体和依赖的许可声明。向上游提 PR 或公开发布须先得到用户同意。

## 集成边界

- 正常入口是安装目录的 `ModAVD.exe`。Go 管理器启动同包的 `ui/flutter/modavd_fluent.exe` 并交接会话。保留父进程、目录和会话校验。手动连接与断开只属于独立诊断模式。
- 改启动流程先对照 `../../cmd/modavd-gui/frontend_windows.go` 和 `lib/domain/manager_launch.dart`。沿用 Go 协议；`lib/backend.dart` 统一加 `/api` 前缀，调用方传 `/instances` 等相对路由。
- 更新实装前须确认授权、前端已退出且旧版可回退。只替换 `ui/flutter/`，不动 Go 程序、SDK、实例、已装应用、配置或桌面快捷方式。

## 代码与界面

- 在 `lib/domain/` 将响应转为有类型的状态，在 `lib/application/` 编排操作，按功能放入 `lib/features/`。用稳定的实例 ID 和状态码判断逻辑，不用列表位置或翻译后的文字。
- 新文案同步更新 `lib/l10n/app_en.arb` 和 `app_zh.arb`，用同名键和带类型的占位符。运行 `flutter gen-l10n` 并提交生成结果，不手改 `lib/l10n/generated/`。
- 普通界面显示状态和可执行的下一步，不直接弹出 JSON。缺值不冒充零值。保留键盘焦点提示，鼠标操作不残留焦点框。
- 复用现有动效组件，尊重系统减少动画设置。首页选中行和右侧详情共用时间线，避免套用较长的设置页转场。检查连续切换、反向切换和最终状态。

## 验证

在当前 ui/flutter 目录执行。整包内 Go 和 Flutter 的构建入口是仓库根目录的 build-flutterui.ps1。首次使用或依赖变化后先运行 `flutter pub get`。

- 改 Dart 代码：`flutter analyze --no-pub`，再按改动运行相关测试，如 `flutter test --no-pub test/manager_launch_test.dart`。全量测试用 `flutter test --no-pub`。
- 预览动效：`flutter run -d windows -t tool/motion_preview.dart` 使用模拟数据，无需启动模拟器。未经授权不操作真实实例。
- 只改文档时核对路径、命令和差异即可。分别说明本地检查、预览、实机验证和 CI 的结果；没执行的不要报通过。

## Git 提交

遵循 [Conventional Commits 1.0.0](https://www.conventionalcommits.org/en/v1.0.0/)。标题写成 `<type>(<scope>): <description>`；范围可省略，英文冒号后留一个空格。类型用小写，短句写清具体变化，不用 `update`、`WIP` 等空泛标题。

- `feat` 新功能，`fix` 修复缺陷，`refactor` 不改变行为的重构，`perf` 性能优化。
- `docs` 文档，`test` 测试，`build` 构建与依赖，`ci` 持续集成，`chore` 其他维护。
- 正文和页脚可选，各与前段空一行。仅当确实破坏兼容性时，在冒号前加 `!` 并在标题说明不兼容点，或写 `BREAKING CHANGE: <影响与迁移方式>` 页脚。

```text
fix(explorer): synchronize row selection and inspector motion
feat(settings): show bundled font licenses
docs: document agent and commit conventions
```

直接在现有本地 `flutterui-integration` 工作。先看 `git status -sb` 和暂存区，逐项核对差异，只暂存和提交自己负责的改动。不要覆盖他人工作，不提交本地进度、日志、凭据或构建产物。

每完成一个可验证的小改动，先在本地提交，再以快进方式推送到 `origin/flutterui-integration` 并核对远端包含该提交。禁止空提交、强推或改写历史。若远端领先，先核对差异，不覆盖远端。
