# 06 · 排障与回滚

## 常见问题

### 1. KDE 上 AT-SPI 树为空或 `atspi_tree_empty`

- 检查 `gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus --method org.freedesktop.DBus.Properties.Get org.a11y.Status IsEnabled`。
- `at-spi2-core 2.62.2` 只有 `IsEnabled`，没有 `ScreenReaderEnabled`；**Cua 0.76.1+ 已包含 PR #9624**，会自动启用它；组合包 1.1.x 已移除启动时的 `is_enabled_only` 与 gdbus 置位步骤。
- 旧 Cua 0.73.7 + 组合包 1.0.4 仍使用 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only` 与 gdbus 显式置 `IsEnabled=true`；升级到 0.91.0 后不要再套用该 workaround。
- 不要只依赖 `cua-driver doctor` 的 `AT-SPI bus reachable` 或 `ax_capability`；实测树可读才算通过。
- 停止 Cua 不会恢复 `IsEnabled`；会话内可显式 Set false（会影响依赖 AT-SPI 的其他应用）。

### 2. DSH 安装组合包后 `Cannot find package ...cua-driver-mcp`

- 这是用本地目录 link 安装组合包导致的：pnpm 不会安装被链接目录的 `dependencies`。
- 修复：用 `npm pack` 生成 tarball（放在持久路径），再用 `plugin_manager install_bundle` 或 `dsh plugin ... add <tgz>` 安装。
- 不要把 tarball 放临时目录；profile 的 `pnpm-lock.yaml` 会记录 `file:` 路径。
- 组合包 1.1.9 面向 Cua 0.91.0（≥ 0.76.1）并固定 `mcp --legacy-mcp`；1.1.8 面向 Cua 0.87.0；1.1.7 面向 Cua 0.86.0；1.1.6 面向 Cua 0.85.0；1.1.5 面向 Cua 0.84.1；1.1.4 面向 Cua 0.83.0；1.1.3 面向 Cua 0.79.0；1.1.2 面向 Cua 0.77.0；旧 1.1.1 面向 Cua 0.76.3；旧 Cua 0.73.7 继续使用组合包 1.0.4。混合版本会导致 MCP 工具面缺失或 AT-SPI/无障碍断言失败。

### 3. `kwin helper: not installed` 或 `installed but not loaded`

- 确认 `.so` 在 `/usr/lib64/qt6/plugins/kwin/effects/plugins/`，运行中 KWin 与 `kwin-devel` 版本精确一致。
- KWin 升级后必须重建：`kwin-helper/rebuild-kwin-helper.sh`；脚本会在运行中 KWin、`kwin`、`kwin-devel` 版本不一致时拒绝构建（先注销/重登；`--force` 可显式覆盖）。
- 如果 `dnf install kwin-devel` 升级了磁盘上的 KWin，而桌面上还是旧进程，需要注销或重新登录后再次 `cua-driver kwin-capture on`。
- 不要复制其他 KWin/Qt 版本构建的 `.so`；加载器会拒绝。

### 4. 原生 Wayland 窗口不可见/仍只看到 XWayland 窗口

- 确认拥有 runtime 的进程设置了 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`（`cua-driver mcp` 自己拥有 runtime；`serve` 则需要启动该 daemon 时设置）；0.87.0 起在 KDE 等已验证合成器上默认开启 native Wayland，该变量冗余但无害。Cua 0.77.0+（当前 0.91.0）下 DSH 必须使用 `mcp --legacy-mcp`，否则默认 packed 工具面只有 `apps`/`computer`/`browser`。
- DSH 组合包已内联该变量；直接 CLI 测试时需在 shell export 后启动对应进程。

### 5. 前景输入被拒绝或录制不可用

- 前景原始输入需要 helper 已加载且 `kwin-capture on`；`foreground_unavailable` 通常是没有 helper 或没有开启开关。
- KWin 6.8 的 `ei_text` 不经过输入门；armed 时 Cua 只按当前布局发送按键码，非 ASCII/多布局文本可能失败；改用 `set_value` 或剪贴板粘贴。
- 视频录制需要 `portal-capture` feature（0.91.0 官方构建已含；0.86.0 及更早需本地构建）、ffmpeg、xdg-desktop-portal ScreenCast 授权和用户选择显示器；细节与失败排查见 `04-screencast-recording.md`。
- 若 portal PermissionStore 中有 screenshot 的 Deny，`kwin-capture on` 可能保持关闭；需要用户授权或清理 Deny（`cua-driver kwin-capture on --override-portal-deny` 是显式覆盖选项，慎用）。

### 6. `type_text` 报告成功但目标文本未出现（上游 #9638）

