class_name PartyStatusDrawer
extends CanvasLayer
## Octopath-Style Dynamic Party Status, Level-Up & Field Consumables Drawer UI (`layer = 40`)
## Toggled via [Tab] / [I] or the persistent anchor-locked HUD button.
## Rebuilds hero cards & portraits dynamically whenever GameState.party size or hero IDs change
## across 6-act POV switches (Solo Wang Sheng -> Solo Lady Chen -> Daoist + Lady Chen Duo -> 4-Hero Reunion).
## Strictly obeys HD2D-EXPORT-IO-01 and Web CJK font glyph safety (zero forbidden triangle glyphs).

signal drawer_closed
signal item_used

const _StoryDirector := preload("res://scripts/core/story_director.gd")

const EXP_PER_LEVEL: int = 120
const CONSUMABLE_IDS: Array[String] = ["anshen_soup", "qingxin_tea"]

var _is_open: bool = false
var _selected_hero_idx: int = 0
var _selected_action_idx: int = 0 # 0 = anshen_soup, 1 = qingxin_tea, 2 = close
var _status_timer: float = 0.0
var _slide_tween: Tween = null

var _root := Control.new()
var _hud_toggle_btn := Button.new()
var _backdrop := ColorRect.new()
var _drawer_panel := PanelContainer.new()
var _grid_scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _drawer_half_h: float = 390.0

var _title_lbl := Label.new()
var _party_meta_lbl := Label.new()
var _exp_bar := ProgressBar.new()
var _exp_lbl := Label.new()
var _status_lbl := Label.new()
var _hint_lbl := Label.new()

var _cached_party_ids: Array[String] = []
var _hero_cards: Array[Dictionary] = []
var _action_buttons: Array[Button] = []

var _card_normal_style: StyleBoxFlat
var _card_selected_style: StyleBoxFlat
var _badge_equipped_style: StyleBoxFlat
var _badge_default_style: StyleBoxFlat
var _btn_normal_style: StyleBoxFlat
var _btn_hover_style: StyleBoxFlat
var _btn_selected_style: StyleBoxFlat
var _btn_disabled_style: StyleBoxFlat


func _ready() -> void:
	layer = 40
	_init_styles()
	_build_ui()
	_backdrop.visible = false
	_drawer_panel.visible = false
	if GameState.has_signal("party_changed") and not GameState.party_changed.is_connected(refresh):
		GameState.party_changed.connect(refresh)
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_responsive_layout):
		vp.size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()
	refresh()


func _is_narrow_viewport() -> bool:
	var vp := get_viewport()
	if vp == null:
		return false
	return vp.get_visible_rect().size.x < 960.0


func _update_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null or _drawer_panel == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var vp_w: float = vp_sz.x
	var vp_h: float = vp_sz.y
	var is_narrow := vp_w < 960.0
	var is_compact := vp_w < 1280.0 or vp_h < 840.0

	if not is_compact:
		_drawer_half_h = 390.0
		_drawer_panel.offset_left = -610.0
		_drawer_panel.offset_right = 610.0
		_drawer_panel.offset_top = -390.0
		_drawer_panel.offset_bottom = 390.0
		_grid.columns = 1 if GameState.party.size() <= 1 else 2
		_title_lbl.add_theme_font_size_override("font_size", 28)
		_party_meta_lbl.add_theme_font_size_override("font_size", 20)
		for i in range(_action_buttons.size()):
			var b := _action_buttons[i]
			b.add_theme_font_size_override("font_size", 19)
			b.custom_minimum_size = Vector2(210.0 if i == 2 else 0.0, 52.0)
		return

	var dw := minf(vp_w - 28.0, 1220.0)
	var dh := minf(vp_h - 36.0, 780.0)
	_drawer_half_h = dh * 0.5
	_drawer_panel.offset_left = -dw * 0.5
	_drawer_panel.offset_right = dw * 0.5
	_drawer_panel.offset_top = -_drawer_half_h
	_drawer_panel.offset_bottom = _drawer_half_h

	_grid.columns = 1 if (is_narrow or GameState.party.size() <= 1) else 2
	_title_lbl.add_theme_font_size_override("font_size", 22 if is_narrow else 25)
	_party_meta_lbl.add_theme_font_size_override("font_size", 16 if is_narrow else 18)
	for i in range(_action_buttons.size()):
		var b := _action_buttons[i]
		b.add_theme_font_size_override("font_size", 15 if is_narrow else 17)
		b.custom_minimum_size = Vector2(124.0 if i == 2 else 0.0, 52.0)


