import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import vm from "node:vm";

const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), "..");
const resDir = path.join(root, "CleanLinkSafariExtension", "Resources");
const chromeManifestPath = path.join(root, "browser-extensions", "chrome", "manifest.json");
const firefoxManifestPath = path.join(root, "browser-extensions", "firefox", "manifest.json");
const distDir = path.join(root, "dist");

const SHARED_FILES = [
  "rules_dnr.json",
  "rules_data.js",
  "cleaner.js",
  "qrcode.js",
  "background.js",
  "content.js",
  "popup.html",
  "popup.css",
  "popup.js",
  "options.html",
  "options.css",
  "options.js",
];

function readJSON(filePath) {
  return JSON.parse(fs.readFileSync(filePath, "utf8"));
}

function validateManifestCommon(manifest, label) {
  assert.equal(manifest.manifest_version, 3, `${label}: manifest_version must be 3`);
  assert.equal(manifest.version, "1.0.0", `${label}: version must be 1.0.0`);
  assert.equal(manifest.default_locale, "en", `${label}: default_locale must be en`);
  assert.equal(manifest.name, "__MSG_extension_name__", `${label}: name mismatch`);
  assert.equal(manifest.description, "__MSG_extension_description__", `${label}: description mismatch`);
  assert.equal(
    "web_accessible_resources" in manifest,
    false,
    `${label}: web_accessible_resources must NOT be present`
  );
  assert.ok(Array.isArray(manifest.permissions), `${label}: permissions must be an array`);
  assert.ok(manifest.permissions.includes("declarativeNetRequest"), `${label}: missing declarativeNetRequest`);
  assert.ok(manifest.permissions.includes("webNavigation"), `${label}: missing webNavigation`);
  assert.ok(manifest.permissions.includes("contextMenus"), `${label}: missing contextMenus`);
  assert.equal(manifest.options_ui?.page, "options.html", `${label}: options_ui.page must be options.html`);
  assert.equal(manifest.options_ui?.open_in_tab, true, `${label}: options_ui.open_in_tab must be true`);
  assert.equal(
    manifest.permissions.includes("declarativeNetRequestFeedback"),
    false,
    `${label}: declarativeNetRequestFeedback must NOT be present`
  );
  assert.equal(
    (manifest.optional_permissions || []).includes("declarativeNetRequestFeedback"),
    false,
    `${label}: optional declarativeNetRequestFeedback must NOT be present`
  );
  assert.equal(manifest.declarative_net_request?.rule_resources?.[0]?.path, "rules_dnr.json");
  assert.deepEqual(manifest.content_scripts?.[0]?.js, ["rules_data.js", "cleaner.js", "content.js"]);
  assert.equal(manifest.content_scripts?.[0]?.run_at, "document_start");
}

// 1. Validate all 3 manifests (Safari, Chrome, Firefox)
const safariManifest = readJSON(path.join(resDir, "manifest.json"));
validateManifestCommon(safariManifest, "safari");
assert.deepEqual(safariManifest.background?.scripts, ["rules_data.js", "cleaner.js", "background.js"]);

const chromeManifest = readJSON(chromeManifestPath);
validateManifestCommon(chromeManifest, "chrome");
assert.equal(chromeManifest.minimum_chrome_version, "110");
assert.equal(chromeManifest.background?.service_worker, "background.js");
assert.equal("scripts" in (chromeManifest.background || {}), false);
assert.equal(chromeManifest.commands?.["copy-clean-url"]?.suggested_key?.default, "Alt+Shift+C");

const firefoxManifest = readJSON(firefoxManifestPath);
validateManifestCommon(firefoxManifest, "firefox");
assert.deepEqual(firefoxManifest.background?.scripts, ["rules_data.js", "cleaner.js", "background.js"]);
assert.equal("persistent" in (firefoxManifest.background || {}), false);
assert.equal(firefoxManifest.commands?.["copy-clean-url"]?.suggested_key?.default, "Alt+Shift+C");
assert.equal(firefoxManifest.browser_specific_settings?.gecko?.id, "cleanlink@zhuziming.com");
assert.equal(firefoxManifest.browser_specific_settings?.gecko?.strict_min_version, "113.0");
assert.deepEqual(firefoxManifest.browser_specific_settings?.gecko?.data_collection_permissions?.required, ["none"]);
assert.equal(firefoxManifest.browser_specific_settings?.gecko_android?.strict_min_version, "113.0");

// 2. Validate DNR rules_dnr.json (all rules strictly main_frame only)
const dnr = readJSON(path.join(resDir, "rules_dnr.json"));
assert.ok(Array.isArray(dnr) && dnr.length >= 75, `Expected >=75 DNR rules, got ${dnr.length}`);

const ids = new Set();
for (const rule of dnr) {
  assert.ok(Number.isInteger(rule.id) && rule.id > 0);
  assert.ok(!ids.has(rule.id), `Duplicate DNR rule id: ${rule.id}`);
  ids.add(rule.id);
  assert.deepEqual(
    rule.condition?.resourceTypes,
    ["main_frame"],
    `DNR rule ${rule.id} must restrict resourceTypes strictly to ["main_frame"]`
  );
  if (rule.condition.requestDomains) {
    assert.ok(rule.condition.requestDomains.length > 0);
  }
  if (rule.action.redirect?.transform?.queryTransform?.removeParams) {
    assert.ok(rule.action.redirect.transform.queryTransform.removeParams.length > 0);
  }
  if (rule.condition.regexFilter) {
    new RegExp(rule.condition.regexFilter);
  }
}

