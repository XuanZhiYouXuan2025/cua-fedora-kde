# 05 · 验证记录（脱敏摘要）

- 验证环境：Fedora 45 KDE Plasma 6.8.4，KWin 6.8.4-3.fc45，Wayland（XWayland 兼容），at-spi2-core 2.62.2，DSH 0.3.0-rc.2（组合包 1.0.3 初始验证）、DSH 0.3.0-rc.3（组合包 1.0.4 复验，2026-12-16）、DSH 0.3.0-rc.4（组合包 1.1.1 复验，2026-12-17）、Cua 0.77.0 + KWin 6.8.4-3（组合包 1.1.2 复验，2026-12-19）、Cua 0.79.0（组合包 1.1.3 复验，2026-12-20）、Cua 0.83.0（组合包 1.1.4 复验，2026-12-22）、Cua 0.84.1（组合包 1.1.5 复验，2026-12-23）、Cua 0.85.0（组合包 1.1.6 复验，2026-12-24）、Cua 0.86.0（组合包 1.1.7 复验，2026-12-26）Cua 0.87.0（组合包 1.1.8 复验，2026-12-29）与 Cua 0.91.0（组合包 1.1.9 复验，2027-01-01）。
- 本仓库只保留不含账户、路径或原始桌面画面的验证摘要；`evidence/` 下的文件为脱敏后的结果。

## 2026-12-16 Cua 0.76.3 预验证（历史基线）

- 历史基线（0.76.3 阶段）：Cua Driver **0.76.3**（tag `cua-driver-rs-v0.76.3`，commit `c41cbc0c629bcf7eafea959a6ed4919b9717eecf`）、DSH 0.3.0-rc.4、provider 0.3.0-rc.4、组合包 **1.1.1**。当前基线由 `versions.env` 定义：Cua Driver **0.91.0**（tag `cua-driver-rs-v0.91.0`，commit `cb5bef92c6c4c0acaa693a6ba6b2247d16a0f5c0`）、DSH 0.3.0-rc.4、provider 0.3.0-rc.4、组合包 **1.1.9**。
- 临时解压官方 0.76.3 Linux binary 验证 `manifest`：`wayland_native=true, portal_input=true, portal_capture=false`（官方 Linux 仍缺录制 feature，#9618 open）。
- AT-SPI 预验证：把 `org.a11y.Status.IsEnabled` 先置 `false`，在未设置 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE`、未执行 gdbus 置位的条件下启动临时隔离 0.76.3 daemon；daemon 将 `IsEnabled` 自动置回 `true`，`health_report: overall ok`（PR #9624/#9617 修复验证）。测试后已停止 daemon 并清理临时目录。
- helper 源码对比：0.76.3 与 0.73.7 的 `kwin_target_helper.cpp` 内容相同；0.77.0 与 0.76.3 的 C++、CMake、README 内容相同，仅 `tests/driver_test.py` 改为 `cua-driver mcp --legacy-mcp`。helper protocol 仍为 2。
- 组合包：当前 `dist/local-dsh-cua-driver-linux-1.1.9.tgz` + SHA256；`cordis.patch.yml` 移除 `is_enabled_only` 与 gdbus 置位，并固定 `mcp --legacy-mcp`；`scripts/check-versions.sh` 校验通过。
- 0.76.3 完整真实桌面/录制回归（含 KCalc、#9638 回读、录制）已在升级后的主机执行，见下节“实际迁移与回归”。

## 2026-12-16 0.76.3 实际迁移与回归（已完成）

- 0.76.3 portal-capture 构建产物通过 `scripts/post-upgrade-check.sh --strict --recording`；官方目录与 portal-capture 目录并存，旧 0.73.7 目录保留用于回滚。
- 隔离测试实例的 web profile 已安装组合包 1.1.0；测试 Web 启动并派生 0.76.3 portal-capture 的 `cua-driver mcp` 子进程，环境仅含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`，无旧 A11Y workaround；验证后已停止。
- 主力实例通过 `plugin_manager install_bundle` 安装 1.1.0（`applied`），新 0.76.3 MCP 子进程健康检查为 `ok`，`binary_version=0.76.3`；旧 0.73.7 MCP 子进程已退出。
- KWrite 前景文本回读回归：`delivery_mode: foreground` 发送 4 个 3 字符 token，回读 3/4（`R2-` 丢失），确认 **#9638 在 0.76.3 仍未消失**；继续执行“不要只信成功、每次回读/优先语义写入”的纪律。
- 录制回归：0.76.3 portal-capture 的 `start_recording(record_video:true)`/`stop_recording` 成功，H.264、2880×1800、`yuv420p`、10 fps、15 帧、1.5s，完整解码通过；原始录像已删除。
- 详细脱敏结果见 [evidence/verification-0.76.3.md](evidence/verification-0.76.3.md)。

## 2026-12-19 Cua 0.77.0 + KWin 6.8.4-3 复验（组合包 1.1.2）

