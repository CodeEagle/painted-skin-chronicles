class_name RPGDialogueShopUI
extends CanvasLayer
## Reusable Octopath-Style Anchor-Locked Dialogue, Quest Banner & Taiyuan Apothecary Shop UI
## Steam 1920x1080 anchor-locked dark-slate + antique-gold panels (zero center drift!)
## Supports Keyboard (W/S, Up/Down, E/Enter, Esc) & Gamepad (move_up/move_down, interact)

signal dialogue_closed
signal shop_closed
signal rest_requested(cost: int)
signal item_purchased(item_id: String, cost: int)

const _RPGData := preload("res://scripts/core/rpg_data.gd")
const TYPEWRITER_CPS: float = 52.0
const NAV_COOLDOWN: float = 0.16

var _root := Control.new()

# Persistent Top-Right Quest & Gold Banner
var _quest_panel: PanelContainer
var _gold_lbl := Label.new()
var _quest_lbl := Label.new()

# Bottom-Anchored Dialogue Modal
var _dialogue_wrap := Control.new()
var _speaker_panel: PanelContainer
var _speaker_lbl := Label.new()
var _portrait_frame: PanelContainer
var _portrait_rect := TextureRect.new()
var _dialogue_panel: PanelContainer
var _dialogue_body := Label.new()
var _dialogue_hint := Label.new()

# Anchor-Locked Apothecary Shop & Rest Modal
var _shop_backdrop := ColorRect.new()
var _shop_panel: PanelContainer
var _shop_title_lbl := Label.new()
var _shop_gold_lbl := Label.new()
var _shop_rows_lbl := Label.new()
var _shop_desc_lbl := Label.new()
var _shop_status_lbl := Label.new()
var _shop_hint_lbl := Label.new()
var _shop_buttons: Array[Button] = []
var _last_tap_ms: int = 0

# Dialogue runtime state
var _dialogue_open: bool = false
var _speaker_zh: String = ""
var _speaker_en: String = ""
var _lines_zh: Array = []
var _lines_en: Array = []
var _line_index: int = 0
var _visible_chars_f: float = 0.0
var _open_shop_after: bool = false

# Shop runtime state
var _shop_open: bool = false
var _shop_cursor: int = 0
var _shop_gold: int = 0
var _shop_inventory: Dictionary = {}
var _shop_status_timer: float = 0.0
var _nav_timer: float = 0.0
var _last_quest_text: String = ""
var _last_gold: int = -1


func _ready() -> void:
	layer = 20
	_build_ui()
	_dialogue_wrap.visible = false
	_shop_backdrop.visible = false
	_quest_panel.visible = false
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_responsive_layout):
		vp.size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()


func _update_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null or _dialogue_wrap == null or _shop_panel == null or _quest_panel == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var vp_w: float = vp_sz.x
	var vp_h: float = vp_sz.y
	var is_mob := GameState != null and ("is_mobile_web" in GameState) and bool(GameState.get("is_mobile_web"))
	var is_narrow := vp_w < 960.0

	if not is_mob and vp_w >= 1024.0:
		# Desktop 1920x1080 — 100% preserved
		_dialogue_wrap.offset_left = 180.0
		_dialogue_wrap.offset_right = -180.0
		_dialogue_wrap.offset_top = -278.0
		_dialogue_wrap.offset_bottom = -36.0
		if _speaker_panel != null:
			_speaker_panel.offset_right = 440.0
		if _portrait_frame != null:
			_portrait_frame.custom_minimum_size = Vector2(128, 128)
		_portrait_rect.custom_minimum_size = Vector2(120, 120)
		_dialogue_body.add_theme_font_size_override("font_size", 25)
		_gold_lbl.add_theme_font_size_override("font_size", 20)
		_quest_lbl.add_theme_font_size_override("font_size", 18)

		_shop_panel.offset_left = -480.0
		_shop_panel.offset_right = 480.0
		_shop_panel.offset_top = -315.0
		_shop_panel.offset_bottom = 315.0
		_shop_rows_lbl.add_theme_font_size_override("font_size", 22)
		for sbtn in _shop_buttons:
			sbtn.custom_minimum_size = Vector2(150, 48)
		return

	# Responsive Mobile Portrait & Landscape Layout
	var dlg_w := minf(vp_w - 28.0, 1180.0)
	var margin_x := maxf(14.0, (vp_w - dlg_w) * 0.5)
	_dialogue_wrap.offset_left = margin_x
	_dialogue_wrap.offset_right = -margin_x
	_dialogue_wrap.offset_top = -316.0 if is_narrow else -264.0
	_dialogue_wrap.offset_bottom = -42.0 if is_narrow else -24.0
	if _speaker_panel != null:
		_speaker_panel.offset_right = minf(440.0, dlg_w - 24.0)
	if _portrait_frame != null:
		var ps := 96 if is_narrow else 120
		_portrait_frame.custom_minimum_size = Vector2(ps + 8, ps + 8)
		_portrait_rect.custom_minimum_size = Vector2(ps, ps)
	_dialogue_body.add_theme_font_size_override("font_size", 21 if is_narrow else 23)
	_gold_lbl.add_theme_font_size_override("font_size", 16 if is_narrow else 19)
	_quest_lbl.add_theme_font_size_override("font_size", 13 if is_narrow else 16)

	var sw := minf(vp_w - 28.0, 960.0)
	var sh := minf(vp_h - 40.0, 630.0)
	_shop_panel.offset_left = -sw * 0.5
	_shop_panel.offset_right = sw * 0.5
	_shop_panel.offset_top = -sh * 0.5
	_shop_panel.offset_bottom = sh * 0.5
	_shop_rows_lbl.add_theme_font_size_override("font_size", 18 if is_narrow else 21)
	var btn_w := minf(150.0, maxf(108.0, (sw - 92.0) * 0.25))
	for sbtn in _shop_buttons:
		sbtn.custom_minimum_size = Vector2(btn_w, 50.0 if is_narrow else 46.0)
		sbtn.add_theme_font_size_override("font_size", 16 if is_narrow else 19)


