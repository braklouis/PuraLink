# Privacy Policy / 隐私政策

**Effective Date / 生效日期:** 2026-12-09  
**Applies to / 适用产品:** PuraLink · 素链 (iOS, iOS Share Extension, macOS, Safari Web Extension, Chrome Extension, Firefox Add-on)

---

## English

PuraLink is built around a strict zero-collection architecture. We do not collect, transmit, sell, or share any personal data or browsing data.

### 1. Offline-by-Default Execution & Opt-In Short-Link Expansion
- **100% On-Device Default Cleaning:** All link extraction, batch cleaning, tracking-parameter inspection, redirect-wrapper unwrapping, hash-route cleaning, Amazon `/ref=` path trimming, QR code generation, and custom rule matching run **100% locally on your device** with **zero network requests**.
- **No Developer Backend:** PuraLink operates no developer servers, does not fetch remote rule lists, and performs zero background network activity.
- **Opt-In Manual "Expand Short Link" (iOS / macOS):** Standard cleaning never resolves short links over the network. Only when you **explicitly tap** the **Expand Short Link** button for a recognized shortener (such as `b23.tv`, `xhslink.com`, `v.douyin.com`, `t.co`, or `bit.ly`) does PuraLink execute an ephemeral, zero-cookie, zero-`Referer`, no-cache `HEAD` request (falling back to a minimal `Range: bytes=0-0` request only if a server responds with HTTP `405`) directly to the short-link host to read its redirect `Location` header, and then cleans the resolved target URL locally.

### 2. Zero Analytics, Telemetry, or URL History
- **No analytics or telemetry:** PuraLink contains no third-party analytics, crash-reporting SDKs, advertising SDKs, or tracking beacons.
- **No URL or browsing history stored:** Links you inspect in the main app, Share Extension, Menu Bar Extra, Apple Shortcuts, or Safari / Chrome / Firefox are processed ephemerally in memory and are **never saved to disk, synced, or logged**.
- **Apple Privacy Manifest & Firefox Data Disclosure:** On Apple platforms, `PrivacyInfo.xcprivacy` declares `NSPrivacyTracking = false` and `NSPrivacyCollectedDataTypes = []`. On Firefox, `browser_specific_settings.gecko.data_collection_permissions` declares `required: ["none"]`.

### 3. Local Storage & App Group (`group.com.zhuziming.cleanlink`)
PuraLink stores only your local preferences, user-authored rules, and aggregate integer counters on-device:

- **iOS, macOS & Extensions App Group (`group.com.zhuziming.cleanlink`, declared under `NSPrivacyAccessedAPICategoryUserDefaults` / `CA92.1`):**
  - Shared strictly on-device between the PuraLink main app, the **iOS Share Extension**, and the **Safari Web Extension** so they stay in sync offline:
    - Your custom rules (`customRules.v1`)
    - Language preference (`appLanguage`)
    - Aggregate privacy counters (`privacyStats.totalLinksCleaned.v1`, `privacyStats.totalParamsRemoved.v1`)—numbers only, with zero URLs or browsing history attached.
  - Other local app preferences (appearance mode, clipboard auto-clean toggle, keep-title preference, onboarding state, and macOS selected app icon) remain in local `UserDefaults`.
- **Safari, Chrome & Firefox Extensions (`browser.storage.local`):**
  - Extension enabled/paused toggle (`enabled`), language override (`language`), and clean-on-copy toggle (`cleanOnCopy`).
  - Per-site allowlist domains you explicitly pause (`allowlist`).
  - Browser-side custom rules (`customRules`).
  - Aggregate counters (`stats.totalCleanedLinks`, `stats.totalRemovedParams`)—numbers only, with zero URLs attached.

You can reset stats, remove custom rules, or clear allowlisted domains at any time from the app or extension UI, or by uninstalling the app/extension.

### 4. Device, Clipboard & Browser Permissions
- **Clipboard (iOS / macOS):** When "Clean clipboard on open" is enabled (or when you invoke the Menu Bar action / `⌘⇧K` shortcut), PuraLink reads the clipboard locally solely to extract and clean URLs. iOS prompts for paste permission as enforced by the OS, and you can disable auto-clean anytime in Settings.
- **Camera & Photo Library — Optional QR Code Scanner (iOS / macOS):** Only when you explicitly open **Scan QR Code**, PuraLink processes camera frames via Apple's on-device **VisionKit** or inspects a photo you pick via **PhotosPicker** locally using **CoreImage** (`CIDetectorTypeQRCode`). No photos, camera frames, or QR payloads ever leave your device.
- **Browser Extension Permissions (`declarativeNetRequest`, `webNavigation`, `contextMenus`, `storage`, `tabs`, `activeTab`, `<all_urls>`):** Operate strictly on-device with zero telemetry to strip known tracking parameters on `main_frame` navigations, unwrap local redirect wrappers, provide the right-click **Copy Clean Link** context menu and `Alt+Shift+C` shortcut, and display or toggle the Kept vs. Removed parameters for the current tab in the popup. PuraLink does **not** request `declarativeNetRequestFeedback` or `web_accessible_resources`.

### 5. In-App Purchases (iOS / macOS)
- Optional **PuraLink Pro** subscriptions and lifetime unlocks are processed directly by Apple via **StoreKit**. PuraLink does not receive or store your payment details, billing address, or Apple Account identity.

### 6. Contact
For privacy questions or requests, please open an issue on the project's GitHub repository or contact the maintainer (`Louis Zhu`).

---

## 中文

