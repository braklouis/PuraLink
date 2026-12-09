(function () {
  "use strict";

  const cleaner = globalThis.CleanLinkCleaner;
  const api = globalThis.browser ?? globalThis.chrome;
  if (!cleaner || !api) return;

  const DEFAULT_SETTINGS = {
    enabled: true,
    allowlist: [],
    cleanOnCopy: true,
  };

  let settings = { ...DEFAULT_SETTINGS };
  let settingsLoaded = false;

  function isHostAllowlisted(host) {
    if (!host) return false;
    const lower = host.toLowerCase();
    return settings.allowlist.some((d) => lower === d || lower.endsWith("." + d));
  }

  function isResultAllowlisted(result) {
    if (!result) return false;
    if (isHostAllowlisted(result.host)) return true;
    if (result.unwrappedFrom && isHostAllowlisted(result.unwrappedFrom.wrapperHost)) {
      return true;
    }
    return false;
  }

  function sendRuntimeMessage(payload) {
    if (!api.runtime || typeof api.runtime.sendMessage !== "function") return;
    try {
      const maybePromise = api.runtime.sendMessage(payload);
      if (maybePromise && typeof maybePromise.catch === "function") {
        maybePromise.catch(function () {});
      }
    } catch {
      // ignore background wake errors
    }
  }

  function reportResult(result, source = "page") {
    if (!result) return;
    sendRuntimeMessage({
      type: "reportInspection",
      result,
      source,
    });
  }

  function cleanCurrentLocation() {
    if (!settings.enabled) return;
    const href = window.location.href;
    let currentHost = "";
    try {
      currentHost = new URL(href).hostname;
    } catch {
      return;
    }
    if (isHostAllowlisted(currentHost)) {
      reportResult({
        changed: false,
        original: href,
        cleaned: href,
        host: currentHost,
        platformName: null,
        coreDisplayAddress: currentHost,
        unwrappedFrom: null,
        strippedPathSegment: null,
        kept: [],
        removed: [],
        allowlisted: true,
      });
      return;
    }

    const result = cleaner.inspectURL(href);
    if (!result) return;

    if (result.changed) {
      if (result.unwrappedFrom) {
        reportResult(result);
        window.location.replace(result.cleaned);
        return;
      }
      if (result.cleaned !== href) {
        try {
          window.history.replaceState(window.history.state, "", result.cleaned);
        } catch {
          // cross-origin or restricted state; ignore
        }
      }
    }
    reportResult(result);
  }

  // Intercept trusted anchor clicks: unwrap redirect wrappers & pre-strip cross-origin/new-tab tracking URLs without mutating DOM hrefs.
  document.addEventListener(
    "click",
    function (event) {
      if (!event.isTrusted) return;
      if (!settingsLoaded || !settings.enabled) return;
      if (event.defaultPrevented || event.button !== 0) return;
      const target =
        event.target && event.target.closest ? event.target.closest("a[href]") : null;
      if (!target || target.hasAttribute("download")) return;
      const rawHref = target.getAttribute("href");
      if (!rawHref || rawHref.startsWith("#") || rawHref.startsWith("javascript:")) return;

      let resolved;
      try {
        resolved = new URL(rawHref, window.location.href).href;
      } catch {
        return;
      }
      if (!/^https?:\/\//i.test(resolved)) return;

      const result = cleaner.inspectURL(resolved);
      if (!result || !result.changed) return;
      if (isResultAllowlisted(result)) return;

      sendRuntimeMessage({
        type: "pendingNavigationDiff",
        result,
      });

      const openInNewTab =
        target.target === "_blank" ||
        event.metaKey ||
        event.ctrlKey ||
        event.shiftKey;
      let isCrossOrigin = false;
      try {
        isCrossOrigin = new URL(resolved).origin !== window.location.origin;
      } catch {
        isCrossOrigin = false;
      }

      if (
        result.unwrappedFrom != null ||
        result.strippedPathSegment != null ||
        openInNewTab ||
        isCrossOrigin
      ) {
        event.preventDefault();
        if (openInNewTab) {
          window.open(result.cleaned, "_blank", "noopener,noreferrer");
        } else {
          window.location.assign(result.cleaned);
        }
      } else {
        setTimeout(cleanCurrentLocation, 80);
        setTimeout(cleanCurrentLocation, 450);
      }
    },
    true
  );

  // Optionally strip tracking params from trusted copy actions.
  document.addEventListener(
    "copy",
    function (event) {
      if (!event.isTrusted) return;
      if (!settingsLoaded || !settings.enabled || !settings.cleanOnCopy) return;
      const selection = window.getSelection ? String(window.getSelection()).trim() : "";
      if (!selection || !/^https?:\/\/\S+$/i.test(selection)) return;
      const result = cleaner.inspectURL(selection);
      if (!result || !result.changed || !event.clipboardData) return;
      if (isResultAllowlisted(result)) return;
      event.clipboardData.setData("text/plain", result.cleaned);
      event.preventDefault();
      reportResult(result, "copy");
    },
    true
  );

  window.addEventListener("hashchange", cleanCurrentLocation);
  window.addEventListener("popstate", cleanCurrentLocation);
  window.addEventListener("pageshow", cleanCurrentLocation);
  if (window.navigation && typeof window.navigation.addEventListener === "function") {
    window.navigation.addEventListener("navigatesuccess", cleanCurrentLocation);
  }

  if (api.storage && api.storage.onChanged) {
    api.storage.onChanged.addListener(function (changes, area) {
      if (area !== "local") return;
      if (changes.enabled) settings.enabled = changes.enabled.newValue !== false;
      if (changes.allowlist) {
        settings.allowlist = Array.isArray(changes.allowlist.newValue)
          ? changes.allowlist.newValue
          : [];
      }
      if (changes.cleanOnCopy) settings.cleanOnCopy = changes.cleanOnCopy.newValue !== false;
      if (changes.customRules && typeof cleaner.setCustomRules === "function") {
        cleaner.setCustomRules(Array.isArray(changes.customRules.newValue) ? changes.customRules.newValue : []);
      }
    });
  }

  function copyViaTempTextarea(text) {
    if (!document || !document.body) return false;
    const prevFocus = document.activeElement;
    const textarea = document.createElement("textarea");
    textarea.value = text;
    textarea.setAttribute("readonly", "");
    textarea.style.position = "fixed";
    textarea.style.top = "-9999px";
    textarea.style.left = "-9999px";
    textarea.style.opacity = "0";
    document.body.appendChild(textarea);
    try {
      textarea.select();
      textarea.setSelectionRange(0, text.length);
      return Boolean(document.execCommand && document.execCommand("copy"));
    } catch {
      return false;
    } finally {
      textarea.remove();
      if (prevFocus && typeof prevFocus.focus === "function") {
        try {
          prevFocus.focus();
        } catch {
          // ignore focus restore failure
        }
      }
    }
  }

  if (api.runtime && api.runtime.onMessage) {
    api.runtime.onMessage.addListener(function (message) {
      if (!message || message.type !== "copyTextToClipboard" || typeof message.text !== "string") {
        return;
      }
      const text = message.text;
      if (navigator.clipboard && typeof navigator.clipboard.writeText === "function") {
        navigator.clipboard.writeText(text).catch(function () {
          copyViaTempTextarea(text);
        });
      } else {
        copyViaTempTextarea(text);
      }
    });
  }

  function applyStoredSettings(stored) {
    const data = stored || {};
    settings.enabled = data.enabled !== false;
    settings.allowlist = Array.isArray(data.allowlist) ? data.allowlist : [];
    settings.cleanOnCopy = data.cleanOnCopy !== false;
    if (typeof cleaner.setCustomRules === "function") {
      cleaner.setCustomRules(Array.isArray(data.customRules) ? data.customRules : []);
    }
    settingsLoaded = true;
    cleanCurrentLocation();

    if (api.runtime && typeof api.runtime.sendMessage === "function") {
      try {
        const res = api.runtime.sendMessage({ type: "getEffectiveRules" }, function (reply) {
          void (api.runtime && api.runtime.lastError);
          if (reply && Array.isArray(reply.effectiveCustomRules) && typeof cleaner.setCustomRules === "function") {
            cleaner.setCustomRules(reply.effectiveCustomRules);
            cleanCurrentLocation();
          }
        });
        if (res && typeof res.then === "function") {
          res.then(function (reply) {
            if (reply && Array.isArray(reply.effectiveCustomRules) && typeof cleaner.setCustomRules === "function") {
              cleaner.setCustomRules(reply.effectiveCustomRules);
              cleanCurrentLocation();
            }
          }).catch(function () {});
        }
      } catch {
        // ignore background unavailability
      }
    }
  }

  if (api.storage && api.storage.local && typeof api.storage.local.get === "function") {
    try {
      Promise.resolve(api.storage.local.get(["enabled", "allowlist", "cleanOnCopy", "customRules"]))
        .then(applyStoredSettings)
        .catch(function () {
          settingsLoaded = true;
          cleanCurrentLocation();
        });
    } catch {
      settingsLoaded = true;
      cleanCurrentLocation();
    }
  } else {
    settingsLoaded = true;
    cleanCurrentLocation();
  }
})();
