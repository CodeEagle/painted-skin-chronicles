#!/usr/bin/env python3
"""Post-export WebAssembly mobile touch hardening (HD2D-MOBILE-TOUCH-01).

Ensures exported Godot 4 HTML5 index.html disables mobile pinch-zoom, pull-to-refresh,
long-press callouts, and text selection while enabling safe-area viewport-fit=cover
so iOS Safari and Android Chrome play smoothly with the virtual analog thumbstick.
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

MOBILE_STYLE = """
<style id="ludus-mobile-touch-css">
html, body, #canvas {
  touch-action: none !important;
  overscroll-behavior: none !important;
  -webkit-user-select: none !important;
  user-select: none !important;
  -webkit-touch-callout: none !important;
  -webkit-tap-highlight-color: transparent !important;
}
</style>
""".strip()


def patch_html(html_path: Path) -> bool:
    if not html_path.is_file():
        return False
    src = html_path.read_text(encoding="utf-8", errors="ignore")
    changed = False

    # Harden viewport meta tag for mobile landscape/portrait touch play
    vp_meta = '<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover">'
    if re.search(r'<meta\s+name=["\']viewport["\'][^>]*>', src, re.IGNORECASE):
        new_src = re.sub(r'<meta\s+name=["\']viewport["\'][^>]*>', vp_meta, src, count=1, flags=re.IGNORECASE)
        if new_src != src:
            src = new_src
            changed = True
    elif "</head>" in src:
        src = src.replace("</head>", f"\t{vp_meta}\n</head>", 1)
        changed = True

    if 'id="ludus-mobile-touch-css"' not in src and "</head>" in src:
        src = src.replace("</head>", f"\t{MOBILE_STYLE}\n</head>", 1)
        changed = True

    if changed:
        html_path.write_text(src, encoding="utf-8")
    return changed


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("dist/web/index.html")
    patched = patch_html(target)
    print(f"MOBILE_HTML_PATCHED={patched} path={target}")
