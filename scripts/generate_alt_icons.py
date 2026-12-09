#!/usr/bin/env python3
"""Generate CleanLink's alternate app icons (Light/Dark/Tinted) and adaptive picker previews.

Requires rsvg-convert (brew install librsvg).
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS = ROOT / "CleanLink" / "Assets.xcassets"

APPICON_CONTENTS = {
    "images": [
        {
            "filename": "icon.png",
            "idiom": "universal",
            "platform": "ios",
            "size": "1024x1024",
        },
        {
            "appearances": [
                {
                    "appearance": "luminosity",
                    "value": "dark",
                }
            ],
            "filename": "icon-dark.png",
            "idiom": "universal",
            "platform": "ios",
            "size": "1024x1024",
        },
        {
            "appearances": [
                {
                    "appearance": "luminosity",
                    "value": "tinted",
                }
            ],
            "filename": "icon-tinted.png",
            "idiom": "universal",
            "platform": "ios",
            "size": "1024x1024",
        },
    ],
    "info": {
        "author": "xcode",
        "version": 1,
    },
}

PREVIEW_CONTENTS = {
    "images": [
        {
            "filename": "preview.png",
            "idiom": "universal",
        },
        {
            "appearances": [
                {
                    "appearance": "luminosity",
                    "value": "dark",
                }
            ],
            "filename": "preview-dark.png",
            "idiom": "universal",
        },
    ],
    "info": {
        "author": "xcode",
        "version": 1,
    },
}

PRIDE_STRIPES = [
    "#E40303",  # Red
    "#FF8C00",  # Orange
    "#FFED00",  # Yellow
    "#008026",  # Green
    "#24408E",  # Blue
    "#732982",  # Violet
]


@dataclass(frozen=True)
class IconVariant:
    name: str
    light_bg: str
    dark_bg: str
    generate_appicon: bool = True


VARIANTS: list[IconVariant] = [
    IconVariant("Classic", "#FFFFFF", "#0E0E0E", generate_appicon=False),
    IconVariant("Obsidian", "#111114", "#0C0C0F"),
    IconVariant("Emerald", "#064E3B", "#0B1512"),
    IconVariant("Indigo", "#1E1B4B", "#0E0F17"),
    IconVariant("Glass", "#E2E8F0", "#111318"),
    IconVariant("Paper", "#F6F4EC", "#141312"),
    IconVariant("Sunset", "#C2410C", "#130F0E"),
    IconVariant("Mono", "#000000", "#0E0E10"),
    IconVariant("Pride", "#FFFFFF", "#111114"),
]


def find_rsvg() -> str:
    found = shutil.which("rsvg-convert")
    if found:
        return found
    for candidate in ("/opt/homebrew/bin/rsvg-convert", "/opt/homebrew/anaconda3/bin/rsvg-convert"):
        if Path(candidate).exists():
            return candidate
    print("rsvg-convert not found. Install it with: brew install librsvg", file=sys.stderr)
    raise SystemExit(1)


def broken_link_mask(cut_id: str = "cut", cut_width: int = 56, cut_angle: float = 0.0) -> str:
    angle_attr = f' transform="rotate({cut_angle} 512 512)"' if cut_angle else ""
    half = cut_width / 2
    x = 512 - half
    return f"""    <mask id="{cut_id}">
      <rect width="1024" height="1024" fill="#FFFFFF"/>
      <g{angle_attr}>
        <rect x="{x:.1f}" y="180" width="{cut_width}" height="664" fill="#000000"/>
      </g>
    </mask>"""


def build_tinted_svg(name: str) -> str:
    cut_width = 56
    cut_angle = 0.0
    stroke_width = 64

    if name == "Obsidian":
        cut_width = 60
        cut_angle = -12.0
    elif name == "Glass":
        cut_width = 58
    elif name == "Paper":
        cut_width = 68
    elif name == "Sunset":
        cut_width = 58
    elif name == "Mono":
        cut_width = 52
        stroke_width = 40

    extra = ""
    if name == "Obsidian":
        extra = """
    <g transform="rotate(-12 512 512)">
      <line x1="512" y1="292" x2="512" y2="732"
            stroke="#F2F2F2" stroke-width="5" stroke-linecap="round" stroke-opacity="0.38"/>
    </g>"""
    elif name == "Paper":
        extra = """
    <line x1="512" y1="296" x2="512" y2="728"
          stroke="#F2F2F2" stroke-width="16" stroke-linecap="round" stroke-opacity="0.72"/>"""

    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
{broken_link_mask(f"cut-tinted-{name.lower()}", cut_width=cut_width, cut_angle=cut_angle)}
  </defs>
  <rect width="1024" height="1024" fill="#000000"/>
  <g transform="rotate(-45 512 512)">
    <g mask="url(#cut-tinted-{name.lower()})">
      <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
            fill="none" stroke="#F2F2F2" stroke-width="{stroke_width}"/>
    </g>{extra}
  </g>
</svg>
"""


