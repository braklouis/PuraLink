# PuraLink · 素链

**English** | [简体中文](README.zh-CN.md)

**Strip tracking parameters from share links—offline by default, zero telemetry, free & open-source.**

PuraLink inspects messy share links and text, reveals exactly what each tracking parameter exposes (account ID, device ID, session, referrer, ad click ID), and strips trackers while preserving functional tokens so links never break.

---

## Platforms

- **Native Apple Apps:** **iOS** (including **iPhone Duo** adaptive two-column layout & **iOS Share Extension**) and **macOS** (SwiftUI + Liquid Glass, **Menu Bar Extra**, and **Global Shortcut `⌘⇧K`**)
- **System Automation:** **Apple Shortcuts (`AppIntents`)** for single-link and multi-link cleaning workflows
- **Browser Extensions (Manifest V3):** **Safari** (bundled with iOS/macOS), **Chrome** (`dist/chrome/`), and **Firefox** (`dist/firefox/`) — completely free & open-source

---

## Key Capabilities

- **80 Platform Rule Sets:** Covers major domestic (Bilibili, Xiaohongshu, Douyin, Kuaishou, Weibo, Zhihu, Taobao/Tmall, JD, Pinduoduo, WeChat, NetEase Cloud Music, etc.) and international (YouTube, X, Instagram, Threads, Facebook, Reddit, TikTok, Spotify, Amazon, Google Search, Discord, Notion, etc.) platforms, plus generic ad parameters (`utm_*`, `gclid`, `fbclid`, `msclkid`, `ttclid`, `twclid`, ...).
- **16 Local Redirect Wrappers:** Unwraps intermediate jump links (`link.zhihu.com`, `l.facebook.com`, `youtube.com/redirect`, `douban.com/link2`, `weibo.cn/sinaurl`, `out.reddit.com`, `l.instagram.com`, `l.threads.net`, `steamcommunity.com/linkfilter`, `c.pc.qq.com`, etc.) directly on-device without network requests.
- **Deep URL Structure Cleaning:**
  - Strips Amazon `/ref=...` embedded path trackers while keeping product paths and search parameters intact.
  - Cleans SPA `#/route?...` hash queries (such as NetEase Cloud Music `#/song?...`).
  - Preserves functional parameters (`xsec_token`, `xsec_source`, `p`, `t`, `list`, etc.) and keeps unrecognized parameters by default.
- **Keep Title + Clean Link & Multi-Link Batch Cleaning:**
  - Toggle **Keep Title + Clean Link** to preserve surrounding share text/titles while replacing embedded URLs with their cleaned versions.
  - Paste multi-link messages to inspect and clean every link at once, copying either clean URLs only or the full cleaned text.
- **Opt-In Anonymous Short-Link Expander:**
  - Default cleaning is 100% offline. When you explicitly tap **Expand Short Link** for recognized shorteners (`b23.tv`, `xhslink.com`, `v.douyin.com`, `t.co`, `bit.ly`, etc.), PuraLink sends an ephemeral, zero-cookie, zero-`Referer` `HEAD` request to resolve the destination URL and strips its trackers locally.
- **Visual Kept vs. Removed Diff & Custom Rules:**
  - Inline diff highlighting (`Kept` vs. `Removed`), exposure breakdown by category, and one-tap per-parameter keep/remove overrides before copying or sharing.
  - Interactive rule editor, live URL tester, and hand-written DSL script mode (`utm_custom`, `ref_*`, `/^fb_.*$/`, `bilibili.com: spm`, `+xsec_token`, `!disabled`) synced locally to Safari & Share Extension via App Group (`group.com.zhuziming.cleanlink`).
- **Clean QR Code Generator, Privacy QR Scanner & Poster Card:**
  - Generate crisp QR codes for cleaned URLs with one-tap image copy/share.
  - Scan QR codes via on-device **VisionKit** camera or **CoreImage** photo picker—zero images leave your device—and inspect/clean decoded links immediately.
  - Export an on-device **Privacy Protection Poster Card** (PNG) summarizing your total links cleaned and tracking parameters removed.
- **Native Integrations & Localization:**
  - **iOS Share Extension** to clean, toggle parameters, copy, or forward directly from any system share sheet.
  - **macOS Menu Bar Extra** with `⌘⇧K` global shortcut and **Apple Shortcuts** support.
  - **9 Light / Dark / Tinted adaptive icons** (including `Pride`), **5-page Liquid Glass onboarding**, clipboard auto-clean, and full localization in **English**, **简体中文**, and **繁體中文（香港）**.