// 3. Validate anti-fingerprinting invariants in content.js and cross-browser support in background.js
const contentJS = fs.readFileSync(path.join(resDir, "content.js"), "utf8");
assert.ok(contentJS.includes("isTrusted"), "content.js must check event.isTrusted");
assert.equal(
  contentJS.includes("target.href ="),
  false,
  "content.js must NEVER mutate target.href ="
);
assert.equal(
  contentJS.includes("console.log"),
  false,
  "content.js must NOT contain console.log"
);
assert.ok(
  contentJS.includes("copyTextToClipboard"),
  "content.js must handle copyTextToClipboard message"
);

const backgroundJS = fs.readFileSync(path.join(resDir, "background.js"), "utf8");
assert.ok(backgroundJS.includes("importScripts"), "background.js must support importScripts for Chrome MV3");
assert.ok(backgroundJS.includes("sendResponse"), "background.js must support sendResponse for Chrome MV3");
assert.ok(backgroundJS.includes("webNavigation"), "background.js must subscribe to webNavigation");
assert.ok(backgroundJS.includes("storage.session"), "background.js must persist tab state in storage.session");

// 4. Validate dist/ builds & zip packages for chrome and firefox
for (const target of ["chrome", "firefox"]) {
  const targetDir = path.join(distDir, target);
  assert.ok(fs.existsSync(targetDir), `Missing dist directory: ${targetDir}`);
  const distManifest = readJSON(path.join(targetDir, "manifest.json"));
  validateManifestCommon(distManifest, `dist/${target}`);

  for (const relFile of SHARED_FILES) {
    const srcBuf = fs.readFileSync(path.join(resDir, relFile));
    const dstPath = path.join(targetDir, relFile);
    assert.ok(fs.existsSync(dstPath), `Missing ${relFile} in dist/${target}`);
    assert.equal(
      Buffer.compare(srcBuf, fs.readFileSync(dstPath)),
      0,
      `dist/${target}/${relFile} is out of sync with CleanLinkSafariExtension/Resources/${relFile}`
    );
  }
  assert.ok(fs.existsSync(path.join(targetDir, "images", "icon-128.png")));
  assert.ok(fs.existsSync(path.join(targetDir, "_locales", "en", "messages.json")));
  assert.ok(fs.existsSync(path.join(targetDir, "_locales", "zh_CN", "messages.json")));
  assert.ok(fs.existsSync(path.join(targetDir, "_locales", "zh_TW", "messages.json")));

  for (const loc of ["en", "zh_CN", "zh_TW"]) {
    const msg = readJSON(path.join(targetDir, "_locales", loc, "messages.json"));
    assert.equal(
      msg.extension_description.message.includes("Safari"),
      false,
      `dist/${target}/_locales/${loc}/messages.json must be browser-agnostic`
    );
    assert.ok(
      msg.extension_description.message.length <= 112,
      `dist/${target}/_locales/${loc}/messages.json extension_description exceeds 112-char Safari limit (${msg.extension_description.message.length})`
    );
    assert.ok(
      msg.extension_name.message.length <= 45,
      `dist/${target}/_locales/${loc}/messages.json extension_name exceeds 45-char limit (${msg.extension_name.message.length})`
    );
    assert.ok(msg.command_copy_clean?.message, `dist/${target}/_locales/${loc} missing command_copy_clean`);
    assert.ok(msg.context_copy_clean_link?.message, `dist/${target}/_locales/${loc} missing context_copy_clean_link`);
    assert.ok(msg.context_copy_clean_page?.message, `dist/${target}/_locales/${loc} missing context_copy_clean_page`);
  }

  const zipPath = path.join(distDir, `puralink-${target}-1.0.0.zip`);
  assert.ok(fs.existsSync(zipPath), `Missing zip package: ${zipPath}`);
  execFileSync("unzip", ["-t", zipPath], { stdio: "pipe" });
  const zipEntries = execFileSync("unzip", ["-Z1", zipPath], { encoding: "utf8" })
    .split(/\r?\n/)
    .filter(Boolean);
  assert.equal(
    zipEntries.some((entry) => entry.endsWith(".DS_Store")),
    false,
    `${zipPath} must not contain .DS_Store`
  );
  for (const requiredEntry of [
    "manifest.json",
    ...SHARED_FILES,
    "images/icon-128.png",
    "_locales/en/messages.json",
    "_locales/zh_CN/messages.json",
    "_locales/zh_TW/messages.json",
  ]) {
    assert.ok(zipEntries.includes(requiredEntry), `${zipPath} missing ${requiredEntry}`);
  }
  const zippedManifest = JSON.parse(execFileSync("unzip", ["-p", zipPath, "manifest.json"], { encoding: "utf8" }));
  validateManifestCommon(zippedManifest, `zip/${target}`);
}

// 5. Load rules_data.js & cleaner.js in isolated VM context (mimicking WebExtension globals)
const context = vm.createContext({ globalThis: null, URL, URLSearchParams, Date });
context.globalThis = context;
vm.runInContext(fs.readFileSync(path.join(resDir, "rules_data.js"), "utf8"), context);
vm.runInContext(fs.readFileSync(path.join(resDir, "cleaner.js"), "utf8"), context);

const cleaner = context.CleanLinkCleaner;
assert.ok(cleaner, "CleanLinkCleaner should initialize from CLEANLINK_RULES");

