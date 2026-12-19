# Cua 0.77.0 + KWin 6.8.4-3 迁移与回归摘要（2026-12-19，脱敏）

- 环境：Fedora 45 KDE Plasma 6.8.4 / KWin 6.8.4-3.fc45 / Wayland，at-spi2-core 2.62.2，DSH 0.3.0-rc.4。
- 系统更新：KWin 与 kwin-devel 由 6.8.4-2.fc45 更新为 6.8.4-3.fc45（运行中 KWin 已重启）；按 `kwin-helper/rebuild-kwin-helper.sh` 用 0.77.0 helper 源码重建并安装，`kwin helper: loaded (protocol 2)`、GetVersion 2。
- helper 源码对比：0.77.0 与 0.76.3 的 `kwin_target_helper.cpp`、CMake、README 相同，仅 `tests/driver_test.py` 将 MCP 启动参数改为 `cua-driver mcp --legacy-mcp`。
- 官方二进制：`cua-driver 0.77.0` 的 manifest 为 `wayland_native=true, portal_input=true, portal_capture=false`（官方 Linux 仍缺录制 feature，#9618 open），SHA256 `d78d0ab9e28a86d7929825ef5cac678cb1548d68160c799a690ce628ba3b8a21`；临时隔离 daemon `health_report: overall ok`、AT-SPI `IsEnabled=true`。
- 构建：`scripts/build-portal-driver.sh` 从 tag `cua-driver-rs-v0.77.0`（commit `ea6ca39d49e3337f21ac71e08587926f2393f55d`）构建 `portal-input + portal-capture`，产物 `cua-driver 0.77.0`、features 全 true、SHA256 `a8c5079c8c16b26e3d7e10967bb01d5f6268dce72e13e1bc3afae4aaff6d3d2b`，`readelf` 无直接 `libpipewire` NEEDED。
- 安装：官方 `0.77.0-x86_64-unknown-linux-gnu` 与本地 `0.77.0-x86_64-unknown-linux-gnu-portal-capture` 并存；`packages/current` 指向 portal-capture；0.76.3 与 0.73.7 历史目录保留用于回滚。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS（Cua 0.77.0、features 全 true、KWin 6.8.4 == kwin/kwin-devel、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）。
- MCP 工具面：裸 `cua-driver mcp` 只列 4 个 packed 工具（`apps`/`computer`/`browser`/`recording`）；`cua-driver mcp --legacy-mcp` 列 66 个 legacy 工具（含 `get_window_state`/`run_steps`/`type_text`/`health_report`/`start_recording` 等）。
- 组合包 1.1.2：`dist/local-dsh-cua-driver-linux-1.1.2.tgz`，SHA256 `65428f3a6b06f10b831026aa62a8587d4b32dcee12d9d7614eca805fe10cb189`；`cordis.patch.yml` 固定 `cua-driver mcp --legacy-mcp`；`scripts/ci-check.sh` 与 `scripts/check-versions.sh` PASS。
- 测试实例：web profile 安装 1.1.2；`--dump-config` exit 0、stderr 空；Web 启动日志无禁用/跳过/不兼容/错误；派生 `cua-driver mcp --legacy-mcp` 子进程，exe 指向 `0.77.0-...-portal-capture/cua-driver`，环境仅含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`；验证后已停止。
- 录制回归：0.77.0 portal-capture 临时 daemon 的 `start_recording(record_video:true)` / `stop_recording` 成功；`ffprobe`：H.264、2880×1800、`yuv420p`、10 fps、15 帧、1.5s；`ffmpeg -f null -` 解码通过；原始录像已删除，不随仓库分发。
- 前景文本回读回归（#9638）：0.77.0 二进制首次前景输入触发 KDE Portal“远程控制权限请求”，用户允许后持久 token 更新；重新启动干净 daemon/窗口后，打开含 `BASE:A0-` 的临时 KWrite 文件，点击编辑区聚焦并置于 KCalc 之后，以 `delivery_mode: foreground` 依次发送 `R1-`、`R2-`、`R3-`、`R4-`，每次约 0.9 秒后用 `get_window_state` 回读：`R1-` 缺失，`R2-`、`R3-`、`R4-` 出现（3/4）；`type_text` 均返回 `Typed 3 character(s) (via libei)`、`effect: unverifiable`。结论：**#9638 在 0.77.0 上仍未消失**（首个 token 丢失），关键文本继续使用 AT-SPI 语义操作或剪贴板并每次独立回读。
