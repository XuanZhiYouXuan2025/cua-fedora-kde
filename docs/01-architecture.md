# 01 · 架构与组件关系

## 组件

```text
DSH (web profile, 0.3.0-rc.4)
  └─ @local/dsh-cua-driver-linux (本地组合包, 1.1.9)
       ├─ @deepseek-ai/dsh-computer-use           (provider registry)
       └─ @deepseek-ai/dsh-experimental-computer-use-cua-driver-mcp
            └─ cua-driver mcp --legacy-mcp  (~/.local/bin/cua-driver)
                 ├─ CUA_DRIVER_RS_ENABLE_WAYLAND=1
                 ├─ AT-SPI  -> 应用窗口树、语义动作
                 ├─ KWin ScreenShot2 / org.kde.plasma_window_management -> 窗口/截图/激活
                 └─ libei + xdg-desktop-portal RemoteDesktop -> 前景输入
                         └─ KWin 输入过滤门: org.cua.KWinTarget (KWin helper, 协议 2)
```

- **Cua Driver CLI**：0.91.0，用户级安装；MCP 模式下由 DSH 启动并拥有 runtime。
- **KWin target helper**：KWin effect 插件，导出 `org.cua.KWinTarget`，协议 2 提供输入门（只门控本驱动 libei 设备，且只放行目标窗口及 transient）。它不创建或注入输入，也不提供激活。
- **`cua-driver kwin-capture on`**：写用户开关与 desktop entry，通过 KWin `listOfEffects` 发现 helper，写 `kwinrc` 并 `loadEffect`，无需重启 KWin。KWin 6.8 起不再检查 desktop entry 白名单（6.7 及更旧需要）。
- **AT-SPI**：`at-spi2-core 2.62.2`；Cua 通过 D-Bus `org.a11y.Bus` 读取树。Cua ≥ 0.76.1 已包含 PR #9624，会自动处理 `org.a11y.Status.IsEnabled`；旧 Cua 0.73.7 需要组合包 1.0.4 的 `is_enabled_only`/gdbus workaround。
- **DSH 组合包**：只把官方提供方 npm 依赖安装到 profile 内；1.1.9 启动脚本只设置 `CUA_DRIVER_RS_ENABLE_WAYLAND=1` 然后 `exec cua-driver mcp --legacy-mcp`，不安装全局自启动、不再改写 AT-SPI 开关。Cua 0.77.0+ 的裸 `mcp` 默认只列 packed 工具面（0.85.0 为 4 个；0.86.0 为 3 个：`apps`/`browser`/`computer`），`--legacy-mcp` 提供 legacy 工具面（0.79.0 实测 66 个、0.83.0 63 个、0.85.0 55 个、0.86.0 41 个：0.86.0 移除 15 个旧工具、新增 `set_agent_cursor`）；0.87.0 为 38 个（移除 `get_guide`/`install_extension`/`run_script`/`verify_state`，新增 `hover`）；0.91.0 为 42 个（新增 `active_context`/`browser_window_tabs`/`screen_lock`/`select_browser_tab`，`drag` 支持多点多段 `path`）。DSH 提供方未硬编码引用这些被移除的工具。
- **录制（ScreenCast）**：`start_recording(record_video:true)` 在 KDE 需要 `portal-capture` feature、ffmpeg 与 xdg-desktop-portal ScreenCast 授权；官方 **0.91.0** Linux 构建已启用该 feature（#10485），0.86.0 及更早仍需本地构建（#9618 open），详见 `04-screencast-recording.md`。

## 输入与安全边界

- 原生 Wayland 下，Wayland 安全模型不允许后台向非焦点窗口注入原始输入；Cua 只在 **前景** 路由可用，目标窗口需先激活。
- helper 输入门让 libei 事件本身绑定到目标窗口：焦点被抢走时事件被拦截并计数，调用以 `input_interrupted` 失败；无法在后台输入。
- 纯 AT-SPI 语义动作（`element_token`、`set_value`）不需要 helper；KWin 窗口截图/激活也不需要 helper。
- 原始输入会短暂改变焦点/指针，属于 Cua 的设计行为；执行前确认目标窗口与数据。
- 需要独立虚拟会话/不干扰宿主桌面的任务，可考虑 kwin-mcp（虚拟 KWin + AT-SPI）；Cua 适配不提供后台原始输入。