// 6. Test parity with Swift LinkAnalysisTests
{
  const res = cleaner.inspectURL(
    "https://www.bilibili.com/video/BV1xx411c7mD?p=1&share_source=QQ&share_medium=android&share_plat=android&share_session_id=00000000-0000-0000-0000-000000000000&share_tag=s_i&timestamp=1700000000&unique_k=DEMO123&up_id=123456&buvid=DEMO-DEVICE-ID&mid=DEMO-ACCOUNT-ID&from_spmid=tm.recommend.0.0&spmid=main.ugc-video-detail-vertical.0.0&plat_id=163&is_story_h5=true&-Arouter=story"
  );
  assert.equal(res.platformName, "Bilibili");
  assert.equal(res.cleaned, "https://www.bilibili.com/video/BV1xx411c7mD?p=1");
  assert.equal(res.kept.length, 1);
  assert.equal(res.removed.length, 15);
}

{
  const res = cleaner.inspectURL(
    "https://www.xiaohongshu.com/explore/abc?xsec_token=XYZ987&appuid=123"
  );
  assert.equal(res.platformName, "Xiaohongshu");
  assert.equal(res.cleaned, "https://www.xiaohongshu.com/explore/abc?xsec_token=XYZ987");
  assert.equal(res.kept.map((x) => x.name).join(","), "xsec_token");
  assert.equal(res.removed.map((x) => x.name).join(","), "appuid");
}

{
  const res = cleaner.inspectURL(
    "https://www.rednote.com/discovery/item/6b18be3c00000000040190bf?app_platform=android&ignoreEngage=true&app_version=9.57.0&share_from_user_hidden=true&xsec_source=app_share&type=normal&xsec_token=DEMO_XSEC_TOKEN%3D&author_share=1&commentAnchorType=0&xhsshare=QQ&shareRedId=DEMO_RED_ID&apptime=1796807906&share_id=1b0f7e4240174ab0ab4525fb344a09d8&share_channel=qq&track_code=DEMO_TRACK&qq_aio_chat_type=3"
  );
  assert.equal(res.platformName, "Xiaohongshu");
  assert.equal(
    res.cleaned,
    "https://www.rednote.com/discovery/item/6b18be3c00000000040190bf?xsec_source=app_share&xsec_token=DEMO_XSEC_TOKEN%3D"
  );
  assert.equal(res.removed.length, 14);
  assert.equal(res.kept.map((x) => x.name).join(","), "xsec_source,xsec_token");
}

{
  const res = cleaner.inspectURL("https://youtu.be/abc?si=tracking123&t=42");
  assert.equal(res.platformName, "YouTube");
  assert.equal(res.cleaned, "https://youtu.be/abc?t=42");
}

{
  const res = cleaner.inspectURL(
    "https://www.amazon.com/dp/B0D1XD1ZV3/ref=sr_1_3?keywords=usb+c&qid=1700000000&tag=aff-20"
  );
  assert.equal(res.platformName, "Amazon");
  assert.equal(res.strippedPathSegment?.raw, "/ref=sr_1_3");
  assert.equal(res.cleaned, "https://www.amazon.com/dp/B0D1XD1ZV3?keywords=usb+c");
}

{
  const res = cleaner.inspectURL(
    "https://music.163.com/#/song?id=186016&userid=887766&share_id=demo&from=singlemessage"
  );
  assert.equal(res.platformName, "NetEase Cloud Music");
  assert.equal(res.cleaned, "https://music.163.com/#/song?id=186016");
}

{
  const res = cleaner.inspectURL(
    "https://link.zhihu.com/?target=https%3A%2F%2Fwww.bilibili.com%2Fvideo%2FBV1xx411c7mD%3Fp%3D1%26buvid%3DDEMO%26utm_source%3Dzhihu"
  );
  assert.equal(res.platformName, "Bilibili");
  assert.equal(res.unwrappedFrom?.wrapperHost, "link.zhihu.com");
  assert.equal(res.cleaned, "https://www.bilibili.com/video/BV1xx411c7mD?p=1");
}

{
  const res = cleaner.inspectURL(
    "https://www.google.com/url?q=https%3A%2F%2Fyoutu.be%2Fabc%3Fsi%3Dtrack%26t%3D42&ved=123"
  );
  assert.equal(res.platformName, "YouTube");
  assert.equal(res.cleaned, "https://youtu.be/abc?t=42");
}

{
  const res = cleaner.inspectURL("https://example.com/item?UTM_SOURCE=x&FBCLID=abc&id=7");
  assert.equal(res.cleaned, "https://example.com/item?id=7");
}

{
  const res = cleaner.inspectURL("https://example.com/a?q=a%2Bb&utm_source=x#sec");
  assert.equal(res.cleaned, "https://example.com/a?q=a%2Bb#sec");
}

{
  const res = cleaner.inspectURL("https://notbilibili.com/video/x?buvid=1");
  assert.equal(res.platformName, null);
  assert.equal(res.changed, false);
  assert.equal(res.cleaned, "https://notbilibili.com/video/x?buvid=1");
}

{
  const res = cleaner.inspectURL("https://music.youtube.com/watch?v=dQw4w9WgXcQ&si=track123&feature=share&t=42");
  assert.equal(res.platformName, "YouTube Music");
  assert.equal(res.cleaned, "https://music.youtube.com/watch?v=dQw4w9WgXcQ&t=42");
}

