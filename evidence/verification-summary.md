# 验证摘要（脱敏）

- 环境基线：Fedora 45 KDE Plasma 6.8.4 / KWin 6.8.4 / Wayland，at-spi2-core 2.62.2，Cua Driver 0.73.7，DSH 0.3.0-rc.2。
- KWin 捕获已开启，Cua KWin target helper 加载成功（协议 2，随 KWin 启动）。
- AT-SPI：`org.a11y.Status.IsEnabled=true`，KCalc（KDE 原生 Wayland 窗口）的 AT-SPI 树可读；使用 `delivery_mode: foreground` 经 libei 输入 `6 * 7`，结果显示 `42`。
- Cua Driver：`health_report` 返回 `overall: ok`；`ax_capability`、`screen_capture_capability`、`wayland_backend` 等检查通过。
- DSH MCP：官方 `@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp@0.3.0-rc.2` 配合本仓库组合包（1.0.3）可启动并提供 Cua MCP 工具。
- DSH 0.3.0-rc.3 复验：组合包 1.0.4（提供方 `0.3.0-rc.3`）在隔离测试 profile 中启动无兼容性禁用，`cua-driver mcp` 子进程启动且环境正确；组合包 1.0.3（提供方 0.3.0-rc.2）会被 DSH 0.3.0-rc.3 禁用。
- DSH 0.3.0-rc.4 复验（2026-12-17）：组合包 1.1.0（提供方 0.3.0-rc.3）会被 DSH 0.3.0-rc.4 禁用；升级为组合包 1.1.1（提供方 0.3.0-rc.4）后，测试实例与主力依赖镜像启动无兼容性禁用，`--dump-config` 正常，`cua-driver mcp` 子进程指向 0.76.3 portal-capture 且环境仅含 Wayland 变量。
- ScreenCast 录制：使用同时启用 `portal-input` 与 `portal-capture` 的本地 0.73.7 构建，在用户完成 KDE 屏幕共享授权后录制 14.7 秒；H.264、2880×1800、`yuv420p`、10 fps、147 帧；`ffmpeg -f null -` 完整解码通过。详见同目录下 `recording-ffprobe.json` 与 `recording-build-manifest.json`。
- 本仓库不保存原始屏幕录像、桌面截图、进程 PID、用户绝对路径或具体账户信息。

