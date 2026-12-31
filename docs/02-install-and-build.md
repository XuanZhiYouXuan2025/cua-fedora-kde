# 02 · 安装与构建

以下命令均在桌面用户的 Wayland 会话中运行；需要 root 的步骤会明确标注。

## 0. 前提检查

```bash
cat /etc/os-release             # Fedora 45 KDE Plasma Desktop Edition
kwin_wayland --version          # 6.8.4（Fedora 包 6.8.4-3.fc45）
qdbus6 org.kde.KWin /KWin 2>/dev/null || true
printf '%s\n' "$WAYLAND_DISPLAY" "$DISPLAY"
```

## 1. 安装 Cua Driver 0.91.0（用户级）

```bash
# 外网 DNS 受限时使用本地代理；npmmirror 等国内镜像可直连
export https_proxy=http://127.0.0.1:18080 http_proxy=http://127.0.0.1:18080
curl -fsSL https://cua.ai/driver/install.sh -o /tmp/cua-install.sh
CUA_DRIVER_RS_VERSION=0.91.0 bash /tmp/cua-install.sh --no-connect --no-test --no-modify-path
~/.local/bin/cua-driver --version   # cua-driver 0.91.0
~/.local/bin/cua-driver kwin-capture on
```

- 安装器写入 `~/.cua-driver/packages/releases/0.91.0-x86_64-unknown-linux-gnu/`，并建立 `~/.local/bin/cua-driver` 符号链接。
- 未运行 `cua-driver connect`：它会修改 Claude Code/Codex/Cursor 配置，本方案只需要 DSH provider。
- `kwin-capture on` 写 `~/.cua-driver/kwin-window-capture` 与 desktop entry；helper 尚未安装时仍可执行，但前景原始输入不可用。
- 录制能力：官方 **0.91.0** Linux 构建已含 `portal-capture`（`cua-driver manifest` 的 `features.portal_capture=true`），无需本地构建；0.86.0 及更早需按 `04-screencast-recording.md` 本地构建。
- **0.91.0 MCP 工具面**：裸 `cua-driver mcp` 默认提供 packed 工具面（`apps`/`computer`/`browser`，3 个工具）；`--legacy-mcp` 实测 **42** 个 legacy 工具（0.87.0 为 38 个：0.87.0 移除 `get_guide`/`install_extension`/`run_script`/`verify_state`、新增 `hover`；0.91.0 新增 `active_context`/`browser_window_tabs`/`screen_lock`/`select_browser_tab`，`drag` 支持多点多段 `path`）。DSH 组合包 1.1.9 固定 `cua-driver mcp --legacy-mcp` 以保留 legacy 工具名。

## 2. 构建并安装 KWin target helper

helper 是 KWin effect 插件，必须与**正在运行**的 KWin 精确 ABI 匹配；它是系统级组件，无法只放在 DSH profile 内。

**推荐直接运行 `kwin-helper/rebuild-kwin-helper.sh`**：它会先比较运行中 KWin、已安装 `kwin` 与 `kwin-devel` 版本，三者不一致时拒绝构建（`--force` 可显式覆盖）；通过后再构建、安装并执行 `cua-driver kwin-capture on`。手动步骤如下（便于理解/排障）：

```bash
# 确认 dnf 不会升级正在运行的 KWin；如升级了，先注销/重新登录
dnf --assumeno install --setopt=install_weak_deps=False \
  kwin-devel cmake gcc-c++ extra-cmake-modules \
  qt6-qtbase-devel qt6-qtdeclarative-devel \
  kf6-kconfig-devel kf6-kwindowsystem-devel kf6-kglobalaccel-devel kf6-kcoreaddons-devel \
  libdrm-devel libepoxy-devel wayland-devel libxkbcommon-devel mesa-libEGL-devel mesa-libgbm-devel
sudo dnf install -y --setopt=install_weak_deps=False \
  kwin-devel cmake gcc-c++ extra-cmake-modules \
  qt6-qtbase-devel qt6-qtdeclarative-devel \
  kf6-kconfig-devel kf6-kwindowsystem-devel kf6-kglobalaccel-devel kf6-kcoreaddons-devel \
  libdrm-devel libepoxy-devel wayland-devel libxkbcommon-devel mesa-libEGL-devel mesa-libgbm-devel

# 源码已在本仓库 kwin-helper/upstream/
cmake -S kwin-helper/upstream -B /tmp/cua-kwin-helper-build \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build /tmp/cua-kwin-helper-build --parallel
sudo cmake --install /tmp/cua-kwin-helper-build
~/.local/bin/cua-driver kwin-capture on
~/.local/bin/cua-driver kwin-capture status
```

预期状态：

```text
kwin window capture: on
kwin helper: loaded (protocol 2), starts with KWin
```

- 安装路径为 `/usr/lib64/qt6/plugins/kwin/effects/plugins/cua_kwin_target_helper.so`。
- `kwin-devel` 会带入匹配的构建依赖；安装前确认 dnf 不会顺带升级正在运行的 KWin。
- KWin/Qt 升级后运行 `kwin-helper/rebuild-kwin-helper.sh` 重建；该脚本会检查 running KWin / `kwin` / `kwin-devel` 版本一致性，版本不匹配时先注销/重新登录；通过后用 `pkexec`/`sudo` 安装并重新 `kwin-capture on`。
- 不采用 rootless + `QT_PLUGIN_PATH` 用户目录的原因：需要修改 KWin 的 systemd 服务环境并注销/重登，且非上游支持；在用户授权 root 后使用官方系统安装路径更可控。

## 3. DSH 组合包

见 `03-dsh-integration.md`。DSH 专用依赖只在 profile 内安装，不修改全局 npm/pnpm 配置。

## 4. 更改后的重启/重新加载

- DSH provider：通过 `plugin_manager install_bundle` / `dsh plugin add` 安装后动态生效；不要为了加载插件主动中断正在运行的 DSH Web 进程。
- KWin helper：`cua-driver kwin-capture on` 通过 D-Bus 加载，无需重启 KWin。
- Cua Driver 二进制：替换 `~/.cua-driver/packages/current` 后，新的 MCP/daemon 进程会使用新二进制；已有 MCP 子进程需要下一次重连或重启 DSH 才切换（见录制文档）。
