# 《画皮·太原诡夜 / Painted Skin: Taiyuan Nocturne》 — Cinematic Shot-by-Shot Storyboard (`STORYBOARD.md`)

> **Scope**: 22 Sequential Storyboard Shots (`S01`–`S22`) covering **Acts 1–6** in strict fidelity to Pu Songling's *Liaozhai Zhiyi: The Painted Skin* (《聊斋志异·画皮》).  
> **Technical Anchors**: `HD2DCameraRig` (`-29.0°` pitch, `24.5°` FOV, Tilt-Shift Bokeh DoF) · `ART_BIBLE.json` (`#131A26` Ink Slate, `#D95338` Lantern Vermilion, `#F2A74B` Candle Amber, `#46E6B4` Ghost Emerald) · `HD2D-8DIR-01` (`s, sw, w, nw, n, ne, e, se`) · `AdaptiveBGM` & `AudioSynth`.

---

## Master Shot Index (`S01`–`S22`)

| Shot | Act | Scene Title | Active Party Roster | Zone |
| :--- | :--- | :--- | :--- | :--- |
| **S01** | Act 1 | Dawn Mist Walk (`太原早行`) | `["wang_sheng"]` | `market` (Dawn) |
| **S02** | Act 1 | The Weeping Crimson Beauty (`遇姝抱襆`) | `["wang_sheng"]` + Escort `painted_beauty` | `market` (Dawn) |
| **S03** | Act 1 | Sheltering in the Secret Study (`携归匿斋`) | `["wang_sheng"]` + Escort `painted_beauty` | `market` (Study) |
| **S04** | Act 1 | Lady Chen's Quiet Warning (`妻陈劝遣`) | `["wang_sheng"]` | `market` (Courtyard) |
| **S05** | Act 2 | Twilight Lanterns & No Shadow (`暮市无影`) | `["wang_sheng"]` | `market` (Dusk) |
| **S06** | Act 2 | Iron-Crown Daoist's Warning (`道士示警`) | `["wang_sheng"]` | `market` (Plaza) |
| **S07** | Act 2 | Bolted Gate & Scaling the Wall (`门杜逾垣`) | `["wang_sheng"]` | `market` (Study Wall) |
| **S08** | Act 2 | Lattice Peek — Green Yaksha Painting Skin (`窗窥画皮`) | `["wang_sheng"]` (POV Witness) | `market` (Study Window) |
| **S09** | Act 3 | Flight in Terror Along Desolate Road (`兽伏奔郊`) | `["wang_sheng"]` | `road` |
| **S10** | Act 3 | Kneeling for the Exorcism Fly-Whisk (`长跪求拂`) | `["wang_sheng"]` | `road` (Brazier) |
| **S11** | Act 3 | First Watch — Hanging the Whisk (`悬拂窥门`) | `["wang_sheng"]` | `market` (Inner Door) |
| **S12** | Act 3 | Whisk Shattered, Heart Ripped Out (`碎拂剜心`) | `["wang_sheng"]` (Falls!) | `market` (Inner Chamber) |
| **S13** | Act 4 | POV Switch — Lady Chen Dispatches Erlang (`陈氏寻道`) | `["lady_chen"]` | `market` → `road` |
| **S14** | Act 4 | South Courtyard — The Hired Old Crone (`南院老妪`) | `["iron_daoist", "lady_chen"]` | South Courtyard |
| **S15** | Act 4 | Courtyard Battle Phase 1 — Peachwood & Mirror (`初战画皮`) | `["iron_daoist", "lady_chen"]` | `battle` (Courtyard) |
| **S16** | Act 4 | Phase 2 Yaksha, Decapitation, Gourd & Scroll (`枭首收烟卷皮`) | `["iron_daoist", "lady_chen"]` | `battle` (Courtyard) |
| **S17** | Act 5 | Lady Chen Alone in the Muddy Market (`雨市寻丐`) | `["lady_chen"]` | `market` (Rain) |
| **S18** | Act 5 | Mockery, Bamboo Staff & Crowd Wall (`狂辱杖击`) | `["lady_chen"]` | `market` (Alley) |
| **S19** | Act 5 | Swallowing the Phlegm Pill & Qingdi Temple (`强啖入庙`) | `["lady_chen"]` | `market` → `road` |
| **S20** | Act 6 | Embracing the Corpse & Coughing the Living Heart (`抱尸呕心`) | `["lady_chen"]` | `market` (Bier) |
| **S21** | Act 6 | Silk Binding, Midnight Breath & Dawn Revival (`束帛复生`) | `["lady_chen"]` → `["wang_sheng", "lady_chen"]` | `market` (Dawn) |
| **S22** | Act 6 | 《异史氏曰》, Credits & 4-Hero Free Roam (`异史氏曰`) | `["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]` | Epilogue / Roam |

---

## Act 1 — `act1_morning_encounter` (太原早行·遇姝藏娇)

### Shot `S01` — Dawn Mist Walk (`太原早行`)
- **Act & Dynamic Party Roster**: Act 1 (`act1_morning_encounter`) · `active_party_ids = ["wang_sheng"]` (Solo Wang Sheng, 1 hero; zero trailing party!).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 24.5°`, `distance = 23.5`, `blur_amount = 0.072`. Gentle tracking focus on Wang Sheng (`focus_height = 1.05`) crossing `TaiyuanStoneBridge` (`x: -3.0, z: 0.8`); foreground pine canopy and distant `TaiyuanWatchtower` fall into soft tilt-shift bokeh.
- **Lighting / Color Temp & Weather**: Morning pearl-mist preset — `TaiyuanMoonlight` replaced/shifted to cool silver dawn `(0.78, 0.84, 0.92)` (`energy = 0.88`), `WorldEnvironment` fog `0.013` tint `(0.26, 0.30, 0.36)`, lantern globes dimmed (`emission_energy = 0.65`), rain paused (`0.08` fine morning drizzle mist).
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` spawns alone on East Plaza (`Vector3(1.2, 0.0, 2.6)`), walks `W` → `SW` across `TaiyuanStoneBridge` (`Vector3(-3.0, 0.28, 0.8)`) using `walk_w` / `walk_sw`, pausing at `x = -4.8, z = 2.4` facing `w` (`idle_w`).
- **BGM / SFX Cues**: `AdaptiveBGM.set_mood("town")` at subdued `-14 dB` morning balance (bamboo flute `D4→F4→G4→A4` + soft temple bell). Footsteps transition `stone` → `wood` (bridge deck) → `stone` via `AudioSynth.play_footstep()`.
- **Dialogue Lines (Faithful Literary)**:
  - `wang_sheng` *(serene)*: **ZH**: 「卯时薄雾未散，太原街巷尚静。且过石桥西行一趟，早些回斋温书。」<br>**EN**: *"The dawn mist still clings to Taiyuan's quiet lanes. Let me cross the stone bridge for a morning stroll before returning to my study."*
- **Player Interactive Trigger**: Player moves Wang Sheng freely across the bridge via `WASD` (`move_left/up`) toward the weeping figure on West Lane (`x <= -4.4`).

---

### Shot `S02` — The Weeping Crimson Beauty (`遇姝抱襆`)
- **Act & Dynamic Party Roster**: Act 1 (`act1_morning_encounter`) · `active_party_ids = ["wang_sheng"]` + non-combat NPC `painted_beauty` (`escort_npc_id` armed on invite).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 23.0°` (subtle `1.5°` telephoto tighten), `rack_focus_to(Vector3(-6.4, 1.0, 4.1), 0.72, -4.0)` framing Wang Sheng (`e`/`sw`) and Crimson Beauty (`se`/`e`) against the wet cypress flank; 2.35:1 cinema letterbox (`TOP_BAR_HEIGHT = 84px`) slides open.
- **Lighting / Color Temp & Weather**: Muted slate `#1D232C` background makes `painted_beauty`'s `#D95338` vermilion-crimson dress pop as the lone vivid 10% accent; soft morning rim reflection off canal puddle water.
- **Character 8-Direction Blocking & Movement Paths**:
  - `painted_beauty` stands near West Lane (`Vector3(-6.4, 0.0, 4.2)`) playing `gesture_weep_limp_e` clutching a wrapped cloth bundle (`襆物`), limping two hesitant steps `E` (`walk_e` at `0.85x` speed).
  - `wang_sheng` steps forward from `(-4.8, 0.0, 3.6)` to `(-5.3, 0.0, 4.1)` and locks `idle_sw` facing her.
