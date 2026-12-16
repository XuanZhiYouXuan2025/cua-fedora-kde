# cua-fedora-kde

> Fedora 45 KDE Plasma 6.8.4 Wayland 的 Cua Driver 适配方案：KWin helper、AT-SPI、DSH 官方 Cua Driver MCP 提供方，以及 KDE ScreenCast 录制构建。

- 公开仓库：<https://github.com/XuanZhiYouXuan2025/cua-fedora-kde>。
- 基线：Cua Driver 0.73.7（`cua-driver-rs-v0.73.7`）；KWin 6.8.4 / Plasma 6.8.4（Fedora 45）；DSH 0.3.0-rc.3；Wayland + XWayland。
- 组合包版本：`1.0.4`（提供方 `0.3.0-rc.3`，对应 DSH 0.3.0-rc.3）；`1.0.3`（提供方 `0.3.0-rc.2`）保留在 `dist/` 供 DSH 0.3.0-rc.2 使用。
- 仓库内容为可复用的适配方案与脱敏后的验证摘要；不包含凭据、用户数据或特定机器的配置备份。

## 目录

| 路径 | 内容 |
|---|---|
| `docs/` | 架构、安装与构建、DSH 接线、录制、验证、排障与回滚 |
| `dsh-bundle/` | DSH 本地组合包源码（`@local/dsh-cua-driver-linux`）；`dist/` 存放可直接安装的 tarball |
| `kwin-helper/` | Cua KWin target helper 的构建/重建脚本，以及上游 MIT 源码（`upstream/`） |
| `scripts/` | 可复用的构建、安装与升级自检脚本（含 `portal-capture` 录制构建与 `post-upgrade-check.sh`） |
| `dist/` | 可安装产物与 SHA256；DSH profile 的 `file:` 依赖指向这里 |
| `evidence/` | 脱敏后的验证摘要与录制元数据 |

## 快速开始

1. 安装 Cua Driver 0.73.7：见 [docs/02-install-and-build.md](docs/02-install-and-build.md)。
2. 构建/安装匹配的 KWin helper 并执行 `cua-driver kwin-capture on`：见同一文档或直接运行 `kwin-helper/rebuild-kwin-helper.sh`。
3. 安装 DSH 组合包：先在测试 profile/实例验证，再安装到日常使用的 profile，见 [docs/03-dsh-integration.md](docs/03-dsh-integration.md)。
4. 如需 KDE ScreenCast 视频录制：按 [docs/04-screencast-recording.md](docs/04-screencast-recording.md) 构建带 `portal-capture` 的二进制并完成 portal 授权。
5. 安装或升级后运行 `scripts/post-upgrade-check.sh` 做基础自检；文本投递回归按 [docs/05-verification.md](docs/05-verification.md) 做独立回读验证。

## 已验证能力

- KWin 原生窗口（KCalc）操作：`delivery_mode: foreground` 经 libei 输入，`6×7=42`；KWin helper 协议 2 输入门工作。
- 窗口发现、KWin ScreenShot2 窗口截图、AT-SPI 窗口树与语义操作。
- DSH 官方 Cua Driver MCP 提供方通过本仓库组合包在 DSH web profile 中激活，`health_report: overall ok`。
- 录制能力在 0.73.7 的本地 `portal-capture` 构建上实测：14.7 秒、H.264、2880×1800、10 fps、147 帧，`ffmpeg -f null -` 解码通过；详见 `docs/05-verification.md`。
- 注意：以上是 0.73.7 基线的可用路径，不代表所有前景输入都可靠；见下方 #9638 与 [docs/05-verification.md](docs/05-verification.md)。

## 主要限制

- KDE/KWin 在 Cua 官方支持表中为 **Experimental**；helper 与运行中的 KWin ABI 精确绑定，KWin/Qt 升级后必须重建。
- 在 at-spi2-core 2.62.2 中已没有 `ScreenReaderEnabled`；DSH 组合包固定使用 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only` 并在启动时置 `IsEnabled=true`（上游 #9617 已由 PR #9624 修复，但 0.73.7 发布未包含；升级并验证后再考虑移除该覆盖）。
- 原生 Wayland 路径必须设置 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`（DSH 组合包已内置）。
- KWin 6.8 的 `ei_text` 不通过 helper input gate；armed 时非 ASCII/多布局文本可能被拒绝，可改用 `set_value` 或剪贴板。
- **前景 `type_text` 间歇静默丢字（上游 #9638，open）**：KWin 6.8 + Cua 0.73.7 下，`delivery_mode: "foreground"` 的短 ASCII `type_text` 也可能返回成功（`Typed N character(s) (via libei)`，`effect: unverifiable`）但字符未进入目标窗口；活动窗口切换和焦点恢复仍可能正常。关键文本应优先走 AT-SPI 语义操作（如 `set_value`）或剪贴板，或在每次写入后用 `get_window_state`/截图独立回读；不要只信调用成功。详见 <https://github.com/trycua/cua/issues/9638>。

## 上游跟踪

- DSH Discussion #15637（KDE Wayland 方案与社区实测）：<https://github.com/deepseek-ai/deepseek-harness/discussions/15637>
- Cua #9617（`at-spi2-core 2.62` 的 `ScreenReaderEnabled` 兼容；已由 PR #9624 修复，0.73.7 发布未包含）：<https://github.com/trycua/cua/issues/9617>
- Cua #9618（Linux 官方发布提供 `portal-capture` 构建或文档；open）：<https://github.com/trycua/cua/issues/9618>
- Cua #9638（KWin 前景 `type_text` 间歇静默丢字；open；含裁剪帧与脱敏试验日志评论）：<https://github.com/trycua/cua/issues/9638>

## 录制（KDE ScreenCast）

- 官方 0.73.7 Linux 发布二进制不含 `portal-capture`；使用 `scripts/build-portal-driver.sh` 在 rootless Fedora 45 容器中构建 `portal-input + portal-capture` 版本，再用 `scripts/install-portal-driver.sh` 保留官方目录并原子切换 `current`。
- 录制还要求带 `libx264` 的 `ffmpeg`；`scripts/install-ffmpeg-user.sh` 安装用户级静态 FFmpeg/ffprobe 到 `~/.local/bin`。
- 首次录制会弹出 KDE 屏幕共享对话框，需在 60 秒内选择显示器并共享；实际帧率 10 fps、仅单显示器、无音频。完整步骤与回滚见 [docs/04-screencast-recording.md](docs/04-screencast-recording.md)。

## 备份与回滚

- 在安装或切换前，自行备份 DSH profile 的配置与锁文件、`~/.config/kwinrc` 以及 `~/.local/share/applications/ai.cua.driver.desktop`。
- 组合包、KWin helper 与 Cua Driver 二进制的回滚步骤见 [docs/06-troubleshooting-and-rollback.md](docs/06-troubleshooting-and-rollback.md)。

## 来源与许可

本仓库原创的文档、脚本、配置与组合包采用 MIT License，见 [LICENSE](LICENSE)。`kwin-helper/upstream/` 为 trycua/cua（tag `cua-driver-rs-v0.73.7`）的 MIT 源码副本，已附其 `LICENSE.md`；其他第三方组件的许可与来源见 [SOURCE.md](SOURCE.md)。