def build_pride_svg(background: str) -> str:
    # Rotated broken-link capsule spans y = 243.9..780.1 (536.2px total height).
    y_start = 243.9
    stripe_height = (780.1 - y_start) / len(PRIDE_STRIPES)
    stripes = []
    for idx, color in enumerate(PRIDE_STRIPES):
        y = y_start + idx * stripe_height
        # Overlap adjacent stripes by 0.6px to prevent subpixel hairlines when downsampled.
        h = stripe_height + (0.6 if idx < len(PRIDE_STRIPES) - 1 else 0.0)
        stripes.append(f'    <rect x="200" y="{y:.2f}" width="624" height="{h:.2f}" fill="{color}"/>')
    stripes_svg = "\n".join(stripes)

    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <mask id="pride-link-mask">
      <rect width="1024" height="1024" fill="#000000"/>
      <g transform="rotate(-45 512 512)">
        <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
              fill="none" stroke="#FFFFFF" stroke-width="64"/>
        <rect x="484" y="180" width="56" height="664" fill="#000000"/>
      </g>
    </mask>
  </defs>
  <rect width="1024" height="1024" fill="{background}"/>
  <g mask="url(#pride-link-mask)">
{stripes_svg}
  </g>
</svg>
"""


def build_svg(name: str, appearance: str) -> str:
    if appearance == "tinted":
        return build_tinted_svg(name)

    dark = appearance == "dark"

    if name == "Classic":
        bg = "#0E0E0E" if dark else "#FFFFFF"
        fg = "#FF9E6B" if dark else "#C2410C"
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
{broken_link_mask("cut-classic", cut_width=56)}
  </defs>
  <rect width="1024" height="1024" fill="{bg}"/>
  <g transform="rotate(-45 512 512)" mask="url(#cut-classic)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="{fg}" stroke-width="64"/>
  </g>
</svg>
"""

    if name == "Obsidian":
        bg = "#0C0C0F" if dark else "#111114"
        glow_stop = "#FDBA74" if dark else "#FB923C"
        fg = "#FDBA74" if dark else "#FB923C"
        glow_opacity = "0.26" if dark else "0.22"
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="obs-glow" cx="50%" cy="50%" r="55%">
      <stop offset="0%" stop-color="{glow_stop}" stop-opacity="{glow_opacity}"/>
      <stop offset="55%" stop-color="#EA580C" stop-opacity="0.07"/>
      <stop offset="100%" stop-color="{bg}" stop-opacity="0"/>
    </radialGradient>
{broken_link_mask("cut-obsidian", cut_width=60, cut_angle=-12.0)}
  </defs>
  <rect width="1024" height="1024" fill="{bg}"/>
  <rect width="1024" height="1024" fill="url(#obs-glow)"/>
  <g transform="rotate(-45 512 512)">
    <g mask="url(#cut-obsidian)">
      <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
            fill="none" stroke="#EA580C" stroke-width="92" stroke-opacity="0.20"/>
      <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
            fill="none" stroke="{fg}" stroke-width="76" stroke-opacity="0.30"/>
      <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
            fill="none" stroke="{fg}" stroke-width="64"/>
    </g>
    <g transform="rotate(-12 512 512)">
      <line x1="512" y1="292" x2="512" y2="732"
            stroke="#FED7AA" stroke-width="5" stroke-linecap="round" stroke-opacity="0.36"/>
    </g>
  </g>