- **BGM / SFX Cues**: `AdaptiveBGM` drone dips softly; `AudioSynth.play_ui_tick()` on typewriter dialogue; delicate cloth rustle foley when she bows.
- **Dialogue Lines (Faithful Literary)**:
  - `wang_sheng` *(anxious)*: **ZH**: 「这位小娘子，何夙夜踽踽独行，抱襆而步履维艰？」<br>**EN**: *"Fair maiden, why do you hurry alone at this early hour, clutching a bundle with such faltering steps?"*
  - `painted_beauty` *(alluring / sorrowful)*: **ZH**: 「行道之人，不能解愁忧，何劳相问。」<br>**EN**: *"A passing stranger cannot mend my sorrow—why trouble yourself to ask?"*
  - `wang_sheng` *(earnest)*: **ZH**: 「卿何愁忧？或可效力，不辞也。」<br>**EN**: *"Tell me your trouble. If my humble means can aid you, I will not refuse."*
  - `painted_beauty` *(sorrowful)*: **ZH**: 「父母贪赂，鬻妾朱门。嫡妒甚，朝詈而夕楚辱之，所弗堪也，将远遁耳。在亡之人，乌有定所。」<br>**EN**: *"My parents craved silver and sold me into a great house. The first wife's jealousy knows no bounds—scolded at dawn, beaten by dusk. A fugitive has nowhere left to go."*
  - `wang_sheng` *(gentle)*: **ZH**: 「敝庐不远，即烦枉顾。且由我代携襆物，同归书斋避一避吧。」<br>**EN**: *"My humble house is not far—please honor it with your presence. Let me carry your bundle and guide you there."*
- **Player Interactive Trigger**: Triggered by `[E]` prompt (`[E] 询问独行女子 / Speak to the Weeping Maiden`) within `2.1m` of `Vector3(-6.4, 0.0, 4.2)`. On cutscene end, `painted_beauty` attaches as trailing escort NPC (`FOLLOW_STAGGER_M = 1.55m`) and `wang_sheng` plays `gesture_carry_bundle` flavor walk!

---

