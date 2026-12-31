# cua-fedora-kde

> Fedora 45 KDE Plasma 6.8.4（KWin 6.8.4-3.fc45）Wayland 的 Cua Driver 适配方案：KWin helper、AT-SPI、DSH 官方 Cua Driver MCP 提供方，以及 KDE ScreenCast 录制构建。

- 公开仓库：<https://github.com/XuanZhiYouXuan2025/cua-fedora-kde>。
- 当前基线：Cua Driver **0.91.0**（`cua-driver-rs-v0.91.0`）；KWin 6.8.4-3.fc45 / Plasma 6.8.4（Fedora 45）；DSH **0.3.0-rc.4**；Wayland + XWayland。
- 组合包版本：**`1.1.9`**（提供方 `0.3.0-rc.4`，要求 Cua ≥ 0.76.1；固定 `mcp --legacy-mcp` 以保留 legacy 工具面；0.91.0 实测 42 个，较 0.87.0 的 38 个新增 `active_context`/`browser_window_tabs`/`screen_lock`/`select_browser_tab`，`drag` 支持多点多段 `path`；0.87.0 实测 38 个，较 0.86.0 的 41 个移除 `get_guide`/`install_extension`/`run_script`/`verify_state`、新增 `hover`；0.83.0 实测 63 个，较 0.79.0 少 `get_accessibility_tree`、`install_ffmpeg`、`replay_trajectory`）。旧 `1.1.8`（Cua 0.87.0）、`1.1.7`（Cua 0.86.0）、`1.1.6`（Cua 0.85.0）、`1.1.5`（Cua 0.84.1）、`1.1.4`（Cua 0.83.0）、`1.1.3`（Cua 0.79.0）、`1.1.2`（Cua 0.77.0，固定 `--legacy-mcp`）、`1.1.1`（Cua 0.76.3，裸 `mcp`）、`1.1.0`（DSH 0.3.0-rc.3）、`1.0.4`（Cua 0.73.7 + 旧 workaround）和 `1.0.3`（DSH 0.3.0-rc.2）保留在 `dist/` 供旧环境使用。
- 唯一版本源：`versions.env`（Cua 版本/commit/tag、DSH/provider 版本、组合包版本、helper 协议）；`scripts/check-versions.sh` 校验组合包与 `dist/` 产物一致性。
- 仓库内容为可复用的适配方案与脱敏后的验证摘要；不包含凭据、用户数据或特定机器的配置备份。

## 目录

| 路径 | 内容 |
|---|---|
| `docs/` | 架构、安装与构建、DSH 接线、录制、验证、排障与回滚 |
| `dsh-bundle/` | DSH 本地组合包源码（`@local/dsh-cua-driver-linux`）；`dist/` 存放可直接安装的 tarball |
| `kwin-helper/` | Cua KWin target helper 的构建/重建脚本，以及上游 MIT 源码（`upstream/`） |
| `scripts/` | 版本单一源检查、构建/安装、升级自检、卸载与 CI（含 `post-upgrade-check.sh`） |
| `dist/` | 可安装产物与 SHA256；DSH profile 的 `file:` 依赖指向这里 |
| `evidence/` | 脱敏后的验证摘要与录制元数据 |
| `skills/cua-fedora-kde/` | 给 Agent 的操作纪律（升级自检、前景输入回读、录制/回滚、与 kwin-mcp 的分工） |
| `versions.env` | 单一版本源与 `scripts/check-versions.sh` 校验依据 |

## 快速开始

