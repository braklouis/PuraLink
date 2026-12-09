(function () {
  "use strict";

  const api = globalThis.browser ?? globalThis.chrome;
  const cleaner = globalThis.CleanLinkCleaner;

  function detectBrowserLocale() {
    const lang = (navigator.language || "en").toLowerCase();
    if (lang.startsWith("zh-hant") || lang.startsWith("zh-tw") || lang.startsWith("zh-hk")) {
      return "zh-Hant";
    }
    if (lang.startsWith("zh")) {
      return "zh-Hans";
    }
    return "en";
  }

  function resolveLocale(languagePref) {
    if (languagePref === "zh-Hans") return "zh-Hans";
    if (languagePref === "en") return "en";
    return detectBrowserLocale();
  }

  const STRINGS = {
    "zh-Hans": {
      title: "素链",
      sub: "自动清理链接",
      tabCurrent: "当前页面",
      tabPaste: "粘贴清理",
      quickPlaceholder: "粘贴分享链接、包含链接的文本，或多条链接…",
      quickPasteBtn: "粘贴剪贴板",
      quickClearBtn: "清空",
      quickSummaryHint: "点击参数可手动切换保留或删除",
      quickEmptyText: "粘贴任意分享链接、杂乱文本或合集链接，即可立即本地拆解与净化。",
      quickBatchTitle: (n) => `批量净化 (${n})`,
      quickCopyAllBtn: "复制全部纯净链接",
      quickBatchOpen: "打开",
      quickBatchCopy: "复制",
      quickBatchCopied: "已复制",
      quickBatchCleanBadge: "已纯净",
      pauseSite: "此网站暂停",
      resumeSite: "此网站恢复",
      generic: "通用规则",
      summaryDiff: "当前链接已保留与删除对比",
      summaryClean: "当前页面没有命中追踪参数",
      summaryPaused: "此网站已加入白名单，暂不清理",
      summaryDisabled: "素链保护已关闭",
      removedShort: (n) => `已删 ${n} 项`,
      keptShort: (n) => `保留 ${n} 项`,
      keptHeader: (n) => `已保留 (${n})`,
      removedHeader: (n) => `已删除 (${n})`,
      coreLabel: "主体地址",
      coreBadge: "核心地址 · 必留",
      unknownBadge: "未识别 · 安全保留",
      redirectBadge: "外链包装 · 已脱壳",
      pathBadge: "路径追踪 · 已移除",
      noneRemoved: "本页面链接干净，未检测到需移除的追踪参数。",
      copyBtn: "复制纯净链接",
      copiedBtn: "已复制纯净链接",
      openCleanBtn: "新标签打开",
      qrBtn: "干净二维码",
      hideQrBtn: "收起二维码",
      downloadQrBtn: "下载 PNG",
      copyCleanLabel: "复制页面链接时自动清理",
      languageLabel: "界面语言",
      langAuto: "自动",
      customRulesBtn: "自定义规则",
      toggleToRemoveHint: "点击移除此参数",
      toggleToKeepHint: "点击保留此参数",
      manualKeptBadge: "手动保留",
      manualRemovedBadge: "手动移除",
      stats: (links, params) => `本机累计净化 ${links} 条链接 · 拦截 ${params} 个参数`,
      nonWeb: "打开网页后即可查看保留与删除明细",
      kinds: {
        account: "账号标识",
        device: "设备指纹",
        session: "分享会话",
        source: "来源路径",
        ad: "广告推广",
        time: "时间戳",
        other: "追踪参数",
      },
    },
    "zh-Hant": {
      title: "素鏈",
      sub: "自動清理連結",
      tabCurrent: "目前頁面",
      tabPaste: "貼上清理",
      quickPlaceholder: "貼上分享連結、包含連結的文字，或多條連結…",
      quickPasteBtn: "貼上剪貼簿",
      quickClearBtn: "清空",
      quickSummaryHint: "點擊參數可手動切換保留或刪除",
      quickEmptyText: "貼上任意分享連結、雜亂文字或合集連結，即可立即本機拆解與淨化。",
      quickBatchTitle: (n) => `批次淨化 (${n})`,
      quickCopyAllBtn: "複製全部純淨連結",
      quickBatchOpen: "開啟",
      quickBatchCopy: "複製",
      quickBatchCopied: "已複製",
      quickBatchCleanBadge: "已純淨",
      pauseSite: "此網站暫停",
      resumeSite: "此網站恢復",
      generic: "通用規則",
      summaryDiff: "目前連結已保留與刪除對比",
      summaryClean: "目前頁面沒有命中追蹤參數",
      summaryPaused: "此網站已加入白名單，暫不清理",
      summaryDisabled: "素鏈保護已關閉",
      removedShort: (n) => `已刪 ${n} 項`,
      keptShort: (n) => `保留 ${n} 項`,
      keptHeader: (n) => `已保留 (${n})`,
      removedHeader: (n) => `已刪除 (${n})`,
      coreLabel: "主體位址",
      coreBadge: "核心位址 · 必留",
      unknownBadge: "未識別 · 安全保留",
      redirectBadge: "外鏈包裝 · 已脫殼",
      pathBadge: "路徑追蹤 · 已移除",
      noneRemoved: "本頁面連結乾淨，未偵測到需移除的追蹤參數。",
      copyBtn: "複製純淨連結",
      copiedBtn: "已複製純淨連結",
      openCleanBtn: "新分頁開啟",
      qrBtn: "乾淨二維碼",
      hideQrBtn: "收起二維碼",
      downloadQrBtn: "下載 PNG",
      copyCleanLabel: "複製頁面連結時自動清理",
      languageLabel: "介面語言",
      langAuto: "自動",
      customRulesBtn: "自訂規則",
      toggleToRemoveHint: "點擊移除此參數",
      toggleToKeepHint: "點擊保留此參數",
      manualKeptBadge: "手動保留",
      manualRemovedBadge: "手動移除",
      stats: (links, params) => `本機累計淨化 ${links} 條連結 · 攔截 ${params} 個參數`,
      nonWeb: "打開網頁後即可檢視保留與刪除明細",
      kinds: {
        account: "帳號標識",
        device: "裝置指紋",
        session: "分享會話",
        source: "來源路徑",
        ad: "廣告推廣",
        time: "時間戳",
        other: "追蹤參數",
      },
    },
    en: {
      title: "PuraLink",
      sub: "Auto Link Cleaner",
      tabCurrent: "This Tab",
      tabPaste: "Quick Clean",
      quickPlaceholder: "Paste a link, share text, or multiple links…",
      quickPasteBtn: "Paste Clipboard",
      quickClearBtn: "Clear",
      quickSummaryHint: "Tap any parameter to toggle keep or remove",
      quickEmptyText: "Paste any share link, messy message, or batch of links to strip trackers locally.",
      quickBatchTitle: (n) => `Batch (${n})`,
      quickCopyAllBtn: "Copy all clean links",
      quickBatchOpen: "Open",
      quickBatchCopy: "Copy",
      quickBatchCopied: "Copied",
      quickBatchCleanBadge: "Clean",
      pauseSite: "Pause site",
      resumeSite: "Resume site",
      generic: "General rules",
      summaryDiff: "Kept vs. removed on this page",
      summaryClean: "No tracking parameters detected",
      summaryPaused: "Site is allowlisted; cleaning paused",
      summaryDisabled: "PuraLink protection is off",
      removedShort: (n) => `${n} removed`,
      keptShort: (n) => `${n} kept`,
      keptHeader: (n) => `Kept (${n})`,
      removedHeader: (n) => `Removed (${n})`,
      coreLabel: "Core URL",
      coreBadge: "Essential",
      unknownBadge: "Unrecognized · kept",
      redirectBadge: "Redirect unwrapped",
      pathBadge: "Path tracker stripped",
      noneRemoved: "This URL is clean—no tracking parameters found.",
      copyBtn: "Copy clean link",
      copiedBtn: "Copied clean link",
      openCleanBtn: "Open clean tab",
      qrBtn: "Clean QR",
      hideQrBtn: "Hide QR",
      downloadQrBtn: "Download PNG",
      copyCleanLabel: "Auto-clean copied links",
      languageLabel: "Language",
      langAuto: "Auto",
      customRulesBtn: "Custom Rules",
      toggleToRemoveHint: "Click to remove parameter",
      toggleToKeepHint: "Click to keep parameter",
      manualKeptBadge: "Kept manually",
      manualRemovedBadge: "Removed manually",
      stats: (links, params) => `${links} links cleaned · ${params} params stripped locally`,
      nonWeb: "Open a web page to inspect kept vs. removed items",
      kinds: {
        account: "Account ID",
        device: "Device fingerprint",
        session: "Share session",
        source: "Referral path",
        ad: "Ad tracking",
        time: "Timestamp",
        other: "Tracking param",
      },
    },
  };

  function getActiveStrings() {
    const langPref = currentState && currentState.language ? currentState.language : "auto";
    return STRINGS[resolveLocale(langPref)];
  }

  const els = {
    brandTitle: document.getElementById("brandTitle"),
    brandSub: document.getElementById("brandSub"),
    tabCurrentBtn: document.getElementById("tabCurrentBtn"),
    tabPasteBtn: document.getElementById("tabPasteBtn"),
    currentPagePanel: document.getElementById("currentPagePanel"),
    pastePanel: document.getElementById("pastePanel"),
    quickInput: document.getElementById("quickInput"),
    quickPasteBtn: document.getElementById("quickPasteBtn"),
    quickClearBtn: document.getElementById("quickClearBtn"),
    quickSingleResult: document.getElementById("quickSingleResult"),
    quickHeroCount: document.getElementById("quickHeroCount"),
    quickPlatformPill: document.getElementById("quickPlatformPill"),
    quickSummaryLabel: document.getElementById("quickSummaryLabel"),
    quickRatioRemoved: document.getElementById("quickRatioRemoved"),
    quickRatioKept: document.getElementById("quickRatioKept"),
    quickRemovedShort: document.getElementById("quickRemovedShort"),
    quickKeptShort: document.getElementById("quickKeptShort"),
    quickCleanedOutput: document.getElementById("quickCleanedOutput"),
    quickKeptHeader: document.getElementById("quickKeptHeader"),
    quickKeptList: document.getElementById("quickKeptList"),
    quickRemovedHeader: document.getElementById("quickRemovedHeader"),
    quickRemovedList: document.getElementById("quickRemovedList"),
    quickCopyBtn: document.getElementById("quickCopyBtn"),
    quickOpenBtn: document.getElementById("quickOpenBtn"),
    quickQrBtn: document.getElementById("quickQrBtn"),
    quickQrPanel: document.getElementById("quickQrPanel"),
    quickQrCanvas: document.getElementById("quickQrCanvas"),
    quickQrUrlText: document.getElementById("quickQrUrlText"),
    quickDownloadQrBtn: document.getElementById("quickDownloadQrBtn"),
    quickBatchResult: document.getElementById("quickBatchResult"),
    quickBatchTitle: document.getElementById("quickBatchTitle"),
    quickCopyAllBtn: document.getElementById("quickCopyAllBtn"),
    quickBatchList: document.getElementById("quickBatchList"),
    quickEmptyHint: document.getElementById("quickEmptyHint"),
    quickEmptyText: document.getElementById("quickEmptyText"),
    enabledToggle: document.getElementById("enabledToggle"),
    siteBar: document.getElementById("siteBar"),
    siteDot: document.getElementById("siteDot"),
    siteHost: document.getElementById("siteHost"),
    allowlistBtn: document.getElementById("allowlistBtn"),
    heroCount: document.getElementById("heroCount"),
    platformPill: document.getElementById("platformPill"),
    summaryLabel: document.getElementById("summaryLabel"),
    ratioRemoved: document.getElementById("ratioRemoved"),
    ratioKept: document.getElementById("ratioKept"),
    removedShort: document.getElementById("removedShort"),
    keptShort: document.getElementById("keptShort"),
    keptHeader: document.getElementById("keptHeader"),
    keptList: document.getElementById("keptList"),
    removedHeader: document.getElementById("removedHeader"),
    removedList: document.getElementById("removedList"),
    copyCleanBtn: document.getElementById("copyCleanBtn"),
    openCleanBtn: document.getElementById("openCleanBtn"),
    toggleQrBtn: document.getElementById("toggleQrBtn"),
    qrPanel: document.getElementById("qrPanel"),
    qrCanvas: document.getElementById("qrCanvas"),
    qrUrlText: document.getElementById("qrUrlText"),
    downloadQrBtn: document.getElementById("downloadQrBtn"),
    copyCleanLabel: document.getElementById("copyCleanLabel"),
    cleanOnCopyToggle: document.getElementById("cleanOnCopyToggle"),
    languageLabel: document.getElementById("languageLabel"),
    languageSegment: document.getElementById("languageSegment"),
    langAutoBtn: document.getElementById("langAutoBtn"),
    langButtons: Array.from(document.querySelectorAll(".lang-btn")),
    statsLine: document.getElementById("statsLine"),
    openOptionsBtn: document.getElementById("openOptionsBtn"),
  };

  let currentState = null;
  let baseInspection = null;
  let removedNamesOverride = null;
  let qrOpen = false;
  let popupMode = "current";
  let quickBaseInspection = null;
  let quickRemovedOverride = null;
  let quickLastRawUrl = "";
  let quickQrOpen = false;
  let quickBatchLinks = [];
  const qrLib = globalThis.CleanLinkQR;

  function extractHttpURLs(text) {
    const matches = String(text || "").match(/https?:\/\/[^\s"'<>\]\)）}」』\u3000]+/gi) || [];
    const seen = new Set();
    const out = [];
    for (let raw of matches) {
      raw = raw.replace(/[.,;:!?"'\]}）>」』、，。；！？]+$/, "");
      if (!raw || seen.has(raw)) continue;
      try {
        const u = new URL(raw);
        if ((u.protocol === "http:" || u.protocol === "https:") && u.hostname) {
          seen.add(raw);
          out.push(raw);
        }
      } catch {
        // ignore invalid url token
      }
    }
    return out;
  }

  function switchPopupMode(mode) {
    popupMode = mode === "paste" ? "paste" : "current";
    if (els.tabCurrentBtn) els.tabCurrentBtn.classList.toggle("active", popupMode === "current");
    if (els.tabPasteBtn) els.tabPasteBtn.classList.toggle("active", popupMode === "paste");
    if (els.currentPagePanel) els.currentPagePanel.hidden = popupMode !== "current";
    if (els.pastePanel) els.pastePanel.hidden = popupMode !== "paste";
    if (popupMode === "paste" && els.quickInput) {
      els.quickInput.focus();
      renderQuickPanel();
    }
  }

  function isHttpURL(url) {
    return typeof url === "string" && /^https?:\/\//i.test(url);
  }

  function activeCleanedURL() {
    if (!currentState || !currentState.inspection) return "";
    return currentState.inspection.cleaned || currentState.tabUrl || "";
  }

  function renderQRSection(T) {
    if (!els.qrPanel || !els.toggleQrBtn) return;
    const url = activeCleanedURL();
    const canShow = Boolean(currentState && currentState.inspection && isHttpURL(url));
    if (!canShow) {
      qrOpen = false;
    }
    els.toggleQrBtn.textContent = qrOpen ? T.hideQrBtn : T.qrBtn;
    if (els.downloadQrBtn) els.downloadQrBtn.textContent = T.downloadQrBtn;

    if (!qrOpen || !canShow) {
      els.qrPanel.hidden = true;
      return;
    }
    els.qrPanel.hidden = false;
    if (els.qrUrlText) els.qrUrlText.textContent = url;
    if (qrLib && typeof qrLib.drawToCanvas === "function" && els.qrCanvas) {
      qrLib.drawToCanvas(els.qrCanvas, url, { size: 176, quietZone: 3 });
    }
  }

  function makeRow({ name, badge, value, isRemoved, interactive = false, hint = "", onToggle = null }) {
    const row = document.createElement("div");
    row.className = "param-row" + (interactive ? " interactive" : "");
    if (interactive && typeof onToggle === "function") {
      row.setAttribute("role", "button");
      row.tabIndex = 0;
      if (hint) row.title = hint;
      row.addEventListener("click", onToggle);
      row.addEventListener("keydown", (e) => {
        if (e.key === "Enter" || e.key === " ") {
          e.preventDefault();
          onToggle();
        }
      });
    }

    const dot = document.createElement("span");
    dot.className = "param-dot " + (isRemoved ? "removed" : "kept");

    const body = document.createElement("div");
    body.className = "param-body";

    const head = document.createElement("div");
    head.className = "param-head";

    const key = document.createElement("span");
    key.className = "param-key" + (isRemoved ? " strike" : "");
    key.textContent = name;

    const chip = document.createElement("span");
    chip.className = "param-chip " + (isRemoved ? "removed" : "kept");
    chip.textContent = badge;

    head.appendChild(key);
    head.appendChild(chip);
    body.appendChild(head);

    if (value) {
      const val = document.createElement("div");
      val.className = "param-val";
      val.textContent = value;
      body.appendChild(val);
    }

    row.appendChild(dot);
    row.appendChild(body);
    return row;
  }

  function applyInteractiveOverride(insp, removedSet) {
    if (!insp) return null;
    const allItems = [...(insp.kept || []), ...(insp.removed || [])];
    allItems.sort((a, b) => {
      const oa = typeof a.order === "number" ? a.order : 0;
      const ob = typeof b.order === "number" ? b.order : 0;
      return oa - ob;
    });
    const kept = [];
    const removed = [];
    for (const item of allItems) {
      if (removedSet.has(item.name)) {
        removed.push(item);
      } else {
        kept.push(item);
      }
    }
    const cleaned =
      cleaner && typeof cleaner.rebuildCleanedURL === "function"
        ? cleaner.rebuildCleanedURL(insp, removedSet)
        : insp.cleaned;
    return {
      ...insp,
      kept,
      removed,
      cleaned,
    };
  }

  function toggleParamName(name) {
    if (!currentState || !baseInspection || !removedNamesOverride) return;
    if (removedNamesOverride.has(name)) {
      removedNamesOverride.delete(name);
    } else {
      removedNamesOverride.add(name);
    }
    const updatedInspection = applyInteractiveOverride(baseInspection, removedNamesOverride);
    render({ ...currentState, inspection: updatedInspection }, { preserveOverride: true });
  }

  function render(state, options = {}) {
    currentState = state;
    if (!options.preserveOverride) {
      baseInspection = state && state.inspection ? state.inspection : null;
      removedNamesOverride = baseInspection
        ? new Set((baseInspection.removed || []).map((item) => item.name))
        : null;
    }

    if (
      state &&
      Array.isArray(state.effectiveCustomRules) &&
      cleaner &&
      typeof cleaner.setCustomRules === "function"
    ) {
      cleaner.setCustomRules(state.effectiveCustomRules);
    }

    const langPref = state.language || "auto";
    const activeLocale = resolveLocale(langPref);
    const T = STRINGS[activeLocale];
    document.documentElement.lang = activeLocale;

    els.brandTitle.textContent = T.title;
    els.brandSub.textContent = T.sub;
    if (els.tabCurrentBtn) els.tabCurrentBtn.textContent = T.tabCurrent;
    if (els.tabPasteBtn) els.tabPasteBtn.textContent = T.tabPaste;
    if (els.quickInput) els.quickInput.placeholder = T.quickPlaceholder;
    if (els.quickPasteBtn) els.quickPasteBtn.textContent = T.quickPasteBtn;
    if (els.quickClearBtn) els.quickClearBtn.textContent = T.quickClearBtn;
    if (els.quickEmptyText) els.quickEmptyText.textContent = T.quickEmptyText;
    els.copyCleanLabel.textContent = T.copyCleanLabel;
    if (els.openOptionsBtn) els.openOptionsBtn.textContent = T.customRulesBtn;
    if (els.languageLabel) els.languageLabel.textContent = T.languageLabel;
    if (els.langAutoBtn) els.langAutoBtn.textContent = T.langAuto;
    for (const btn of els.langButtons) {
      btn.classList.toggle("active", btn.dataset.lang === langPref);
    }
    els.enabledToggle.checked = state.enabled;
    els.cleanOnCopyToggle.checked = state.cleanOnCopy;

    const stats = state.stats || { totalCleanedLinks: 0, totalRemovedParams: 0 };
    els.statsLine.textContent = T.stats(stats.totalCleanedLinks || 0, stats.totalRemovedParams || 0);

    if (state.currentHost) {
      els.siteBar.hidden = false;
      els.siteHost.textContent = state.currentHost;
      els.siteDot.className = "dot" + (state.allowlisted || !state.enabled ? " paused" : "");
      els.allowlistBtn.textContent = state.allowlisted ? T.resumeSite : T.pauseSite;
      els.allowlistBtn.className = "pill-btn" + (state.allowlisted ? " active" : "");
    } else {
      els.siteBar.hidden = true;
    }

    const insp = state.inspection;
    els.keptList.textContent = "";
    els.removedList.textContent = "";

    if (!insp) {
      els.heroCount.textContent = "—";
      els.heroCount.className = "hero-num clean";
      els.platformPill.textContent = T.generic;
      els.summaryLabel.textContent = T.nonWeb;
      els.ratioRemoved.style.width = "0%";
      els.ratioKept.style.width = "100%";
      els.removedShort.textContent = T.removedShort(0);
      els.keptShort.textContent = T.keptShort(0);
      els.keptHeader.textContent = T.keptHeader(0);
      els.removedHeader.textContent = T.removedHeader(0);
      els.copyCleanBtn.disabled = true;
      els.copyCleanBtn.textContent = T.copyBtn;
      if (els.openCleanBtn) {
        els.openCleanBtn.disabled = true;
        els.openCleanBtn.textContent = T.openCleanBtn;
      }
      if (els.toggleQrBtn) {
        els.toggleQrBtn.disabled = true;
      }
      renderQRSection(T);
      return;
    }

    const removedItems = insp.removed || [];
    const keptItems = insp.kept || [];
    const structuralRemoved =
      (insp.unwrappedFrom ? 1 : 0) + (insp.strippedPathSegment ? 1 : 0);
    const removedTotal = removedItems.length + structuralRemoved;
    const keptTotal = 1 + keptItems.length;

    const localizedPlatform = insp.platformName
      ? (cleaner ? cleaner.platformDisplayName(insp.platformName, activeLocale) : insp.platformName)
      : null;
    els.platformPill.textContent = localizedPlatform || T.generic;
    els.heroCount.textContent = String(removedTotal);
    els.heroCount.className = "hero-num" + (removedTotal === 0 ? " clean" : "");

    if (!state.enabled) {
      els.summaryLabel.textContent = T.summaryDisabled;
    } else if (state.allowlisted) {
      els.summaryLabel.textContent = T.summaryPaused;
    } else if (removedTotal > 0) {
      els.summaryLabel.textContent = T.summaryDiff;
    } else {
      els.summaryLabel.textContent = T.summaryClean;
    }

    const total = Math.max(1, removedTotal + keptTotal);
    const removedPct = removedTotal > 0 ? Math.max(8, Math.round((removedTotal / total) * 100)) : 0;
    const keptPct = 100 - removedPct;
    els.ratioRemoved.style.width = removedPct + "%";
    els.ratioKept.style.width = keptPct + "%";

    els.removedShort.textContent = T.removedShort(removedTotal);
    els.keptShort.textContent = T.keptShort(keptTotal);
    els.keptHeader.textContent = T.keptHeader(keptTotal);
    els.removedHeader.textContent = T.removedHeader(removedTotal);

    const localizeBadge = (item, fallback) => {
      const title = cleaner
        ? cleaner.localizeTitle(item, activeLocale)
        : (activeLocale === "en" ? item.titleEn || item.title : item.title);
      return title || fallback;
    };

    const localizeValue = (item) => {
      if (cleaner && typeof cleaner.displayValue === "function") {
        return cleaner.displayValue(item.name, item.value, item.kind, activeLocale);
      }
      return item.displayValue;
    };

    // Kept rows: Core URL + kept params
    els.keptList.appendChild(
      makeRow({
        name: T.coreLabel,
        badge: T.coreBadge,
        value: insp.coreDisplayAddress || insp.host,
        isRemoved: false,
      })
    );
    for (const item of keptItems) {
      const wasOriginallyRemoved = item.category === "tracking";
      els.keptList.appendChild(
        makeRow({
          name: item.name,
          badge: wasOriginallyRemoved ? T.manualKeptBadge : localizeBadge(item, T.unknownBadge),
          value: localizeValue(item),
          isRemoved: false,
          interactive: true,
          hint: T.toggleToRemoveHint,
          onToggle: () => toggleParamName(item.name),
        })
      );
    }

    // Removed rows: redirect wrapper + path segment + removed params
    if (removedTotal === 0) {
      const note = document.createElement("div");
      note.className = "empty-note";
      note.textContent = T.noneRemoved;
      els.removedList.appendChild(note);
    } else {
      if (insp.unwrappedFrom) {
        els.removedList.appendChild(
          makeRow({
            name: insp.unwrappedFrom.wrapperHost,
            badge: T.redirectBadge,
            value: `?${insp.unwrappedFrom.paramName}=...`,
            isRemoved: true,
          })
        );
      }
      if (insp.strippedPathSegment) {
        const seg = insp.strippedPathSegment;
        const segTitle = activeLocale === "en" ? (seg.titleEn || seg.title) : seg.title;
        els.removedList.appendChild(
          makeRow({
            name: seg.raw,
            badge: T.pathBadge,
            value: segTitle,
            isRemoved: true,
          })
        );
      }
      for (const item of removedItems) {
        const wasOriginallyKept = item.category !== "tracking";
        const kindLabel = (item.kind && T.kinds && T.kinds[item.kind]) || T.kinds.other;
        els.removedList.appendChild(
          makeRow({
            name: item.name,
            badge: wasOriginallyKept ? T.manualRemovedBadge : localizeBadge(item, kindLabel),
            value: localizeValue(item),
            isRemoved: true,
            interactive: true,
            hint: T.toggleToKeepHint,
            onToggle: () => toggleParamName(item.name),
          })
        );
      }
    }

    els.copyCleanBtn.disabled = false;
    els.copyCleanBtn.textContent = T.copyBtn;
    const cleanedUrl = activeCleanedURL();
    const openable = isHttpURL(cleanedUrl);
    if (els.openCleanBtn) {
      els.openCleanBtn.disabled = !openable;
      els.openCleanBtn.textContent = T.openCleanBtn;
    }
    if (els.toggleQrBtn) {
      els.toggleQrBtn.disabled = !(openable && qrLib);
    }
    renderQRSection(T);
    renderQuickPanel();
  }

  function renderQuickQRSection(T, url) {
    if (!els.quickQrPanel || !els.quickQrBtn) return;
    const valid = isHttpURL(url);
    if (!valid) quickQrOpen = false;
    els.quickQrBtn.textContent = quickQrOpen ? T.hideQrBtn : T.qrBtn;
    if (els.quickDownloadQrBtn) els.quickDownloadQrBtn.textContent = T.downloadQrBtn;

    if (!quickQrOpen || !valid) {
      els.quickQrPanel.hidden = true;
      return;
    }
    els.quickQrPanel.hidden = false;
    if (els.quickQrUrlText) els.quickQrUrlText.textContent = url;
    if (qrLib && typeof qrLib.drawToCanvas === "function" && els.quickQrCanvas) {
      qrLib.drawToCanvas(els.quickQrCanvas, url, { size: 176, quietZone: 3 });
    }
  }

  function renderQuickPanel(options = {}) {
    if (!els.quickInput || !els.quickSingleResult || !els.quickBatchResult || !els.quickEmptyHint) return;
    const langPref = currentState && currentState.language ? currentState.language : "auto";
    const activeLocale = resolveLocale(langPref);
    const T = STRINGS[activeLocale];
    const raw = els.quickInput.value.trim();
    const urls = extractHttpURLs(raw);

    if (urls.length >= 2 && cleaner) {
      const items = urls.map((u) => cleaner.inspectURL(u)).filter(Boolean);
      if (items.length >= 2) {
        quickBaseInspection = null;
        quickRemovedOverride = null;
        quickLastRawUrl = "";
        quickQrOpen = false;
        quickBatchLinks = items.map((i) => i.cleaned);
        els.quickSingleResult.hidden = true;
        els.quickEmptyHint.hidden = true;
        els.quickBatchResult.hidden = false;
        els.quickBatchTitle.textContent = T.quickBatchTitle(items.length);
        els.quickCopyAllBtn.textContent = T.quickCopyAllBtn;
        els.quickBatchList.textContent = "";

        for (const item of items) {
          const card = document.createElement("div");
          card.className = "quick-batch-item";

          const head = document.createElement("div");
          head.className = "quick-batch-head";

          const plat = document.createElement("span");
          plat.className = "platform-pill";
          const platName = item.platformName ? cleaner.platformDisplayName(item.platformName, activeLocale) : null;
          plat.textContent = platName || T.generic;

          const rmTotal =
            (item.removed ? item.removed.length : 0) +
            (item.unwrappedFrom ? 1 : 0) +
            (item.strippedPathSegment ? 1 : 0);
          const badge = document.createElement("span");
          badge.className = "group-badge " + (rmTotal > 0 ? "removed-badge" : "kept-badge");
          badge.textContent = rmTotal > 0 ? T.removedShort(rmTotal) : T.quickBatchCleanBadge;

          head.appendChild(plat);
          head.appendChild(badge);

          const urlEl = document.createElement("div");
          urlEl.className = "quick-batch-url";
          urlEl.textContent = item.cleaned;

          const actions = document.createElement("div");
          actions.className = "quick-batch-actions";

          const cBtn = document.createElement("button");
          cBtn.className = "pill-btn";
          cBtn.type = "button";
          cBtn.textContent = T.quickBatchCopy;
          cBtn.addEventListener("click", async () => {
            try {
              await navigator.clipboard.writeText(item.cleaned);
              cBtn.textContent = getActiveStrings().quickBatchCopied;
              setTimeout(() => {
                cBtn.textContent = getActiveStrings().quickBatchCopy;
              }, 1400);
            } catch {
              // ignore
            }
          });

          const oBtn = document.createElement("button");
          oBtn.className = "pill-btn";
          oBtn.type = "button";
          oBtn.textContent = T.quickBatchOpen;
          oBtn.addEventListener("click", () => {
            if (isHttpURL(item.cleaned) && api && api.tabs && typeof api.tabs.create === "function") {
              api.tabs.create({ url: item.cleaned });
            }
          });

          actions.appendChild(cBtn);
          actions.appendChild(oBtn);

          card.appendChild(head);
          card.appendChild(urlEl);
          card.appendChild(actions);
          els.quickBatchList.appendChild(card);
        }
        return;
      }
    }

    quickBatchLinks = [];
    els.quickBatchResult.hidden = true;

    const targetUrl = urls.length === 1 ? urls[0] : raw;
    if (!options.preserveOverride || targetUrl !== quickLastRawUrl) {
      quickLastRawUrl = targetUrl;
      quickBaseInspection = cleaner && targetUrl ? cleaner.inspectURL(targetUrl) : null;
      quickRemovedOverride = quickBaseInspection
        ? new Set((quickBaseInspection.removed || []).map((i) => i.name))
        : null;
    }

    const insp =
      quickBaseInspection && quickRemovedOverride
        ? applyInteractiveOverride(quickBaseInspection, quickRemovedOverride)
        : quickBaseInspection;

    if (!insp) {
      els.quickSingleResult.hidden = true;
      els.quickEmptyHint.hidden = false;
      renderQuickQRSection(T, "");
      return;
    }

    els.quickSingleResult.hidden = false;
    els.quickEmptyHint.hidden = true;

    const removedItems = insp.removed || [];
    const keptItems = insp.kept || [];
    const structuralRemoved =
      (insp.unwrappedFrom ? 1 : 0) + (insp.strippedPathSegment ? 1 : 0);
    const removedTotal = removedItems.length + structuralRemoved;
    const keptTotal = 1 + keptItems.length;

    const localizedPlatform = insp.platformName
      ? cleaner.platformDisplayName(insp.platformName, activeLocale)
      : null;
    els.quickPlatformPill.textContent = localizedPlatform || T.generic;
    els.quickHeroCount.textContent = String(removedTotal);
    els.quickHeroCount.className = "hero-num" + (removedTotal === 0 ? " clean" : "");
    els.quickSummaryLabel.textContent = T.quickSummaryHint;

    const total = Math.max(1, removedTotal + keptTotal);
    const removedPct = removedTotal > 0 ? Math.max(8, Math.round((removedTotal / total) * 100)) : 0;
    els.quickRatioRemoved.style.width = removedPct + "%";
    els.quickRatioKept.style.width = 100 - removedPct + "%";

    els.quickRemovedShort.textContent = T.removedShort(removedTotal);
    els.quickKeptShort.textContent = T.keptShort(keptTotal);
    els.quickKeptHeader.textContent = T.keptHeader(keptTotal);
    els.quickRemovedHeader.textContent = T.removedHeader(removedTotal);
    els.quickCleanedOutput.textContent = insp.cleaned;

    const localizeBadge = (item, fallback) => {
      const title = cleaner
        ? cleaner.localizeTitle(item, activeLocale)
        : activeLocale === "en"
          ? item.titleEn || item.title
          : item.title;
      return title || fallback;
    };

    const localizeValue = (item) =>
      cleaner && typeof cleaner.displayValue === "function"
        ? cleaner.displayValue(item.name, item.value, item.kind, activeLocale)
        : item.displayValue;

    const toggleQuickParam = (paramName) => {
      if (!quickRemovedOverride) return;
      if (quickRemovedOverride.has(paramName)) {
        quickRemovedOverride.delete(paramName);
      } else {
        quickRemovedOverride.add(paramName);
      }
      renderQuickPanel({ preserveOverride: true });
    };

    els.quickKeptList.textContent = "";
    els.quickRemovedList.textContent = "";

    els.quickKeptList.appendChild(
      makeRow({
        name: T.coreLabel,
        badge: T.coreBadge,
        value: insp.coreDisplayAddress || insp.host,
        isRemoved: false,
      })
    );
    for (const item of keptItems) {
      const wasOriginallyRemoved = item.category === "tracking";
      els.quickKeptList.appendChild(
        makeRow({
          name: item.name,
          badge: wasOriginallyRemoved ? T.manualKeptBadge : localizeBadge(item, T.unknownBadge),
          value: localizeValue(item),
          isRemoved: false,
          interactive: true,
          hint: T.toggleToRemoveHint,
          onToggle: () => toggleQuickParam(item.name),
        })
      );
    }

    if (removedTotal === 0) {
      const note = document.createElement("div");
      note.className = "empty-note";
      note.textContent = T.noneRemoved;
      els.quickRemovedList.appendChild(note);
    } else {
      if (insp.unwrappedFrom) {
        els.quickRemovedList.appendChild(
          makeRow({
            name: insp.unwrappedFrom.wrapperHost,
            badge: T.redirectBadge,
            value: `?${insp.unwrappedFrom.paramName}=...`,
            isRemoved: true,
          })
        );
      }
      if (insp.strippedPathSegment) {
        const seg = insp.strippedPathSegment;
        els.quickRemovedList.appendChild(
          makeRow({
            name: seg.raw,
            badge: T.pathBadge,
            value: activeLocale === "en" ? seg.titleEn || seg.title : seg.title,
            isRemoved: true,
          })
        );
      }
      for (const item of removedItems) {
        const wasOriginallyKept = item.category !== "tracking";
        const kindLabel = (item.kind && T.kinds && T.kinds[item.kind]) || T.kinds.other;
        els.quickRemovedList.appendChild(
          makeRow({
            name: item.name,
            badge: wasOriginallyKept ? T.manualRemovedBadge : localizeBadge(item, kindLabel),
            value: localizeValue(item),
            isRemoved: true,
            interactive: true,
            hint: T.toggleToKeepHint,
            onToggle: () => toggleQuickParam(item.name),
          })
        );
      }
    }

    els.quickCopyBtn.textContent = T.copyBtn;
    els.quickOpenBtn.textContent = T.openCleanBtn;
    els.quickOpenBtn.disabled = !isHttpURL(insp.cleaned);
    els.quickQrBtn.disabled = !(isHttpURL(insp.cleaned) && qrLib);
    renderQuickQRSection(T, insp.cleaned);
  }

  function sendMessage(payload) {
    if (!api || !api.runtime || typeof api.runtime.sendMessage !== "function") {
      return Promise.resolve(null);
    }
    if (typeof globalThis.browser !== "undefined" && api === globalThis.browser) {
      return api.runtime.sendMessage(payload);
    }
    return new Promise((resolve, reject) => {
      try {
        let settled = false;
        const finish = (response) => {
          if (settled) return;
          settled = true;
          resolve(response);
        };
        const maybePromise = api.runtime.sendMessage(payload, (response) => {
          const err = api.runtime && api.runtime.lastError;
          if (err) {
            if (!settled) {
              settled = true;
              reject(new Error(err.message));
            }
            return;
          }
          finish(response);
        });
        if (maybePromise && typeof maybePromise.then === "function") {
          maybePromise.then(finish, (err) => {
            if (!settled) {
              settled = true;
              reject(err);
            }
          });
        }
      } catch (err) {
        reject(err);
      }
    });
  }

  async function refresh() {
    try {
      const state = await sendMessage({ type: "getPopupState" });
      if (state) render(state);
    } catch {
      // ignore runtime unavailability
    }
  }

  els.enabledToggle.addEventListener("change", async () => {
    if (!api) return;
    try {
      await sendMessage({ type: "setEnabled", enabled: els.enabledToggle.checked });
      await refresh();
    } catch {
      // ignore
    }
  });

  els.cleanOnCopyToggle.addEventListener("change", async () => {
    if (!api) return;
    try {
      await sendMessage({
        type: "setCleanOnCopy",
        cleanOnCopy: els.cleanOnCopyToggle.checked,
      });
    } catch {
      // ignore
    }
  });

  els.allowlistBtn.addEventListener("click", async () => {
    if (!api || !currentState || !currentState.currentHost) return;
    try {
      await sendMessage({
        type: "toggleAllowlist",
        host: currentState.currentHost,
      });
      await refresh();
    } catch {
      // ignore
    }
  });

  for (const btn of els.langButtons) {
    btn.addEventListener("click", async () => {
      const language = btn.dataset.lang || "auto";
      if (currentState) {
        render({ ...currentState, language }, { preserveOverride: true });
      }
      if (!api) return;
      try {
        await sendMessage({ type: "setLanguage", language });
      } catch {
        // ignore
      }
    });
  }

  if (els.openOptionsBtn) {
    els.openOptionsBtn.addEventListener("click", () => {
      if (!api || !api.runtime) return;
      if (typeof api.runtime.openOptionsPage === "function") {
        api.runtime.openOptionsPage();
      } else if (api.tabs && typeof api.tabs.create === "function" && typeof api.runtime.getURL === "function") {
        api.tabs.create({ url: api.runtime.getURL("options.html") });
      }
    });
  }

  els.copyCleanBtn.addEventListener("click", async () => {
    if (!currentState || !currentState.inspection) return;
    const text = currentState.inspection.cleaned || currentState.tabUrl;
    if (!text) return;
    try {
      await navigator.clipboard.writeText(text);
      els.copyCleanBtn.textContent = getActiveStrings().copiedBtn;
      setTimeout(() => {
        els.copyCleanBtn.textContent = getActiveStrings().copyBtn;
      }, 1400);
    } catch {
      // ignore clipboard restriction
    }
  });

  if (els.openCleanBtn) {
    els.openCleanBtn.addEventListener("click", async () => {
      const url = activeCleanedURL();
      if (!isHttpURL(url) || !api || !api.tabs || typeof api.tabs.create !== "function") return;
      try {
        await api.tabs.create({ url });
      } catch {
        // ignore tab open restriction
      }
    });
  }

  if (els.toggleQrBtn) {
    els.toggleQrBtn.addEventListener("click", () => {
      if (!currentState || !currentState.inspection) return;
      qrOpen = !qrOpen;
      renderQRSection(getActiveStrings());
    });
  }

  if (els.downloadQrBtn) {
    els.downloadQrBtn.addEventListener("click", () => {
      if (!els.qrCanvas || typeof els.qrCanvas.toDataURL !== "function") return;
      const link = document.createElement("a");
      link.download = "clean-link-qr.png";
      link.href = els.qrCanvas.toDataURL("image/png");
      document.body.appendChild(link);
      link.click();
      link.remove();
    });
  }

  if (els.tabCurrentBtn) {
    els.tabCurrentBtn.addEventListener("click", () => switchPopupMode("current"));
  }
  if (els.tabPasteBtn) {
    els.tabPasteBtn.addEventListener("click", () => switchPopupMode("paste"));
  }
  if (els.quickInput) {
    els.quickInput.addEventListener("input", () => renderQuickPanel());
  }
  if (els.quickPasteBtn) {
    els.quickPasteBtn.addEventListener("click", async () => {
      if (!navigator.clipboard || typeof navigator.clipboard.readText !== "function") return;
      try {
        const text = await navigator.clipboard.readText();
        if (text && els.quickInput) {
          els.quickInput.value = text;
          renderQuickPanel();
        }
      } catch {
        // ignore clipboard read permission error
      }
    });
  }
  if (els.quickClearBtn) {
    els.quickClearBtn.addEventListener("click", () => {
      if (els.quickInput) els.quickInput.value = "";
      quickQrOpen = false;
      renderQuickPanel();
    });
  }
  if (els.quickCopyBtn) {
    els.quickCopyBtn.addEventListener("click", async () => {
      const text = els.quickCleanedOutput ? els.quickCleanedOutput.textContent : "";
      if (!text) return;
      try {
        await navigator.clipboard.writeText(text);
        els.quickCopyBtn.textContent = getActiveStrings().copiedBtn;
        setTimeout(() => {
          els.quickCopyBtn.textContent = getActiveStrings().copyBtn;
        }, 1400);
      } catch {
        // ignore
      }
    });
  }
  if (els.quickOpenBtn) {
    els.quickOpenBtn.addEventListener("click", async () => {
      const url = els.quickCleanedOutput ? els.quickCleanedOutput.textContent : "";
      if (!isHttpURL(url) || !api || !api.tabs || typeof api.tabs.create !== "function") return;
      try {
        await api.tabs.create({ url });
      } catch {
        // ignore
      }
    });
  }
  if (els.quickQrBtn) {
    els.quickQrBtn.addEventListener("click", () => {
      quickQrOpen = !quickQrOpen;
      const url = els.quickCleanedOutput ? els.quickCleanedOutput.textContent : "";
      renderQuickQRSection(getActiveStrings(), url);
    });
  }
  if (els.quickDownloadQrBtn) {
    els.quickDownloadQrBtn.addEventListener("click", () => {
      if (!els.quickQrCanvas || typeof els.quickQrCanvas.toDataURL !== "function") return;
      const link = document.createElement("a");
      link.download = "puralink-qr.png";
      link.href = els.quickQrCanvas.toDataURL("image/png");
      document.body.appendChild(link);
      link.click();
      link.remove();
    });
  }
  if (els.quickCopyAllBtn) {
    els.quickCopyAllBtn.addEventListener("click", async () => {
      if (!quickBatchLinks.length) return;
      try {
        await navigator.clipboard.writeText(quickBatchLinks.join("\n"));
        els.quickCopyAllBtn.textContent = getActiveStrings().copiedBtn;
        setTimeout(() => {
          els.quickCopyAllBtn.textContent = getActiveStrings().quickCopyAllBtn;
        }, 1400);
      } catch {
        // ignore
      }
    });
  }

  // Expose preview hook for standalone verification outside Safari runtime.
  globalThis.__cleanLinkRenderPreview = render;

  refresh();
})();
