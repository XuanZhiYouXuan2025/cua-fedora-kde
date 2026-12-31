# 04 · KDE ScreenCast 视频录制（portal-capture 构建）

## 结论

- **官方 Cua Driver 0.91.0 Linux 发布二进制已启用 `portal-capture`**（#10485；`cua-driver manifest` 的 `features.portal_capture` 为 `true`），KDE 上 `start_recording(record_video:true)` 直接可用，**无需本地构建**。
- 历史：官方 0.86.0 及更早的 Linux 二进制只启用 `portal-input`、不含 `portal-capture`（2026-12-26 实测 0.86.0 为 `false`），KDE 上会报 `compiled without the 'portal-capture' feature`；上游 #9618 仍 open。**本节其余内容仅在需要自建或使用 0.86.0 及更早版本时才适用**：必须从同版本源码自行构建，并**同时启用** `portal-input` 与 `portal-capture`（`portal-capture` 不隐含 `portal-input`）：

```bash
cargo build --locked --release -p cua-driver \
  --features cua-driver/portal-input,cua-driver/portal-capture
```

- 本仓库用 rootless podman 的 Fedora 45 容器构建（不在宿主装 Rust/开发包），保留官方目录，仅切换 `~/.cua-driver/packages/current` 指向本地构建目录。
- 录制视频还需要带 `libx264` 的 `ffmpeg`（`-c:v libx264 -preset ultrafast -pix_fmt yuv420p -movflags +faststart -an`）；示例将用户级静态 FFmpeg 安装到 `~/.local/bin/ffmpeg` 与 `ffprobe`。

## 构建

### 一键脚本（推荐）

```bash
# 网络受限时先设置代理；容器使用 --network=host，可访问宿主 127.0.0.1 代理
export https_proxy=http://127.0.0.1:18080 http_proxy=http://127.0.0.1:18080
scripts/build-portal-driver.sh
# 产物：$HOME/.cache/cua-portal-build/0.91.0/target/release/cua-driver（按版本隔离缓存）
```

脚本行为：

1. 读取 `versions.env`；先用 `git ls-remote` 校验 tag `cua-driver-rs-v0.91.0` 指向的 commit 与 `CUA_GIT_SHA` 一致。没有缓存时，用 `git clone --depth 1 --filter=blob:none --no-checkout --branch <tag>` + `git sparse-checkout set libs/cua-driver libs/cua libs/images` 只取所需目录（整仓 tar 约数百 MB，下载过慢），checkout 后校验 HEAD 等于 commit。宿主因此需要 `podman` 与 `git`。
2. 用 `registry.fedoraproject.org/fedora:45` 启动 rootless 容器，挂载源码与 `$HOME/.cache/cua-portal-build/0.91.0`；SELinux 下用 `--security-opt label=disable` 避免挂载标签问题。容器内默认使用清华 Fedora 45/x86_64 镜像与 rsproxy crates 镜像（官方 metalink 在部分网络下很慢）；可用 `CUA_DNF_MIRROR_BASE` / `CUA_CARGO_REGISTRY` 覆盖。
3. 容器内 `dnf install`：`git gcc gcc-c++ make pkgconf-pkg-config pkgconf clang rust cargo pipewire-devel wayland-devel libxkbcommon-devel libX11-devel libXi-devel libXtst-devel libXext-devel ca-certificates curl`。实际构建使用 Fedora 45 仓库的 Rust/Cargo 1.100.0（上游 CI 固定 1.97.1；两者均满足源码 `rust-version = 1.95` 基线；如严格复刻 CI，可在容器内改用 rustup 1.97.1）。
4. 源码由上述稀疏克隆得到（含 `.git`），容器内设置 `CUA_DRIVER_GIT_SHA=cb5bef92c6c4c0acaa693a6ba6b2247d16a0f5c0`，使用 `CARGO_TARGET_DIR=/build/target`、`CARGO_HOME=/build/cargo-home` 复用缓存。
5. 产物位于 `$HOME/.cache/cua-portal-build/0.91.0/target/release/cua-driver`；脚本结束时校验 `--version` 为 0.91.0 且 manifest 的 `portal_capture/portal_input/wayland_native` 均为 true。