- 系统更新：KWin 与 kwin-devel 6.8.4-3.fc45（2026-12-18 安装，运行中 KWin 已重启）；按 `kwin-helper/rebuild-kwin-helper.sh` 用 0.77.0 helper 源码重建并安装，`kwin helper: loaded (protocol 2)`、GetVersion 2。0.77.0 helper 源码与 0.76.3 的 C++/CMake/README 相同，仅 `tests/driver_test.py` 改为 `cua-driver mcp --legacy-mcp`。
- 官方 0.77.0 Linux 二进制 manifest：`wayland_native=true, portal_input=true, portal_capture=false`；临时隔离 daemon `health_report: overall ok`，AT-SPI `IsEnabled=true`。
- 构建：`scripts/build-portal-driver.sh` 从 tag `cua-driver-rs-v0.77.0`（commit `ea6ca39…`）构建 `portal-input + portal-capture`，产物 SHA256 `a8c5079c…`，manifest 三项 features 均 true，`readelf` 无直接 `libpipewire` NEEDED；`scripts/install-portal-driver.sh` 安装 `0.77.0-...-portal-capture` 并切换 current，官方 0.77.0 目录与 0.76.3 历史目录保留。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS。
- 组合包 1.1.2：`dist/local-dsh-cua-driver-linux-1.1.2.tgz`（SHA256 `65428f3a…`），`cordis.patch.yml` 固定 `cua-driver mcp --legacy-mcp`；`scripts/ci-check.sh` 与 `scripts/check-versions.sh` PASS。实测 0.77.0 裸 `mcp` 只列 4 个 packed 工具（`apps`/`computer`/`browser`/`recording`），`--legacy-mcp` 列 66 个 legacy 工具。
- 测试实例：web profile 安装 1.1.2；`--dump-config` exit 0、stderr 空；启动日志无禁用/错误；`cua-driver mcp --legacy-mcp` 子进程 exe 指向 `0.77.0-...-portal-capture`，环境仅含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`；验证后停止。
- 录制回归：0.77.0 portal-capture 临时 daemon `start_recording(record_video:true)` / `stop_recording` 成功；H.264、2880×1800、`yuv420p`、10 fps、15 帧、1.5s，`ffmpeg -f null -` 解码通过；原始录像已删除。
- 前景文本回读回归（#9638）：0.77.0 二进制首次前景输入触发 KDE Portal“远程控制权限请求”（用户允许后持久 token 更新）；重新启动干净 daemon/窗口后，打开含 `BASE:A0-` 的临时 KWrite 文件，点击编辑区聚焦并置于 KCalc 之后，以 `delivery_mode: foreground` 依次发送 `R1-`、`R2-`、`R3-`、`R4-`，每次约 0.9 秒后用 `get_window_state` 回读：`R1-` 缺失，`R2-`、`R3-`、`R4-` 出现（3/4）；`type_text` 均返回 `Typed 3 character(s) (via libei)`、`effect: unverifiable`，确认 **#9638 在 0.77.0 仍未消失**（首个 token 丢失）。上游 2026-12-17 评论（joenayer）将现象归因于 Wayland/KWin 焦点竞态，建议优先 AT-SPI 语义写入并在合成功输入后用回读验证；与本地“首个 token 丢失”的观察一致，但此处不据此定论。
- 二次复测（2026-12-19，直接经主力 MCP、让出屏幕并关闭鼠标）：以当前主力的 `cua-driver mcp --legacy-mcp` 打开 KWrite（`BASE:A0-`）与 KCalc，先重新点击编辑区并以控制令牌 `A1-` 成功写入（`BASE:A0-A1-`）确认编辑区焦点；随后在 KWrite 非活动、KCalc 在前台时依次 foreground 发送 `R1-`–`R4-`，回读 2/4（`R1-`、`R3-` 写入；`R2-`、`R4-` 丢失），均返回 `Typed 3 character(s) (via libei)`、`effect: unverifiable`。首次未确认编辑区焦点时曾 0/4，因此统计前须先确认焦点；**关闭鼠标、让出屏幕后 #9638 仍复现**。
- 详细脱敏结果见 [evidence/verification-0.77.0.md](../evidence/verification-0.77.0.md)。

## 2026-12-20 Cua 0.79.0 升级与回归（组合包 1.1.3）

- 上游变化：0.78.0 新增 Umbriel Wayland IPC 后端（仅对 Umbriel 合成器生效，KWin 不受影响）；0.79.0 将本地 daemon 传输统一为双通道控制流 + 共享内存帧环，保留 legacy 握手。`kwin-target-helper` 目录在 0.77.0→0.79.0 无变化，未重建 helper（protocol 2）。
- 官方 0.79.0 Linux 二进制 manifest：`wayland_native=true, portal_input=true, portal_capture=false`（#9618 仍 open），官方二进制 SHA256 `95b9976c…`。
- 构建：`scripts/build-portal-driver.sh` 从 tag `cua-driver-rs-v0.79.0`（commit `04de46ae…`）构建 `portal-input + portal-capture`，产物 SHA256 `e5c5603f…`，features 全 true，`readelf` 无直接 `libpipewire` NEEDED；`scripts/install-portal-driver.sh` 安装 `0.79.0-...-portal-capture` 并切换 current，保留官方 0.79.0 与历史 0.77.0/0.76.3 目录。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS（Cua 0.79.0、features 全 true、KWin 6.8.4 == kwin/kwin-devel、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）；切换主力后复跑仍 PASS。
- 组合包 1.1.3：`dist/local-dsh-cua-driver-linux-1.1.3.tgz`（SHA256 `9f1c0fe5…`），`cordis.patch.yml` 固定 `cua-driver mcp --legacy-mcp`；`scripts/ci-check.sh` 与 `scripts/check-versions.sh` PASS。工具面实测：裸 `mcp` 列 4 个 packed 工具（`apps`/`computer`/`browser`/`recording`），`--legacy-mcp` 列 66 个 legacy 工具。
- 测试实例：web profile 安装 1.1.3；`--dump-config` exit 0、stderr 空；临时 Web 启动日志无禁用/错误；派生 `cua-driver mcp --legacy-mcp` 子进程，exe 指向 `0.79.0-...-portal-capture/cua-driver`，CUA 环境仅含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`；验证后已停止，端口空闲。
- 主力实例：热装 1.1.3 返回 `application: applied`；旧 MCP 子进程未被热装替换，终止后由 MCP client 自动重连到新子进程（exe 指向 `0.79.0-...-portal-capture/cua-driver`），`health_report` overall ok、`build.version=0.79.0`、`exe_sha256=e5c5603f…`；Web 进程未重启。
- 录制回归：临时隔离 daemon `start_recording(record_video:true)` / `stop_recording` 成功；H.264、2880×1800、`yuv420p`、10 fps、15 帧、1.5s，`ffmpeg -f null -` 解码通过；原始录像已删除。
- 前景文本回读回归（#9638）：0.79.0 首次前景输入未触发新授权弹窗；KWrite 刚聚焦时一轮 4/4 写入；KCalc `bring_to_front` 后（KWrite 非活动）一轮 2/4（`S3-`/`S4-` 丢失），全部返回 `Typed 3 character(s) (via libei)`、`effect: unverifiable`；确认 **#9638 在 0.79.0 上仍存在**。临时文本、窗口已清理。
- 详细脱敏结果见 [evidence/verification-0.79.0.md](../evidence/verification-0.79.0.md)。

## 2026-12-22 Cua 0.83.0 升级与回归（组合包 1.1.4）