- **Browser Extension Power Tools:**
  - Thorough pre-request cleaning (`main_frame` DNR rules including synced/custom rules + trusted click interception so tracking URLs aren't sent in the first place), **Open Clean Link in Default Browser / New Tab**, inline offline **Clean QR Code** generation & PNG download, built-in **Quick Clean (Paste)** panel for links/share-text/batch URLs, right-click context menus, keyboard shortcut (`Alt+Shift+C`), interactive per-parameter Kept/Removed toggles, `Auto / 中文 / EN` language switch, and a dedicated **Custom Rules Options Page** (List + DSL + Live Tester).
- **Optional Pro:** Core link cleaning, Share Extension, Menu Bar, QR tools, and all browser extensions are free forever. Native apps offer optional **PuraLink Pro** (`$0.99/yr`, `$1.99` 24h welcome lifetime offer after download, or `$2.99` standard lifetime for unlimited regex/script rules, 8 alternate icons, and local privacy stats).

---

## Anti-Fingerprinting & Privacy

Default cleaning makes **zero network requests**, includes **zero analytics/telemetry**, and stores **zero URL history** ([`PRIVACY.md`](PRIVACY.md)).

Its Manifest V3 browser extensions follow a **6-layer anti-fingerprinting architecture** (documented in [`SECURITY.md`](SECURITY.md)):
1. Zero `web_accessible_resources` (prevents `chrome-extension://` / `moz-extension://` / `safari-web-extension://` probing)
2. `main_frame`-only `declarativeNetRequest` rules (prevents fetch/XHR/image canary URL probes)
3. Zero DOM mutation (`<a href>` attributes untouched; no `MutationObserver`)
4. `event.isTrusted` gating on `click` / `copy` handlers (ignores synthetic JS probes)
5. Isolated content-script world (no injected DOM nodes, CSS, `console.log`, or main-world globals)
6. Zero `User-Agent`, HTTP header, `Navigator`, or `Canvas` spoofing

---

## Build & Install

### Prerequisites
- Xcode 16+ & [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) for iOS/macOS
- Python 3.10+ & Node.js 20+ for browser extension rule syncing, packaging, and tests

### 1. Build Native iOS & macOS Apps (+ Share & Safari Extensions)

```bash
xcodegen generate

# iOS (Simulator)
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

To enable the Safari extension on iOS/macOS, open **Safari Settings → Extensions** (or **Settings → Apps → Safari → Extensions** on iOS) and turn on **PuraLink**.

### 2. Build Browser Extensions (Chrome & Firefox)

Sync Swift rules into extension assets and package `dist/chrome/` and `dist/firefox/`:

```bash
python3 scripts/sync_safari_rules.py && python3 scripts/build_browser_extensions.py
```

- **Chrome / Chromium (Edge, Brave, Arc):**
  1. Open `chrome://extensions` and enable **Developer mode**.
  2. Click **Load unpacked** and select `dist/chrome/`.
- **Firefox:**
  1. Open `about:debugging#/runtime/this-firefox`.
  2. Click **Load Temporary Add-on…** and select `dist/firefox/manifest.json` (or package `dist/puralink-firefox-1.0.0.zip`).

### 3. Run Tests & GitHub Actions CI/Release

```bash
# Browser extension manifest, anti-fingerprinting & cleaner parity tests
node scripts/test_safari_extension.mjs

# Native iOS unit & UI tests
xcodebuild test \
  -project CleanLink.xcodeproj \
  -scheme CleanLink \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -derivedDataPath build \
  CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO DEVELOPMENT_TEAM=""
```

- **Continuous Integration ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)):** Runs on every `push` to `main`/`master` and every `pull_request` to verify Swift-to-extension rule sync (`git diff --exit-code`), build Chrome/Firefox bundles, run `test_safari_extension.mjs`, and upload `dist/` artifacts.
- **Automated Releases ([`.github/workflows/release-extensions.yml`](.github/workflows/release-extensions.yml)):** Pushing a `v*` tag automatically verifies rules and tests, generates `dist/SHA256SUMS.txt`, and publishes a GitHub Release with `puralink-chrome-*.zip`, `puralink-firefox-*.zip`, and checksums attached.

---

## Contributing & License

- Contributions are welcome! See [`CONTRIBUTING.md`](CONTRIBUTING.md) for rule authoring, syncing, and local Xcode signing tips, or use the [New Platform Rule](.github/ISSUE_TEMPLATE/new-platform-rule.yml) and [Bug Report](.github/ISSUE_TEMPLATE/bug-report.yml) issue templates.
- Released under the [MIT License](LICENSE) (`Copyright (c) 2026 Louis Zhu`).
