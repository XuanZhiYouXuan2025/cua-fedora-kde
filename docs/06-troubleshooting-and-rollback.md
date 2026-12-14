# 06 · 排障与回滚

## 常见问题

### 1. KDE 上 AT-SPI 树为空或 `atspi_tree_empty`

- 检查 `gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus --method org.freedesktop.DBus.Properties.Get org.a11y.Status IsEnabled`。
- `at-spi2-core 2.62.2` 只有 `IsEnabled`，没有 `ScreenReaderEnabled`；Cua 0.73.7 默认 KDE 广告模式 `all` 会因此失败。
- 在拥有 Cua runtime 的环境中设置 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only`；DSH 组合包还通过 gdbus 显式置 `IsEnabled=true`。
- 不要只依赖 `cua-driver doctor` 的 `AT-SPI bus reachable` 或 `ax_capability`；实测树可读才算通过。
- 停止 Cua 不会恢复 `IsEnabled`；会话内可显式 Set false（会影响依赖 AT-SPI 的其他应用）。

### 2. DSH 安装组合包后 `Cannot find package ...cua-driver-mcp`

- 这是用本地目录 link 安装组合包导致的：pnpm 不会安装被链接目录的 `dependencies`。
- 修复：用 `npm pack` 生成 tarball（放在持久路径），再用 `plugin_manager install_bundle` 或 `dsh plugin ... add <tgz>` 安装。
- 不要把 tarball 放临时目录；profile 的 `pnpm-lock.yaml` 会记录 `file:` 路径。

### 3. `kwin helper: not installed` 或 `installed but not loaded`

- 确认 `.so` 在 `/usr/lib64/qt6/plugins/kwin/effects/plugins/`，运行中 KWin 与 `kwin-devel` 版本精确一致。
- KWin 升级后必须重建：`kwin-helper/rebuild-kwin-helper.sh`。
- 如果 `dnf install kwin-devel` 升级了磁盘上的 KWin，而桌面上还是旧进程，需要注销或重新登录后再次 `cua-driver kwin-capture on`。
- 不要复制其他 KWin/Qt 版本构建的 `.so`；加载器会拒绝。

### 4. 原生 Wayland 窗口不可见/仍只看到 XWayland 窗口

- 确认拥有 runtime 的进程设置了 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`（裸 `cua-driver mcp` 自己拥有 runtime；`serve` 则需要启动该 daemon 时设置）。
- DSH 组合包已内联该变量；直接 CLI 测试时需在 shell export 后启动对应进程。

### 5. 前景输入被拒绝或录制不可用

- 前景原始输入需要 helper 已加载且 `kwin-capture on`；`foreground_unavailable` 通常是没有 helper 或没有开启开关。
- KWin 6.8 的 `ei_text` 不经过输入门；armed 时 Cua 只按当前布局发送按键码，非 ASCII/多布局文本可能失败；改用 `set_value` 或剪贴板粘贴。
- 视频录制需要带 `portal-capture` 的构建、ffmpeg、xdg-desktop-portal ScreenCast 授权和用户选择显示器；细节与失败排查见 `04-screencast-recording.md`。
- 若 portal PermissionStore 中有 screenshot 的 Deny，`kwin-capture on` 可能保持关闭；需要用户授权或清理 Deny（`cua-driver kwin-capture on --override-portal-deny` 是显式覆盖选项，慎用）。

### 6. `kwin-capture off` 被拒绝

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
~/.local/bin/cua-driver kwin-capture off   # 先关闭，卸载 effect、清 kwinrc 键与 desktop entry
sudo rm -f /usr/lib64/qt6/plugins/kwin/effects/plugins/cua_kwin_target_helper.so
# 如需要，恢复提前备份的 ~/.config/kwinrc 与 ~/.local/share/applications/ai.cua.driver.desktop
```

### Cua Driver 二进制

- 官方 0.73.7 与 `portal-capture` 本地构建并存于 `~/.cua-driver/packages/releases/`；通过切换 `~/.cua-driver/packages/current` 符号链接选择（详见 `04-screencast-recording.md`）。
- 若完全移除：先确认没有 MCP/daemon 在使用，再删除 `~/.local/bin/cua-driver` 与 `~/.cua-driver`（如果未运行过 `cua-driver connect`，不会改其他 Agent 的配置）。

### AT-SPI

```bash
gdbus call --session --dest org.a11y.Bus --object-path /org/a11y/bus \
  --method org.freedesktop.DBus.Properties.Set org.a11y.Status IsEnabled '<false>'
```

## 备份建议

- 在变更前，将 DSH profile 文件、`~/.config/kwinrc`、`~/.local/share/applications/ai.cua.driver.desktop` 备份到只有你能访问的位置。
- `~/.cua-driver/packages/` 同时保留官方 0.73.7 与本地 portal-capture 目录，可随时切回官方目录。
- 本仓库不记录任何具体机器的备份目录或时间戳。

## 上游已知边界

- KWin helper 协议 2 只服务前景窗口定向输入；不支持后台原始输入；`ei_text` 不经门控。
- KDE/KWin 仍是 Experimental；上游 issue 中记录的输入门竞态/多布局问题在 0.73.7 中未全部修复，升级 Cua 后需重新验证。

