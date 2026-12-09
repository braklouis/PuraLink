#!/usr/bin/env python3
"""Sync CleanLink Swift tracking rules into Safari Web Extension DNR JSON and JS data."""

from __future__ import annotations

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP_DIR = ROOT / "CleanLink"
EXT_RES = ROOT / "CleanLinkSafariExtension" / "Resources"

RULE_FILES = [
    APP_DIR / "TrackingRules.swift",
    APP_DIR / "TrackingRules+Domestic.swift",
    APP_DIR / "TrackingRules+International.swift",
]


def strip_comments(text: str) -> str:
    out: list[str] = []
    i = 0
    n = len(text)
    in_str = False
    while i < n:
        ch = text[i]
        if in_str:
            out.append(ch)
            if ch == "\\" and i + 1 < n:
                out.append(text[i + 1])
                i += 2
                continue
            if ch == '"':
                in_str = False
            i += 1
        else:
            if ch == '"':
                in_str = True
                out.append(ch)
                i += 1
            elif text.startswith("//", i):
                while i < n and text[i] != "\n":
                    i += 1
            else:
                out.append(ch)
                i += 1
    return "".join(out)


def find_matching_delim(text: str, start: int, open_ch: str, close_ch: str) -> int:
    depth = 0
    i = start
    n = len(text)
    in_str = False
    while i < n:
        ch = text[i]
        if in_str:
            if ch == "\\" and i + 1 < n:
                i += 2
                continue
            if ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
            elif ch == open_ch:
                depth += 1
            elif ch == close_ch:
                depth -= 1
                if depth == 0:
                    return i
        i += 1
    raise ValueError(f"Unmatched {open_ch} at index {start}")


def split_top_level(text: str, sep: str = ",") -> list[str]:
    parts: list[str] = []
    cur: list[str] = []
    depth_paren = 0
    depth_bracket = 0
    depth_brace = 0
    in_str = False
    i = 0
    n = len(text)
    while i < n:
        ch = text[i]
        if in_str:
            cur.append(ch)
            if ch == "\\" and i + 1 < n:
                cur.append(text[i + 1])
                i += 2
                continue
            if ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
                cur.append(ch)
            elif ch == "(":
                depth_paren += 1
                cur.append(ch)
            elif ch == ")":
                depth_paren -= 1
                cur.append(ch)
            elif ch == "[":
                depth_bracket += 1
                cur.append(ch)
            elif ch == "]":
                depth_bracket -= 1
                cur.append(ch)
            elif ch == "{":
                depth_brace += 1
                cur.append(ch)
            elif ch == "}":
                depth_brace -= 1
                cur.append(ch)
            elif ch == sep and depth_paren == 0 and depth_bracket == 0 and depth_brace == 0:
                part = "".join(cur).strip()
                if part:
                    parts.append(part)
                cur = []
                i += 1
                continue
            else:
                cur.append(ch)
        i += 1
    tail = "".join(cur).strip()
    if tail:
        parts.append(tail)
    return parts


_SWIFT_ESCAPES = {
    "\\\\": "\\",
    '\\"': '"',
    "\\'": "'",
    "\\n": "\n",
    "\\r": "\r",
    "\\t": "\t",
    "\\0": "\0",
}

PLATFORM_NAMES_ZH = {
    "Bilibili": "哔哩哔哩",
    "Xiaohongshu": "小红书",
    "Douyin": "抖音",
    "Kuaishou": "快手",
    "Weibo": "微博",
    "Zhihu": "知乎",
    "Toutiao": "今日头条",
    "Baidu": "百度",
    "Douban": "豆瓣",
    "Hupu": "虎扑",
    "SMZDM": "什么值得买",
    "Taobao / Tmall": "淘宝 / 天猫",
    "Goofish": "闲鱼",
    "JD": "京东",
    "Pinduoduo": "拼多多",
    "Meituan": "美团",
    "Dianping": "大众点评",
    "WeChat Articles": "微信公众号",
    "Tencent Video": "腾讯视频",
    "iQIYI": "爱奇艺",
    "Youku": "优酷",
    "Xiaoyuzhou": "小宇宙",
    "Ximalaya": "喜马拉雅",
    "Jike": "即刻",
    "Juejin": "稀土掘金",
    "sspai": "少数派",
    "Kugou Music": "酷狗音乐",
    "Amap": "高德地图",
    "Dewu": "得物",
    "Feishu": "飞书",
    "NetEase Cloud Music": "网易云音乐",
    "QQ Music": "QQ 音乐",
    "Amazon": "亚马逊",
    "Apple App Store": "App Store",
    "Wikipedia": "维基百科",
    "Bing Search": "必应搜索",
    "Google Search": "Google 搜索",
}