### Shot `S03` — Sheltering in the Secret Study (`携归匿斋`)
- **Act & Dynamic Party Roster**: Act 1 (`act1_morning_encounter`) · `active_party_ids = ["wang_sheng"]`, `escort_npc_id = "painted_beauty"`.
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 24.5°`, smooth follow across `TaiyuanStoneBridge` to `ScholarsStudyPavilion` (`PAVILION_POS = Vector3(4.8, 0.0, -3.2)`). As Wang Sheng steps onto porch (`x > 1.8, z < -0.3`), `Roof` executes its `0.45s` `TRANSPARENCY` dissolve revealing `ScholarStudyInterior` (`CalligraphyDesk`, `StudyAmberCandle`, unrolled scroll), camera racks to `desk_center` (`rack_focus_to(Vector3(5.0, 1.3, -3.5), 0.65, 5.0)`).
- **Lighting / Color Temp & Weather**: Cool exterior dawn contrasts with warm `#F2A74B` interior candle glow (`StudyCandleOmniLight`, energy `2.25`); soft shadows inside the timber frame.
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` walks `E` → `NE` (`walk_e` → `walk_ne`) over bridge onto porch (`Vector3(4.3, 0.22, -2.5)`), turning `idle_sw` toward entrance.
  - `painted_beauty` trails 1.55m behind (`walk_e` → `walk_ne`), pauses inside doorway (`Vector3(4.9, 0.56, -2.9)`) scanning the empty study (`idle_nw` → `idle_s`), then glides into the rear secret alcove (`密室`, `Vector3(5.8, 0.56, -4.1)`) and disappears from the active party trail (`escort_npc_id = ""`).
- **BGM / SFX Cues**: `AudioSynth.play_footstep("wood")` on porch boards; soft wooden door slide sound; `AdaptiveBGM` shifts subtly warmer with plucked guzheng notes.
- **Dialogue Lines (Faithful Literary)**:
  - `painted_beauty` *(alluring)*: **ZH**: 「此所良佳——竟无家口在此？如怜妾而活之，须秘密勿泄。」<br>**EN**: *"This quiet study suits well—no household servants within? If you pity me and spare my life, keep my presence secret from every soul."*
  - `wang_sheng` *(smitten)*: **ZH**: 「小生诺之。你且暂匿内室密处，过数日亦无人知也。」<br>**EN**: *"You have my word. Rest hidden in this inner chamber—days may pass and none shall know."*
- **Player Interactive Trigger**: Reaching porch entry (`Vector3(4.5, 0.0, -2.1)`) or pressing `[E] 安置佳人于书斋 / Shelter Beauty in Study`.

---

### Shot `S04` — Lady Chen's Quiet Warning (`妻陈劝遣`)
- **Act & Dynamic Party Roster**: Act 1 (`act1_morning_encounter`) · `active_party_ids = ["wang_sheng"]` (`lady_chen` appears as stationary house NPC on the inner courtyard threshold — NOT a party member).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 24.5°`, `rack_focus_to(Vector3(1.8, 1.05, 0.5), 0.7, -3.5)`. Roof re-solidifies (`0.45s` tween back to `0.0` transparency) as Wang Sheng exits the outer study.
- **Lighting / Color Temp & Weather**: Transitioning sky from pale morning to overcast afternoon-dusk (`#2B323D`), cooling flagstone contrast; inner courtyard doorway lit by a single warm threshold lamp.
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` exits study porch `SW` (`walk_sw`) to `Vector3(2.1, 0.0, 0.3)` facing `w` (`idle_w`).
  - `lady_chen` stands by the inner residence gate (`Vector3(0.4, 0.0, 0.6)`) facing `e` (`idle_e`), leaning slightly forward with earnest concern, then steps back `w` as Wang Sheng brushes off her counsel.
- **BGM / SFX Cues**: `AdaptiveBGM` `"town"` flute phrase softens to solitary D4-C4 cadence; `AudioSynth.play_ui_tick()`.
- **Dialogue Lines (Faithful Literary)**:
  - `wang_sheng` *(hesitant)*: **ZH**: 「娘子……近日我在城西拾得一远遁女子，暂留外斋避难，此事莫向外人道。」<br>**EN**: *"My wife... of late I sheltered a runaway maiden from West Lane in the outer study. Speak nothing of it outside."*
  - `lady_chen` *(resolute / stern)*: **ZH**: 「来历不明而容止若此，多半为大家逃出之媵妾，留之必生祸端！听妾一言，早早遣她去吧。」<br>**EN**: *"A stranger of unknown origin hiding in secret is surely some noble household's runaway concubine! Keeping her invites ruin—send her away at once!"*
  - `wang_sheng` *(stubborn)*: **ZH**: 「不过怜其孤苦，暂宿数日何妨？娘子未免多虑了。」<br>**EN**: *"She is merely pitiful and alone; a few days' shelter can bring no harm. You worry overmuch."*
- **Player Interactive Trigger**: Triggered automatically on walking toward inner residence threshold (`Vector3(0.8, 0.0, 0.8)`) or `[E] 与内子陈氏说话`. Completing S04 transitions `story_act = "act2_market_warning_and_peek"` and shifts Taiyuan Market to rainy dusk!

---

## Act 2 — `act2_market_warning_and_peek` (暮市遇道·窗纸窥皮)

### Shot `S05` — Twilight Lanterns & No Shadow (`暮市无影`)
- **Act & Dynamic Party Roster**: Act 2 (`act2_market_warning_and_peek`) · `active_party_ids = ["wang_sheng"]` (Solo Wang Sheng).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 24.5°`, `distance = 23.5`, `blur_amount = 0.072`. Follows Wang Sheng from central square westward toward `WATCHMAN_POS` (`Vector3(-5.8, 0.0, 3.45)`), canal reflections shimmering via `hd2d_water.gdshader`.
- **Lighting / Color Temp & Weather**: Full `ART_BIBLE.json` dusk storm: `#131A26` sky, `TaiyuanMoonlight` `(0.76, 0.80, 0.86)` `energy = 0.78`, 42 slanted rain streaks + 16 floating vermilion/ghost embers (`GothicRainAtmosphere`), vivid `#D95338` lanterns casting warm pools across dark flagstones.
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` walks `W` → `SW` across bridge (`walk_w`, `walk_sw`) to `Vector3(-4.5, 0.0, 3.3)` facing `w` (`idle_w`).
  - `watchman_zhao` turns `e` (`set_facing_dir8("e", "idle")`), raising his dim bamboo lantern slightly.
- **BGM / SFX Cues**: `AdaptiveBGM.set_mood("town")` with bamboo clapper watch-beat; `AudioSynth.play_footstep("water")` when splashing near puddles.
- **Dialogue Lines (Faithful Literary)**:
  - `watchman_zhao` *(anxious)*: **ZH**: 「梆——王相公！方才我提灯路过外斋墙外，瞥见窗内红裙女子走动——可那盏灯照下去，墙根下竟半点人影也无！」<br>**EN**: *"Clang! Master Wang—as I passed your outer study with my lantern, I glimpsed a red-clad woman moving inside... yet beneath the light, she cast not a single shadow!"*
  - `wang_sheng` *(uneasy)*: **ZH**: 「兴许是灯芯偏斜、纸窗隔影罢了……老赵莫要疑神疑鬼。」<br>**EN**: *"Likely a crooked wick behind thick lattice paper... Do not spook yourself over shadows, Old Zhao."*
- **Player Interactive Trigger**: `[E] 询问更夫赵伯` at `WATCHMAN_POS`. Sets flag `zhao_shadow_clue = true`. (Player can also visit `apothecary_zhou` at `APOTHECARY_POS` for supplies.)

---

### Shot `S06` — Iron-Crown Daoist's Warning (`道士示警`)
- **Act & Dynamic Party Roster**: Act 2 (`act2_market_warning_and_peek`) · `active_party_ids = ["wang_sheng"]`. `iron_daoist` appears near the central market crossing (`Vector3(-0.6, 0.0, 2.2)`) as an encounter NPC.
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 22.8°`, `rack_focus_to(Vector3(-0.6, 1.2, 2.2), 0.85, 4.5)`, shallow DoF isolating the Daoist's iron crown and Wang Sheng against rain-blurred stalls; 2.35:1 cinema letterbox activates.
- **Lighting / Color Temp & Weather**: Vermilion lantern post at `Vector3(-7.6, 0.0, 2.3)` and bridge light edge-warm Wang Sheng while a cold `#46E6B4` ghost-jade ember drifts briefly near his shoulder as the Daoist stares in shock.
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` walks `E` across bridge (`walk_e`) toward plaza (`Vector3(-1.8, 0.0, 2.2)`), stops `idle_e`.
  - `iron_daoist` strides `W` from `(1.0, 0.0, 2.0)` (`walk_w`), halts abruptly (`idle_w`), executes `gesture_point_warning_w` pointing at Wang Sheng's brow, then turns `s` → `nw` (`walk_nw`) vanishing toward the north mist (`NorthGhostJadeGate`).
- **BGM / SFX Cues**: `AudioSynth.play_boost_chime(0)` metallic warning chime on Daoist's gasp; `AdaptiveBGM` cuts melody momentarily leaving low `D2+A2` drone under warning.
- **Dialogue Lines (Faithful Literary)**:
  - `iron_daoist` *(stern / startled)*: **ZH**: 「且慢！这位居士，方才何所遇？」<br>**EN**: *"Halt! Good scholar—whom did you meet of late?"*
  - `wang_sheng` *(guarded)*: **ZH**: 「并无所遇，道长何出此言？」<br>**EN**: *"No one at all. Why does the Daoist ask?"*
  - `iron_daoist` *(stern)*: **ZH**: 「君身邪气萦绕，何言无？」<br>**EN**: *"Foul demonic aura coils thick around your body—how dare you say no one?!"*
  - `wang_sheng` *(defensive)*: **ZH**: 「小生一向闭门读书，实无此事，道长切莫凭空生疑！」<br>**EN**: *"I keep strictly to my books—truly there is nothing! Do not conjure false dread!"*
  - `iron_daoist` *(solemn / departing)*: **ZH**: 「惑哉！世固有死将临而不悟者！」<br>**EN**: *"How blind! Truly there are fools in this world who stand at death's very brink and refuse to awaken!"*
  - `wang_sheng` *(anxious)*: **ZH**: 「那道人说话好生蹊跷……莫非借魇禳之术以猎食者？可明明如花丽人，何至于为妖……终究放心不下，还是回书斋看看。」<br>**EN**: *"Strange words... Could he merely be a charlatan peddling charms for coin? Yet a maiden fair as spring cannot be a demon... Still, my heart churns—I had better return to the study."*
- **Player Interactive Trigger**: Automatic proximity trigger (`dist < 2.2m`) in center plaza once Wang Sheng returns from Watchman Zhao / West Lane (or pressing `[E]` on Daoist). Sets `daoist_warned_wang = true`.

---

### Shot `S07` — Bolted Gate & Scaling the Wall (`门杜逾垣`)
- **Act & Dynamic Party Roster**: Act 2 (`act2_market_warning_and_peek`) · `active_party_ids = ["wang_sheng"]`.
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 24.5°`, `rack_focus_to(Vector3(4.8, 1.0, -0.8), 0.75, -7.5)`. Tracks Wang Sheng trying the bolted front threshold (`门内杜，不得入`) and skirting east around the low garden wall (`Vector3(6.6, 0.0, -0.4)`).
- **Lighting / Color Temp & Weather**: Study lantern warm glow dimmed; inside the oiled lattice window (`WINDOW_PEEK_POS`), an unnatural `#D95338` crimson + `#46E6B4` emerald flicker pulses rhythmically like slow breathing.
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` approaches study door (`Vector3(4.4, 0.0, -1.2)`) facing `n` (`idle_n`), pushes door (locked shake), backs away `e` (`walk_e`) to crumbling side wall (`Vector3(6.6, 0.0, -0.4)`), hops over (`y` arc `0.0 → 0.75 → 0.22`) into courtyard flank (`Vector3(5.6, 0.22, -1.4)`), then creeps `w` (`walk_w` at `0.55x` stealth crouch pace) toward `WINDOW_PEEK_POS`.
- **BGM / SFX Cues**: Heavy wooden bolt rattle (`AudioSynth.play_hit_or_break(false, false)` muted low thud); `AdaptiveBGM` muted to eerie rain + heartbeat drone; soft wet-stone footsteps (`0.55x` cadence).
- **Dialogue Lines (Faithful Literary)**:
  - `wang_sheng` *(whispered / tense)*: **ZH**: 「门从里面拴死了，叩之不应……心头愈发疑惧。墙角这处矮垣年久倾圮，且悄悄翻过去，绕到窗下瞧个明白。」<br>**EN**: *"Bolted fast from within, and no answer to my knock... My dread deepens. Yonder crumbling garden wall is low—let me scale it silently and creep beneath the study window."*
- **Player Interactive Trigger**: First `[E]` at bolted study door (`门内杜`) updates objective prompt; second `[E] 逾垝垣而入 (Scale Crumbling Wall)` at `Vector3(6.6, 0.0, -0.4)` vaults Wang Sheng into the side window alley.

---

### Shot `S08` — Lattice Peek — Green Yaksha Painting Skin (`窗窥画皮`) *(Climax Setpiece)*
- **Act & Dynamic Party Roster**: Act 2 (`act2_market_warning_and_peek`) · `active_party_ids = ["wang_sheng"]` (Solo POV Witness).
- **Camera (Pitch / FOV / DoF Rack)**: Two-part camera grammar:
  1. **Exterior**: Tight `-24.0°` pitch, `default_fov = 21.0°`, `rack_focus_to(WINDOW_PEEK_POS + Vector3(0, 1.2, 0), 1.0, 11.0)` framing Wang Sheng crouched at the glowing paper window.
  2. **Interior Cutaway (`Roof` dissolved `1.0`)**: Cuts inside `ScholarStudyInterior` looking down at `desk_center` / couch (`Vector3(5.0, 0.56, -3.5)`), `fov = 22.0°`, tight tilt-shift isolating the monster and the flat painted human skin scroll (`PaintedSkinScroll`).
- **Lighting / Color Temp & Weather**: Harsh dual-tone horror contrast — warm amber candle (`StudyAmberCandle` `#F2A74B`, `energy = 2.6`) illuminates the glistening cinnabar brush (`eerie_ink_mat`), while a cold `#46E6B4` emerald point light erupts behind `azure_yaksha` as it rises and shakes the skin on!
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` creeps `nw` (`walk_nw`) to `WINDOW_PEEK_POS` (`Vector3(3.2, 0.0, -0.8)`), snaps into `gesture_peek_window_ne` (right hand shielding lantern glare, leaning close to lattice).
  - *Inside Study*: `azure_yaksha` (`0.0168` towering scale) squats `w` over the couch (`Vector3(5.1, 0.56, -3.4)`), executes `gesture_paint_skin_yaksha` (dipping brush into `cinnabar_pool`, stroking eyebrows & lips on `PaintedSkinScroll`), tosses brush aside, stands upright (`idle_s`), lifts the skin with both clawed hands (`gesture_don_skin_transform` — *shaking it like a robe `举皮如振衣状`*!), and in a single burst of crimson-jade smoke swaps live into `painted_beauty` (`idle_s`, smiling serenely)!
  - *Outside*: `wang_sheng` recoils `hurt` (`cam_rig.add_trauma(0.65)`), drops to all fours (`兽伏而出`), and scrambles backward `nw` toward `NorthGhostJadeGate`.
- **BGM / SFX Cues**: Dry brush-on-parchment scrape; eerie discordant metallic sting on Yaksha reveal (`AudioSynth.play_hit_or_break(true, false)`); `AdaptiveBGM.duck_for_impact(0.6, -16.0)` followed by panicked rapid heartbeat pulse.
- **Dialogue Lines (Faithful Literary)**:
  - `wang_sheng` *(anxious whisper)*: **ZH**: 「轻舐窗纸，戳开一隙……里头究竟是何物？」<br>**EN**: *"Moistening the paper lattice, I pierce a tiny pinhole... What on earth sits inside?"*
  - `azure_yaksha` *(sinister hiss)*: **ZH**: 「咯咯……眉梢添墨，唇点朱脂……这副好皮囊描妥了。待披上身，今夜便取那书生心肝下酒！」<br>**EN**: *"Heh-heh... Dark ink for the brows, vermilion for the lips... This human skin is freshly painted. Once draped over my bones, tonight I feast on that scholar's warm heart!"*
  - `wang_sheng` *(horrified gasp)*: **ZH**: 「天呐！！面翠色、齿巉巉如锯——竟是一头恶鬼铺人皮于榻上，执彩笔而绘之！已而掷笔，举皮如振衣状披于身，霎时化作女子！！……快逃，须伏地爬出，急寻那铁冠道士救命！」<br>**EN**: *"Merciful Heavens!! Green-faced, teeth jagged like a saw—a hideous demon painting a human skin upon the couch! Throwing down the brush, it shook the skin like a coat and draped it on, turning back into that fair maiden!! ...I must crawl out silently and flee to find that Iron-Crown Daoist!"*
- **Player Interactive Trigger**: At `WINDOW_PEEK_POS`, player holds `[E] 轻舐窗纸 · 窥探书斋` for `1.2s` (tactile progress meter). Fires `window_peek_triggered` → `window_peek_climax`, transitions `story_act = "act3_seek_whisk_midnight_terror"`, unlocks `NorthGhostJadeGate` for frantic sprint to `DesolateTempleRoadScene`.

---

## Act 3 — `act3_seek_whisk_midnight_terror` (荒郊求拂·一更剜心)

### Shot `S09` — Flight in Terror Along Desolate Road (`兽伏奔郊`)
- **Act & Dynamic Party Roster**: Act 3 (`act3_seek_whisk_midnight_terror`) · `active_party_ids = ["wang_sheng"]` (Solo Wang Sheng, `0` companions).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 24.5°`, `distance = 23.5`. Tracks solo Wang Sheng crossing `TempleRoadBridge` (`Vector3(0.0, 0.28, -0.3)`) through swirling mist while roaming `paper_wisp` (`detect_r = 4.3`) and `grave_specter` (`detect_r = 4.5`) prowl nearby with `0.55s` `'!'` telegraphs.
- **Lighting / Color Temp & Weather**: Cold desolate mist (`fog_density = 0.017`), dim `#46E6B4` emerald shimmer on `AncientExorcismStele` (`STELE_POS`), 42 heavy slanted rain streaks, warm oasis pool around `DaoistExorcismBrazier` (`BRAZIER_POS`).
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` spawns at `SOUTH_GATE_POS` (`Vector3(0.0, 0.2, 6.8)`), sprints `N` / `NW` / `NE` (`walk_n`, `walk_nw`, `walk_ne`) weaving around or battling solo-scaled field spirits (`paper_wisp` / `grave_specter`) across the misty stream bridge toward the burning brazier (`BRAZIER_POS = Vector3(-3.6, 0.0, 5.2)`) or northern shrine terrace.
- **BGM / SFX Cues**: `AdaptiveBGM.set_mood("trail")` (urgent D3-A2 pulse + eerie chimes); `AudioSynth.play_ui_tick()` on ghost `'!'` alert; `AdaptiveBGM.set_mood("battle")` if intercepted in solo skirmish.
- **Dialogue Lines (Faithful Literary)**:
  - `wang_sheng` *(panicked)*: **ZH**: 「方才在城中遍寻道长不见，荒郊阴风凄厉，孤魂拦路……道长！铁冠道长究竟在何处？！」<br>**EN**: *"I searched all Taiyuan and could not find him! Bitter winds howl across this desolate road while wandering shades block the path... Daoist! Where are you?!"*
- **Player Interactive Trigger**: Entering `DesolateTempleRoadScene` from `NorthGhostJadeGate`; player navigates solo through road hazards (may fight solo-scaled `paper_wisp` / `grave_specter` or evade/flee) to reach `iron_daoist` standing by the exorcism brazier/shrine.

---

### Shot `S10` — Kneeling for the Exorcism Fly-Whisk (`长跪求拂`)
- **Act & Dynamic Party Roster**: Act 3 (`act3_seek_whisk_midnight_terror`) · `active_party_ids = ["wang_sheng"]`. `iron_daoist` stands at `BRAZIER_POS + Vector3(1.2, 0.0, -0.4)` (`Vector3(-2.4, 0.0, 4.8)`).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -28.0°`, `default_fov = 22.5°`, `rack_focus_to(Vector3(-2.8, 1.0, 5.0), 0.85, -5.0)`. Warm cinnabar firelight from `DaoistExorcismBrazier` fills the left frame while dark misty cypress closes in behind; 2.35:1 letterbox active.
- **Lighting / Color Temp & Weather**: Warm amber firelight (`#F2A74B`, `energy = 2.85`, rising `BrazierSpark` cubes) illuminates Wang Sheng kneeling in wet mud; cool blue rain continues outside the firelight circle.
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` runs `SW` (`walk_sw`) up to `Vector3(-3.0, 0.0, 5.2)`, drops into `gesture_kneel_beg_ne` (both knees in wet dirt, hands clasped aloft).
  - `iron_daoist` stands facing `sw` (`idle_sw`), sighs, raises right arm in `gesture_grant_whisk_sw` handing over the glowing horsetail fly-whisk (`蝇拂`), then turns `n` (`idle_n`) pointing toward Qingdi Temple.
- **BGM / SFX Cues**: `AudioSynth.play_boost_chime(2)` golden chime as `whisk_talisman` enters `GameState.key_items`; crackle of `DaoistExorcismBrazier`.
- **Dialogue Lines (Faithful Literary)**:
  - `wang_sheng` *(desperate)*: **ZH**: 「道长救我！！小生有眼无珠，方才窗下亲睹那女子乃青面锯齿厉鬼画皮所化——求道长收妖救命！」<br>**EN**: *"Save me, Daoist!! I was blind as stone—through the lattice I beheld that maiden as a green-faced, saw-toothed fiend painting a human skin! Rid me of it, I beg you!"*
  - `iron_daoist` *(compassionate / hesitant)*: **ZH**: 「请遣除之。此物亦良苦，甫能觅代者，予亦不忍伤其生。」<br>**EN**: *"I shall bid it depart. Yet even such a creature suffers deeply; scarcely has it found a substitute body, and I cannot bear to slay its life outright."*
  - `iron_daoist` *(solemn)*: **ZH**: 「拿去这柄【镇邪蝇拂】，归家紧闭斋门，挂于寝门之上。若妖鬼不敢入，明日可往【青帝庙】来寻贫道。」<br>**EN**: *"Take this Exorcism Fly-Whisk. Dare not enter your outer study; hang the whisk upon your inner bedroom door. Tomorrow, meet me at Qingdi Temple."*
- **Player Interactive Trigger**: `[E] 长跪哀求铁冠道长 (Kneel & Implore the Daoist)`. Grants key item `whisk_talisman`, heals HP/SP at brazier, updates `quest_step = "hang_whisk_door"`, directs Wang Sheng back through `SOUTH_GATE_POS` to Taiyuan Courtyard.

---

### Shot `S11` — First Watch — Hanging the Whisk (`悬拂窥门`)
- **Act & Dynamic Party Roster**: Act 3 (`act3_seek_whisk_midnight_terror`) · `active_party_ids = ["wang_sheng"]`. `lady_chen` stands inside inner chamber alcove as story NPC.
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 22.0°`, tight claustrophobic interior framing on the wooden bedroom threshold (`Vector3(1.1, 0.0, 0.4)`) with the golden-tasseled `蝇拂` hanging from the lintel.
- **Lighting / Color Temp & Weather**: **Midnight Terror preset** — `#0C111C` ink-black shadows outside, single dim amber rushlight inside (`energy = 1.2`), cold `#46E6B4` moonlight slicing beneath the door crack as the First Watch drum (`一更`) strikes.
- **Character 8-Direction Blocking & Movement Paths**:
  - `wang_sheng` hangs the whisk (`idle_n` → reaches up), retreats trembling `s` onto bed corner (`Vector3(0.4, 0.0, 1.3)`, facing `n` in trembling crouch).
  - Outside the closed lattice door, `painted_beauty` glides in `e` (`walk_e`), stops dead before the glowing whisk (`idle_n`), bares fangs silently (`切齿`), and steps back into darkness (`walk_w`).
  - `lady_chen` tiptoes `n` (`gesture_peek_door_n`) to peer through the crack.
