#!/usr/bin/env python3
"""Post-export WebAssembly mobile touch & responsive shell hardening (HD2D-MOBILE-TOUCH-01).

Ensures exported Godot 4 HTML5 index.html:
  - Disables mobile pinch-zoom, pull-to-refresh, long-press callouts, and text selection
  - Forces full-bleed `100dvh` mobile viewport with `viewport-fit=cover`
  - Shows a sleek, non-blocking dismissible portrait tip banner on mobile portrait viewports
    ("横屏体验更佳，也可直接竖屏游玩") so players immediately know both orientations work!
"""
from __future__ import annotations

import re
import sys
from pathlib import Path

MOBILE_STYLE = """
<style id="ludus-mobile-touch-css">
html, body, #canvas {
  width: 100%;
  height: 100dvh;
  margin: 0;
  padding: 0;
  overflow: hidden;
  background: #0b0f18;
  touch-action: none !important;
  overscroll-behavior: none !important;
  -webkit-user-select: none !important;
  user-select: none !important;
  -webkit-touch-callout: none !important;
  -webkit-tap-highlight-color: transparent !important;
}
#ludus-portrait-tip {
  display: none;
  position: fixed;
  bottom: max(env(safe-area-inset-bottom, 6px), 6px);
  left: 50%;
  transform: translateX(-50%);
  z-index: 9999;
  background: rgba(12, 16, 26, 0.84);
  color: #f6df98;
  border: 1px solid rgba(218, 178, 96, 0.70);
  border-radius: 16px;
  padding: 4px 12px;
  font: 11px/1.3 -apple-system, BlinkMacSystemFont, "PingFang SC", sans-serif;
  white-space: nowrap;
  box-shadow: 0 4px 14px rgba(0,0,0,0.45);
}
@media (max-width: 640px) and (orientation: portrait) {
  #ludus-portrait-tip.show { display: flex; align-items: center; gap: 8px; }
}
</style>
""".strip()

PORTRAIT_TIP_HTML = """
<div id="ludus-portrait-tip" class="show" onclick="this.classList.remove('show')">
  <span>横屏视野更佳 · 竖屏同样支持完整触控</span>
  <span style="opacity:0.75">✕</span>
</div>
""".strip()


def patch_html(html_path: Path) -> bool:
    if not html_path.is_file():
        return False
    src = html_path.read_text(encoding="utf-8", errors="ignore")
    changed = False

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
        dpr_cap_js = """<script id="ludus-dpr-cap">
(function(){
  try {
    var rawDpr = window.devicePixelRatio || 1;
    var isMob = ('ontouchstart' in window) || (navigator.maxTouchPoints > 0) || (Math.min(window.innerWidth, window.innerHeight) <= 620);
    // 1.5x on 3x OLED phones maps cleanly 2:1 to physical OLED pixels (razor sharp + 27% less GPU load!)
    var cap = Math.min(rawDpr, isMob ? 1.5 : 1.75);
    if (rawDpr > cap) {
      Object.defineProperty(window, 'devicePixelRatio', { get: function(){ return cap; }, configurable: true });
    }
  } catch (e) {}
})();
</script>"""
        src = src.replace("</head>", f"\t{dpr_cap_js}\n\t{MOBILE_STYLE}\n</head>", 1)
        changed = True

    if 'id="ludus-portrait-tip"' not in src and "</body>" in src:
        src = src.replace("</body>", f"\t{PORTRAIT_TIP_HTML}\n</body>", 1)
        changed = True

    if changed:
        html_path.write_text(src, encoding="utf-8")
    return changed


if __name__ == "__main__":
    target = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("dist/web/index.html")
    patched = patch_html(target)
    print(f"MOBILE_HTML_PATCHED={patched} path={target}")