func _make_gold_panel(bg_alpha: float = 0.88, margin: int = 16) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.14, bg_alpha)
	sb.border_color = Color(0.84, 0.70, 0.42, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(margin)
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _build_ui() -> void:
	_root.name = "RPGUIRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 1. Top-Right Anchor-Locked Gold & Quest Banner (Steam 1920x1080 safe inset)
	_quest_panel = _make_gold_panel(0.84, 12)
	_quest_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_quest_panel.offset_left = -540
	_quest_panel.offset_right = -32
	_quest_panel.offset_top = 22
	_quest_panel.offset_bottom = 112
	_quest_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var qv := VBoxContainer.new()
	qv.add_theme_constant_override("separation", 4)
	_gold_lbl.add_theme_font_size_override("font_size", 20)
	_gold_lbl.add_theme_color_override("font_color", Color(0.99, 0.84, 0.38))
	_gold_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qv.add_child(_gold_lbl)
	_quest_lbl.add_theme_font_size_override("font_size", 18)
	_quest_lbl.add_theme_color_override("font_color", Color(0.94, 0.92, 0.84))
	_quest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_quest_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	qv.add_child(_quest_lbl)
	_quest_panel.add_child(qv)
	_root.add_child(_quest_panel)

	# 2. Bottom-Anchored Octopath Dialogue Box
	_dialogue_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue_wrap.offset_left = 180
	_dialogue_wrap.offset_right = -180
	_dialogue_wrap.offset_top = -278
	_dialogue_wrap.offset_bottom = -36
	_root.add_child(_dialogue_wrap)

	_dialogue_panel = _make_gold_panel(0.92, 18)
	_dialogue_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialogue_panel.offset_top = 34
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 20)

	_portrait_frame = _make_gold_panel(0.96, 4)
	_portrait_frame.custom_minimum_size = Vector2(128, 128)
	_portrait_rect.custom_minimum_size = Vector2(120, 120)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_portrait_frame.add_child(_portrait_rect)
	_portrait_frame.visible = false
	dh.add_child(_portrait_frame)

	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_theme_constant_override("separation", 12)
	_dialogue_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue_body.add_theme_font_size_override("font_size", 25)
	_dialogue_body.add_theme_color_override("font_color", Color(0.96, 0.93, 0.85))
	dv.add_child(_dialogue_body)

	_dialogue_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dialogue_hint.add_theme_font_size_override("font_size", 18)
	_dialogue_hint.add_theme_color_override("font_color", Color(0.96, 0.80, 0.40))
	dv.add_child(_dialogue_hint)
	dh.add_child(dv)
	_dialogue_panel.add_child(dh)
	_dialogue_wrap.add_child(_dialogue_panel)

	_speaker_panel = _make_gold_panel(0.96, 10)
	_speaker_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_speaker_panel.offset_left = 24
	_speaker_panel.offset_top = 0
	_speaker_panel.offset_right = 440
	_speaker_panel.offset_bottom = 52
	_speaker_lbl.add_theme_font_size_override("font_size", 23)
	_speaker_lbl.add_theme_color_override("font_color", Color(0.99, 0.84, 0.42))
	_speaker_panel.add_child(_speaker_lbl)
	_dialogue_wrap.add_child(_speaker_panel)

	# 3. Anchor-Locked Apothecary Shop & Rest Overlay
	_shop_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_backdrop.color = Color(0.03, 0.04, 0.08, 0.62)
	_root.add_child(_shop_backdrop)

	_shop_panel = _make_gold_panel(0.95, 24)
	_shop_panel.anchor_left = 0.5
	_shop_panel.anchor_right = 0.5
	_shop_panel.anchor_top = 0.5
	_shop_panel.anchor_bottom = 0.5
	_shop_panel.offset_left = -480
	_shop_panel.offset_right = 480
	_shop_panel.offset_top = -315
	_shop_panel.offset_bottom = 315
	_shop_backdrop.add_child(_shop_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 14)

	var header := HBoxContainer.new()
	_shop_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_title_lbl.add_theme_font_size_override("font_size", 28)
	_shop_title_lbl.add_theme_color_override("font_color", Color(0.98, 0.84, 0.42))
	header.add_child(_shop_title_lbl)

	_shop_gold_lbl.add_theme_font_size_override("font_size", 24)
	_shop_gold_lbl.add_theme_color_override("font_color", Color(0.40, 0.94, 0.80))
	header.add_child(_shop_gold_lbl)
	sv.add_child(header)

	var sep1 := HSeparator.new()
	sv.add_child(sep1)

	_shop_rows_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_shop_rows_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shop_rows_lbl.add_theme_font_size_override("font_size", 22)
	_shop_rows_lbl.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	sv.add_child(_shop_rows_lbl)

	var sep2 := HSeparator.new()
	sv.add_child(sep2)

	_shop_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shop_desc_lbl.add_theme_font_size_override("font_size", 20)
	_shop_desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
	sv.add_child(_shop_desc_lbl)

	_shop_status_lbl.add_theme_font_size_override("font_size", 20)
	_shop_status_lbl.add_theme_color_override("font_color", Color(0.38, 0.94, 0.78))
	sv.add_child(_shop_status_lbl)

	_shop_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_shop_hint_lbl.add_theme_font_size_override("font_size", 18)
	_shop_hint_lbl.add_theme_color_override("font_color", Color(0.94, 0.78, 0.40))
	sv.add_child(_shop_hint_lbl)

	# Touch / Mouse action row for mobile & tablet players (HD2D-MOBILE-TOUCH-01)
	var shop_btn_row := HBoxContainer.new()
	shop_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	shop_btn_row.add_theme_constant_override("separation", 14)
	for bspec in [
		["▲ 上一项", func(): _move_shop_cursor(-1)],
		["▼ 下一项", func(): _move_shop_cursor(1)],
		["◆ 确认/购买", func(): _confirm_shop_selection()],
		["关闭", func(): _close_shop()],
	]:
		var sbtn := Button.new()
		sbtn.text = str(bspec[0])
		sbtn.custom_minimum_size = Vector2(150, 48)
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.add_theme_font_size_override("font_size", 19)
		sbtn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.84))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.14, 0.21, 0.92)
		sb.border_color = Color(0.86, 0.72, 0.42, 0.90)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(8)
		sbtn.add_theme_stylebox_override("normal", sb)
		sbtn.add_theme_stylebox_override("hover", sb)
		sbtn.pressed.connect(bspec[1])
		shop_btn_row.add_child(sbtn)
		_shop_buttons.append(sbtn)
	sv.add_child(shop_btn_row)

	_shop_panel.add_child(sv)


