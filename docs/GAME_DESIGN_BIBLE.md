# 《画皮·太原诡夜 / Painted Skin: Taiyuan Nocturne》 — Game Design Bible (`GAME_DESIGN_BIBLE.md`)

> **Version**: v2.0 — Faithful Literary Redesign (Organic POV Progression & Dynamic Party Architecture)  
> **Target Engine**: Godot 4.8 (`Forward Plus` Desktop + `gl_compatibility` WebAssembly HTML5) · `LUDUS-HARNESS v6.8` (`hd2d_3d_pixel_diorama`)  
> **Primary Reference**: [SOURCE_STORY_HUAPI.md](../docs/SOURCE_STORY_HUAPI.md) · [ART_BIBLE.json](../ART_BIBLE.json) · [SPACE_TIME_LOCK.json](../SPACE_TIME_LOCK.json)

---

## 1. Adaptation Philosophy & Narrative Integrity

### 1.1 Why We Abandon the "Forced 4-Hero Conga Line from Second 0"
In the v1 prototype ([taiyuan_market.gd](../godot_project/scripts/world/taiyuan_market.gd#L14), [desolate_temple_road.gd](../godot_project/scripts/world/desolate_temple_road.gd#L16), [game_state.gd](../godot_project/scripts/core/game_state.gd#L72-L222)), all four heroes (`wang_sheng`, `lady_chen`, `iron_daoist`, `mad_beggar`) march together in a 4-person trail from the very first frame of Taiyuan Market. That design breaks the psychological tension, dramatic irony, and moral arc of Pu Songling's original *Painted Skin* (《聊斋志异·画皮》):

1. **Solitude enables seduction & skepticism**: Wang Sheng must walk Taiyuan's misty lane **alone** when he meets the weeping beauty (`抱襆独奔`), and walk Taiyuan Market **alone** when the Iron-Crown Daoist warns him (`"君身邪气萦绕"`). If the Daoist and Lady Chen are already glued to Wang Sheng's heels at `t = 0`, neither Wang Sheng's concealment (`匿密室，过数日而人不知也`), nor his skepticism toward the Daoist (`意道士借魇禳以猎食者`), nor the shock of the window-peek (`蹑足而窗窥之`) makes narrative sense.
2. **The Heart-Rip reversal needs real vulnerability**: In Act 3, Wang Sheng returns to the inner bedroom with only the Fly-Whisk (`蝇拂`), terrified behind a bolted door while Lady Chen peeks out (`自不敢窥，使妻窥之`). The Demon's breach and murder of Wang Sheng (`裂生腹，掬生心而去`) is a devastating mid-story reversal that **forces a playable POV switch to Lady Chen**.
3. **Lady Chen is the true moral protagonist of the second half**: Pu Songling shifts the emotional weight of the tale from Wang Sheng's folly to Lady Chen's fierce devotion (`妻陈` → seeking the Daoist → South Courtyard exorcism → enduring public humiliation and beating from the Mad Beggar → swallowing the phlegm pill → clutching Wang Sheng's corpse and retching the living heart back into his chest).
4. **The Mad Beggar must remain an enigmatic trial-giver, not a starting DPS**: Having `mad_beggar` swing a frost staff beside Wang Sheng in Act 1 ruins his Act 5 reveal (`鼻涕三尺，卧粪土中`, `怒以杖击陈`, `强啖焉`, `入于庙中`). He belongs strictly to the Act 5 trial and unlocks as a bonus reunion hero only in **Post-Game Free Roam & Chapter Replay**.

### 1.2 Core Design Pillars
| Pillar | Rule | Literary Anchor |
| :--- | :--- | :--- |
| **Pillar 1 — Organic Solo-to-Duo POV Evolution** | Playable party size (`active_party_ids`) starts at **1 (`["wang_sheng"]`)**, shifts to **1 (`["lady_chen"]`)** after Wang Sheng falls, expands to **2 (`["iron_daoist", "lady_chen"]`)** for the South Courtyard Exorcism, returns to **1 (`["lady_chen"]`)** for the Beggar's Trial & Heart Restoration, and unlocks **4 (`["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]`)** only after credits. | `太原王生，早行` → `妻号…生已死` → `道士…即从生弟来` → `陈氏…与嫂俱往` → `天明，竟活` |
| **Pillar 2 — Non-Combat Escort Separation** | In Act 1, the Crimson Beauty (`painted_beauty`) walks behind Wang Sheng as a **non-combat escort follower NPC** (`escort_npc_id = "painted_beauty"`), never appearing in the battle roster or `PartyStatusDrawer`. | `生代携襆物，导与同归` |
| **Pillar 3 — Unabridged Literary Beats** | Preserve every iconic Pu Songling beat: `早行遇姝`, `匿斋密室`, `陈氏劝遣`, `暮市遇道`, `逾垝垣而窗窥`, `彩笔绘皮 / 振衣披身`, `荒郊长跪求拂`, `一更碎拂剜心`, `南院老妪现形`, `木剑枭首 / 葫芦吸烟 / 卷皮如画轴`, `疯丐杖击 / 强啖痰丸`, `抱尸呕心 / 缣帛急束 / 痂结如钱`, and `《异史氏曰》`. | `SOURCE_STORY_HUAPI.md` Lines 3–33 |
| **Pillar 4 — HD-2D 8-Direction Grounded Motion (`HD2D-8DIR-01`)** | Every playable character, escort NPC, and key story NPC uses true 8-compass-sector sprites (`s, sw, w, nw, n, ne, e, se`) plus bespoke narrative gestures instead of left/right `flip_h` alone. | `HD2DAnimatedActor.DIR8_NAMES` |
| **Pillar 5 — Gurney Ming-Qing Gothic Diorama** | Retain `SPACE_TIME_LOCK.json` (`-29.0°` pitch, `24.5°` FOV, Tilt-Shift DoF) and `ART_BIBLE.json` 60-30-10 ink-slate/timber/vermilion-amber-emerald palette across dawn mist, twilight rain, midnight terror, courtyard showdown, and dawn clearing. | `ART_BIBLE.json` & `SPACE_TIME_LOCK.json` |

---

## 2. 6-Act Dynamic POV & `active_party_ids` State Machine

### 2.1 Canonical Act & Roster Progression Table

| Act ID (`story_act`) | Title (ZH / EN) | `quest_step` Progression | Playable POV (`pov_character_id`) | Active Party (`active_party_ids`) | Escort / Co-Actor NPCs | Playable Zone(s) | Key Story Flags & Key Items | Combat & Audio Mood |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`act1_morning_encounter`** | **第一幕 · 太原早行·遇姝藏娇**<br>Act I · Misty Morning & The Hidden Beauty | `meet_beauty` → `escort_to_study` → `confide_wife` | `wang_sheng` | `["wang_sheng"]` (1 Hero) | `painted_beauty` (joins as trailing escort NPC once invited; enters Study Secret Chamber) | `market` (Dawn-Mist variant: softer cool blue-grey haze, morning lantern dimming) | Flags: `act1_met_beauty`, `act1_study_hidden`, `act1_chen_warned`<br>Items: `beauty_bundle` (temporary escort prop) | Non-combat narrative act (optional tutorial sparring disabled; `town` mood at gentle morning dynamic) |
| **`act2_market_warning_and_peek`** | **第二幕 · 暮市遇道·窗纸窥皮**<br>Act II · Market Warning & The Lattice Peek | `investigate_market` → `daoist_warning` → `scale_wall_peek` | `wang_sheng` | `["wang_sheng"]` (1 Hero) | Market NPCs (`watchman_zhao`, `apothecary_zhou`, `iron_daoist` stationary warning trigger; `painted_beauty` locked inside study) | `market` (Rainy Dusk transition) | Flags: `zhao_shadow_clue`, `daoist_warned_wang`, `wall_scaled`, `window_peek_seen`<br>Optional prep at Apothecary | No mandatory combat (`town` → tense silence/sting during `window_peek_climax`) |
| **`act3_seek_whisk_midnight_terror`** | **第三幕 · 荒郊求拂·一更剜心**<br>Act III · Seeking the Whisk & Midnight Terror | `seek_daoist_road` → `hang_whisk_door` → `midnight_watch` | `wang_sheng` | `["wang_sheng"]` (1 Hero) | `iron_daoist` (at Road Shrine/Brazier), `lady_chen` (non-combat house NPC in inner chamber during 1st-watch sequence) | `road` (solo flight; roaming `paper_wisp` & `grave_specter` skirmishes!) → `market` (inner chamber night event) | Flags: `road_daoist_met`, `whisk_hung`, `wang_heart_taken`<br>Key Items: `+whisk_talisman` (from Daoist, then shattered `-whisk_talisman` during breach!) | Solo Wang Sheng skirmishes on Road (`paper_wisp`, `grave_specter`, rebalanced for 1 hero) · `trail` → `battle` → `horror_silence` |
| **`act4_chen_seeks_daoist_exorcism`** | **第四幕 · 视角切换·陈氏寻道与南院伏妖**<br>Act IV · Lady Chen's Quest & South Courtyard Exorcism | `chen_fetch_daoist` → `investigate_south_courtyard` → `exorcise_painted_skin` | `lady_chen` (solo travel), then `iron_daoist` leads battle (`["iron_daoist", "lady_chen"]`) | Phase A: `["lady_chen"]` (1 Hero)<br>Phase B (South Courtyard): `["iron_daoist", "lady_chen"]` (2 Heroes!) | `erlang` (Wang Sheng's younger brother `二郎`, scout NPC guiding to Qingdi Temple & South Courtyard `南院`), `old_crone_disguise` (turns into Boss) | `market` → `road` (solo Lady Chen or evade ghosts) → `battle` (South Courtyard Exorcism Showdown) | Flags: `pov_switched_chen`, `erlang_dispatched`, `south_courtyard_found`, `boss_intro_seen`, `boss_p2_bark_seen`, `boss_defeated`<br>Key Items: `+bronze_exorcism_mirror` (story gift if not bought), `+painted_skin_scroll`, `+demon_gourd` | **Signature 2-Hero Boss Fight**: `["iron_daoist", "lady_chen"]` vs `painted_beauty` (Phase 1) → LIVE `azure_yaksha` (Phase 2). Moods: `trail` → `battle` → `boss_p2` |
| **`act5_beggar_trial`** | **第五幕 · 雨市乞药·疯丐试心**<br>Act V · Rainy Market & The Mad Beggar's Trial | `seek_mad_beggar` → `endure_beggar_trial` → `chase_qingdi_temple` | `lady_chen` | `["lady_chen"]` (1 Hero) | `mad_beggar` (target NPC in muddy market square), `erlang` (silent witness on edge), `market_crowd` (onlooker villagers) | `market` (Heavy rain, crowd ring around mud patch) → `road` / Qingdi Temple gate | Flags: `beggar_found`, `beggar_struck_chen`, `swallowed_phlegm_pill`, `beggar_vanished_temple`<br>Key Items: `+elixir_heart_lump` (internalized state flag) | Pure interactive emotional trial (no combat; `trail` / solemn rain ambience + dramatic chime on swallow) |
| **`act6_heart_restoration_epilogue`** | **第六幕 · 敛尸还心·异史氏曰**<br>Act VI · Heart Restoration & Chronicler's Epilogue | `mourn_and_restore` → `bind_and_dawn_vigil` → `postgame_free_roam` | `lady_chen` (restoration), then `wang_sheng` (post-game leader) | Restoration: `["lady_chen"]` (1 Hero)<br>Post-Game Unlock: `["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]` (4-Hero Reunion!) | `wang_sheng` (corpse/reviving in study), `chronicler` (Pu Songling epilogue narrator) | `market` (Study Inner Chamber night → Dawn clearing) → Full World Free Roam + Chapter Replay | Flags: `heart_coughed_in`, `silk_bound`, `wang_revived_dawn`, `epilogue_seen`, `postgame_unlocked`<br>Key Items: `+silk_bindings` (story prop) | Interactive mourning & rhythmic binding → `ending_epilogue` (`《异史氏曰》`) → Credits → Free Roam (`town` warm dawn palette) |

### 2.2 Party & State Transition Diagram (`GameState` FSM)
```
[Title Screen]
     │  (Start New Game)
     ▼
[act1_morning_encounter]  active_party_ids = ["wang_sheng"]   escort = "painted_beauty"
     │  (Hide beauty in study + Lady Chen warns Wang Sheng)
     ▼
[act2_market_warning_and_peek]  active_party_ids = ["wang_sheng"]   escort = ""
     │  (Zhao shadow clue + Daoist market warning + Scale wall + [E] Window Peek)
     ▼
[act3_seek_whisk_midnight_terror]  active_party_ids = ["wang_sheng"]
     │  (Flee to Road -> Daoist grants Exorcism Whisk -> Hang on bedroom door -> 1st Watch: Heart Ripped!)
     ▼
[act4_chen_seeks_daoist_exorcism]
     ├─ 4A Travel: active_party_ids = ["lady_chen"]  (Rush to Daoist + Erlang tracks South Courtyard)
     └─ 4B Boss:   active_party_ids = ["iron_daoist", "lady_chen"]  (South Courtyard: Beauty -> Yaksha -> Decapitate & Gourd)
     │  (Daoist departs; tells Chen of the Market Mad Beggar)
     ▼
[act5_beggar_trial]  active_party_ids = ["lady_chen"]
     │  (Beggar mocks & strikes Chen -> Interactive Trial: Swallow Phlegm Pill -> Chase to Qingdi Temple)
     ▼
[act6_heart_restoration_epilogue]  active_party_ids = ["lady_chen"]
     │  (Embrace corpse -> Cough up beating heart -> Bind with silk -> Midnight breath -> Dawn revival -> 《异史氏曰》)
     ▼
[postgame_free_roam]  active_party_ids = ["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]
     └─ (Full 4-Hero Reunion Mode + Apothecary & Road Replay + Boss Refight via Exorcism Stele)
```

---

## 3. Core Gameplay Systems

### 3.1 Overworld Exploration & Organic Follower System
- **Dynamic Party Projection (`TaiyuanMarketScene` & `DesolateTempleRoadScene`)**:
  - Instead of instantiating a hardcoded `HERO_IDS` 4-pack, overworld scenes read `GameState.get_active_party()` plus `GameState.escort_npc_id`.
  - **1-Hero Solo Mode** (Acts 1, 2, 3, 4A, 5, 6): Only the active POV protagonist spawns with camera target lock (`_camera_rig.target = _heroes[0]["holder"]`). This immediately creates spacious, haunting, lonely framing against Taiyuan's rain-slick flagstones and dark cypress groves.
  - **1-Hero + Escort NPC Mode** (Act 1 `escort_to_study`): `painted_beauty` follows Wang Sheng at `FOLLOW_STAGGER_M = 1.55m` (`_trail_points`), moving slightly slower (`0.88x` pace — `甚艰于步`), and does **not** render in `PartyStatusDrawer` or battle slots. Once Wang Sheng guides her across `TaiyuanStoneBridge` into `ScholarsStudyPavilion` (triggering the `0.45s` `Roof` dissolve), she enters the secret side alcove (`密室`) and detaches from the trail.
  - **2-Hero Exorcism Duo Mode** (Act 4B courtyard arrival): `iron_daoist` leads with `lady_chen` trailing at `1.55m`, projecting unity between Daoist authority and wifely courage.
  - **4-Hero Reunion Mode** (Post-Game): Unlocks the classic 4-hero conga trail (`["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]`) as an earned reward after clearing Act 6.
- **Occlusion & Environmental Polish**:
  - Retain `occluded_silhouette.gdshader` golden rim silhouette whenever any active hero or escort walks behind `ScholarsStudyPavilion` (before roof dissolve) or `TaiyuanWatchtower`.
  - Retain 4-surface footsteps (`stone`, `wood`, `grass`, `water`) synced to `GothicRainAtmosphere.spawn_step_dust()` and `AudioSynth.play_footstep()`.
  - **Time-of-Day Atmosphere Presets**: Extend `TaiyuanMarketScene` lighting/fog presets per act:
    - `dawn_mist` (Act 1): cool pearl-blue ambient `(0.36, 0.40, 0.46)`, light fog `0.012`, damp flagstones, sparse morning lantern glow.
    - `dusk_rain` (Act 2 & Act 5): classic `ART_BIBLE.json` twilight slate `#131A26` + vermilion `#D95338` lanterns + 42 rain streaks.
    - `midnight_terror` (Act 3 & Act 4A): deep ink shadow `#0C111C`, heavy fog `0.021`, desaturated ambient `0.58`, candle-amber focal hotspots only.
    - `dawn_clear` (Act 6 finale & Post-Game): warm amber-gold directional morning key `(1.0, 0.88, 0.68)`, rain stops (`RAIN_STREAK_COUNT` faded to 0 or mist motes), lanterns extinguished.

### 3.2 Stealth & Investigation: The Lattice Window-Peek (Act 2)
To make pu Songling's `门内杜，不得入。心疑所作，乃逾垝垣，则室门已闭。蹑足而窗窥之` feel playable rather than passive:
1. **Clue Gathering in Taiyuan Market**:
   - Wang Sheng encounters Iron-Crown Daoist on the market plaza (`"君身邪气萦绕"`), who leaves shaking his head (`"惑哉！世固有死将临而不悟者！"`).
   - Speaking to **Night Watchman Zhao (`watchman_zhao`)** by the stone bridge confirms the red-clad maiden casts **no shadow beneath his lantern (`灯下全无影子`)**.
   - Optional visit to **Apothecary Zhou (`apothecary_zhou`)** lets Wang Sheng stock `anshen_soup` / `qingxin_tea` and hear warnings about yin mist quenching his mugwort stove.
2. **Locked Study Gate & Scaling the Crumbling Wall (`逾垝垣`)**:
   - Returning to `ScholarsStudyPavilion` front steps, the front door is barred from within (`门内杜`). An interact marker `[E] 翻越矮墙 (Scale Crumbling Wall)` appears along the side garden wall (`Vector3(6.6, 0.0, -0.4)`).
   - Wang Sheng hops over the crumbling courtyard wall into the quiet rear/side lane behind the study.
3. **Stealth Creep & Lattice-Moisten Mechanic (`蹑足而窗窥之`)**:
   - Along the side lane (`WINDOW_PEEK_POS`), an eerie crimson-green pulse leaks through the oiled paper lattice.
   - Holding `[E]` (1.2s tactile progress bar: **"轻舐窗纸 · 窥探其中 / Moisten Lattice Paper · Peek Inside"**) triggers a quiet wet-paper tear SFX, switches camera to a tight 2.35:1 cinema letterbox close-up inside the study (reusing `build_study_interior()` + animated `azure_yaksha` & `painted_skin_scroll`), and plays the iconic transformation sequence (`window_peek_climax`) where the green-faced saw-toothed Yaksha paints the skin, tosses the brush, and shakes the skin onto its body like a robe!
   - **Flight Prompt**: Immediately after the cutscene, a brief panic cue (`兽伏而出` — "Crawl out silently and flee!") prompts Wang Sheng to dash north out of `NorthGhostJadeGate` onto `DesolateTempleRoadScene`.

### 3.3 Emotional Trial & Midnight Horror Sequences (Acts 3, 5, 6)
Not every climax in *Liaozhai* should be resolved by hitting an HP bar. Acts 3, 5, and 6 feature signature interactive dramatic systems:

1. **Act 3 — Midnight Bedroom Door & Scripted Tragedy (`一更剜心`)**:
   - After surviving Desolate Temple Road solo and kneeling before Iron-Crown Daoist to obtain `whisk_talisman`, Wang Sheng returns to the **Inner Chamber** (`内室`, nested inside/beside the courtyard residential wing or dedicated interior diorama bay).
   - Player interacts with the bedroom door (`[E] 悬镇邪蝇拂 / Hang Exorcism Whisk`).
   - At First Watch (`一更许`), scratching sounds (`戢戢有声`) pan from left/right audio channels. A prompt lets the player choose *"自己开窗察看 / Peek Yourself"* (Wang Sheng freezes in terror: *"不敢窥"*) → *"请陈氏窥之 / Ask Lady Chen to Peek"*.
   - Cutscene plays the Demon glaring at the whisk, gnashing fangs, retreating, returning with rage (`"道士吓我，终不然，宁入口而吐之耶！"`), tearing the whisk mesh into glowing shreds, bursting the door open, and **ripping out Wang Sheng's heart** (`_hitstop`, crimson flash, camera trauma `0.85`). Screen fades to somber ink-black as Lady Chen screams and the maidservant lights a candle (`生已死，腔血狼藉`), seamlessly handing player control to **Lady Chen**.

2. **Act 5 — The Mad Beggar's Trial (`雨市乞药·疯丐试心`)**:
   - Solo Lady Chen searches rainy Taiyuan Market following the Daoist's clue (`"时卧粪土中"`). She finds the filthy Mad Beggar (`mad_beggar`, mucus-stained sleeve gesture, sitting near the muddy south alley) surrounded by murmuring townsfolk.
   - **Three-Beat Interactive Trial**:
     - **Beat 1 — Kneel & Plead (`膝行而前`)**: Player moves close and presses `[E] 跪地哀求 (Kneel & Implore)`. Beggar laughs mockingly (`"佳人爱我乎？"` / `"人尽夫也，活之何为！"`).
     - **Beat 2 — Endure the Staff Blow (`忍痛受杖`)**: Beggar raises his bamboo staff and strikes Lady Chen (`hurt` animation + `flash_hit`, -15% HP non-lethal). Player is given a **Dialogue Resolve Choice**: `[A] 愤然起身离开 (Walk Away in Shame — loops back to Daoist warning reminder)` vs `[B] 伏地不退，再哀求之 (Stay Kneeling & Plead Again)`. Only steadfast resolve advances.
     - **Beat 3 — The Phlegm Pill (`咯痰唾盈把 · 食之！`)**: A crowd ring (`市人渐集如堵`) tightens around them. The Beggar spits phlegm/mud into his palm and thrusts it to her lips (`"食之！"`). Player sees a slow, heavy choice UI with heartbeat audio (`AdaptiveBGM` attenuated `-12 dB`):
       - **Option 1**: `[E] 忆道长嘱托，强啖之 (Remember the Daoist's Words — Swallow It)` → Lady Chen's portrait flushes crimson (`陈红涨于面`), then steels (`resolute`); hard cotton-like lump settles in her chest (`硬如团絮，停结胸间`), Beggar erupts in laughter (`"佳人爱我哉！"`), rises, and sprints away toward Qingdi Temple.
       - **Option 2**: `暂且迟疑 (Hesitate)` → Crowd jeers intensify; prompt warns *"若不食此物，夫君无复生之望"* until player chooses Option 1.

3. **Act 6 — Mourning & Heart Restoration (`敛尸还心`)**:
   - Inside the mourning chamber, relatives stand paralyzed at a distance (`家人伫望，无敢近者`).
   - Lady Chen approaches Wang Sheng's bier (`[E] 独抱夫尸、收理心腹`). During her tearful lament (`哭极声嘶`), a **tactile Hold/Tap `[E]` prompt** (*"泣极欲呕 — 按住 [E] 吐出胸中结物 / Cough Forth the Hidden Heart"*) triggers the miraculous expulsion: a glowing warm crimson-gold heart falls straight into Wang Sheng's open chest (`在腔中突突犹跃，热气腾蒸如烟然`)!
   - A second timed press (*"急以两手合腔，裂缣帛束之 / Press Chest Shut & Bind with Silk"*) seals the wound before warmth leaks away (`少懈，则气氤氲自缝中出`), transitioning into the midnight vigil (`有鼻息矣`), dawn awakening (`天明，竟活`), and Pu Songling's `《异史氏曰》`.

### 3.4 Dynamic-Party Break & Boost Tactical Combat (`PaintedSkinBattleScene`)
`PaintedSkinBattleScene` preserves the Octopath-inspired **BP Boost (`0..3`), Shield Break, Live Phase-2 Transformation, and 5-Element 3D VFX**, while adapting dynamically to the active roster size:

| Encounter | Act | Active Party Roster | Enemy / Boss Stats | Weaknesses & Shield Tuning | Tactical Purpose |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`paper_wisp`** (Optional/Skirmish) | Act 3 (or Post-Game) | `["wang_sheng"]` (Solo, 1 Hero)<br>*(or 4 Heroes Post-Game)* | **Solo-scaled**: HP `320`, Shield `2`, ATK `34`<br>*(4-Hero scale: HP `520`, Shield `3`, ATK `58`)* | `["fire", "staff", "sword"]` — Wang Sheng's `vermilion_talisman` (`fire`, 2 hits) breaks `paper_wisp` in a single Lv.0–1 Boost turn! | Teaches Solo Break & Boost resource conservation (`anshen_soup` / `qingxin_tea`) while Wang Sheng flees in panic along Desolate Temple Road. |
| **`grave_specter`** (Road Sentinel) | Act 3 (or Post-Game) | `["wang_sheng"]` (Solo, 1 Hero)<br>*(or 4 Heroes Post-Game)* | **Solo-scaled**: HP `480`, Shield `3`, ATK `46`<br>*(4-Hero scale: HP `880`, Shield `4`, ATK `84`)* | `["fire", "staff", "light", "frost"]` — Wang Sheng uses Lv.2/Lv.3 Boost `vermilion_talisman` (4 hits / 2+ hits) + `anshen_soup` sustain, **or may Flee (`[F1]` / Escape Road Skill)** since his true goal is reaching the Daoist alive! | Conveys genuine peril on Desolate Temple Road without needing a 4-man army. |
| **`painted_beauty` → `azure_yaksha`** (**Act 4 Story Boss**) | Act 4B (South Courtyard) | **`["iron_daoist", "lady_chen"]` (2 Heroes!)** | **2-Hero Story Balance**:<br>HP `1650`, Phase 1 Shield `4`, Phase 2 (`<=50% HP`) Shield `6`, ATK `78` (P2 `x1.30`) | `["sword", "light", "fire"]` — **Iron-Crown Daoist** breaks with `peachwood_slash` / `five_thunder_whisk` (`sword`, multi-hit + thunder) and high ATK; **Lady Chen** breaks with `mirror_beam` (`light`, `古铜照妖镜`) and keeps both alive with `orchid_mend` (`heal`)! | **Signature Duo Synergy**: Mirrors Pu Songling's exact scene — the Daoist strikes with Peachwood Sword & Fly-Whisk while Lady Chen's Bronze Mirror exposes the demon and heals! |
| **`painted_beauty` → `azure_yaksha`** (**Post-Game Replay**) | Post-Game (via Stele) | `["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]` (4 Heroes!) | **4-Hero Mastery Balance**:<br>HP `2400`, Phase 1 Shield `6`, Phase 2 Shield `8`, ATK `112` (P2 `x1.35`) | `["sword", "light", "fire", "frost"]` — All 4 party elements active simultaneously (`vermilion_talisman`, `mirror_beam`, `five_thunder_whisk`, `gourd_frost`). | Rewards players who unlock the 4-Hero Reunion mode with full-roster tactical depth. |

> **Design Rule — Dynamic Encounter Scaling (`_compute_scaled_enemy_stats`)**:  
> Never hardcode 4-hero HP/Shield when `active_party_ids.size() <= 2`. `PaintedSkinBattleScene._ready()` multiplies enemy `max_hp`, `max_shield`, and `atk` using a party-size scaling table (`party_count == 1`: `0.55x HP`, `max(2, shield-2)`, `0.58x ATK`; `party_count == 2`: `0.70x HP`, `max(4, shield-2)`, `0.72x ATK`; `party_count >= 3`: `1.0x`), while ensuring enemy weaknesses always include at least one damage type owned by the current active roster!

---

## 4. 8-Direction Character Motion Standard (`HD2D-8DIR-01`)

### 4.1 Architecture Hook (`HD2DAnimatedActor`)
[hd2d_animated_actor.gd](../godot_project/scripts/core/hd2d_animated_actor.gd#L8-L141) already implements the 8-direction runtime contract:
- `DIR8_NAMES: Array[String] = ["e", "se", "s", "sw", "w", "nw", "n", "ne"]` (counter-clockwise / screen-XZ `atan2(move_xz.y, move_xz.x)` sectors at `45°` increments).
- `_detect_8way_capability()` checks `has_animation(&"walk_s") && has_animation(&"walk_n") && has_animation(&"walk_w") && has_animation(&"walk_e")`.
- `update_locomotion(move_xz: Vector2, is_moving: bool)` switches cleanly between `walk_<dir8>` and `idle_<dir8>` with `flip_h = false`.
- **Current Gap**: Existing `.tres` sheets (`wang_sheng_frames.tres`, `lady_chen_frames.tres`, etc.) currently contain only 6 single-direction rows (`idle`, `walk`, `attack`, `cast`, `hurt`, `victory`), and `taiyuan_market.gd` / `desolate_temple_road.gd` still call `actor.flip_h = ...` + `actor.play_state("walk")` instead of `actor.update_locomotion(...)`.

### 4.2 Authoritative 8-Direction Sprite & Animation Matrix

All 5 principal characters **MUST** adhere to the `HD2D-8DIR-01` cell/grounding contract:
- **Projection & Anchor**: Perspective-matched Ming-Qing pixel art (`TEXTURE_FILTER_NEAREST`, `ALPHA_CUT_DISCARD`, `BILLBOARD_FIXED_Y`), bottom-center ground anchor (`offset = Vector2(0, frame_h * 0.5)`, feet flush at `ground_y` with `<= 1px` drift on grounded loops).
- **Pixel Scale**: Overworld `0.0086` (`HERO_PIXEL_SIZE`); Battle Heroes `0.0138`; Boss Phase 1 `0.0155` → Boss Phase 2 `0.0168`.
- **8 Compass Facings (`dir8`)**:
  - `s` (Front / Camera-facing), `sw` (Front-Left 3/4), `w` (Left Profile), `nw` (Back-Left 3/4), `n` (Back / Away from camera), `ne` (Back-Right 3/4), `e` (Right Profile), `se` (Front-Right 3/4).
  - *Strict Rule*: `e/ne/se` and `w/nw/sw` may be true asymmetric renders (preserving sword-hand/brush-hand/hairpin chirality — e.g., Daoist's sword on right hip, Wang Sheng's scroll bag on left shoulder), NOT naive horizontal mirroring when wielding props!

#### Character Animation Specification Table

| Character (`id`) | Overworld Role Across Acts | Standard 8-Dir Locomotion (`8 × [idle + walk] = 16 clips`) | Combat Clips (6 clips) | Bespoke Story-Gesture Clips (`loop=false` / held poses) | Visual Silhouettes & Prop Rules per Facing |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`wang_sheng`**<br>王生 | Playable POV (Acts 1–3, Post-Game); Victim/Reviving NPC (Acts 4–6) | `idle_<dir8>` (4f @ 5fps, loop)<br>`walk_<dir8>` (6f @ 9fps, loop) | `attack` (5f @ 12fps)<br>`cast` (4f @ 8fps)<br>`hurt` (3f @ 10fps)<br>`victory` (4f @ 7fps) | `gesture_carry_bundle_<e\|w\|n\|s>` (carrying crimson beauty's bundle in Act 1)<br>`gesture_peek_window_ne` (crouched leaning toward lattice at `WINDOW_PEEK_POS`, rubbing eye/peering)<br>`gesture_kneel_beg_n` (deep kowtow kneeling before Daoist in Act 3)<br>`pose_corpse_prone` (lying supine on bier, pale chest wound for Acts 4–6) | Indigo-slate Ming scholar robe, white collar trim, black gauze square cap (`儒巾`); rear facings (`n, nw, ne`) show cap ribbons (`飘带`) swaying; Act 1 carry pose adds crimson bundle under left arm. |
| **`lady_chen`**<br>陈氏 | House NPC (Acts 1, 3); Playable POV (Acts 4–6); Party (Post-Game) | `idle_<dir8>` (4f @ 5fps, loop)<br>`walk_<dir8>` (6f @ 9fps, loop) | `attack` (5f @ 12fps, Mirror Strike)<br>`cast` (4f @ 8fps, Orchid Mend)<br>`hurt` (3f @ 10fps)<br>`victory` (4f @ 7fps) | `gesture_peek_door_n` (Act 3 cautious door-crack peek)<br>`gesture_kneel_plead_e` (Act 5 knee-walking `膝行而前` & enduring blow)<br>`gesture_swallow_pill_s` (Act 5 flushed face, hand to throat)<br>`gesture_embrace_cough_w` (Act 6 leaning over bier, retching heart & binding silk strips) | Warm apricot-ivory jacket over pleated teal-indigo skirt (`襦裙`), jade hairpin visible on `n/nw/ne` back views; carries bronze mirror satchel at waist in Act 4+. |
| **`iron_daoist`**<br>铁冠道人 | Market/Road NPC (Acts 2, 3); Lead Hero (Act 4B); Party (Post-Game) | `idle_<dir8>` (4f @ 5fps, loop)<br>`walk_<dir8>` (6f @ 9fps, loop) | `attack` (5f @ 12fps, Peachwood Slash)<br>`cast` (4f @ 8fps, Five-Thunder Whisk)<br>`hurt` (3f @ 10fps)<br>`victory` (4f @ 7fps) | `gesture_point_warning_<s\|sw\|w>` (Act 2 hand-seal pointing at Wang Sheng's brow)<br>`gesture_grant_whisk_s` (Act 3 extending horsetail fly-whisk)<br>`gesture_decapitate_finish` (Act 4B finisher sweeping Peachwood Sword)<br>`gesture_gourd_inhale` (Act 4B holding gourd aloft drawing black smoke) | Iron-topped Daoist crown (`铁冠`), dark slate-ochre crane robe with Bagua trim, horsetail whisk (`蝇拂`) in left hand, Peachwood Sword slung diagonally on back (`n/nw/ne` clearly shows sword hilt over right shoulder). |
| **`painted_beauty`**<br>红衣美人 / 胭脂画皮<br>*(+ `old_crone` variant)* | Escort NPC (Act 1); Hidden Study NPC (Act 2); Demon Intruder (Act 3); Phase 1 Boss (Act 4B) | `idle_<dir8>` (4f @ 5fps, loop)<br>`walk_<dir8>` (6f @ 9fps, loop — slower graceful sway `0.85x` speed) | `attack` (5f @ 12fps, Crimson Silk)<br>`cast` (4f @ 8fps)<br>`hurt` (3f @ 10fps)<br>`victory` (4f @ 7fps) | `gesture_weep_limp_<s\|se\|e>` (Act 1 holding bundle, wiping cheek `甚艰于步`)<br>`gesture_paint_skin_yaksha` (Act 2 cutaway: Yaksha crouched over human skin with crimson brush)<br>`gesture_don_skin_transform` (Act 2/4 transition: shaking skin like a coat `举皮如振衣状`)<br>`gesture_tear_whisk` (Act 3 fury: ripping fly-whisk in two)<br>`pose_old_crone_idle` (Act 4B South Courtyard initial disguise before Daoist strikes) | Scarlet-vermilion Ming-Qing pleated dress with trailing ribbons, pale moonlit skin, hair ornaments; `n/nw/ne` show trailing crimson sleeves & dark cascade hair; Phase 2 swaps live to `azure_yaksha_frames.tres`. |
| **`mad_beggar`**<br>市井奇丐 | Trial NPC (Act 5); Post-Game Party Member | `idle_<dir8>` (4f @ 5fps, loop — drunken sway)<br>`walk_<dir8>` (6f @ 9fps, loop — staggering limp-glide) | `attack` (5f @ 12fps, Bamboo Strike)<br>`cast` (4f @ 8fps, Gourd Frost)<br>`hurt` (3f @ 10fps)<br>`victory` (4f @ 7fps) | `gesture_sprawl_mud_s` (Act 5 lounging/sprawling in mud singing `颠歌道上`)<br>`gesture_staff_strike_w` (Act 5 whipping bamboo staff downward)<br>`gesture_spit_pill_s` (Act 5 thrusting cupped hand forward `食之！`)<br>`gesture_laugh_stride_n` (Act 5 striding briskly away without looking back `行已不顾`) | Tattered hemp patchwork robe (`百衲衣`), jade-teal wine gourd on hip, knotted bamboo staff in right hand, disheveled topknot; `n/nw/ne` highlights the gourd swaying at lower back. |

### 4.3 Facing & Camera Alignment Rules (`HD2D-8DIR-01`)
- **Movement Vector Mapping**: Every frame in `_process()`, compute `var move_xz := Vector2(move_vec.x, move_vec.y)` (where `+X` is East, `+Y` is South toward camera, `-Y` is North away from camera) and call `actor.update_locomotion(move_xz, is_moving)`.
- **Follower Facing**: Trailing companions or Act 1 escort `painted_beauty` compute `var f_dir := Vector2(h_vel.x, h_vel.z)` and call `h_actor.update_locomotion(f_dir, h_spd > 0.35)` so companions turn smoothly around corners on `TaiyuanStoneBridge` and `TempleRoadBridge` instead of snapping left/right.
- **Dialogue Facing**: When `[E]` interaction starts between the POV hero and an NPC (`watchman_zhao`, `apothecary_zhou`, `iron_daoist`, `mad_beggar`), both actors call `set_facing_dir8(HD2DAnimatedActor.vector_to_dir8(delta_xz), "idle")` so characters face each other across all 8 directions!

---

## 5. Pacing, Economy & Progression Curve

### 5.1 Playtime & Dramatic Pacing Budget (~25–35 Minutes Complete Run)
| Act | Target Duration | Pacing Beat | Tension Arc |
| :--- | :--- | :--- | :--- |
| **Act 1** | 3–4 min | Calm before storm, eerie curiosity | Low → Mild Unrest (`陈氏劝遣`) |
| **Act 2** | 5–6 min | Market clues, shopping prep, window horror climax | Rising Dread → **Spike 1 (Window Reveal)** |
| **Act 3** | 5–7 min | Panic flight on Desolate Road, obtaining whisk, midnight tragedy | Urgent Flight → False Relief → **Shock Crash (Heart Ripped!)** |
| **Act 4** | 6–8 min | Lady Chen takes charge, South Courtyard hunt, 2-Hero Exorcism Boss | Grief → Resolve → **Action Climax (Yaksha Phase 2)** |
| **Act 5** | 3–4 min | Rainy market search, humiliation, swallow trial | Quiet Suffering → **Emotional Peak (`强啖痰丸`)** |
| **Act 6** | 3–4 min | Corpse lament, heart cough, dawn miracle, `《异史氏曰》` | Catharsis → Transcendence → Post-Game Unlock |

### 5.2 Economy & Progression Curve (Wen 文钱 & EXP)
Existing constants in [rpg_data.gd](../godot_project/scripts/core/rpg_data.gd#L6-L120) and [game_state.gd](../godot_project/scripts/core/game_state.gd#L9-L32) are preserved and tuned for the dynamic party economy:

- **Shared Household Purse & Satchel**: `gold` (`180 文` starting), `inventory` (`anshen_soup ×2`, `qingxin_tea ×1`), `owned_equipment`, and `party_exp` (`EXP_PER_LEVEL = 120`) remain stored at household/account scope in `GameState` so **when POV switches from Wang Sheng to Lady Chen in Act 4, she retains every coin, potion, and heirloom bought earlier!**
- **EXP & Level Curve**:
  - Act 1–2: Lv.1 (`0 EXP`). Players earn `0–180 文` (start `180 文`); Apothecary Zhou sells `anshen_soup` (`45 文`, `+280 HP` party), `qingxin_tea` (`55 文`, `+45 SP`), `peachwood_sword` (`140 文`, `iron_daoist +15 ATK`), `bronze_exorcism_mirror` (`150 文`, `lady_chen +16 ATK`).
  - **Smart Budget Decision in Act 2/4**: With `180 文` start + `90 文` (`CHEST_GOLD_REWARD` on Road) + `65 文` (`paper_wisp`) + `95 文` (`grave_specter`) = **`430 文` total pre-boss income**. Subtracting `30 文` Rest (`REST_COST`) and `1–2` potions (`45–90 文`), players can comfortably afford **both** `peachwood_sword` (`140 文`) and `bronze_exorcism_mirror` (`150 文`) right before the Act 4B South Courtyard Boss!
  - **Level Progression**:
    - `paper_wisp` (`45 EXP`) + `grave_specter` (`75 EXP`) = **`120 EXP` → Exact Level-Up to Lv.2** before Act 4B Boss!
    - Clearing `painted_beauty` (`280 EXP`, `340 文`) pushes total EXP to **`400 EXP` → Lv.4** heading into Post-Game Free Roam!
  - **Lady Chen Act 4 Story Safeguard**: If the player skipped buying `bronze_exorcism_mirror` in Act 2, Lady Chen brings her heirloom mirror automatically at the start of Act 4 (`story_flags["chen_heirloom_mirror"]` or gifting/discounting `bronze_exorcism_mirror` during `act4_chen_seeks_daoist_exorcism` so she always has her `mirror_beam` light skill active).

---

## 6. Concrete Refactor Blueprint (Godot 4.8 Codebase)

Below is the exact, symbol-verified refactoring plan targeting the existing codebase in `godot_project/`.

### 6.1 [game_state.gd](../godot_project/scripts/core/game_state.gd)
Currently lines `35–36` and `72–222` initialize `var party: Array[Dictionary] = []` with all 4 heroes simultaneously, and lines `416–514` serialize `party` without act/POV tracking.

1. **Add Dynamic POV & Roster State Variables** (below `quest_step` around line `28`):
   ```gdscript
   var story_act: String = "act1_morning_encounter"
   var pov_character_id: String = "wang_sheng"
   var active_party_ids: Array[String] = ["wang_sheng"]
   var escort_npc_id: String = "" # e.g. "painted_beauty" during Act 1 escort
   var postgame_unlocked: bool = false
   var roster_templates: Dictionary = {} # keyed by hero_id ("wang_sheng", "lady_chen", "iron_daoist", "mad_beggar")
   ```
2. **Refactor `reset_party()` → `_init_roster_templates()` + `set_active_party(ids: Array[String], preserve_stats: bool = true)`**:
   - Store all 4 hero definitions (including stats, `skills`, `frames`, `sprite`, `atk` bonuses from `owned_equipment`) inside `roster_templates[hero_id]`.
   - Write `set_active_party(ids: Array[String], heal_full: bool = false) -> void`:
     - Syncs current `party` HP/SP/equipment back into `roster_templates`.
     - Rebuilds `active_party_ids` and `party` array **containing only the heroes in `ids`**. Because `PaintedSkinBattleScene`, `PartyStatusDrawer`, `rest_at_inn()`, `use_consumable()`, and `buy_item()` already iterate `GameState.party`, keeping `party` dynamically filtered guarantees immediate compatibility while fixing `buy_item()` (lines `272–275`) to check `roster_templates` as well as `party` so equipment bought before a hero joins still applies!
   - Update `get_active_party() -> Array[Dictionary]` and `set_story_act(act_id: String) -> void` helper:
     - `"act1_morning_encounter"` → `pov = "wang_sheng"`, `active_party_ids = ["wang_sheng"]`
     - `"act2_market_warning_and_peek"` → `pov = "wang_sheng"`, `active_party_ids = ["wang_sheng"]`, `escort_npc_id = ""`
     - `"act3_seek_whisk_midnight_terror"` → `pov = "wang_sheng"`, `active_party_ids = ["wang_sheng"]`
     - `"act4_chen_seeks_daoist_exorcism"` (Travel) → `pov = "lady_chen"`, `active_party_ids = ["lady_chen"]`
     - `"act4_chen_seeks_daoist_exorcism"` (South Courtyard Boss flag `south_courtyard_found`) → `pov = "iron_daoist"`, `active_party_ids = ["iron_daoist", "lady_chen"]`
     - `"act5_beggar_trial"` → `pov = "lady_chen"`, `active_party_ids = ["lady_chen"]`
     - `"act6_heart_restoration_epilogue"` → `pov = "lady_chen"`, `active_party_ids = ["lady_chen"]`
     - `"postgame_free_roam"` → `pov = "wang_sheng"`, `active_party_ids = ["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]`, `postgame_unlocked = true`
3. **Fix `reset_for_new_game()`** (lines `225–240`):
   - Set `story_act = "act1_morning_encounter"`, `pov_character_id = "wang_sheng"`, `escort_npc_id = ""`, `postgame_unlocked = false`, `quest_step = "meet_beauty"`, and call `set_active_party(["wang_sheng"], true)`.
4. **Fix `award_battle_victory(enemy_id: String)`** (lines `359–409`):
   - Level-up stat increases must update **all entries in `roster_templates`** (not only currently active `party`), so `iron_daoist` and `lady_chen` gain levels earned by Wang Sheng in Act 3.
   - Change `grave_specter` drop in Act 3: `whisk_talisman` is granted by **Iron-Crown Daoist on Desolate Road** (`act3_daoist_grant_whisk`), not dropped by `grave_specter` (or `grave_specter` guards the path to the Daoist's ruined shrine).
5. **Update `save_game()` / `load_game()`** (lines `416–514`):
   - Bump `"version": 2`, serialize `story_act`, `pov_character_id`, `active_party_ids`, `escort_npc_id`, `postgame_unlocked`, and `roster_templates` (with backwards-compatible fallback if loading a v1 save).

### 6.2 [story_director.gd](../godot_project/scripts/core/story_director.gd)
Currently lines `47–349` contain 7 monolithic cutscenes written for the 4-hero group (`opening_prologue` has all 4 heroes + beauty + beggar talking in the market at once!).

1. **Add Portrait Entries** (`PORTRAIT_MAP` & `SPEAKER_COLORS`, lines `7–29`):
   - Add `"erlang"` (Wang Sheng's younger brother `二郎`, fallback portrait or dedicated asset `portrait_erlang.png` when generated) and `"old_crone"` (`南院老妪`, sharing/tinting `portrait_painted_beauty.png` until bespoke art exists).
2. **Replace & Expand `SCENE_HEADERS` and `CUTSCENES` for Exact 6-Act Literary Cutscenes** (mapped cleanly to Storyboard `S01`–`S22`):
   - `act1_meet_beauty` (S01–S02: Wang Sheng solo meets weeping Crimson Beauty)
   - `act1_study_and_wife_warning` (S03–S04: Hiding in secret chamber, Lady Chen warns Wang Sheng)
   - `act2_daoist_warning` (S06: Iron-Crown Daoist warns Wang Sheng alone in Taiyuan Market)
   - `window_peek_climax` (S07–S08: Rewrite to **Wang Sheng ALONE** scaling wall & peeking through lattice — remove `lady_chen` and `iron_daoist` from lines `155–169`!)
   - `act3_kneel_for_whisk` (S09–S10: Wang Sheng kneels on Desolate Road, Daoist compassionately bestows `镇邪蝇拂` & names Qingdi Temple)
   - `act3_midnight_heart_ripped` (S11–S12: First watch door peeking with Lady Chen, Demon shatters whisk & rips out Wang Sheng's heart!)
   - `act4_chen_seeks_daoist` (S13–S14: POV switch to Lady Chen, Erlang fetches Daoist, tracking to South Courtyard old crone)
   - `boss_confrontation` (S15: **2-Hero Exorcism** — Iron-Crown Daoist & Lady Chen confront Crimson Painted Beauty; remove Wang Sheng and Mad Beggar lines!)
   - `boss_phase2_bark` (S16A: **2-Hero Battle** — Skin tears off, Azure-Fanged Yaksha emerges; replace Mad Beggar line `291–297` with Lady Chen's Mirror Ward shout!)
   - `act4_exorcism_gourd_scroll` (S16B: Wood sword decapitation, smoke into gourd, rolling painted skin like a painting scroll)
   - `act5_beggar_trial_intro` & `act5_beggar_swallow_and_vanish` (S17–S19: Mad Beggar mockery, beating, swallowing phlegm pill, vanishing into Qingdi Temple)
   - `ending_epilogue` (S20–S22: Lady Chen embraces Wang Sheng's corpse, coughs up steaming heart, binds with silk strips, dawn revival, verbatim Pu Songling `《异史氏曰》`).
3. **Add `ACT_METADATA: Dictionary`** so `PartyStatusDrawer` and scene banners display Act-accurate titles & role descriptions.

### 6.3 [main.gd](../godot_project/scripts/core/main.gd)
Currently lines `82–193` hardcode `opening_prologue` on market load and assume `boss_confrontation` always goes straight to `ending_epilogue`.

1. **Act-Driven Scene & Cutscene Routing**:
   - In `_load_market()`, replace `if play_prologue_if_unseen` with act-aware entry triggers:
     - Act 1 new game: set morning atmosphere, spawn `painted_beauty` escort NPC at West Lane (`Vector3(-6.2, 0.0, 4.2)`), trigger `act1_meet_beauty` on first approach or entry.
     - Act 3 return from Road with `whisk_talisman`: load Inner Study Night state so interacting with the bedroom door triggers `act3_midnight_heart_ripped` → automatically transitions `GameState.set_story_act("act4_chen_seeks_daoist_exorcism")` with `active_party_ids = ["lady_chen"]`!
   - In `_on_cutscene_finished(scene_key: String)` (lines `184–192`):
     - `"act1_study_and_wife_warning"` → advance to `"act2_market_warning_and_peek"`, swap market time-of-day to `dusk_rain`, spawn `iron_daoist` in market plaza.
     - `"window_peek_climax"` → advance to `"act3_seek_whisk_midnight_terror"`, set `quest_step = "seek_daoist_road"`.
     - `"act3_midnight_heart_ripped"` → switch POV to `lady_chen` (`["lady_chen"]`), set `story_act = "act4_chen_seeks_daoist_exorcism"`, reload/update Market for tragic night vigil & Erlang's arrival.
     - `"act4_exorcism_gourd_scroll"` → switch back to solo `["lady_chen"]`, set `story_act = "act5_beggar_trial"`, reload `market` with `mad_beggar` + market crowd ring!
     - `"act5_beggar_swallow_and_vanish"` → advance to `"act6_heart_restoration_epilogue"` (Lady Chen returns to mourning study).
     - `"ending_epilogue"` → call `GameState.set_story_act("postgame_free_roam")` (`4-Hero Reunion`!), then `_cutscene_ui.show_epilogue_credits()`.
2. **Update `_on_battle_finished(victory, enemy_id)`** (lines `164–174`):
   - When `enemy_id == "painted_beauty"` or `"azure_yaksha"` in Act 4: play `act4_exorcism_gourd_scroll` **first** (instead of jumping straight to `ending_epilogue`!), so Act 5 (`act5_beggar_trial`) and Act 6 (`act6_heart_restoration_epilogue`) actually play out as full interactive acts!
   - Only if `GameState.postgame_unlocked` is already true (Stele Boss Replay) does beating the Boss return straight to Post-Game Free Roam.
3. **Update `_run_capture_demo()`** (lines `204–258`):
   - Ensure `--capture-demo` cleanly showcases Act 1 solo/escort or Act 2 window peek, Act 3/4 road, and Act 4B 2-hero Yaksha break without breaking CI visual regression gates.

### 6.4 [taiyuan_market.gd](../godot_project/scripts/world/taiyuan_market.gd)
Currently hardcodes 4 heroes (`HERO_IDS` at line `14`, `_build_npcs_and_party` at lines `471–525`, `_process` lines `933–975` using `flip_h` and `play_state("walk")`).

1. **Dynamic Party Spawning (`_rebuild_active_party()`)**:
   - Remove static `HERO_IDS` spawning; read `GameState.get_active_party()` and instantiate only `active_party_ids.size()` hero holders (`1`, `2`, or `4`), plus an optional trailing `escort_holder` if `GameState.escort_npc_id == "painted_beauty"` in Act 1 (`0.88x` follow lerp along `_trail_points`).
   - Connect to a `GameState.party_changed` signal (or call `_rebuild_active_party()` after act transitions) so POV switches cleanly hot-swap the overworld actor without stale followers.
2. **True 8-Direction Locomotion Upgrade (`HD2D-8DIR-01`)**:
   - Replace lines `941–943` (`leader_actor.flip_h = move_vec.x < 0.0; leader_actor.play_state("walk")`) with:
     ```gdscript
     leader_actor.update_locomotion(move_vec, true)
     ```
     and idle line `958` with `leader_actor.update_locomotion(Vector2.ZERO, false)`.
   - Replace companion loop lines `970–975` with `h_actor.update_locomotion(Vector2(h_vel.x, h_vel.z), h_spd > 0.45)`.
   - Update silhouette quad flip (`line 990`): derive horizontal mirror or hide `sil_quad` directional mismatch using `leader_actor.current_dir8` (`"w"`/`"nw"`/`"sw"`).
3. **Act-Specific Landmarks & Interactables (`_update_interact_prompt` & `_trigger_interaction`)**:
   - **Act 1**: West Lane `PaintedBeautyNPC` at `Vector3(-6.4, 0.0, 4.2)` (`[E] 询问独行哭泣的女子`), Study Pavilion entrance (`[E] 安置佳人于书斋密室`), Inner Door (`[E] 告知妻子陈氏`).
   - **Act 2**: `IronDaoistNPC` on Plaza (`Vector3(-0.6, 0.0, 2.2)` — triggers `act2_daoist_warning`), Watchman Zhao shadow clue, Wall Scale point (`Vector3(6.6, 0.0, -0.4)`), and Candlelit `WINDOW_PEEK_POS` (`[E] 轻舐窗纸 · 窥探书斋` — gated until `daoist_warned_wang` and `wall_scaled` or guided cleanly).
   - **Act 3 Night**: Study Inner Door (`Vector3(2.8, 0.0, -1.6)`) → `[E] 悬镇邪蝇拂于寝门` → triggers midnight sequence.
   - **Act 4A**: `ErlangNPC` (`二郎`) by courtyard steps → `[E] 遣二郎奔告道长 / 往荒郊寻铁冠道长`.
   - **Act 5**: `MadBeggarNPC` (`Vector3(-1.2, 0.0, 3.8)`) surrounded by `6` village onlooker sprites (`市人如堵`) → launches the 3-beat interactive Beggar Trial modal!
   - **Act 6**: Mourning Study Bier (`Vector3(4.9, 0.56, -3.5)`) inside roof-dissolved Study Pavilion → launches interactive Heart Cough & Silk Binding sequence!
4. **Act-Specific Time-of-Day Atmosphere (`apply_act_atmosphere(act_id)`)**:
   - Modulate `TaiyuanMoonlight`, `WorldEnvironment`, lantern `OmniLight3D` energies, and `MarketRainAtmosphere` rain intensity across `dawn_mist` (Act 1), `dusk_rain` (Act 2/5), `midnight_terror` (Act 3/4), and `dawn_clear` (Act 6/Post-Game).

### 6.5 [desolate_temple_road.gd](../godot_project/scripts/world/desolate_temple_road.gd)
Currently hardcodes 4 heroes (`HERO_IDS` at line `16`, `_build_party_and_ghosts` lines `437–491`, `flip_h` at lines `1057–1089`).

1. **Dynamic Party Spawning & 8-Direction Locomotion**:
   - Read `GameState.get_active_party()` instead of `HERO_IDS` (solo `wang_sheng` in Act 3; solo `lady_chen` in Act 4A; `["iron_daoist", "lady_chen"]` in Act 4B return; 4 heroes in Post-Game).
   - Replace `flip_h` + `play_state("walk"/"idle")` at lines `1057–1090` with `leader_actor.update_locomotion()` and `h_actor.update_locomotion()`.
2. **Add Act-Sensitive Road Landmarks**:
   - **Iron-Crown Daoist Shrine Camp** near `BRAZIER_POS` (`Vector3(-3.6, 0.0, 5.2)`) in **Act 3** (`iron_daoist` standing by the exorcism brazier; `[E] 长跪求道长救命` → grants `whisk_talisman` + triggers `act3_kneel_for_whisk`!) and in **Act 4A** (Lady Chen/Erlang rallying him → sets `south_courtyard_found`, switches roster to `["iron_daoist", "lady_chen"]`, unlocks `NorthBossGate`!).
   - **Qingdi Temple (`青帝庙`) Gate / Ruined Altar** at the north fork (`Vector3(-2.5, 0.0, -7.2)` or `NORTH_GATE_POS` context-relabelled per act):
     - Act 3: Daoist bids Wang Sheng farewell here (`约会于青帝庙`), pointing him back through `SouthMarketGate` to hang the whisk.
     - Act 4B: `NorthBossGate` becomes **南院驱魔入口 (Enter South Courtyard)** leading to `painted_beauty` Boss Showdown.
     - Act 5: Lady Chen chases the vanished Mad Beggar here (`入于庙中`), triggering `act5_temple_vanish_realization` and redirecting back to the mourning study for Act 6!
     - Post-Game: `AncientExorcismStele` (`STELE_POS`) offers optional **Chapter Replay / Boss Refight** with all 4 heroes!

### 6.6 [painted_skin_battle.gd](../godot_project/scripts/battle/painted_skin_battle.gd)
Currently lines `169–185` build slots from `GameState.party` (assumed 4) and `trigger_demo_yaksha_break_showcase()` (lines `579–615`) picks `iron_daoist` expecting 4 heroes, while `RPGData.get_enemy()` uses static 4-hero HP/Shield.

1. **Dynamic Party Slot Positioning (`_get_battle_slots(party_size: int)`)**:
   - `party_size == 1`: centered hero stage position `[Vector3(3.2, 0.0, 0.6)]`.
   - `party_size == 2` (**Act 4B South Courtyard Showdown**): balanced dynamic duo framing `[Vector3(2.6, 0.0, 1.5), Vector3(4.1, 0.0, -0.6)]` (`iron_daoist` front-left, `lady_chen` back-right with bronze mirror).
   - `party_size >= 3`: existing 4-slot diagonal `[Vector3(2.2, 0.0, 2.3), Vector3(3.45, 0.0, 0.65), Vector3(4.65, 0.0, -1.05), Vector3(5.85, 0.0, -2.55)]`.
2. **Party-Size Enemy Balance Scaling (`_apply_party_scaling()`)**:
   - After loading `enemy_data` in `_ready()`, scale `boss_max_hp`, `boss_shield`/`boss_max_shield`, and enemy `atk` by `GameState.party.size()` (see Section 3.4 table), and adjust `boss_weaknesses` so every active hero can break shields (e.g., Act 4B 2-Hero Boss has `["sword", "light", "fire"]` — `iron_daoist`'s `sword` & `lady_chen`'s `light` directly counter it; Act 3 Solo Wang Sheng encounters weak to `fire` & `staff`).
3. **Phase 1 Disguise → Phase 2 Yaksha Story Accuracy**:
   - In Act 4B (`painted_beauty`), show `"伪装老妪 · 胭脂画皮 / Disguised Crone · Painted Beauty"` in Phase 1 HUD subtitle, and on `_trigger_yaksha_phase2_transformation()`, trigger the South Courtyard `boss_phase2_bark` starring `iron_daoist` and `lady_chen`.
   - On Boss defeat (`boss_hp <= 0`), emit `battle_finished(true, enemy_id)` so `main.gd` runs `act4_exorcism_gourd_scroll` (wooden sword decapitation, gourd smoke capture, scroll-rolling skin) instead of jumping to credits!
4. **Act-Aware Retreat / Escape Behavior**:
   - In Act 3 solo road encounters (`paper_wisp`, `grave_specter`), `[F1]` / Retreat acts as a clean tactical flee (`"且战且退，速寻道长！ / Flee toward the Daoist!"`) returning to `road`; in Act 4B Boss battle, retreat returns just outside the South Courtyard so the player can prep at Jishitang or heal at the Brazier before retrying.

### 6.7 [party_status_drawer.gd](../godot_project/scripts/ui/party_status_drawer.gd) & [rpg_data.gd](../godot_project/scripts/core/rpg_data.gd)
- **`party_status_drawer.gd`**: Already hides cards where `i >= party_size` (lines `129–131`)! Add dynamic header text via `StoryDirector.get_act_party_header(GameState.story_act)` (e.g., `"太原王生 · 独行夜探"` in Act 1–3, `"陈氏独行 · 寻道救夫"` in Act 4A/5/6, `"铁冠道长与陈氏 · 南院驱魔"` in Act 4B, `"太原一行 · 四杰重聚"` Post-Game) and center the 1-card or 2-card grid cleanly instead of leaving empty right columns. Also ensure `_create_hero_card()` refreshes the portrait texture dynamically inside `refresh()` because `party[0]` changes from `wang_sheng` to `lady_chen` or `iron_daoist`! *(Critical catch: currently lines `476–479` load `portrait.texture` only once in `_create_hero_card()`, which would display Wang Sheng's sprite over Lady Chen's stats after POV swap!)*
- **`rpg_data.gd`**: Add `QUEST_STEPS` entries for `meet_beauty`, `escort_to_study`, `confide_wife`, `daoist_warning`, `scale_wall_peek`, `seek_daoist_road`, `hang_whisk_door`, `midnight_watch`, `chen_fetch_daoist`, `investigate_south_courtyard`, `seek_mad_beggar`, `endure_beggar_trial`, `chase_qingdi_temple`, `mourn_and_restore`, and `postgame_free_roam`, plus Act 1–6 key items (`beauty_bundle`, `whisk_talisman`, `bronze_exorcism_mirror`, `painted_skin_scroll`, `demon_gourd`).