- 上游变化：0.80.0–0.83.0（0.80.0 未取到发布页，0.81.0–0.83.0 已核对）：0.81.1 两项 Windows 修复；0.82.0 移除已弃用工具、Computer History 与过时选项（#9903）；0.82.1 macOS 同意表单匹配修复；0.83.0 新增 KWin popup 列表与门控、KWin AT-SPI 树按窗口限定（#9934）、SteamOS 用户级 helper 安装（#9949）与标题栏拖拽门控（#9933）等 9 项修复。
- helper 源码变化：`kwin-target-helper` 在 0.79.0→0.83.0 有改动：新增可选方法 `GetPopups()`（popup 的 UUID/父 UUID/PID/stacking）与标题栏/交互移动输入门控；新增 `steamos.sh`；`tests/` 更新。协议版本仍为 2；`GetPopups` 为可选方法（驱动在缺失时只列顶层窗口）。
- 官方 0.83.0 Linux 二进制 manifest：`wayland_native=true, portal_input=true, portal_capture=false`（#9618 仍 open），官方二进制 SHA256 `de19df75…`。
- 构建：`scripts/build-portal-driver.sh` 从 tag `cua-driver-rs-v0.83.0`（commit `7850821e…`）构建 `portal-input + portal-capture`，产物 SHA256 `7158599c…`，features 全 true，`readelf` 无直接 `libpipewire` NEEDED；`scripts/install-portal-driver.sh` 安装 `0.83.0-...-portal-capture` 并切换 current，保留官方 0.83.0 与历史 0.79.0/0.77.0/0.76.3 目录。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS（Cua 0.83.0、features 全 true、KWin 6.8.4 == kwin/kwin-devel、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）；切换主力后复跑仍 PASS。
- 组合包 1.1.4：`dist/local-dsh-cua-driver-linux-1.1.4.tgz`（SHA256 `13db23da…`），`cordis.patch.yml` 固定 `cua-driver mcp --legacy-mcp`；`scripts/ci-check.sh` 与 `scripts/check-versions.sh` PASS。工具面实测：裸 `mcp` 列 4 个 packed 工具，`--legacy-mcp` 列 **63** 个 legacy 工具（0.79.0 为 66 个；移除 `get_accessibility_tree`、`install_ffmpeg`、`replay_trajectory`，无新增；DSH 提供方未引用被移除工具）。
- 测试实例：web profile 安装 1.1.4；`--dump-config` exit 0、stderr 空；临时 Web 启动日志无禁用/错误；派生 `cua-driver mcp --legacy-mcp` 子进程，exe 指向 `0.83.0-...-portal-capture/cua-driver`，CUA 环境仅含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`；验证后已停止，端口空闲。
- 主力实例：热装 1.1.4 返回 `application: applied`；旧 MCP 子进程未被热装替换，终止后由 MCP client 自动重连到新子进程（exe 指向 `0.83.0-...-portal-capture/cua-driver`），`health_report` overall ok、`build.version=0.83.0`、`exe_sha256=7158599c…`；Web 进程未重启。
- KWin helper：按 0.83.0 源码在 KWin 6.8.4-3 上构建并经 pkexec 授权安装（SHA256 `09a24b85…`，含 `GetPopups` 符号）；`kwin helper: loaded (protocol 2)`、GetVersion 2。安装后 KWin 进程仍持有 0.79.0 的旧映像（`GetPopups` 返回 `UnknownMethod`，`/Effects` 重载与 `kwin-capture off/on` 均不换映像）。**用户 13:27 注销会话重新登录后已生效**：新 KWin 进程（13:27:48 启动）加载 0.83.0 helper，`gdbus introspect` 含 `GetPopups`，调用返回 `[]`（无可见 popup）；重登后 `post-upgrade-check.sh --strict --recording` PASS、主力 MCP `health_report` overall ok。`GetPopups` 为可选方法，缺失时 0.83.0 驱动与旧 helper 兼容。
- 录制回归：临时隔离 daemon `start_recording(record_video:true)` / `stop_recording` 成功；H.264、2880×1800、`yuv420p`、10 fps、15 帧、1.5s，`ffmpeg -f null -` 解码通过；原始录像已删除。
- 前景文本回读回归（#9638）：KWrite 含 `BASE:A0-`，前景控制令牌 `A1-` 写入成功（`A1-BASE:A0-`）；KCalc 置前后（KWrite 非活动）一轮 `R1-`–`R4-` 回读 **0/4**（全部缺失，均返回 `Typed 3 character(s) (via libei)`、`effect: unverifiable`）；`bring_to_front` 将 KWrite 置前后一轮 `P1-`–`P4-` 回读 **4/4**；确认 **#9638 在 0.83.0 上仍存在**。临时文本、窗口已清理。
- 详细脱敏结果见 [evidence/verification-0.83.0.md](../evidence/verification-0.83.0.md)。

## 2026-12-23 Cua 0.84.1 升级与回归（组合包 1.1.5）

- 上游变化：0.84.0 新增拒绝输入到 Linux polkit 与凭据提示（#9976）并含 10 项修复；0.84.1 含 32 项修复（KWin 原生窗口元素位置 #10011、客户端阴影窗口元素定位 #10046、KWin 显示缩放下的 Chromium 页面元素尺寸 #10066、无 EditableText 的 Linux AT-SPI 可编辑文本输入索引 #10060、Linux 真实指针 hover 不再链接 libXtst #10021、保留 Wayland IPC 设置与 niri 窗口列表失败报告 #10029 等）。
- helper 源码变化：0.83.0→0.84.1 的 `kwin-target-helper` 有改动：`GetWindows()` 每条记录新增 `surface` 字段（客户端表面，含自绘阴影）；`README.md` 与 `tests/gate_test.py` 同步更新。协议版本仍为 2；`GetPopups` 仍为可选方法。
- 官方 0.84.1 Linux 二进制 manifest：`wayland_native=true, portal_input=true, portal_capture=false`（#9618 仍 open），官方二进制 SHA256 `a2c1c2de…`；资产 tar.gz SHA256 `59ce8d60…`（直连下载过慢，经镜像下载并校验）。
- 构建：`scripts/build-portal-driver.sh` 从 tag `cua-driver-rs-v0.84.1`（commit `7146d0d8…`）构建 `portal-input + portal-capture`，产物 SHA256 `7a10ffec…`，features 全 true，`readelf` 无直接 `libpipewire` NEEDED；`scripts/install-portal-driver.sh` 安装 `0.84.1-...-portal-capture` 并切换 current，保留官方 0.84.1 与历史 0.83.0/0.79.0/0.77.0/0.76.3 目录。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS（Cua 0.84.1、features 全 true、KWin 6.8.4 == kwin/kwin-devel、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）；切换主力后复跑仍 PASS。
- 组合包 1.1.5：`dist/local-dsh-cua-driver-linux-1.1.5.tgz`（SHA256 `3faab149…`），`cordis.patch.yml` 固定 `cua-driver mcp --legacy-mcp`；`scripts/ci-check.sh` 与 `scripts/check-versions.sh` PASS。工具面实测：裸 `mcp` 列 4 个 packed 工具，`--legacy-mcp` 列 63 个 legacy 工具（与 0.83.0 相同，无增删）。
- 测试实例：web profile 安装 1.1.5；`--dump-config` exit 0、stderr 空；临时 Web 启动日志无禁用/错误；派生 `cua-driver mcp --legacy-mcp` 子进程，exe 指向 `0.84.1-...-portal-capture/cua-driver`，CUA 环境仅含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`；验证后已停止，端口空闲。
- 主力实例：热装 1.1.5 返回 `application: applied`；旧 MCP 子进程未被热装替换，终止后由 MCP client 自动重连到新子进程（exe 指向 `0.84.1-...-portal-capture/cua-driver`），`health_report` overall ok、`build.version=0.84.1`、`exe_sha256=7a10ffec…`；Web 进程未重启。
- KWin helper：按 0.84.1 源码在 KWin 6.8.4-3 上构建并经 pkexec 授权安装（SHA256 `758ddecd…`，含 `surface` 字段）；`kwin helper: loaded (protocol 2)`、GetVersion 2。安装时运行中的 KWin 进程（13:01:44 启动）仍持 0.83.0 旧映像，`GetWindows` 无 `surface` 字段（卸载/重载不换映像）。**用户 14:56 注销重登后已生效**：新 KWin 进程（14:56:21 启动）加载 0.84.1 helper，`GetWindows` 对 6 个窗口返回 `surface`（如 Konsole frame `(373,152,1054,774)`、surface `(373,180,1054,746)`，顶部 28px 为标题栏），`GetPopups` 返回 `[]`；重登后 `post-upgrade-check.sh --strict --recording` PASS、主力 MCP `health_report` overall ok（0.84.1）。`surface` 为新增字段，旧 helper 与 0.84.1 驱动兼容。
- 录制回归：临时隔离 daemon `start_recording(record_video:true)` / `stop_recording` 成功；H.264、2880×1800、`yuv420p`、10 fps、15 帧、1.5s，`ffmpeg -f null -` 解码通过；原始录像已删除。
- 前景文本回读回归（#9638）：KWrite 含 `BASE:A0-`，前景控制令牌 `A1-` 写入成功（`A1-BASE:A0-`）；KCalc 置前后（KWrite 非活动，栈序 KCalc z=4、KWrite z=3）一轮新 token `S1-`–`S4-` 回读 **0/4**（全部缺失，均返回 `Typed 3 character(s) (via libei)`、`effect: unverifiable`）；`bring_to_front` 将 KWrite 置前后一轮 `P1-`–`P4-` 回读 **4/4**；确认 **#9638 在 0.84.1 上仍存在**。临时文本、窗口已清理。
- 详细脱敏结果见 [evidence/verification-0.84.1.md](../evidence/verification-0.84.1.md)。

