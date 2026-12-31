# SOURCE · 来源、版本与许可

- 整理时间：2026-12-14（Asia/Shanghai）；2026-12-16 更新 Cua 0.76.3 / 组合包 1.1.0（DSH 0.3.0-rc.3）；2026-12-17 更新 DSH 0.3.0-rc.4 / 组合包 1.1.1；2026-12-19 适配 KWin 6.8.4-3.fc45 并更新 Cua 0.77.0 / 组合包 1.1.2；2026-12-20 更新 Cua 0.79.0 / 组合包 1.1.3；2026-12-22 更新 Cua 0.83.0 / 组合包 1.1.4；2026-12-23 更新 Cua 0.84.1 / 组合包 1.1.5；2026-12-24 更新 Cua 0.85.0 / 组合包 1.1.6；2026-12-26 更新 Cua 0.86.0 / 组合包 1.1.7；2026-12-29 更新 Cua 0.87.0 / 组合包 1.1.8；2027-01-01 更新 Cua 0.91.0 / 组合包 1.1.9；版本值统一见 `versions.env`。
- 适配环境基线：Fedora 45 KDE Plasma Desktop Edition（x86_64），KWin 6.8.4-3.fc45，Wayland。

## 上游与版本

| 组件 | 版本/标签 | 来源 | 说明 |
|---|---|---|---|
| Cua Driver | 0.91.0 | <https://github.com/trycua/cua/releases/tag/cua-driver-rs-v0.91.0> | 官方 Linux 构建（`wayland_native`/`portal-input`/`portal-capture` 全 true；commit `cb5bef92c6c4c0acaa693a6ba6b2247d16a0f5c0`；完整包 SHA256 `831eef49…`，二进制 SHA256 `f2c1ce51…`） |
| Cua KWin target helper | 源码副本取自 tag `cua-driver-rs-v0.87.0`（0.87.0→0.91.0 仅上游 `tests/` 目录 blob 不同，helper 主源码相同；0.87.0 与 0.86.0/0.85.0/0.84.1 相同；0.84.1 相对 0.83.0 有改动：`GetWindows` 每条记录新增 `surface` 字段，即客户端表面含自绘阴影） | <https://github.com/trycua/cua/tree/cua-driver-rs-v0.87.0/libs/cua-driver/kwin-target-helper> | MIT；副本在 `kwin-helper/upstream/`（含 `LICENSE.md` 与上游 `tests/`） |
| Cua Driver 源码（录制构建） | 0.86.0 及更早的历史构建用；当前基线 0.91.0 官方构建已含 `portal-capture` | <https://github.com/trycua/cua/tree/cua-driver-rs-v0.91.0/libs/cua-driver/rust> | 仅历史版本或需要自建时用于构建带 `portal-capture` 的本地版本，见 docs/04 |
| DSH | 0.3.0-rc.4 | 当前验证版本（组合包 1.1.9；旧 1.1.8 对应 Cua 0.87.0，1.1.7 对应 Cua 0.86.0，1.1.6 对应 Cua 0.85.0，1.1.5 对应 Cua 0.84.1，1.1.4 对应 Cua 0.83.0，1.1.3 对应 Cua 0.79.0，1.1.2 对应 Cua 0.77.0，1.1.1 对应 Cua 0.76.3，1.1.0 对应 0.3.0-rc.3，1.0.4 对应 Cua 0.73.7，0.3.0-rc.2 对应 1.0.3） | 官方提供方行由本地组合包挂载 |
| DSH Cua Driver MCP 提供方 | 0.3.0-rc.4（0.3.0-rc.3 对应 1.1.0；0.3.0-rc.2 对应 1.0.3） | <https://www.npmjs.com/package/@deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp> | 仅安装到 DSH profile；镜像安装时可使用 `registry.npmmirror.com` |
| KWin / Plasma | 6.8.4-3.fc45 | Fedora 45 仓库 | 测试版本；helper 需与运行中的 KWin ABI 匹配 |
| 静态 FFmpeg（录制用） | n9.1-34-g0cad0744d7-20261214（GPL build，含 libx264） | <https://github.com/FFmpeg-Builds/FFmpeg-Builds/releases/tag/latest>，资产 `ffmpeg-n9.1-latest-linux64-gpl-9.1.tar.xz` | 仅安装到 `~/.local/bin/{ffmpeg,ffprobe}`；不随本仓库分发；tar.xz SHA256 `ca6f9cd1c5e1be3dd9ca00e53dc9094e24124b1dfa4333911008f637542b3cf1` |
| 构建容器 | Fedora 45（rootless podman） | `registry.fedoraproject.org/fedora:45` | 构建 portal-capture 版本时临时使用；宿主不安装 Rust 或 PipeWire 开发包 |

