class_name SteamPauseMenu
extends CanvasLayer
## Steam-Deck Ready Pause & Settings Overlay
## Octopath-style dark-slate + antique-gold centered PanelContainer
## Supports full Keyboard (ESC, W/S, A/D, Enter) + Gamepad (Start, D-Pad/Stick, A/B) + Mouse.

signal locale_changed
signal return_town_requested
signal closed

const MENU_RESUME := 0
const MENU_SAVE := 1
const MENU_VOLUME := 2
const MENU_MUTE := 3
const MENU_REDUCED_MOTION := 4
const MENU_LANGUAGE := 5
const MENU_RETURN_TOWN := 6
const MENU_QUIT := 7
const MENU_COUNT := 8

const VOLUME_STEP_PCT := 5
const STICK_DEADZONE := 0.55
const STICK_REPEAT_COOLDOWN := 0.20

@export var pause_tree_when_open: bool = true

var _is_open: bool = false
var _was_tree_paused: bool = false
var _selected_idx: int = 0
var _volume_pct: int = 65
var _stick_y_cooldown: float = 0.0
var _stick_x_cooldown: float = 0.0
var _toast_timer: float = 0.0

var _backdrop := ColorRect.new()
var _center := CenterContainer.new()
var _panel := PanelContainer.new()
var _frame_style: StyleBoxFlat
var _vbox := VBoxContainer.new()
var _title_lbl := Label.new()
var _subtitle_lbl := Label.new()
var _toast_lbl := Label.new()
var _footer_lbl := Label.new()
var _row_panels: Array[PanelContainer] = []
var _row_name_lbls: Array[Label] = []
var _row_value_lbls: Array[Label] = []
var _row_normal_style: StyleBoxFlat
var _row_selected_style: StyleBoxFlat


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sync_volume_from_state()
	_apply_audio_settings()
	_build_ui()
	_backdrop.visible = false
	_center.visible = false
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_responsive_layout):
		vp.size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()
	_refresh_labels()
	_refresh_selection_visuals()


func _update_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null or _panel == null or _frame_style == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var vp_w: float = vp_sz.x
	var vp_h: float = vp_sz.y
	var is_compact := vp_w < 960.0 or vp_h < 720.0

	if not is_compact:
		_panel.custom_minimum_size = Vector2(740.0, 620.0)
		_frame_style.content_margin_left = 34.0
		_frame_style.content_margin_right = 34.0
		_frame_style.content_margin_top = 26.0
		_frame_style.content_margin_bottom = 22.0
		_vbox.add_theme_constant_override("separation", 10)
		_title_lbl.add_theme_font_size_override("font_size", 32)
		for i in range(_row_panels.size()):
			_row_panels[i].custom_minimum_size = Vector2(0.0, 48.0)
			_row_name_lbls[i].add_theme_font_size_override("font_size", 22)
			_row_value_lbls[i].add_theme_font_size_override("font_size", 21)
		return

	var pw := minf(vp_w - 28.0, 740.0)
	var ph := minf(vp_h - 32.0, 620.0)
	_panel.custom_minimum_size = Vector2(pw, ph)
	_frame_style.content_margin_left = 18.0
	_frame_style.content_margin_right = 18.0
	_frame_style.content_margin_top = 14.0
	_frame_style.content_margin_bottom = 14.0
	var short_h := vp_h < 700.0
	_vbox.add_theme_constant_override("separation", 5 if short_h else 8)
	_title_lbl.add_theme_font_size_override("font_size", 24 if short_h else 26)
	var row_h := 38.0 if short_h else 50.0
	var lbl_sz := 18 if short_h else 20
	for i in range(_row_panels.size()):
		_row_panels[i].custom_minimum_size = Vector2(0.0, row_h)
		_row_name_lbls[i].add_theme_font_size_override("font_size", lbl_sz)
		_row_value_lbls[i].add_theme_font_size_override("font_size", lbl_sz - 1)