## 2026-12-24 Cua 0.85.0 升级与回归（组合包 1.1.6）

- 上游变化：0.85.0 新增 2 项特性（Windows 后台热键走经典菜单快捷键 #10082；事件驱动 BrowserState + 原始 CDP 浏览器工具、移除旧浏览器引擎 #9974）并含 44 项修复（Linux 侧：拒绝在会话屏幕锁定时输入 #10107、Linux AT-SPI type_text 回读校验 #10124、等待 Linux X11 客户端焦点就绪 #10125 等）。
- helper 源码：0.84.1→0.85.0 无变化（`kwin-target-helper` 各文件 blob SHA 相同）；0.84.1 构建的 helper 直接沿用，未重建。
- 官方 0.85.0 Linux 二进制 manifest：`wayland_native=true, portal_input=true, portal_capture=false`（#9618 仍 open），官方二进制 SHA256 `1bbfee52…`；资产 tar.gz SHA256 `28e3432c…`。
- 构建：`scripts/build-portal-driver.sh` 从 tag `cua-driver-rs-v0.85.0`（commit `202c5405…`）构建 `portal-input + portal-capture`，产物 SHA256 `b6593f44…`，features 全 true，`readelf` 无直接 `libpipewire` NEEDED；`scripts/install-portal-driver.sh` 安装 `0.85.0-...-portal-capture` 并切换 current，保留官方 0.85.0 与历史 0.84.1/0.83.0/0.79.0/0.77.0/0.76.3 目录。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS（Cua 0.85.0、features 全 true、KWin 6.8.4 == kwin/kwin-devel、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）；切换主力后复跑仍 PASS。
- 组合包 1.1.6：`dist/local-dsh-cua-driver-linux-1.1.6.tgz`（SHA256 `d579c9df…`），`cordis.patch.yml` 固定 `cua-driver mcp --legacy-mcp`；`scripts/ci-check.sh` 与 `scripts/check-versions.sh` PASS。工具面实测：裸 `mcp` 列 4 个 packed 工具，`--legacy-mcp` 列 **55** 个 legacy 工具（0.84.1 为 63 个）：移除 `browser_click`/`browser_dialog`/`browser_download`/`browser_motion_policy`/`browser_navigate`/`browser_pointer`/`browser_select`/`browser_set_input_files`/`browser_type`，新增 `browser_cdp`（上游 #9974 移除旧浏览器引擎）；DSH 提供方与其 `dsh-computer-use` 未引用被移除的 `browser_*` 工具，测试实例与主力连接正常。
- 测试实例：web profile 安装 1.1.6；`--dump-config` exit 0、stderr 空；临时 Web 启动日志无禁用/错误；派生 `cua-driver mcp --legacy-mcp` 子进程，exe 指向 `0.85.0-...-portal-capture/cua-driver`，CUA 环境仅含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`；验证后已停止，端口空闲。
- 主力实例：热装 1.1.6 返回 `application: applied`；旧 MCP 子进程未被热装替换，终止后由 MCP client 自动重连到新子进程（exe 指向 `0.85.0-...-portal-capture/cua-driver`），`health_report` overall ok、`build.version=0.85.0`、`exe_sha256=b6593f44…`；Web 进程未重启。
- 录制回归：临时隔离 daemon `start_recording(record_video:true)` / `stop_recording` 成功；H.264、2880×1800、`yuv420p`、10 fps、15 帧、1.5s，`ffmpeg -f null -` 解码通过；原始录像已删除。
- **前景文本回读回归（#9638）——0.85.0 仍会丢字**：KWrite 含 `BASE:A0-`，前景控制令牌 `A1-` 写入成功（`A1-BASE:A0-`，KWrite 活动）。KCalc 置前后（KWrite 非活动；`GetFocus` 返回 `active=false, keyboard=false`）依次 foreground 发送新 token `S1-`–`S4-`，回读 **2/4**（`S1-`、`S4-` 丢失；`S2-`、`S3-` 写入）；再发 `T1-`（写入）与 `U1-`–`U4-` 回读 **3/4**（`U2-` 丢失）。所有调用均返回 `Typed 3 character(s) (via libei)`、`effect: unverifiable`、`route: global_input`，未返回明确失败、也未做回读确认。
- **修复版本核实**：本机 0.85.0 的源码（tag `cua-driver-rs-v0.85.0`，commit `202c5405`）**不含** PR #10238 的修复文件 `crates/platform-linux/src/kwin_input_ready.rs`；GitHub compare `cua-driver-rs-v0.84.1...cua-driver-rs-v0.85.0` 中 `4eeb48a`（#10238）命中数为 0；`4eeb48a` 位于 tag `cua-driver-rs-v0.85.1`（commit `de6e8850…`）中（compare `0.85.0...0.85.1` 命中 1）。`0.85.1` 的 tag 已存在，但尚无 GitHub Release（API 404；releases 列表只有 0.85.0）；本机 `check-update` 仍报 latest 0.85.0。**结论：0.85.0 尚未包含 #9638 修复，本机复测仍丢字与之一致；需升级到含 `4eeb48a` 的 0.85.1（或后续版本）后再回归。** 此前“修复进入 0.85.0”的判断有误，已更正。
- 临时 KWrite/KCalc 已终止并清理，窗口列表恢复原有 4 个窗口。
- 详细脱敏结果见 [evidence/verification-0.85.0.md](../evidence/verification-0.85.0.md)。


## 2026-12-26 Cua 0.86.0 升级与回归（组合包 1.1.7）

- 上游变化：0.86.0 新增 2 项特性（#10260 MCP browser targeting、focus policy 与 image defaults；#10280 退役 page stack、整合桌面工具）并含 16 项修复与 3 项性能改进；tag `cua-driver-rs-v0.86.0` → commit `c0d4b49c851fc27859d9ecf39e6e3782900fb264`。源码含 `crates/platform-linux/src/kwin_input_ready.rs`（#10238/#9638 修复提交 `4eeb48a` 已进入 0.86.0）。
- helper 源码：0.85.0→0.86.0 无变化（`kwin-target-helper` 各文件 blob SHA 相同）；0.84.1 构建的 helper 直接沿用，未重建。
- 官方 0.86.0 Linux 二进制 manifest：`wayland_native=true, portal_input=true, portal_capture=false`（#9618 仍 open），官方二进制 SHA256 `6b15c226…`；资产 tar.gz SHA256 `5f04da03…`。
- 构建：`scripts/build-portal-driver.sh` 从 tag `cua-driver-rs-v0.86.0`（commit `c0d4b49c…`）构建 `portal-input + portal-capture`，产物 SHA256 `f57bc644…`，features 全 true，`readelf` 无直接 `libpipewire` NEEDED；`scripts/install-portal-driver.sh` 安装 `0.86.0-...-portal-capture` 并切换 current，保留官方 0.86.0 与历史 0.85.0/0.84.1/0.83.0/0.79.0/0.77.0/0.76.3 目录。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS（Cua 0.86.0、features 全 true、KWin 6.8.4 == kwin/kwin-devel、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）；切换主力后复跑仍 PASS。
- 组合包 1.1.7：`dist/local-dsh-cua-driver-linux-1.1.7.tgz`（SHA256 `b39dd594…`），`cordis.patch.yml` 固定 `cua-driver mcp --legacy-mcp`；`scripts/ci-check.sh` 与 `scripts/check-versions.sh` PASS。工具面实测（官方与本地构建一致）：裸 `mcp` 列 **3** 个 packed 工具（`apps`/`browser`/`computer`）；`--legacy-mcp` 列 **41** 个 legacy 工具（0.85.0 为 55 个）：移除 15 个（`double_click`、`get_cursor_position`、`get_screen_size`、`hotkey`、`mouse_button_down`、`mouse_button_up`、`mouse_drag`、`move_cursor`、`page`、`right_click`、`set_agent_cursor_badge`、`set_agent_cursor_enabled`、`set_agent_cursor_motion`、`set_agent_cursor_theme`、`zoom`），新增 `set_agent_cursor`；`start_recording`/`stop_recording`/`get_recording_state` 仍在 legacy 工具面；DSH 提供方与 `dsh-computer-use` 未硬编码引用这些工具名。
- 测试实例：web profile 安装 1.1.7；`--dump-config` exit 0、stderr 空；临时 Web 启动日志仅 URL 行；派生 `cua-driver mcp --legacy-mcp` 子进程，exe 指向 `0.86.0-...-portal-capture/cua-driver`，CUA 环境仅 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`；验证后已停止，端口空闲。
- 主力实例：热装 1.1.7 返回 `application: applied`（`warnings: []`）；旧 MCP 子进程未被热装替换，SIGTERM 后由 MCP client 自动重连到新子进程（exe 指向 `0.86.0-...-portal-capture/cua-driver`），`health_report` overall ok、`build.version=0.86.0`、`git_sha=c0d4b49c…`、`exe_sha256=f57bc644…`；Web 进程未重启。
- 录制回归：临时隔离 daemon `start_recording(record_video:true)` / `stop_recording` 成功；H.264、2880×1800、`yuv420p`、10 fps、15 帧、1.5s，`ffmpeg -f null -` 解码通过；原始录像已删除。
- **前景文本回读回归（#9638）——0.86.0 已验证修复**：KWrite 含 `BASE:A0-`，前景控制令牌 `A1-` 写入成功（`BASE:A0A1--`，KWrite 活动）。KCalc 置前后（KWrite 非活动；GetWindows 中 KCalc active=true、KWrite active=false，GetFocus 返回 `active=false, keyboard=false, known=true, pointer=false`），依次 foreground 发送 `S1-`–`S4-`，逐次回读 4/4 写入；再发 `T1-` 与 `U1-`–`U4-` 也全部写入（5/5），非活动期共 **9/9** 写入。全部返回 `Typed 3 character(s) (via libei)`、`effect: "confirmed"`、route `global_input`，并附 `value_readback` 证据（0.85.0 为 `effect: "unverifiable"` 且非活动时 2/4、3/4）。临时 KWrite/KCalc 已终止并清理，窗口列表恢复原有 4 个窗口。
- 详细脱敏结果见 [evidence/verification-0.86.0.md](../evidence/verification-0.86.0.md)。

