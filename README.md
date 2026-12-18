# 《画皮·太原诡夜》 Painted Skin: Taiyuan Nocturne

> **An HD-2D Eastern Gothic Turn-Based JRPG adapted from Pu Songling's Qing-dynasty classic *Liaozhai Zhiyi: The Painted Skin* (`《聊斋志异·画皮》`), built clean-room in Godot 4.8 + Blender 5.1 with `LUDUS-HARNESS v6.7`.**

## Highlights
- **Complete 6-Act Pu Songling Story Arc**: Opening Prologue (`太原雨夜遇姝`) → Taiyuan Dusk Market investigation (`济世堂药铺` / `更夫赵伯`) → Iconic Study Window Peek (`书斋窗纸窥画皮` with smooth 0.45s roof dissolve & candlelit study interior) → Desolate Temple Road (`镇邪火盆夜话` / roaming `纸人灯魅` & `荒坟鬼卒`) → Dual-Form Boss Battle (`胭脂画皮` → **live Phase-2 transformation into `青面獠牙夜叉`**) → Ending Epilogue (`奇丐还心` + `《异史氏曰》`) & Playable Credits.
- **4-Hero Ming-Qing Party & 8 Expressive Dialogue Portraits**: 王生 (Wang Sheng), 陈氏 (Lady Chen), 铁冠道人 (Iron-Crown Daoist), and 市井奇丐 (Mad Beggar Immortal), plus 更夫赵伯, 济世堂周掌柜, and Dual-Form Boss portraits.
- **True-3D Matte Pixel Diorama (`--palette gothic_nocturne`)**: 6 custom Blender 5.1 `.glb` assets with nearest-neighbor pixel textures (`roughness >= 0.96`), curved bowl-leaf cypress & crimson-plum trees, slanted 3D rain streaks, telephoto Tilt-Shift Bokeh DoF (`pitch -26°..-29°`, `FOV 24.5°`), and behind-wall golden rim silhouettes.
- **Desktop Metal 4.0 + Browser WebAssembly Ready**: Zero `Image.load_from_file` / `append_from_file` export hazards (`HD2D-EXPORT-IO-01`), bundled SIL OFL 1.1 calligraphic CJK font (`LXGW ZhenKai GB`), procedural Eastern pentatonic adaptive BGM (`AudioServer.PLAYBACK_TYPE_STREAM`), full Mouse/Keyboard/Gamepad controls, and 3-slot JSON Save/Load.

## Verification Status (Round 2)
- `ludus_v6_triangulation_audit.py --strict`: **PASS** (`0` issues)
- `hd2d_godot_gate.py --strict --commercial`: **PASS** (`0` issues, `0` warnings; `6` `.glb`, `19` `.gd`, `8` portraits)
- Playwright Chromium WebGL live check (`dist/web/index.html`): **`0` console errors**, `0` tofu glyphs, `100%` 3D diorama & portrait rendering

## Running Locally
1. **Desktop (Godot 4.8+)**:
   ```bash
   godot --path godot_project
   ```
2. **WebAssembly Preview Server**:
   ```bash
   godot --headless --path godot_project --export-release "Web" ../dist/web/index.html
   python3 scripts/serve_web_build.py --dir dist/web --host 0.0.0.0 --port 8091
   ```

## Credits & Licensing
- Literary inspiration: *Liaozhai Zhiyi — The Painted Skin* (Pu Songling, public domain).
- Bundled UI font: *LXGW ZhenKai GB* (SIL Open Font License 1.1).
- Built with [CodeEagle/ludus-harness](https://github.com/CodeEagle/ludus-harness) (`v6.7`).
