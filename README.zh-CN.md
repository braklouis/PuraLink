# 素链 · PuraLink

[English](README.md) | **简体中文**

**默认纯本地离线剥离分享链接中的追踪参数——零遥测、免费且开源。**

素链（PuraLink）可以自动解析杂乱的分享链接与分享文本，清晰拆解每一个追踪参数究竟暴露了什么信息（账号 ID、设备指纹、分享会话、推荐链路、广告点击标识等），在剥离追踪参数的同时精准保留有效功能参数，保证链接始终正常打开。

---

## 支持平台

- **Apple 原生应用：** **iOS**（含 **iPhone Duo** 双栏自适应布局与 **iOS 分享扩展**）及 **macOS**（SwiftUI + Liquid Glass 液态玻璃、**菜单栏常驻工具**与全局快捷键 **`⌘⇧K`**）
- **系统自动化：** **Apple 快捷指令（`AppIntents`）**，支持自动化单链接与多链接批量净化
- **浏览器扩展（Manifest V3）：** **Safari**（随 iOS / macOS 应用内置）、**Chrome**（`dist/chrome/`）与 **Firefox**（`dist/firefox/`）——永久免费且开源

---

## 核心能力

- **80 套主流平台规则：** 覆盖国内外常见平台（哔哩哔哩、小红书、抖音、快手、微博、知乎、淘宝 / 天猫、京东、拼多多、微信文章、网易云音乐、YouTube、X、Instagram、Threads、Facebook、Reddit、TikTok、Spotify、亚马逊、Google 搜索、Discord、Notion 等）及通用广告追踪参数（`utm_*`、`gclid`、`fbclid`、`msclkid`、`ttclid`、`twclid` 等）。
- **16 种外链跳转包装本地脱壳：** 无需发起网络请求，直接在本地解开 `link.zhihu.com`、`l.facebook.com`、`youtube.com/redirect`、`douban.com/link2`、`weibo.cn/sinaurl`、`out.reddit.com`、`l.instagram.com`、`l.threads.net`、`steamcommunity.com/linkfilter`、`c.pc.qq.com` 等中间跳转页。
- **深度 URL 结构净化：**
  - 移除亚马逊 `/ref=...` 路径嵌入式追踪段，保留商品路径与搜索词。
  - 清理 SPA 路由哈希查询串（例如网易云音乐 `#/song?...`）。
  - 保留功能性必需参数（`xsec_token`、`xsec_source`、`p`、`t`、`list` 等），未识别参数默认安全保留。
- **「保留标题 + 净链」与多链接批量净化：**
  - 支持开启「保留标题」模式，在保留分享文案/标题的同时，将其中的链接替换为净化结果。
  - 粘贴包含多个链接的聊天记录或合集文案时，自动批量拆解并一键复制「全部纯净链接」或「净化后完整文本」。
- **可选匿名短链还原器：**
  - 默认净化 100% 离线；仅当你针对已知短链域名（`b23.tv`、`xhslink.com`、`v.douyin.com`、`t.co`、`bit.ly` 等）**手动点击「还原短链接」**时，才通过无 Cookie、零 `Referer` 的临时 `HEAD` 请求获取目标地址并在本机继续净化。
- **可视化「已保留 vs. 已删除」对比与自定义规则：**
  - 行内高亮对比、按泄露类别分组拆解，支持复制或转发前一键切换任意参数的保留/删除状态。
  - 内置列表模式编辑器、实时 URL 测试台与手写 DSL 规则脚本（`utm_custom`、`ref_*`、`/^fb_.*$/`、`bilibili.com: spm`、`+xsec_token`、`!disabled`），通过本机 App Group（`group.com.zhuziming.cleanlink`）与 Safari 扩展及 iOS 分享扩展实时同步。
- **干净二维码生成、隐私扫码与隐私防护战报海报：**
  - 一键为净化后的链接生成无追踪干净二维码，支持复制图片或系统分享。
  - 支持本机 **VisionKit** 相机扫码与 **CoreImage** 相册选图识别二维码（图片绝不上传），识别后直接进入净化分析。
  - 可生成并导出本地 **隐私防护战报海报卡片**（PNG），直观展示已净化链接数与已拦截追踪参数数。
- **系统级快捷入口与多语言：**
  - **iOS 分享扩展：** 在微信、小红书、B 站、Safari 等任意 App 的系统分享面板中直接净化、微调参数、复制或转发。
  - **macOS 菜单栏扩展：** 支持一键净化剪贴板、全局快捷键 `⌘⇧K` 与 Apple 快捷指令联动。
  - **9 套深色 / 浅色 / 色彩叠加自适应图标**（含 `Pride 彩虹`）、**5 页 Liquid Glass 新手引导**、剪贴板自动识别，以及**简体中文**、**繁体中文（香港）**与 **English** 完整本地化。
- **浏览器扩展进阶工具：**
  - 全链路防追踪清理（包含内置/自定义动态 DNR 规则与受信任点击预拦截，尽量在请求发出前就剥离追踪参数）、**在默认浏览器 / 新标签页打开纯净链接**、弹窗内直接**粘贴清理（单链 / 分享文本 / 批量）**、离线生成与下载**干净二维码 PNG**、右键菜单（「复制纯净链接」/「复制当前页面纯净链接」）、快捷键（`Alt+Shift+C`）、点击切换参数删留、`自动 / 中文 / EN` 语言切换，以及独立的**自定义规则选项页（Options Page）**。