func open_menu() -> void:
	if _is_open:
		return
	_is_open = true
	_selected_idx = MENU_RESUME
	_toast_timer = 0.0
	_toast_lbl.text = ""
	_sync_volume_from_state()
	_backdrop.visible = true
	_center.visible = true
	_update_responsive_layout()
	if pause_tree_when_open and get_tree() != null:
		_was_tree_paused = get_tree().paused
		get_tree().paused = true
	_refresh_labels()
	_refresh_selection_visuals()
	AudioSynth.play_ui_tick()


func close_menu() -> void:
	if not _is_open:
		return
	_is_open = false
	_backdrop.visible = false
	_center.visible = false
	if pause_tree_when_open and get_tree() != null:
		get_tree().paused = _was_tree_paused
	AudioSynth.play_ui_tick()
	closed.emit()


func is_open() -> bool:
	return _is_open


func _process(delta: float) -> void:
	if not _is_open:
		return
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_lbl.text = ""

	if _stick_y_cooldown > 0.0:
		_stick_y_cooldown = maxf(0.0, _stick_y_cooldown - delta)
	if _stick_x_cooldown > 0.0:
		_stick_x_cooldown = maxf(0.0, _stick_x_cooldown - delta)

	# Continuous gamepad left-stick navigation for smooth Steam Deck ergonomics
	var joy_ids := Input.get_connected_joypads()
	if joy_ids.size() > 0:
		var dev: int = joy_ids[0]
		var axis_y := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		var axis_x := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
		if absf(axis_y) >= STICK_DEADZONE and _stick_y_cooldown <= 0.0:
			_move_selection(1 if axis_y > 0.0 else -1)
			_stick_y_cooldown = STICK_REPEAT_COOLDOWN
		elif absf(axis_y) < STICK_DEADZONE * 0.5:
			_stick_y_cooldown = 0.0

		if absf(axis_x) >= STICK_DEADZONE and _stick_x_cooldown <= 0.0:
			_adjust_current_option(1 if axis_x > 0.0 else -1)
			_stick_x_cooldown = STICK_REPEAT_COOLDOWN
		elif absf(axis_x) < STICK_DEADZONE * 0.5:
			_stick_x_cooldown = 0.0