PLATFORM_NAMES_ZH_HANT = {
    "Bilibili": "嗶哩嗶哩",
    "Xiaohongshu": "小紅書",
    "Douyin": "抖音",
    "Kuaishou": "快手",
    "Weibo": "微博",
    "Zhihu": "知乎",
    "Toutiao": "今日頭條",
    "Baidu": "百度",
    "Douban": "豆瓣",
    "Hupu": "虎撲",
    "SMZDM": "什麼值得買",
    "Taobao / Tmall": "淘寶 / 天貓",
    "Goofish": "閒魚",
    "JD": "京東",
    "Pinduoduo": "拼多多",
    "Meituan": "美團",
    "Dianping": "大眾點評",
    "WeChat Articles": "微信公眾號",
    "Tencent Video": "騰訊影片",
    "iQIYI": "愛奇藝",
    "Youku": "優酷",
    "Xiaoyuzhou": "小宇宙",
    "Ximalaya": "喜馬拉雅",
    "Jike": "即刻",
    "Juejin": "稀土掘金",
    "sspai": "少數派",
    "Kugou Music": "酷狗音樂",
    "Amap": "高德地圖",
    "Dewu": "得物",
    "Feishu": "飛書",
    "NetEase Cloud Music": "網易雲音樂",
    "QQ Music": "QQ 音樂",
    "Amazon": "亞馬遜",
    "Apple App Store": "App Store",
    "Wikipedia": "維基百科",
    "Bing Search": "Bing 搜尋",
    "Google Search": "Google 搜尋",
}


def unquote(expr: str) -> str:
    expr = expr.strip()
    if expr.startswith('"') and expr.endswith('"'):
        inner = expr[1:-1]

        def _repl(match: re.Match[str]) -> str:
            token = match.group(0)
            if token.startswith("\\u{"):
                return chr(int(token[3:-1], 16))
            return _SWIFT_ESCAPES.get(token, token[1:])

        return re.sub(r"\\(?:u\{[0-9a-fA-F]+\}|.)", _repl, inner)
    return expr


def load_english_title_map() -> dict[str, str]:
    l10n_src = (APP_DIR / "L10n.swift").read_text(encoding="utf-8")
    m = re.search(r"englishTitleMap\s*:\s*\[String:\s*String\]\s*=\s*\[", l10n_src)
    if not m:
        raise ValueError("englishTitleMap not found in CleanLink/L10n.swift")
    start = l10n_src.index("[", m.end() - 1)
    end = find_matching_delim(l10n_src, start, "[", "]")
    body = l10n_src[start + 1 : end]
    result: dict[str, str] = {}
    for k, v in re.findall(r'"([^"]+)"\s*:\s*"([^"]+)"', body):
        result[k] = v
    return result


def attach_english_titles(
    platforms: list[dict[str, object]],
    global_remove: dict[str, dict[str, str]],
    global_prefixes: list[list[object]],
    en_map: dict[str, str],
) -> None:
    missing: set[str] = set()

    def enrich(info: dict[str, str]) -> None:
        title = info["title"]
        en = en_map.get(title)
        if not en:
            missing.add(title)
        else:
            info["titleEn"] = en

    for plat in platforms:
        for d in (plat["remove"], plat["keep"]):
            assert isinstance(d, dict)
            for info in d.values():
                enrich(info)
        prefixes = plat["removePrefixes"]
        assert isinstance(prefixes, list)
        for _, info in prefixes:
            enrich(info)

    for info in global_remove.values():
        enrich(info)
    for _, info in global_prefixes:
        enrich(info)

    if missing:
        raise ValueError(f"Missing English titles in L10n.swift englishTitleMap: {sorted(missing)}")