{
  const res = cleaner.inspectURL("https://www.figma.com/design/FILE123/App?t=abc123&node-id=1-2&share_id=xyz&fuid=999");
  assert.equal(res.platformName, "Figma");
  assert.equal(res.cleaned, "https://www.figma.com/design/FILE123/App?t=abc123&node-id=1-2");
}

{
  const res = cleaner.inspectURL("https://www.xiaoyuzhoufm.com/episode/ep123?s=share123&t=120");
  assert.equal(res.platformName, "Xiaoyuzhou");
  assert.equal(res.cleaned, "https://www.xiaoyuzhoufm.com/episode/ep123?t=120");
}

{
  const res = cleaner.inspectURL(
    "https://out.reddit.com/?url=https%3A%2F%2Fen.wikipedia.org%2Fwiki%2FSwift%3Fwprov%3Dsfti1%26title%3DSwift"
  );
  assert.equal(res.platformName, "Wikipedia");
  assert.equal(res.unwrappedFrom?.wrapperHost, "out.reddit.com");
  assert.equal(res.cleaned, "https://en.wikipedia.org/wiki/Swift?title=Swift");
}

// 7. Bilingual localization & UTF-8 integrity checks
{
  const bilibili = context.CLEANLINK_RULES.platforms.find((p) => p.name === "Bilibili");
  assert.equal(bilibili.keep.p.title, "分P");
  assert.equal(bilibili.keep.p.titleEn, "Part");
  assert.equal(bilibili.remove.buvid.title, "设备 ID");
  assert.equal(bilibili.remove.buvid.titleEn, "Device ID");

  const hasCJK = /[\u4e00-\u9fff]/;
  const validateInfo = (info, ctxLabel) => {
    assert.ok(info.title && info.title.length > 0, `${ctxLabel}: empty title`);
    assert.ok(info.titleEn && info.titleEn.length > 0, `${ctxLabel}: missing titleEn for ${info.title}`);
    assert.equal(hasCJK.test(info.titleEn), false, `${ctxLabel}: CJK leaked into titleEn (${info.titleEn})`);
  };

  for (const plat of context.CLEANLINK_RULES.platforms) {
    for (const [k, v] of Object.entries(plat.keep || {})) validateInfo(v, `${plat.name}.keep.${k}`);
    for (const [k, v] of Object.entries(plat.remove || {})) validateInfo(v, `${plat.name}.remove.${k}`);
    for (const [pfx, v] of plat.removePrefixes || []) validateInfo(v, `${plat.name}.prefix.${pfx}`);
  }
  for (const [k, v] of Object.entries(context.CLEANLINK_RULES.globalRemove || {})) {
    validateInfo(v, `globalRemove.${k}`);
  }
  for (const [pfx, v] of context.CLEANLINK_RULES.globalPrefixes || []) {
    validateInfo(v, `globalPrefix.${pfx}`);
  }

  assert.equal(cleaner.displayValue("share_source", "wechat", "source", "en"), "WeChat");
  assert.equal(cleaner.displayValue("share_source", "wechat", "source", "zh-Hans"), "微信");
  assert.equal(cleaner.displayValue("is_story_h5", "true", "other", "en"), "Yes");
  assert.equal(cleaner.displayValue("foo", "", null, "en"), "(empty)");
  assert.equal(cleaner.displayValue("foo", "", null, "zh-Hans"), "（空值）");
  assert.equal(cleaner.platformDisplayName("Bilibili", "en"), "Bilibili");
  assert.equal(cleaner.platformDisplayName("Bilibili", "zh-Hans"), "哔哩哔哩");
  assert.equal(cleaner.platformDisplayName("Bilibili", "zh-Hant"), "嗶哩嗶哩");

  const popupHTML = fs.readFileSync(path.join(resDir, "popup.html"), "utf8");
  const popupJS = fs.readFileSync(path.join(resDir, "popup.js"), "utf8");
  assert.ok(popupHTML.includes('id="languageSegment"'), "popup.html missing language switcher");
  assert.ok(popupJS.includes('"setLanguage"'), "popup.js missing setLanguage wiring");
  assert.ok(backgroundJS.includes('"setLanguage"'), "background.js missing setLanguage handler");

  const readmeEn = fs.readFileSync(path.join(root, "README.md"), "utf8");
  const readmeZh = fs.readFileSync(path.join(root, "README.zh-CN.md"), "utf8");
  assert.ok(readmeEn.includes("README.zh-CN.md"), "README.md must link to README.zh-CN.md");
  assert.ok(readmeZh.includes("README.md"), "README.zh-CN.md must link to README.md");
}

