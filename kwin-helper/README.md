# KWin target helper

这里包含 Cua KWin target helper（`cua_kwin_target_helper.so`）的上游源码与重建脚本。

- `upstream/`：trycua/cua tag `cua-driver-rs-v0.87.0` 的 `libs/cua-driver/kwin-target-helper` 源码副本（MIT，见 `upstream/LICENSE.md`；含上游 `tests/`）；0.91.0 与 0.87.0 相比仅上游 `tests/` 目录 blob 不同，helper 主源码相同；0.87.0 的 helper 源码与 0.86.0/0.85.0/0.84.1 逐文件相同（`GetWindows` 每条记录含 `surface` 字段）。协议版本仍为 2，本机 0.84.1 构建的 helper 可直接沿用。
- `rebuild-kwin-helper.sh`：先比较运行中 KWin、已安装 `kwin` 与 `kwin-devel` 版本，三者不一致时拒绝构建（`--force` 可覆盖）；通过后构建、安装并执行 `cua-driver kwin-capture on`。`--uninstall` 委托上游卸载脚本。

## 为什么需要它

- KDE Wayland 下，Cua 的原生窗口前景输入（libei）需要 helper 的协议 2 输入门把事件绑定到目标窗口；否则只能使用 AT-SPI 语义动作/截图/激活，或拒绝前景输入。
- helper 是 KWin 在进程内加载的 effect 插件，必须与**运行中的 KWin 精确 ABI** 匹配；它安装到系统插件目录：`/usr/lib64/qt6/plugins/kwin/effects/plugins/cua_kwin_target_helper.so`。
- KWin 6.8 起 desktop entry 白名单检查已移除；Cua 仍会写 `~/.local/share/applications/ai.cua.driver.desktop`（在 6.8.4-3.fc45 上冗余但无害）。

## 构建依赖（Fedora 45）

```bash
sudo dnf install -y --setopt=install_weak_deps=False \
  kwin-devel cmake gcc-c++ extra-cmake-modules \
  qt6-qtbase-devel qt6-qtdeclarative-devel \
  kf6-kconfig-devel kf6-kwindowsystem-devel kf6-kglobalaccel-devel kf6-kcoreaddons-devel \
  libdrm-devel libepoxy-devel wayland-devel libxkbcommon-devel mesa-libEGL-devel mesa-libgbm-devel
```

安装 `kwin-devel` 会带入匹配的构建依赖；构建前确认不会顺带升级正在运行的 KWin。

## 手动构建

```bash
cmake -S upstream -B /tmp/cua-kwin-helper-build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build /tmp/cua-kwin-helper-build --parallel
sudo cmake --install /tmp/cua-kwin-helper-build   # 或使用 pkexec
~/.local/bin/cua-driver kwin-capture on
~/.local/bin/cua-driver kwin-capture status
```

预期：`kwin helper: loaded (protocol 2), starts with KWin`。KWin 升级后运行 `./rebuild-kwin-helper.sh`；若 `dnf` 升级了磁盘上的 KWin 而当前会话仍是旧进程，脚本会检测到版本不一致并拒绝构建，此时需要注销/重登后再执行。

## 回滚

```bash
scripts/uninstall-kwin-helper.sh --dry-run   # 先查看动作
scripts/uninstall-kwin-helper.sh            # 关闭 kwin-capture 并移除 helper
```

等价手工命令是 `cua-driver kwin-capture off` 后删除 `/usr/lib64/qt6/plugins/kwin/effects/plugins/cua_kwin_target_helper.so`。不要只删除 `.so` 而不先 `off`，否则会留下 `kwinrc` 自启键与已加载模块。