def parse_info_expr(expr: str) -> dict[str, str]:
    expr = expr.strip()
    m = re.match(r"^info\(\s*\.(\w+)\s*,\s*(.+)\)$", expr, re.S)
    if m:
        kind = m.group(1)
        args = split_top_level(m.group(2))
        return {
            "kind": kind,
            "title": unquote(args[0]),
            "detail": unquote(args[1]) if len(args) > 1 else "",
        }
    m = re.match(r"^ad\(\s*(.+)\)$", expr, re.S)
    if m:
        return {
            "kind": "ad",
            "title": unquote(m.group(1)),
            "detail": "广告或渠道点击标识，用来把这次访问归因到某次投放。",
        }
    m = re.match(r"^sessionInfo\(\s*(.+)\)$", expr, re.S)
    if m:
        return {
            "kind": "session",
            "title": unquote(m.group(1)),
            "detail": "平台用来区分访客或分享的标识。",
        }
    raise ValueError(f"Unsupported info expression: {expr}")


def parse_dict_literal(text: str) -> dict[str, dict[str, str]]:
    text = text.strip()
    assert text.startswith("[") and text.endswith("]"), text[:60]
    inner = text[1:-1].strip()
    if not inner or inner == ":":
        return {}
    result: dict[str, dict[str, str]] = {}
    for entry in split_top_level(inner):
        idx = entry.find(":")
        if idx == -1:
            continue
        k = unquote(entry[:idx].strip())
        v = parse_info_expr(entry[idx + 1 :].strip())
        result[k] = v
    return result


def parse_prefix_list(text: str) -> list[list[object]]:
    text = text.strip()
    assert text.startswith("[") and text.endswith("]"), text[:60]
    inner = text[1:-1].strip()
    if not inner:
        return []
    result: list[list[object]] = []
    for entry in split_top_level(inner):
        entry = entry.strip()
        assert entry.startswith("(") and entry.endswith(")"), entry
        pair = split_top_level(entry[1:-1])
        result.append([unquote(pair[0]), parse_info_expr(pair[1])])
    return result


def parse_string_list(text: str) -> list[str]:
    text = text.strip()
    assert text.startswith("[") and text.endswith("]"), text[:60]
    inner = text[1:-1].strip()
    return [unquote(x) for x in split_top_level(inner)]


def extract_named_literal(source: str, pattern: str, open_ch: str = "[", close_ch: str = "]") -> str:
    m = re.search(pattern, source)
    if not m:
        raise ValueError(f"Pattern not found: {pattern}")
    start = source.index(open_ch, m.end() - 1)
    end = find_matching_delim(source, start, open_ch, close_ch)
    return source[start : end + 1]


def parse_platform_rule(body: str, share_metadata: dict[str, dict[str, str]]) -> dict[str, object]:
    args = split_top_level(body)
    kv: dict[str, str] = {}
    for arg in args:
        idx = arg.find(":")
        key = arg[:idx].strip()
        val = arg[idx + 1 :].strip()
        kv[key] = val

    remove_expr = kv["remove"]
    if remove_expr.startswith("shareMetadata.merging("):
        start = remove_expr.index("[")
        end = find_matching_delim(remove_expr, start, "[", "]")
        merged = dict(share_metadata)
        merged.update(parse_dict_literal(remove_expr[start : end + 1]))
        remove_map = merged
    else:
        remove_map = parse_dict_literal(remove_expr)

    keep_map = parse_dict_literal(kv["keep"])
    prefixes = parse_prefix_list(kv["removePrefixes"]) if "removePrefixes" in kv else []

    return {
        "name": unquote(kv["name"]),
        "suffixes": parse_string_list(kv["suffixes"]),
        "remove": remove_map,
        "keep": keep_map,
        "removePrefixes": prefixes,
    }


