#!/usr/bin/env python3
"""Generate the Clean Link app icon variants for iOS and macOS.

Requires rsvg-convert (brew install librsvg).
"""

from __future__ import annotations

import json
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "CleanLink" / "Assets.xcassets" / "AppIcon.appiconset"

IOS_VARIANTS = [
    ("AppIcon.png", "#FFFFFF", "#C2410C"),
    ("AppIcon-Dark.png", "#0E0E0E", "#FF9E6B"),
    ("AppIcon-Tinted.png", "#000000", "#F2F2F2"),
]

MAC_SIZES = [16, 32, 64, 128, 256, 512, 1024]

MAC_ENTRIES = [
    ("16x16", "1x", "AppIcon-mac-16.png"),
    ("16x16", "2x", "AppIcon-mac-32.png"),
    ("32x32", "1x", "AppIcon-mac-32.png"),
    ("32x32", "2x", "AppIcon-mac-64.png"),
    ("128x128", "1x", "AppIcon-mac-128.png"),
    ("128x128", "2x", "AppIcon-mac-256.png"),
    ("256x256", "1x", "AppIcon-mac-256.png"),
    ("256x256", "2x", "AppIcon-mac-512.png"),
    ("512x512", "1x", "AppIcon-mac-512.png"),
    ("512x512", "2x", "AppIcon-mac-1024.png"),
]


def svg(background: str, foreground: str) -> str:
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <rect width="1024" height="1024" fill="{background}"/>
  <g transform="rotate(-45 512 512)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="{foreground}" stroke-width="64"/>
    <rect x="484" y="-512" width="56" height="2048" fill="{background}"/>
  </g>
</svg>
"""


def mac_svg(background: str = "#FFFFFF", foreground: str = "#C2410C") -> str:
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <filter id="mac-shadow" x="-15%" y="-15%" width="130%" height="135%">
      <feDropShadow dx="0" dy="14" stdDeviation="18" flood-color="#000000" flood-opacity="0.16"/>
    </filter>
    <mask id="mac-cut">
      <rect width="1024" height="1024" fill="#FFFFFF"/>
      <rect x="484" y="180" width="56" height="664" fill="#000000"/>
    </mask>
  </defs>
  <rect x="100" y="100" width="824" height="824" rx="185" ry="185"
        fill="{background}" filter="url(#mac-shadow)"/>
  <rect x="101" y="101" width="822" height="822" rx="184" ry="184"
        fill="none" stroke="#000000" stroke-opacity="0.08" stroke-width="2"/>
  <g transform="translate(512 512) scale(0.8046875) translate(-512 -512)">
    <g transform="rotate(-45 512 512)" mask="url(#mac-cut)">
      <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
            fill="none" stroke="{foreground}" stroke-width="64"/>
    </g>
  </g>
</svg>
"""


def build_contents_json() -> dict:
    images: list[dict] = [
        {
            "filename": "AppIcon.png",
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
            "filename": "AppIcon-Dark.png",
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
            "filename": "AppIcon-Tinted.png",
            "idiom": "universal",
            "platform": "ios",
            "size": "1024x1024",
        },
    ]

    for size_str, scale, filename in MAC_ENTRIES:
        images.append(
            {
                "filename": filename,
                "idiom": "mac",
                "scale": scale,
                "size": size_str,
            }
        )

    return {
        "images": images,
        "info": {
            "author": "xcode",
            "version": 1,
        },
    }


def find_rsvg() -> str:
    found = shutil.which("rsvg-convert")
    if found:
        return found
    for candidate in ("/opt/homebrew/bin/rsvg-convert", "/opt/homebrew/anaconda3/bin/rsvg-convert"):
        if Path(candidate).exists():
            return candidate
    print("rsvg-convert not found. Install it with: brew install librsvg", file=sys.stderr)
    raise SystemExit(1)


def render_svg(rsvg: str, svg_text: str, size: int, dest: Path, background: str | None = None) -> None:
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as handle:
        handle.write(svg_text)
        source = Path(handle.name)
    try:
        cmd = [
            rsvg,
            "-w", str(size),
            "-h", str(size),
        ]
        if background is not None:
            cmd.extend(["-b", background])
        cmd.extend(["-o", str(dest), str(source)])
        subprocess.run(cmd, check=True)
    finally:
        source.unlink(missing_ok=True)


def main() -> None:
    rsvg = find_rsvg()
    OUT.mkdir(parents=True, exist_ok=True)

    for filename, background, foreground in IOS_VARIANTS:
        render_svg(rsvg, svg(background, foreground), 1024, OUT / filename, background=background)
        print(f"wrote {OUT / filename}")

    mac_icon_svg = mac_svg()
    for size in MAC_SIZES:
        filename = f"AppIcon-mac-{size}.png"
        render_svg(rsvg, mac_icon_svg, size, OUT / filename)
        print(f"wrote {OUT / filename}")

    contents_path = OUT / "Contents.json"
    contents_path.write_text(json.dumps(build_contents_json(), indent=2) + "\n", encoding="utf-8")
    print(f"wrote {contents_path}")


if __name__ == "__main__":
    main()
