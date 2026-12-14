# 05 · 验证记录（脱敏摘要）

- 验证环境：Fedora 45 KDE Plasma 6.8.4，KWin 6.8.4，Wayland（XWayland 兼容），at-spi2-core 2.62.2，DSH 0.3.0-rc.2。
- 本仓库只保留不含账户、路径或原始桌面画面的验证摘要；`evidence/` 下的文件为脱敏后的结果。

## 基础诊断

```bash
~/.local/bin/cua-driver --version
~/.local/bin/cua-driver kwin-capture status
~/.local/bin/cua-driver call health_report '{}'
gdbus call --session --dest org.cua.KWinTarget --object-path /org/cua/KWinTarget --method org.cua.KWinTarget.GetVersion
```

| 检查 | 结果 | 证据 |
|---|---|---|
| Cua Driver | 0.73.7；`doctor` 基础项通过（0.73.7 的 `doctor` 不检查 helper/捕获细节） | [evidence/verification-summary.md](evidence/verification-summary.md) |
| KWin 捕获/helper | `kwin window capture: on`；`kwin helper: loaded (protocol 2), starts with KWin`；协议版本 2 | [evidence/verification-summary.md](evidence/verification-summary.md) |
| AT-SPI | `org.a11y.Bus` 可达、`IsEnabled=true`；Firefox/Konsole/KCalc 树可读；把 IsEnabled 置 false 后，以 `is_enabled_only` 广告模式重启 Cua 会重新置 true | [evidence/verification-summary.md](evidence/verification-summary.md)、`docs/06` |
| 健康报告 | `health_report` 返回 `overall: ok`；`ax_capability`、`screen_capture_capability`、`wayland_backend` 等 pass | [evidence/verification-summary.md](evidence/verification-summary.md) |
| 原生 Wayland 操作 | 启动 KCalc（KDE 原生窗口），AT-SPI 树显示 `6×7` → `42`；使用 `delivery_mode: foreground` 经 libei 输入 | [evidence/verification-summary.md](evidence/verification-summary.md) |
| DSH MCP 提供方 | 测试 profile 与日常 profile 中安装本仓库组合包后，Cua MCP 子进程启动并具备 native Wayland 与 a11y 广告模式；`health_report: overall ok` | [evidence/verification-summary.md](evidence/verification-summary.md) |
| ScreenCast 录制 | 自定义 `portal-input + portal-capture` 构建（0.73.7）经 KDE ScreenCast 录制 14.7s；H.264 / `yuv420p` / 10 fps / 147 帧；可完整解码 | [evidence/verification-summary.md](evidence/verification-summary.md)、[evidence/recording-ffprobe.json](evidence/recording-ffprobe.json) |

## KCalc 操作复核

```bash
~/.local/bin/cua-driver call launch_app '{"name":"kcalc"}'
# 从 list_windows 取得 kcalc 的 pid/window_id 后：
~/.local/bin/cua-driver call get_window_state '{"pid":<pid>,"window_id":<window_id>}' \
  --screenshot-out-file /tmp/kcalc.png
~/.local/bin/cua-driver call run_steps '{"pid":<pid>,"window_id":<window_id>,"delivery_mode":"foreground","steps":[
  {"tool":"press_key","args":{"key":"6"}},
  {"tool":"press_key","args":{"key":"*"}},
  {"tool":"press_key","args":{"key":"7"}},
  {"tool":"press_key","args":{"key":"return"}}]}'
# get_window_state 复核：面板结果显示 42
```

## ScreenCast 录制验证

- 构建：`scripts/build-portal-driver.sh` 流程在 rootless Fedora 45 容器中启用 `cua-driver/portal-input,cua-driver/portal-capture`；产物安装为 `~/.cua-driver/packages/releases/0.73.7-x86_64-unknown-linux-gnu-portal-capture/cua-driver`，`manifest` 显示 `portal_capture=true, portal_input=true, wayland_native=true`，`readelf` 无 libpipewire NEEDED（运行时 dlopen）。
- FFmpeg：用户级静态 FFmpeg n9.1 GPL（含 libx264）安装于 `~/.local/bin/ffmpeg` 与 `~/.local/bin/ffprobe`。
- 首次执行 `cua-driver recording start $HOME/cua-rec-test --video` 时，需要在 KDE 屏幕共享对话框选择显示器并共享；`~/.config/cua-driver/screencast-video.token` 会记录授权。
- 录制 14.7 秒后 `cua-driver recording stop`；`ffprobe -count_frames`：`h264`、`2880×1800`、`yuv420p`、`10/1` fps、`147` 帧、时长 `14.7s`；`ffmpeg -f null -` 完整解码通过（`decode_ok`）。
- 录制产物与原始桌面截图仅用于本地验证，不随仓库分发；仓库只保存不含画面内容的元数据（见 `evidence/`）。

## 复现注意

- 组合包版本 1.0.3；profile 的 `file:` 依赖必须指向 tarball 的持久路径。
- 所有截图和验证输出只用于确认功能，不应包含个人桌面或其他应用内容。

