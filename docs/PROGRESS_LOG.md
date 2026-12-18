# Progress Log (`PROGRESS_LOG.md`)

## Round 1 — Clean-Room Build & First Verification
- Generated North-Star style frame, 4 Ming-Qing hero sprites, Dual-Form Boss (`painted_beauty` + `azure_yaksha`) + 2 ghost sprites, 2 Taiyuan NPC sprites, and 8 expressive bust portraits (`SILH-V60-01` 100% PASS).
- Exported 6 custom `gothic_nocturne` `.glb` assets from Blender 5.1 via `blender_hd2d_asset_foundry.py --palette gothic_nocturne`.

## Round 2 — Art-Director Polish & Strict PASS
- Applied Gurney desaturated ink-slate environment (`adjustment_saturation = 0.68`, `glow_hdr_threshold = 1.08`), cleared parapet/portal occlusions, fixed `paper_wisp` pale-sprite bloom washout, widened battle HUD BP pips, and converted Boss Break shatter to an annular ring burst.
- Codified into `LUDUS-HARNESS v6.7`.

## Round 3 — True 8-Direction Frame Animation, GPU Behind-Wall Silhouette Outline & Story-Driven Dynamic POV
- Added unabridged Pu Songling classic source (`docs/SOURCE_STORY_HUAPI.md`), authored full `docs/GAME_DESIGN_BIBLE.md` and 22-shot `docs/STORYBOARD.md`, and ran Antigravity `claude-opus-5-5-high` literary & storyboard director pass.
- Generated true 5-direction × 4-frame → **8-direction (`S, SW, W, NW, N, NE, E, SE`)** multi-frame pixel walk & idle atlases for all 5 core characters (`wang_sheng`, `lady_chen`, `iron_daoist`, `mad_beggar`, `painted_beauty`), packed cleanly `<= 4096×4096` for WebGL2 with 1px magenta edge despill and `0.0–0.5px` foot drift (`audit/v68_8dir_turnaround_proof.png`).
- Upgraded `shaders/occluded_silhouette.gdshader` + `HD2DAnimatedActor.enable_occluded_silhouette()` to **true GPU depth-tested behind-wall 2px golden outline** (`hint_depth_texture`, cross-renderer Forward+ Reverse-Z & WebGL2 Standard-Z, synced live to every 8-direction frame!).
- Eliminated the artificial 4-hero Act-1 conga line: implemented 6-act dynamic POV & `active_party_ids` (`1` solo Wang Sheng + Act 1 escort `painted_beauty` → `1` solo Wang Sheng Window Peek & Midnight Whisk Terror → **POV switch to `1` solo Lady Chen** → **`2`-hero Act 4B Exorcism Showdown `iron_daoist` + `lady_chen`** → `1` solo Lady Chen Beggar Trial → Heart Restoration + `《异史氏曰》` → Post-Game 4-hero reunion!).
- **Round 3 Verification**:
  - `hd2d_godot_gate.py --strict --commercial`: **PASS** (`0` issues, `0` warnings; `has_8dir_locomotion: true`, `dir8_actors_count: 5`, `oversized_atlases: []`, `has_dynamic_pov: true`, `has_storyboard_doc: true`).
  - `ludus_v6_triangulation_audit.py --strict`: **PASS** (`0` issues).
  - Playwright Chromium WebGL2 (`http://127.0.0.1:8091/index.html`, live `W+A` 8-dir walk behind stone bridge): **`0` console errors**, crisp 2px golden occluded silhouette verified on BOTH Metal 4.0 and WebGL2!
- Codified all universal upgrades into `LUDUS-HARNESS v6.8` (51/51 CI tests PASS).

## Round 4 — Octopath-Grade HD-2D Visual Leap (`LUDUS-HARNESS v7.0`) & Claude Opus 5.5 Cinema Polish
- Generated artist seamless pixel-art textures (rain-wet cobblestones, carved Ming-Qing timber-lattice plaster, curved clay barrel tiles, and moonlit misty mountain/pagoda night horizon) and compiled full 4-map pixel PBR sets (`albedo + _normal + _roughness + _ao`) with selective rain-puddle wetness sheen via `hd2d_pbr_pixel_foundry.py`.
- Upgraded Blender 5.1 foundry to multi-part swept curved-eave architecture (`飞檐翘角`, wooden window mullions, sculpted rounded silk lanterns with tassels) + 2 new prop `.glb` assets (`hd2d_market_stall.glb`, `hd2d_stone_lantern_prop.glb`).
- Upgraded Godot 4.8 rendering with SSAO, Volumetric Fog, cross-renderer additive volumetric light shafts (`volumetric_light_beam.gdshader`), Octopath sparkling reflective pixel water (`hd2d_water.gdshader`), 14 expanding raindrop puddle ripples, 6 low-lying ground mist sheets, shadow-casting hero lanterns, foreground bokeh framing curbs/stone lanterns, and grounded actor contact shadows.
- Overhauled Battle UI to authentic Octopath presentation: top-left mini-portrait turn-order bar, world-space projected floating Boss Shield Crest + color-coded Weakness Pills + HP bar, and diamond BP pips (`◆`/`◇`).
- Integrated Claude Opus 5.5's literary & cinema direction: authentic Pu Songling dialogue revisions (incl. restoring `"恍惚若梦，但觉腹隐痛耳"` before `《异史氏曰》`), torn-paper lattice peephole vignette during `window_peek_climax`, and vermilion-seal silent classical caption cards with BGM ducking.
- **Round 4 Verification**: `hd2d_godot_gate.py --strict --commercial` **PASS (`0` issues, `0` warnings)**, `V70_TRIANGULATION_REPORT_R4.md` **PASS (`0` issues)**, Playwright Chromium WebGL2 (`title` / `act1_market` / `battle`) **`0` console errors**, and `LUDUS-HARNESS v7.0` **53/53 CI tests PASS**.