// 8. MV3 Service Worker lifecycle simulation (DNR pre-clean, commit badge wipe, SW restart, server redirect, copy clean)
{
  const rulesJS = fs.readFileSync(path.join(resDir, "rules_data.js"), "utf8");
  const cleanerJS = fs.readFileSync(path.join(resDir, "cleaner.js"), "utf8");

  const localStore = { enabled: true, allowlist: [], cleanOnCopy: true, language: "auto", stats: { totalCleanedLinks: 0, totalRemovedParams: 0 } };
  const sessionStore = {};
  const badges = new Map();
  let activeTab = { id: 101, url: "about:blank" };

  function makeStorageArea(backing) {
    return {
      async get(keys) {
        if (!keys) return { ...backing };
        const arr = Array.isArray(keys) ? keys : [keys];
        const out = {};
        for (const k of arr) {
          if (k in backing) out[k] = structuredClone(backing[k]);
        }
        return out;
      },
      async set(obj) {
        for (const [k, v] of Object.entries(obj)) {
          backing[k] = structuredClone(v);
        }
      },
      async remove(keys) {
        const arr = Array.isArray(keys) ? keys : [keys];
        for (const k of arr) delete backing[k];
      },
    };
  }

  function bootBackgroundInstance() {
    const listeners = {
      onBeforeNavigate: [],
      onCommitted: [],
      onCompleted: [],
      onHistoryStateUpdated: [],
      onMessage: [],
      onRemoved: [],
    };
    const chromeMock = {
      storage: {
        local: makeStorageArea(localStore),
        session: makeStorageArea(sessionStore),
      },
      tabs: {
        async query() {
          return [{ ...activeTab }];
        },
        onRemoved: { addListener: (fn) => listeners.onRemoved.push(fn) },
      },
      action: {
        async setBadgeBackgroundColor() {},
        async setBadgeText({ tabId, text }) {
          badges.set(tabId, text);
        },
      },
      webNavigation: {
        onBeforeNavigate: { addListener: (fn) => listeners.onBeforeNavigate.push(fn) },
        onCommitted: { addListener: (fn) => listeners.onCommitted.push(fn) },
        onCompleted: { addListener: (fn) => listeners.onCompleted.push(fn) },
        onHistoryStateUpdated: { addListener: (fn) => listeners.onHistoryStateUpdated.push(fn) },
      },
      declarativeNetRequest: {
        async updateEnabledRulesets() {},
        async getDynamicRules() { return []; },
        async updateDynamicRules() {},
      },
      runtime: {
        onInstalled: { addListener() {} },
        onStartup: { addListener() {} },
        onMessage: { addListener: (fn) => listeners.onMessage.push(fn) },
      },
    };

    const swContext = vm.createContext({
      globalThis: null,
      chrome: chromeMock,
      importScripts: () => {},
      URL,
      URLSearchParams,
      Date,
      Map,
      Set,
      Promise,
    });
    swContext.globalThis = swContext;
    vm.runInContext(rulesJS, swContext);
    vm.runInContext(cleanerJS, swContext);
    vm.runInContext(backgroundJS, swContext);

    const emitNav = async (type, details) => {
      for (const fn of listeners[type]) fn(details);
      await new Promise((r) => setTimeout(r, 15));
    };
    const sendMsg = (msg, sender = {}) =>
      new Promise((resolve) => {
        let resolved = false;
        for (const fn of listeners.onMessage) {
          const ret = fn(msg, sender, (resp) => {
            if (!resolved) {
              resolved = true;
              resolve(resp);
            }
          });
          if (ret !== true) {
            setTimeout(() => {
              if (!resolved) {
                resolved = true;
                resolve(null);
              }
            }, 15);
          }
        }
      });

    return { emitNav, sendMsg };
  }

  let sw = bootBackgroundInstance();

  const dirtyBili =
    "https://www.bilibili.com/video/BV1xx411c7mD?p=1&share_source=QQ&share_medium=android&share_plat=android&share_session_id=00000000-0000-0000-0000-000000000000&share_tag=s_i&timestamp=1700000000&unique_k=DEMO123&up_id=123456&buvid=DEMO-DEVICE-ID&mid=DEMO-ACCOUNT-ID&from_spmid=tm.recommend.0.0&spmid=main.ugc-video-detail-vertical.0.0&plat_id=163&is_story_h5=true&-Arouter=story";
  const cleanBili = "https://www.bilibili.com/video/BV1xx411c7mD?p=1";

  // 1) DNR strips before commit: onBeforeNavigate sees dirty URL -> saves 15 removed params
  await sw.emitNav("onBeforeNavigate", { tabId: 101, frameId: 0, url: dirtyBili });
  assert.equal(badges.get(101), "15");
  assert.equal(localStore.stats.totalCleanedLinks, 1);
  assert.equal(localStore.stats.totalRemovedParams, 15);

  // 2) Chrome wipes badge on commit, then fires onCommitted with already-cleaned URL
  badges.delete(101);
  activeTab.url = cleanBili;
  await sw.emitNav("onCommitted", { tabId: 101, frameId: 0, url: cleanBili, transitionQualifiers: [] });
  assert.equal(badges.get(101), "15", "Badge must be re-applied after commit");

  // 3) Simulate Chrome MV3 Service Worker sleep & restart before content.js report & popup open
  sw = bootBackgroundInstance();
  const cleanInsp = cleaner.inspectURL(cleanBili);
  await sw.sendMsg({ type: "reportInspection", result: cleanInsp, source: "page" }, { tab: { id: 101 } });
  const popupState1 = await sw.sendMsg({ type: "getPopupState" });
  assert.equal(popupState1.inspection.removed.length, 15, "Popup must still show 15 removed params after SW restart");
  assert.equal(popupState1.stats.totalCleanedLinks, 1, "Stats must not double-count");
  assert.equal(popupState1.stats.totalRemovedParams, 15, "Stats params must not double-count");
  assert.equal(badges.get(101), "15");

  // 4) Server redirect scenario: youtu.be/abc?si=track123&t=42 -> www.youtube.com/watch?v=abc&t=42
  await sw.emitNav("onBeforeNavigate", {
    tabId: 102,
    frameId: 0,
    url: "https://youtu.be/abc?si=track123&t=42",
  });
  assert.equal(badges.get(102), "1");
  badges.delete(102);
  activeTab = { id: 102, url: "https://www.youtube.com/watch?v=abc&t=42" };
  await sw.emitNav("onCommitted", {
    tabId: 102,
    frameId: 0,
    url: "https://www.youtube.com/watch?v=abc&t=42",
    transitionQualifiers: ["server_redirect"],
  });
  const popupState2 = await sw.sendMsg({ type: "getPopupState" });
  assert.equal(popupState2.inspection.removed.length, 1);
  assert.equal(popupState2.inspection.removed[0].name, "si");
  assert.equal(badges.get(102), "1");

  // 5) Navigating tab 102 to an unrelated clean URL clears badge and removed count
  activeTab = { id: 102, url: "https://example.com/clean" };
  await sw.emitNav("onBeforeNavigate", { tabId: 102, frameId: 0, url: "https://example.com/clean" });
  await sw.emitNav("onCommitted", { tabId: 102, frameId: 0, url: "https://example.com/clean", transitionQualifiers: [] });
  const popupState3 = await sw.sendMsg({ type: "getPopupState" });
  assert.equal(badges.get(102), "");
  assert.equal(popupState3.inspection.removed.length, 0);

  // 6) Copy-link cleaning increments stats without clobbering active tab diff
  const copyInsp = cleaner.inspectURL("https://www.xiaohongshu.com/explore/abc?xsec_token=XYZ987&appuid=123");
  await sw.sendMsg({ type: "reportInspection", result: copyInsp, source: "copy" }, { tab: { id: 102 } });
  const popupState4 = await sw.sendMsg({ type: "getPopupState" });
  assert.equal(popupState4.stats.totalCleanedLinks, 3);
  assert.equal(popupState4.stats.totalRemovedParams, 17);
  assert.equal(popupState4.inspection.original, "https://example.com/clean");
}