func toggle_drawer() -> void:
	if _is_open:
		close_drawer()
	else:
		open_drawer()


func open_drawer() -> void:
	if _is_open:
		return
	_is_open = true
	_selected_hero_idx = _pick_best_default_hero_idx()
	_selected_action_idx = 0
	_status_timer = 0.0
	_status_lbl.text = ""
	_backdrop.visible = true
	_drawer_panel.visible = true
	_update_responsive_layout()
	refresh()
	_animate_drawer(true)
	AudioSynth.play_ui_tick()


func close_drawer() -> void:
	if not _is_open:
		return
	_is_open = false
	_animate_drawer(false)
	AudioSynth.play_ui_tick()
	drawer_closed.emit()


func is_open() -> bool:
	return _is_open


func set_hud_button_visible(show_btn: bool) -> void:
	_hud_toggle_btn.visible = show_btn


func _refresh_ui_texts() -> void:
	refresh()


func _current_party_id_signature() -> Array[String]:
	var ids: Array[String] = []
	for m in GameState.party:
		ids.append(str(m.get("id", "")))
	return ids


func _rebuild_hero_cards() -> void:
	for child in _grid.get_children():
		child.queue_free()
	_hero_cards.clear()

	var party_size := GameState.party.size()
	_grid.columns = 1 if (party_size <= 1 or _is_narrow_viewport()) else 2

	for i in range(party_size):
		var card := _create_hero_card(i)
		_hero_cards.append(card)
		_grid.add_child(card["panel"])

	_cached_party_ids = _current_party_id_signature()


