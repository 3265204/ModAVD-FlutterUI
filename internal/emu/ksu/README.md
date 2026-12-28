# KernelSU 启用与模块

负责经典引擎的 KernelSU 安装、卸载、ramdisk 证明与回退，以及 Next 引擎的 KernelSU 模块构建、库/桥接载荷准备与启动前部署。

## 入口与文件

- [service.go](service.go) / [helpers.go](helpers.go)：`Service` 依赖注入定义与通用辅助函数。
- [kernelsu.go](kernelsu.go) / [kernelsu_proof.go](kernelsu_proof.go)：经典引擎 KernelSU 的启用、清除及 ramdisk 证明校验。
- [kernelsu_next.go](kernelsu_next.go) / [kernelsu_next_bridge.go](kernelsu_next_bridge.go) / [kernelsu_next_libs.go](kernelsu_next_libs.go) / [kernelsu_next_bridge.sh](kernelsu_next_bridge.sh)：Next 引擎模块构建、执行桥脚本与原生库载荷管理。
- [stock_modules.go](stock_modules.go) 在 Linux Next 启动前核对 Digitalis 和 KernelSU。自动模式可为通过校验的 Digitalis 和用户选择的 OpenGL 加载 KernelSU，机型预设和硬件名称仍需显式开启。启动参数、模块安装和开机后验证共用这次选定的文件。
- [digitalis.go](digitalis.go) / [digitalis_guest.go](digitalis_guest.go) 核对组件摘要和每个文件。只有缺少整包清单或 Digitalis 条目时，才用官方 v1.2.5 的已知摘要作自动选择。首次安装或更换模块后冷启动，在 `zygote64` 中核对转译库和运行器。自动安装或验证失败时，[启动流程](../start.go) 可额外冷启动一次改用 Google。

## 边界

- 通过回调接收根目录、日志、ADB、启停与锁能力，不导入 `modavd/internal/emu`；何时持桥锁、重启和恢复由根包 [start.go](../start.go)、[afterboot_next.go](../afterboot_next.go) 与 [facades.go](../facades.go) 绑定。

## 验证

包内测试覆盖组件校验、模块选择和转译回退，根包测试覆盖启动流程。

```bash
go test ./internal/emu/ksu ./internal/emu
```

含 Windows 专属测试，完整验证需在 Windows 运行。