### 手动等价命令（容器内）

```bash
cd libs/cua-driver/rust
export CUA_DRIVER_GIT_SHA=cb5bef92c6c4c0acaa693a6ba6b2247d16a0f5c0
export CARGO_NET_RETRY=10 CARGO_HTTP_TIMEOUT=120 CARGO_HTTP_MULTIPLEXING=false
cargo build --locked --release -p cua-driver \
  --features cua-driver/portal-input,cua-driver/portal-capture
# 验收构建产物
./target/release/cua-driver manifest | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["binary_version"], d["features"])'
# 期望 features：portal_capture=true, portal_input=true
readelf -d target/release/cua-driver | grep NEEDED   # 不应出现 libpipewire；运行时 dlopen
```

构建说明：

- `portal-capture` 依赖 `ashpd/screencast`、`pipewire-sys 0.10`、`libspa 0.10`；`pipewire-sys`/`libspa-sys` 的 build.rs 通过 pkg-config 和 bindgen 使用头文件（Fedora `pipewire-devel` 同时提供 `libpipewire-0.3.pc`、`libspa-0.2.pc` 与 `spa-0.2` 头；`clang` 提供 libclang）。
- 运行时只需 `libpipewire-0.3.so.0`（Fedora 已安装 `pipewire-libs`）；不链接 libpipewire。
- `cua-driver` 的 `build.rs` 会嵌入 git SHA；tarball 源码务必显式设置 `CUA_DRIVER_GIT_SHA`。
- release profile 是 `lto = "fat"`、`codegen-units = 1`，首次构建较慢；缓存目录需要约 10–20 GB 空间。

## 安装与切换

```bash
scripts/install-portal-driver.sh \
  "$HOME/.cache/cua-portal-build/0.91.0/target/release/cua-driver"
# 或者安装后回滚到官方构建：
scripts/install-portal-driver.sh --rollback
```

- 新目录：`~/.cua-driver/packages/releases/0.91.0-x86_64-unknown-linux-gnu-portal-capture/`；保留官方 `0.91.0-x86_64-unknown-linux-gnu/` 目录不动。
- 切换通过原子符号链接 `~/.cua-driver/packages/current`；`~/.local/bin/cua-driver` 与 desktop entry 的 `Exec=.../packages/current/cua-driver serve` 都随之切换。
- 安装脚本会复制官方目录的 `cua-cursor-theme` 与 `wayland-helper/` 同版本 sidecar，并写 `BUILD_INFO.txt`（源码 tag/commit/features）。
- 版本号为 `0.91.0`（`versions.env`/Cargo.toml）；用 `cua-driver manifest` 的 `features.portal_capture` 与 `BUILD_INFO.txt`（版本/tag/commit/二进制 SHA256）判断是否本地录制构建。
- **切换后必须重启相关进程**：已运行的 `cua-driver mcp` / `serve` 仍持有旧二进制。DSH 中可通过重载/重启 Cua provider 让 MCP 子进程重启（或重启 DSH）；直接 CLI 需重新启动 daemon。切换 `current` 不会自动重启它们。
- 上游官方安装器/`cua-driver update --apply` 会把 `current` 指回官方构建；0.86.0 及更早需在更新后重新安装本地构建（0.87.0 起官方构建已含 `portal-capture`，无需重装）。Cua 0.91.0 的 `manifest.mcp_invocation.args` 为 `["mcp","--legacy-mcp"]`；DSH 组合包 1.1.9 已显式固定该参数。

## FFmpeg

```bash
scripts/install-ffmpeg-user.sh
ffmpeg -hide_banner -encoders | grep -w libx264
ffprobe -version | head -1
```