1. 安装 Cua Driver **0.91.0**：见 [docs/02-install-and-build.md](docs/02-install-and-build.md)。
2. 运行 `kwin-helper/rebuild-kwin-helper.sh` 构建/安装匹配当前 KWin 的 helper 并开启 `kwin-capture`（脚本会先检查运行中 KWin、`kwin` 与 `kwin-devel` 版本是否一致）。
3. 安装 DSH 组合包 **1.1.9**：先在测试 profile/实例验证，再安装到日常使用的 profile，见 [docs/03-dsh-integration.md](docs/03-dsh-integration.md)。
4. 如需 KDE ScreenCast 视频录制：官方 0.91.0 Linux 构建已启用 `portal-capture`（#10485），直接使用即可；`scripts/build-portal-driver.sh` 与 `scripts/install-portal-driver.sh` 保留给 0.86.0 及更早版本或需要自建时使用，见 [docs/04-screencast-recording.md](docs/04-screencast-recording.md)。
5. 安装或升级后运行 `scripts/post-upgrade-check.sh --strict`（录制场景加 `--recording`）做基础自检；文本投递回归仍按 [docs/05-verification.md](docs/05-verification.md) 做独立回读验证。

## 已验证能力

- **0.73.7 历史基线**：KCalc 前景操作（`6×7=42`）、窗口发现、KWin ScreenShot2 窗口截图、AT-SPI 语义操作、DSH 0.3.0-rc.2/rc.3 + 组合包 1.0.3/1.0.4，以及本地 `portal-capture` 录制（14.7s、H.264、2880×1800、10 fps、147 帧、完整解码）——详见 [docs/05-verification.md](docs/05-verification.md) 与 `evidence/`。
- **0.76.3 预验证（2026-12-16）**：官方 Linux 二进制 `cua-driver 0.76.3` 的 manifest 为 `wayland_native=true, portal_input=true, portal_capture=false`；在临时隔离 daemon 中把 `org.a11y.Status.IsEnabled` 先置 `false`，不设置 A11Y 环境变量、不执行 gdbus workaround 启动 0.76.3，daemon 会自动把 `IsEnabled` 置为 `true`，`health_report: overall ok`（PR #9624）。
- **0.76.3 实际迁移与回归（2026-12-16）**：已构建并安装 `0.76.3` portal-capture，测试实例与主实例的 web profile 均升级到组合包 1.1.0，主实例新 MCP 健康检查 `ok`；录制回归通过（H.264、2880×1800、10 fps、15 帧、1.5s，完整解码）；KWrite 前景文本回读 3/4，确认 **#9638 在 0.76.3 仍未消失**。详见 `docs/05-verification.md` 与 `evidence/verification-0.76.3.md`。
- **DSH 0.3.0-rc.4 复验（2026-12-17）**：组合包 1.1.0（提供方 0.3.0-rc.3）会被 rc.4 禁用；组合包 **1.1.1**（提供方 0.3.0-rc.4）在测试实例与主力依赖镜像启动无兼容性禁用，Cua MCP 子进程正常（0.76.3 portal-capture）。详见 `docs/05-verification.md` 与 `evidence/verification-summary.md`。
- **0.77.0 + KWin 6.8.4-3 更新（2026-12-19）**：用 0.77.0 helper 源码在 KWin 6.8.4-3 上重建并加载 helper（protocol 2）；构建并安装 0.77.0 portal-capture（SHA256 `a8c5079c…`），`post-upgrade-check.sh --strict --recording` 通过；测试实例安装组合包 1.1.2 后正常派生 `cua-driver mcp --legacy-mcp` 子进程；录制回归 H.264、2880×1800、10 fps、15 帧、1.5s 解码通过；KWrite 前景文本回读 3/4（`R1-` 丢失），确认 **#9638 在 0.77.0 仍存在**；随后直接经主力 MCP（让出屏幕并关闭鼠标）在确认编辑区焦点后复测仍回读 2/4（`R1-`/`R3-` 写入，`R2-`/`R4-` 丢失）。Cua 0.77.0 的裸 `cua-driver mcp` 默认只暴露 packed 工具面（`apps`/`computer`/`browser`/`recording`，共 4 个工具），组合包 1.1.2 固定 `mcp --legacy-mcp`（实测 66 个工具）。详见 `docs/05-verification.md` 与 `evidence/verification-0.77.0.md`。
- **0.79.0 升级与回归（2026-12-20）**：0.78.0 新增 Umbriel Wayland IPC 后端（不影响 KWin），0.79.0 将本地 daemon 传输统一为双通道控制流 + 共享内存帧环。`kwin-target-helper` 源码 0.77.0→0.79.0 无变化，未重建 helper（protocol 2）；构建并安装 0.79.0 portal-capture（SHA256 `e5c5603f…`），`post-upgrade-check.sh --strict --recording` PASS；测试实例安装组合包 1.1.3 后派生 `cua-driver mcp --legacy-mcp` 子进程（0.79.0 portal-capture）；录制回归 H.264、2880×1800、10 fps、15 帧、1.5s 解码通过；裸 `mcp` 仍为 4 个 packed 工具，`--legacy-mcp` 仍为 66 个 legacy 工具；主力热装 1.1.3 后 MCP 自动重连到 0.79.0，`health_report: ok`。前景文本回读：KWrite 刚聚焦时一轮 4/4，KCalc 置前（KWrite 非活动）后一轮 2/4（`S3-`/`S4-` 丢失），确认 **#9638 在 0.79.0 仍存在**。详见 `docs/05-verification.md` 与 `evidence/verification-0.79.0.md`。
- **0.83.0 升级与回归（2026-12-22）**：0.81.0–0.83.0 的发布说明已核对（0.80.0 未取到发布页）；0.83.0 新增 KWin popup 列表与门控、KWin AT-SPI 树按窗口限定（#9934）、SteamOS 用户级 helper 安装（#9949）与标题栏拖拽门控（#9933）等。`kwin-target-helper` 源码 0.79.0→0.83.0 有改动（新增可选 `GetPopups()`、标题栏/交互移动门控、`steamos.sh`），已按 0.83.0 源码在 KWin 6.8.4-3 上重建并经授权安装（SHA256 `09a24b85…`）；安装后 KWin 进程仍持 0.79.0 旧映像，**用户注销重登后已生效**（新 KWin 进程加载 0.83.0 helper，`GetPopups` 可调用并返回 `[]`）；该方法是可选的，缺失时驱动只列顶层窗口。构建并安装 0.83.0 portal-capture（SHA256 `7158599c…`），`post-upgrade-check.sh --strict --recording` PASS；测试实例安装组合包 1.1.4 后派生 `cua-driver mcp --legacy-mcp` 子进程（0.83.0 portal-capture）；录制回归 H.264、2880×1800、10 fps、15 帧、1.5s 解码通过；裸 `mcp` 仍为 4 个 packed 工具，`--legacy-mcp` 为 63 个 legacy 工具（较 0.79.0 的 66 个移除 `get_accessibility_tree`/`install_ffmpeg`/`replay_trajectory`）；主力热装 1.1.4 后 MCP 自动重连到 0.83.0，`health_report: ok`。前景文本回读：KWrite 非活动时一轮 0/4，`bring_to_front` 后一轮 4/4，确认 **#9638 在 0.83.0 仍存在**。详见 `docs/05-verification.md` 与 `evidence/verification-0.83.0.md`。
- **0.84.1 升级与回归（2026-12-23）**：0.84.0 新增拒绝输入到 Linux polkit/凭据提示（#9976）并含 10 项修复；0.84.1 含 32 项修复（KWin 原生窗口元素位置 #10011、客户端阴影窗口元素定位 #10046、KWin 显示缩放下的 Chromium 页面元素尺寸 #10066、无 EditableText 的 Linux AT-SPI 可编辑文本输入索引 #10060 等）。`kwin-target-helper` 源码 0.83.0→0.84.1 有改动：`GetWindows` 每条记录新增 `surface` 字段（客户端表面，含自绘阴影）；已按 0.84.1 源码在 KWin 6.8.4-3 上重建并经授权安装（SHA256 `758ddecd…`）；安装时运行中的 KWin 进程仍持 0.83.0 旧映像（`GetWindows` 无 `surface` 字段），**用户注销重登后已生效**（新 KWin 进程 14:56:21 启动，`GetWindows` 返回含 `surface` 字段）。构建并安装 0.84.1 portal-capture（SHA256 `7a10ffec…`），`post-upgrade-check.sh --strict --recording` PASS；测试实例安装组合包 1.1.5 后派生 `cua-driver mcp --legacy-mcp` 子进程（0.84.1 portal-capture）；录制回归 H.264、2880×1800、10 fps、15 帧、1.5s 解码通过；裸 `mcp` 仍为 4 个 packed 工具，`--legacy-mcp` 仍为 63 个 legacy 工具；主力热装 1.1.5 后 MCP 自动重连到 0.84.1，`health_report: ok`。前景文本回读：KWrite 非活动时一轮新 token 0/4，`bring_to_front` 后一轮 4/4，确认 **#9638 在 0.84.1 仍存在**。详见 `docs/05-verification.md` 与 `evidence/verification-0.84.1.md`。
- **0.85.0 升级与回归（2026-12-24）**：0.85.0 新增 2 项特性（Windows 后台热键 #10082；事件驱动 BrowserState + 原始 CDP 浏览器工具、移除旧浏览器引擎 #9974）并含 44 项修复。`kwin-target-helper` 源码 0.84.1→0.85.0 无变化，helper 未重建。构建并安装 0.85.0 portal-capture（SHA256 `b6593f44…`），`post-upgrade-check.sh --strict --recording` PASS；测试实例安装组合包 1.1.6 后派生 `cua-driver mcp --legacy-mcp` 子进程（0.85.0 portal-capture）；录制回归 H.264、2880×1800、10 fps、15 帧、1.5s 解码通过；裸 `mcp` 仍为 4 个 packed 工具，`--legacy-mcp` 为 **55** 个 legacy 工具（移除 9 个旧 `browser_*` 工具、新增 `browser_cdp`）；主力热装 1.1.6 后 MCP 自动重连到 0.85.0，`health_report: ok`。前景文本回读：KWrite 非活动时 `S1-`–`S4-` 回读 2/4、`U1-`–`U4-` 回读 3/4（均返回成功、未回读），**#9638 在 0.85.0 仍会丢字**；核实 0.85.0 源码不含 #10238 修复（`4eeb48a` 位于 0.85.1 tag，尚无 Release），需 0.85.1 起再验证。详见 `docs/05-verification.md` 与 `evidence/verification-0.85.0.md`。
- **0.86.0 升级与回归（2026-12-26）**：0.86.0 新增 2 项特性（#10260 MCP browser targeting、focus policy 与 image defaults；#10280 退役 page stack、整合桌面工具）并含 16 项修复与 3 项性能改进；源码含 `kwin_input_ready.rs`（#10238/#9638 修复 `4eeb48a` 已进入 0.86.0）。`kwin-target-helper` 源码 0.85.0→0.86.0 无变化，helper 未重建。构建并安装 0.86.0 portal-capture（SHA256 `f57bc644…`），`post-upgrade-check.sh --strict --recording` PASS；测试实例安装组合包 1.1.7 后派生 `cua-driver mcp --legacy-mcp` 子进程（0.86.0 portal-capture）；录制回归 H.264、2880×1800、10 fps、15 帧、1.5s 解码通过；裸 `mcp` 为 **3** 个 packed 工具（`apps`/`browser`/`computer`），`--legacy-mcp` 为 **41** 个 legacy 工具（移除 15 个、新增 `set_agent_cursor`）；主力热装 1.1.7 后 MCP 自动重连到 0.86.0，`health_report: ok`。前景文本回读：KWrite 非活动时 `S1-`–`S4-`、`T1-`、`U1-`–`U4-` 共 **9/9** 写入，全部 `effect: confirmed` 并附 `value_readback`，**#9638 在 0.86.0 已验证修复**。详见 `docs/05-verification.md` 与 `evidence/verification-0.86.0.md`。
- **0.87.0 升级与回归（2026-12-29）**：0.87.0 新增 6 项特性与 79 项修复，其中 #10421 将 Linux Wayland 统一为「标准协议 + desktop portal + cua-compositor」三后端并删除 KWin/Sway/GNOME 等专用栈（PR 自述未在真实 KDE 上运行），#10474 在 KDE 等合成器默认开启 native Wayland，#10485 让官方 Linux 构建启用 `portal-capture`，#10563 停止后台向 Qt line edit/spin box 写入。**官方 0.87.0 Linux 构建 manifest features 全 true（`portal_capture=true`），不再需要本地 portal-capture 构建**；`kwin-target-helper` 源码 0.86.0→0.87.0 逐文件相同（blob SHA 一致），helper 未重建（沿用 0.84.1 构建，protocol 2）。本机 KWin 6.8.4 实测：`health_report: ok`、KWin capture on、窗口与桌面截图有效、`bring_to_front` 成功、前景坐标 `click` 未出现 `window_position_unproven`——**PR 所述 KDE 窗口级能力缺失在本机未复现**；`--legacy-mcp` 为 **38** 个 legacy 工具（移除 `get_guide`/`install_extension`/`run_script`/`verify_state`，新增 `hover`）；#9638 未回退（KWrite 非活动时 9/9 写入、全部 `effect: confirmed` 带 `value_readback`）；后台对 Qt line edit 的 `type_text`/`set_value` 被拒（前台可用）；录制回归 H.264、2880×1800、10 fps、79 帧、7.9s 解码通过。详见 `docs/05-verification.md` 与 `evidence/verification-0.87.0.md`。
- **0.91.0 升级与回归（2027-01-01）**：从 0.87.0 跨 4 个版本：0.88.0（4 项特性、21 项修复；#10628 精简为 clap CLI + daemon shell、#10683 Linux 元素暴露键盘焦点、#10854 drag 多点多段路径、#10931 session pointer holds/native crops/Chrome snapshots）、0.89.0（2 项特性、9 项修复；#11314 统一显示原语与多显示器、#11346 CaptureFilter/ExcludedAppsPolicy/active_context/screen_lock）、0.90.0（#11439 默认与偏好应用发现）、0.91.0（2 项特性、10 项修复；#11517 安全提示可关闭、#11548 原生浏览器标签检查与默认浏览器 URL 启动、#11522 screen-lock 准入遵循 locked_input）。`kwin-target-helper` 主源码 0.87.0→0.91.0 相同（仅上游 `tests/` 目录 blob 不同），helper 未重建。官方 0.91.0 完整包 SHA256 `831eef49…`、二进制 SHA256 `f2c1ce51…`，features 全 true。测试实例先验：`health_report: ok`（0.91.0）、可见窗口截图有效、`bring_to_front` 成功、KWrite 非活动前景 `type_text` 4/4 `effect: confirmed` 并回读一致、`screen_lock` 返回 `unlocked`、`active_context` 在本机返回各字段 null（记录为观察）；`--legacy-mcp` 为 **42** 个（新增 `active_context`/`browser_window_tabs`/`screen_lock`/`select_browser_tab`，`drag` 支持多点多段 `path`）。本次未重跑实际录制回归。详见 `docs/05-verification.md` 与 `evidence/verification-0.91.0.md`。
- 注意：可用路径不代表所有前景输入都可靠；见下方 #9638 与 [docs/05-verification.md](docs/05-verification.md)。