func _input(event: InputEvent) -> void:
	# Do not hijack ESC during title screen or active cinema cutscenes
	if not _is_open:
		if GameState.current_scene_id == "title":
			return
		if get_parent() != null and get_parent().has_method("is_cutscene_playing"):
			if bool(get_parent().call("is_cutscene_playing")):
				return
	# Global toggle via ESC or Gamepad Start
	if event is InputEventKey and event.pressed and not event.echo:
		var key_ev := event as InputEventKey
		if key_ev.keycode == KEY_ESCAPE:
			if _is_open:
				close_menu()
			else:
				open_menu()
			get_viewport().set_input_as_handled()
			return

		if not _is_open:
			return

		match key_ev.keycode:
			KEY_W, KEY_UP:
				_move_selection(-1)
				get_viewport().set_input_as_handled()
			KEY_S, KEY_DOWN:
				_move_selection(1)
				get_viewport().set_input_as_handled()
			KEY_A, KEY_LEFT:
				_adjust_current_option(-1)
				get_viewport().set_input_as_handled()
			KEY_D, KEY_RIGHT:
				_adjust_current_option(1)
				get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				_activate_current_option()
				get_viewport().set_input_as_handled()
			_:
				get_viewport().set_input_as_handled()
		return

	if event is InputEventJoypadButton and event.pressed:
		var btn_ev := event as InputEventJoypadButton
		if btn_ev.button_index == JOY_BUTTON_START:
			if _is_open:
				close_menu()
			else:
				open_menu()
			get_viewport().set_input_as_handled()
			return

		if not _is_open:
			return

		match btn_ev.button_index:
			JOY_BUTTON_DPAD_UP:
				_move_selection(-1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_DOWN:
				_move_selection(1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_LEFT:
				_adjust_current_option(-1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_RIGHT:
				_adjust_current_option(1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_A:
				_activate_current_option()
				get_viewport().set_input_as_handled()
			JOY_BUTTON_B:
				close_menu()
				get_viewport().set_input_as_handled()
			_:
				get_viewport().set_input_as_handled()
		return


func _build_ui() -> void:
	# Dimmed full-screen backdrop
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.05, 0.08, 0.72)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	# Anchor-locked centered container
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_center)

	# Octopath-style dark-slate + antique-gold PanelContainer
	_frame_style = StyleBoxFlat.new()
	_frame_style.bg_color = Color(0.08, 0.11, 0.16, 0.96)
	_frame_style.border_color = Color(0.84, 0.67, 0.34, 0.96)
	_frame_style.set_border_width_all(3)
	_frame_style.set_corner_radius_all(6)
	_frame_style.content_margin_left = 34.0
	_frame_style.content_margin_right = 34.0
	_frame_style.content_margin_top = 26.0
	_frame_style.content_margin_bottom = 22.0
	_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
	_frame_style.shadow_size = 18

	_panel.custom_minimum_size = Vector2(740.0, 620.0)
	_panel.add_theme_stylebox_override("panel", _frame_style)
	_center.add_child(_panel)

	_vbox.add_theme_constant_override("separation", 10)
	_panel.add_child(_vbox)
	var vbox := _vbox

	# Header
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 32)
	_title_lbl.add_theme_color_override("font_color", Color(0.96, 0.84, 0.48))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.10))
	_title_lbl.add_theme_constant_override("outline_size", 5)
	vbox.add_child(_title_lbl)

	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_lbl.add_theme_font_size_override("font_size", 18)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.76, 0.72, 0.62))
	vbox.add_child(_subtitle_lbl)

	var divider_top := ColorRect.new()
	divider_top.custom_minimum_size = Vector2(0.0, 2.0)
	divider_top.color = Color(0.84, 0.67, 0.34, 0.55)
	vbox.add_child(divider_top)

	# Row styles
	_row_normal_style = StyleBoxFlat.new()
	_row_normal_style.bg_color = Color(0.11, 0.15, 0.21, 0.75)
	_row_normal_style.border_color = Color(0.32, 0.38, 0.44, 0.55)
	_row_normal_style.set_border_width_all(1)
	_row_normal_style.set_corner_radius_all(4)
	_row_normal_style.content_margin_left = 18.0
	_row_normal_style.content_margin_right = 18.0
	_row_normal_style.content_margin_top = 8.0
	_row_normal_style.content_margin_bottom = 8.0

	_row_selected_style = StyleBoxFlat.new()
	_row_selected_style.bg_color = Color(0.20, 0.18, 0.12, 0.95)
	_row_selected_style.border_color = Color(0.96, 0.76, 0.32, 1.0)
	_row_selected_style.set_border_width_all(2)
	_row_selected_style.set_corner_radius_all(4)
	_row_selected_style.content_margin_left = 18.0
	_row_selected_style.content_margin_right = 18.0
	_row_selected_style.content_margin_top = 8.0
	_row_selected_style.content_margin_bottom = 8.0

	for i in range(MENU_COUNT):
		var row_panel := PanelContainer.new()
		row_panel.custom_minimum_size = Vector2(0.0, 48.0)
		row_panel.add_theme_stylebox_override("panel", _row_normal_style)
		row_panel.mouse_filter = Control.MOUSE_FILTER_STOP
		var row_idx := i
		row_panel.mouse_entered.connect(func() -> void:
			if _is_open and _selected_idx != row_idx:
				_selected_idx = row_idx
				_refresh_selection_visuals()
				AudioSynth.play_ui_tick()
		)
		row_panel.gui_input.connect(func(ev: InputEvent) -> void:
			if not _is_open:
				return
			if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_selected_idx = row_idx
				_refresh_selection_visuals()
				_activate_current_option()
		)
		vbox.add_child(row_panel)

		var hbox := HBoxContainer.new()
		hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_child(hbox)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 22)
		name_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.10))
		name_lbl.add_theme_constant_override("outline_size", 3)
		hbox.add_child(name_lbl)

		var val_lbl := Label.new()
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		val_lbl.add_theme_font_size_override("font_size", 21)
		val_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.10))
		val_lbl.add_theme_constant_override("outline_size", 3)
		hbox.add_child(val_lbl)

		_row_panels.append(row_panel)
		_row_name_lbls.append(name_lbl)
		_row_value_lbls.append(val_lbl)

	# Toast feedback row
	_toast_lbl.custom_minimum_size = Vector2(0.0, 28.0)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 19)
	_toast_lbl.add_theme_color_override("font_color", Color(0.32, 0.90, 0.78))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.10))
	_toast_lbl.add_theme_constant_override("outline_size", 3)
	vbox.add_child(_toast_lbl)

	var divider_bot := ColorRect.new()
	divider_bot.custom_minimum_size = Vector2(0.0, 2.0)
	divider_bot.color = Color(0.84, 0.67, 0.34, 0.45)
	vbox.add_child(divider_bot)

	# Steam Deck / Keyboard controls hint footer
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_lbl.add_theme_font_size_override("font_size", 17)
	_footer_lbl.add_theme_color_override("font_color", Color(0.84, 0.78, 0.64))
	vbox.add_child(_footer_lbl)