func is_modal_open() -> bool:
	return _dialogue_open or _shop_open


func update_quest_banner(step_text: String, gold: int) -> void:
	_last_quest_text = step_text
	_last_gold = gold
	_quest_panel.visible = (not step_text.is_empty()) or gold >= 0
	_gold_lbl.text = GameState.t("◆ 盘缠 %d文" % gold, "◆ %d Wen" % gold)
	_quest_lbl.text = step_text


func open_dialogue(
	speaker_zh: String,
	speaker_en: String,
	lines_zh: Array,
	lines_en: Array,
	open_shop_after: bool = false,
	speaker_id: String = ""
) -> void:
	_shop_open = false
	_shop_backdrop.visible = false
	_dialogue_open = true
	_speaker_zh = speaker_zh
	_speaker_en = speaker_en
	_lines_zh = lines_zh.duplicate()
	_lines_en = lines_en.duplicate()
	_line_index = 0
	_visible_chars_f = 0.0
	_open_shop_after = open_shop_after
	if speaker_id != "" and _portrait_frame != null:
		var ppath := StoryDirector.get_portrait_path(speaker_id)
		var ptex := ResourceLoader.load(ppath) as Texture2D if ppath != "" else null
		_portrait_rect.texture = ptex
		_portrait_frame.visible = ptex != null
	elif _portrait_frame != null:
		_portrait_frame.visible = false
	_dialogue_wrap.visible = true
	_refresh_dialogue_view()
	AudioSynth.play_ui_tick()


