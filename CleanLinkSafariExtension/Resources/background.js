if (typeof importScripts === "function" && !globalThis.CleanLinkCleaner) {
  importScripts("rules_data.js", "cleaner.js");
}

(function () {
  "use strict";

  const api = globalThis.browser ?? globalThis.chrome;
  if (!api) return;

  const RULESET_ID = "cleanlink_rules";
  const ALLOWLIST_RULE_OFFSET = 10000;
  const CUSTOM_RULE_OFFSET = 20000;
  const MAX_CUSTOM_DNR_RULES = 100;
  const PENDING_TTL_MS = 12000;
  const MAX_PENDING_DIFFS = 64;
  const REDIRECT_MATCH_WINDOW_MS = 10000;
  const REDIRECT_LOOP_GUARD_MS = 3000;
  const VALID_LANGUAGES = new Set(["auto", "zh-Hans", "en"]);
  const MENU_COPY_LINK_ID = "cleanlink-copy-link";
  const MENU_COPY_PAGE_ID = "cleanlink-copy-page";
  const cleaner = globalThis.CleanLinkCleaner;

  const tabRecords = new Map();
  const tabLocks = new Map();
  const pendingClickDiffs = new Map();
  const recentTabRedirects = new Map();
  let statsChain = Promise.resolve();
  let lastNativeCustomRules = [];
  let customRulesLoaded = false;
  let customRulesLoadPromise = null;

  function ruleSignature(rule) {
    if (!rule) return "";
    return `${String(rule.domain || "").toLowerCase()}|${rule.matchMode || "exact"}|${rule.action || "remove"}|${String(rule.pattern || "").toLowerCase()}`;
  }

  function mergeCustomRules(browserRules, nativeRules) {
    const merged = [];
    const seenIds = new Set();
    const seenSigs = new Set();

    for (const r of Array.isArray(browserRules) ? browserRules : []) {
      if (!r || !r.pattern) continue;
      if (r.id) seenIds.add(String(r.id));
      seenSigs.add(ruleSignature(r));
      merged.push(r);
    }

    for (const r of Array.isArray(nativeRules) ? nativeRules : []) {
      if (!r || !r.pattern) continue;
      const id = r.id ? String(r.id) : "";
      const sig = ruleSignature(r);
      if ((id && seenIds.has(id)) || seenSigs.has(sig)) continue;
      if (id) seenIds.add(id);
      seenSigs.add(sig);
      merged.push({ ...r, source: "native" });
    }

    return merged;
  }

  async function fetchNativeCustomRules() {
    if (!api.runtime || typeof api.runtime.sendNativeMessage !== "function") {
      return [];
    }
    try {
      const resp = await api.runtime.sendNativeMessage("com.zhuziming.cleanlink", {
        action: "getCustomRules",
      });
      if (Array.isArray(resp)) return resp;
      if (resp && Array.isArray(resp.customRules)) return resp.customRules;
      if (resp && Array.isArray(resp.rules)) return resp.rules;
      return [];
    } catch {
      return [];
    }
  }

  async function loadCustomRules(forceRefresh = false) {
    if (customRulesLoadPromise && !forceRefresh) {
      return customRulesLoadPromise;
    }
    customRulesLoadPromise = (async () => {
      let browserRules = [];
      try {
        const stored = await api.storage.local.get(["customRules"]);
        browserRules = Array.isArray(stored.customRules) ? stored.customRules : [];
      } catch {
        browserRules = [];
      }
      const nativeRules = await fetchNativeCustomRules();
      lastNativeCustomRules = nativeRules;
      const merged = mergeCustomRules(browserRules, nativeRules);
      if (cleaner && typeof cleaner.setCustomRules === "function") {
        cleaner.setCustomRules(merged);
      }
      customRulesLoaded = true;
      const effectiveRules =
        cleaner && typeof cleaner.getCustomRules === "function" ? cleaner.getCustomRules() : merged;
      if (forceRefresh) {
        const s = await getSettings();
        await syncDNRState(s.enabled, s.allowlist, effectiveRules);
      }
      return {
        customRules: browserRules,
        nativeCustomRules: nativeRules,
        effectiveCustomRules: effectiveRules,
      };
    })();
    try {
      return await customRulesLoadPromise;
    } finally {
      customRulesLoadPromise = null;
    }
  }

  function ensureCustomRulesReady() {
    if (customRulesLoaded) return Promise.resolve();
    return loadCustomRules(false);
  }

  function getSessionStorage() {
    return api.storage && api.storage.session ? api.storage.session : null;
  }

  function tabKey(tabId) {
    return "tab_" + tabId;
  }

  function withTabLock(tabId, fn) {
    const prev = tabLocks.get(tabId) || Promise.resolve();
    const next = prev.then(fn, fn).finally(() => {
      if (tabLocks.get(tabId) === next) {
        tabLocks.delete(tabId);
      }
    });
    tabLocks.set(tabId, next);
    return next;
  }

  async function saveTabRecord(tabId, record) {
    if (typeof tabId !== "number" || tabId < 0) return;
    tabRecords.set(tabId, record);
    const session = getSessionStorage();
    if (session && typeof session.set === "function") {
      try {
        await session.set({ [tabKey(tabId)]: record });
      } catch {
        // ignore session quota / unavailability
      }
    }
  }

  async function loadTabRecord(tabId) {
    if (typeof tabId !== "number" || tabId < 0) return null;
    if (tabRecords.has(tabId)) {
      return tabRecords.get(tabId);
    }
    const session = getSessionStorage();
    if (session && typeof session.get === "function") {
      try {
        const key = tabKey(tabId);
        const stored = await session.get([key]);
        if (stored && stored[key]) {
          tabRecords.set(tabId, stored[key]);
          return stored[key];
        }
      } catch {
        // ignore session storage error
      }
    }
    return null;
  }

  async function deleteTabRecord(tabId) {
    if (typeof tabId !== "number" || tabId < 0) return;
    tabRecords.delete(tabId);
    const session = getSessionStorage();
    if (session && typeof session.remove === "function") {
      try {
        await session.remove(tabKey(tabId));
      } catch {
        // ignore
      }
    }
  }

  async function getSettings() {
    const stored = await api.storage.local.get(["enabled", "allowlist", "cleanOnCopy", "language", "stats"]);
    const language = VALID_LANGUAGES.has(stored.language) ? stored.language : "auto";
    return {
      enabled: stored.enabled !== false,
      allowlist: Array.isArray(stored.allowlist) ? stored.allowlist : [],
      cleanOnCopy: stored.cleanOnCopy !== false,
      language,
      stats: stored.stats || { totalCleanedLinks: 0, totalRemovedParams: 0 },
    };
  }

  function isHostAllowlisted(host, allowlist) {
    if (!host || !Array.isArray(allowlist) || allowlist.length === 0) return false;
    const lower = host.toLowerCase();
    return allowlist.some((d) => lower === d || lower.endsWith("." + d));
  }

  function isUrlAllowlisted(urlStr, allowlist, inspected) {
    if (!Array.isArray(allowlist) || allowlist.length === 0) return false;
    try {
      const host = new URL(urlStr).hostname;
      if (isHostAllowlisted(host, allowlist)) return true;
    } catch {
      // ignore invalid url
    }
    if (inspected) {
      if (isHostAllowlisted(inspected.host, allowlist)) return true;
      if (inspected.unwrappedFrom && isHostAllowlisted(inspected.unwrappedFrom.wrapperHost, allowlist)) {
        return true;
      }
    }
    return false;
  }

  function normalizeHostForMatch(hostname) {
    return String(hostname || "")
      .toLowerCase()
      .replace(/\.+$/, "")
      .replace(/^(www\.|m\.)+/, "");
  }

  function normalizePathForMatch(pathname) {
    const p = String(pathname || "/").replace(/\/+$/, "");
    return p || "/";
  }

  function normalizedQueryString(urlObj) {
    const entries = [];
    for (const [k, v] of urlObj.searchParams.entries()) {
      entries.push([k, v]);
    }
    entries.sort((a, b) => (a[0] === b[0] ? (a[1] < b[1] ? -1 : a[1] > b[1] ? 1 : 0) : a[0] < b[0] ? -1 : 1));
    return entries.map(([k, v]) => `${k}=${v}`).join("&");
  }

  function urlsMatch(a, b) {
    if (!a || !b) return false;
    if (a === b) return true;
    try {
      const ua = new URL(a);
      const ub = new URL(b);
      if (!/^https?:$/i.test(ua.protocol) || !/^https?:$/i.test(ub.protocol)) {
        return a === b;
      }
      if (normalizeHostForMatch(ua.hostname) !== normalizeHostForMatch(ub.hostname)) return false;
      if (normalizePathForMatch(ua.pathname) !== normalizePathForMatch(ub.pathname)) return false;
      if (normalizedQueryString(ua) !== normalizedQueryString(ub)) return false;
      if ((ua.hash || "") !== (ub.hash || "")) return false;
      return true;
    } catch {
      return false;
    }
  }

  function recordMatchesUrl(record, url) {
    if (!record || !url) return false;
    if (urlsMatch(record.cleaned, url) || urlsMatch(record.original, url)) return true;
    if (record.finalUrl && urlsMatch(record.finalUrl, url)) return true;
    return false;
  }

  function wasRecentlyRedirectedTo(tabId, targetUrl) {
    const entry = recentTabRedirects.get(tabId);
    if (!entry) return false;
    if (Date.now() - entry.ts > REDIRECT_LOOP_GUARD_MS) {
      recentTabRedirects.delete(tabId);
      return false;
    }
    return urlsMatch(entry.url, targetUrl);
  }

  function markTabRedirect(tabId, targetUrl) {
    recentTabRedirects.set(tabId, { url: targetUrl, ts: Date.now() });
    if (recentTabRedirects.size > 128) {
      const now = Date.now();
      for (const [k, v] of recentTabRedirects.entries()) {
        if (now - v.ts > REDIRECT_LOOP_GUARD_MS) recentTabRedirects.delete(k);
      }
    }
  }

  async function syncDNRState(enabled, allowlist, customRulesOverride = null) {
    if (!api.declarativeNetRequest) return;
    try {
      await api.declarativeNetRequest.updateEnabledRulesets(
        enabled ? { enableRulesetIds: [RULESET_ID] } : { disableRulesetIds: [RULESET_ID] }
      );
    } catch {
      // ignore if ruleset is already in target state
    }

    try {
      const existing = await api.declarativeNetRequest.getDynamicRules();
      const removeRuleIds = existing.map((r) => r.id);
      const allowRules = (allowlist || []).map((domain, index) => ({
        id: ALLOWLIST_RULE_OFFSET + index + 1,
        priority: 100,
        action: { type: "allow" },
        condition: {
          requestDomains: [domain],
          resourceTypes: ["main_frame"],
        },
      }));

      const customRules = [];
      if (enabled) {
        const activeRules =
          Array.isArray(customRulesOverride)
            ? customRulesOverride
            : cleaner && typeof cleaner.getCustomRules === "function"
              ? cleaner.getCustomRules()
              : [];
        const byDomain = new Map();
        for (const rule of activeRules) {
          if (
            !rule ||
            rule.enabled === false ||
            rule.action !== "remove" ||
            rule.matchMode !== "exact" ||
            typeof rule.pattern !== "string" ||
            !rule.pattern.trim()
          ) {
            continue;
          }
          const domainKey = String(rule.domain || "").trim().toLowerCase();
          if (!byDomain.has(domainKey)) byDomain.set(domainKey, new Set());
          byDomain.get(domainKey).add(rule.pattern.trim());
        }

        let ruleIdx = 0;
        for (const [domainKey, paramsSet] of byDomain.entries()) {
          if (ruleIdx >= MAX_CUSTOM_DNR_RULES) break;
          const removeParams = [...paramsSet];
          if (!removeParams.length) continue;
          const condition = { resourceTypes: ["main_frame"] };
          if (domainKey) {
            condition.requestDomains = [domainKey];
          }
          customRules.push({
            id: CUSTOM_RULE_OFFSET + (++ruleIdx),
            priority: 50,
            action: {
              type: "redirect",
              redirect: {
                transform: {
                  queryTransform: { removeParams },
                },
              },
            },
            condition,
          });
        }
      }

      await api.declarativeNetRequest.updateDynamicRules({
        removeRuleIds,
        addRules: [...allowRules, ...customRules],
      });
    } catch {
      // ignore dynamic rule error
    }
  }

  function recordStats(removedCount, linkDelta = 1) {
    if (!removedCount || removedCount <= 0) return Promise.resolve();
    const run = async () => {
      const stored = await api.storage.local.get(["stats"]);
      const stats = stored.stats || { totalCleanedLinks: 0, totalRemovedParams: 0 };
      stats.totalCleanedLinks += linkDelta;
      stats.totalRemovedParams += removedCount;
      await api.storage.local.set({ stats });
    };
    statsChain = statsChain.then(run, run);
    return statsChain;
  }

  async function updateBadge(tabId, removedCount) {
    const actionApi = api.action || api.browserAction;
    if (typeof tabId !== "number" || tabId < 0 || !actionApi) return;
    try {
      if (typeof actionApi.setBadgeBackgroundColor === "function") {
        await actionApi.setBadgeBackgroundColor({ tabId, color: "#C2410C" });
      }
      if (typeof actionApi.setBadgeText === "function") {
        await actionApi.setBadgeText({
          tabId,
          text: removedCount > 0 ? String(removedCount) : "",
        });
      }
    } catch {
      // ignore if action badge unsupported in context
    }
  }

  function prunePendingClickDiffs(now = Date.now()) {
    for (const [k, entry] of pendingClickDiffs.entries()) {
      if (now - entry.timestamp > PENDING_TTL_MS) {
        pendingClickDiffs.delete(k);
      }
    }
    while (pendingClickDiffs.size > MAX_PENDING_DIFFS) {
      const oldestKey = pendingClickDiffs.keys().next().value;
      if (oldestKey === undefined) break;
      pendingClickDiffs.delete(oldestKey);
    }
  }

  function recordPendingClickDiff(result) {
    if (!result || typeof result.cleaned !== "string" || !result.cleaned) return;
    const now = Date.now();
    pendingClickDiffs.delete(result.cleaned);
    pendingClickDiffs.set(result.cleaned, {
      result,
      timestamp: now,
    });
    prunePendingClickDiffs(now);
  }

  function itemSignature(item) {
    return `${item.name}=${item.raw || ""}`;
  }

  function mergeRemovedLists(baseRemoved, extraRemoved) {
    const merged = [...(baseRemoved || [])];
    const seen = new Set(merged.map(itemSignature));
    let delta = 0;
    for (const item of extraRemoved || []) {
      const sig = itemSignature(item);
      if (!seen.has(sig)) {
        merged.push(item);
        seen.add(sig);
        delta += 1;
      }
    }
    return { merged, delta };
  }

  function mergePendingClick(result) {
    prunePendingClickDiffs();
    const pending = pendingClickDiffs.get(result.cleaned) || pendingClickDiffs.get(result.original);
    if (!pending) return result;
    pendingClickDiffs.delete(result.cleaned);
    pendingClickDiffs.delete(result.original);

    const { merged } = mergeRemovedLists(result.removed, pending.result.removed);
    return {
      ...result,
      changed: result.changed || pending.result.changed,
      original: pending.result.original || result.original,
      unwrappedFrom: result.unwrappedFrom || pending.result.unwrappedFrom,
      strippedPathSegment: result.strippedPathSegment || pending.result.strippedPathSegment,
      removed: merged,
    };
  }

  function structuralCount(result) {
    if (!result) return 0;
    return (
      (result.removed ? result.removed.length : 0) +
      (result.unwrappedFrom ? 1 : 0) +
      (result.strippedPathSegment ? 1 : 0)
    );
  }

  function buildAllowlistedResult(urlStr) {
    let host = "";
    try {
      host = new URL(urlStr).hostname;
    } catch {
      host = "";
    }
    return {
      changed: false,
      original: urlStr,
      cleaned: urlStr,
      host,
      platformName: null,
      coreDisplayAddress: host,
      unwrappedFrom: null,
      strippedPathSegment: null,
      kept: [],
      removed: [],
      allowlisted: true,
    };
  }

  async function handleBeforeNavigate(details) {
    if (!details || details.frameId !== 0) return;
    const { tabId, url } = details;
    if (typeof tabId !== "number" || tabId < 0 || !url || !/^https?:\/\//i.test(url)) return;

    await ensureCustomRulesReady();

    await withTabLock(tabId, async () => {
      const s = await getSettings();
      const prev = await loadTabRecord(tabId);

      if (!s.enabled) {
        if (!prev || !recordMatchesUrl(prev, url)) {
          await deleteTabRecord(tabId);
          await updateBadge(tabId, 0);
        }
        return;
      }

      if (!cleaner) return;
      const inspected = cleaner.inspectURL(url);
      if (!inspected) return;

      if (isUrlAllowlisted(url, s.allowlist, inspected)) {
        const allowRecord = {
          ...buildAllowlistedResult(url),
          recordedAt: Date.now(),
          statsCounted: false,
        };
        await saveTabRecord(tabId, allowRecord);
        await updateBadge(tabId, 0);
        return;
      }

      const merged = mergePendingClick(inspected);
      const count = structuralCount(merged);

      if (count > 0) {
        if (prev && structuralCount(prev) > 0 && recordMatchesUrl(prev, url) && prev.statsCounted) {
          await saveTabRecord(tabId, prev);
          await updateBadge(tabId, structuralCount(prev));
        } else {
          const record = {
            ...merged,
            recordedAt: Date.now(),
            statsCounted: true,
          };
          await saveTabRecord(tabId, record);
          await recordStats(count, 1);
          await updateBadge(tabId, count);
        }

        if (
          inspected.changed &&
          inspected.cleaned &&
          inspected.cleaned !== url &&
          /^https?:\/\//i.test(inspected.cleaned) &&
          api.tabs &&
          typeof api.tabs.update === "function" &&
          !wasRecentlyRedirectedTo(tabId, inspected.cleaned)
        ) {
          markTabRedirect(tabId, inspected.cleaned);
          try {
            const p = api.tabs.update(tabId, { url: inspected.cleaned });
            if (p && typeof p.catch === "function") p.catch(() => {});
          } catch {
            // ignore tab update error
          }
        }
      } else {
        if (prev && structuralCount(prev) > 0 && recordMatchesUrl(prev, url)) {
          await updateBadge(tabId, structuralCount(prev));
          return;
        }
        const cleanRecord = {
          ...merged,
          recordedAt: Date.now(),
          statsCounted: false,
        };
        await saveTabRecord(tabId, cleanRecord);
        await updateBadge(tabId, 0);
      }
    });
  }

  async function handleCommitted(details) {
    if (!details || details.frameId !== 0) return;
    const { tabId, url, transitionQualifiers } = details;
    if (typeof tabId !== "number" || tabId < 0 || !url) return;

    await withTabLock(tabId, async () => {
      const prev = await loadTabRecord(tabId);
      if (!prev) return;

      let matched = recordMatchesUrl(prev, url);
      const isRedirect =
        Array.isArray(transitionQualifiers) &&
        (transitionQualifiers.includes("server_redirect") ||
          transitionQualifiers.includes("client_redirect"));

      const elapsed = Date.now() - (prev.recordedAt || 0);
      const committedIsClean =
        cleaner && /^https?:\/\//i.test(url) ? !cleaner.inspectURL(url)?.changed : false;

      if (
        !matched &&
        structuralCount(prev) > 0 &&
        ((isRedirect && elapsed < REDIRECT_MATCH_WINDOW_MS) ||
          (committedIsClean && elapsed < 4000))
      ) {
        prev.finalUrl = url;
        await saveTabRecord(tabId, prev);
        matched = true;
      }

      if (matched) {
        await updateBadge(tabId, structuralCount(prev));
      } else {
        await deleteTabRecord(tabId);
        await updateBadge(tabId, 0);
      }
    });
  }

  async function handleCompletedOrHistory(details) {
    if (!details || details.frameId !== 0) return;
    const { tabId, url } = details;
    if (typeof tabId !== "number" || tabId < 0 || !url) return;

    await withTabLock(tabId, async () => {
      const prev = await loadTabRecord(tabId);
      if (!prev) return;
      if (structuralCount(prev) > 0 && recordMatchesUrl(prev, url)) {
        await updateBadge(tabId, structuralCount(prev));
      }
    });
  }

  function handleAsyncMessage(message) {
    if (message.type === "getPopupState") {
      return (async () => {
        await ensureCustomRulesReady();
        const s = await getSettings();
        const tabs = await api.tabs.query({ active: true, currentWindow: true });
        const activeTab = tabs[0];
        let inspection = activeTab ? await loadTabRecord(activeTab.id) : null;

        if (inspection && activeTab && activeTab.url && !recordMatchesUrl(inspection, activeTab.url)) {
          inspection = null;
        }

        if (!inspection && activeTab && activeTab.url && cleaner) {
          inspection = cleaner.inspectURL(activeTab.url);
        }

        let currentHost = "";
        if (activeTab && activeTab.url) {
          try {
            currentHost = new URL(activeTab.url).hostname.toLowerCase();
          } catch {
            currentHost = "";
          }
        }

        const allowlisted = isHostAllowlisted(currentHost, s.allowlist);

        return {
          enabled: s.enabled,
          cleanOnCopy: s.cleanOnCopy,
          language: s.language,
          allowlist: s.allowlist,
          allowlisted,
          currentHost,
          tabUrl: activeTab ? activeTab.url : "",
          inspection,
          effectiveCustomRules:
            cleaner && typeof cleaner.getCustomRules === "function" ? cleaner.getCustomRules() : [],
          stats: s.stats,
        };
      })();
    }

    if (message.type === "getEffectiveRules") {
      return loadCustomRules(false);
    }

    if (message.type === "setEnabled") {
      return (async () => {
        const enabled = Boolean(message.enabled);
        const s = await getSettings();
        await api.storage.local.set({ enabled });
        await syncDNRState(enabled, s.allowlist);
        return { enabled };
      })();
    }

    if (message.type === "setCleanOnCopy") {
      return (async () => {
        const cleanOnCopy = Boolean(message.cleanOnCopy);
        await api.storage.local.set({ cleanOnCopy });
        return { cleanOnCopy };
      })();
    }

    if (message.type === "setLanguage") {
      return (async () => {
        const language = VALID_LANGUAGES.has(message.language) ? message.language : "auto";
        await api.storage.local.set({ language });
        return { language };
      })();
    }

    if (message.type === "toggleAllowlist") {
      return (async () => {
        const host = (message.host || "").toLowerCase().trim();
        if (!host) return { allowlisted: false };
        const s = await getSettings();
        const allowlist = [...s.allowlist];
        const idx = allowlist.indexOf(host);
        let allowlisted;
        if (idx >= 0) {
          allowlist.splice(idx, 1);
          allowlisted = false;
        } else {
          allowlist.push(host);
          allowlisted = true;
        }
        await api.storage.local.set({ allowlist });
        await syncDNRState(s.enabled, allowlist);
        return { allowlisted, allowlist };
      })();
    }

    if (message.type === "getCustomRules") {
      return loadCustomRules(true);
    }

    if (message.type === "setCustomRules") {
      return (async () => {
        const incoming = Array.isArray(message.rules)
          ? message.rules
          : Array.isArray(message.customRules)
            ? message.customRules
            : [];
        const browserRules = incoming.filter((r) => r && r.source !== "native");
        await api.storage.local.set({ customRules: browserRules });
        const merged = mergeCustomRules(browserRules, lastNativeCustomRules);
        if (cleaner && typeof cleaner.setCustomRules === "function") {
          cleaner.setCustomRules(merged);
        }
        customRulesLoaded = true;
        const effectiveRules =
          cleaner && typeof cleaner.getCustomRules === "function" ? cleaner.getCustomRules() : merged;
        const s = await getSettings();
        await syncDNRState(s.enabled, s.allowlist, effectiveRules);
        return {
          customRules: browserRules,
          nativeCustomRules: lastNativeCustomRules,
          effectiveCustomRules: effectiveRules,
        };
      })();
    }

    return null;
  }

  function i18nMessage(key, fallback) {
    if (api.i18n && typeof api.i18n.getMessage === "function") {
      try {
        const msg = api.i18n.getMessage(key);
        if (msg) return msg;
      } catch {
        // ignore i18n lookup error
      }
    }
    return fallback;
  }

  function callMenuRemoveAll() {
    if (!api.contextMenus || typeof api.contextMenus.removeAll !== "function") {
      return Promise.resolve();
    }
    return new Promise((resolve) => {
      try {
        let settled = false;
        const done = () => {
          if (!settled) {
            settled = true;
            resolve();
          }
        };
        const maybePromise = api.contextMenus.removeAll(done);
        if (maybePromise && typeof maybePromise.then === "function") {
          maybePromise.then(done, done);
        } else if (api.contextMenus.removeAll.length === 0) {
          done();
        }
      } catch {
        resolve();
      }
    });
  }

  async function registerContextMenus() {
    if (!api.contextMenus || typeof api.contextMenus.create !== "function") return;
    await callMenuRemoveAll();
    const items = [
      {
        id: MENU_COPY_LINK_ID,
        title: i18nMessage("context_copy_clean_link", "Copy Clean Link"),
        contexts: ["link"],
      },
      {
        id: MENU_COPY_PAGE_ID,
        title: i18nMessage("context_copy_clean_page", "Copy Clean Page Link"),
        contexts: ["page"],
      },
    ];
    for (const item of items) {
      try {
        api.contextMenus.create(item, () => {
          // read runtime.lastError to prevent unchecked error log if duplicate
          void (api.runtime && api.runtime.lastError);
        });
      } catch {
        // ignore unsupported context menu option
      }
    }
  }

  async function cleanAndCopyUrlToTab(rawUrl, tabId) {
    if (!rawUrl || !/^https?:\/\//i.test(rawUrl)) return;
    await ensureCustomRulesReady();
    const inspected = cleaner ? cleaner.inspectURL(rawUrl) : null;
    const textToCopy = (inspected && inspected.cleaned) || rawUrl;
    const count = structuralCount(inspected);
    if (count > 0) {
      await recordStats(count, 1);
    }
    if (typeof tabId === "number" && tabId >= 0 && api.tabs && typeof api.tabs.sendMessage === "function") {
      try {
        const res = api.tabs.sendMessage(tabId, {
          type: "copyTextToClipboard",
          text: textToCopy,
        });
        if (res && typeof res.catch === "function") {
          res.catch(() => {});
        }
      } catch {
        // ignore tab messaging failure (e.g. restricted page)
      }
    }
  }

  if (api.contextMenus && api.contextMenus.onClicked) {
    api.contextMenus.onClicked.addListener((info, tab) => {
      if (!info) return;
      if (info.menuItemId === MENU_COPY_LINK_ID && info.linkUrl) {
        cleanAndCopyUrlToTab(info.linkUrl, tab ? tab.id : undefined);
      } else if (info.menuItemId === MENU_COPY_PAGE_ID) {
        const pageUrl = (tab && tab.url) || info.pageUrl;
        cleanAndCopyUrlToTab(pageUrl, tab ? tab.id : undefined);
      }
    });
  }

  if (api.commands && api.commands.onCommand) {
    api.commands.onCommand.addListener(async (command) => {
      if (command !== "copy-clean-url") return;
      if (!api.tabs || typeof api.tabs.query !== "function") return;
      try {
        const tabs = await api.tabs.query({ active: true, currentWindow: true });
        const activeTab = tabs && tabs[0];
        if (activeTab && activeTab.url) {
          await cleanAndCopyUrlToTab(activeTab.url, activeTab.id);
        }
      } catch {
        // ignore query error
      }
    });
  }

  if (api.storage && api.storage.onChanged) {
    api.storage.onChanged.addListener((changes, area) => {
      if (area === "local" && changes && changes.customRules) {
        loadCustomRules(true);
      }
    });
  }

  if (api.runtime && api.runtime.onInstalled) {
    api.runtime.onInstalled.addListener(async () => {
      const s = await getSettings();
      await api.storage.local.set({
        enabled: s.enabled,
        allowlist: s.allowlist,
        cleanOnCopy: s.cleanOnCopy,
        language: s.language,
        stats: s.stats,
      });
      await loadCustomRules(true);
      await syncDNRState(s.enabled, s.allowlist);
      await registerContextMenus();
    });
  }

  if (api.runtime && api.runtime.onStartup) {
    api.runtime.onStartup.addListener(async () => {
      const s = await getSettings();
      await loadCustomRules(true);
      await syncDNRState(s.enabled, s.allowlist);
      await registerContextMenus();
    });
  }

  loadCustomRules(false);

  if (api.webNavigation) {
    if (api.webNavigation.onBeforeNavigate) {
      api.webNavigation.onBeforeNavigate.addListener((details) => {
        handleBeforeNavigate(details);
      });
    }
    if (api.webNavigation.onCommitted) {
      api.webNavigation.onCommitted.addListener((details) => {
        handleCommitted(details);
      });
    }
    if (api.webNavigation.onCompleted) {
      api.webNavigation.onCompleted.addListener((details) => {
        handleCompletedOrHistory(details);
      });
    }
    if (api.webNavigation.onHistoryStateUpdated) {
      api.webNavigation.onHistoryStateUpdated.addListener((details) => {
        handleCompletedOrHistory(details);
      });
    }
  }

  if (api.tabs && api.tabs.onUpdated) {
    api.tabs.onUpdated.addListener(async (tabId, changeInfo) => {
      if (!changeInfo || typeof changeInfo.url !== "string" || !/^https?:\/\//i.test(changeInfo.url)) {
        return;
      }
      await ensureCustomRulesReady();
      await withTabLock(tabId, async () => {
        const s = await getSettings();
        if (!s.enabled || !cleaner) return;
        const inspected = cleaner.inspectURL(changeInfo.url);
        if (!inspected || !inspected.changed || isUrlAllowlisted(changeInfo.url, s.allowlist, inspected)) {
          return;
        }
        const prev = await loadTabRecord(tabId);
        const count = structuralCount(inspected);
        if (count <= 0) return;

        if (!prev || !recordMatchesUrl(prev, changeInfo.url) || !prev.statsCounted) {
          const record = {
            ...mergePendingClick(inspected),
            recordedAt: Date.now(),
            statsCounted: true,
          };
          await saveTabRecord(tabId, record);
          await recordStats(count, 1);
          await updateBadge(tabId, structuralCount(record));
        } else {
          await updateBadge(tabId, structuralCount(prev));
        }

        if (
          inspected.cleaned !== changeInfo.url &&
          api.tabs &&
          typeof api.tabs.update === "function" &&
          !wasRecentlyRedirectedTo(tabId, inspected.cleaned)
        ) {
          markTabRedirect(tabId, inspected.cleaned);
          try {
            const p = api.tabs.update(tabId, { url: inspected.cleaned });
            if (p && typeof p.catch === "function") p.catch(() => {});
          } catch {
            // ignore
          }
        }
      });
    });
  }

  if (api.tabs && api.tabs.onRemoved) {
    api.tabs.onRemoved.addListener((tabId) => {
      recentTabRedirects.delete(tabId);
      deleteTabRecord(tabId);
    });
  }

  if (api.runtime && api.runtime.onMessage) {
    api.runtime.onMessage.addListener((message, sender, sendResponse) => {
      if (!message || typeof message !== "object") return;

      if (message.type === "pendingNavigationDiff" && message.result) {
        recordPendingClickDiff(message.result);
        return;
      }

      if (message.type === "reportInspection" && message.result) {
        if (message.source === "copy") {
          const copyCount = structuralCount(message.result);
          if (copyCount > 0) {
            recordStats(copyCount, 1);
          }
          return;
        }

        if (!sender || !sender.tab || typeof sender.tab.id !== "number") {
          return;
        }

        const tabId = sender.tab.id;
        withTabLock(tabId, async () => {
          const prev = await loadTabRecord(tabId);
          const merged = mergePendingClick(message.result);
          const count = structuralCount(merged);

          if (
            prev &&
            structuralCount(prev) > count &&
            (recordMatchesUrl(prev, merged.cleaned) || recordMatchesUrl(prev, merged.original))
          ) {
            // Post-DNR page already cleaned in onBeforeNavigate; keep full removed breakdown and restore badge.
            if (!recordMatchesUrl(prev, merged.cleaned)) {
              prev.finalUrl = merged.cleaned;
              await saveTabRecord(tabId, prev);
            }
            await updateBadge(tabId, structuralCount(prev));
            return;
          }

          if (
            prev &&
            structuralCount(prev) > 0 &&
            count > 0 &&
            (recordMatchesUrl(prev, merged.cleaned) || recordMatchesUrl(prev, merged.original))
          ) {
            const { merged: combinedRemoved, delta } = mergeRemovedLists(prev.removed, merged.removed);
            let extraStruct = 0;
            if (!prev.unwrappedFrom && merged.unwrappedFrom) extraStruct += 1;
            if (!prev.strippedPathSegment && merged.strippedPathSegment) extraStruct += 1;
            const newRecord = {
              ...prev,
              cleaned: merged.cleaned || prev.cleaned,
              unwrappedFrom: prev.unwrappedFrom || merged.unwrappedFrom,
              strippedPathSegment: prev.strippedPathSegment || merged.strippedPathSegment,
              kept: merged.kept || prev.kept,
              removed: combinedRemoved,
              finalUrl: merged.cleaned || prev.finalUrl,
              recordedAt: Date.now(),
              statsCounted: true,
            };
            await saveTabRecord(tabId, newRecord);
            const totalDelta = delta + extraStruct;
            if (totalDelta > 0) {
              await recordStats(totalDelta, prev.statsCounted ? 0 : 1);
            }
            await updateBadge(tabId, structuralCount(newRecord));
            return;
          }

          const finalRecord = {
            ...merged,
            recordedAt: Date.now(),
            statsCounted: count > 0,
          };
          await saveTabRecord(tabId, finalRecord);
          if (count > 0) {
            await recordStats(count, 1);
          }
          await updateBadge(tabId, count);
        });
        return;
      }

      const asyncResult = handleAsyncMessage(message);
      if (!asyncResult) return;

      let responded = false;
      const safeSendResponse = (payload) => {
        if (responded) return payload;
        responded = true;
        if (typeof sendResponse === "function") {
          try {
            sendResponse(payload);
          } catch {
            // ignore closed message port
          }
        }
        return payload;
      };

      const wrapped = Promise.resolve(asyncResult).then(
        (res) => safeSendResponse(res),
        () => safeSendResponse(null)
      );

      if (typeof globalThis.browser !== "undefined" && api === globalThis.browser) {
        return wrapped;
      }
      return true;
    });
  }
})();