</svg>
"""

    if name == "Emerald":
        bg = "#0B1512" if dark else "#064E3B"
        sheen_color = "#065F46" if dark else "#059669"
        sheen_opacity = "0.34" if dark else "0.28"
        fg = "#4ADE80" if dark else "#34D399"
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="em-sheen" cx="35%" cy="25%" r="75%">
      <stop offset="0%" stop-color="{sheen_color}" stop-opacity="{sheen_opacity}"/>
      <stop offset="100%" stop-color="{bg}" stop-opacity="0"/>
    </radialGradient>
{broken_link_mask("cut-emerald", cut_width=56)}
  </defs>
  <rect width="1024" height="1024" fill="{bg}"/>
  <rect width="1024" height="1024" fill="url(#em-sheen)"/>
  <g transform="rotate(-45 512 512)" mask="url(#cut-emerald)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="{fg}" stroke-width="64"/>
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="#A7F3D0" stroke-width="10" stroke-opacity="0.28"/>
  </g>
</svg>
"""

    if name == "Indigo":
        bg = "#0E0F17" if dark else "#1E1B4B"
        depth_color = "#312E81" if dark else "#3730A3"
        depth_opacity = "0.42" if dark else "0.38"
        fg = "#A5B4FC" if dark else "#818CF8"
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="ind-depth" cx="50%" cy="35%" r="70%">
      <stop offset="0%" stop-color="{depth_color}" stop-opacity="{depth_opacity}"/>
      <stop offset="100%" stop-color="{bg}" stop-opacity="0"/>
    </radialGradient>
{broken_link_mask("cut-indigo", cut_width=56)}
  </defs>
  <rect width="1024" height="1024" fill="{bg}"/>
  <rect width="1024" height="1024" fill="url(#ind-depth)"/>
  <g transform="rotate(-45 512 512)" mask="url(#cut-indigo)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="{fg}" stroke-width="64"/>
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="#E0E7FF" stroke-width="8" stroke-opacity="0.30"/>
  </g>
</svg>
"""

    if name == "Glass":
        bg_top = "#181B22" if dark else "#F8FAFC"
        bg_bottom = "#111318" if dark else "#E2E8F0"
        frost_color = "#94A3B8" if dark else "#FFFFFF"
        frost_opacity = "0.14" if dark else "0.85"
        fg = "#FB923C" if dark else "#C2410C"
        fg_opacity = "0.86" if dark else "0.80"
        spec_opacity_a = "0.58" if dark else "0.82"
        spec_opacity_b = "0.45" if dark else "0.65"
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="glass-bg" x1="0" y1="0" x2="1024" y2="1024" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="{bg_top}"/>
      <stop offset="100%" stop-color="{bg_bottom}"/>
    </linearGradient>
    <radialGradient id="glass-frost" cx="28%" cy="22%" r="65%">
      <stop offset="0%" stop-color="{frost_color}" stop-opacity="{frost_opacity}"/>
      <stop offset="100%" stop-color="{frost_color}" stop-opacity="0"/>
    </radialGradient>
{broken_link_mask("cut-glass", cut_width=58)}
  </defs>
  <rect width="1024" height="1024" fill="url(#glass-bg)"/>
  <rect width="1024" height="1024" fill="url(#glass-frost)"/>
  <g transform="rotate(-45 512 512)" mask="url(#cut-glass)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="{fg}" stroke-width="68" stroke-opacity="0.18"/>
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="{fg}" stroke-width="64" stroke-opacity="{fg_opacity}"/>
    <path d="M 304 422 A 118 118 0 0 1 362 394 L 460 394"
          fill="none" stroke="#FFFFFF" stroke-width="12" stroke-linecap="round" stroke-opacity="{spec_opacity_a}"/>
    <path d="M 564 394 L 662 394 A 118 118 0 0 1 756 446"
          fill="none" stroke="#FFFFFF" stroke-width="10" stroke-linecap="round" stroke-opacity="{spec_opacity_b}"/>
  </g>
</svg>
"""

    if name == "Paper":
        bg = "#141312" if dark else "#F6F4EC"
        tone_a = "#1C1A18" if dark else "#FAF8F2"
        tone_b = "#0D0C0B" if dark else "#EAE5D5"
        fg = "#F3EFE6" if dark else "#1F2937"
        cut_accent = "#FB923C" if dark else "#C2410C"
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="paper-tone" cx="50%" cy="45%" r="72%">
      <stop offset="0%" stop-color="{tone_a}" stop-opacity="0.65"/>
      <stop offset="100%" stop-color="{tone_b}" stop-opacity="0.35"/>
    </radialGradient>
{broken_link_mask("cut-paper", cut_width=68)}
  </defs>
  <rect width="1024" height="1024" fill="{bg}"/>
  <rect width="1024" height="1024" fill="url(#paper-tone)"/>
  <g transform="rotate(-45 512 512)">
    <g mask="url(#cut-paper)">
      <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
            fill="none" stroke="{fg}" stroke-width="64"/>
    </g>
    <line x1="512" y1="296" x2="512" y2="728"
          stroke="{cut_accent}" stroke-width="18" stroke-linecap="round"/>
  </g>