func open_shop(current_gold: int, inventory: Dictionary) -> void:
	_dialogue_open = false
	_dialogue_wrap.visible = false
	_shop_open = true
	_shop_cursor = 0
	_shop_gold = current_gold
	_shop_inventory = inventory.duplicate(true)
	_shop_status_lbl.text = ""
	_shop_status_timer = 0.0
	_shop_backdrop.visible = true
	_refresh_shop_view()
	AudioSynth.play_ui_tick()


func sync_shop_state(current_gold: int, inventory: Dictionary) -> void:
	_shop_gold = current_gold
	_shop_inventory = inventory.duplicate(true)
	if _last_quest_text != "" or _last_gold >= 0:
		update_quest_banner(_last_quest_text, current_gold)
	if _shop_open:
		_refresh_shop_view()


func _current_dialogue_lines() -> Array:
	return _lines_zh if GameState.locale == "zh" else _lines_en


func _current_line_text() -> String:
	var lines := _current_dialogue_lines()
	if lines.is_empty():
		return ""
	return str(lines[clampi(_line_index, 0, lines.size() - 1)])


func _refresh_dialogue_view() -> void:
	_speaker_lbl.text = GameState.t(_speaker_zh, _speaker_en)
	var full_text := _current_line_text()
	_dialogue_body.text = full_text
	_dialogue_body.visible_characters = mini(full_text.length(), int(_visible_chars_f))
	var lines := _current_dialogue_lines()
	var total := maxi(1, lines.size())
	var tail := GameState.t("[E / Enter] 继续   ·   [Esc] 关闭", "[E / Enter] Next   ·   [Esc] Close")
	if _line_index >= total - 1:
		if _open_shop_after:
			tail = GameState.t("[E / Enter] 打开济世堂药铺   ·   [Esc] 关闭", "[E / Enter] Open Taiyuan Apothecary   ·   [Esc] Close")
		else:
			tail = GameState.t("[E / Enter] 结束对话   ·   [Esc] 关闭", "[E / Enter] Close   ·   [Esc] Close")
	_dialogue_hint.text = "(%d/%d)   %s" % [_line_index + 1, total, tail]


func _close_dialogue(trigger_shop_if_queued: bool) -> void:
	_dialogue_open = false
	_dialogue_wrap.visible = false
	var should_open_shop := trigger_shop_if_queued and _open_shop_after
	_open_shop_after = false
	dialogue_closed.emit()
	if should_open_shop:
		var gs_gold: int = _last_gold if _last_gold >= 0 else 180
		if "gold" in GameState:
			gs_gold = int(GameState.get("gold"))
		var gs_inv: Dictionary = {}
		if "inventory" in GameState and typeof(GameState.get("inventory")) == TYPE_DICTIONARY:
			gs_inv = GameState.get("inventory")
		open_shop(gs_gold, gs_inv)


func _shop_option_count() -> int:
	return 1 + _RPGData.SHOP_ITEMS.size()


