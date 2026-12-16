# Cua 0.76.3 迁移与回归摘要（2026-12-16，脱敏）

- 环境：Fedora 45 KDE Plasma 6.8.4 / KWin 6.8.4 / Wayland，at-spi2-core 2.62.2，DSH 0.3.0-rc.3。
- 构建：`scripts/build-portal-driver.sh` 构建 Cua **0.76.3** 源码（tag `cua-driver-rs-v0.76.3`，commit `c41cbc0c629bcf7eafea959a6ed4919b9717eecf`），启用 `portal-input + portal-capture`；产物 `cua-driver 0.76.3`，`manifest` 的 `features` 为 `portal_capture=true, portal_input=true, wayland_native=true`，二进制 SHA256 `2464b73a8dcf4366abfc388d1e3d1b318e3290057475b7c5edb979d17b56174c`；`readelf` 无直接 `libpipewire` NEEDED。
- 安装：官方 `0.76.3-x86_64-unknown-linux-gnu` 与本地 `0.76.3-x86_64-unknown-linux-gnu-portal-capture` 并存；`packages/current` 指向 portal-capture；旧 0.73.7 官方与 portal-capture 目录保留用于回滚。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS（Cua 0.76.3、features 全 true、KWin 6.8.4 == kwin/kwin-devel、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）。
- AT-SPI（#9617 / PR #9624）：将 `org.a11y.Status.IsEnabled` 先置 false 后，在不设置 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE`、不执行 gdbus 置位的情况下启动 0.76.3 临时隔离 daemon，daemon 自动将 `IsEnabled` 置为 true，`health_report: overall ok`。
- DSH 组合包 1.1.0：
  - 隔离测试实例 web profile 安装 1.1.0，测试 Web 启动日志无兼容性禁用/错误，派生 `cua-driver mcp` 子进程；`/proc/<pid>/exe` 指向 `0.76.3-...-portal-capture/cua-driver`，环境仅含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`（无 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE`）。验证后测试 Web 已停止。
  - 主力实例 web profile 通过 `plugin_manager install_bundle` 安装 1.1.0，返回 `application: applied`；旧 0.73.7 MCP 子进程被新 0.76.3 子进程替换；主实例 `mcp__cua-driver-mcp__health_report` 返回 `✅ cua-driver 0.76.3 on linux — ok`，`binary_version` 0.76.3、`git_sha` c41cbc0…、`exe_sha256` 2464b73a…。
- 前景文本回读回归（#9638）：用 0.76.3 portal-capture daemon 打开含 `BASE:A0-` 的临时 KWrite 文件，置于 KCalc 后，通过 `delivery_mode: foreground` 向 KWrite 依次发送 `R1-`、`R2-`、`R3-`、`R4-`，每次等待约 0.8 秒后用 `get_window_state` 回读：`R1-`、`R3-`、`R4-` 出现，`R2-` 缺失（3/4）；`type_text` 返回 `effect: unverifiable`。官方 0.76.3 二进制探测亦出现丢失。结论：**#9638 在 0.76.3 上仍未消失**，关键文本继续使用 AT-SPI 语义操作/剪贴板并每次独立回读。
- 录制回归：0.76.3 portal-capture 下 `start_recording(record_video:true)` / `stop_recording` 成功；ffprobe：H.264、2880×1800、`yuv420p`、10 fps、15 帧、时长 1.5s；`ffmpeg -f null -` 解码 rc=0。原始录制与截图仅用于本地验证，已删除，不随仓库分发。
- 清理：临时 KWrite/KCalc 测试进程、测试 Web 进程、临时脚本与录制目录均已清理；测试过程中未改动主力实例历史会话。
