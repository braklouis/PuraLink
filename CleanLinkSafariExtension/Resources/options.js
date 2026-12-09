(function () {
  "use strict";

  const api = globalThis.browser ?? globalThis.chrome;
  const cleaner = globalThis.CleanLinkCleaner;
  const engine = globalThis.CleanLinkEngine;

  const SAMPLE_RULES = [
    { id: "sample-1", domain: "bilibili.com", pattern: "share_", matchMode: "prefix", action: "remove", enabled: true, note: "" },
    { id: "sample-2", domain: "", pattern: "utm_custom", matchMode: "exact", action: "remove", enabled: true, note: "" },
    { id: "sample-3", domain: "xiaohongshu.com", pattern: "xsec_token", matchMode: "exact", action: "keep", enabled: true, note: "" },
  ];

  const SAMPLE_TEST_URL =
    "https://www.bilibili.com/video/BV1xx411c7mD?p=1&share_source=QQ&utm_custom=promo&mid=12345";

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
      docTitle: "素链 · 自定义规则",
      pageTitle: "素链 · 自定义规则",
      pageSub: "自定义规则优先于内置规则执行，100% 本地存储",
      langAuto: "自动",
      modeList: "列表模式",
      modeScript: "DSL 脚本模式",
      ruleCount: (n) => `${n} 条规则`,
      loadSamples: "载入示例",
      domainLabel: "域名（可选，留空为全局）",
      domainPlaceholder: "bilibili.com",
      patternLabel: "参数名 / 模式",
      patternPlaceholder: "share_",
      matchModeLabel: "匹配方式",
      optExact: "精确匹配",
      optPrefix: "前缀匹配",
      optRegex: "正则表达式",
      actionLabel: "动作",
      optRemove: "移除参数",
      optKeep: "强制保留 (+keep)",
      noteLabel: "备注（可选）",
      notePlaceholder: "说明",
      addRuleBtn: "添加规则",
      emptyRules: "暂无自定义规则，可在上方添加或切换至 DSL 脚本模式。",
      nativeTitle: "来自客户端同步规则（只读）",
      globalDomain: "全局",
      actionRemoveBadge: "移除",
      actionKeepBadge: "保留",
      deleteBtn: "删除",
      dslHint: "语法：# 注释 · !禁用 · +保留 · 域名: 参数 · 前缀* · /正则/",
      applyDslBtn: "应用脚本规则",
      dslApplied: (n) => `已应用 ${n} 条规则`,
      errEmptyPattern: "请输入参数名或匹配模式",
      errInvalidRegex: "正则表达式语法无效",
      errLinePrefix: (line, msg) => `第 ${line} 行：${msg}`,
      testerTitle: "实时链接测试",
      testerSub: "粘贴任意链接，实时预览自定义规则与内置规则合并后的效果",
      fillSampleUrl: "填入示例链接",
      cleanedLabel: "净化结果",
      generic: "通用规则",
      copyBtn: "复制",
      copiedBtn: "已复制",
      openBtn: "浏览器打开",
      qrBtn: "二维码",
      hideQrBtn: "收起二维码",
      downloadQrBtn: "下载 PNG",
      batchTitle: (n) => `批量净化（${n} 条链接）`,
      copyAllBatch: "复制全部纯净链接",
      batchRemoved: (n) => `已删 ${n} 项`,
      batchClean: "已纯净",
      keptHeader: (n) => `已保留 (${n})`,
      removedHeader: (n) => `已删除 (${n})`,
      coreLabel: "主体地址",
      coreBadge: "核心地址 · 必留",
      unknownBadge: "未识别 · 安全保留",
      redirectBadge: "外链包装 · 已脱壳",
      pathBadge: "路径追踪 · 已移除",
      noneRemoved: "未检测到需要移除的参数。",
      testerEmpty: "输入有效 http/https 链接即可查看保留与删除明细。",
      modes: { exact: "精确", prefix: "前缀", regex: "正则" },
    },
    "zh-Hant": {
      docTitle: "素鏈 · 自訂規則",
      pageTitle: "素鏈 · 自訂規則",
      pageSub: "自訂規則優先於內建規則執行，100% 本機儲存",
      langAuto: "自動",
      modeList: "列表模式",
      modeScript: "DSL 腳本模式",
      ruleCount: (n) => `${n} 條規則`,
      loadSamples: "載入範例",
      domainLabel: "網域（可選，留空為全域）",
      domainPlaceholder: "bilibili.com",
      patternLabel: "參數名 / 模式",
      patternPlaceholder: "share_",
      matchModeLabel: "比對方式",
      optExact: "精確比對",
      optPrefix: "前綴比對",
      optRegex: "正規表示式",
      actionLabel: "動作",
      optRemove: "移除參數",
      optKeep: "強制保留 (+keep)",
      noteLabel: "備註（可選）",
      notePlaceholder: "說明",
      addRuleBtn: "新增規則",
      emptyRules: "尚無自訂規則，可在上方新增或切換至 DSL 腳本模式。",
      nativeTitle: "來自用戶端同步規則（唯讀）",
      globalDomain: "全域",
      actionRemoveBadge: "移除",
      actionKeepBadge: "保留",
      deleteBtn: "刪除",
      dslHint: "語法：# 註解 · !停用 · +保留 · 網域: 參數 · 前綴* · /正則/",
      applyDslBtn: "套用腳本規則",
      dslApplied: (n) => `已套用 ${n} 條規則`,
      errEmptyPattern: "請輸入參數名或比對模式",
      errInvalidRegex: "正規表示式語法無效",
      errLinePrefix: (line, msg) => `第 ${line} 行：${msg}`,
      testerTitle: "即時連結測試",
      testerSub: "貼上任意連結，即時預覽自訂規則與內建規則合併後的效果",
      fillSampleUrl: "填入範例連結",
      cleanedLabel: "淨化結果",
      generic: "通用規則",
      copyBtn: "複製",
      copiedBtn: "已複製",
      openBtn: "瀏覽器開啟",
      qrBtn: "二維碼",
      hideQrBtn: "收起二維碼",
      downloadQrBtn: "下載 PNG",
      batchTitle: (n) => `批次淨化（${n} 條連結）`,
      copyAllBatch: "複製全部純淨連結",
      batchRemoved: (n) => `已刪 ${n} 項`,
      batchClean: "已純淨",
      keptHeader: (n) => `已保留 (${n})`,
      removedHeader: (n) => `已刪除 (${n})`,
      coreLabel: "主體位址",
      coreBadge: "核心位址 · 必留",
      unknownBadge: "未識別 · 安全保留",
      redirectBadge: "外鏈包裝 · 已脫殼",
      pathBadge: "路徑追蹤 · 已移除",
      noneRemoved: "未偵測到需要移除的參數。",
      testerEmpty: "輸入有效 http/https 連結即可檢視保留與刪除明細。",
      modes: { exact: "精確", prefix: "前綴", regex: "正則" },
    },
    en: {
      docTitle: "PuraLink — Custom Rules",
      pageTitle: "PuraLink · Custom Rules",
      pageSub: "Custom rules run before built-in rules and stay 100% local",
      langAuto: "Auto",
      modeList: "List Mode",
      modeScript: "DSL Script Mode",
      ruleCount: (n) => `${n} ${n === 1 ? "rule" : "rules"}`,
      loadSamples: "Load Samples",
      domainLabel: "Domain (optional, blank = global)",
      domainPlaceholder: "bilibili.com",
      patternLabel: "Parameter / Pattern",
      patternPlaceholder: "share_",
      matchModeLabel: "Match Mode",
      optExact: "Exact",
      optPrefix: "Prefix",
      optRegex: "Regex",
      actionLabel: "Action",
      optRemove: "Remove param",
      optKeep: "Keep (+keep)",
      noteLabel: "Note (optional)",
      notePlaceholder: "Description",
      addRuleBtn: "Add Rule",
      emptyRules: "No custom rules yet. Add one above or switch to DSL Script Mode.",
      nativeTitle: "Synced from host app (read-only)",
      globalDomain: "Global",
      actionRemoveBadge: "Remove",
      actionKeepBadge: "Keep",
      deleteBtn: "Delete",
      dslHint: "Syntax: # comment · !disabled · +keep · domain: pattern · prefix* · /regex/",
      applyDslBtn: "Apply Script",
      dslApplied: (n) => `Applied ${n} ${n === 1 ? "rule" : "rules"}`,
      errEmptyPattern: "Please enter a parameter name or pattern",
      errInvalidRegex: "Invalid regular expression",
      errLinePrefix: (line, msg) => `Line ${line}: ${msg}`,
      testerTitle: "Live URL Tester",
      testerSub: "Paste any URL to preview custom + built-in rules immediately",
      fillSampleUrl: "Fill Sample URL",
      cleanedLabel: "Cleaned URL",
      generic: "General rules",
      copyBtn: "Copy",
      copiedBtn: "Copied",
      openBtn: "Open",
      qrBtn: "QR",
      hideQrBtn: "Hide QR",
      downloadQrBtn: "Download PNG",
      batchTitle: (n) => `Batch cleaned (${n} links)`,
      copyAllBatch: "Copy all clean links",
      batchRemoved: (n) => `${n} removed`,
      batchClean: "Clean",
      keptHeader: (n) => `Kept (${n})`,
      removedHeader: (n) => `Removed (${n})`,
      coreLabel: "Core URL",
      coreBadge: "Essential",
      unknownBadge: "Unrecognized · kept",
      redirectBadge: "Redirect unwrapped",
      pathBadge: "Path tracker stripped",
      noneRemoved: "No parameters stripped.",
      testerEmpty: "Enter a valid http/https URL to inspect kept vs. removed items.",
      modes: { exact: "Exact", prefix: "Prefix", regex: "Regex" },
    },
  };

  const els = {
    pageTitle: document.getElementById("pageTitle"),
    pageSub: document.getElementById("pageSub"),
    langAutoBtn: document.getElementById("langAutoBtn"),
    langButtons: Array.from(document.querySelectorAll(".lang-btn")),
    modeListBtn: document.getElementById("modeListBtn"),
    modeScriptBtn: document.getElementById("modeScriptBtn"),
    ruleCountPill: document.getElementById("ruleCountPill"),
    loadSamplesBtn: document.getElementById("loadSamplesBtn"),
    listPanel: document.getElementById("listPanel"),
    scriptPanel: document.getElementById("scriptPanel"),
    addRuleForm: document.getElementById("addRuleForm"),
    domainLabel: document.getElementById("domainLabel"),
    ruleDomain: document.getElementById("ruleDomain"),
    patternLabel: document.getElementById("patternLabel"),
    rulePattern: document.getElementById("rulePattern"),
    matchModeLabel: document.getElementById("matchModeLabel"),
    ruleMatchMode: document.getElementById("ruleMatchMode"),
    optExact: document.getElementById("optExact"),
    optPrefix: document.getElementById("optPrefix"),
    optRegex: document.getElementById("optRegex"),
    actionLabel: document.getElementById("actionLabel"),
    ruleAction: document.getElementById("ruleAction"),
    optRemove: document.getElementById("optRemove"),
    optKeep: document.getElementById("optKeep"),
    noteLabel: document.getElementById("noteLabel"),
    ruleNote: document.getElementById("ruleNote"),
    addRuleBtn: document.getElementById("addRuleBtn"),
    formError: document.getElementById("formError"),
    rulesList: document.getElementById("rulesList"),
    emptyState: document.getElementById("emptyState"),
    nativeSection: document.getElementById("nativeSection"),
    nativeTitle: document.getElementById("nativeTitle"),
    nativeRulesList: document.getElementById("nativeRulesList"),
    dslHint: document.getElementById("dslHint"),
    dslTextarea: document.getElementById("dslTextarea"),
    dslError: document.getElementById("dslError"),
    dslStatus: document.getElementById("dslStatus"),
    applyDslBtn: document.getElementById("applyDslBtn"),
    testerTitle: document.getElementById("testerTitle"),
    testerSub: document.getElementById("testerSub"),
    fillSampleUrlBtn: document.getElementById("fillSampleUrlBtn"),
    testUrlInput: document.getElementById("testUrlInput"),
    testerResult: document.getElementById("testerResult"),
    cleanedLabel: document.getElementById("cleanedLabel"),
    testerPlatformPill: document.getElementById("testerPlatformPill"),
    cleanedUrlOutput: document.getElementById("cleanedUrlOutput"),
    copyTestedBtn: document.getElementById("copyTestedBtn"),
    openTestedBtn: document.getElementById("openTestedBtn"),
    qrTestedBtn: document.getElementById("qrTestedBtn"),
    testerQrPanel: document.getElementById("testerQrPanel"),
    testerQrCanvas: document.getElementById("testerQrCanvas"),
    downloadTestedQrBtn: document.getElementById("downloadTestedQrBtn"),
    testerBatchPanel: document.getElementById("testerBatchPanel"),
    testerBatchTitle: document.getElementById("testerBatchTitle"),
    copyAllBatchBtn: document.getElementById("copyAllBatchBtn"),
    testerBatchList: document.getElementById("testerBatchList"),
    testerKeptHeader: document.getElementById("testerKeptHeader"),
    testerKeptList: document.getElementById("testerKeptList"),
    testerRemovedHeader: document.getElementById("testerRemovedHeader"),
    testerRemovedList: document.getElementById("testerRemovedList"),
    testerEmpty: document.getElementById("testerEmpty"),
  };

  let state = {
    language: "auto",
    mode: "list",
    customRules: [],
    nativeCustomRules: [],
  };
  let testerQrOpen = false;
  let lastBatchCleanedLinks = [];
  const qrLib = globalThis.CleanLinkQR;

  function isHttpURL(url) {
    return typeof url === "string" && /^https?:\/\//i.test(url);
  }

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
        // ignore invalid token
      }
    }
    return out;
  }

  function openUrlInTab(url) {
    if (!isHttpURL(url)) return;
    if (api && api.tabs && typeof api.tabs.create === "function") {
      api.tabs.create({ url });
    } else if (typeof globalThis.open === "function") {
      globalThis.open(url, "_blank", "noopener,noreferrer");
    }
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
        const finish = (resp) => {
          if (!settled) {
            settled = true;
            resolve(resp);
          }
        };
        const maybe = api.runtime.sendMessage(payload, (resp) => {
          const err = api.runtime && api.runtime.lastError;
          if (err) {
            if (!settled) {
              settled = true;
              reject(new Error(err.message));
            }
            return;
          }
          finish(resp);
        });
        if (maybe && typeof maybe.then === "function") {
          maybe.then(finish, (err) => {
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

  function T() {
    return STRINGS[resolveLocale(state.language)];
  }

  function activeLocale() {
    return resolveLocale(state.language);
  }

  function displayExpression(rule) {
    if (rule.matchMode === "prefix") {
      return rule.pattern.endsWith("*") ? rule.pattern : `${rule.pattern}*`;
    }
    if (rule.matchMode === "regex") {
      return `/${rule.pattern}/`;
    }
    return rule.pattern;
  }

  function effectiveRules() {
    return [...state.customRules, ...state.nativeCustomRules];
  }

  function createRuleRow(rule, readOnly = false) {
    const t = T();
    const row = document.createElement("div");
    row.className = "rule-row" + (rule.enabled === false ? " disabled" : "");

    const main = document.createElement("div");
    main.className = "rule-main";

    const badges = document.createElement("div");
    badges.className = "rule-badges";

    const actionBadge = document.createElement("span");
    const isKeep = rule.action === "keep";
    actionBadge.className = "action-badge " + (isKeep ? "keep" : "remove");
    actionBadge.textContent = isKeep ? t.actionKeepBadge : t.actionRemoveBadge;

    const domainBadge = document.createElement("span");
    domainBadge.className = "domain-badge";
    domainBadge.textContent = rule.domain || t.globalDomain;

    const modeBadge = document.createElement("span");
    modeBadge.className = "mode-badge";
    modeBadge.textContent = t.modes[rule.matchMode || "exact"] || rule.matchMode;

    badges.appendChild(actionBadge);
    badges.appendChild(domainBadge);
    badges.appendChild(modeBadge);

    const expr = document.createElement("div");
    expr.className = "rule-expr";
    expr.textContent = displayExpression(rule);

    main.appendChild(badges);
    main.appendChild(expr);

    if (rule.note) {
      const note = document.createElement("div");
      note.className = "rule-note";
      note.textContent = rule.note;
      main.appendChild(note);
    }

    row.appendChild(main);

    if (!readOnly) {
      const controls = document.createElement("div");
      controls.className = "rule-controls";

      const switchLabel = document.createElement("label");
      switchLabel.className = "switch";
      const checkbox = document.createElement("input");
      checkbox.type = "checkbox";
      checkbox.checked = rule.enabled !== false;
      checkbox.addEventListener("change", () => {
        const next = state.customRules.map((r) =>
          r.id === rule.id ? { ...r, enabled: checkbox.checked } : r
        );
        saveCustomRules(next);
      });
      const slider = document.createElement("span");
      slider.className = "slider";
      switchLabel.appendChild(checkbox);
      switchLabel.appendChild(slider);

      const delBtn = document.createElement("button");
      delBtn.type = "button";
      delBtn.className = "delete-btn";
      delBtn.textContent = t.deleteBtn;
      delBtn.addEventListener("click", () => {
        const next = state.customRules.filter((r) => r.id !== rule.id);
        saveCustomRules(next);
      });

      controls.appendChild(switchLabel);
      controls.appendChild(delBtn);
      row.appendChild(controls);
    }

    return row;
  }

  function renderRules() {
    const t = T();
    els.ruleCountPill.textContent = t.ruleCount(state.customRules.length);
    els.rulesList.textContent = "";
    els.emptyState.hidden = state.customRules.length > 0;

    for (const rule of state.customRules) {
      els.rulesList.appendChild(createRuleRow(rule, false));
    }

    els.nativeRulesList.textContent = "";
    if (state.nativeCustomRules.length > 0) {
      els.nativeSection.hidden = false;
      for (const rule of state.nativeCustomRules) {
        els.nativeRulesList.appendChild(createRuleRow(rule, true));
      }
    } else {
      els.nativeSection.hidden = true;
    }
  }

  function makeParamRow({ name, badge, value, isRemoved }) {
    const row = document.createElement("div");
    row.className = "param-row";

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

  function renderTesterQR() {
    if (!els.testerQrPanel || !els.qrTestedBtn) return;
    const t = T();
    const cleaned = els.cleanedUrlOutput.textContent || "";
    const valid = isHttpURL(cleaned) && !els.testerResult.hidden;
    if (!valid) testerQrOpen = false;

    els.qrTestedBtn.textContent = testerQrOpen ? t.hideQrBtn : t.qrBtn;
    if (els.downloadTestedQrBtn) els.downloadTestedQrBtn.textContent = t.downloadQrBtn;

    if (!testerQrOpen || !valid) {
      els.testerQrPanel.hidden = true;
      return;
    }
    els.testerQrPanel.hidden = false;
    if (qrLib && typeof qrLib.drawToCanvas === "function" && els.testerQrCanvas) {
      qrLib.drawToCanvas(els.testerQrCanvas, cleaned, { size: 176, quietZone: 3 });
    }
  }

  function renderTester() {
    const t = T();
    const loc = activeLocale();
    const raw = els.testUrlInput.value.trim();
    const extracted = extractHttpURLs(raw);

    if (extracted.length >= 2 && cleaner && els.testerBatchPanel && els.testerBatchList) {
      const items = extracted
        .map((url) => cleaner.inspectURL(url, effectiveRules()))
        .filter(Boolean);
      if (items.length >= 2) {
        els.testerResult.hidden = true;
        els.testerEmpty.hidden = true;
        els.testerBatchPanel.hidden = false;
        if (els.testerBatchTitle) els.testerBatchTitle.textContent = t.batchTitle(items.length);
        if (els.copyAllBatchBtn) els.copyAllBatchBtn.textContent = t.copyAllBatch;
        els.testerBatchList.textContent = "";
        lastBatchCleanedLinks = items.map((item) => item.cleaned);

        for (const item of items) {
          const card = document.createElement("div");
          card.className = "batch-item";

          const meta = document.createElement("div");
          meta.className = "batch-item-meta";

          const plat = document.createElement("span");
          plat.className = "platform-pill";
          const platName = item.platformName
            ? cleaner.platformDisplayName(item.platformName, loc)
            : null;
          plat.textContent = platName || t.generic;

          const structural =
            (item.unwrappedFrom ? 1 : 0) + (item.strippedPathSegment ? 1 : 0);
          const rmCount = (item.removed ? item.removed.length : 0) + structural;
          const badge = document.createElement("span");
          badge.className = "group-badge " + (rmCount > 0 ? "removed-badge" : "kept-badge");
          badge.textContent = rmCount > 0 ? t.batchRemoved(rmCount) : t.batchClean;

          meta.appendChild(plat);
          meta.appendChild(badge);

          const row = document.createElement("div");
          row.className = "batch-item-row";

          const code = document.createElement("code");
          code.className = "batch-item-url";
          code.textContent = item.cleaned;

          const actions = document.createElement("div");
          actions.className = "batch-item-actions";

          const copyBtn = document.createElement("button");
          copyBtn.className = "pill-btn";
          copyBtn.type = "button";
          copyBtn.textContent = t.copyBtn;
          copyBtn.addEventListener("click", async () => {
            try {
              await navigator.clipboard.writeText(item.cleaned);
              copyBtn.textContent = T().copiedBtn;
              setTimeout(() => {
                copyBtn.textContent = T().copyBtn;
              }, 1400);
            } catch {
              // ignore
            }
          });

          const openBtn = document.createElement("button");
          openBtn.className = "pill-btn";
          openBtn.type = "button";
          openBtn.textContent = t.openBtn;
          openBtn.addEventListener("click", () => openUrlInTab(item.cleaned));

          actions.appendChild(copyBtn);
          actions.appendChild(openBtn);
          row.appendChild(code);
          row.appendChild(actions);

          card.appendChild(meta);
          card.appendChild(row);
          els.testerBatchList.appendChild(card);
        }
        renderTesterQR();
        return;
      }
    }

    lastBatchCleanedLinks = [];
    if (els.testerBatchPanel) els.testerBatchPanel.hidden = true;

    const candidateUrl = extracted.length === 1 ? extracted[0] : raw;
    const insp = cleaner ? cleaner.inspectURL(candidateUrl, effectiveRules()) : null;

    if (!insp) {
      els.testerResult.hidden = true;
      els.testerEmpty.hidden = false;
      renderTesterQR();
      return;
    }

    els.testerResult.hidden = false;
    els.testerEmpty.hidden = true;

    const localizedPlatform = insp.platformName
      ? (cleaner ? cleaner.platformDisplayName(insp.platformName, loc) : insp.platformName)
      : null;
    els.testerPlatformPill.textContent = localizedPlatform || t.generic;
    els.cleanedUrlOutput.textContent = insp.cleaned;
    if (els.openTestedBtn) {
      els.openTestedBtn.textContent = t.openBtn;
      els.openTestedBtn.disabled = !isHttpURL(insp.cleaned);
    }
    if (els.qrTestedBtn) {
      els.qrTestedBtn.disabled = !(isHttpURL(insp.cleaned) && qrLib);
    }
    renderTesterQR();

    const keptItems = insp.kept || [];
    const removedItems = insp.removed || [];
    const structuralRemoved =
      (insp.unwrappedFrom ? 1 : 0) + (insp.strippedPathSegment ? 1 : 0);

    els.testerKeptHeader.textContent = t.keptHeader(1 + keptItems.length);
    els.testerRemovedHeader.textContent = t.removedHeader(removedItems.length + structuralRemoved);

    els.testerKeptList.textContent = "";
    els.testerRemovedList.textContent = "";

    const localizeBadge = (item, fallback) => {
      const title = cleaner
        ? cleaner.localizeTitle(item, loc)
        : (loc === "en" ? item.titleEn || item.title : item.title);
      return title || fallback;
    };

    const localizeVal = (item) => {
      if (cleaner && typeof cleaner.displayValue === "function") {
        return cleaner.displayValue(item.name, item.value, item.kind, loc);
      }
      return item.displayValue;
    };

    els.testerKeptList.appendChild(
      makeParamRow({
        name: t.coreLabel,
        badge: t.coreBadge,
        value: insp.coreDisplayAddress || insp.host,
        isRemoved: false,
      })
    );

    for (const item of keptItems) {
      els.testerKeptList.appendChild(
        makeParamRow({
          name: item.name,
          badge: localizeBadge(item, t.unknownBadge),
          value: localizeVal(item),
          isRemoved: false,
        })
      );
    }

    if (removedItems.length === 0 && structuralRemoved === 0) {
      const note = document.createElement("div");
      note.className = "empty-state";
      note.textContent = t.noneRemoved;
      els.testerRemovedList.appendChild(note);
    } else {
      if (insp.unwrappedFrom) {
        els.testerRemovedList.appendChild(
          makeParamRow({
            name: insp.unwrappedFrom.wrapperHost,
            badge: t.redirectBadge,
            value: `?${insp.unwrappedFrom.paramName}=...`,
            isRemoved: true,
          })
        );
      }
      if (insp.strippedPathSegment) {
        const seg = insp.strippedPathSegment;
        els.testerRemovedList.appendChild(
          makeParamRow({
            name: seg.raw,
            badge: t.pathBadge,
            value: loc === "en" ? (seg.titleEn || seg.title) : seg.title,
            isRemoved: true,
          })
        );
      }
      for (const item of removedItems) {
        els.testerRemovedList.appendChild(
          makeParamRow({
            name: item.name,
            badge: localizeBadge(item, "Tracking"),
            value: localizeVal(item),
            isRemoved: true,
          })
        );
      }
    }
  }

  function renderStrings() {
    const loc = activeLocale();
    const t = STRINGS[loc];
    document.documentElement.lang = loc;
    document.title = t.docTitle;

    els.pageTitle.textContent = t.pageTitle;
    els.pageSub.textContent = t.pageSub;
    els.langAutoBtn.textContent = t.langAuto;
    for (const btn of els.langButtons) {
      btn.classList.toggle("active", btn.dataset.lang === state.language);
    }

    els.modeListBtn.textContent = t.modeList;
    els.modeScriptBtn.textContent = t.modeScript;
    els.loadSamplesBtn.textContent = t.loadSamples;
    els.domainLabel.textContent = t.domainLabel;
    els.ruleDomain.placeholder = t.domainPlaceholder;
    els.patternLabel.textContent = t.patternLabel;
    els.rulePattern.placeholder = t.patternPlaceholder;
    els.matchModeLabel.textContent = t.matchModeLabel;
    els.optExact.textContent = t.optExact;
    els.optPrefix.textContent = t.optPrefix;
    els.optRegex.textContent = t.optRegex;
    els.actionLabel.textContent = t.actionLabel;
    els.optRemove.textContent = t.optRemove;
    els.optKeep.textContent = t.optKeep;
    els.noteLabel.textContent = t.noteLabel;
    els.ruleNote.placeholder = t.notePlaceholder;
    els.addRuleBtn.textContent = t.addRuleBtn;
    els.emptyState.textContent = t.emptyRules;
    els.nativeTitle.textContent = t.nativeTitle;
    els.dslHint.textContent = t.dslHint;
    els.applyDslBtn.textContent = t.applyDslBtn;
    els.testerTitle.textContent = t.testerTitle;
    els.testerSub.textContent = t.testerSub;
    els.fillSampleUrlBtn.textContent = t.fillSampleUrl;
    els.cleanedLabel.textContent = t.cleanedLabel;
    els.copyTestedBtn.textContent = t.copyBtn;
    els.testerEmpty.textContent = t.testerEmpty;
  }

  function renderAll() {
    renderStrings();
    renderRules();
    renderTester();
  }

  async function saveCustomRules(nextRules) {
    state.customRules = nextRules;
    if (cleaner && typeof cleaner.setCustomRules === "function") {
      cleaner.setCustomRules(effectiveRules());
    }
    renderRules();
    renderTester();
    if (api && api.runtime) {
      try {
        const res = await sendMessage({ type: "setCustomRules", rules: nextRules });
        if (res && Array.isArray(res.customRules)) {
          state.customRules = res.customRules;
          if (Array.isArray(res.nativeCustomRules)) {
            state.nativeCustomRules = res.nativeCustomRules;
          }
          renderRules();
          renderTester();
        }
      } catch {
        // fallback to direct storage if background unavailable
        if (api.storage && api.storage.local) {
          await api.storage.local.set({ customRules: nextRules });
        }
      }
    }
  }

  function switchMode(mode) {
    state.mode = mode === "script" ? "script" : "list";
    els.modeListBtn.classList.toggle("active", state.mode === "list");
    els.modeScriptBtn.classList.toggle("active", state.mode === "script");
    els.listPanel.hidden = state.mode !== "list";
    els.scriptPanel.hidden = state.mode !== "script";

    if (state.mode === "script" && engine) {
      els.dslTextarea.value = engine.serializeDSL(state.customRules);
      els.dslError.hidden = true;
      els.dslStatus.textContent = "";
    }
  }

  els.modeListBtn.addEventListener("click", () => switchMode("list"));
  els.modeScriptBtn.addEventListener("click", () => switchMode("script"));

  els.addRuleForm.addEventListener("submit", async (e) => {
    e.preventDefault();
    const t = T();
    els.formError.hidden = true;

    const domain = engine
      ? engine.normalizeDomain(els.ruleDomain.value)
      : els.ruleDomain.value.trim().toLowerCase();
    let pattern = els.rulePattern.value.trim();
    const matchMode = els.ruleMatchMode.value;
    const action = els.ruleAction.value === "keep" ? "keep" : "remove";
    const note = els.ruleNote.value.trim();

    if (matchMode === "prefix" && pattern.endsWith("*")) {
      pattern = pattern.slice(0, -1).trim();
    }

    if (!pattern) {
      els.formError.textContent = t.errEmptyPattern;
      els.formError.hidden = false;
      return;
    }

    if (matchMode === "regex" && engine && !engine.isValidRegex(pattern)) {
      els.formError.textContent = t.errInvalidRegex;
      els.formError.hidden = false;
      return;
    }

    const newRule = {
      id:
        globalThis.crypto && typeof globalThis.crypto.randomUUID === "function"
          ? globalThis.crypto.randomUUID()
          : `rule-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
      domain,
      pattern,
      matchMode,
      action,
      enabled: true,
      note,
    };

    await saveCustomRules([...state.customRules, newRule]);
    els.ruleDomain.value = "";
    els.rulePattern.value = "";
    els.ruleNote.value = "";
  });

  els.applyDslBtn.addEventListener("click", async () => {
    if (!engine) return;
    const t = T();
    const parsed = engine.parseDSL(els.dslTextarea.value);
    if (parsed.errors && parsed.errors.length > 0) {
      const first = parsed.errors[0];
      const msg = first.reason === "invalid_regex" ? t.errInvalidRegex : t.errEmptyPattern;
      els.dslError.textContent = t.errLinePrefix(first.line, msg);
      els.dslError.hidden = false;
      els.dslStatus.textContent = "";
      return;
    }
    els.dslError.hidden = true;
    await saveCustomRules(parsed.rules);
    els.dslStatus.textContent = t.dslApplied(parsed.rules.length);
  });

  els.loadSamplesBtn.addEventListener("click", async () => {
    const existingSigs = new Set(
      state.customRules.map((r) => `${r.domain}|${r.matchMode}|${r.action}|${r.pattern}`)
    );
    const additions = SAMPLE_RULES.filter(
      (r) => !existingSigs.has(`${r.domain}|${r.matchMode}|${r.action}|${r.pattern}`)
    ).map((r, i) => ({ ...r, id: `sample-${Date.now()}-${i}` }));
    if (additions.length > 0) {
      await saveCustomRules([...state.customRules, ...additions]);
    }
    if (state.mode === "script" && engine) {
      els.dslTextarea.value = engine.serializeDSL(state.customRules);
    }
  });

  els.fillSampleUrlBtn.addEventListener("click", () => {
    els.testUrlInput.value = SAMPLE_TEST_URL;
    renderTester();
  });

  els.testUrlInput.addEventListener("input", renderTester);

  els.copyTestedBtn.addEventListener("click", async () => {
    const text = els.cleanedUrlOutput.textContent;
    if (!text) return;
    try {
      await navigator.clipboard.writeText(text);
      els.copyTestedBtn.textContent = T().copiedBtn;
      setTimeout(() => {
        els.copyTestedBtn.textContent = T().copyBtn;
      }, 1400);
    } catch {
      // ignore clipboard restriction
    }
  });

  if (els.openTestedBtn) {
    els.openTestedBtn.addEventListener("click", () => {
      openUrlInTab(els.cleanedUrlOutput.textContent || "");
    });
  }

  if (els.qrTestedBtn) {
    els.qrTestedBtn.addEventListener("click", () => {
      testerQrOpen = !testerQrOpen;
      renderTesterQR();
    });
  }

  if (els.downloadTestedQrBtn) {
    els.downloadTestedQrBtn.addEventListener("click", () => {
      if (!els.testerQrCanvas || typeof els.testerQrCanvas.toDataURL !== "function") return;
      const link = document.createElement("a");
      link.download = "clean-link-qr.png";
      link.href = els.testerQrCanvas.toDataURL("image/png");
      document.body.appendChild(link);
      link.click();
      link.remove();
    });
  }

  if (els.copyAllBatchBtn) {
    els.copyAllBatchBtn.addEventListener("click", async () => {
      if (!lastBatchCleanedLinks.length) return;
      try {
        await navigator.clipboard.writeText(lastBatchCleanedLinks.join("\n"));
        els.copyAllBatchBtn.textContent = T().copiedBtn;
        setTimeout(() => {
          els.copyAllBatchBtn.textContent = T().copyAllBatch;
        }, 1400);
      } catch {
        // ignore
      }
    });
  }

  for (const btn of els.langButtons) {
    btn.addEventListener("click", async () => {
      const language = btn.dataset.lang || "auto";
      state.language = language;
      renderAll();
      if (api) {
        try {
          await sendMessage({ type: "setLanguage", language });
        } catch {
          if (api.storage && api.storage.local) {
            await api.storage.local.set({ language });
          }
        }
      }
    });
  }

  if (api && api.storage && api.storage.onChanged) {
    api.storage.onChanged.addListener((changes, area) => {
      if (area !== "local") return;
      if (changes.language) {
        state.language = changes.language.newValue || "auto";
        renderAll();
      }
      if (changes.customRules) {
        state.customRules = Array.isArray(changes.customRules.newValue)
          ? changes.customRules.newValue
          : [];
        if (state.mode === "script" && engine) {
          els.dslTextarea.value = engine.serializeDSL(state.customRules);
        }
        renderRules();
        renderTester();
      }
    });
  }

  async function init() {
    if (api && api.storage && api.storage.local) {
      try {
        const stored = await api.storage.local.get(["language", "customRules"]);
        if (stored && stored.language) state.language = stored.language;
        if (stored && Array.isArray(stored.customRules)) {
          state.customRules = stored.customRules;
        }
      } catch {
        // ignore storage read error
      }
    }
    try {
      const res = await sendMessage({ type: "getCustomRules" });
      if (res) {
        if (Array.isArray(res.customRules)) state.customRules = res.customRules;
        if (Array.isArray(res.nativeCustomRules)) state.nativeCustomRules = res.nativeCustomRules;
      }
    } catch {
      // ignore background unavailability
    }
    if (!els.testUrlInput.value) {
      els.testUrlInput.value = SAMPLE_TEST_URL;
    }
    renderAll();
  }

  init();
})();