## 系统构建依赖

构建 KWin helper 的核心包包括 `kwin-devel`、`cmake`、`gcc-c++`、`extra-cmake-modules`、`qt6-qtbase-devel`、`qt6-qtdeclarative-devel`、`kf6-k{config,windowsystem,globalaccel,coreaddons}-devel`、`libdrm-devel`、`libepoxy-devel`、`wayland-devel`、`libxkbcommon-devel`、`mesa-lib{EGL,GBM}-devel`；完整传递依赖交由 dnf 解析。

录制构建（`scripts/build-portal-driver.sh`）在容器内安装 Rust/Cargo（Fedora 45 仓库 1.100.0）、`clang`、`pipewire-devel`、`wayland-devel`、`libxkbcommon-devel`、`libX11-devel`、`libXi-devel`、`libXtst-devel`、`libXext-devel` 等；不改宿主包数据库。上游戏 tag 的 `rust-toolchain.toml` 固定 1.97.1，实际构建使用 Fedora 1.100.0（满足源码 `rust-version = 1.95`），如需完全对齐 CI 可在容器内用 rustup 安装 1.97.1。

## 仓库内文件性质

- 本仓库原创部分（`README.md`、`SOURCE.md`、`docs/`、`scripts/`、`dsh-bundle/`、`kwin-helper/rebuild-kwin-helper.sh`、`skills/` 与 `evidence/` 中自编内容）采用 **MIT + NO CLAUDE License（MITNC-1.0，SPDX：`LicenseRef-MITNC-1.0`）**，全文见 [LICENSE](LICENSE)：对所有非排除方给予 MIT 式许可（允许商业使用），明确排除 Anthropic, PBC 及其关联方、代表其行事的人员/承包商/代理、其爬虫、训练/评估/蒸馏等管线、产品与内部研究模型，并保留文本与数据挖掘权利（含 EU DSM Directive Art. 4(3)）。此前已发布的 `v0.1.0`–`v0.1.5` 版本仍按其原有 MIT License 授权，本变更不追溯既往版本。
- `kwin-helper/upstream/`：trycua/cua 的 MIT 许可源码副本（保持原样，另附上游 `LICENSE.md`）。
- `versions.env`：适配版本的单一来源；`scripts/check-versions.sh` 校验组合包和 `dist/` 产物。
- `dsh-bundle/`、`scripts/`、`docs/`、`README.md`、`SOURCE.md`：适配过程中编写的配置、脚本与文档。
- `dist/`：用 `npm pack` 生成的本地组合包；不含上游二进制（1.1.9 面向 DSH 0.3.0-rc.4 + Cua 0.91.0 并固定 `--legacy-mcp`；1.1.8 面向 Cua 0.87.0；1.1.7 面向 Cua 0.86.0；1.1.6 面向 Cua 0.85.0；1.1.5 面向 Cua 0.84.1；1.1.4 面向 Cua 0.83.0；1.1.3 面向 Cua 0.79.0；1.1.2 面向 Cua 0.77.0；1.1.1 面向 Cua 0.76.3；1.1.0 面向 DSH 0.3.0-rc.3；1.0.4/1.0.3 保留给旧环境）。
- `evidence/`：脱敏后的验证摘要，以及不含机器路径的录制元数据。

## 运行时外部路径

- Cua Driver：`~/.cua-driver/`、`~/.local/bin/cua-driver`。
- KWin helper：`/usr/lib64/qt6/plugins/kwin/effects/plugins/cua_kwin_target_helper.so`。
- KWin 配置：`~/.config/kwinrc` 的 `[Plugins] cua_kwin_target_helperEnabled=true`；desktop entry：`~/.local/share/applications/ai.cua.driver.desktop`。
- DSH profile：`$DSH_HOME/profiles/web/`（具体位置取决于 DSH 安装布局）。
