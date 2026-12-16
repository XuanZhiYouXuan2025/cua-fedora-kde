# 03 · DSH 集成

## 组合包

- 名称：`@local/dsh-cua-driver-linux`，当前版本 **1.0.4**（源码 `dsh-bundle/`，可安装包 `dist/local-dsh-cua-driver-linux-1.0.4.tgz`；`1.0.3` 对应 DSH 0.3.0-rc.2）。
- 依赖：`@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp@0.3.0-rc.3`（只安装在 profile 的 `node_modules`）。
- 版本注意：npm 上该 provider 的 `latest` 标签当前为 `0.1.6-alpha.1`；不要直接替换 `latest`。本仓库固定 `0.3.0-rc.3` 与当前 DSH 版本匹配，升级时一并验证并提供方版本。详见 [05-verification.md](05-verification.md)。DSH 0.3.0-rc.2 继续使用组合包 `1.0.3`（提供方 `0.3.0-rc.2`）。
- 插入两行：`@deepseek-ai/dsh-computer-use`（provider 注册）与官方 MCP 提供方。DSH 0.3.0-rc.3 的 Web 组合在 Linux 上按平台禁用 `ui-cua`，其 `cuaEnabled` 不提供、`cua-runtime` 组不加载；因此 Linux 仍由本组合包插入注册表。
- 启动方式：provider 的 `command` 是 `/bin/bash -c`，在 MCP 子进程内：
  1. 通过 gdbus 将 `org.a11y.Status.IsEnabled` 置 true；
  2. `CUA_DRIVER_RS_ENABLE_WAYLAND=1`；
  3. `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only`；
  4. `exec "$HOME/.local/bin/cua-driver" mcp`。
- 无障碍覆盖说明：Cua 0.73.7 需要 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only` 并在启动时置 `IsEnabled=true`；上游 #9617 已由 PR #9624 修复但尚未进入 0.73.7 发布。升级 Cua 后先按 [05-verification.md](05-verification.md) 验证，再决定是否移除该变量与 gdbus 置位步骤。

## 安装与升级

1. 先备份当前 profile 的 `package.json`、`pnpm-lock.yaml`、`pnpm-workspace.yaml`、`cordis.patch.yml`、`cordis.yml` 到只有你能访问的位置。
2. 使用 DSH 插件管理安装组合包 tarball：在 DSH 会话中调用 `plugin_manager` 的 `install_bundle`，将 `target` 设为 `dist/local-dsh-cua-driver-linux-1.0.4.tgz` 的绝对路径；也可使用 DSH 的 CLI（不同安装布局可能是 `dsh plugin ...` 或 `starts/start.sh plugin ...`）：

```bash
TGZ=/path/to/cua-fedora-kde/dist/local-dsh-cua-driver-linux-1.0.4.tgz
start_script plugin --profile web add "$TGZ" --registry=https://registry.npmmirror.com
```

3. 先在测试 profile 或测试实例中安装并启动验证，再安装到日常使用的 profile。
4. 安装后检查 profile 的 `package.json`：`@local/dsh-cua-driver-linux` 的依赖值应为该 tarball 的持久 `file:` 路径；不要把 tarball 放在临时目录。
5. 不要同时启用 `@deepseek-ai/dsh-experimental-computer-use-cua-driver-native` 或其他 computer-use 提供方。

- 使用 `plugin_manager install_bundle` 时，返回 `application: applied` 表示热加载成功。
- 不要用本地目录 link 安装组合包：pnpm 不会为被链接的目录安装其 `dependencies`，会报 `Cannot find package …`（见 `docs/06`）。
- 升级/更换二进制或组合包后，确认对应的 Cua MCP 子进程已经重启；`health_report` 为 `overall: ok`、且新子进程环境包含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1` 与 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only`。

## 验证

```bash
# 直接 CLI（桌面用户会话）
~/.local/bin/cua-driver kwin-capture status
~/.local/bin/cua-driver call health_report '{}'

# DSH 会话内（Cua MCP 工具）
#   mcp__cua-driver-mcp__health_report  期望 overall: ok
#   mcp__cua-driver-mcp__list_windows  期望列出当前窗口
```

- 查看 MCP 子进程环境以确认 native Wayland 路由与 a11y 广告模式生效。
- 升级 Cua/KWin/DSH 后先运行 `scripts/post-upgrade-check.sh`（基础自检），再按 [05-verification.md](05-verification.md) 做一次带回读的前景文本回归（针对 #9638）。
- 验证无误后再删除旧的 profile 备份。

## 回滚

```bash
# 方式一：在 DSH 会话中调用 plugin_manager：
#   action=remove_bundle target=@local/dsh-cua-driver-linux

# 方式二：按 DSH 的安装布局使用 CLI 移除，例如：
start_script plugin --profile web remove @local/dsh-cua-driver-linux
```

移除或恢复安装前备份后，重启对应的 DSH 会话/Web 进程；确认 `cua-driver mcp` 子进程消失，新会话的工具列表不再包含 `mcp__cua-driver-mcp__*`。
