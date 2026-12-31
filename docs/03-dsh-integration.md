# 03 · DSH 集成

## 组合包

- 名称：`@local/dsh-cua-driver-linux`，当前版本 **1.1.9**（源码 `dsh-bundle/`，可安装包 `dist/local-dsh-cua-driver-linux-1.1.9.tgz`，面向 DSH **0.3.0-rc.4** 与 Cua **0.91.0 / ≥ 0.76.1**）。旧组合包 **1.1.8**（Cua 0.87.0）、**1.1.7**（Cua 0.86.0）、**1.1.6**（Cua 0.85.0）、**1.1.5**（Cua 0.84.1）、**1.1.4**（Cua 0.83.0）、**1.1.3**（Cua 0.79.0）、**1.1.2**（Cua 0.77.0）、**1.1.1**（Cua 0.76.3）、**1.1.0**（DSH 0.3.0-rc.3）、**1.0.4**（Cua 0.73.7，含旧 AT-SPI workaround；tarball 仍保留）与 **1.0.3**（DSH 0.3.0-rc.2）供旧环境使用。
- 依赖：`@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp@0.3.0-rc.4`（只安装在 profile 的 `node_modules`）。
- 版本注意：npm 上该 provider 的 `latest` 标签当前为 `0.1.6-alpha.1`，`next` 为 `0.3.0-rc.4`；不要直接替换 `latest`。本仓库在 `versions.env` 固定 `0.3.0-rc.4` 与 DSH 0.3.0-rc.4 匹配，升级时一并验证提供方与 DSH 版本。
- 插入两行：`@deepseek-ai/dsh-computer-use`（provider 注册）与官方 MCP 提供方。DSH 0.3.0-rc.4 的 Web 组合在 Linux 上按平台禁用 `ui-cua`，其 `cuaEnabled` 不提供、`cua-runtime` 组不加载；因此 Linux 仍由本组合包插入注册表。
- 启动方式：provider 的 `command` 是 `/bin/bash -c`，在 MCP 子进程内：
  1. `export CUA_DRIVER_RS_ENABLE_WAYLAND=1`；
  2. `exec "$HOME/.local/bin/cua-driver" mcp --legacy-mcp`。
- 工具面说明：Cua **0.91.0** 的 `cua-driver mcp` 默认只暴露 packed 工具面（`apps`/`computer`/`browser`，3 个工具；`recording` 已并入工具集）；DSH 官方提供方依赖 legacy 工具名，所以组合包 1.1.9 固定 `--legacy-mcp`（保留 legacy 工具面，0.91.0 实测 **42** 个：含 `get_window_state`/`run_steps`/`health_report` 等；0.87.0 为 38 个，0.86.0 为 41 个，0.85.0 为 55 个，0.83.0 为 63 个，0.79.0 为 66 个；0.87.0 移除 `get_guide`/`install_extension`/`run_script`/`verify_state`、新增 `hover`；0.91.0 新增 `active_context`/`browser_window_tabs`/`screen_lock`/`select_browser_tab`，`drag` 支持多点多段 `path`；DSH 提供方与其 `dsh-computer-use` 未硬编码引用这些工具名）。组合包 1.1.1 及更早不带该参数，只应用在 Cua ≤ 0.76.x。
- 无障碍说明：Cua **0.76.1+** 已包含 PR #9624（修复 #9617），会自动把 `org.a11y.Status.IsEnabled` 置为可用；组合包 1.1.x 因此移除了 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only` 与 gdbus 置位步骤。旧 Cua 0.73.7 不要使用 1.1.x，继续用组合包 1.0.4。

## 安装与升级

1. 确认 `scripts/post-upgrade-check.sh --strict` 通过（Cua 0.91.0、helper protocol 2、`health_report`、AT-SPI）。
2. 先备份当前 profile 的 `package.json`、`pnpm-lock.yaml`、`pnpm-workspace.yaml`、`cordis.patch.yml`、`cordis.yml` 到只有你能访问的位置。
3. 使用 DSH 插件管理安装组合包 tarball：在 DSH 会话中调用 `plugin_manager` 的 `install_bundle`，将 `target` 设为 `dist/local-dsh-cua-driver-linux-1.1.9.tgz` 的绝对路径；也可使用 DSH 的 CLI（不同安装布局可能是 `dsh plugin ...` 或 `starts/start.sh plugin ...`）：

```bash
TGZ=/path/to/cua-fedora-kde/dist/local-dsh-cua-driver-linux-1.1.9.tgz
start_script plugin --profile web add "$TGZ" --registry=https://registry.npmmirror.com
```

4. 先在测试 profile 或测试实例中安装并启动验证，再安装到日常使用的 profile。
5. 安装后检查 profile 的 `package.json`：`@local/dsh-cua-driver-linux` 的依赖值应为该 tarball 的持久 `file:` 路径；不要把 tarball 放在临时目录。
6. 不要同时启用 `@deepseek-ai/dsh-experimental-computer-use-cua-driver-native` 或其他 computer-use 提供方。

- 使用 `plugin_manager install_bundle` 时，返回 `application: applied` 表示热加载成功。
- 不要用本地目录 link 安装组合包：pnpm 不会为被链接的目录安装其 `dependencies`，会报 `Cannot find package …`（见 `docs/06`）。
- 升级/更换二进制或组合包后，确认对应的 Cua MCP 子进程已经重启；`health_report` 为 `overall: ok`、且新子进程环境包含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`。
- 版本一致性：修改 `versions.env` 后运行 `scripts/check-versions.sh`，并重新 `npm pack` 生成 `dist/` tarball 与 SHA256。

## 验证

```bash
# 直接 CLI（桌面用户会话）
scripts/post-upgrade-check.sh --strict
scripts/post-upgrade-check.sh --strict --recording   # 录制构建/ffmpeg 也检查

# DSH 会话内（Cua MCP 工具）
#   mcp__cua-driver-mcp__health_report  期望 overall: ok
#   mcp__cua-driver-mcp__list_windows  期望列出当前窗口
```

- 查看 MCP 子进程环境以确认 `CUA_DRIVER_RS_ENABLE_WAYLAND=1` 生效。
- 升级 Cua/KWin/DSH 后先运行 `scripts/post-upgrade-check.sh --strict`，再按 [05-verification.md](05-verification.md) 做一次带回读的前景文本回归（针对 #9638）。
- 验证无误后再删除旧的 profile 备份。

## 回滚

```bash
# 方式一：在 DSH 会话中调用 plugin_manager：
#   action=remove_bundle target=@local/dsh-cua-driver-linux

# 方式二：按 DSH 的安装布局使用 CLI 移除，例如：
start_script plugin --profile web remove @local/dsh-cua-driver-linux
```

移除或恢复安装前备份后，重启对应的 DSH 会话/Web 进程；确认 `cua-driver mcp` 子进程消失，新会话的工具列表不再包含 `mcp__cua-driver-mcp__*`。Cua 二进制回滚使用 `scripts/install-portal-driver.sh --rollback`，helper 卸载使用 `scripts/uninstall-kwin-helper.sh`。