- **BGM / SFX Cues**: Deep distant night-watch drum (`一更`); ominous dry scratching (`戢戢有声`) panned L/R; `AdaptiveBGM` muted completely to dead-silent tension.
- **Dialogue Lines (Faithful Literary)**:
  - `wang_sheng` *(terrified whisper)*: **ZH**: 「外斋不敢进了，只能躲回内室，将道长所赐蝇拂悬于寝门……已是一更许，门外怎有戢戢异响？我不敢窥……夫人，劳你替我往门缝外瞧一眼！」<br>**EN**: *"I dare not set foot in the study—I have hung the Daoist's whisk on our bedroom door... Now at the first watch, what scratches outside? I dare not look... Wife, peer out for me!"*
  - `lady_chen` *(whispering)*: **ZH**: 「门外站着的正是那红衣女子！她望见门楣上的蝇拂不敢迈步，只立在雨中咬牙切齿……良久，终于转身离去了。」<br>**EN**: *"It is that crimson woman! She stares at the fly-whisk and dares not cross the threshold—standing there gnashing her teeth... Wait—at last she turns away."*
- **Player Interactive Trigger**: Approaching inner bedroom door (`[E] 悬镇邪蝇拂于寝门 / Hang Fly-Whisk on Bedroom Door`), followed by brief choice prompt (`[E] 遣陈氏窥门 / Have Lady Chen Peek Outside`).

