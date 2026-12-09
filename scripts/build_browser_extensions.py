#!/usr/bin/env python3
"""Build and validate Chrome and Firefox MV3 extension bundles from shared Safari resources."""

from __future__ import annotations

import json
import shutil
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SAFARI_RES = ROOT / "CleanLinkSafariExtension" / "Resources"
BROWSER_EXT_DIR = ROOT / "browser-extensions"
DIST_DIR = ROOT / "dist"

SHARED_FILES = [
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
]
SHARED_DIRS = ["images", "_locales"]


def load_json(path: Path) -> object:
    with path.open("r", encoding="utf-8") as fh:
        return json.load(fh)


def validate_manifest(manifest_path: Path, target: str) -> dict:
    """Validate common anti-fingerprinting constraints and target-specific MV3 fields."""
    manifest = load_json(manifest_path)
    if not isinstance(manifest, dict):
        raise ValueError(f"{manifest_path}: manifest must be a JSON object")

    if manifest.get("manifest_version") != 3:
        raise ValueError(f"{manifest_path}: manifest_version must be 3")

    if "web_accessible_resources" in manifest:
        raise ValueError(f"{manifest_path}: web_accessible_resources must NOT be present")

    permissions = manifest.get("permissions", [])
    optional_permissions = manifest.get("optional_permissions", [])
    if "declarativeNetRequestFeedback" in permissions or "declarativeNetRequestFeedback" in optional_permissions:
        raise ValueError(f"{manifest_path}: declarativeNetRequestFeedback must NOT be present")

    for required_perm in ("declarativeNetRequest", "webNavigation", "storage", "tabs", "activeTab", "contextMenus"):
        if required_perm not in permissions:
            raise ValueError(f"{manifest_path}: missing required permission {required_perm!r}")

    options_ui = manifest.get("options_ui", {})
    if options_ui.get("page") != "options.html":
        raise ValueError(f"{manifest_path}: options_ui.page must be 'options.html'")

    dnr = manifest.get("declarative_net_request", {})
    rule_resources = dnr.get("rule_resources", [])
    if not rule_resources or rule_resources[0].get("path") != "rules_dnr.json":
        raise ValueError(f"{manifest_path}: invalid declarative_net_request.rule_resources")

    background = manifest.get("background", {})
    if target == "chrome":
        if background.get("service_worker") != "background.js":
            raise ValueError(f"{manifest_path}: Chrome background.service_worker must be 'background.js'")
        if manifest.get("minimum_chrome_version") != "110":
            raise ValueError(f"{manifest_path}: Chrome minimum_chrome_version must be '110'")
    elif target == "firefox":
        if background.get("scripts") != ["rules_data.js", "cleaner.js", "background.js"]:
            raise ValueError(f"{manifest_path}: Firefox background.scripts mismatch")
        if "persistent" in background:
            raise ValueError(f"{manifest_path}: Firefox MV3 background must not specify persistent")
        gecko = manifest.get("browser_specific_settings", {}).get("gecko", {})
        if gecko.get("id") != "cleanlink@zhuziming.com":
            raise ValueError(f"{manifest_path}: Firefox gecko.id mismatch")
        if gecko.get("data_collection_permissions", {}).get("required") != ["none"]:
            raise ValueError(f"{manifest_path}: Firefox data_collection_permissions.required must be ['none']")
    elif target == "safari":
        if background.get("scripts") != ["rules_data.js", "cleaner.js", "background.js"]:
            raise ValueError(f"{manifest_path}: Safari background.scripts mismatch")
    else:
        raise ValueError(f"Unsupported target: {target}")

    return manifest


def validate_dnr_rules(dnr_path: Path) -> list[dict]:
    """Ensure every DNR rule restricts resourceTypes strictly to ['main_frame']."""
    rules = load_json(dnr_path)
    if not isinstance(rules, list) or not rules:
        raise ValueError(f"{dnr_path}: rules_dnr.json must be a non-empty list")

    seen_ids: set[int] = set()
    for rule in rules:
        rule_id = rule.get("id")
        if not isinstance(rule_id, int) or rule_id <= 0:
            raise ValueError(f"{dnr_path}: invalid rule id {rule_id!r}")
        if rule_id in seen_ids:
            raise ValueError(f"{dnr_path}: duplicate rule id {rule_id}")
        seen_ids.add(rule_id)

        resource_types = rule.get("condition", {}).get("resourceTypes")
        if resource_types != ["main_frame"]:
            raise ValueError(
                f"{dnr_path}: rule {rule_id} resourceTypes must be ['main_frame'], got {resource_types!r}"
            )
    return rules


def build_target(target: str) -> tuple[Path, Path, int]:
    """Copy shared resources and target manifest into dist/<target> and package a zip."""
    manifest_src = BROWSER_EXT_DIR / target / "manifest.json"
    manifest = validate_manifest(manifest_src, target)
    version = manifest["version"]

    out_dir = DIST_DIR / target
    if out_dir.exists():
        shutil.rmtree(out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    for rel_file in SHARED_FILES:
        src = SAFARI_RES / rel_file
        if not src.is_file():
            raise FileNotFoundError(f"Missing shared extension file: {src}")
        shutil.copy2(src, out_dir / rel_file)

    for rel_dir in SHARED_DIRS:
        src_dir = SAFARI_RES / rel_dir
        if not src_dir.is_dir():
            raise FileNotFoundError(f"Missing shared extension directory: {src_dir}")
        shutil.copytree(
            src_dir,
            out_dir / rel_dir,
            ignore=shutil.ignore_patterns(".DS_Store"),
        )

    shutil.copy2(manifest_src, out_dir / "manifest.json")

    zip_path = DIST_DIR / f"puralink-{target}-{version}.zip"
    if zip_path.exists():
        zip_path.unlink()

    files = sorted(
        p for p in out_dir.rglob("*") if p.is_file() and p.name != ".DS_Store"
    )
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        for file_path in files:
            arcname = file_path.relative_to(out_dir).as_posix()
            zf.write(file_path, arcname)

    return out_dir, zip_path, len(files)


def main() -> None:
    validate_manifest(SAFARI_RES / "manifest.json", "safari")
    rules = validate_dnr_rules(SAFARI_RES / "rules_dnr.json")

    DIST_DIR.mkdir(parents=True, exist_ok=True)
    for target in ("chrome", "firefox"):
        out_dir, zip_path, count = build_target(target)
        print(
            f"Built {target}: {out_dir.relative_to(ROOT)} ({count} files) "
            f"-> {zip_path.relative_to(ROOT)} ({zip_path.stat().st_size} bytes)"
        )

    print(f"Validated 3 manifests (safari, chrome, firefox) and {len(rules)} main_frame-only DNR rules.")


if __name__ == "__main__":
    main()