func _refresh_shop_view() -> void:
	_shop_title_lbl.text = GameState.t("济世堂 · 药铺与歇脚", "Taiyuan Apothecary & Rest")
	_shop_gold_lbl.text = GameState.t("所持文钱：%d文" % _shop_gold, "Cash: %d Wen" % _shop_gold)
	var cur_sfx := GameState.t("文", " Wen")

	var lines := PackedStringArray()
	# Row 0: Apothecary Rest
	var rest_sel := "▶ " if _shop_cursor == 0 else "   "
	var rest_afford := "" if _shop_gold >= _RPGData.REST_COST else GameState.t("  [文钱不足]", "  [Low Cash]")
	lines.append("%s%s    —    %d%s%s" % [
		rest_sel,
		GameState.t("济世堂歇脚（全员 HP/SP 完全恢复）", "Apothecary Rest (Full Party HP/SP Restore)"),
		_RPGData.REST_COST,
		cur_sfx,
		rest_afford
	])

	# Rows 1..4: Shop Items
	for i in range(_RPGData.SHOP_ITEMS.size()):
		var item := _RPGData.SHOP_ITEMS[i]
		var row_idx := i + 1
		var sel := "▶ " if _shop_cursor == row_idx else "   "
		var item_id := str(item["id"])
		var price := int(item["price"])
		var owned := int(_shop_inventory.get(item_id, 0))
		var is_equip := str(item.get("type", "")) == "equipment"
		var already_eq := is_equip and GameState.owned_equipment.has(item_id)
		var nm := GameState.t(str(item["name_zh"]), str(item["name_en"]))
		var tag := GameState.t("已装备", "Equipped") if already_eq else GameState.t("已持有 ×%d" % owned, "Owned x%d" % owned)
		var afford := "" if (already_eq or _shop_gold >= price) else GameState.t("  [文钱不足]", "  [Low Cash]")
		lines.append("%s%-18s   %4d%s   (%s)%s" % [sel, nm, price, cur_sfx, tag, afford])

	_shop_rows_lbl.text = "\n".join(lines)

	if _shop_cursor == 0:
		_shop_desc_lbl.text = GameState.t(
			"在太原济世堂的暖灯药香下暂歇片刻，令王生、陈氏、铁冠道人与市井奇丐回复全部 HP 与 SP。",
			"Rest beneath the warm lamps of Taiyuan Apothecary to restore full HP and SP for Wang Sheng, Lady Chen, Iron-Crown Daoist, and the Mad Beggar."
		)
	else:
		var sel_item := _RPGData.SHOP_ITEMS[_shop_cursor - 1]
		_shop_desc_lbl.text = GameState.t(str(sel_item["desc_zh"]), str(sel_item["desc_en"]))

	_shop_hint_lbl.text = GameState.t(
		"W/S 或 ↑/↓ 选择   ·   E / Enter 确认   ·   Esc 离开药铺",
		"W/S or Up/Down Select   ·   E / Enter Confirm   ·   Esc Leave"
	)


func _confirm_shop_selection() -> void:
	if _shop_cursor == 0:
		if _shop_gold < _RPGData.REST_COST:
			_set_shop_status(GameState.t("文钱不足，无法歇脚。", "Not enough Wen to rest."), Color(1.0, 0.48, 0.42))
			AudioSynth.play_ui_tick()
			return
		_shop_gold -= _RPGData.REST_COST
		_set_shop_status(GameState.t("全员在济世堂安歇片刻，HP 与 SP 已完全恢复！", "The party rested well—HP and SP fully restored!"), Color(0.40, 0.96, 0.78))
		AudioSynth.play_boost_chime(2)
		rest_requested.emit(_RPGData.REST_COST)
		if _last_quest_text != "" or _last_gold >= 0:
			update_quest_banner(_last_quest_text, _shop_gold)
		_refresh_shop_view()
		return

	var item := _RPGData.SHOP_ITEMS[_shop_cursor - 1]
	var item_id := str(item["id"])
	var price := int(item["price"])
	var nm := GameState.t(str(item["name_zh"]), str(item["name_en"]))
	if str(item.get("type", "")) == "equipment" and GameState.owned_equipment.has(item_id):
		_set_shop_status(GameState.t("【%s】已装备生效，无需重复购入。" % nm, "[%s] is already equipped." % nm), Color(0.96, 0.84, 0.44))
		AudioSynth.play_ui_tick()
		return
	if _shop_gold < price:
		_set_shop_status(GameState.t("文钱不足，无法购入 %s。" % nm, "Not enough Wen for %s." % nm), Color(1.0, 0.48, 0.42))
		AudioSynth.play_ui_tick()
		return

	_shop_gold -= price
	_shop_inventory[item_id] = int(_shop_inventory.get(item_id, 0)) + 1
	_set_shop_status(GameState.t("已购入【%s】！" % nm, "Purchased [%s]!" % nm), Color(0.99, 0.86, 0.40))
	AudioSynth.play_boost_chime(1)
	item_purchased.emit(item_id, price)
	if _last_quest_text != "" or _last_gold >= 0:
		update_quest_banner(_last_quest_text, _shop_gold)
	_refresh_shop_view()