func _move_selection(delta_idx: int) -> void:
	_selected_idx = posmod(_selected_idx + delta_idx, MENU_COUNT)
	_refresh_selection_visuals()
	AudioSynth.play_ui_tick()


func _adjust_current_option(dir: int) -> void:
	match _selected_idx:
		MENU_VOLUME:
			_volume_pct = clampi(_volume_pct + dir * VOLUME_STEP_PCT, 0, 100)
			if _volume_pct > 0 and GameState.muted:
				GameState.muted = false
			_apply_audio_settings()
			_refresh_labels()
			AudioSynth.play_ui_tick()
		MENU_MUTE:
			_toggle_mute()
		MENU_REDUCED_MOTION:
			_toggle_reduced_motion()
		MENU_LANGUAGE:
			_toggle_language()


func _activate_current_option() -> void:
	match _selected_idx:
		MENU_RESUME:
			close_menu()
		MENU_SAVE:
			if GameState.save_game():
				_show_toast(GameState.t(
					"已保存进度至 user://painted_skin_save_0.json",
					"Saved progress to user://painted_skin_save_0.json"
				))
				AudioSynth.play_ui_tick()
			else:
				_show_toast(GameState.t(
					"保存失败：无法写入存档文件",
					"Save failed: could not write save file"
				))
		MENU_VOLUME:
			_volume_pct = 0 if _volume_pct >= 100 else mini(100, _volume_pct + 10)
			_apply_audio_settings()
			_refresh_labels()
			AudioSynth.play_ui_tick()
		MENU_MUTE:
			_toggle_mute()
		MENU_REDUCED_MOTION:
			_toggle_reduced_motion()
		MENU_LANGUAGE:
			_toggle_language()
		MENU_RETURN_TOWN:
			close_menu()
			return_town_requested.emit()
		MENU_QUIT:
			if get_tree() != null:
				get_tree().paused = false
				get_tree().quit(0)


func _toggle_mute() -> void:
	GameState.muted = not GameState.muted
	_apply_audio_settings()
	_refresh_labels()
	if not GameState.muted:
		AudioSynth.play_ui_tick()


func _toggle_reduced_motion() -> void:
	var next_val := not _get_reduced_motion()
	_set_reduced_motion(next_val)
	_refresh_labels()
	AudioSynth.play_ui_tick()


func _toggle_language() -> void:
	GameState.locale = "en" if GameState.locale == "zh" else "zh"
	_refresh_labels()
	_refresh_selection_visuals()
	AudioSynth.play_ui_tick()
	locale_changed.emit()