// 9. Custom Rules Engine, DSL parse/serialize roundtrip, and rebuildCleanedURL
{
  const engine = context.CleanLinkEngine;
  assert.ok(engine && typeof engine.parseDSL === "function", "CleanLinkEngine.parseDSL must be exported");
  assert.ok(typeof engine.serializeDSL === "function", "CleanLinkEngine.serializeDSL must be exported");
  assert.ok(typeof cleaner.rebuildCleanedURL === "function", "CleanLinkCleaner.rebuildCleanedURL must be exported");

  // DSL parse & serialize roundtrip
  const dslInput = [
    "# Leading comment",
    "example.com: custom_exact # exact rule",
    "bilibili.com: x_pref_*",
    "+example.com: utm_source # keep override",
    "/^trk_\\d+$/",
    "!disabled_param",
  ].join("\n");

  const parsed = engine.parseDSL(dslInput);
  assert.equal(parsed.errors.length, 0, "Valid DSL should produce 0 parse errors");
  assert.equal(parsed.rules.length, 5);
  assert.deepEqual(
    JSON.parse(
      JSON.stringify(
        parsed.rules.map((r) => ({
          domain: r.domain,
          pattern: r.pattern,
          matchMode: r.matchMode,
          action: r.action,
          enabled: r.enabled,
          note: r.note,
        }))
      )
    ),
    [
      { domain: "example.com", pattern: "custom_exact", matchMode: "exact", action: "remove", enabled: true, note: "exact rule" },
      { domain: "bilibili.com", pattern: "x_pref_", matchMode: "prefix", action: "remove", enabled: true, note: "" },
      { domain: "example.com", pattern: "utm_source", matchMode: "exact", action: "keep", enabled: true, note: "keep override" },
      { domain: "", pattern: "^trk_\\d+$", matchMode: "regex", action: "remove", enabled: true, note: "" },
      { domain: "", pattern: "disabled_param", matchMode: "exact", action: "remove", enabled: false, note: "" },
    ]
  );

  const serialized = engine.serializeDSL(parsed.rules);
  const reparsed = engine.parseDSL(serialized);
  assert.equal(reparsed.errors.length, 0);
  assert.equal(engine.serializeDSL(reparsed.rules), serialized, "DSL serialize -> parse -> serialize must roundtrip identically");

  // Invalid regex reports error without throwing
  const badParsed = engine.parseDSL("/[unclosed/\nvalid_param");
  assert.equal(badParsed.errors.length, 1);
  assert.equal(badParsed.errors[0].reason, "invalid_regex");
  assert.equal(badParsed.rules.length, 1);

  // Evaluate custom rules (exact, prefix, regex, +keep, disabled)
  cleaner.setCustomRules(parsed.rules);
  assert.equal(cleaner.getCustomRules().length, 5);

  const r1 = cleaner.inspectURL(
    "https://sub.example.com/item?utm_source=keepme&custom_exact=1&trk_42=strip&disabled_param=stay&id=9"
  );
  assert.equal(r1.cleaned, "https://sub.example.com/item?utm_source=keepme&disabled_param=stay&id=9");
  assert.deepEqual(
    [...r1.kept.map((x) => x.name)],
    ["utm_source", "disabled_param", "id"]
  );
  assert.deepEqual(
    [...r1.removed.map((x) => x.name)],
    ["custom_exact", "trk_42"]
  );

  // Unnoted remove rule gets title "自定义规则" / titleEn "Custom rule"
  const trkItem = r1.removed.find((x) => x.name === "trk_42");
  assert.equal(trkItem.title, "自定义规则");
  assert.equal(trkItem.titleEn, "Custom rule");

  // Prefix rule on subdomain
  const r2 = cleaner.inspectURL("https://www.bilibili.com/video/BV1xx411c7mD?p=1&x_pref_foo=bar");
  assert.equal(r2.cleaned, "https://www.bilibili.com/video/BV1xx411c7mD?p=1");
  assert.equal(r2.removed[0].name, "x_pref_foo");

  // Reset custom rules so state is clean
  cleaner.setCustomRules([]);
  assert.equal(cleaner.getCustomRules().length, 0);

  // rebuildCleanedURL interactive override (preserving query order + #/route?... hash!)
  const neteaseInsp = cleaner.inspectURL(
    "https://music.163.com/#/song?id=186016&userid=887766&share_id=demo&from=singlemessage"
  );
  assert.equal(
    cleaner.rebuildCleanedURL(neteaseInsp, new Set(["share_id", "from"])),
    "https://music.163.com/#/song?id=186016&userid=887766"
  );
  assert.equal(
    cleaner.rebuildCleanedURL(neteaseInsp, new Set(["id", "userid", "share_id", "from"])),
    "https://music.163.com/#/song"
  );

  const queryAndHashInsp = cleaner.inspectURL("https://example.com/watch?a=1&utm_source=x&b=2#section");
  assert.equal(
    cleaner.rebuildCleanedURL(queryAndHashInsp, new Set(["a"])),
    "https://example.com/watch?utm_source=x&b=2#section"
  );
}