## 2026-12-29 Cua 0.87.0 升级与回归（组合包 1.1.8）

- 上游变化：0.87.0 新增 6 项特性与 79 项修复；tag `cua-driver-rs-v0.87.0` → commit `58fd2cf726de3cfae1cba29e0498a2fd97b2bdd1`。关键项：#10421（Linux Wayland 统一为「标准协议 + desktop portal + cua-compositor」三后端，删除 KWin/Sway/GNOME 等专用栈；PR 自述未在真实 KDE 上运行）、#10474（KDE 等合成器默认开启 native Wayland）、#10485（官方 Linux 构建启用 portal-capture）、#10563（后台对 Qt line edit/spin box 的 token 输入改为拒绝）、#10269（Firefox/GTK 窗口归入 XWayland）。
- helper 源码：0.86.0→0.87.0 无变化（`kwin-target-helper` 各文件 blob SHA 相同）；0.84.1 构建的 helper 直接沿用，未重建。
- 官方 0.87.0 Linux 二进制 manifest：`portal_capture=true, portal_input=true, wayland_native=true`（#10485）；完整包 SHA256 `2191da76…`、binary 包 `80206d5a…`；安装的二进制 SHA256 `1f3b26a3…`（`git_sha` 为空，官方构建未嵌入）。**不再需要本地 portal-capture 构建**：`current` 直接指向官方 `0.87.0-x86_64-unknown-linux-gnu`，0.86.0 portal-capture 目录保留作回滚；官方 0.87.0 目录不含 `cua-cursor-theme`，二进制未引用该路径。
- 自检：`scripts/post-upgrade-check.sh --strict --recording` PASS（Cua 0.87.0、features 全 true、KWin 6.8.4 == kwin/kwin-devel、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）。
- 组合包 1.1.8：`dist/local-dsh-cua-driver-linux-1.1.8.tgz`（SHA256 `89c74f3e…`），`cordis.patch.yml` 仍设置 `CUA_DRIVER_RS_ENABLE_WAYLAND=1` 并固定 `cua-driver mcp --legacy-mcp`；`scripts/ci-check.sh` 与 `scripts/check-versions.sh` PASS。工具面实测：裸 `mcp` 仍为 3 个 packed 工具，`--legacy-mcp` 为 **38** 个 legacy 工具（0.86.0 为 41 个）：移除 `get_guide`/`install_extension`/`run_script`/`verify_state`，新增 `hover`；DSH 提供方未硬编码引用这些工具名。
- 测试实例：web profile 安装 1.1.8；`--dump-config` exit 0；临时 Web 启动日志仅 URL 行；派生 `cua-driver mcp --legacy-mcp` 子进程，exe 指向官方 0.87.0 目录；验证后已停止。
- 主力实例：`plugin_manager install_bundle` 返回 `application: applied`（`version: 1.1.8`、`warnings: []`）；旧 MCP 子进程（0.86.0）未被热装替换，SIGTERM 后由 MCP client 自动重连到 0.87.0；`health_report` overall ok、`build.version=0.87.0`、`exe_sha256=1f3b26a3…`；Web 进程未重启；`list_windows` 与可见窗口截图（`screenshot_frame_valid=true`）正常。
- 升级前在测试实例的先行验证（隔离 daemon，默认 native Wayland）：`bring_to_front` 对 KWrite/KCalc 成功；前景坐标 `click` 未出现 `window_position_unproven`——**PR #10421 所述 KDE 窗口级能力缺失在本机未复现**；**#9638 未回退**（KCalc 置前、KWrite 非活动时 foreground `type_text` 9/9 写入，全部 `effect: confirmed` 带 `value_readback`；无 token 前景输入走 libei）；带 `element_token` 时改走 targeted AT-SPI；后台对 Qt line edit 的 `type_text`/`set_value` 被拒（#10563，前台可用）；录制回归 H.264、2880×1800、`yuv420p`、10 fps、79 帧、7.9s 解码通过；`set_window_frame` 在 KWin 上不可用、后台 `click`/`scroll` 为 `background_unavailable`（均与 0.86.0 相同）。
- 未验证：主力实例上未重跑 #9638 前景文本回读与录制回归（同版本已在测试实例验证）；0.86.0 的 Qt line edit 后台输入对照未取得。
- 详细脱敏结果见 [evidence/verification-0.87.0.md](../evidence/verification-0.87.0.md)。