---

### Shot `S12` — Whisk Shattered, Heart Ripped Out (`碎拂剜心`) *(Major Reversal)*
- **Act & Dynamic Party Roster**: Act 3 (`act3_seek_whisk_midnight_terror`) · `active_party_ids = ["wang_sheng"]` → **Wang Sheng Killed (`wang_heart_taken = true`)**.
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -26.0°`, `default_fov = 21.5°`, sudden smash-rack onto door threshold (`cam_rig.add_trauma(0.88)` on door breach), rapid shake during chest rip, then pulls slowly upward as screen dims into cold blue candlelight over the bloodied bed (`#0C111C` vignette).
- **Lighting / Color Temp & Weather**: Whisk bursts into flickering white-gold sparks then dies instantly into darkness; harsh `#E84033` cinnabar blood-flash across frame followed by sickly `#46E6B4` emerald shadow (`painted_beauty` casting Yaksha shadow across inner wall) and dim maidservant candle (`#F2A74B`).
- **Character 8-Direction Blocking & Movement Paths**:
  - `painted_beauty` stalks back `e` (`walk_e`), executes `gesture_tear_whisk` snapping the whisk into fragments, kicks open door (`attack` lunge `s`), leaps straight onto Wang Sheng's bed (`Vector3(0.4, 0.25, 1.3)`), strikes `attack` downward (`裂生腹，掬生心而去`), then vanishes `w` in red-jade mist.
  - `wang_sheng` triggers `hurt` flash, collapses into `pose_corpse_prone`. `lady_chen` cries out (`hurt`/`kneel`) collapsing beside the bed.
- **BGM / SFX Cues**: Violent wood-splintering snap (`AudioSynth.play_hit_or_break(true, false)`), heavy flesh-tear thud + `0.12s` hitstop, piercing wind howl, followed by slow tragic single low bell (`D2`).
- **Dialogue Lines (Faithful Literary)**:
  - `painted_beauty` *(furious / snarling)*: **ZH**: 「道士吓我！终不然，宁入口而吐之耶！」<br>**EN**: *"The Daoist dares threaten me?! Would a beast spit out prey already in its jaws?!"*
  - `wang_sheng` *(choked cry)*: **ZH**: 「呃啊——！！门碎了……救……！」<br>**EN**: *"Aaaagh--!! The door—!! Help—!"*
  - `lady_chen` *(horrified wail)*: **ZH**: 「夫君——！！快点灯来！……夫君腹破心失、腔血狼藉，已……已无气息了……呜咽……不敢放声……」<br>**EN**: *"My husband--!! Bring a candle, quick!! ...His chest is torn open, his heart gone, blood across the sheets... He... he breathes no more..."*
- **Player Interactive Trigger**: Automatic continuation of S11 midnight watch sequence. On completion: `-whisk_talisman`, `wang_heart_taken = true`, screen fades to black with banner **`◆ 视角切换 · 自此由陈氏独自寻道救夫 ◆ / ◆ POV Switch · You Now Play as Lady Chen ◆`**, `GameState.set_story_act("act4_chen_seeks_daoist_exorcism")` (`active_party_ids = ["lady_chen"]`).

---

## Act 4 — `act4_chen_seeks_daoist_exorcism` (视角切换·陈氏寻道与南院伏妖)

### Shot `S13` — POV Switch — Lady Chen Dispatches Erlang (`陈氏寻道`)
- **Act & Dynamic Party Roster**: Act 4A (`act4_chen_seeks_daoist_exorcism`) · `active_party_ids = ["lady_chen"]` (Solo Lady Chen playable! `erlang` acts as messenger NPC).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 24.5°`, `distance = 23.5`, following **Lady Chen** (`hero_lady_chen`) stepping alone into dawn-grey rain across `TaiyuanStoneBridge` and up `DesolateTempleRoadScene`.
- **Lighting / Color Temp & Weather**: Cold wet grey-indigo pre-dawn (`#1E2A3A`), heavy rain (`42` streaks), pale mist clinging to ground; her apricot-teal robe stands resolute against the gloom.
- **Character 8-Direction Blocking & Movement Paths**:
  - `lady_chen` walks `W` → `N` (`walk_w`, `walk_n`) out of the courtyard past `erlang` (`Vector3(-1.2, 0.0, 2.2)` facing `e`), then takes `NorthGhostJadeGate` onto `DesolateTempleRoadScene` to fetch `iron_daoist` from the Qingdi Temple road shrine (`BRAZIER_POS` / north altar).
- **BGM / SFX Cues**: `AdaptiveBGM.set_mood("trail")` at heightened somber urgency; crisp water footsteps (`AudioSynth.play_footstep("water")`).
- **Dialogue Lines (Faithful Literary)**:
  - `lady_chen` *(resolute through tears)*: **ZH**: 「二郎，你兄长昨夜遭那画皮妖鬼碎拂剜心……快随我分头奔告青帝庙的铁冠道长，纵使倾尽家财、拼却性命，也要讨个公道！」<br>**EN**: *"Erlang, last night that Painted Skin demon shattered the whisk and tore out your brother's heart... Hurry—let us rush to Qingdi Temple and summon the Iron-Crown Daoist!"*
  - `iron_daoist` *(furious, upon Lady Chen reaching him on Road)*: **ZH**: 「我固怜之，鬼子乃敢尔！！夫人莫慌，贫道即刻携桃木剑随你同归查拿这厮！」<br>**EN**: *"I showed it mercy, and the wretched fiend dared do THIS?! Fear not, Lady Chen—I bring my Peachwood Sword at once!"*
- **Player Interactive Trigger**: Player controls **Lady Chen solo** from Taiyuan Courtyard through `NorthGhostJadeGate` to meet `iron_daoist` on `DesolateTempleRoadScene` (`[E] 哭告铁冠道长 / Implore Iron-Crown Daoist`). Grants `bronze_exorcism_mirror` if unowned and shifts `active_party_ids = ["iron_daoist", "lady_chen"]`!

---

### Shot `S14` — South Courtyard — The Hired Old Crone (`南院老妪`)
- **Act & Dynamic Party Roster**: Act 4B (`act4_chen_seeks_daoist_exorcism`) · `active_party_ids = ["iron_daoist", "lady_chen"]` (Dynamic 2-Hero Exorcism Party!). `erlang` serves as courtyard guide NPC.
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 23.5°`, `rack_focus_to(Vector3(-1.5, 1.3, -1.0), 0.78, 6.0)` sweeping across the courtyard roof eaves as Iron-Crown Daoist casts his gaze skyward (`仰首四望`) before locking onto Erlang's South Courtyard (`南院`).
- **Lighting / Color Temp & Weather**: Cold overcast morning light (`#2B323D`), eerie `#46E6B4` miasma wisps drifting off the South Courtyard eaves; `8` courtyard braziers unlit until showdown begins.
- **Character 8-Direction Blocking & Movement Paths**:
  - `iron_daoist` leads `lady_chen` (`FOLLOW_STAGGER_M = 1.55`) through `NorthBossGate` into the South Courtyard entrance; Daoist turns slowly (`idle_n` → `idle_e` → `idle_s` surveying all sides), stops beside `erlang`.
  - Inside South Courtyard (`Vector3(-3.8, 0.0, -1.0)`), the demon appears in `pose_old_crone_idle` (stooped elderly maid holding a broom, facing `e`).
- **BGM / SFX Cues**: Tense low drone (`D2+A2`) with single crisp temple bell strike; `AudioSynth.play_boost_chime(1)` when Daoist locks onto the South Courtyard aura.
- **Dialogue Lines (Faithful Literary)**:
  - `iron_daoist` *(stern, scanning sky)*: **ZH**: 「幸遁未远！……且问，南院是谁家宅舍？」<br>**EN**: *"Thankfully it has not fled far!... Tell me, whose house stands in the South Courtyard?"*
  - `erlang` *(startled)*: **ZH**: 「正是小生所居之舍。清晨小生早赴青帝庙，未见异状……待归问内人——果真！晨间有一老妪来，欲佣为仆家操作，内人留之，尚在堂中！」<br>**EN**: *"My own quarters, Master Daoist! I went to Qingdi Temple at dawn and saw nothing—wait, let me ask my wife... Indeed! An old crone came this morning seeking kitchen work, and she is still inside!"*
  - `iron_daoist` *(thunderous)*: **ZH**: 「即是此物矣！夫人持照妖镜护持侧翼，随贫道入庭讨孽！」<br>**EN**: *"That is the very fiend! Lady Chen, raise your Exorcism Mirror and guard the flank—into the courtyard!"*
