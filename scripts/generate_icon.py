#!/usr/bin/env python3
"""Generate the Clean Link app icon variants.

Requires rsvg-convert (brew install librsvg).
"""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "CleanLink" / "Assets.xcassets" / "AppIcon.appiconset"

VARIANTS = [
    ("AppIcon.png", "#FFFFFF", "#1E5B4A"),
    ("AppIcon-Dark.png", "#0E0E0E", "#7FD1B0"),
    ("AppIcon-Tinted.png", "#000000", "#F2F2F2"),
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


def find_rsvg() -> str:
    found = shutil.which("rsvg-convert")
    if found:
        return found
    for candidate in ("/opt/homebrew/bin/rsvg-convert", "/opt/homebrew/anaconda3/bin/rsvg-convert"):
        if Path(candidate).exists():
            return candidate
    print("rsvg-convert not found. Install it with: brew install librsvg", file=sys.stderr)
    raise SystemExit(1)


def main() -> None:
    rsvg = find_rsvg()
    OUT.mkdir(parents=True, exist_ok=True)

    for filename, background, foreground in VARIANTS:
        with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as handle:
            handle.write(svg(background, foreground))
            source = Path(handle.name)
        try:
            subprocess.run(
                [
                    rsvg,
                    "-w", "1024",
                    "-h", "1024",
                    "-b", background,
                    "-o", str(OUT / filename),
                    str(source),
                ],
                check=True,
            )
        finally:
            source.unlink(missing_ok=True)
        print(f"wrote {OUT / filename}")


if __name__ == "__main__":
    main()