func refresh() -> void:
	var lv := _compute_party_level()
	var exp_total := maxi(0, GameState.party_exp)
	var exp_in_level := exp_total % EXP_PER_LEVEL
	var exp_to_next := EXP_PER_LEVEL - exp_in_level

	var current_ids := _current_party_id_signature()
	if current_ids != _cached_party_ids or _hero_cards.size() != GameState.party.size():
		_rebuild_hero_cards()

	var party_size := GameState.party.size()
	if party_size > 0:
		_selected_hero_idx = clampi(_selected_hero_idx, 0, party_size - 1)
	else:
		_selected_hero_idx = 0

	var leader_name := ""
	if party_size > 0:
		var lead := GameState.party[0]
		leader_name = GameState.t(str(lead.get("name_zh", "")), str(lead.get("name_en", "")))
	if party_size == 1 and not leader_name.is_empty():
		_hud_toggle_btn.text = GameState.t(
			"◆ %s Lv.%d [Tab]" % [leader_name, lv],
			"◆ %s Lv.%d [Tab]" % [leader_name, lv]
		)
	else:
		_hud_toggle_btn.text = GameState.t(
			"◆ 队伍(%d人) Lv.%d [Tab]" % [party_size, lv],
			"◆ Party(%d) Lv.%d [Tab]" % [party_size, lv]
		)

	_title_lbl.text = _StoryDirector.get_act_party_header(
		GameState.story_act,
		GameState.active_party_ids,
		GameState.locale
	)
	_party_meta_lbl.text = GameState.t(
		"等级 Lv.%d   |   文钱 %d文   |   总经验 %d EXP" % [lv, GameState.gold, exp_total],
		"Lv.%d   |   %d Wen   |   Total %d EXP" % [lv, GameState.gold, exp_total]
	)
	_exp_bar.max_value = float(EXP_PER_LEVEL)
	_exp_bar.value = float(exp_in_level)
	_exp_lbl.text = GameState.t(
		"经验进度 %d / %d（距 Lv.%d 还差 %d EXP）" % [exp_in_level, EXP_PER_LEVEL, lv + 1, exp_to_next],
		"EXP %d / %d (%d to Lv.%d)" % [exp_in_level, EXP_PER_LEVEL, exp_to_next, lv + 1]
	)

	for i in range(_hero_cards.size()):
		var card := _hero_cards[i]
		var panel: PanelContainer = card["panel"]
		if i >= party_size:
			panel.visible = false
			continue
		panel.visible = true

		var hero: Dictionary = GameState.party[i]
		var hero_id := str(hero.get("id", ""))
		var hp := int(hero.get("hp", 0))
		var max_hp := maxi(1, int(hero.get("max_hp", 1)))
		var sp := int(hero.get("sp", 0))
		var max_sp := maxi(1, int(hero.get("max_sp", 1)))
		var atk := int(hero.get("atk", 0))
		var is_sel := (i == _selected_hero_idx)

		panel.add_theme_stylebox_override("panel", _card_selected_style if is_sel else _card_normal_style)

		var portrait: TextureRect = card["portrait"]
		var sp_path := str(hero.get("sprite", ""))
		if sp_path.is_empty() or not ResourceLoader.exists(sp_path):
			sp_path = _StoryDirector.get_portrait_path(hero_id)
		if not sp_path.is_empty() and ResourceLoader.exists(sp_path):
			portrait.texture = ResourceLoader.load(sp_path) as Texture2D

		var target_lbl: Label = card["target_lbl"]
		target_lbl.visible = is_sel
		target_lbl.text = GameState.t("◆ 补给目标", "◆ TARGET")

		var name_lbl: Label = card["name_lbl"]
		name_lbl.text = "%s  Lv.%d" % [GameState.t(str(hero.get("name_zh", "")), str(hero.get("name_en", ""))), lv]

		var role_lbl: Label = card["role_lbl"]
		role_lbl.text = GameState.t(str(hero.get("role_zh", "")), str(hero.get("role_en", "")))

		var hp_bar: ProgressBar = card["hp_bar"]
		hp_bar.max_value = float(max_hp)
		hp_bar.value = float(hp)
		var hp_ratio := float(hp) / float(max_hp)
		var hp_fill: StyleBoxFlat = card["hp_fill"]
		if hp_ratio <= 0.30:
			hp_fill.bg_color = Color(0.92, 0.30, 0.28, 1.0)
		elif hp_ratio <= 0.60:
			hp_fill.bg_color = Color(0.96, 0.72, 0.24, 1.0)
		else:
			hp_fill.bg_color = Color(0.28, 0.84, 0.60, 1.0)

		var hp_val_lbl: Label = card["hp_val_lbl"]
		hp_val_lbl.text = "HP  %d / %d" % [hp, max_hp]

		var sp_bar: ProgressBar = card["sp_bar"]
		sp_bar.max_value = float(max_sp)
		sp_bar.value = float(sp)
		var sp_val_lbl: Label = card["sp_val_lbl"]
		sp_val_lbl.text = "SP  %d / %d" % [sp, max_sp]

		var equip_item := _get_equipped_item_for_hero(hero_id)
		var atk_lbl: Label = card["atk_lbl"]
		atk_lbl.text = "ATK  %d" % atk
		atk_lbl.add_theme_color_override(
			"font_color",
			Color(1.0, 0.86, 0.36) if not equip_item.is_empty() else Color(0.94, 0.90, 0.80)
		)

		var badge_panel: PanelContainer = card["badge_panel"]
		var badge_lbl: Label = card["badge_lbl"]
		if not equip_item.is_empty():
			var eq_name := GameState.t(str(equip_item["name_zh"]), str(equip_item["name_en"]))
			var eq_bonus := int(equip_item.get("amount", 0))
			badge_panel.add_theme_stylebox_override("panel", _badge_equipped_style)
			badge_lbl.text = "◆ %s (+%d ATK)" % [eq_name, eq_bonus]
			badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
		else:
			badge_panel.add_theme_stylebox_override("panel", _badge_default_style)
			badge_lbl.text = _get_default_gear_label(hero_id)
			badge_lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.82))

	_refresh_consumable_buttons()

	_hint_lbl.text = GameState.t(
		"[A/D 或 1-4] 切换目标   ·   [W/S] 选道具   ·   [Enter/点击] 使用   ·   [Tab / I / Esc] 关闭",
		"[A/D or 1-4] Target Hero   ·   [W/S] Select Item   ·   [Enter/Click] Use   ·   [Tab / I / Esc] Close"
	)


func _compute_party_level() -> int:
	return 1 + int(floor(float(maxi(0, GameState.party_exp)) / float(EXP_PER_LEVEL)))


func _pick_best_default_hero_idx() -> int:
	var best_idx := 0
	var best_missing_sp := -1
	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		var missing := int(m.get("max_sp", 0)) - int(m.get("sp", 0))
		if missing > best_missing_sp:
			best_missing_sp = missing
			best_idx = i
	return best_idx


func _get_equipped_item_for_hero(hero_id: String) -> Dictionary:
	for item_id in GameState.owned_equipment:
		var id_str := str(item_id)
		var item := RPGData.get_shop_item(id_str)
		if not item.is_empty():
			var target := str(item.get("target_hero", ""))
			if target == hero_id:
				return item
			if target.is_empty() and ((id_str == "peachwood_sword" and hero_id == "iron_daoist") or (id_str == "bronze_exorcism_mirror" and hero_id == "lady_chen")):
				return item
	return {}


