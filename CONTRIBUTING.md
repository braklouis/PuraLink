# Contributing to PuraLink

Thank you for helping improve PuraLink! This guide covers adding platform rules, regenerating browser extensions, running the test suites, and building locally with Xcode.

## Repository Layout

- `CleanLink/` — Shared SwiftUI + Swift core for **iOS** and **macOS**:
  - `TrackingRules.swift`, `TrackingRules+Domestic.swift`, `TrackingRules+International.swift` — Built-in platform rules (80 platforms)
  - `LinkAnalysis.swift` — URL extraction, redirect unwrapping (16 wrappers), Amazon `/ref=` trimming, `#/route` hash cleaning
  - `CustomRules.swift` — Custom rule model & DSL script parser
- `CleanLinkSafariExtension/Resources/` — Shared MV3 browser extension code (`cleaner.js`, `background.js`, `content.js`, `popup.*`, generated `rules_dnr.json` & `rules_data.js`) and Safari manifest
- `browser-extensions/{chrome,firefox}/` — Chrome & Firefox MV3 `manifest.json` files
- `scripts/` — Rule synchronization, extension packaging, icon generation, and JS parity tests
- `CleanLinkTests/` & `CleanLinkUITests/` — XCTest unit and UI test suites
- `project.yml` — XcodeGen specification (source of truth for `CleanLink.xcodeproj`)

---

## 1. Adding Platform Rules

1. Add or update the `PlatformRule(...)` entry in the appropriate Swift file:
   - Generic / core / global rules: `CleanLink/TrackingRules.swift`
   - Domestic (CN) platforms: `CleanLink/TrackingRules+Domestic.swift`
   - International platforms: `CleanLink/TrackingRules+International.swift`
   - Redirect wrappers: `LinkAnalysis.swift` (`redirectRules`) and `scripts/sync_safari_rules.py` if adding a new wrapper
2. Follow the conservative rule principle:
   - Only add confirmed tracking parameters to `remove` or `removePrefixes`.
   - Keep content-locating parameters and access tokens (`xsec_token`, `p`, `t`, `list`, `id`, etc.) in `keep` (unrecognized parameters are kept by default).
   - Provide localized descriptions using the existing `info(.kind, title, detail)` helpers.
3. Add a unit test case in `CleanLinkTests/LinkAnalysisTests.swift` and parity coverage in `scripts/test_safari_extension.mjs`.

---

## 2. Regenerating Safari, Chrome & Firefox Rules

Whenever you edit `TrackingRules*.swift` or extension resources, regenerate the DNR rules, JS rule bundle, and `dist/` extension packages:

```bash
python3 scripts/sync_safari_rules.py && python3 scripts/build_browser_extensions.py
```

This updates:
- `CleanLinkSafariExtension/Resources/rules_dnr.json` & `rules_data.js`
- `dist/chrome/` + `dist/puralink-chrome-1.0.0.zip`
- `dist/firefox/` + `dist/puralink-firefox-1.0.0.zip`

---

## 3. Running Tests

### Browser Extension & JS Parity Tests

```bash
node scripts/test_safari_extension.mjs
```

This verifies:
- Manifest invariants across Safari, Chrome, and Firefox (no `web_accessible_resources`, no `declarativeNetRequestFeedback`)
- `main_frame`-only `declarativeNetRequest` `resourceTypes`
- Anti-fingerprinting checks (`isTrusted`, zero `target.href =` DOM mutation)
- Cleaner parity against Swift `LinkAnalysisTests` and `dist/` packages

### Native iOS / macOS Tests

```bash
xcodegen generate
xcodebuild test \
  -project CleanLink.xcodeproj \
  -scheme CleanLink \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -derivedDataPath build
```

---

## 4. Building Locally Without Team-ID Conflicts

`project.yml` sets a default `DEVELOPMENT_TEAM` for the maintainer's App Store distribution. When building locally without that team's provisioning profile:

- **iOS Simulator & Unit Tests (no signing needed):**
  ```bash
  xcodegen generate
  xcodebuild build \
    -project CleanLink.xcodeproj \
    -scheme CleanLink \
    -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
    -derivedDataPath build \
    CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO DEVELOPMENT_TEAM=""
  ```
- **macOS Local Unsigned Build:**
  ```bash
  xcodebuild build \
    -project CleanLink.xcodeproj \
    -scheme CleanLink-macOS \
    -destination 'platform=macOS' \
    -derivedDataPath build-macos \
    CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO DEVELOPMENT_TEAM=""
  ```
- **Personal Device Testing:** Override `DEVELOPMENT_TEAM` in Xcode's **Signing & Capabilities** UI or pass `DEVELOPMENT_TEAM=<YOUR_TEAM_ID>` on the `xcodebuild` command line. **Do not commit changes to `DEVELOPMENT_TEAM` or `project.pbxproj` when opening a PR.**

If you modify `project.yml`, regenerate the Xcode project with `xcodegen generate` before committing.