func _set_shop_status(msg: String, col: Color) -> void:
	_shop_status_lbl.text = msg
	_shop_status_lbl.add_theme_color_override("font_color", col)
	_shop_status_timer = 2.8


func _close_shop() -> void:
	_shop_open = false
	_shop_backdrop.visible = false
	AudioSynth.play_ui_tick()
	shop_closed.emit()


func _process(delta: float) -> void:
	if _nav_timer > 0.0:
		_nav_timer = maxf(0.0, _nav_timer - delta)

	if _dialogue_open:
		var full_text := _current_line_text()
		if _visible_chars_f < float(full_text.length()):
			_visible_chars_f = minf(float(full_text.length()), _visible_chars_f + TYPEWRITER_CPS * delta)
		_refresh_dialogue_view()

	if _shop_open:
		if _shop_status_timer > 0.0:
			_shop_status_timer -= delta
			if _shop_status_timer <= 0.0:
				_shop_status_lbl.text = ""

		# Smooth analog gamepad / action navigation while shop is open
		if _nav_timer <= 0.0:
			var axis := Input.get_axis("move_up", "move_down")
			if axis < -0.55:
				_move_shop_cursor(-1)
			elif axis > 0.55:
				_move_shop_cursor(1)


func _move_shop_cursor(step: int) -> void:
	var count := _shop_option_count()
	_shop_cursor = posmod(_shop_cursor + step, count)
	_nav_timer = NAV_COOLDOWN
	AudioSynth.play_ui_tick()
	_refresh_shop_view()


func _input(event: InputEvent) -> void:
	if not is_modal_open():
		return

	var is_cancel: bool = event.is_action_pressed("ui_cancel")
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and kev.keycode == KEY_ESCAPE:
			is_cancel = true
	elif event is InputEventJoypadButton:
		var jev := event as InputEventJoypadButton
		if jev.pressed and jev.button_index == JOY_BUTTON_B:
			is_cancel = true

	var is_confirm: bool = event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	if event is InputEventKey:
		var kev2 := event as InputEventKey
		if kev2.pressed and not kev2.echo and (kev2.keycode == KEY_ENTER or kev2.keycode == KEY_KP_ENTER or kev2.keycode == KEY_E):
			is_confirm = true
	elif _dialogue_open and event is InputEventScreenTouch:
		var tev := event as InputEventScreenTouch
		if tev.pressed:
			var now_ms := Time.get_ticks_msec()
			if now_ms - _last_tap_ms >= 140:
				_last_tap_ms = now_ms
				is_confirm = true
	elif _dialogue_open and event is InputEventMouseButton:
		var mev := event as InputEventMouseButton
		if mev.pressed and mev.button_index == MOUSE_BUTTON_LEFT:
			var now_ms := Time.get_ticks_msec()
			if now_ms - _last_tap_ms >= 140:
				_last_tap_ms = now_ms
				is_confirm = true

	if _dialogue_open:
		if is_cancel:
			get_viewport().set_input_as_handled()
			_close_dialogue(false)
			return
		if is_confirm:
			get_viewport().set_input_as_handled()
			var full_text := _current_line_text()
			if int(_visible_chars_f) < full_text.length():
				_visible_chars_f = float(full_text.length())
				_refresh_dialogue_view()
			elif _line_index < _current_dialogue_lines().size() - 1:
				_line_index += 1
				_visible_chars_f = 0.0
				AudioSynth.play_ui_tick()
				_refresh_dialogue_view()
			else:
				_close_dialogue(true)
			return
		return

	if _shop_open:
		if is_cancel:
			get_viewport().set_input_as_handled()
			_close_shop()
			return
		if event.is_action_pressed("move_up") or (event is InputEventKey and event.pressed and (event.keycode == KEY_W or event.keycode == KEY_UP)):
			get_viewport().set_input_as_handled()
			_move_shop_cursor(-1)
			return
		if event.is_action_pressed("move_down") or (event is InputEventKey and event.pressed and (event.keycode == KEY_S or event.keycode == KEY_DOWN)):
			get_viewport().set_input_as_handled()
			_move_shop_cursor(1)
			return
		if is_confirm:
			get_viewport().set_input_as_handled()
			_confirm_shop_selection()
			return