- **Player Interactive Trigger**: Walking into `NorthBossGate` (`[E] 步入南院伏妖 / Enter South Courtyard`) launches `PaintedSkinBattleScene` with `active_party_ids = ["iron_daoist", "lady_chen"]`!

---

### Shot `S15` — Courtyard Battle Phase 1 — Peachwood & Mirror (`初战画皮`)
- **Act & Dynamic Party Roster**: Act 4B (`act4_chen_seeks_daoist_exorcism`) · `active_party_ids = ["iron_daoist", "lady_chen"]` (2-Hero Dynamic Combat!).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -28.0°`, `default_fov = 24.5°`, `distance = 22.0`, `blur_amount = 0.075`. Dynamic battle rack (`cam_rig.rack_focus_to`) shifting smoothly between active hero (`orbit -6.5°`) and Boss (`orbit +9.5°`).
- **Lighting / Color Temp & Weather**: `hd2d_boss_sanctum.glb` perimeter lit by 8 `#FF6B3D` vermilion braziers (`VERMILION_BRAZIER_COLOR`); `painted_beauty` enveloped in `#F54D42` crimson aura (`VERMILION_AURA_COLOR`); 42 `sanctum` rain needles falling through brazier smoke.
- **Character 8-Direction Blocking & Movement Paths**:
  - Boss slot: `Vector3(-3.8, 0.0, -1.0)` facing `e`/`se`. Intro moment sheds `pose_old_crone_idle` (`惶遽无色，出门欲遁`) as Daoist strikes (`道士逐击之`), forcing `painted_beauty` (`0.0155` pixel scale) forward in crimson fury.
  - 2-Hero slots: `iron_daoist` at `Vector3(2.6, 0.0, 1.5)` facing `nw`/`w` (`idle`/`attack`/`cast`), `lady_chen` at `Vector3(4.1, 0.0, -0.6)` facing `nw`/`w` with `boost_aura.gdshader` glowing underfoot.
- **BGM / SFX Cues**: `AdaptiveBGM.set_mood("battle")` (132 BPM taiko drum + urgent D-minor pentatonic lead); `AudioSynth.play_boost_chime(1..3)` ascending pitch per BP spent; `BattleVFXLayer` `sword` slash ribbons & `light` descending golden beam (`mirror_beam`).
- **Dialogue Lines (Faithful Literary)**:
  - `iron_daoist` *(stern battle cry)*: **ZH**: 「孽鬼！偿我拂子来！」<br>**EN**: *"Vile fiend! Give me back my fly-whisk!"*
  - `painted_beauty` *(mocking / cornered)*: **ZH**: 「咯咯……多事牛鼻子，偏要坏我好事！区区一道士与一介弱妇，也敢妄想拦我！」<br>**EN**: *"Heh-heh... Meddlesome priest! Do a solitary Daoist and a weeping widow truly hope to bar my path?!"*
  - `lady_chen` *(resolute)*: **ZH**: 「古铜照妖镜——开！还我夫君心命来！」<br>**EN**: *"Ancient Exorcism Mirror--shine forth! Give back my husband's heart!"*
- **Player Interactive Trigger**: Automatic `boss_confrontation` intro on entering battle, then turn-based Octopath Break & Boost combat until Boss drops to `<= 50% HP` (`825 / 1650 HP`).

---

### Shot `S16` — Phase 2 Yaksha, Decapitation, Gourd & Scroll (`枭首收烟卷皮`)
- **Act & Dynamic Party Roster**: Act 4B (`act4_chen_seeks_daoist_exorcism`) · `active_party_ids = ["iron_daoist", "lady_chen"]` (Battle Phase 2 + Post-Victory Exorcism Cutscene).
- **Camera (Pitch / FOV / DoF Rack)**:
  - **Transformation Hit**: `cam_rig.add_trauma(0.72)`, `0.085s` hitstop, `rack_focus_to(boss_node + Vector3(0, 2.2, 0), 0.92, 9.5)` as `36` jade+cinnabar prism shards explode outward!
  - **Victory Cutscene**: Letterbox closes to 2.35:1 close-up on the collapsed smoke pile, rotating gourd, and unrolled human skin scroll upon the flagstones.
- **Lighting / Color Temp & Weather**: **Eerie Ghost-Emerald Arena Flip!** `_boss_aura_light` & all 8 perimeter braziers flip instantly from vermilion to `GHOST_EMERALD_COLOR` (`#3DF5AD`, `energy = 4.6`), `WorldEnvironment` fog flips to `(0.08, 0.28, 0.24)`. At victory, jade storm clears back to cold dawn grey as smoke is sucked into the gourd.
- **Character 8-Direction Blocking & Movement Paths**:
  - `painted_beauty` sprite swaps live to towering `azure_yaksha` (`0.0168` scale, `cast` roar + HDR emerald `flash_hit`), shield jumps to `6`.
  - On `boss_hp == 0`: `iron_daoist` lunges forward (`gesture_decapitate_finish`) severing the Yaksha's head with the Peachwood Sword (`卧嗥如猪，以木剑枭其首`); `azure_yaksha` dissolves into black swirling smoke (`身变作浓烟，匝地作堆`); `iron_daoist` kneels slightly (`gesture_gourd_inhale`), pulls stopper from gourd, inhales all smoke (`飗飗然如口吸气，瞬息烟尽`), then picks up the intact painted skin (`眉目手足，无不备具`), rolls it tightly (`如卷画轴声`), and stows both in his satchel!
- **BGM / SFX Cues**: `AdaptiveBGM.set_mood("boss_p2")` (148 BPM heroic octave surge) during Phase 2; on killing blow `AudioSynth.play_hit_or_break(true, true)` + `AdaptiveBGM.duck_for_impact(0.45, -11.0)`; hollow whistling wind suction SFX (`飗飗然`) followed by crisp parchment scroll-rolling foley (`卷画轴声`).
- **Dialogue Lines (Faithful Literary)**:
  - `azure_yaksha` *(furious roar — Phase 2)*: **ZH**: 「啊——人皮划然而脱！！既已现形，便撕碎你们这双苦命鸳鸯与臭道士！」<br>**EN**: *"AAARGH--THE SKIN RIPS FREE!! Then perish beneath the fangs of the true Yaksha!"*
  - `lady_chen` *(steadfast)*: **ZH**: 「道长稳住剑阵！照妖镜已锁住它真身破绽！」<br>**EN**: *"Hold the formation, Master Daoist! The mirror locks onto its true form!"*
  - `iron_daoist` *(triumphant / post-battle)*: **ZH**: 「木剑枭首！黑烟尽入葫芦，画皮卷作画轴收入囊中——孽障已除，贫道就此别过。」<br>**EN**: *"The Peachwood Sword takes its head! Every wisp of black smoke sealed within my gourd, and the painted skin rolled away like a scroll—the fiend is no more."*
  - `lady_chen` *(sobbing / desperate)*: **ZH**: 「道长且慢走！！妖鬼虽诛，然我夫君心已遭剜，敢问可有回生之法？！」<br>**EN**: *"Wait, Master Daoist!! The demon is slain, yet my husband's heart is gone—is there any art to bring back the dead?!"*
  - `iron_daoist` *(solemn / thoughtful)*: **ZH**: 「我术浅，诚不能起死……然我指一人，或能之，往求必合有效。市上有疯者，时卧粪土中。试叩而哀之——倘狂辱夫人，夫人切勿怒也！」<br>**EN**: *"My humble arts cannot raise the dead... Yet one soul in Taiyuan Market might: a mad beggar who lies in the mire. Implore him on your knees—and though he revile or strike you, you must NOT grow angry!"*
- **Player Interactive Trigger**: Defeating Phase 2 `azure_yaksha` triggers `act4_exorcism_gourd_scroll`. On cutscene end: `GameState.set_story_act("act5_beggar_trial")` (`active_party_ids = ["lady_chen"]`), returning Lady Chen alone to rainy Taiyuan Market!

---

## Act 5 — `act5_beggar_trial` (雨市乞药·疯丐试心)