func _get_default_gear_label(hero_id: String) -> String:
	match hero_id:
		"wang_sheng":
			return GameState.t("朱砂狼毫 · 书生驱邪行囊", "Cinnabar Brush · Standard")
		"lady_chen":
			return GameState.t("素手铜匣（济世堂可购：古铜照妖镜）", "Bronze Case (Ancient Exorcism Mirror @ Apothecary)")
		"iron_daoist":
			return GameState.t("松纹木剑（济世堂可购：百年桃木剑）", "Pine Sword (Century Peachwood Sword @ Apothecary)")
		"mad_beggar":
			return GameState.t("青竹短杖 · 藏拙仙器", "Bamboo Staff · Mystic Relic")
		_:
			return GameState.t("制式装备", "Standard Gear")


func _init_styles() -> void:
	_card_normal_style = StyleBoxFlat.new()
	_card_normal_style.bg_color = Color(0.09, 0.12, 0.19, 0.90)
	_card_normal_style.border_color = Color(0.68, 0.56, 0.34, 0.65)
	_card_normal_style.set_border_width_all(2)
	_card_normal_style.set_corner_radius_all(6)
	_card_normal_style.set_content_margin_all(12)

	_card_selected_style = StyleBoxFlat.new()
	_card_selected_style.bg_color = Color(0.14, 0.17, 0.25, 0.96)
	_card_selected_style.border_color = Color(0.98, 0.82, 0.42, 0.98)
	_card_selected_style.set_border_width_all(3)
	_card_selected_style.set_corner_radius_all(6)
	_card_selected_style.set_content_margin_all(12)

	_badge_equipped_style = StyleBoxFlat.new()
	_badge_equipped_style.bg_color = Color(0.24, 0.19, 0.08, 0.92)
	_badge_equipped_style.border_color = Color(0.96, 0.80, 0.38, 0.92)
	_badge_equipped_style.set_border_width_all(1)
	_badge_equipped_style.set_corner_radius_all(4)
	_badge_equipped_style.set_content_margin_all(6)

	_badge_default_style = StyleBoxFlat.new()
	_badge_default_style.bg_color = Color(0.08, 0.10, 0.16, 0.85)
	_badge_default_style.border_color = Color(0.36, 0.42, 0.54, 0.55)
	_badge_default_style.set_border_width_all(1)
	_badge_default_style.set_corner_radius_all(4)
	_badge_default_style.set_content_margin_all(6)

	_btn_normal_style = StyleBoxFlat.new()
	_btn_normal_style.bg_color = Color(0.11, 0.14, 0.22, 0.94)
	_btn_normal_style.border_color = Color(0.80, 0.66, 0.38, 0.78)
	_btn_normal_style.set_border_width_all(2)
	_btn_normal_style.set_corner_radius_all(6)
	_btn_normal_style.set_content_margin_all(10)

	_btn_hover_style = StyleBoxFlat.new()
	_btn_hover_style.bg_color = Color(0.18, 0.22, 0.32, 0.98)
	_btn_hover_style.border_color = Color(0.98, 0.84, 0.46, 0.95)
	_btn_hover_style.set_border_width_all(2)
	_btn_hover_style.set_corner_radius_all(6)
	_btn_hover_style.set_content_margin_all(10)

	_btn_selected_style = StyleBoxFlat.new()
	_btn_selected_style.bg_color = Color(0.22, 0.20, 0.13, 0.98)
	_btn_selected_style.border_color = Color(1.0, 0.86, 0.42, 1.0)
	_btn_selected_style.set_border_width_all(3)
	_btn_selected_style.set_corner_radius_all(6)
	_btn_selected_style.set_content_margin_all(10)

	_btn_disabled_style = StyleBoxFlat.new()
	_btn_disabled_style.bg_color = Color(0.08, 0.09, 0.13, 0.72)
	_btn_disabled_style.border_color = Color(0.36, 0.38, 0.44, 0.50)
	_btn_disabled_style.set_border_width_all(1)
	_btn_disabled_style.set_corner_radius_all(6)
	_btn_disabled_style.set_content_margin_all(10)


