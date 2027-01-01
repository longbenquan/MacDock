## MacDock 1.0.1 for Windows 11 x64

[简体中文说明](#中文说明) · [All releases](https://github.com/longbenquan/MacDock/releases) · [Source](https://github.com/longbenquan/MacDock/tree/v1.0.1)

- **Stage Manager and Windows Snap now coexist.** Windows-snapped windows are recognized through the system's snap marker (`IsWindowArranged`), so half-screen, quarter-screen and any split ratio adjusted by dragging the divider all stay out of Stage Manager. Choosing a suggestion in Windows Snap Assist places that window directly into the other half instead of centering it first. The Stage Manager sidebar and left-edge gestures keep working for non-snapped windows.
- **Notification Center moves to the menu bar.** A bell at the far right of the menu bar opens the notification panel; the old notification button in the clock popup is removed.
- **Real notification deletion, mirrored in Windows.** Swiping a card left reveals Delete and removes that notification; a collapsed app group deletes all of its notifications. Clear All removes every notification. Deletions go through the Windows notification platform first and are also removed from Windows Notification Center (Win+N), so both views stay in sync.
- **Grouped, actionable notifications.** Notifications from the same app are stacked and collapsed by default; click the group header to expand or collapse the list. Click the app icon inside a card to focus that app's open window (restoring it if minimized) or launch the app, then clear all of that app's notifications. Clicking elsewhere on a card expands or collapses its body.
- **Adaptive panel height and paging.** The panel grows downward with the notification count up to about half the screen's work area. When there are more notifications, use the ↑/↓ buttons at the bottom-right to page through them. Expanding a notification keeps it fully visible and accounts for its height when laying out the rows below.
- **Repository and update source.** The project, issues and built-in update checks now point to `https://github.com/longbenquan/MacDock`.

### Installation and upgrade

Download `MacDock-V1.0.1-Windows-x64.zip`, right-click and choose **Extract All**, and run `macdock.exe` from the extracted folder. Keep the `fonts` and `scripts` folders together with the executable. This is a portable build; no installer is included.

To upgrade, back up your settings, quit MacDock normally, then replace the files with the new folder. Built-in update checks in V1.0.0 and earlier point to the previous repository, so those versions should download this ZIP manually. Local settings in `%APPDATA%\MacDock-Preview-V2` are preserved.

### Verification and known limits

This build is **unsigned**. Smart App Control may block launch. Verify the ZIP against `SHA256.txt` in the release assets before running it; a SHA-256 match confirms the download contents, not the publisher identity. Keep Windows protections enabled and never disable them to run the app.

Automated checks for this release: `cargo check --locked --all-targets`, `cargo test --locked -- --test-threads=1` (560 passed, 0 failed, 183 ignored), `cargo test --locked stage::`, `cargo test --locked flyout::badges`, and `rustfmt --edition 2021 --check` all passed. Real-device checks covered Stage Manager snap coexistence, Snap Assist direct snapping, divider-resize exemption, notification deletion in both MacDock and Win+N, and notification actions.

## 中文说明

[English](#macdock-101-for-windows-11-x64) · [所有版本](https://github.com/longbenquan/MacDock/releases) · [源码](https://github.com/longbenquan/MacDock/tree/v1.0.1)

- **台前调度与 Windows 分屏共存。** 通过系统贴靠标记（`IsWindowArranged`）识别分屏窗口，半屏、四分屏以及拖动分隔线调整比例后的窗口都不会被台前调度收起。在 Windows Snap Assist 中点选推荐窗口，会直接进入另一半屏，不再先停在屏幕中间。台前调度侧栏与左缘手势对未贴靠的窗口照常可用。
- **通知中心移至菜单栏。** 菜单栏最右侧新增铃铛入口，时间弹窗里的旧通知按钮移除。
- **通知真实删除，并与 Windows 同步。** 单条通知左滑显示「删除」并真实删除该条通知；收起的分组卡片左滑删除该应用分组的全部通知；「全部清除」清除所有通知。删除先经过 Windows 通知平台，再同步移除 Windows 通知中心（Win+N）中的内容，两处保持一致。
- **分组与卡片交互。** 同应用多条通知默认收起为叠放卡片，点分组标题展开或收起子通知列表。点击卡片内的应用图标会聚焦该应用已打开的窗口（最小化时先恢复），找不到窗口才启动应用，成功后会清理该应用的全部通知。点击卡片其他区域展开或收起正文。
- **面板自动延展与翻页。** 通知面板随通知数量向下延展，最高约为当前屏幕工作区高度的一半；超出部分用右下角 ↑/↓ 翻页。展开某条通知时会把它计入可见高度，保证展开项完整显示，下面的通知不会被悄悄挤出可视区。
- **仓库与更新源。** 项目、问题反馈与内置更新检查均指向 `https://github.com/longbenquan/MacDock`。

### 安装与升级

下载 `MacDock-V1.0.1-Windows-x64.zip`，右键选择「全部解压」，运行解压目录中的 `macdock.exe`。请将 `fonts`、`scripts` 文件夹与程序放在一起。本版为便携版，不含安装程序。

升级前建议先备份设置，正常退出 MacDock 后用新目录替换旧文件。V1.0.0 及更早版本内置的更新检查仍指向旧仓库，请手动下载本版 ZIP。本机设置保存在 `%APPDATA%\MacDock-Preview-V2`，不会被覆盖。

### 校验与已知限制

本版**未签名**，智能应用控制可能阻止运行。运行前请用发布资产中的 `SHA256.txt` 核对 ZIP 的哈希；SHA-256 只能确认下载内容完整，不能证明发布者身份。请保持 Windows 安全防护开启，不要为了运行而关闭防护。

本版自动化验证：`cargo check --locked --all-targets`、`cargo test --locked -- --test-threads=1`（560 项通过，0 项失败，183 项忽略）、`cargo test --locked stage::`、`cargo test --locked flyout::badges` 与 `rustfmt --edition 2021 --check` 均通过。实机验收覆盖台前调度分屏共存、Snap Assist 直接分屏、拖动分隔线后不再误收、MacDock 与 Win+N 两处通知删除及通知卡片交互。

### Credits / 致谢

Based on [GodrezJr2/MacDock](https://github.com/GodrezJr2/MacDock) 0.8.4 (MIT). Thanks to the original author **Jayson Christopher Lim** and to **Yuniuy** for the earlier fork releases. This fork is maintained at [longbenquan/MacDock](https://github.com/longbenquan/MacDock).