### Shot `S17` — Lady Chen Alone in the Muddy Market (`雨市寻丐`)
- **Act & Dynamic Party Roster**: Act 5 (`act5_beggar_trial`) · `active_party_ids = ["lady_chen"]` (Solo Lady Chen!). `mad_beggar` is a muddy alley NPC; `erlang` stands silently by the bridge as witness.
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -29.0°`, `default_fov = 24.5°`, tracking Lady Chen crossing the rain-drenched market toward the south-west mud lane (`Vector3(-1.4, 0.0, 4.0)`); cold puddles reflect gray daylight.
- **Lighting / Color Temp & Weather**: Bleak daytime drizzle (`fog = 0.016`, cool slate `#252A36`), zero heroic glow—gritty mundane misery contrasting with the supernatural horror of Acts 2–4.
- **Character 8-Direction Blocking & Movement Paths**:
  - `mad_beggar` sprawls near mud patch (`Vector3(-1.4, 0.0, 4.0)`) playing `gesture_sprawl_mud_s` rocking drunkenly (`颠歌道上`).
  - `lady_chen` walks `S` → `SW` (`walk_s`, `walk_sw`) into view of the filthy beggar, slows down in hesitation (`idle_sw`).
- **BGM / SFX Cues**: `AdaptiveBGM` lowered to spare lonely guzheng plucks + rain drizzle; off-key humming cadence from the beggar.
- **Dialogue Lines (Faithful Literary)**:
  - `mad_beggar` *(singing crazily)*: **ZH**: 「烂泥里打滚喽，涕泪三尺长……世人争皮囊，谁解生死方——哈哈！」<br>**EN**: *"Rolling in the mire, snot three feet down my chin... Mortals chase painted skins, who knows where life begins—hah!"*
  - `lady_chen` *(resolute beneath revulsion)*: **ZH**: 「鼻涕垂地、秽不可近……必是道长所指市井奇丐无疑。为了夫君，纵然满身泥污，我也得膝行而前！」<br>**EN**: *"Snot dripping down, foul beyond approach... Yet this must be the eccentric sage the Daoist named. For my husband's life, I will crawl across the mud to him!"*
- **Player Interactive Trigger**: Walking to `Vector3(-1.4, 0.0, 4.0)` and pressing `[E] 膝行哀求奇丐 (Kneel & Implore the Beggar)`.

---

### Shot `S18` — Mockery, Bamboo Staff & Crowd Wall (`狂辱杖击`)
- **Act & Dynamic Party Roster**: Act 5 (`act5_beggar_trial`) · `active_party_ids = ["lady_chen"]`. `mad_beggar` + `6` ring villagers (`市人渐集如堵`).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -26.5°`, `default_fov = 21.5°`, tightening inward (`distance = 19.5`, `blur_amount = 0.095`) as `6` village onlookers step in to form a tight circle (`市人渐集如堵`), trapping Lady Chen and the Beggar at center focus while blurring the market flanks.
- **Lighting / Color Temp & Weather**: Cold overcast flat light emphasizing public vulnerability; brief white-crimson strike flash on staff blow (`cam_rig.add_trauma(0.45)`).
- **Character 8-Direction Blocking & Movement Paths**:
  - `lady_chen` kneels facing `nw` (`gesture_kneel_plead_e`/`nw`) bowing her head to the flagstones.
  - `mad_beggar` lurches upright (`idle_se`), shakes his bamboo staff, performs `gesture_staff_strike_w` striking Lady Chen across the shoulder (`lady_chen.hurt` + `flash_hit`), while `6` villager actors walk slowly inward from market edges (`x ±5 → ±2.8`) facing center (`idle_n/s/e/w`).
- **BGM / SFX Cues**: Sharp bamboo thwack (`AudioSynth.play_hit_or_break(false, false)`); low murmur ambience; `AudioSynth.play_ui_tick()` on moral choice prompt.
- **Dialogue Lines (Faithful Literary)**:
  - `mad_beggar` *(mocking laugh)*: **ZH**: 「佳人爱我乎？哈哈哈哈！」<br>**EN**: *"Does the lovely lady fancy me?! Hah-hah-hah!"*
  - `lady_chen` *(weeping)*: **ZH**: 「仙师莫笑！妾夫王生昨夜遭画皮妖鬼剜心而死，铁冠道长言唯有您能起死回生，求您慈悲！」<br>**EN**: *"Mock me not, Immortal! My husband's heart was torn out by a Painted Skin demon—the Iron-Crown Daoist said only you can save him!"*
  - `mad_beggar` *(sneering / furious)*: **ZH**: 「人尽夫也，活之何为？！异哉！人死而乞活于我，我阎摩耶？！」 *(Strikes her with staff!)*<br>**EN**: *"Any man could be your husband—why bring this one back?! Outrageous! Begging life from me—am I King Yama of the Underworld?!"*
  - `lady_chen` *(忍痛不怒)*: **ZH**: 「打得好……打得好！只要能救夫君，千杖万辱陈氏一并受了，绝不敢生半分怨怼！」<br>**EN**: *"Strike as you will... So long as my husband lives, I endure a thousand blows without a spark of anger!"*
- **Player Interactive Trigger**: Interactive Trial Choice Panel: `[A] 起身避羞 (Retreat in Shame)` *(gentle warning loop)* vs **`[B] 忍痛伏地，固哀不退 (Endure the Blow & Keep Pleading)`** → advances straight into S19!

---

### Shot `S19` — Swallowing the Phlegm Pill & Qingdi Temple (`强啖入庙`)
- **Act & Dynamic Party Roster**: Act 5 (`act5_beggar_trial`) · `active_party_ids = ["lady_chen"]`.
- **Camera (Pitch / FOV / DoF Rack)**: Tight intimate `default_fov = 20.5°` close rack on Lady Chen & Beggar (`blur_amount = 0.11`) as he holds out the phlegm; then snaps wide (`default_fov = 24.5°`) as he bursts out laughing, spins `n`, and strides rapidly out `NorthGhostJadeGate` into `DesolateTempleRoadScene` / Qingdi Temple!
- **Lighting / Color Temp & Weather**: Rain falls heavier; a sudden hidden warm golden-jade mote (`#46E6B4` / `#F2A74B`) flashes subtly inside the Beggar's palm the instant she swallows, hinting at the golden elixir (`金丹`).
- **Character 8-Direction Blocking & Movement Paths**:
  - `mad_beggar` hacks loudly and executes `gesture_spit_pill_s` thrusting his cupped hand toward Lady Chen.
  - `lady_chen` executes `gesture_swallow_pill_s` (portrait flashes crimson humiliation → resolute eyes → swallows), clutches throat/chest (`硬如团絮，停结胸间`).
  - `mad_beggar` throws head back laughing (`gesture_laugh_stride_n`), turns `n` (`walk_n`), strides briskly north `行已不顾` through `NorthGhostJadeGate`.
  - Player follows north to Qingdi Temple gate on `road`, where he vanishes completely (`前后冥搜，殊无端兆`).
- **BGM / SFX Cues**: Tense silence → `AudioSynth.play_boost_chime(3)` resonant golden chime inside chest when swallowed (`elixir_heart_lump` acquired!) → echoing beggar laughter fading up the misty road.
- **Dialogue Lines (Faithful Literary)**:
  - `mad_beggar` *(commanding)*: **ZH**: 「食之！」<br>**EN**: *"Eat it!"*
  - `lady_chen` *(flushed crimson, then resolved)*: **ZH**: 「（双颊红涨如火……但既思道长之嘱，切不可怒……为了夫君，强啖之！）……咕咚……噫！入喉中竟硬如团絮，格格而下，停结胸间！」<br>**EN**: *"(My cheeks burn with shame... Yet remember the Daoist's words—for my husband, swallow it!) ...Ugh! In my throat it feels hard as knotted cotton, grating down to lodge inside my chest!"*
  - `mad_beggar` *(roaring with laughter)*: **ZH**: 「佳人爱我哉！！哈哈哈哈——！」<br>**EN**: *"The lovely lady TRULY loves me!! Hah-hah-hah-hah--!"*
  - `lady_chen` *(on Desolate Road / Qingdi Temple gate)*: **ZH**: 「他竟直入青帝庙而去……庙前庙后遍寻无踪，全然没了端兆……难道连最后一线生机也断绝了么？……食唾之羞、丧夫之痛，叫我唯有速死一途……先回书斋为夫君敛尸吧。」<br>**EN**: *"He stepped straight into Qingdi Temple... I searched front and back and found not a trace... Both my husband lost and my dignity shattered in the street—I wish only to die! Let me return and prepare his body for burial."*
- **Player Interactive Trigger**: Interactive Choice Prompt **`[E] 忆道长嘱托，忍辱强啖痰丸 (Swallow the Beggar's Pill)`** → playable short chase north into Qingdi Temple threshold (`[E] 入庙遍寻奇丐`), unlocking `act6_heart_restoration_epilogue`.

---

## Act 6 — `act6_heart_restoration_epilogue` (敛尸还心·异史氏曰)