## 2027-01-01 Cua 0.91.0 升级与回归（组合包 1.1.9）

- 上游变化：0.88.0（4 项特性、21 项修复；#10628 精简为 clap CLI + daemon shell、#10683 Linux 元素暴露键盘焦点、#10854 drag 多点多段路径、#10931 session pointer holds/native crops/Chrome snapshots）、0.89.0（2 项特性、9 项修复；#11314 统一显示原语与多显示器、#11346 CaptureFilter/ExcludedAppsPolicy/active_context/screen_lock）、0.90.0（#11439 默认与偏好应用发现）、0.91.0（2 项特性、10 项修复；#11517 安全提示可关闭、#11548 原生浏览器标签检查与默认浏览器 URL 启动、#11522 screen-lock 准入遵循 locked_input）。tag `cua-driver-rs-v0.91.0` → commit `cb5bef92c6c4c0acaa693a6ba6b2247d16a0f5c0`。
- helper 源码：0.87.0→0.91.0 的 `kwin-target-helper` 主文件 blob 相同（仅上游 `tests/` 目录 blob 不同）；0.84.1 构建的 helper 沿用，未重建。
- 官方 0.91.0 Linux 二进制：完整包 SHA256 `831eef4954583cc021f07048348e223324fe1d540ef565937258dea891f1eaeb`（与发布页一致）；二进制 SHA256 `f2c1ce5142e3e00803adfd1ec784165898d08dc90c08f8373c6cd6fcb4ffb64a`；manifest `portal_capture=true, portal_input=true, wayland_native=true`。
- 测试实例（主力未动）：临时验证组合包 1.1.9-verify.1（cordis 指向 0.91.0 绝对路径）安装到 Inst-01-test web profile；`--dump-config` exit 0；临时 Web（`--port 0 --no-open`）派生 `cua-driver mcp --legacy-mcp`，exe 指向官方 0.91.0 目录；验证后已停止并改装正式 1.1.9 tgz。
- 隔离 daemon（0.91.0，`CUA_DRIVER_RS_ENABLE_WAYLAND=1`）：`health_report: overall ok`、`build.version=0.91.0`、`exe_sha256=f2c1ce51…`、`git_sha` 为空；`list_windows` 返回 5 个窗口；可见 Firefox 窗口 `get_window_state` 返回 `screenshot_frame_valid=true`（250 个元素）；`screen_lock` 返回 `unlocked`；`bring_to_front` 成功（`activated=true`、`exact_window_effect.verified=true`）；`active_context` 在本机返回各字段为 null（记录为观察，不影响窗口操作）。
- 前景文本回归（#9638）：新建 KWrite 临时文件；Firefox 置前后（KWrite 非活动、z 低于 Firefox），foreground `type_text` 依次发送 `CUA0910-S1-`–`CUA0910-S4-` 共 4 个 token，全部 `effect: confirmed`、`route: global_input`，`get_window_state` 回读 4/4 写入（`value` 为四个 token 顺序拼接）。临时 KWrite 与文件已清理。
- 工具面：`--legacy-mcp` 为 **42** 个 legacy 工具（0.87.0 为 38 个）：新增 `active_context`、`browser_window_tabs`、`screen_lock`、`select_browser_tab`；`drag` 描述更新为支持多点多段 `path`；无工具移除。
- 主力切换：`current` 原子切到 `releases/0.91.0-x86_64-unknown-linux-gnu`；`plugin_manager install_bundle` 返回 `application: applied`（`version: 1.1.9`、`warnings: []`）；旧 MCP 子进程（0.87.0）SIGTERM 后由 MCP client 自动重连到新子进程（exe 指向官方 0.91.0 目录），Web 进程未重启。主力 MCP `health_report` 为 `cua-driver 0.91.0 — ok`；`list_windows` 返回 5 个窗口；可见 Firefox 窗口 `get_window_state` 返回 `screenshot_frame_valid=true`（250 个元素，1081×801）；`screen_lock` 返回 `unlocked`；`scripts/post-upgrade-check.sh --strict --recording` PASS（0.91.0、features 全 true、KWin 6.8.4 与 kwin/kwin-devel 一致、helper protocol 2、`health_report: ok`、AT-SPI true、ffmpeg 含 libx264）。
- 未重跑：实际 ScreenCast 录制回归与后台 Qt 输入对照（0.87.0 已记录），本次仅确认 manifest 的 `portal_capture=true` 与 ffmpeg 含 libx264（`post-upgrade-check.sh --strict --recording`）。
- 详细脱敏结果见 [evidence/verification-0.91.0.md](../evidence/verification-0.91.0.md)。