// 10. Context menus, commands, customRules storage + Safari native sync in background.js
{
  const rulesJS = fs.readFileSync(path.join(resDir, "rules_data.js"), "utf8");
  const cleanerJS = fs.readFileSync(path.join(resDir, "cleaner.js"), "utf8");
  const localStore = {
    enabled: true,
    allowlist: [],
    cleanOnCopy: true,
    language: "auto",
    stats: { totalCleanedLinks: 0, totalRemovedParams: 0 },
    customRules: [{ id: "br-1", domain: "example.com", pattern: "fb_ref", matchMode: "exact", action: "remove", enabled: true }],
  };
  const sessionStore = {};
  const createdMenus = [];
  const tabMessages = [];
  const dynamicRules = [];
  const tabUpdates = [];
  const listeners = {
    onMessage: [],
    onMenuClicked: [],
    onCommand: [],
    onInstalled: [],
    onTabUpdated: [],
  };

  const browserMock = {
    declarativeNetRequest: {
      async updateEnabledRulesets() {},
      async getDynamicRules() { return dynamicRules; },
      async updateDynamicRules({ removeRuleIds = [], addRules = [] }) {
        for (const id of removeRuleIds) {
          const i = dynamicRules.findIndex((r) => r.id === id);
          if (i >= 0) dynamicRules.splice(i, 1);
        }
        dynamicRules.push(...addRules);
      },
    },
    storage: {
      local: {
        async get(keys) {
          const arr = Array.isArray(keys) ? keys : [keys];
          const out = {};
          for (const k of arr) if (k in localStore) out[k] = structuredClone(localStore[k]);
          return out;
        },
        async set(obj) {
          for (const [k, v] of Object.entries(obj)) localStore[k] = structuredClone(v);
        },
      },
      session: {
        async get() { return {}; },
        async set() {},
        async remove() {},
      },
      onChanged: { addListener() {} },
    },
    tabs: {
      async query() {
        return [{ id: 77, url: "https://example.com/path?fb_ref=1&native_track=2&keep_id=9" }];
      },
      async sendMessage(tabId, msg) {
        tabMessages.push({ tabId, msg });
      },
      async update(tabId, props) {
        tabUpdates.push({ tabId, props });
      },
      onUpdated: { addListener: (fn) => listeners.onTabUpdated.push(fn) },
      onRemoved: { addListener() {} },
    },
    contextMenus: {
      removeAll(cb) { if (cb) cb(); return Promise.resolve(); },
      create(item, cb) { createdMenus.push(item); if (cb) cb(); },
      onClicked: { addListener: (fn) => listeners.onMenuClicked.push(fn) },
    },
    commands: {
      onCommand: { addListener: (fn) => listeners.onCommand.push(fn) },
    },
    i18n: {
      getMessage(key) {
        return {
          context_copy_clean_link: "Copy Clean Link",
          context_copy_clean_page: "Copy Clean Page Link",
        }[key] || "";
      },
    },
    runtime: {
      onInstalled: { addListener: (fn) => listeners.onInstalled.push(fn) },
      onStartup: { addListener() {} },
      onMessage: { addListener: (fn) => listeners.onMessage.push(fn) },
      async sendNativeMessage(_appId, payload) {
        if (payload && payload.action === "getCustomRules") {
          return {
            customRules: [
              { id: "nat-1", domain: "example.com", pattern: "native_track", matchMode: "exact", action: "remove", enabled: true },
            ],
          };
        }
        return {};
      },
    },
  };

  const bgCtx = vm.createContext({
    globalThis: null,
    browser: browserMock,
    URL,
    URLSearchParams,
    Date,
    Map,
    Set,
    Promise,
  });
  bgCtx.globalThis = bgCtx;
  vm.runInContext(rulesJS, bgCtx);
  vm.runInContext(cleanerJS, bgCtx);
  vm.runInContext(backgroundJS, bgCtx);

  for (const fn of listeners.onInstalled) await fn();
  await new Promise((r) => setTimeout(r, 20));

  assert.equal(createdMenus.length, 2, "Must register both context menu items");
  assert.deepEqual([...createdMenus.map((m) => m.id)], ["cleanlink-copy-link", "cleanlink-copy-page"]);

  // Context menu copy-link
  await listeners.onMenuClicked[0](
    { menuItemId: "cleanlink-copy-link", linkUrl: "https://example.com/item?fb_ref=a&native_track=b&ok=1" },
    { id: 77 }
  );
  await new Promise((r) => setTimeout(r, 20));
  assert.equal(tabMessages[0].tabId, 77);
  assert.equal(tabMessages[0].msg.type, "copyTextToClipboard");
  assert.equal(tabMessages[0].msg.text, "https://example.com/item?ok=1");

  // Keyboard command copy-clean-url
  await listeners.onCommand[0]("copy-clean-url");
  await new Promise((r) => setTimeout(r, 20));
  assert.equal(tabMessages[1].msg.text, "https://example.com/path?keep_id=9");
  assert.equal(localStore.stats.totalCleanedLinks, 2);
  assert.equal(localStore.stats.totalRemovedParams, 4);

  // getCustomRules / setCustomRules messages
  const gotRules = await listeners.onMessage[0]({ type: "getCustomRules" }, {});
  assert.equal(gotRules.customRules.length, 1);
  assert.equal(gotRules.nativeCustomRules.length, 1);
  assert.equal(gotRules.effectiveCustomRules.length, 2);

  const setRes = await listeners.onMessage[0](
    {
      type: "setCustomRules",
      rules: [{ id: "br-2", domain: "", pattern: "extra_trk", matchMode: "exact", action: "remove", enabled: true }],
    },
    {}
  );
  assert.equal(setRes.customRules.length, 1);
  assert.equal(localStore.customRules[0].pattern, "extra_trk");
  assert.ok(dynamicRules.length >= 1, "Custom exact remove rule must sync to dynamic DNR rules");
  for (const dyn of dynamicRules) {
    assert.deepEqual([...dyn.condition.resourceTypes], ["main_frame"], "Dynamic DNR rule must stay main_frame-only");
  }

  // SPA tabs.onUpdated cleaning
  assert.ok(listeners.onTabUpdated.length >= 1, "background.js must register tabs.onUpdated");
  await listeners.onTabUpdated[0](88, { url: "https://example.com/watch?extra_trk=abc&keep=1" });
  assert.ok(
    tabUpdates.some((u) => u.tabId === 88 && u.props.url === "https://example.com/watch?keep=1"),
    "tabs.onUpdated should pre-clean dirty SPA URLs"
  );
}