def main() -> None:
    sources = [strip_comments(p.read_text(encoding="utf-8")) for p in RULE_FILES]
    combined = "\n".join(sources)

    share_metadata = parse_dict_literal(
        extract_named_literal(combined, r"static let shareMetadata\s*:\s*\[String:\s*ParamInfo\]\s*=\s*\[")
    )
    global_prefixes = parse_prefix_list(
        extract_named_literal(combined, r"static let globalPrefixes\s*:\s*\[\(String,\s*ParamInfo\)\]\s*=\s*\[")
    )
    global_remove = parse_dict_literal(
        extract_named_literal(combined, r"static let globalRemove\s*:\s*\[String:\s*ParamInfo\]\s*=\s*\[")
    )

    # Parse all PlatformRule(...) definitions in order
    order_lit = extract_named_literal(combined, r"static let platforms\s*:\s*\[PlatformRule\]\s*=\s*\[")
    platform_vars = [x.strip() for x in split_top_level(order_lit[1:-1])]

    parsed_by_var: dict[str, dict[str, object]] = {}
    for m in re.finditer(r"static let (\w+)\s*=\s*PlatformRule\(", combined):
        var_name = m.group(1)
        paren_start = combined.index("(", m.start())
        paren_end = find_matching_delim(combined, paren_start, "(", ")")
        parsed_by_var[var_name] = parse_platform_rule(
            combined[paren_start + 1 : paren_end], share_metadata
        )

    platforms = [parsed_by_var[v] for v in platform_vars]
    english_titles = load_english_title_map()
    attach_english_titles(platforms, global_remove, global_prefixes, english_titles)

    redirect_rules = [
        {"hosts": ["link.zhihu.com"], "pathPrefix": None, "paramNames": ["target"], "platformName": "Zhihu"},
        {"hosts": ["l.facebook.com", "lm.facebook.com"], "pathPrefix": "/l.php", "paramNames": ["u"], "platformName": "Facebook"},
        {"hosts": ["youtube.com", "www.youtube.com", "m.youtube.com"], "pathPrefix": "/redirect", "paramNames": ["q"], "platformName": "YouTube"},
        {"hosts": ["douban.com", "www.douban.com"], "pathPrefix": "/link2", "paramNames": ["url"], "platformName": "Douban"},
        {"hosts": ["c.pc.qq.com"], "pathPrefix": None, "paramNames": ["pfurl", "url"], "platformName": None},
        {"hosts": ["link.juejin.cn"], "pathPrefix": None, "paramNames": ["target"], "platformName": None},
        {"hosts": ["link.jianshu.com"], "pathPrefix": None, "paramNames": ["t"], "platformName": None},
        {"hosts": ["link.csdn.net"], "pathPrefix": None, "paramNames": ["target"], "platformName": None},
        {"hosts": ["weibo.cn", "www.weibo.cn"], "pathPrefix": "/sinaurl", "paramNames": ["u", "toasturl"], "platformName": "Weibo"},
        {"hosts": ["out.reddit.com"], "pathPrefix": None, "paramNames": ["url"], "platformName": "Reddit"},
        {"hosts": ["l.instagram.com"], "pathPrefix": None, "paramNames": ["u"], "platformName": "Instagram"},
        {"hosts": ["l.threads.net", "l.threads.com"], "pathPrefix": None, "paramNames": ["u"], "platformName": "Threads"},
        {"hosts": ["t.umblr.com"], "pathPrefix": None, "paramNames": ["z"], "platformName": "Tumblr"},
        {"hosts": ["vk.com"], "pathPrefix": "/away.php", "paramNames": ["to"], "platformName": None},
        {"hosts": ["steamcommunity.com"], "pathPrefix": "/linkfilter", "paramNames": ["u", "url"], "platformName": "Steam"},
        {"hosts": ["link.sspai.com"], "pathPrefix": None, "paramNames": ["target"], "platformName": "sspai"},
    ]

    # Build DNR ruleset
    dnr_rules: list[dict[str, object]] = []
    common_prefix_keys = [
        "utm_source", "utm_medium", "utm_campaign", "utm_term", "utm_content",
        "utm_id", "utm_name", "utm_reader", "utm_referrer", "utm_social",
        "utm_social-type", "utm_psn", "utm_cid", "utm_pubreferrer", "utm_swu",
        "mtm_campaign", "mtm_source", "mtm_medium", "mtm_keyword", "mtm_cid", "mtm_content",
        "pk_campaign", "pk_source", "pk_medium", "pk_keyword", "pk_content",
        "hsa_acc", "hsa_cam", "hsa_grp", "hsa_ad", "hsa_src", "hsa_net", "hsa_ver", "hsa_la", "hsa_ol", "hsa_kw", "hsa_mt", "hsa_tgt",
        "vero_conv", "vero_id",
        "trk_contact", "trk_module", "trk_sid", "trk_msg", "trk_link",
    ]
    global_remove_params = sorted(set(global_remove.keys()) | set(common_prefix_keys))

    rule_id = 1
    dnr_rules.append({
        "id": rule_id,
        "priority": 1,
        "action": {
            "type": "redirect",
            "redirect": {
                "transform": {
                    "queryTransform": {
                        "removeParams": global_remove_params,
                    }
                }
            },
        },
        "condition": {
            "resourceTypes": ["main_frame"],
        },
    })
    rule_id += 1

    for plat in platforms:
        remove_keys = sorted(plat["remove"].keys())
        suffixes = plat["suffixes"]
        if not remove_keys or not suffixes:
            continue
        dnr_rules.append({
            "id": rule_id,
            "priority": 2,
            "action": {
                "type": "redirect",
                "redirect": {
                    "transform": {
                        "queryTransform": {
                            "removeParams": remove_keys,
                        }
                    }
                },
            },
            "condition": {
                "requestDomains": suffixes,
                "resourceTypes": ["main_frame"],
            },
        })
        rule_id += 1

    # Amazon /ref=... path segment DNR rule
    amazon_rule = next(p for p in platforms if p["name"] == "Amazon")
    dnr_rules.append({
        "id": rule_id,
        "priority": 3,
        "action": {
            "type": "redirect",
            "redirect": {
                "regexSubstitution": r"\1\2",
            },
        },
        "condition": {
            "requestDomains": amazon_rule["suffixes"],
            "regexFilter": r"^(https?://[^?#]+?)/ref=[^/?#]+((?:[/?#].*)?)$",
            "resourceTypes": ["main_frame"],
        },
    })

    # Validate DNR invariants
    seen_ids: set[int] = set()
    for r in dnr_rules:
        rid = r["id"]
        assert isinstance(rid, int) and rid > 0 and rid not in seen_ids
        seen_ids.add(rid)

    EXT_RES.mkdir(parents=True, exist_ok=True)
    dnr_path = EXT_RES / "rules_dnr.json"
    dnr_path.write_text(json.dumps(dnr_rules, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    js_payload = {
        "platforms": platforms,
        "globalRemove": global_remove,
        "globalPrefixes": global_prefixes,
        "redirectRules": redirect_rules,
        "platformNamesZh": PLATFORM_NAMES_ZH,
        "platformNamesZhHant": PLATFORM_NAMES_ZH_HANT,
    }
    js_path = EXT_RES / "rules_data.js"
    js_path.write_text(
        "// Auto-generated by scripts/sync_safari_rules.py from TrackingRules*.swift\n"
        f"globalThis.CLEANLINK_RULES = {json.dumps(js_payload, ensure_ascii=False, separators=(',', ':'))};\n",
        encoding="utf-8",
    )
    print(f"Synced {len(platforms)} platforms -> {len(dnr_rules)} DNR rules ({dnr_path.name}, {js_path.name})")


if __name__ == "__main__":
    main()