## 基础诊断

```bash
~/.local/bin/cua-driver --version
~/.local/bin/cua-driver kwin-capture status
~/.local/bin/cua-driver call health_report '{}'
gdbus call --session --dest org.cua.KWinTarget --object-path /org/cua/KWinTarget --method org.cua.KWinTarget.GetVersion
```

| 检查 | 结果 | 证据 |
|---|---|---|
| Cua Driver | 0.73.7；`doctor` 基础项通过（0.73.7 的 `doctor` 不检查 helper/捕获细节） | [evidence/verification-summary.md](evidence/verification-summary.md) |
| KWin 捕获/helper | `kwin window capture: on`；`kwin helper: loaded (protocol 2), starts with KWin`；协议版本 2 | [evidence/verification-summary.md](evidence/verification-summary.md) |
| AT-SPI | `org.a11y.Bus` 可达、`IsEnabled=true`；Firefox/Konsole/KCalc 树可读；把 IsEnabled 置 false 后，以 `is_enabled_only` 广告模式重启 Cua 会重新置 true | [evidence/verification-summary.md](evidence/verification-summary.md)、`docs/06` |
| 健康报告 | `health_report` 返回 `overall: ok`；`ax_capability`、`screen_capture_capability`、`wayland_backend` 等 pass | [evidence/verification-summary.md](evidence/verification-summary.md) |
| 原生 Wayland 操作 | 启动 KCalc（KDE 原生窗口），AT-SPI 树显示 `6×7` → `42`；使用 `delivery_mode: foreground` 经 libei 输入 | [evidence/verification-summary.md](evidence/verification-summary.md) |
| DSH MCP 提供方 | DSH 0.3.0-rc.2（组合包 1.0.3）、DSH 0.3.0-rc.3（组合包 1.0.4）与 DSH 0.3.0-rc.4（组合包 1.1.1）下，安装本仓库组合包后 Cua MCP 子进程启动并具备 native Wayland（1.1.x 起不再设置 a11y 广告模式，由 Cua 0.76.1+ 自行处理）；`health_report: overall ok` | [evidence/verification-summary.md](evidence/verification-summary.md) |
| ScreenCast 录制 | 自定义 `portal-input + portal-capture` 构建（0.73.7）经 KDE ScreenCast 录制 14.7s；H.264 / `yuv420p` / 10 fps / 147 帧；可完整解码 | [evidence/verification-summary.md](evidence/verification-summary.md)、[evidence/recording-ffprobe.json](evidence/recording-ffprobe.json) |

## KCalc 操作复核

```bash
~/.local/bin/cua-driver call launch_app '{"name":"kcalc"}'
# 从 list_windows 取得 kcalc 的 pid/window_id 后：
~/.local/bin/cua-driver call get_window_state '{"pid":<pid>,"window_id":<window_id>}' \
  --screenshot-out-file /tmp/kcalc.png
~/.local/bin/cua-driver call run_steps '{"pid":<pid>,"window_id":<window_id>,"delivery_mode":"foreground","steps":[
  {"tool":"press_key","args":{"key":"6"}},
  {"tool":"press_key","args":{"key":"*"}},
  {"tool":"press_key","args":{"key":"7"}},
  {"tool":"press_key","args":{"key":"return"}}]}'
# get_window_state 复核：面板结果显示 42
```

## ScreenCast 录制验证

- 构建：`scripts/build-portal-driver.sh` 流程在 rootless Fedora 45 容器中启用 `cua-driver/portal-input,cua-driver/portal-capture`；产物安装为 `~/.cua-driver/packages/releases/0.73.7-x86_64-unknown-linux-gnu-portal-capture/cua-driver`，`manifest` 显示 `portal_capture=true, portal_input=true, wayland_native=true`，`readelf` 无 libpipewire NEEDED（运行时 dlopen）。
- FFmpeg：用户级静态 FFmpeg n9.1 GPL（含 libx264）安装于 `~/.local/bin/ffmpeg` 与 `~/.local/bin/ffprobe`。
- 首次执行 `cua-driver recording start $HOME/cua-rec-test --video` 时，需要在 KDE 屏幕共享对话框选择显示器并共享；`~/.config/cua-driver/screencast-video.token` 会记录授权。
- 录制 14.7 秒后 `cua-driver recording stop`；`ffprobe -count_frames`：`h264`、`2880×1800`、`yuv420p`、`10/1` fps、`147` 帧、时长 `14.7s`；`ffmpeg -f null -` 完整解码通过（`decode_ok`）。
- 录制产物与原始桌面截图仅用于本地验证，不随仓库分发；仓库只保存不含画面内容的元数据（见 `evidence/`）。

## 上游未决问题与已知回归（截至 2027-01-01）

| 上游条目 | 状态 | 对本仓库的影响 / 处理 |
|---|---|---|
| Cua #9617 + PR #9624 | 已修复并关闭；**0.76.1+ 已包含** | 0.76.3 + 组合包 1.1.0 已移除 `is_enabled_only`/gdbus workaround（临时 0.76.3 验证通过）；旧 0.73.7 继续用组合包 1.0.4 |
| Cua #9618 | open（0.87.0 起官方已提供） | 官方 0.76.3/0.77.0/0.79.0/0.83.0/0.84.1/0.85.0/0.86.0 Linux 二进制仍缺 `portal-capture`（实测 `portal_capture=false`）；**0.87.0 官方构建已启用 `portal-capture`（#10485），本机自 0.87.0 起直接使用官方构建** |
| Cua #9638 | 已修复并在 0.86.0 验证 | KWin 下 `delivery_mode: foreground` 的 `type_text` 可能返回成功但静默丢失短 ASCII 文本；0.76.3、0.77.0、0.79.0、0.83.0、0.84.1 与 0.85.0 上均复现（0.77.0 两轮 3/4 与 2/4，第二轮让出屏幕并关闭鼠标、直接经主力 MCP；0.79.0 KWrite 刚聚焦 4/4、KCalc 置前后 2/4；0.83.0 KWrite 非活动时 0/4、`bring_to_front` 后 4/4；0.84.1 与 0.85.0 见下方对应段落）；上游 2026-12-23 由 PR #10238（commit `4eeb48a`）修复并关闭为 completed，修复位于 0.85.1 tag、不在 0.85.0，自 0.86.0 起包含（源码含 `kwin_input_ready.rs`）；**本机 2026-12-26 在 0.86.0 复测：KWrite 非活动时 9/9 写入、`effect: confirmed` 带 value_readback，修复验证通过（见下方 2026-12-26 段落）；2026-12-29 在 0.87.0 复测同样 9/9；2027-01-01 在 0.91.0 复测 KWrite 非活动 4/4、`effect: confirmed` 带 `value_readback`，未回退**；未确认编辑区焦点时仍应先确认焦点，关键文本建议语义路径/剪贴板或每次独立回读；不要以调用成功作为证明 |
| DSH #15637 | 社区讨论，无官方结论 | KDE Wayland 方案上下文与实测记录 |

