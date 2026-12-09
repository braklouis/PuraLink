## Summary

<!-- Briefly describe what this PR changes and why. -->

## Type of Change

- [ ] Platform rule update (`TrackingRules*.swift` / `LinkAnalysis.swift`)
- [ ] Native app feature or UI (`iOS` / `macOS` / `Share Extension`)
- [ ] Browser extension (`Safari` / `Chrome` / `Firefox`)
- [ ] Documentation or CI

## Anti-Fingerprinting & Sync Checklist

- [ ] No `web_accessible_resources` added to any extension `manifest.json`
- [ ] No `declarativeNetRequestFeedback` permission requested
- [ ] All `declarativeNetRequest` rules restrict `resourceTypes` strictly to `["main_frame"]`
- [ ] Content script performs zero DOM mutation on page `<a href>` nodes and checks `event.isTrusted` on `click`/`copy`
- [ ] Ran `python3 scripts/sync_safari_rules.py` and verified `rules_dnr.json` / `rules_data.js` are in sync
- [ ] Ran `python3 scripts/build_browser_extensions.py` and `node scripts/test_safari_extension.mjs`
- [ ] Built / tested native targets without committing local `DEVELOPMENT_TEAM` or signing overrides (`xcodegen generate` if `project.yml` changed)
