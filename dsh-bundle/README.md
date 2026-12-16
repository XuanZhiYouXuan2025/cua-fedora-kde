# Cua Driver on KDE（DSH 本地组合包）

把本机已安装的 Cua Driver 接入 DSH 的 computer-use 能力，仅影响启用本组合包的 DSH profile。

## 内容

- `cordis.patch.yml`：插入 `@deepseek-ai/dsh-computer-use` 和 `@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp` 两行。
- provider 的 `command`/`args` 用 `/bin/bash -c` 内联 DSH 专用启动步骤：设置 `CUA_DRIVER_RS_ENABLE_WAYLAND=1` 与 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only`（at-spi2-core 2.62.2 不再暴露 `ScreenReaderEnabled`），并在启动时启用会话的 `org.a11y.Status.IsEnabled`，随后 `exec` 已安装的 `~/.local/bin/cua-driver mcp`。
- `dependencies`：`@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp@0.3.0-rc.3` 安装到 profile 内，不全局安装（组合包 1.0.4 对应 DSH 0.3.0-rc.3；DSH 0.3.0-rc.2 使用组合包 1.0.3）。

## 运行前提

- `cua-driver` 0.73.7（官方构建或带 `portal-capture` 的本地构建）已安装；`~/.local/bin/cua-driver` 可执行。
- 已执行 `cua-driver kwin-capture on`，并安装、加载与运行中 KWin 精确版本匹配的 Cua KWin target helper（协议 2）。
- 详细安装、录制构建、验证与回滚见本组合包所属仓库 `cua-fedora-kde` 的 `docs/`。

## 启用与停用

- 使用工作区外的持久路径安装本组合包（tarball）；不要用本地目录 link 安装第三方依赖（pnpm link 不会安装被链接包的 dependencies）。
- 安装：`plugin_manager install_bundle`（绝对 tarball 路径）或测试实例的 `starts/start.sh plugin --profile web add <tarball> --registry=https://registry.npmmirror.com`。
- 停用/移除组合包即停止提供方；AT-SPI 会话开关可能保持为开启，重启会话恢复。
- 回滚：移除组合包并恢复 DSH profile 安装前备份；备份位置见仓库 `docs/06-troubleshooting-and-rollback.md`。