func _build_ui() -> void:
	_root.name = "PartyStatusDrawerRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 1. Persistent Clickable HUD Toggle Button (anchor-locked top-left below scene header)
	_hud_toggle_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_hud_toggle_btn.offset_left = 32
	_hud_toggle_btn.offset_top = 88
	_hud_toggle_btn.offset_right = 296
	_hud_toggle_btn.offset_bottom = 132
	_hud_toggle_btn.focus_mode = Control.FOCUS_NONE
	_hud_toggle_btn.add_theme_font_size_override("font_size", 18)
	_hud_toggle_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.56))
	_hud_toggle_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.72))
	_hud_toggle_btn.add_theme_stylebox_override("normal", _btn_normal_style)
	_hud_toggle_btn.add_theme_stylebox_override("hover", _btn_hover_style)
	_hud_toggle_btn.add_theme_stylebox_override("pressed", _btn_selected_style)
	_hud_toggle_btn.pressed.connect(toggle_drawer)
	_root.add_child(_hud_toggle_btn)

	# 2. Modal Dim Backdrop (click outside panel to close)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.04, 0.08, 0.62)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	_root.add_child(_backdrop)

	# 3. Octopath-Style Dark-Slate + Antique-Gold Drawer Panel (centered anchor-locked)
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.08, 0.13, 0.96)
	panel_sb.border_color = Color(0.84, 0.70, 0.42, 0.92)
	panel_sb.set_border_width_all(3)
	panel_sb.set_corner_radius_all(8)
	panel_sb.set_content_margin_all(24)
	_drawer_panel.add_theme_stylebox_override("panel", panel_sb)
	_drawer_panel.anchor_left = 0.5
	_drawer_panel.anchor_right = 0.5
	_drawer_panel.anchor_top = 0.5
	_drawer_panel.anchor_bottom = 0.5
	_drawer_panel.offset_left = -610
	_drawer_panel.offset_right = 610
	_drawer_panel.offset_top = -390
	_drawer_panel.offset_bottom = 390
	_drawer_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_drawer_panel)

	var main_vb := VBoxContainer.new()
	main_vb.add_theme_constant_override("separation", 14)
	_drawer_panel.add_child(main_vb)

	# Header Row: Title + Gold/Level Meta
	var header_hb := HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 12)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.add_theme_font_size_override("font_size", 28)
	_title_lbl.add_theme_color_override("font_color", Color(0.99, 0.85, 0.44))
	header_hb.add_child(_title_lbl)

	_party_meta_lbl.add_theme_font_size_override("font_size", 20)
	_party_meta_lbl.add_theme_color_override("font_color", Color(0.42, 0.94, 0.80))
	header_hb.add_child(_party_meta_lbl)
	main_vb.add_child(header_hb)

	# Party EXP Bar
	var exp_hb := HBoxContainer.new()
	exp_hb.add_theme_constant_override("separation", 14)
	_exp_bar.custom_minimum_size = Vector2(360, 16)
	_exp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_exp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_exp_bar.show_percentage = false
	var exp_bg := StyleBoxFlat.new()
	exp_bg.bg_color = Color(0.11, 0.14, 0.22, 0.95)
	exp_bg.set_corner_radius_all(4)
	var exp_fill := StyleBoxFlat.new()
	exp_fill.bg_color = Color(0.94, 0.76, 0.32, 1.0)
	exp_fill.set_corner_radius_all(4)
	_exp_bar.add_theme_stylebox_override("background", exp_bg)
	_exp_bar.add_theme_stylebox_override("fill", exp_fill)
	exp_hb.add_child(_exp_bar)

	_exp_lbl.add_theme_font_size_override("font_size", 16)
	_exp_lbl.add_theme_color_override("font_color", Color(0.90, 0.86, 0.74))
	exp_hb.add_child(_exp_lbl)
	main_vb.add_child(exp_hb)

	main_vb.add_child(HSeparator.new())

	# Dynamic Grid of Active Hero Status Cards (1-column Solo / Portrait, 2-column Duo / Quartet)
	_grid_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_vb.add_child(_grid_scroll)

	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 14)
	_grid_scroll.add_child(_grid)

	_rebuild_hero_cards()

	main_vb.add_child(HSeparator.new())

	# Field Consumables Action Section
	var actions_hb := HBoxContainer.new()
	actions_hb.add_theme_constant_override("separation", 14)
	main_vb.add_child(actions_hb)

	var tonic_btn := _create_action_button(0)
	var incense_btn := _create_action_button(1)
	var close_btn := _create_action_button(2)
	close_btn.custom_minimum_size = Vector2(210, 52)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END

	actions_hb.add_child(tonic_btn)
	actions_hb.add_child(incense_btn)
	actions_hb.add_child(close_btn)
	_action_buttons = [tonic_btn, incense_btn, close_btn]

	# Status Toast & Control Hint Footer
	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 12)
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 19)
	_status_lbl.add_theme_color_override("font_color", Color(0.38, 0.96, 0.78))
	foot_hb.add_child(_status_lbl)

	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_lbl.add_theme_font_size_override("font_size", 16)
	_hint_lbl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.42))
	foot_hb.add_child(_hint_lbl)
	main_vb.add_child(foot_hb)