- 使用 BtbN FFmpeg-Builds `ffmpeg-n9.1-latest-linux64-gpl-9.1.tar.xz`（2026-12-14 下载；tar.xz SHA256 `ca6f9cd1c5e1be3dd9ca00e53dc9094e24124b1dfa4333911008f637542b3cf1`），安装到 `~/.local/bin/ffmpeg` 与 `~/.local/bin/ffprobe`；`ffmpeg` 二进制 SHA256 `442c494e6ad576a38a1462f00729c498c8f40b0971726fe55cd7162dac172e7c`，`ffprobe` 为 `55527b45403c8507d0babc5972cb357ededece893b73945f9dda2fda3307bdab`。
- 需要 GPL 构建（带 `libx264`）；不要假定 `ffmpeg-free` 带 `libx264`。
- 该静态包是用户级安装，未修改宿主包数据库；`~/.local/bin` 在 DSH MCP 子进程的 PATH 中。

## KDE ScreenCast 授权与录制

```bash
# CLI 方式：先启动带 native Wayland 路由的 daemon（或使用 DSH 组合包启动的 MCP）
export CUA_DRIVER_RS_ENABLE_WAYLAND=1
cua-driver serve &
cua-driver status
cua-driver recording start $HOME/cua-rec-test --video
# 此时 KDE 弹出屏幕共享对话框；60 秒内由用户选择显示器并点“共享”
# 录制几秒并做少量操作，然后：
cua-driver recording stop
```

或通过 MCP：

```jsonc
// 保持同一 MCP 连接；首次等待约 60s 授权（启动等待上限约 93s）
{"name":"start_recording","arguments":{"output_dir":"$HOME/cua-rec-test","record_video":true}}
// 执行被录制的动作，然后：
{"name":"stop_recording","arguments":{}}
```

细节：

- 请求类型为 `SourceType::Monitor`、单输出、光标嵌入（`CursorMode::Embedded`），只录一个显示器全屏，不含音频（`-an`）。
- 授权 token 写入 `~/.config/cua-driver/screencast-video.token`（0600）；但 KDE/portal 可能按二进制身份重新验证，本地构建首次仍可能要求再次授权。
- 输出目录包含 `recording.mp4`、`session.json` 与 `turn-NNNNN/`。
- 实际帧率为 **10 fps**（源码常量 `FPS=10`；MCP 工具描述中的 30 fps 与实现不一致）。
- 常见失败：无 `portal-capture`（0.86.0 及更早的官方二进制；0.87.0 官方构建已含）；无 ffmpeg（`ffmpeg is required for portal ScreenCast video capture`）；缺 libx264；缺 `libpipewire-0.3.so.0`；portal 授权 60s 超时/拒绝；首帧 10s 超时。
- `recording render` 额外需要 `ffprobe`。

## 验证输出

```bash
ls -lh $HOME/cua-rec-test/recording.mp4 $HOME/cua-rec-test/session.json
ffprobe -v error -select_streams v:0 -count_frames \
  -show_entries stream=codec_name,width,height,pix_fmt,r_frame_rate,nb_frames,nb_read_frames,duration:format=duration,size \
  -of json $HOME/cua-rec-test/recording.mp4
ffmpeg -v error -i $HOME/cua-rec-test/recording.mp4 -f null -
```

期望：H.264、`yuv420p`、`r_frame_rate=10/1`、`nb_read_frames > 0`，可完整解码。0.73.7、0.76.3 与 0.77.0 的历史构建/录制验收结果见 [05-verification.md](05-verification.md) 与 `evidence/`；0.77.0 的录制结果见 `evidence/verification-0.77.0.md`，0.79.0 的见 `evidence/verification-0.79.0.md`，0.83.0 的见 `evidence/verification-0.83.0.md`，0.84.1 的见 `evidence/verification-0.84.1.md`，0.85.0 的见 `evidence/verification-0.85.0.md`，0.86.0 的见 `evidence/verification-0.86.0.md`，0.87.0（官方构建直接录制）的见 `evidence/verification-0.87.0.md`，0.91.0 的见 `evidence/verification-0.91.0.md`（本次未重跑实际录制）。

## 限制

- 只录单显示器全屏；不录窗口；无音频。
- 本地构建无官方签名/Sigstore；升级上游后需按同 tag 重建。
- 高分辨率/高负载下录制可能超时或报错；先在小屏验证。
- 上游 KDE/KWin 支持仍为 Experimental；helper、portal 授权和构建 feature 三者缺一不可（静态截图只需 helper/捕获，不需要 portal-capture）。
