// Pure URL cleaning and diff engine for CleanLink Safari Extension.
// Mirrors CleanLink/LinkAnalysis.swift & TrackingRules*.swift.

(function (global) {
  "use strict";

  function normalizeDomain(raw) {
    let trimmed = String(raw || "").trim().toLowerCase();
    if (!trimmed) return "";
    if (trimmed.includes("://")) {
      try {
        const parsed = new URL(trimmed);
        if (parsed.hostname) trimmed = parsed.hostname.toLowerCase();
      } catch {
        // keep raw if URL parsing fails
      }
    }
    if (trimmed.startsWith("*.")) {
      trimmed = trimmed.slice(2);
    }
    while (trimmed.startsWith(".")) {
      trimmed = trimmed.slice(1);
    }
    while (trimmed.endsWith("/") || trimmed.endsWith(".")) {
      trimmed = trimmed.slice(0, -1);
    }
    return trimmed;
  }

  function compileRegexSafe(pattern) {
    if (!pattern) return null;
    try {
      return new RegExp(pattern);
    } catch {
      return null;
    }
  }

  function isValidRegex(pattern) {
    return Boolean(pattern && compileRegexSafe(pattern));
  }

  function makeRuleId(index) {
    if (global.crypto && typeof global.crypto.randomUUID === "function") {
      return global.crypto.randomUUID();
    }
    return `custom-${Date.now().toString(36)}-${index}-${Math.random().toString(36).slice(2, 8)}`;
  }

  function normalizeCustomRule(raw, index = 0) {
    if (!raw || typeof raw !== "object") return null;
    const matchMode =
      raw.matchMode === "prefix" || raw.matchMode === "regex" ? raw.matchMode : "exact";
    let pattern = String(raw.pattern || "").trim();
    if (matchMode === "prefix" && pattern.endsWith("*")) {
      pattern = pattern.slice(0, -1).trim();
    }
    const action = raw.action === "keep" ? "keep" : "remove";
    const domain = normalizeDomain(raw.domain || "");
    const enabled = raw.enabled !== false;
    const note = String(raw.note || "").trim();
    const id = raw.id ? String(raw.id) : makeRuleId(index);
    return {
      id,
      domain,
      pattern,
      matchMode,
      action,
      enabled,
      note,
    };
  }

  function prepareCustomRule(raw, index = 0) {
    const norm = normalizeCustomRule(raw, index);
    if (!norm || !norm.pattern) return null;
    const compiledRegex = norm.matchMode === "regex" ? compileRegexSafe(norm.pattern) : null;
    if (norm.matchMode === "regex" && !compiledRegex) return null;
    return {
      ...norm,
      patternLower: norm.pattern.toLowerCase(),
      compiledRegex,
    };
  }

  function displayRuleExpression(rule) {
    if (!rule) return "";
    if (rule.matchMode === "prefix") {
      return rule.pattern.endsWith("*") ? rule.pattern : `${rule.pattern}*`;
    }
    if (rule.matchMode === "regex") {
      return `/${rule.pattern}/`;
    }
    return rule.pattern;
  }

  function splitRuleAndNote(trimmed) {
    let inRegex = false;
    let escaped = false;
    let previousWasDelimiter = true;

    for (let i = 0; i < trimmed.length; i++) {
      const ch = trimmed[i];
      if (escaped) {
        escaped = false;
        previousWasDelimiter = false;
        continue;
      }
      if (ch === "\\" && inRegex) {
        escaped = true;
        previousWasDelimiter = false;
        continue;
      }
      if (ch === "/") {
        if (!inRegex && previousWasDelimiter) {
          inRegex = true;
          previousWasDelimiter = false;
          continue;
        } else if (inRegex) {
          inRegex = false;
          previousWasDelimiter = false;
          continue;
        }
      }
      if (!inRegex) {
        const precededByWhitespace = i > 0 && /\s/.test(trimmed[i - 1]);
        if (precededByWhitespace && ch === "#") {
          return {
            body: trimmed.slice(0, i).trim(),
            note: trimmed.slice(i + 1).trim(),
          };
        }
        if (precededByWhitespace && trimmed.slice(i).startsWith("//")) {
          return {
            body: trimmed.slice(0, i).trim(),
            note: trimmed.slice(i + 2).trim(),
          };
        }
      }
      previousWasDelimiter = /\s/.test(ch) || ch === "+" || ch === "!" || ch === ":";
    }
    return { body: trimmed, note: "" };
  }

  function findDomainSeparator(body) {
    for (let i = 0; i < body.length; i++) {
      if (body[i] === ":") {
        if (body.slice(i + 1).startsWith("//")) {
          continue;
        }
        return i;
      }
    }
    return -1;
  }

  function parseDSL(script) {
    const text = String(script || "");
    const lines = text.split(/\r?\n/);
    const rules = [];
    const errors = [];

    for (let index = 0; index < lines.length; index++) {
      const rawLine = lines[index];
      const lineNumber = index + 1;
      const trimmed = rawLine.trim();
      if (!trimmed || trimmed.startsWith("#") || trimmed.startsWith("//")) {
        continue;
      }

      const { body: rawBody, note } = splitRuleAndNote(trimmed);
      let body = rawBody.trim();
      let enabled = true;
      let action = "remove";

      while (body.length > 0 && (body[0] === "!" || body[0] === "+")) {
        if (body[0] === "!") enabled = false;
        else action = "keep";
        body = body.slice(1).trim();
      }

      if (!body) {
        errors.push({ line: lineNumber, source: rawLine, reason: "empty_pattern" });
        continue;
      }

      let domain = "";
      let patternPart = body;
      if (!body.startsWith("/")) {
        const colonIdx = findDomainSeparator(body);
        if (colonIdx !== -1) {
          domain = normalizeDomain(body.slice(0, colonIdx));
          patternPart = body.slice(colonIdx + 1).trim();
          while (patternPart.length > 0 && (patternPart[0] === "!" || patternPart[0] === "+")) {
            if (patternPart[0] === "!") enabled = false;
            else action = "keep";
            patternPart = patternPart.slice(1).trim();
          }
        }
      }

      if (!patternPart) {
        errors.push({ line: lineNumber, source: rawLine, reason: "empty_pattern" });
        continue;
      }

      let matchMode = "exact";
      let pattern = patternPart;

      if (patternPart.startsWith("/")) {
        if (patternPart.length < 2 || !patternPart.endsWith("/")) {
          errors.push({ line: lineNumber, source: rawLine, reason: "invalid_regex" });
          continue;
        }
        const inner = patternPart.slice(1, -1);
        if (!inner) {
          errors.push({ line: lineNumber, source: rawLine, reason: "empty_pattern" });
          continue;
        }
        if (!isValidRegex(inner)) {
          errors.push({ line: lineNumber, source: rawLine, reason: "invalid_regex" });
          continue;
        }
        matchMode = "regex";
        pattern = inner;
      } else if (patternPart.endsWith("*")) {
        const prefix = patternPart.slice(0, -1).trim();
        if (!prefix) {
          errors.push({ line: lineNumber, source: rawLine, reason: "empty_pattern" });
          continue;
        }
        matchMode = "prefix";
        pattern = prefix;
      }

      const normalized = normalizeCustomRule(
        {
          domain,
          pattern,
          matchMode,
          action,
          enabled,
          note,
        },
        rules.length
      );
      if (normalized) {
        rules.push(normalized);
      }
    }

    return { rules, errors };
  }

  function serializeDSL(rulesOrResult) {
    const list = Array.isArray(rulesOrResult)
      ? rulesOrResult
      : Array.isArray(rulesOrResult && rulesOrResult.rules)
        ? rulesOrResult.rules
        : [];

    return list
      .map((raw) => {
        const rule = normalizeCustomRule(raw);
        if (!rule || !rule.pattern) return "";
        let line = "";
        if (!rule.enabled) line += "!";
        if (rule.action === "keep") line += "+";
        if (rule.domain) line += `${rule.domain}: `;
        line += displayRuleExpression(rule);
        if (rule.note) line += ` # ${rule.note}`;
        return line;
      })
      .filter(Boolean)
      .join("\n");
  }

  function buildEngine(rules) {
    const suffixIndex = new Map();
    const preparedPlatforms = [];
    let customRules = [];

    for (const p of rules.platforms || []) {
      const keepLower = new Map();
      const removeLower = new Map();
      const removePrefixes = (p.removePrefixes || []).map(([prefix, info]) => ({
        prefix,
        prefixLower: prefix.toLowerCase(),
        info,
      }));

      for (const [k, v] of Object.entries(p.keep || {})) {
        keepLower.set(k.toLowerCase(), v);
      }
      for (const [k, v] of Object.entries(p.remove || {})) {
        removeLower.set(k.toLowerCase(), v);
      }

      const prepared = {
        name: p.name,
        suffixes: p.suffixes || [],
        keepExact: p.keep || {},
        removeExact: p.remove || {},
        keepLower,
        removeLower,
        removePrefixes,
      };
      preparedPlatforms.push(prepared);

      for (const suffix of prepared.suffixes) {
        const key = suffix.toLowerCase();
        if (!suffixIndex.has(key)) {
          suffixIndex.set(key, prepared);
        }
      }
    }

    const globalRemoveExact = rules.globalRemove || {};
    const globalRemoveLower = new Map();
    for (const [k, v] of Object.entries(globalRemoveExact)) {
      globalRemoveLower.set(k.toLowerCase(), v);
    }
    const globalPrefixes = (rules.globalPrefixes || []).map(([prefix, info]) => ({
      prefix,
      prefixLower: prefix.toLowerCase(),
      info,
    }));

    const redirectRules = rules.redirectRules || [];
    const platformNamesZh = rules.platformNamesZh || {};
    const platformNamesZhHant = rules.platformNamesZhHant || {};

    function normalizeLocale(locale) {
      const l = String(locale || "zh-Hans").toLowerCase();
      if (l.startsWith("zh-hant") || l.startsWith("zh-tw") || l.startsWith("zh-hk")) {
        return "zh-Hant";
      }
      if (l.startsWith("zh")) {
        return "zh-Hans";
      }
      return "en";
    }

    function platformForHost(host) {
      if (!host) return null;
      let candidate = host.toLowerCase().replace(/\.+$/, "");
      if (!candidate) return null;

      if (suffixIndex.has(candidate)) {
        return suffixIndex.get(candidate);
      }
      let dotIdx = candidate.indexOf(".");
      while (dotIdx !== -1 && dotIdx + 1 < candidate.length) {
        const sub = candidate.slice(dotIdx + 1);
        if (suffixIndex.has(sub)) {
          return suffixIndex.get(sub);
        }
        dotIdx = candidate.indexOf(".", dotIdx + 1);
      }
      return null;
    }

    function safeDecode(str) {
      if (str == null) return null;
      try {
        return decodeURIComponent(str.replace(/\+/g, " "));
      } catch {
        try {
          return decodeURIComponent(str);
        } catch {
          return str;
        }
      }
    }

    function safeDecodeURIOnly(str) {
      if (str == null) return null;
      try {
        return decodeURIComponent(str);
      } catch {
        return str;
      }
    }

    function normalizedRedirectDestination(raw) {
      if (!raw) return null;
      const trimmed = raw.trim();
      if (!trimmed) return null;
      if (/^https?:\/\//i.test(trimmed)) return trimmed;
      const decoded = safeDecodeURIOnly(trimmed);
      if (decoded && decoded !== trimmed && /^https?:\/\//i.test(decoded)) {
        return decoded;
      }
      return null;
    }

    function unwrapRedirect(urlObj) {
      const host = urlObj.hostname.toLowerCase();
      const path = urlObj.pathname.toLowerCase();
      const plat = platformForHost(host);

      if (plat && plat.name === "Google Search" && (path === "/url" || path === "/url/")) {
        for (const paramName of ["q", "url"]) {
          const val = urlObj.searchParams.get(paramName);
          const dest = normalizedRedirectDestination(val);
          if (dest) {
            return { destinationURL: dest, wrapperPlatformName: "Google Search", paramName };
          }
        }
      }

      for (const rule of redirectRules) {
        if (!rule.hosts.includes(host)) continue;
        if (rule.pathPrefix && !path.startsWith(rule.pathPrefix)) continue;
        for (const paramName of rule.paramNames) {
          const val = urlObj.searchParams.get(paramName);
          const dest = normalizedRedirectDestination(val);
          if (dest) {
            return {
              destinationURL: dest,
              wrapperPlatformName: rule.platformName || null,
              paramName,
            };
          }
        }
      }
      return null;
    }

    function setCustomRules(list) {
      if (!Array.isArray(list)) {
        customRules = [];
        return [];
      }
      const next = [];
      for (let i = 0; i < list.length; i++) {
        const norm = normalizeCustomRule(list[i], i);
        if (norm && norm.pattern) {
          next.push(norm);
        }
      }
      customRules = next;
      return getCustomRules();
    }

    function getCustomRules() {
      return customRules.map((r) => ({ ...r }));
    }

    function hostMatchesDomain(host, domain) {
      if (!domain) return true;
      if (!host) return false;
      const lowerHost = host.toLowerCase().replace(/\.+$/, "");
      return lowerHost === domain || lowerHost.endsWith("." + domain);
    }

    function customRuleMatchesParam(rule, name, lower) {
      if (!rule || !rule.pattern) return false;
      if (rule.matchMode === "exact") {
        return lower === rule.patternLower;
      }
      if (rule.matchMode === "prefix") {
        return lower.startsWith(rule.patternLower);
      }
      if (rule.matchMode === "regex" && rule.compiledRegex) {
        try {
          return rule.compiledRegex.test(name);
        } catch {
          return false;
        }
      }
      return false;
    }

    function customClassification(rule) {
      if (rule.action === "keep") {
        return {
          category: "functional",
          info: {
            kind: "other",
            title: rule.note || "自定义保留",
            titleEn: rule.note || "Custom keep",
          },
          customRule: true,
          customAction: "keep",
        };
      }
      return {
        category: "tracking",
        info: {
          kind: "other",
          title: rule.note || "自定义规则",
          titleEn: rule.note || "Custom rule",
        },
        customRule: true,
        customAction: "remove",
      };
    }

    function classify(name, platform, domainCustomRules = [], globalCustomRules = []) {
      const lower = name.toLowerCase();

      for (const rule of domainCustomRules) {
        if (customRuleMatchesParam(rule, name, lower)) {
          return customClassification(rule);
        }
      }
      for (const rule of globalCustomRules) {
        if (customRuleMatchesParam(rule, name, lower)) {
          return customClassification(rule);
        }
      }

      if (platform) {
        if (Object.prototype.hasOwnProperty.call(platform.keepExact, name)) {
          return { category: "functional", info: platform.keepExact[name] };
        }
        if (platform.keepLower.has(lower)) {
          return { category: "functional", info: platform.keepLower.get(lower) };
        }
        if (Object.prototype.hasOwnProperty.call(platform.removeExact, name)) {
          return { category: "tracking", info: platform.removeExact[name] };
        }
        if (platform.removeLower.has(lower)) {
          return { category: "tracking", info: platform.removeLower.get(lower) };
        }
        for (const item of platform.removePrefixes) {
          if (name.startsWith(item.prefix) || lower.startsWith(item.prefixLower)) {
            return { category: "tracking", info: item.info };
          }
        }
      }

      if (Object.prototype.hasOwnProperty.call(globalRemoveExact, name)) {
        return { category: "tracking", info: globalRemoveExact[name] };
      }
      if (globalRemoveLower.has(lower)) {
        return { category: "tracking", info: globalRemoveLower.get(lower) };
      }
      for (const item of globalPrefixes) {
        if (name.startsWith(item.prefix) || lower.startsWith(item.prefixLower)) {
          return { category: "tracking", info: item.info };
        }
      }

      return { category: "unknown", info: null };
    }

    function formatTimestamp(sec) {
      const d = new Date(sec * 1000);
      const pad = (n) => String(n).padStart(2, "0");
      return (
        d.getFullYear() +
        "-" +
        pad(d.getMonth() + 1) +
        "-" +
        pad(d.getDate()) +
        " " +
        pad(d.getHours()) +
        ":" +
        pad(d.getMinutes()) +
        ":" +
        pad(d.getSeconds())
      );
    }

    function displayValue(name, value, kind, locale = "zh-Hans") {
      const loc = normalizeLocale(locale);
      if (value == null || value === "") {
        return loc === "en" ? "(empty)" : "（空值）";
      }
      if (kind === "time" && /^\d+$/.test(value)) {
        const rawNum = Number(value);
        const sec = value.length >= 13 ? rawNum / 1000 : rawNum;
        if (sec > 946684800 && sec < 4102444800) {
          return formatTimestamp(sec);
        }
      }
      const n = name.toLowerCase();
      const v = value.toLowerCase();
      if ((n === "share_source" || n === "from") && v === "qq") return "QQ";
      if (
        (n === "share_source" && (v === "wechat" || v === "weixin")) ||
        (n === "from" && (v === "singlemessage" || v === "groupmessage"))
      ) {
        return loc === "en" ? "WeChat" : "微信";
      }
      if (n === "share_source" && (v === "wxsession" || v === "wechat_session")) {
        return loc === "en" ? "WeChat Chat" : "微信好友";
      }
      if ((n === "share_source" && v === "wxtimeline") || (n === "from" && v === "timeline")) {
        return loc === "en" ? "WeChat Moments" : "微信朋友圈";
      }
      if (n === "share_source" && v === "weibo") {
        return loc === "en" ? "Weibo" : "微博";
      }
      if (n === "share_source" && v === "qzone") {
        if (loc === "en") return "Qzone";
        return loc === "zh-Hant" ? "QQ 空間" : "QQ 空间";
      }
      if (
        (n === "share_source" && (v === "copy" || v === "copy_link" || v === "copylink")) ||
        (n === "xhsshare" && v === "copylink")
      ) {
        if (loc === "en") return "Copy link";
        return loc === "zh-Hant" ? "複製連結" : "复制链接";
      }
      if ((n === "share_medium" || n === "share_plat" || n === "app_platform") && v === "android") return "Android";
      if ((n === "share_medium" || n === "share_plat" || n === "app_platform") && v === "ios") return "iOS";
      if (n === "-arouter" && v === "story") {
        return loc === "en" ? "story (Story mode)" : "story（故事模式）";
      }
      if ((n === "is_story_h5" || n === "is_from_webapp") && (v === "true" || v === "1")) {
        return loc === "en" ? "Yes" : "是";
      }
      if ((n === "is_story_h5" || n === "is_from_webapp") && (v === "false" || v === "0")) {
        return loc === "en" ? "No" : "否";
      }
      return value;
    }

    function platformDisplayName(name, locale = "en") {
      if (!name) return null;
      const loc = normalizeLocale(locale);
      if (loc === "zh-Hant") {
        return platformNamesZhHant[name] || platformNamesZh[name] || name;
      }
      if (loc === "zh-Hans") {
        return platformNamesZh[name] || name;
      }
      return name;
    }

    function localizeTitle(item, locale = "en") {
      if (!item) return null;
      const loc = normalizeLocale(locale);
      if (loc === "en") {
        return item.titleEn || item.title || null;
      }
      return item.title || item.titleEn || null;
    }

    function parseQueryPairs(
      rawQuery,
      location,
      platform,
      kept,
      removed,
      keptRaw,
      removedRawCountRef,
      domainCustomRules,
      globalCustomRules,
      orderRef
    ) {
      if (!rawQuery) return;
      const pairs = rawQuery.split("&");
      for (const raw of pairs) {
        if (!raw) continue;
        const eqIdx = raw.indexOf("=");
        const rawName = eqIdx === -1 ? raw : raw.slice(0, eqIdx);
        const rawVal = eqIdx === -1 ? null : raw.slice(eqIdx + 1);
        const name = safeDecodeURIOnly(rawName) || rawName;
        const value = rawVal == null ? null : safeDecodeURIOnly(rawVal);
        const classified = classify(name, platform, domainCustomRules, globalCustomRules);
        const { category, info } = classified;

        const item = {
          name,
          value,
          displayValue: displayValue(name, value, info ? info.kind : null),
          raw,
          category,
          title: info ? info.title : null,
          titleEn: info ? (info.titleEn || null) : null,
          kind: info ? info.kind : null,
          location,
          order: orderRef.next++,
        };
        if (classified.customRule) {
          item.customRule = true;
          item.customAction = classified.customAction;
        }

        if (category === "tracking") {
          removed.push(item);
          removedRawCountRef.count += 1;
        } else {
          kept.push(item);
          keptRaw.push(raw);
        }
      }
    }

    function stripAmazonRefPath(pathname) {
      const parts = pathname.split("/");
      const refIdx = parts.findIndex((seg) => /^ref=/i.test(seg));
      if (refIdx === -1) return null;
      const rawSeg = "/" + parts[refIdx];
      parts.splice(refIdx, 1);
      const cleanedPath = parts.join("/") || "/";
      return {
        cleanedPath,
        segment: {
          raw: rawSeg,
          title: "Amazon 路径来源",
          titleEn: "Amazon path referrer",
          kind: "source",
        },
      };
    }

    function inspectURL(input, customRulesOverride) {
      if (!input || typeof input !== "string") return null;
      const trimmed = input.trim();
      let initialUrl;
      try {
        initialUrl = new URL(trimmed);
      } catch {
        return null;
      }
      if (initialUrl.protocol !== "http:" && initialUrl.protocol !== "https:") {
        return null;
      }

      let targetUrl = initialUrl;
      let unwrappedFrom = null;
      const unwrap = unwrapRedirect(initialUrl);
      if (unwrap) {
        try {
          const destUrl = new URL(unwrap.destinationURL);
          if (destUrl.protocol === "http:" || destUrl.protocol === "https:") {
            unwrappedFrom = {
              wrapperHost: initialUrl.hostname,
              wrapperPlatformName: unwrap.wrapperPlatformName,
              paramName: unwrap.paramName,
            };
            targetUrl = destUrl;
          }
        } catch {
          // ignore malformed redirect target
        }
      }

      const host = targetUrl.hostname;
      if (!host) return null;
      const platform = platformForHost(host);

      const sourceCustomRules = Array.isArray(customRulesOverride)
        ? customRulesOverride
        : customRules;
      const domainCustomRules = [];
      const globalCustomRules = [];
      for (let i = 0; i < sourceCustomRules.length; i++) {
        const prepared = prepareCustomRule(sourceCustomRules[i], i);
        if (!prepared || !prepared.enabled) continue;
        if (!prepared.domain) {
          globalCustomRules.push(prepared);
        } else if (hostMatchesDomain(host, prepared.domain)) {
          domainCustomRules.push(prepared);
        }
      }

      let cleanedPath = targetUrl.pathname || "/";
      let strippedPathSegment = null;
      if (platform && platform.name === "Amazon") {
        const amazonStrip = stripAmazonRefPath(cleanedPath);
        if (amazonStrip) {
          cleanedPath = amazonStrip.cleanedPath;
          strippedPathSegment = amazonStrip.segment;
        }
      }

      const kept = [];
      const removed = [];
      const keptQueryRaw = [];
      const keptFragQueryRaw = [];
      const removedCountRef = { count: 0 };
      const orderRef = { next: 0 };

      const rawSearch = targetUrl.search ? targetUrl.search.slice(1) : "";
      parseQueryPairs(
        rawSearch,
        "query",
        platform,
        kept,
        removed,
        keptQueryRaw,
        removedCountRef,
        domainCustomRules,
        globalCustomRules,
        orderRef
      );

      let fragmentPrefix = null;
      let plainFragment = null;
      const rawHash = targetUrl.hash ? targetUrl.hash.slice(1) : "";
      if (targetUrl.hash) {
        const qIdx = rawHash.indexOf("?");
        if (qIdx !== -1) {
          fragmentPrefix = rawHash.slice(0, qIdx);
          const fragQuery = rawHash.slice(qIdx + 1);
          parseQueryPairs(
            fragQuery,
            "fragmentQuery",
            platform,
            kept,
            removed,
            keptFragQueryRaw,
            removedCountRef,
            domainCustomRules,
            globalCustomRules,
            orderRef
          );
        } else {
          plainFragment = rawHash;
        }
      }

      const auth = targetUrl.username
        ? targetUrl.username + (targetUrl.password ? ":" + targetUrl.password : "") + "@"
        : "";
      const portPart = targetUrl.port ? ":" + targetUrl.port : "";
      const base = `${targetUrl.protocol}//${auth}${targetUrl.hostname}${portPart}${cleanedPath}`;

      let cleaned = base;
      if (keptQueryRaw.length > 0) {
        cleaned += "?" + keptQueryRaw.join("&");
      }
      if (fragmentPrefix !== null) {
        cleaned += "#" + fragmentPrefix;
        if (keptFragQueryRaw.length > 0) {
          cleaned += "?" + keptFragQueryRaw.join("&");
        }
      } else if (plainFragment !== null) {
        cleaned += "#" + plainFragment;
      }

      const corePath = cleanedPath === "/" ? "" : cleanedPath;
      const coreDisplayAddress =
        fragmentPrefix !== null && fragmentPrefix !== ""
          ? `${host}${portPart}${corePath}#${fragmentPrefix}`
          : `${host}${portPart}${corePath}`;

      const changed =
        unwrappedFrom !== null ||
        strippedPathSegment !== null ||
        removed.length > 0 ||
        cleaned !== trimmed;

      return {
        changed,
        original: trimmed,
        cleaned,
        base,
        fragmentPrefix,
        plainFragment,
        host,
        platformName: platform ? platform.name : null,
        coreDisplayAddress,
        unwrappedFrom,
        strippedPathSegment,
        kept,
        removed,
      };
    }

    function rebuildCleanedURL(inspection, removedNamesSet) {
      if (!inspection) return "";
      const removedSet =
        removedNamesSet && typeof removedNamesSet.has === "function"
          ? removedNamesSet
          : Array.isArray(removedNamesSet)
            ? new Set(removedNamesSet)
            : new Set((inspection.removed || []).map((item) => item.name));

      let base = inspection.base;
      let fragmentPrefix =
        inspection.fragmentPrefix !== undefined ? inspection.fragmentPrefix : null;
      let plainFragment =
        inspection.plainFragment !== undefined ? inspection.plainFragment : null;

      if (!base) {
        const refUrl = inspection.cleaned || inspection.original;
        if (!refUrl) return "";
        try {
          const parsed = new URL(refUrl);
          const auth = parsed.username
            ? parsed.username + (parsed.password ? ":" + parsed.password : "") + "@"
            : "";
          const portPart = parsed.port ? ":" + parsed.port : "";
          base = `${parsed.protocol}//${auth}${parsed.hostname}${portPart}${parsed.pathname || "/"}`;
          if (parsed.hash) {
            const rawHash = parsed.hash.slice(1);
            const qIdx = rawHash.indexOf("?");
            if (qIdx !== -1) {
              fragmentPrefix = rawHash.slice(0, qIdx);
              plainFragment = null;
            } else {
              fragmentPrefix = null;
              plainFragment = rawHash;
            }
          }
        } catch {
          return refUrl;
        }
      }

      const allItems = [...(inspection.kept || []), ...(inspection.removed || [])];
      allItems.sort((a, b) => {
        const oa = typeof a.order === "number" ? a.order : 0;
        const ob = typeof b.order === "number" ? b.order : 0;
        return oa - ob;
      });

      const queryRaw = [];
      const fragQueryRaw = [];
      for (const item of allItems) {
        if (removedSet.has(item.name)) continue;
        const rawPair =
          item.raw != null
            ? item.raw
            : item.value == null
              ? encodeURIComponent(item.name)
              : `${encodeURIComponent(item.name)}=${encodeURIComponent(item.value)}`;
        if (item.location === "fragmentQuery") {
          fragQueryRaw.push(rawPair);
        } else {
          queryRaw.push(rawPair);
        }
      }

      let out = base;
      if (queryRaw.length > 0) {
        out += "?" + queryRaw.join("&");
      }
      if (fragmentPrefix !== null && fragmentPrefix !== undefined) {
        out += "#" + fragmentPrefix;
        if (fragQueryRaw.length > 0) {
          out += "?" + fragQueryRaw.join("&");
        }
      } else if (plainFragment !== null && plainFragment !== undefined) {
        out += "#" + plainFragment;
      }
      return out;
    }

    return {
      platformForHost,
      inspectURL,
      rebuildCleanedURL,
      setCustomRules,
      getCustomRules,
      parseDSL,
      serializeDSL,
      displayValue,
      platformDisplayName,
      localizeTitle,
    };
  }

  global.CleanLinkEngine = {
    buildEngine,
    parseDSL,
    serializeDSL,
    normalizeDomain,
    isValidRegex,
  };

  if (global.CLEANLINK_RULES) {
    global.CleanLinkCleaner = buildEngine(global.CLEANLINK_RULES);
  }
})(typeof globalThis !== "undefined" ? globalThis : self);
