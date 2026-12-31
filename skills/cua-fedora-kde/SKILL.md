---
name: cua-fedora-kde
description: 在 Fedora KDE Wayland 上使用与维护 Cua Driver 0.91.0 + DSH 官方 provider 适配，含升级自检、录制与 #9638 回读纪律
whenToUse: 在本机 Fedora KDE Wayland 用 Cua/DSH computer-use 控制桌面、升级 Cua/KWin/DSH、排查输入/截图/录制问题，或判断是否该改用 kwin-mcp 等隔离方案时
---

# cua-fedora-kde — 真实桌面前景控制与可靠性边界

本技能对应仓库 `cua-fedora-kde`：Cua Driver 0.91.0 + DSH 0.3.0-rc.4 官方 provider（组合包 1.1.9，固定 `mcp --legacy-mcp`）的 KDE Wayland 适配。

## 先检查，再操作

- 升级 Cua/KWin/DSH 或出现异常时先运行：`scripts/post-upgrade-check.sh --strict`（录制场景加 `--recording`）。它会检查 Cua 版本与 manifest、KWin/kwin-devel 版本是否一致、KWin helper protocol 2、`health_report` 与 AT-SPI。
- 记录：`scripts/post-upgrade-check.sh` 不测试前景文本投递，必须按 `docs/05-verification.md` 做独立回读。
- 版本只在 `versions.env` 里改；改完运行 `scripts/check-versions.sh`。

## 桌面控制纪律

- **不要只信 `type_text` 的“成功”返回**（上游 #9638，0.86.0 起已修复并本机验证）：KWin 6.8 + Cua 0.76.x/0.77.x/0.79.x/0.83.0/0.84.1/0.85.0 仍可能返回 `Typed N character(s)` 但文本未写入（上游 #9638 已由 #10238 修复并关闭，修复提交 `4eeb48a` 位于 0.85.1 tag、不在 0.85.0 中；0.85.0 本机复测仍丢字，见仓库 docs/05）；2026-12-19 在让出屏幕并关闭鼠标后经主力 MCP 复测 0.77.0 仍为 2/4（上一轮 3/4）；2026-12-20 复测 0.79.0：KWrite 刚聚焦一轮 4/4，KCalc 置前（KWrite 非活动）后 2/4（`S3-`/`S4-` 丢失）；2026-12-22 复测 0.83.0：KWrite 非活动时一轮 0/4，`bring_to_front` 后一轮 4/4；2026-12-23 复测 0.84.1：KWrite 非活动时新 token `S1-`–`S4-` 一轮 0/4，`bring_to_front` 后 `P1-`–`P4-` 一轮 4/4；2026-12-24 复测 0.85.0（不含 #10238 修复）：KWrite 非活动时 `S1-`–`S4-` 回读 2/4、`U1-`–`U4-` 回读 3/4，仍会丢字。**2026-12-26 复测 0.86.0（含 #10238 `kwin_input_ready.rs`）：KWrite 非活动时 `S1-`–`S4-`、`T1-`、`U1-`–`U4-` 共 9/9 写入，全部 `effect: confirmed` 并附 `value_readback`，修复已验证。** **2026-12-29 复测 0.87.0：同样 9/9 写入、全部 `effect: confirmed` 带 `value_readback`，未回退；带 `element_token` 时改走 targeted AT-SPI（`route: accessibility`）。** **2027-01-01 复测 0.91.0：KWrite 非活动时 foreground `type_text` 4/4 写入、全部 `effect: confirmed`，回读一致，未回退。** 统计/使用前仍先确认目标编辑区具有内部焦点（未聚焦时可 0/4）。关键文本优先用 AT-SPI 语义操作（如 `set_value`）或剪贴板；必须用前景 `type_text` 时，每次写入后用 `get_window_state`/截图独立回读并校验。
- KWin 6.8 的 `ei_text` 不经过 helper input gate；非 ASCII、多布局或 IME 文本可能被拒绝/错误，优先 `set_value` 或剪贴板，并回读验证。
- 这条路径是**真实桌面的前景定向输入**（helper 门控），不是后台原始输入。需要隔离/不打扰用户桌面的任务用 kwin-mcp 虚拟会话（`session_start`），不要把 Cua 当后台输入用。
- 元素坐标/窗口身份来自 KWin/AT-SPI；后台窗口可尝试 AT-SPI `element_act` 语义动作，但指针/键盘会作用于真实桌面焦点，操作前确认不要干扰用户。
- 多显示器/录制需要 portal 授权；官方 **0.91.0** Linux 构建已含 `portal-capture`（`features.portal_capture=true`），无需本地构建。0.86.0 及更早的官方构建 `portal_capture=false`，用 `scripts/build-portal-driver.sh` + `scripts/install-portal-driver.sh` 构建安装。

## KWin helper 与升级

- helper 与运行中 KWin ABI 精确匹配。KWin/Qt 升级后：注销/重新登录，然后运行 `kwin-helper/rebuild-kwin-helper.sh`；脚本会在运行中 KWin、`kwin` 与 `kwin-devel` 版本不一致时拒绝构建（除非显式 `--force`）。
- 卸载/回滚 helper：`scripts/uninstall-kwin-helper.sh --dry-run` 先看动作，确认后运行 `scripts/uninstall-kwin-helper.sh`。
- 录制二进制切换/回滚：`scripts/install-portal-driver.sh --rollback`；组合包按 `versions.env` 与 `scripts/check-versions.sh` 保持版本一致。
- Cua ≥ 0.76.1（当前基线 0.91.0）已包含 PR #9624，DSH 组合包 1.1.x 不再设置 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only` 或启动时用 gdbus 改 `org.a11y.Status.IsEnabled`；旧 Cua 0.73.7 请用旧组合包 1.0.4。Cua 0.77.0+ 的裸 `cua-driver mcp` 默认只暴露 packed 工具面（4 个工具），DSH 组合包 1.1.9 固定 `mcp --legacy-mcp`（保留 legacy 工具；0.91.0 实测 42 个，较 0.87.0 的 38 个新增 `active_context`/`browser_window_tabs`/`screen_lock`/`select_browser_tab`，`drag` 支持多点多段 `path`）。
- 安装/升级 DSH 组合包前先备份 profile 并先在测试 profile 验证；不要用本地目录 link 安装（见 `docs/06-troubleshooting-and-rollback.md`）。