func _sync_volume_from_state() -> void:
	var db: float = float(GameState.master_volume_db)
	if db <= -70.0:
		_volume_pct = 0
	else:
		var lin := clampf(db_to_linear(db), 0.0, 1.0)
		_volume_pct = clampi(int(round(lin * 20.0)) * 5, 0, 100)


func _apply_audio_settings() -> void:
	var db: float = -80.0 if _volume_pct <= 0 else linear_to_db(float(_volume_pct) / 100.0)
	GameState.master_volume_db = db
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, db)
		AudioServer.set_bus_mute(bus_idx, GameState.muted)


func _has_state_property(prop_name: String) -> bool:
	for p in GameState.get_property_list():
		if str(p.get("name", "")) == prop_name:
			return true
	return false


func _get_reduced_motion() -> bool:
	if _has_state_property("reduced_motion"):
		return bool(GameState.get("reduced_motion"))
	return bool(GameState.get_meta("reduced_motion", false))


func _set_reduced_motion(enabled: bool) -> void:
	if _has_state_property("reduced_motion"):
		GameState.set("reduced_motion", enabled)
	GameState.set_meta("reduced_motion", enabled)


func _format_volume_bar(pct: int) -> String:
	var filled := int(round(float(pct) / 10.0))
	var bar := ""
	for i in range(10):
		bar += "■" if i < filled else "□"
	return "◀  [%s] %d%%  ▶" % [bar, pct]


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_timer = 2.8


func _refresh_labels() -> void:
	_title_lbl.text = GameState.t("画皮·太原诡夜 · 系统菜单", "PAINTED SKIN · SYSTEM MENU")
	_subtitle_lbl.text = GameState.t("Steam Deck / 手柄与键鼠全适配设置", "Steam Deck · Controller & Desktop Settings")

	var names := [
		GameState.t("继续游戏", "Resume Game"),
		GameState.t("保存进度", "Save Progress"),
		GameState.t("主音量", "Master Volume"),
		GameState.t("静音开关", "Mute Audio"),
		GameState.t("减弱动态效果", "Reduced Motion"),
		GameState.t("语言切换", "Language"),
		GameState.t("返回太原暮市", "Return to Taiyuan Market"),
		GameState.t("退出游戏", "Quit Game"),
	]

	var on_txt := GameState.t("开启", "ON")
	var off_txt := GameState.t("关闭", "OFF")
	var vals := [
		"",
		GameState.t("[Enter / A] 存档", "[Enter / A] Save"),
		_format_volume_bar(_volume_pct),
		"◀  %s  ▶" % (on_txt if GameState.muted else off_txt),
		"◀  %s  ▶" % (on_txt if _get_reduced_motion() else off_txt),
		"◀  %s  ▶" % ("简体中文" if GameState.locale == "zh" else "English"),
		GameState.t("返回太原街市", "Taiyuan Market"),
		GameState.t("安全退出", "Exit to OS"),
	]

	for i in range(MENU_COUNT):
		var prefix := "◆ " if i == _selected_idx else "   "
		_row_name_lbls[i].text = prefix + names[i]
		_row_value_lbls[i].text = vals[i]

	_footer_lbl.text = GameState.t(
		"W/S · 十字键 选择   |   A/D 调节   |   Enter / A 确认   |   ESC / Start / B 返回",
		"W/S · D-Pad Navigate   |   A/D Adjust   |   Enter / A Confirm   |   ESC / Start / B Close"
	)


func _refresh_selection_visuals() -> void:
	for i in range(MENU_COUNT):
		var selected := i == _selected_idx
		_row_panels[i].add_theme_stylebox_override("panel", _row_selected_style if selected else _row_normal_style)
		_row_name_lbls[i].add_theme_color_override(
			"font_color",
			Color(0.99, 0.85, 0.42) if selected else Color(0.92, 0.89, 0.81)
		)
		_row_value_lbls[i].add_theme_color_override(
			"font_color",
			Color(0.35, 0.94, 0.82) if selected else Color(0.75, 0.78, 0.82)
		)
	_refresh_labels()