func _create_hero_card(hero_idx: int) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", _card_normal_style)
	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_selected_hero_idx = hero_idx
			AudioSynth.play_ui_tick()
			refresh()
	)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)

	# Portrait Frame (nearest-neighbor pixel hero sprite)
	var portrait_box := PanelContainer.new()
	portrait_box.custom_minimum_size = Vector2(88, 108)
	portrait_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.05, 0.07, 0.11, 0.92)
	p_sb.border_color = Color(0.76, 0.62, 0.36, 0.78)
	p_sb.set_border_width_all(1)
	p_sb.set_corner_radius_all(4)
	p_sb.set_content_margin_all(4)
	portrait_box.add_theme_stylebox_override("panel", p_sb)

	var portrait := TextureRect.new()
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.custom_minimum_size = Vector2(78, 98)
	if hero_idx < GameState.party.size():
		var sp_path := str(GameState.party[hero_idx].get("sprite", ""))
		if not sp_path.is_empty() and ResourceLoader.exists(sp_path):
			portrait.texture = ResourceLoader.load(sp_path) as Texture2D
	portrait_box.add_child(portrait)
	row.add_child(portrait_box)

	# Stats Column
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)

	var top_hb := HBoxContainer.new()
	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
	top_hb.add_child(name_lbl)

	var target_lbl := Label.new()
	target_lbl.add_theme_font_size_override("font_size", 16)
	target_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	top_hb.add_child(target_lbl)
	col.add_child(top_hb)

	var sub_hb := HBoxContainer.new()
	var role_lbl := Label.new()
	role_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_lbl.add_theme_font_size_override("font_size", 16)
	role_lbl.add_theme_color_override("font_color", Color(0.72, 0.82, 0.90))
	sub_hb.add_child(role_lbl)

	var atk_lbl := Label.new()
	atk_lbl.add_theme_font_size_override("font_size", 17)
	atk_lbl.add_theme_color_override("font_color", Color(0.96, 0.90, 0.78))
	sub_hb.add_child(atk_lbl)
	col.add_child(sub_hb)

	# HP Bar + Value
	var hp_hb := HBoxContainer.new()
	hp_hb.add_theme_constant_override("separation", 10)
	var hp_bar := ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(210, 16)
	hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.06, 0.08, 0.13, 0.96)
	bar_bg.set_corner_radius_all(3)
	var hp_fill := StyleBoxFlat.new()
	hp_fill.bg_color = Color(0.28, 0.84, 0.60, 1.0)
	hp_fill.set_corner_radius_all(3)
	hp_bar.add_theme_stylebox_override("background", bar_bg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill)
	hp_hb.add_child(hp_bar)

	var hp_val_lbl := Label.new()
	hp_val_lbl.custom_minimum_size = Vector2(138, 0)
	hp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_val_lbl.add_theme_font_size_override("font_size", 16)
	hp_val_lbl.add_theme_color_override("font_color", Color(0.72, 0.98, 0.82))
	hp_hb.add_child(hp_val_lbl)
	col.add_child(hp_hb)

	# SP Bar + Value
	var sp_hb := HBoxContainer.new()
	sp_hb.add_theme_constant_override("separation", 10)
	var sp_bar := ProgressBar.new()
	sp_bar.custom_minimum_size = Vector2(210, 16)
	sp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sp_bar.show_percentage = false
	var sp_fill := StyleBoxFlat.new()
	sp_fill.bg_color = Color(0.32, 0.70, 0.98, 1.0)
	sp_fill.set_corner_radius_all(3)
	sp_bar.add_theme_stylebox_override("background", bar_bg)
	sp_bar.add_theme_stylebox_override("fill", sp_fill)
	sp_hb.add_child(sp_bar)

	var sp_val_lbl := Label.new()
	sp_val_lbl.custom_minimum_size = Vector2(138, 0)
	sp_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sp_val_lbl.add_theme_font_size_override("font_size", 16)
	sp_val_lbl.add_theme_color_override("font_color", Color(0.70, 0.88, 1.0))
	sp_hb.add_child(sp_val_lbl)
	col.add_child(sp_hb)

	# Equipped Weapon Badge
	var badge_panel := PanelContainer.new()
	badge_panel.add_theme_stylebox_override("panel", _badge_default_style)
	var badge_lbl := Label.new()
	badge_lbl.add_theme_font_size_override("font_size", 15)
	badge_lbl.clip_text = true
	badge_panel.add_child(badge_lbl)
	col.add_child(badge_panel)

	return {
		"panel": panel,
		"portrait": portrait,
		"name_lbl": name_lbl,
		"role_lbl": role_lbl,
		"target_lbl": target_lbl,
		"atk_lbl": atk_lbl,
		"hp_bar": hp_bar,
		"hp_fill": hp_fill,
		"hp_val_lbl": hp_val_lbl,
		"sp_bar": sp_bar,
		"sp_val_lbl": sp_val_lbl,
		"badge_panel": badge_panel,
		"badge_lbl": badge_lbl,
	}