### Shot `S20` — Embracing the Corpse & Coughing the Living Heart (`抱尸呕心`)
- **Act & Dynamic Party Roster**: Act 6 (`act6_heart_restoration_epilogue`) · `active_party_ids = ["lady_chen"]` (Solo Lady Chen!). `wang_sheng` lies as `pose_corpse_prone` on the study bier; two frightened household figures stand far back near the door (`家人伫望，无敢近者`).
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -28.0°`, `default_fov = 21.5°`, `Roof` dissolved `1.0` inside `ScholarsStudyPavilion`, `rack_focus_to(Vector3(5.0, 0.9, -3.5), 1.0, -4.0)` framing only Lady Chen clutching Wang Sheng's bier while distant onlookers stay blurred behind the doorway.
- **Lighting / Color Temp & Weather**: Somber indoor candlelight (`#F2A74B`, `energy = 2.0`), cold midnight slate shadows; the instant the heart drops into the chest, a radiant **steaming ruby-gold warm light** (`Color(1.0, 0.48, 0.28)`, `energy = 3.2`) pulses rhythmically like a heartbeat!
- **Character 8-Direction Blocking & Movement Paths**:
  - `lady_chen` walks `ne` (`walk_ne`) inside the pavilion (`家人伫望，无敢近者`), drops beside Wang Sheng's bier (`Vector3(4.9, 0.56, -3.5)`), executes `gesture_embrace_cough_w` (gathering his wound, weeping until hoarse, suddenly retching forward as the warm living heart drops directly into his open chest cavity!).
- **BGM / SFX Cues**: Quiet mournful solo guzheng; hoarse sobbing silence → wet resonant **lub-dub heartbeat thump** (`60 BPM` rhythmic pulse!) + rising steam hiss (`热气腾蒸如烟然`) + `AudioSynth.play_boost_chime(2)` golden miracle swell.
- **Dialogue Lines (Faithful Literary)**:
  - `lady_chen` *(hoarse weeping)*: **ZH**: 「阖家皆畏血秽，无敢近前者……王郎，唯有我独抱你尸、为你整理胸肠……呜啊——哭极声嘶，胸口怎么顿然翻涌欲呕……！」<br>**EN**: *"Everyone stands afar in terror of the blood... My husband, I alone will hold your body and tend your chest... Sob—my voice breaks, my throat heaves—!"*
  - `lady_chen` *(astonished gasp)*: **ZH**: 「——！！喉中结物突奔而出，不及回首，已落腔中！！……这……这是一颗活生生的人心！在胸腔里突突犹跃，热气腾蒸如烟然！！」<br>**EN**: *"--!! The hard knot in my throat burst forth and fell straight into his open chest!! ...Wait—it is a LIVING HUMAN HEART! Throbbing in his ribs, steaming warm like incense smoke!!"*
- **Player Interactive Trigger**: Approaching Wang Sheng's bier (`[E] 独抱夫尸敛伤`) followed by tactile **`Hold/Tap [E] 泣极呕心 (Cough Forth the Heart)`** interactive prompt!

---

### Shot `S21` — Silk Binding, Midnight Breath & Dawn Revival (`束帛复生`)
- **Act & Dynamic Party Roster**: Act 6 (`act6_heart_restoration_epilogue`) · `active_party_ids = ["lady_chen"]` → transitions on dawn awakening to `["wang_sheng", "lady_chen"]`!
- **Camera (Pitch / FOV / DoF Rack)**: Two continuous camera beats inside `ScholarsStudyPavilion`:
  1. **Midnight Binding**: Tight `21.5°` FOV over the bier as Lady Chen presses the chest shut and binds it tightly with white silk strips (`裂缣帛急束之`), then pulls a warm quilt (`覆以衾裯`) over him.
  2. **Dawn Awakening**: Camera gently tilts/pans (`orbit +6°`) as golden morning sunbeams pierce the lattice window (`dawn_clear` transition), Wang Sheng sits up (`idle_s`), clutching his healed coin-sized scar (`痂结如钱`).
- **Lighting / Color Temp & Weather**: Rain stops completely! Cold `#131A26` night melts through `#54483D` dusk into radiant warm dawn gold (`DirectionalLight3D` `(1.0, 0.88, 0.68)`, `energy = 1.15`, `fog = 0.008` warm mist). Vermilion lanterns extinguish naturally as Taiyuan wakes.
- **Character 8-Direction Blocking & Movement Paths**:
  - `lady_chen` holds his chest closed (`gesture_embrace_cough_w`), tears silk strips, wraps them swiftly, steps back (`idle_sw`) keeping vigil through midnight (`中夜启视`) and leaning close to listen for breath (`有鼻息矣`).
  - At dawn, `wang_sheng` rises from `pose_corpse_prone` → `idle_s` → `idle_se` facing Lady Chen; the two stand side by side on the sunlit study floor (`Vector3(4.6, 0.56, -3.4)` and `Vector3(5.3, 0.56, -3.4)`).
- **BGM / SFX Cues**: Soft rhythmic heartbeat fading into peaceful breathing; distant dawn temple bell; `AdaptiveBGM.set_mood("title")` warm serene guzheng & bronze bell resolution.
- **Dialogue Lines (Faithful Literary)**:
  - `lady_chen` *(urgent / tender)*: **ZH**: 「不可松懈！气自缝中氤氲而出——快以两手合拢胸腔，撕裂缣帛急急束紧，再覆以暖衾守候……」<br>**EN**: *"I dare not slacken! Warm vapor escapes between the ribs—press the chest shut with both hands, tear silk strips to bind it tight, and cover him with warm quilts..."*
  - `lady_chen` *(midnight joy)*: **ZH**: 「……已过中夜，再掀被启视——鼻息！有微弱温热的鼻息了！！」<br>**EN**: *"...Midnight has passed. Let me lift the quilt to look—breath! A warm, steady breath at his nose!!"*
  - `wang_sheng` *(dawn awakening / serene)*: **ZH**: 「……天明了吗？恍惚若梦，只觉腹间隐隐微痛……胸口竟已结痂如钱，寻即痊愈。陈氏……往后余生，我再不惑于虚幻皮相，唯愿与你相守白头。」<br>**EN**: *"...Has dawn come? All feels like a lingering dream, save a dull ache in my belly... A scar the size of a copper coin already closes the wound. Lady Chen... never again shall I be blinded by painted facades."*
- **Player Interactive Trigger**: Tactile prompt **`[E] 合腔束帛 · 守候至天明 (Bind Chest with Silk & Keep Dawn Vigil)`**. Completing S21 chains immediately into Shot `S22`.

---

### Shot `S22` — 《异史氏曰》, Credits & 4-Hero Free Roam (`异史氏曰`)
- **Act & Dynamic Party Roster**: Act 6 Finale (`ending_epilogue` → `postgame_free_roam`) · Credits unlock full **4-Hero Reunion Roster (`["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]`)**!
- **Camera (Pitch / FOV / DoF Rack)**: `pitch_degrees = -26.0°`, `default_fov = 24.5°`, `distance = 22.8`, sweeping slowly backward across sunlit post-rain Taiyuan Market (`TaiyuanBellTower`, `TaiyuanStoneBridge`, `ScholarsStudyPavilion`) framed under crisp 2.35:1 antique-gold letterbox bars before `CinematicCutsceneUI.show_epilogue_credits()` card rises center screen.
- **Lighting / Color Temp & Weather**: Full `dawn_clear` palette — golden morning rays catching damp flagstones (`hd2d_water.gdshader` canal sparkling pale jade-gold), all 4 heroes visible along the sunlit courtyard avenue once Free Roam begins.
- **Character 8-Direction Blocking & Movement Paths**:
  - During `《异史氏曰》`: Wang Sheng (`idle_sw`) and Lady Chen (`idle_se`) stand serenely on the courtyard steps; Iron-Crown Daoist (`idle_w` by North Gate) nods once and departs `n`; Mad Beggar (`idle_s` atop distant bridge) laughs silently, waves his gourd, and joins the Post-Game Reunion lineup upon selecting **Continue Free Roam**.
- **BGM / SFX Cues**: `AdaptiveBGM.set_mood("title")` serene guzheng + resonant bronze bell finale; `AudioSynth.play_boost_chime(2)` when End Credits card opens (`show_epilogue_credits()`).
- **Dialogue Lines (Verbatim Pu Songling Original + Bilingual Literary Rendering)**:
  - `chronicler` *(reflective)*: **ZH**: 「异史氏曰：愚哉世人！明明妖也，而以为美。迷哉愚人！明明忠也，而以为妄。然爱人之色而渔之，妻亦将食人之唾而甘之矣。天道好还，但愚而迷者不悟耳，可哀也夫！」<br>**EN**: *"Thus speaks the Chronicler: How foolish are mortals! Clearly a demon, yet taken for beauty. How blinded are fools! Clearly faithful counsel, yet dismissed as folly. Yet he who covets another's painted charm shall see his own wife swallow another's filth and count it sweet. Heaven's way ever turns full circle—alas, the blinded never awaken!"*
- **Player Interactive Trigger**: Advancing final `chronicler` line fires `cutscene_finished("ending_epilogue")` → `GameState.set_story_act("postgame_free_roam")` (`4-Hero Reunion Mode`!) → `CinematicCutsceneUI.show_epilogue_credits()` (`[Continue Free Roam]` with full 4-hero party & Stele Boss Replay, or `[Return to Title]`).
