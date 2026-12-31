# 验证记录 · Cua Driver 0.91.0（脱敏）

- 日期：2027-01-01（Asia/Shanghai）
- 环境：Fedora 45 KDE Plasma 6.8.4 / KWin 6.8.4-3.fc45 / Wayland，at-spi2-core 2.62.2，DSH 0.3.0-rc.4，组合包 1.1.9
- 基线：Cua Driver 0.87.0 → 0.91.0；官方 Linux 构建，features 全 true（`portal_capture`、`portal_input`、`wayland_native`）

## 上游变化与来源

- tag `cua-driver-rs-v0.91.0` → commit `cb5bef92c6c4c0acaa693a6ba6b2247d16a0f5c0`。
- 0.88.0（4 项特性、21 项修复）：#10628 精简为 clap CLI + daemon shell；#10683 Linux 元素暴露键盘焦点；#10854 drag 多点多段路径；#10931 session pointer holds/native crops/Chrome snapshots；#10667 等 Linux 修复。
- 0.89.0（2 项特性、9 项修复）：#11314 统一显示原语与多显示器；#11346 CaptureFilter、fail-closed ExcludedAppsPolicy、`active_context`、`screen_lock`。
- 0.90.0（1 项特性、4 项修复）：#11439 默认与偏好应用发现（macOS/Linux/Windows）。
- 0.91.0（2 项特性、10 项修复）：#11517 允许 Agent 关闭系统安全提示；#11548 原生浏览器标签检查与默认浏览器 URL 启动；#11477 click_focused 复用 armed input gate；#11522 screen-lock 准入遵循 locked_input；#11529/#11535/#11541 等。
- helper 源码：0.87.0→0.91.0 的 `libs/cua-driver/kwin-target-helper` 主文件 blob 相同（CMakeLists.txt、README.md、cmake、install.sh、kwin_target_helper.cpp、kwin_target_helper.json、steamos.sh），仅上游 `tests/` 目录 blob 不同；不重建 helper，沿用 0.84.1 构建（protocol 2）。
- 完整性：完整包 `cua-driver-rs-0.91.0-linux-x86_64.tar.gz` SHA256 `831eef4954583cc021f07048348e223324fe1d540ef565937258dea891f1eaeb`（与发布页一致）；安装的二进制 SHA256 `f2c1ce5142e3e00803adfd1ec784165898d08dc90c08f8373c6cd6fcb4ffb64a`；`manifest` features 全 true。

## 测试实例先验（测试实例，主力未动）

- 临时验证组合包 1.1.9-verify.1（`cordis.patch.yml` 指向 0.91.0 绝对路径）安装到测试实例 web profile；组合包依赖从 1.1.8 变为 1.1.9-verify.1。
- `--dump-config` exit 0；临时 Web（`--port 0 --no-open`）派生 `cua-driver mcp --legacy-mcp` 子进程，`/proc/<pid>/exe` 指向 `0.91.0-x86_64-unknown-linux-gnu/cua-driver`，父进程为测试 Web。
- 验证后停止临时 Web 与隔离 daemon，测试 profile 改装正式 `dist/local-dsh-cua-driver-linux-1.1.9.tgz`（`--dump-config` exit 0，`exec "$HOME/.local/bin/cua-driver" mcp --legacy-mcp`）。
- 隔离 daemon（0.91.0，`CUA_DRIVER_RS_ENABLE_WAYLAND=1`）：
  - `health_report`：`overall: ok`、`build.version=0.91.0`、`exe_sha256=f2c1ce5142e3e00803adfd1ec784165898d08dc90c08f8373c6cd6fcb4ffb64a`、`git_sha` 为空；仅 Linux 不适用的 bundle/TCC 检查为 skip。
  - `list_windows`：5 个窗口（QQ、Konsole、Obsidian、Firefox 主窗口与 Popup）；字段与 0.87.0 一致（`app_name`、`is_on_screen` 等）。
  - 可见 Firefox 窗口 `get_window_state`：`screenshot_frame_valid=true`、`element_count=250`、`screenshot_error=null`；截图与元素树均正常。
  - `bring_to_front`（Firefox）：`activated=true`、`status=activated`、`exact_window_effect.verified=true`、`path=wayland`。
  - `screen_lock`：`screen_locked=false`、`state=unlocked`。
  - `active_context`：应用名、bundle、display、frontmost pid/window、title 等字段在本机返回 null（`screen_locked=false`、`excluded=false`）；记录为观察，功能验证不依赖它。
  - 新建 KWrite 临时文件窗口；Firefox 置前后 KWrite 非活动（z 低于 Firefox），foreground `type_text`（带 pid/window_id，walk libei）依次发送 `CUA0910-S1-`–`CUA0910-S4-`；4 次均 `effect: confirmed`、`route: global_input`；`get_window_state` 回读 `value` 为四个 token 顺序拼接（4/4）。
  - 临时 KWrite 进程与文件已清理；桌面恢复。

