# 《画皮·太原诡夜 / Painted Skin: Taiyuan Nocturne》 — Project Spec (`PROJECT_SPEC.md`)

- **Source Material**: Public-domain Qing dynasty literary classic *Liaozhai Zhiyi: The Painted Skin* (蒲松龄《聊斋志异·画皮》).
- **Engine**: Godot 4.8 (`Forward Plus` desktop + `gl_compatibility` WebAssembly HTML5) + Headless Blender 5.1.2.
- **Harness**: Clean-room zero-to-one build governed by `LUDUS-HARNESS v6.6` (Track D `hd2d_3d_pixel_diorama`, `jrpg_hd2d` cartridge, `HD2D-GODOT-V66-01`, `HD2D-EXPORT-IO-01`, `HD2D-WEB-FONT-01`, `HD2D-STORY-01`, `HD2D-CHAR-01`).
- **4-Hero Party**:
  1. **王生 (Wang Sheng)** — 太原书生 / Ink-Talisman Scholar (Fire / Seal / Lantern)
  2. **陈氏 (Lady Chen)** — 坚毅贤妻 / Devoted Wife (Light / Bronze Mirror Ward / Party Heal)
  3. **铁冠道人 (Iron-Crown Daoist)** — 游方降魔道长 / Exorcist (Sword / Lightning / Shield-Breaker)
  4. **市井奇丐 (Mad Beggar Immortal)** — 藏拙仙丐 / Eccentric Immortal (Staff / Frost / Mystic Heart-Restore)
- **Signature Dual-Form Boss**:
  - **Phase 1**: **胭脂画皮 (Crimson Painted Beauty)**
  - **Phase 2 (<50% HP Live Transformation!)**: **青面獠牙夜叉 (Azure-Fanged Yaksha True Form)** — live in-battle sprite swap, portrait shift, eerie ghost-jade lighting transition, and Phase-2 adaptive music surge!
- **Complete 6-Act Story Arc**:
  1. 序幕 · 太原暮市遇丽人 & 铁冠示警 (`opening_prologue`)
  2. 第一幕 · 太原暮市调查 + 济世堂药铺整备
  3. 第二幕 · 书斋窗纸窥鬼 (`window_peek_climax`)
  4. 第三幕 · 荒郊破庙古道（明雷纸人灯魅/荒坟鬼卒 + 镇邪火盆夜话 + 降魔拂尘印）
  5. 第四幕 · 书斋驱魔决战（双形态画皮 → 青面夜叉觉醒 `boss_confrontation` + `boss_phase2_bark`）
  6. 尾声 · 奇丐还心 + 蒲松龄《异史氏曰》结局与演职员表 (`ending_epilogue` + Credits)