func _create_action_button(action_idx: int) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 52)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.82))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.76))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.58, 0.64))
	btn.mouse_entered.connect(func():
		_selected_action_idx = action_idx
		_refresh_consumable_buttons()
	)
	btn.pressed.connect(func():
		_selected_action_idx = action_idx
		_activate_action(action_idx)
	)
	return btn


func _refresh_consumable_buttons() -> void:
	var soup_qty := int(GameState.inventory.get("anshen_soup", 0))
	var tea_qty := int(GameState.inventory.get("qingxin_tea", 0))
	var soup_item := RPGData.get_shop_item("anshen_soup")
	var tea_item := RPGData.get_shop_item("qingxin_tea")
	var soup_name := GameState.t(str(soup_item.get("name_zh", "安神汤")), str(soup_item.get("name_en", "Anshen Soup")))
	var tea_name := GameState.t(str(tea_item.get("name_zh", "清心茶")), str(tea_item.get("name_en", "Qingxin Tea")))
	var soup_amt := int(soup_item.get("amount", 280))
	var tea_amt := int(tea_item.get("amount", 45))
	var target_name := ""
	if _selected_hero_idx >= 0 and _selected_hero_idx < GameState.party.size():
		var h := GameState.party[_selected_hero_idx]
		target_name = GameState.t(str(h.get("name_zh", "")), str(h.get("name_en", "")))

	var labels: Array[String] = [
		GameState.t(
			"使用 %s +%d HP（全员 · ×%d）" % [soup_name, soup_amt, soup_qty],
			"Use %s +%d HP (Party · x%d)" % [soup_name, soup_amt, soup_qty]
		),
		GameState.t(
			"使用 %s +%d SP（%s · ×%d）" % [tea_name, tea_amt, target_name, tea_qty],
			"Use %s +%d SP (%s · x%d)" % [tea_name, tea_amt, target_name, tea_qty]
		),
		GameState.t("关闭 [Tab / Esc]", "Close [Tab / Esc]"),
	]
	var qtys: Array[int] = [soup_qty, tea_qty, 1]

	for i in range(_action_buttons.size()):
		var btn := _action_buttons[i]
		var prefix := "◆ " if i == _selected_action_idx else "   "
		btn.text = prefix + labels[i]
		var out_of_stock: bool = (i < 2 and qtys[i] <= 0)
		if out_of_stock:
			btn.add_theme_stylebox_override("normal", _btn_disabled_style)
			btn.add_theme_stylebox_override("hover", _btn_disabled_style)
			btn.add_theme_stylebox_override("pressed", _btn_disabled_style)
			btn.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
		elif i == _selected_action_idx:
			btn.add_theme_stylebox_override("normal", _btn_selected_style)
			btn.add_theme_stylebox_override("hover", _btn_selected_style)
			btn.add_theme_stylebox_override("pressed", _btn_selected_style)
			btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.54))
		else:
			btn.add_theme_stylebox_override("normal", _btn_normal_style)
			btn.add_theme_stylebox_override("hover", _btn_hover_style)
			btn.add_theme_stylebox_override("pressed", _btn_selected_style)
			btn.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84))


