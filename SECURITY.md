# Security Policy

## Reporting a Vulnerability

If you discover a security vulnerability or an anti-fingerprinting bypass in PuraLink (native iOS/macOS apps or Safari/Chrome/Firefox extensions), please **do not** open a public issue with exploit details.

Instead:
1. Use **GitHub Security Advisories** ("Report a vulnerability" under the repository's **Security** tab) when available, or contact the maintainer (`Louis Zhu`) privately via GitHub.
2. Include the affected component (iOS app, macOS app, Safari/Chrome/Firefox extension, or rule compiler), steps to reproduce, and impact assessment.
3. Allow reasonable time for a fix and coordinated release before public disclosure.

### Supported Versions

| Component | Version | Status |
| --- | --- | --- |
| PuraLink iOS / macOS | `1.0.x` | Supported |
| PuraLink Browser Extensions (Safari / Chrome / Firefox MV3) | `1.0.x` | Supported |

---

## Browser Extension Anti-Fingerprinting Architecture

Many URL-cleaning browser extensions inadvertently make users **more** trackable because websites can probe for extension artifacts (exposed `chrome-extension://` resources, modified `<a href>` DOM nodes, synthetic event side effects, or subresource request alterations).

PuraLink's Manifest V3 extension (shared across **Safari**, **Chrome**, and **Firefox**) enforces **6 strict anti-fingerprinting protections**, verified automatically by `scripts/build_browser_extensions.py` and `scripts/test_safari_extension.mjs`:

1. **Zero `web_accessible_resources`**
   - All three manifests (`CleanLinkSafariExtension/Resources/manifest.json`, `browser-extensions/chrome/manifest.json`, and `browser-extensions/firefox/manifest.json`) omit `web_accessible_resources` completely.
   - Websites cannot probe `chrome-extension://`, `moz-extension://`, or `safari-web-extension://` URLs via `fetch`, `<img>`, or `<script>` to detect whether PuraLink is installed.

2. **`main_frame`-Only `declarativeNetRequest` Rules**
   - Every generated rule in `rules_dnr.json` and every dynamic allowlist rule strictly restricts `condition.resourceTypes` to `["main_frame"]`.
   - Subresource requests (`xmlhttprequest`, `fetch`, `image`, `script`, `sub_frame`, `ping`) are never modified by DNR, preventing websites from using hidden canary XHR/fetch/image URLs with dummy tracking parameters (e.g., `?utm_source=probe`) to fingerprint extension users.
   - All manifests also omit `declarativeNetRequestFeedback`.

3. **Zero DOM Mutation**
   - `content.js` never rewrites `<a href>` attributes in the DOM and attaches no `MutationObserver`.
   - Page scripts inspecting anchor elements (`el.href`, `el.getAttribute("href")`) see the exact original markup served by the website, leaving zero DOM-level fingerprint.

4. **`event.isTrusted` Gating on `click` and `copy` Handlers**
   - Both the `click` and `copy` listeners in `content.js` immediately return unless `event.isTrusted === true`.
   - Synthetic events dispatched by page scripts (`element.dispatchEvent(new MouseEvent("click"))`, `new ClipboardEvent("copy")`) are ignored, defeating JavaScript event-probe detection.

5. **Isolated Content-Script World**
   - `rules_data.js`, `cleaner.js`, and `content.js` run strictly in the browser's isolated extension content-script world inside an IIFE.
   - PuraLink injects zero DOM nodes, zero stylesheets/CSS, zero `console.log` output, and zero globals onto `window` in the page's main world.

6. **Zero `User-Agent`, Header, `Navigator`, or `Canvas` Spoofing**
   - PuraLink performs no `User-Agent` rewriting, no HTTP header spoofing, no `Navigator` property overrides, and no `Canvas` / WebGL / audio fingerprint noise injection, avoiding inconsistent browser-fingerprint mismatches that anti-bot and tracking scripts flag.

---

## Native App Security Posture

- **Offline by design:** Native iOS and macOS targets make zero network calls and contain no embedded web views or third-party networking/analytics dependencies.
- **Safe regex compilation:** User-defined regex rules in `CustomRules.swift` are compiled defensively with `NSRegularExpression` and validated before saving in the UI/script parser.
- **Redirect unwrapping:** Redirect unwrapping operates locally on URL components (`http`/`https` schemes only) without following HTTP redirects or executing remote content.