</svg>
"""

    if name == "Sunset":
        if dark:
            return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <radialGradient id="sunset-ember" cx="35%" cy="30%" r="70%">
      <stop offset="0%" stop-color="#9A3412" stop-opacity="0.45"/>
      <stop offset="100%" stop-color="#130F0E" stop-opacity="0"/>
    </radialGradient>
    <linearGradient id="sunset-fg" x1="232" y1="382" x2="792" y2="642" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#FDBA74"/>
      <stop offset="100%" stop-color="#FB923C"/>
    </linearGradient>
{broken_link_mask("cut-sunset-dark", cut_width=58)}
  </defs>
  <rect width="1024" height="1024" fill="#130F0E"/>
  <rect width="1024" height="1024" fill="url(#sunset-ember)"/>
  <g transform="rotate(-45 512 512)" mask="url(#cut-sunset-dark)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="url(#sunset-fg)" stroke-width="64"/>
  </g>
</svg>
"""
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="sunset-bg" x1="0" y1="0" x2="1024" y2="1024" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="#EA580C"/>
      <stop offset="100%" stop-color="#C2410C"/>
    </linearGradient>
    <radialGradient id="sunset-warm" cx="25%" cy="20%" r="65%">
      <stop offset="0%" stop-color="#FB923C" stop-opacity="0.32"/>
      <stop offset="100%" stop-color="#C2410C" stop-opacity="0"/>
    </radialGradient>
{broken_link_mask("cut-sunset", cut_width=58)}
  </defs>
  <rect width="1024" height="1024" fill="url(#sunset-bg)"/>
  <rect width="1024" height="1024" fill="url(#sunset-warm)"/>
  <g transform="rotate(-45 512 512)" mask="url(#cut-sunset)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="#FFFFFF" stroke-width="64"/>
  </g>
</svg>
"""

    if name == "Mono":
        bg = "#0E0E10" if dark else "#000000"
        fg = "#F8FAFC" if dark else "#FFFFFF"
        return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
{broken_link_mask("cut-mono", cut_width=52)}
  </defs>
  <rect width="1024" height="1024" fill="{bg}"/>
  <g transform="rotate(-45 512 512)" mask="url(#cut-mono)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="{fg}" stroke-width="40"/>
  </g>
</svg>
"""

    if name == "Pride":
        return build_pride_svg("#111114" if dark else "#FFFFFF")

    raise ValueError(f"Unknown icon variant: {name}")


def render_png(rsvg: str, svg_text: str, size: int, bg: str, dest: Path) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as handle:
        handle.write(svg_text)
        source = Path(handle.name)
    try:
        subprocess.run(
            [
                rsvg,
                "-w", str(size),
                "-h", str(size),
                "-b", bg,
                "-o", str(dest),
                str(source),
            ],
            check=True,
        )
    finally:
        source.unlink(missing_ok=True)


def write_json(path: Path, payload: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")


def main() -> None:
    rsvg = find_rsvg()
    ASSETS.mkdir(parents=True, exist_ok=True)

    for variant in VARIANTS:
        light_svg = build_svg(variant.name, "light")
        dark_svg = build_svg(variant.name, "dark")
        tinted_svg = build_svg(variant.name, "tinted")

        if variant.generate_appicon:
            appicon_dir = ASSETS / f"AppIcon-{variant.name}.appiconset"
            render_png(rsvg, light_svg, 1024, variant.light_bg, appicon_dir / "icon.png")
            render_png(rsvg, dark_svg, 1024, variant.dark_bg, appicon_dir / "icon-dark.png")
            render_png(rsvg, tinted_svg, 1024, "#000000", appicon_dir / "icon-tinted.png")
            write_json(appicon_dir / "Contents.json", APPICON_CONTENTS)
            print(f"wrote {appicon_dir} (light/dark/tinted)")

        preview_dir = ASSETS / f"IconPreview-{variant.name}.imageset"
        render_png(rsvg, light_svg, 256, variant.light_bg, preview_dir / "preview.png")
        render_png(rsvg, dark_svg, 256, variant.dark_bg, preview_dir / "preview-dark.png")
        write_json(preview_dir / "Contents.json", PREVIEW_CONTENTS)
        print(f"wrote {preview_dir} (light/dark)")


if __name__ == "__main__":
    main()