## Round 5 & 6 — Zero-Invisible-Walls Physics (`HD2D-ENV-BOUNDARY-01`), Mobile Touch (`HD2D-MOBILE-TOUCH-01`), Shader Combat VFX & Reference-Driven Octopath Parity Closed Loop (`LUDUS-HARNESS v7.1–v7.3`)
- **Bridge Crossing, Recessed Canal & Zero Invisible Walls (`HD2D-ENV-BOUNDARY-01`)**:
  - Baked native Godot `-col` / `-colonly` smooth continuous arch deck ramps, stone parapets, building walls, watchtower plinth, and market stalls directly inside Blender 5.1 `.glb` assets (`blender_hd2d_asset_foundry.py`).
  - Completely deleted hand-written `_clamp_walkable_position()` coordinate walls from `taiyuan_market.gd` and `desolate_temple_road.gd`; migrated all overworld heroes to real `CharacterBody3D.move_and_slide()` (`floor_snap_length = 0.38`) over split walkable floor slabs flanking the visible recessed sparkling canal/stream, with `29` (Market) & `26` (Desolate Road) 1:1 coupled visible `StaticBody3D` diegetic barriers (`HD2DPhysicsBoundaryKit.add_diegetic_barrier`) and physical `Area3D` zone exit triggers.
- **Shader-Driven Calligraphic Battle VFX (`HD2D-VFX-SHADER-01`)**:
  - Created `shaders/vfx_slash_arc.gdshader` and `shaders/vfx_impact_ring.gdshader`, replacing legacy blocky cubes/prisms with calligraphic sweeping blade arcs, 4-point impact starbursts, spiraling Daoist talismans, jagged branching 3D celestial lightning bolts, golden octagonal Bagua seal rings, velocity-aligned needle sparks, and annular diamond Break shards.
- **Mobile / Touch Control Compatibility (`HD2D-MOBILE-TOUCH-01`)**:
  - Added universal `HD2DMobileTouchOverlay` (floating 8-dir analog thumbstick + gilded circular `交互`/`队伍`/`菜单`/`古道`/`决战` action cluster, auto-activating on touchscreens/mobile viewports and auto-hiding during title/cutscene/dialogue/battle), enabled `pointing/emulate_mouse_from_touch=true`, added tap-to-advance dialogue + touch shop buttons, and added `scripts/patch_web_mobile.py` (`touch-action: none`, `user-scalable=no`, `viewport-fit=cover`).
- **Claude Opus 5.5 Architectural Review & Reference-Driven Visual Parity Closed Loop (`HD2D-PARITY-LOOP-01`)**:
  - Incorporated Antigravity `agy --model claude-opus-5-5-high` architectural & lighting review (eliminated silent gate passes, tightened SSAO & material RID caching, raised sprite saturation).
  - Executed quantitative 3-iteration closed loop (`hd2d_visual_parity_loop.py`) directly against Octopath Traveler overworld & battle reference frames:
    - **Overworld Diorama**: Loop 0 (`23.1/100`) → Loop 1 (`18.0`, structure built, over-bright fog) → Loop 2 (`4.7`, shadows too deep) → **Loop 3 (`90.0/100 PASS`)** with 4-tier sunlit morning village terraces, hilltop pagoda & 16-tree pine skyline, cloudy dawn sky, warm backlit shoji lattice windows, lush wall-seam wildflowers, and strong telephoto tilt-shift Bokeh DoF (`4.55×`).
    - **Boss Battle Stage & Frameless UI**: Loop 0 (`81.0`, weak vignette `1.45`) → Loop 1 (`26.1`, back cliff too dark) → Loop 2 (`65.6`) → **Loop 3 (`88.0/100 PASS`)** with monumental blue-grey cavern temple cliff wall, hanging stalactites, roaring multi-tongue braziers, blurred rocky foreground sill, towering 4.45m crackling Phase-2 Yaksha, and authentic frameless diamond Turn Bar + right-side HP/SP/BP + floating world-space sapphire Shield/Weakness crest.
- **Verification**: `hd2d_godot_gate.py --strict --commercial` **PASS (`0` issues, `0` warnings; `has_zero_invisible_walls_physics: true`, `has_mobile_touch_support: true`, `has_shader_combat_vfx: true`)**, Playwright Desktop + Mobile WebGL2 **`0` console errors**, and `LUDUS-HARNESS v7.3` **58/58 CI tests PASS**.
