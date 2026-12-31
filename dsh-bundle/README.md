# Cua Driver on KDE（DSH 本地组合包）

把本机已安装的 Cua Driver 接入 DSH 的 computer-use 能力，仅影响启用本组合包的 DSH profile。

## 内容

- `cordis.patch.yml`：插入 `@deepseek-ai/dsh-computer-use` 和 `@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp` 两行。
- 组合包 **1.1.9** 面向 **Cua Driver 0.91.0**（≥ 0.76.1）与 DSH 0.3.0-rc.4：设置 `CUA_DRIVER_RS_ENABLE_WAYLAND=1` 后 `exec ~/.local/bin/cua-driver mcp --legacy-mcp`。Cua 0.77.0+（含 0.91.0）的裸 `mcp` 默认只暴露 packed 工具面（`apps`/`computer`/`browser`），会丢失 DSH 官方提供方依赖的 legacy 工具面；`--legacy-mcp` 保持该工具面（0.91.0 实测 42 个，较 0.87.0 的 38 个新增 `active_context`/`browser_window_tabs`/`screen_lock`/`select_browser_tab`，`drag` 支持多点多段 `path`；0.87.0 较 0.86.0 的 41 个移除 `get_guide`/`install_extension`/`run_script`/`verify_state`、新增 `hover`）。上游 0.76.1 已包含 PR #9624，会自行处理 at-spi2-core 2.62 的 `IsEnabled`，不再需要 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only` 或启动时 `gdbus` 置位。
- `dependencies`：`@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp@0.3.0-rc.4` 安装到 profile 内，不全局安装。旧组合包 **1.1.8**（Cua 0.87.0，固定 `--legacy-mcp`）、**1.1.7**（Cua 0.86.0，固定 `--legacy-mcp`）、**1.1.6**（Cua 0.85.0，固定 `--legacy-mcp`）、**1.1.5**（Cua 0.84.1，固定 `--legacy-mcp`）、**1.1.4**（Cua 0.83.0，固定 `--legacy-mcp`）、**1.1.3**（Cua 0.79.0，固定 `--legacy-mcp`）、**1.1.2**（Cua 0.77.0，固定 `--legacy-mcp`）、**1.1.1**（Cua 0.76.3，裸 `mcp`）、**1.1.0**（DSH 0.3.0-rc.3）、**1.0.4**（Cua 0.73.7，含旧 AT-SPI workaround）与 **1.0.3**（DSH 0.3.0-rc.2）仍保留在 `dist/`。

## 运行前提

- `cua-driver` **0.91.0**（官方 Linux 构建，`portal_capture=true`）已安装；`~/.local/bin/cua-driver` 可执行。
- 已执行 `cua-driver kwin-capture on`，并安装、加载与运行中 KWin 精确版本匹配的 Cua KWin target helper（协议 2）。
- KWin 版本变化后用 `kwin-helper/rebuild-kwin-helper.sh` 重建；`scripts/post-upgrade-check.sh --strict` 做基础自检。
- 详细安装、录制构建、验证与回滚见本组合包所属仓库 `cua-fedora-kde` 的 `docs/`。

## 启用与停用

- 使用工作区外的持久路径安装本组合包（tarball）；不要用本地目录 link 安装第三方依赖（pnpm link 不会安装被链接包的 dependencies）。
- 安装：`plugin_manager install_bundle`（绝对 tarball 路径）或测试实例的 `starts/start.sh plugin --profile web add <tarball> --registry=https://registry.npmmirror.com`。
- 停用/移除组合包即停止提供方；AT-SPI 会话开关由 Cua 0.76.1+ 自动处理，不再由本组合包改写。
- 回滚：移除组合包并恢复 DSH profile 安装前备份；备份位置见仓库 `docs/06-troubleshooting-and-rollback.md`。