- **可选 Pro：** 核心净化、iOS 分享扩展、macOS 菜单栏、二维码工具与所有浏览器扩展永久免费；原生端提供可选 **素链 PuraLink Pro**（年付 `$0.99`、下载后 24 小时限时 `$1.99` 买断或标准买断 `$2.99`，解锁无限自定义正则/脚本规则、8 款替换图标与本机隐私统计）。

---

## 隐私保护与反指纹架构

默认净化流程**零网络请求**，不含**任何分析或遥测 SDK**，也不保存**任何历史链接记录**（详见 [`PRIVACY.md`](PRIVACY.md)）。

Manifest V3 浏览器扩展采用 **6 层反浏览器指纹识别防护架构**（详见 [`SECURITY.md`](SECURITY.md)）：
1. 零 `web_accessible_resources`（杜绝网页通过 `chrome-extension://`、`moz-extension://` 或 `safari-web-extension://` 探测扩展存在）
2. 全部 `declarativeNetRequest` 规则严格限定为 `main_frame`（防止网页利用 fetch / XHR / image 金丝雀探针检测规则集）
3. 零 DOM 篡改（不改写页面上的 `<a href>` 属性，不挂载 `MutationObserver`）
4. 点击与复制监听强制校验 `event.isTrusted === true`（忽略网页脚本伪造的合成事件探测）
5. 内容脚本完全运行于隔离世界（不向页面注入任何 DOM、CSS、`console.log` 或全局变量）
6. 不篡改 `User-Agent`、HTTP 请求头、`Navigator` 或 `Canvas` 指纹

---

## 构建与安装

### 环境准备
- macOS / iOS 需要 Xcode 16+ 与 [XcodeGen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`）
- 浏览器扩展同步、打包与测试需要 Python 3.10+ 与 Node.js 20+

### 1. 构建 iOS 与 macOS 原生应用（含分享扩展与 Safari 扩展）

```bash
xcodegen generate

# iOS（模拟器）
xcodebuild build \
  -project CleanLink.xcodeproj \
  -scheme CleanLink \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -derivedDataPath build \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO DEVELOPMENT_TEAM=""

# macOS
xcodebuild build \
  -project CleanLink.xcodeproj \
  -scheme CleanLink-macOS \
  -destination 'platform=macOS' \
  -derivedDataPath build-macos \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO DEVELOPMENT_TEAM=""
```

打开 **Safari 设置 → 扩展**（iOS 上为 **设置 → App → Safari 浏览器 → 扩展**）即可开启 **素链 / PuraLink** 扩展。

### 2. 构建与安装 Chrome / Firefox 扩展

将 Swift 规则同步至共享扩展资源并打包 `dist/chrome/` 与 `dist/firefox/`：

```bash
python3 scripts/sync_safari_rules.py && python3 scripts/build_browser_extensions.py
```

- **Chrome / Chromium 内核浏览器（Edge、Brave、Arc）：**
  1. 在地址栏打开 `chrome://extensions`，开启右上角 **开发者模式（Developer mode）**。
  2. 点击 **加载已解压的扩展程序（Load unpacked）**，选择项目根目录下的 `dist/chrome/` 文件夹。
- **Firefox：**
  1. 打开 `about:debugging#/runtime/this-firefox`。
  2. 点击 **临时载入附加组件…**，选择 `dist/firefox/manifest.json`（或使用安装包 `dist/puralink-firefox-1.0.0.zip`）。

### 3. 运行测试与 GitHub Actions CI / 自动发布

```bash
# 浏览器扩展 Manifest、反指纹红线、双语与清洗一致性测试
node scripts/test_safari_extension.mjs

# iOS 原生单元与 UI 测试
xcodebuild test \
  -project CleanLink.xcodeproj \
  -scheme CleanLink \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -derivedDataPath build \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO DEVELOPMENT_TEAM=""
```

- **持续集成（[`.github/workflows/ci.yml`](.github/workflows/ci.yml)）：** 每次推送至 `main`/`master` 或提交 Pull Request 时自动运行规则同步校验（`git diff --exit-code`）、扩展打包、反指纹与一致性测试，并上传 `dist/` 构建产物。
- **自动发布（[`.github/workflows/release-extensions.yml`](.github/workflows/release-extensions.yml)）：** 推送 `v*` 版本标签后自动完成同步、构建与测试，生成 `dist/SHA256SUMS.txt` 校验文件，并发布 GitHub Release 附带 `puralink-chrome-*.zip` 与 `puralink-firefox-*.zip`。

---

## 参与贡献与开源协议

- 欢迎贡献代码或补充平台规则！请阅读 [`CONTRIBUTING.md`](CONTRIBUTING.md) 了解规则编写、同步脚本与本地 Xcode 签名说明，也可使用 [新增平台规则模板](.github/ISSUE_TEMPLATE/new-platform-rule.yml) 与 [问题反馈模板](.github/ISSUE_TEMPLATE/bug-report.yml) 提交 Issue。
- 本项目基于 [MIT License](LICENSE) 开源（`Copyright (c) 2026 Louis Zhu`）。