## 工具面

- `cua-driver list-tools`：0.87.0 为 38 个，0.91.0 为 **42** 个。
- 新增：`active_context`、`browser_window_tabs`、`screen_lock`、`select_browser_tab`；`drag` 描述更新为支持多点多段 `path`；无工具移除。
- `--legacy-mcp` 仍由组合包固定；裸 `mcp` 仍为 packed 工具面（未在本轮重新计数）。

## 组合包与适配仓库

- `versions.env`：Cua 0.91.0 / commit `cb5bef92…` / tag `cua-driver-rs-v0.91.0`、组合包 1.1.9；`dsh-bundle/package.json` 同步；`dist/local-dsh-cua-driver-linux-1.1.9.tgz` SHA256 `85b064422f439c451ecd50d0816d9b98a8d5b1c78bdb04967846b59ee08deed4`。
- README、SOURCE、docs/01–06、dsh-bundle/README、kwin-helper/README、skills 与 verification-summary 同步当前基线；历史版本段落保留。
- `scripts/check-versions.sh` 与 `scripts/ci-check.sh` 均 PASS（2027-01-01）。

## 主力切换

- `current` 原子切到 `releases/0.91.0-x86_64-unknown-linux-gnu`（`~/.local/bin/cua-driver --version` → 0.91.0；manifest features 全 true）。
- `plugin_manager install_bundle`（`dist/local-dsh-cua-driver-linux-1.1.9.tgz`）返回 `application: applied`、`version: 1.1.9`、`warnings: []`；主力 profile `package.json` 的 `file:` 依赖已指向 1.1.9 tarball。
- 旧 MCP 子进程（0.87.0）SIGTERM 后由 MCP client 自动重连：新进程 exe 指向官方 0.91.0 目录、父进程仍为主力 Web（未重启）。
- 主力 MCP 复核：`health_report` 为 `cua-driver 0.91.0 on linux — ok`（`binary_version`、`ax_capability`、`screen_capture_capability`、`wayland_backend` 等 pass）；`list_windows` 返回 5 个窗口；可见 Firefox 窗口 `get_window_state` 返回 `screenshot_frame_valid=true`、250 个元素、1081×801；`screen_lock` 返回 `screen_locked=false, state=unlocked`。
- `scripts/post-upgrade-check.sh --strict --recording` PASS：Cua 0.91.0、features 全 true、KWin 6.8.4 与 `kwin`/`kwin-devel` 一致、KWin capture on、helper loaded protocol 2（GetVersion 2）、`health_report: ok`、AT-SPI `IsEnabled=true`、ffmpeg 含 libx264。
- 测试实例 profile 最终指向正式 `dist/local-dsh-cua-driver-linux-1.1.9.tgz`（`--dump-config` exit 0）。
- 未在主力重跑前景文本回读与录制（测试实例先验覆盖文本；录制未重跑）。

## 未重跑 / 未验证

- 实际 ScreenCast 录制回归（0.87.0 已验证通过；本次仅确认 manifest `portal_capture=true` 与 ffmpeg 含 libx264）。
- 后台对 Qt line edit 的 `type_text`/`set_value` 行为对照（0.87.0 已记录）。
- 长时间稳定性、真实锁屏下的 `screen_lock`/输入拒绝行为、`browser_window_tabs`/`select_browser_tab` 在多浏览器上的表现、`active_context` 的 null 返回原因。

## 回滚点

- 备份：升级前已在本机备份主力与测试 web profile 五件、Cua 状态（`current` 指向、版本、manifest、releases 列表、二进制 SHA256）、desktop entry、kwinrc、helper 0.84.1 与仓库/工作区 HEAD（具体备份目录/时间戳不随仓库记录）。
- Cua：`~/.cua-driver/packages/current` 切回 `releases/0.87.0-x86_64-unknown-linux-gnu`，再 SIGTERM 当前 MCP 子进程触发自动重连。
- 组合包：主力与测试 profile 恢复备份五件或重装 `dist/local-dsh-cua-driver-linux-1.1.8.tgz`。
- 适配仓库：`git revert <本次提交>`；工作区：`git revert <本次提交>`。
- 新增目录 `releases/0.91.0-x86_64-unknown-linux-gnu` 可保留供回滚或按需删除。

## 关联

- 用户消息：Cua Driver 0.91.0 更新提示。
- 前序：`RUN-20261229-102`、`RUN-20261229-101`、`docs/05-verification.md`、`evidence/verification-0.87.0.md`。