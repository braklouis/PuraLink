#!/usr/bin/env python3
"""Generate Safari Web Extension icons and monochrome toolbar icons."""

from __future__ import annotations

import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "CleanLinkSafariExtension" / "Resources" / "images"


def app_svg(background: str, foreground: str) -> str:
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <rect width="1024" height="1024" rx="224" ry="224" fill="{background}"/>
  <g transform="rotate(-45 512 512)">
    <rect x="232" y="382" width="560" height="260" rx="130" ry="130"
          fill="none" stroke="{foreground}" stroke-width="64"/>
    <rect x="484" y="240" width="56" height="544" fill="{background}"/>
  </g>
</svg>
"""


def toolbar_svg() -> str:
    return """<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
  <defs>
    <mask id="cut">
      <rect width="128" height="128" fill="#ffffff"/>
      <g transform="rotate(-45 64 64)">
        <rect x="59" y="16" width="10" height="96" fill="#000000"/>
      </g>
    </mask>
  </defs>
  <g transform="rotate(-45 64 64)" mask="url(#cut)">
    <rect x="22" y="45" width="84" height="38" rx="19" ry="19"
          fill="none" stroke="#000000" stroke-width="11"/>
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
    print("rsvg-convert not found", file=sys.stderr)
    raise SystemExit(1)


def render(rsvg: str, svg_text: str, size: int, dest: Path, bg: str | None = None) -> None:
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False) as handle:
        handle.write(svg_text)
        source = Path(handle.name)
    try:
        cmd = [rsvg, "-w", str(size), "-h", str(size), "-o", str(dest)]
        if bg:
            cmd.extend(["-b", bg])
        cmd.append(str(source))
        subprocess.run(cmd, check=True)
    finally:
        source.unlink(missing_ok=True)


def main() -> None:
    rsvg = find_rsvg()
    OUT.mkdir(parents=True, exist_ok=True)

    app_icon_svg = app_svg("#FFFFFF", "#C2410C")
    for size in (48, 96, 128, 256):
        render(rsvg, app_icon_svg, size, OUT / f"icon-{size}.png")

    tb_svg = toolbar_svg()
    for size in (32, 64):
        render(rsvg, tb_svg, size, OUT / f"toolbar-icon-{size}.png")

    print(f"Generated Safari extension icons in {OUT}")


if __name__ == "__main__":
    main()