- 现象：`delivery_mode: "foreground"` 的 `type_text` 返回 `Typed N character(s) (via libei)`（`effect: "unverifiable"`），但目标窗口文本没有变化；通常没有 `input_interrupted`。KWin 6.8 + Cua 0.73.7/0.76.x/0.77.x/0.79.x/0.83.0/0.84.1/0.85.0 上短 ASCII 也可能发生；上游 #9638 已由 #10238 修复并关闭，修复提交 `4eeb48a` 位于 0.85.1 tag、自 0.86.0 起包含（源码含 `kwin_input_ready.rs`）；**0.86.0 本机 2026-12-26 复测已验证修复：KWrite 非活动时 9/9 写入、`effect: "confirmed"` 并附 value_readback**；**0.87.0 本机 2026-12-29 复测未回退（同样 9/9）；0.91.0 本机 2027-01-01 复测未回退（4/4）**（0.85.0 及更早见 05-verification），属于上游 <https://github.com/trycua/cua/issues/9638>，不是布局拒绝。
- 与 `foreground_unavailable` 区分：后者通常是 helper/input gate 未加载、目标窗口无效或当前布局没有对应键（尤其 `ei_text` 不经过 gate 时的非 ASCII 文本）；按第 5 节与 [05-verification.md](05-verification.md) 检查。
- 缓解：关键文本优先用 AT-SPI 语义操作（如 `set_value`）或剪贴板粘贴；必须走前景键盘输入时，每次写入后用 `get_window_state`（或截图/录屏）独立回读并重试/报错，不要只信调用成功；升级 Cua 后按 [05-verification.md](05-verification.md) 回归。

### 7. `kwin-capture off` 被拒绝

- 如果有 helper input gate 正在使用（操作中），先等待操作结束；`off` 会先 `CloseInput`，成功后才卸载与删配置。

## 回滚

### DSH profile

1. 在安装/升级前备份当前 profile 的 `package.json`、`pnpm-lock.yaml`、`pnpm-workspace.yaml`、`cordis.patch.yml`、`cordis.yml`。
2. 移除组合包：在 DSH 会话中调用 `plugin_manager remove_bundle`（`target=@local/dsh-cua-driver-linux`），或使用 CLI：

```bash
# 按你的 DSH 安装布局使用对应启动脚本/命令：
start_script plugin --profile web remove @local/dsh-cua-driver-linux
```

3. 若需要回退到旧版本，可恢复备份的 profile 文件并重启对应的 DSH 会话/Web 进程。

### KWin helper 与捕获开关

```bash
scripts/uninstall-kwin-helper.sh --dry-run   # 先查看动作
scripts/uninstall-kwin-helper.sh            # 关闭 kwin-capture、卸载 effect、清 kwinrc 键与 desktop entry，并移除 helper
# 等价手工：~/.local/bin/cua-driver kwin-capture off && sudo rm -f /usr/lib64/qt6/plugins/kwin/effects/plugins/cua_kwin_target_helper.so
# 如需要，恢复提前备份的 ~/.config/kwinrc 与 ~/.local/share/applications/ai.cua.driver.desktop
```

### Cua Driver 二进制

- 官方 0.91.0、0.87.0（均已含 `portal-capture`）与 0.86.0 的 `portal-capture` 本地构建并存于 `~/.cua-driver/packages/releases/`，旧 0.85.0、0.84.1、0.83.0、0.79.0、0.77.0、0.76.3 目录保留作历史回滚；通过切换 `~/.cua-driver/packages/current` 符号链接选择（详见 `04-screencast-recording.md`）；`scripts/install-portal-driver.sh --rollback` 可切回官方目录。
- 若完全移除：先确认没有 MCP/daemon 在使用，再删除 `~/.local/bin/cua-driver` 与 `~/.cua-driver`（如果未运行过 `cua-driver connect`，不会改其他 Agent 的配置）。

### AT-SPI

```bash
gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus \
  --method org.freedesktop.DBus.Properties.Set org.a11y.Status IsEnabled '<false>'
```

## 备份建议

- 在变更前，将 DSH profile 文件、`~/.config/kwinrc`、`~/.local/share/applications/ai.cua.driver.desktop` 备份到只有你能访问的位置。
- `~/.cua-driver/packages/` 同时保留官方 0.91.0、0.87.0、0.86.0 与 0.86.0 本地 portal-capture 目录（以及历史 0.85.0、0.84.1、0.83.0、0.79.0、0.77.0、0.76.3 目录），可随时切回官方或旧版本目录。
- 本仓库不记录任何具体机器的备份目录或时间戳。

## 上游已知边界

- KWin helper 协议 2 只服务前景窗口定向输入；不支持后台原始输入；`ei_text` 不经门控。
- KDE/KWin 仍是 Experimental。上游跟踪：<https://github.com/deepseek-ai/deepseek-harness/discussions/15637>（DSH #15637）、<https://github.com/trycua/cua/issues/9617>（Cua #9617，已由 PR #9624 修复并进入 0.76.1+）、<https://github.com/trycua/cua/issues/9618>（Cua #9618，open；0.86.0 及更早官方 Linux 仍缺 `portal-capture`，0.87.0 起官方构建已启用，#10485）、<https://github.com/trycua/cua/issues/9638>（Cua #9638，KWin 前景 `type_text` 静默丢失；已由 #10238 修复并关闭，修复提交 `4eeb48a` 位于 0.85.1 tag、自 0.86.0 起包含；0.86.0 本机复测已验证修复）。升级 Cua/KWin 后按 [05-verification.md](05-verification.md) 重新验证，不要假定旧问题已消失。