// 14. Validate offline CleanLinkQR generator & popup/options UI wiring
{
  const popupHTML = fs.readFileSync(path.join(resDir, "popup.html"), "utf8");
  const optionsHTML = fs.readFileSync(path.join(resDir, "options.html"), "utf8");
  assert.ok(popupHTML.includes("qrcode.js"), "popup.html must load qrcode.js");
  assert.ok(popupHTML.includes("openCleanBtn"), "popup.html must expose openCleanBtn");
  assert.ok(popupHTML.includes("toggleQrBtn"), "popup.html must expose toggleQrBtn");
  assert.ok(popupHTML.includes("tabPasteBtn"), "popup.html must expose tabPasteBtn");
  assert.ok(popupHTML.includes("quickInput"), "popup.html must expose quickInput");
  assert.ok(popupHTML.includes("quickQrCanvas"), "popup.html must expose quickQrCanvas");
  assert.ok(optionsHTML.includes("qrcode.js"), "options.html must load qrcode.js");
  assert.ok(optionsHTML.includes("openTestedBtn"), "options.html must expose openTestedBtn");
  assert.ok(optionsHTML.includes("testerBatchPanel"), "options.html must expose testerBatchPanel");

  const qrJS = fs.readFileSync(path.join(resDir, "qrcode.js"), "utf8");
  const qrCtx = vm.createContext({ globalThis: null, TextEncoder, Uint8Array });
  qrCtx.globalThis = qrCtx;
  vm.runInContext(qrJS, qrCtx);
  assert.ok(qrCtx.CleanLinkQR, "CleanLinkQR should register on globalThis");

  const m1 = qrCtx.CleanLinkQR.encodeMatrix("https://example.com");
  assert.equal(m1.version, 2);
  assert.equal(m1.size, 25);

  const m2 = qrCtx.CleanLinkQR.encodeMatrix("https://www.bilibili.com/video/BV1pf3H6aE8C/");
  assert.ok(m2 && m2.version >= 2 && m2.modules.length === m2.size);

  const mUTF8 = qrCtx.CleanLinkQR.encodeMatrix("https://example.com/?q=素链");
  assert.ok(mUTF8 && mUTF8.modules.length === mUTF8.size);

  const longURL = "https://www.amazon.com/dp/B0D1XD1ZV3?" + "k=value&".repeat(25) + "end=1";
  const mLong = qrCtx.CleanLinkQR.encodeMatrix(longURL);
  assert.ok(mLong && mLong.version >= 8 && mLong.size === mLong.version * 4 + 17);
  // Dark module at (4*v + 9, 8) must always be dark
  assert.equal(mLong.modules[4 * mLong.version + 9][8], true);
}

console.log(`ALL EXTENSION CHECKS PASSED (${dnr.length} DNR rules, 3 manifests, 2 dist zip packages, 14 JS cleaner parity assertions, custom rules + DSL + interactive rebuild + contextMenus/commands + MV3 lifecycle + CleanLinkQR coverage)`);