func _activate_action(action_idx: int) -> void:
	if action_idx == 2:
		close_drawer()
		return
	if action_idx < 0 or action_idx >= CONSUMABLE_IDS.size():
		return

	var item_id := CONSUMABLE_IDS[action_idx]
	var res := GameState.use_consumable(item_id, _selected_hero_idx)
	var ok := bool(res.get("ok", false))
	var msg := str(res.get("msg", ""))

	if ok:
		GameState.save_game()
		AudioSynth.play_boost_chime(2)
		_status_lbl.add_theme_color_override("font_color", Color(0.38, 0.96, 0.78))
		_status_lbl.text = "★ " + msg
		_status_timer = 2.6
		refresh()
		item_used.emit()
	else:
		AudioSynth.play_ui_tick()
		_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42))
		_status_lbl.text = "! " + msg
		_status_timer = 2.0
		refresh()


func _animate_drawer(opening: bool) -> void:
	if is_instance_valid(_slide_tween):
		_slide_tween.kill()
		_slide_tween = null

	if GameState.reduced_motion:
		_backdrop.visible = opening
		_drawer_panel.visible = opening
		_backdrop.modulate = Color.WHITE
		_drawer_panel.modulate = Color.WHITE
		_drawer_panel.offset_top = -_drawer_half_h
		_drawer_panel.offset_bottom = _drawer_half_h
		return

	_slide_tween = create_tween()
	_slide_tween.set_parallel(true)
	if opening:
		_backdrop.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_drawer_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)
		_drawer_panel.offset_top = -_drawer_half_h + 28.0
		_drawer_panel.offset_bottom = _drawer_half_h + 28.0
		_slide_tween.tween_property(_backdrop, "modulate:a", 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_slide_tween.tween_property(_drawer_panel, "modulate:a", 1.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_slide_tween.tween_property(_drawer_panel, "offset_top", -_drawer_half_h, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_slide_tween.tween_property(_drawer_panel, "offset_bottom", _drawer_half_h, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_slide_tween.tween_property(_backdrop, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_slide_tween.tween_property(_drawer_panel, "modulate:a", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_slide_tween.tween_property(_drawer_panel, "offset_top", -_drawer_half_h + 20.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_slide_tween.tween_property(_drawer_panel, "offset_bottom", _drawer_half_h + 20.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_slide_tween.chain().tween_callback(func():
			if not _is_open:
				_backdrop.visible = false
				_drawer_panel.visible = false
		)


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if _is_open and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_drawer()


func _process(delta: float) -> void:
	if _status_timer > 0.0:
		_status_timer = maxf(0.0, _status_timer - delta)
		if _status_timer <= 0.0:
			_status_lbl.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_ev := event as InputEventKey
	if not key_ev.pressed or key_ev.echo:
		return

	if key_ev.keycode == KEY_TAB or key_ev.keycode == KEY_I:
		if not _is_open and get_tree() != null and get_tree().paused:
			return
		toggle_drawer()
		get_viewport().set_input_as_handled()
		return

	if not _is_open:
		return

	match key_ev.keycode:
		KEY_ESCAPE:
			close_drawer()
			get_viewport().set_input_as_handled()
		KEY_W, KEY_UP:
			_selected_action_idx = (_selected_action_idx - 1 + _action_buttons.size()) % _action_buttons.size()
			AudioSynth.play_ui_tick()
			_refresh_consumable_buttons()
			get_viewport().set_input_as_handled()
		KEY_S, KEY_DOWN:
			_selected_action_idx = (_selected_action_idx + 1) % _action_buttons.size()
			AudioSynth.play_ui_tick()
			_refresh_consumable_buttons()
			get_viewport().set_input_as_handled()
		KEY_A, KEY_LEFT:
			if GameState.party.size() > 0:
				_selected_hero_idx = (_selected_hero_idx - 1 + GameState.party.size()) % GameState.party.size()
				AudioSynth.play_ui_tick()
				refresh()
			get_viewport().set_input_as_handled()
		KEY_D, KEY_RIGHT:
			if GameState.party.size() > 0:
				_selected_hero_idx = (_selected_hero_idx + 1) % GameState.party.size()
				AudioSynth.play_ui_tick()
				refresh()
			get_viewport().set_input_as_handled()
		KEY_1, KEY_2, KEY_3, KEY_4:
			var idx := int(key_ev.keycode - KEY_1)
			if idx >= 0 and idx < GameState.party.size():
				_selected_hero_idx = idx
				AudioSynth.play_ui_tick()
				refresh()
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			_activate_action(_selected_action_idx)
			get_viewport().set_input_as_handled()
		_:
			get_viewport().set_input_as_handled()
