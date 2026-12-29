# 开机后客体设置

负责开机后对 Android 客体系统执行的各类调优与设置：应用保活、联网检测、静默通知与通知音、Vulkan/GLES 渲染模式、屏幕方向、预装应用停用，以及 GLES 3.2 图形能力开关。

## 入口与文件

- [service.go](service.go)：`Service` 汇总并连接各项开机后客体设置能力。
- [app_keepalive.go](app_keepalive.go) / [captive_portal.go](captive_portal.go) / [quietnotifs.go](quietnotifs.go) / [notifysound.go](notifysound.go)：应用保活、联网门户检测、通知静默与默认通知音关闭。
- [vkmode.go](vkmode.go) / [renderer.go](renderer.go) / [gles32.go](gles32.go)：Vulkan 模式、GLES/软件渲染检测及记录过期判定，以及 `GLES32Service` 客体 GLES 3.2 能力检查与切换。
- [orientation.go](orientation.go) / [runtime.go](runtime.go) / [preinstalled.go](preinstalled.go)：屏幕方向与运行中画布调整、客体回写/气球/忙等预算、两代引擎预装应用停用清单。
- [refresh.go](refresh.go) 和 [refresh_mode.go](refresh_mode.go) 按本次启动的 Next 虚拟屏刷新率设置整个实例。高于 60 Hz 时同步 Android 最低和峰值刷新率并固定本轮显示调度。Android 单独重启后只在两项读数仍与本次启动的受管值一致时恢复运行时策略。调回 60 Hz 或更低并冷启动会恢复仍由管理器控制的原设置。应用自己控制的逻辑和绘制频率保持不变。
- [game_performance.go](game_performance.go) 和 [game_batch.sh](game_batch.sh) 在完成刷新率同步后按实例偏好选择 Android 游戏模式。只处理主用户的第三方游戏，要求原系统提供性能模式且没有强制降分辨率或帧率干预。切换前先将安装标识和待完成状态写入客体，写入后回读模式。管理器无需驻留，关闭后在下次开机恢复。没有开启过的实例不会运行游戏模式命令。

刷新率备份保留在同一实例的 Android 设置中。新记录包含原值和管理器上次写入的值。更新期间另存目标值，若中断，可在下次冷启动核对原状态、只写入峰值或全部写入这三种情况。其他程序改了其中一项时保留两项及备份。旧记录只有原值，当前值与原值不同便无法证明归属，管理器会记录未同步并停止改写。旧版仍在使用时，建议先用旧版调回 60 Hz 并冷启动完成恢复，再升级。用户再次选择相同值时，系统无法区分写入来源。

## 边界

- 不决定重启顺序、就绪时机或宿主 GPU 启动环境（宿主环境在 [hostlaunch](../hostlaunch/)）；用户标题栏旋转在根包 [window_orientation.go](../window_orientation.go) 核对启动身份后传入本包。

## 验证

```bash
go test ./internal/emu/guesttune
```

包含 Windows 专属测试（`*_windows_test.go`），完整验证需在 Windows 运行。