## 主要限制

- KDE/KWin 在 Cua 官方支持表中为 **Experimental**；helper 与运行中的 KWin ABI 精确绑定，KWin/Qt 升级后必须重建（`kwin-helper/rebuild-kwin-helper.sh` 会在版本不一致时拒绝构建，除非 `--force`）；2026-12-19 已在 KWin 6.8.4-3.fc45 上重建验证。
- Cua **0.76.1 及以上**已包含 PR #9624，会自行处理 at-spi2-core 2.62 的 `IsEnabled`；组合包 1.1.x 不再设置 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only`，也不再用 gdbus 置位。旧 Cua 0.73.7 请继续使用组合包 1.0.4（含旧 workaround）。
- 原生 Wayland 路径在 0.86.0 及更早必须设置 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`（组合包 1.1.x 已内置）；0.87.0 起（当前 0.91.0 仍适用）在 KDE/GNOME/Hyprland/Sway/niri 等已验证合成器上默认开启，该变量成为冗余但无害，组合包继续显式设置。
- KWin 6.8 的 `ei_text` 不通过 helper input gate；armed 时非 ASCII/多布局文本可能被拒绝，可改用 `set_value` 或剪贴板。
- **前景 `type_text` 间歇静默丢字（上游 #9638，已由 #10238 修复并关闭；0.86.0 起包含修复）**：KWin 6.8 + Cua 0.73.7/0.76.x/0.77.x/0.79.0/0.83.0/0.84.1/0.85.0 上，`delivery_mode: "foreground"` 的短 ASCII `type_text` 可能返回成功（`Typed N character(s) (via libei)`，`effect: unverifiable`）但字符未进入目标窗口；活动窗口切换和焦点恢复仍可能正常。0.77.0 两轮复测（临时 daemon 3/4；直接经主力 MCP、让出屏幕并关闭鼠标 2/4）均出现丢字；0.79.0 复测在 KWrite 刚聚焦时 4/4、KCalc 置前后 2/4（`S3-`/`S4-` 丢失）；0.83.0 复测 KWrite 非活动时 0/4、`bring_to_front` 后 4/4；0.84.1 复测 KWrite 非活动时新 token 0/4、`bring_to_front` 后 4/4；0.85.0 复测仍会丢字（非活动时 `S1-`–`S4-` 回读 2/4、`U1-`–`U4-` 回读 3/4，均返回 `effect: unverifiable`）。**0.86.0 已含 `4eeb48a` 修复；本机 2026-12-26 复测：KWrite 非活动时 9/9 写入、全部 `effect: confirmed` 并带 `value_readback`，已验证修复**。0.87.0 复测（2026-12-29）：KWrite 非活动时 9/9 写入、全部 `effect: confirmed` 带 `value_readback`，未回退；带 `element_token` 时改走 targeted AT-SPI（`route: accessibility`），无 token 的前景输入仍走 libei（`route: global_input`）。0.91.0 复测（2027-01-01）：KWrite 非活动时 foreground `type_text` 4/4 写入，全部 `effect: confirmed`、route `global_input`，回读一致，未回退。未确认目标编辑区焦点时仍应先确认焦点；关键文本建议优先走 AT-SPI 语义操作（如 `set_value`）或剪贴板，或在每次写入后用 `get_window_state`/截图独立回读；不要只信调用成功。详见 <https://github.com/trycua/cua/issues/9638>。
- **录制**：官方 **0.91.0** Linux 构建已启用 `portal-capture`（#10485），无需本地构建；0.86.0 及更早的官方构建仍不含该 feature，需使用 `scripts/build-portal-driver.sh` 构建并安装（缓存按版本隔离在 `~/.cache/cua-portal-build/<version>`）。
- Cua 的 live 路径是真实桌面的**前景定向输入**（helper 门控），不是后台原始输入；需要隔离的虚拟会话/后台语义动作可考虑 kwin-mcp（`session_start` 虚拟 KWin + AT-SPI），两者互补，不能把 Cua 当后台原始输入用。

## 上游跟踪

- DSH Discussion #15637（KDE Wayland 方案与社区实测）：<https://github.com/deepseek-ai/deepseek-harness/discussions/15637>
- Cua #9617（`at-spi2-core 2.62` 的 `ScreenReaderEnabled` 兼容；已由 PR #9624 修复并进入 0.76.1+）：<https://github.com/trycua/cua/issues/9617>
- Cua #9618（Linux 官方发布提供 `portal-capture` 构建或文档；open；0.77.0/0.79.0/0.83.0/0.84.1/0.85.0/0.86.0 官方 Linux 仍 `portal_capture=false`，**0.87.0 起官方构建已启用 `portal-capture`（#10485）**）：<https://github.com/trycua/cua/issues/9618>
- Cua #9638（KWin 前景 `type_text` 间歇静默丢字；已由 #10238 修复并关闭为 completed，2026-12-23；修复提交 `4eeb48a` 位于 0.85.1 tag、自 0.86.0 起包含；0.77.0/0.79.0/0.83.0/0.84.1/0.85.0 仍复现，**0.86.0 本机复测 9/9、已验证修复**；0.87.0 9/9、0.91.0 4/4 未回退，见 docs/05）：<https://github.com/trycua/cua/issues/9638>

## 录制（KDE ScreenCast）

- 官方 **0.91.0** Linux 发布二进制已含 `portal-capture`（`cua-driver manifest` 的 `features.portal_capture=true`），直接使用即可。若使用 0.86.0 及更早的官方构建，则用 `scripts/build-portal-driver.sh` 在 rootless Fedora 45 容器中构建 `portal-input + portal-capture` 版本（脚本按 `versions.env` 固定 tag/commit 并校验构建产物），再用 `scripts/install-portal-driver.sh` 保留官方目录并原子切换 `current`。
- 录制还要求带 `libx264` 的 `ffmpeg`：`scripts/install-ffmpeg-user.sh` 安装用户级静态 FFmpeg/ffprobe 到 `~/.local/bin`；`scripts/post-upgrade-check.sh --recording` 会校验 `portal_capture` 与 ffmpeg。
- 首次录制会弹出 KDE 屏幕共享对话框，需在 60 秒内选择显示器并共享；实际帧率 10 fps、仅单显示器、无音频。完整步骤与回滚见 [docs/04-screencast-recording.md](docs/04-screencast-recording.md)。

## 自检、回滚与维护工具

- `scripts/post-upgrade-check.sh [--strict] [--recording]`：读取版本源，检查运行中 KWin/kwin-devel 版本、Cua 版本与 manifest、helper protocol、`health_report`、AT-SPI；`--strict` 要求 Cua 版本精确匹配 `versions.env`，`--recording` 额外要求 `portal_capture` 和 libx264 的 ffmpeg。
- `scripts/check-versions.sh` / `scripts/ci-check.sh`：校验 `versions.env`、组合包 manifest、`dist/` SHA256 与脚本版本一致性；CI 运行静态检查。
- `scripts/uninstall-kwin-helper.sh [--dry-run]`：关闭 `kwin-capture`，通过上游 `install.sh --uninstall` 移除 helper；`scripts/install-portal-driver.sh --rollback` 切回官方 Cua 目录。
- 在安装或切换前备份 DSH profile 配置与锁文件、`~/.config/kwinrc`、`~/.local/share/applications/ai.cua.driver.desktop`；回滚细节见 [docs/06-troubleshooting-and-rollback.md](docs/06-troubleshooting-and-rollback.md)。

## 来源与许可

本仓库原创的文档、脚本、配置与组合包采用 **MIT + NO CLAUDE License（MITNC-1.0，SPDX：`LicenseRef-MITNC-1.0`）**，全文见 [LICENSE](LICENSE)：对所有非排除方给予 MIT 式许可（允许商业使用），明确排除 Anthropic, PBC 及其关联方、代表其行事的人员/承包商/代理、其爬虫、训练/评估/蒸馏等管线、产品与内部研究模型，并保留文本与数据挖掘权利（含 EU DSM Directive Art. 4(3)）。`kwin-helper/upstream/` 为 trycua/cua（tag `cua-driver-rs-v0.87.0`；helper 主源码 0.87.0→0.91.0 相同，仅上游 `tests/` 目录 blob 不同；0.87.0 源码与 0.86.0/0.85.0/0.84.1 相同）的 MIT 源码副本，保持上游 MIT 许可并已附其 `LICENSE.md`；其他第三方组件的许可与来源见 [SOURCE.md](SOURCE.md)。此前已发布的 `v0.1.0`–`v0.1.5` 版本仍按其原有 MIT License 授权，本变更不追溯既往版本。