素链（PuraLink）以「零采集」为核心原则设计。我们不收集、不上传、不出售也不共享任何个人数据或浏览记录。

### 1. 默认 100% 离线运行与可选手动短链还原
- **默认净化 100% 本机离线：** 所有的链接提取、多链接批量净化、追踪参数识别、外链跳转脱壳、Hash 路由清理、Amazon `/ref=` 路径清理、干净二维码生成以及自定义规则匹配，均 **100% 在你的设备本地完成**，默认**零网络请求**。
- **无开发者后端服务器：** 素链没有开发者服务器，不在线拉取规则列表，也不存在任何后台静默联网行为。
- **可选手动点击「还原短链接」（iOS / macOS）：** 默认净化绝不会联网解析短链。仅当你针对已知短链域名（如 `b23.tv`、`xhslink.com`、`v.douyin.com`、`t.co`、`bit.ly` 等）**主动点击**「还原短链接」按钮时，素链才会通过无 Cookie、无缓存、零 `Referer` 的临时隐私会话发起一次 `HEAD` 请求（仅当目标服务器返回 HTTP `405` 时回退为最小化 `Range: bytes=0-0` 请求）以读取重定向 `Location` 目标地址，并在本机继续完成净化。

### 2. 零统计分析、零遥测、零链接历史
- **无分析与遥测：** 素链不包含任何第三方统计、崩溃遥测、广告 SDK 或追踪信标。
- **不保存链接或浏览历史：** 无论是在主应用、iOS 分享扩展、macOS 菜单栏、Apple 快捷指令（Shortcuts），还是在 Safari / Chrome / Firefox 中处理的链接，均只在内存中即时解析，**绝不写入磁盘、绝不同步、绝不留存历史**。
- **平台隐私声明：** 在 Apple 平台上，`PrivacyInfo.xcprivacy` 声明 `NSPrivacyTracking = false` 且 `NSPrivacyCollectedDataTypes = []`；在 Firefox 上，manifest 中的 `data_collection_permissions` 声明 `required: ["none"]`。

### 3. 本地存储与 App Group（`group.com.zhuziming.cleanlink`）
素链仅在本地保存你的偏好设置、用户自行编写的规则以及纯数字统计计数：

- **iOS、macOS 与系统扩展共享组（`group.com.zhuziming.cleanlink`，对应隐私清单 `NSPrivacyAccessedAPICategoryUserDefaults` / `CA92.1`）：**
  - 仅在设备本地用于素链主应用、**iOS 分享扩展（Share Extension）** 与 **Safari 扩展** 之间的离线状态同步，共享内容仅限于：
    - 自定义规则（`customRules.v1`）
    - 应用语言偏好（`appLanguage`）
    - 累计净化计数（`privacyStats.totalLinksCleaned.v1`、`privacyStats.totalParamsRemoved.v1`）——仅保存整数计数，不包含任何 URL 或浏览记录。
  - 其他应用设置（外观模式、剪贴板自动清理开关、保留原文标题偏好、引导页状态与 macOS 应用图标选择）仅保存在本机 `UserDefaults` 中。
- **Safari、Chrome 与 Firefox 浏览器扩展（`browser.storage.local`）：**
  - 扩展总开关（`enabled`）、弹窗语言设置（`language`）及复制清理开关（`cleanOnCopy`）。
  - 你手动加入「此网站暂停」的域名白名单（`allowlist`）。
  - 浏览器端自定义规则（`customRules`）。
  - 累计净化计数（`stats.totalCleanedLinks`、`stats.totalRemovedParams`）——仅保存整数计数，不包含任何 URL。

你可以随时在应用或扩展界面中重置统计、删除自定义规则或移除白名单域名，也可以通过卸载应用或扩展彻底清除所有本地数据。

### 4. 设备权限、剪贴板与浏览器扩展权限说明
- **剪贴板（iOS / macOS）：** 仅在开启「打开时自动清理剪贴板」，或主动触发 macOS 菜单栏 / 全局快捷键 `⌘⇧K` 时，素链才会在本机读取剪贴板中的链接并完成清理；iOS 系统会在读取时按系统规范弹窗提示，你也可以随时在「设置」中关闭自动读取。
- **相机与相册——可选隐私扫码（iOS / macOS）：** 仅当你主动打开「扫描二维码」时，素链才会调用系统本机 **VisionKit** 相机识码或通过 **PhotosPicker** 读取你选中的单张图片并在本机用 **CoreImage**（`CIDetectorTypeQRCode`）解码。任何图像帧或照片都不会离开你的设备。
- **浏览器扩展权限（`declarativeNetRequest`、`webNavigation`、`contextMenus`、`storage`、`tabs`、`activeTab`、`<all_urls>`）：** 全部严格在本地运行且零遥测，用于拦截并移除 `main_frame` 主文档导航中的追踪参数、在本机脱壳外链跳转、提供右键「复制纯净链接」菜单与 `Alt+Shift+C` 快捷键，以及在弹窗中展示与切换当前标签页的「保留 vs. 删除」参数明细。素链**不申请** `declarativeNetRequestFeedback` 或 `web_accessible_resources`。

### 5. 应用内购买（iOS / macOS）
- 可选的 **素链 PuraLink Pro** 订阅/买断均由 Apple 通过 **StoreKit** 直接处理。素链不会获取或保存你的支付信息、账单地址或 Apple 账号信息。

### 6. 联系方式
如有任何隐私相关问题，欢迎在 GitHub 仓库提交 Issue 或联系维护者（`Louis Zhu`）。