## 升级后快速自检

- 先运行 `scripts/post-upgrade-check.sh --strict`（检查：Cua 版本与 manifest、运行中 KWin/`kwin-devel` 版本、KWin helper 加载与 protocol 2、AT-SPI 可用、临时 daemon 的 `health_report`）；录制构建加 `--recording`（要求 `portal_capture` 与带 libx264 的 ffmpeg）。该脚本**不测试文本投递**。
- 文本投递回归（KWrite + 独立回读）：打开 KWrite，写入 `base:A0-` 并点击编辑区使其取得输入焦点，先用一次控制输入或 `get_window_state` 确认编辑区确有焦点，然后切换到另一个窗口，使 KWrite 保持非活动；用 `delivery_mode: "foreground"` 的 `type_text` 发送多个不同的 3 字符 ASCII token（如 `R1-`、`R2-`…），每次等待约 0.5 秒后用 `get_window_state` 回读文本并（建议）录屏/截图核对；确认每个 token 都出现，且活动窗口与焦点恢复。任何“调用成功但文本缺失”都按 #9638 处理，不要只凭成功返回放行。`scripts/post-upgrade-check.sh` 不覆盖该步骤。
- 升级 KWin/Qt 后先注销/重新登录，再运行 `kwin-helper/rebuild-kwin-helper.sh`（脚本会在运行中 KWin 与 `kwin`/`kwin-devel` 不一致时拒绝构建，除非 `--force`），确认 helper protocol 2。
- 升级 DSH/provider 时核对版本匹配（provider 不要盲装 npm `latest`）；升级后检查 profile 的 `file:` 依赖与 CUA MCP 子进程是否已更新。

## DSH 0.3.0-rc.3 复验（2026-12-16）

- 以隔离测试 profile 在 DSH 0.3.0-rc.3 下启动组合包 1.0.3：`cua-driver-linux-mcp` 行的提供方 `0.3.0-rc.2` 因要求 `@deepseek-ai/dsh-computer-use@0.3.0-rc.2` 被 DSH 禁用，Cua MCP 不可用；其余已装插件未被拒绝。
- 将组合包依赖升到 `@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp@0.3.0-rc.3` 并发布 1.0.4 后：`--dump-config` 正常，Web profile 启动日志无兼容性禁用；`cua-driver mcp` 子进程启动，环境包含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1` 与 `CUA_DRIVER_RS_A11Y_ADVERTISE_MODE=is_enabled_only`。
- DSH 0.3.0-rc.3 的 `ui-cua`（内置自动电脑操作插件）在 Linux 上按平台禁用，`cuaEnabled` 不提供，`cua-runtime` 组不加载；Linux 仍由组合包插入的 `cua-driver-linux-registry`（`@deepseek-ai/dsh-computer-use`）提供注册表。
- 系统侧 `scripts/post-upgrade-check.sh` 在 2026-12-16 系统组件更新后通过：Cua Driver 0.73.7、KWin helper protocol 2、`health_report: overall ok`、AT-SPI `IsEnabled=true`。该脚本不测试前景文本投递。

## DSH 0.3.0-rc.4 复验（2026-12-17）

- 在隔离测试实例以 DSH 0.3.0-rc.4 启动组合包 1.1.0（提供方 0.3.0-rc.3）：`cua-driver-linux-mcp` 行的提供方因要求 `@deepseek-ai/dsh-computer-use@0.3.0-rc.3` 被 DSH 禁用，Cua MCP 不可用；其余已装插件未被拒绝。
- 将 `versions.env` 升到 DSH/provider `0.3.0-rc.4`、组合包 1.1.1，并 `npm pack` 生成 `dist/local-dsh-cua-driver-linux-1.1.1.tgz` 与 SHA256 后：测试实例安装，`--dump-config` exit 0、stderr 空；Web profile 启动日志无禁用/跳过/不兼容/错误；`cua-driver mcp` 子进程启动，指向 0.76.3 `portal-capture`，环境含 `CUA_DRIVER_RS_ENABLE_WAYLAND=1`（无旧 A11Y workaround）。
- 主力依赖隔离镜像：feishu/wecom/sidechat `0.3.0-rc.4`、dsh-better-sidebar 0.35.1、dsh-context 0.96.0 与组合包 1.1.1 在 rc.4 下启动无禁用，Cua MCP 子进程正常。
- 主力实例完成文件层切换（运行时 rc.4、上述依赖与组合包 1.1.1）；`--dump-config` exit 0、无禁用，实际运行待重启后生效。
- 系统侧 `scripts/post-upgrade-check.sh --strict` 通过：Cua 0.76.3（portal-capture）、KWin helper protocol 2、`health_report: overall ok`、AT-SPI `IsEnabled=true`；未做前景文本回读回归。

## 复现注意

- 组合包版本 **1.1.9**（DSH 0.3.0-rc.4 + Cua 0.91.0，固定 `mcp --legacy-mcp`；旧 1.1.8 用于 Cua 0.87.0；旧 1.1.7 用于 Cua 0.86.0；旧 1.1.6 用于 Cua 0.85.0；旧 1.1.5 用于 Cua 0.84.1；旧 1.1.4 用于 Cua 0.83.0；旧 1.1.3 用于 Cua 0.79.0；旧 1.1.2 用于 Cua 0.77.0；旧 1.1.1 用于 Cua 0.76.3；旧 1.1.0 用于 DSH 0.3.0-rc.3；**旧 1.0.4 用于 Cua 0.73.7**；1.0.3 用于 DSH 0.3.0-rc.2）；profile 的 `file:` 依赖必须指向 tarball 的持久路径。
- 当前已知限制与上游链接集中列在 README 的“上游跟踪”和本文件的“上游未决问题与已知回归”；升级后不要沿用旧结论，请重新自检。
- 所有截图和验证输出只用于确认功能，不应包含个人桌面或其他应用内容。
