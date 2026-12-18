class_name CinematicCutsceneUI
extends CanvasLayer
## Cinema Letterbox Cutscene, Framed 136x136 Portrait Dialogue & Painted Skin End Credits Overlay
## Octopath-style dark-slate + antique-gold styling (Steam 1920x1080 anchor-locked)
## WebAssembly-safe (ResourceLoader.load only; standard CJK/ASCII + diamond glyph only)

signal cutscene_finished(scene_key: String)
signal credits_continue_roam
signal credits_return_title

const _StoryDirector := preload("res://scripts/core/story_director.gd")

const LETTERBOX_COLOR := Color(0.03, 0.04, 0.07, 0.94)
const GOLD_BORDER_COLOR := Color(0.84, 0.70, 0.42, 0.88)
const GOLD_TEXT_COLOR := Color(0.99, 0.84, 0.42)
const IVORY_TEXT_COLOR := Color(0.96, 0.93, 0.85)
const MUTED_TEXT_COLOR := Color(0.76, 0.80, 0.88)
const TOP_BAR_HEIGHT: float = 84.0
const BOTTOM_BAR_HEIGHT: float = 84.0
const PORTRAIT_SIZE: int = 136
const TYPEWRITER_CPS: float = 52.0
const BLIP_INTERVAL: float = 0.075
const NAV_COOLDOWN: float = 0.18

var _root := Control.new()

# Torn Paper Lattice Peephole Vignette Frame (window_peek_climax)
var _peephole_root := Control.new()
var _peephole_aperture := Panel.new()
var _peephole_time: float = 0.0

# Vermilion-Seal Classical Silent Title Tag (rendered above dialogue frame on silent_card_zh beats)
var _silent_card_wrap := CenterContainer.new()
var _silent_card_panel: PanelContainer
var _silent_card_lbl := Label.new()
var _silent_card_tween: Tween = null

# Cinema Letterbox Bars
var _top_bar := ColorRect.new()
var _top_bar_line := ColorRect.new()
var _chapter_banner_lbl := Label.new()
var _bottom_bar := ColorRect.new()
var _bottom_bar_line := ColorRect.new()

# Cutscene Dialogue Panel (Bottom Anchor-Locked with 136x136 Portrait)
var _dialogue_wrap := Control.new()
var _dialogue_panel: PanelContainer
var _portrait_frame: PanelContainer
var _portrait_rect := TextureRect.new()
var _speaker_lbl := Label.new()
var _mood_lbl := Label.new()
var _progress_lbl := Label.new()
var _body_lbl := Label.new()
var _input_hint_lbl := Label.new()
var _next_btn := Button.new()
var _skip_btn := Button.new()

# Painted Skin Clear & End Credits Overlay
var _credits_backdrop := ColorRect.new()
var _credits_card: PanelContainer
var _credits_kicker_lbl := Label.new()
var _credits_title_lbl := Label.new()
var _credits_subtitle_lbl := Label.new()
var _stat_level_lbl := Label.new()
var _stat_gold_lbl := Label.new()
var _stat_spirits_lbl := Label.new()
var _credits_scroll := ScrollContainer.new()
var _credits_body_lbl := Label.new()
var _continue_roam_btn := Button.new()
var _return_title_btn := Button.new()
var _credits_hint_lbl := Label.new()

# Runtime state
var _playing: bool = false
var _credits_open: bool = false
var _current_scene_key: String = ""
var _lines: Array[Dictionary] = []
var _line_index: int = 0
var _visible_chars_f: float = 0.0
var _last_visible_int: int = 0
var _blip_cooldown: float = 0.0
var _last_speaker_id: String = ""
var _credits_focus_idx: int = 0
var _nav_timer: float = 0.0
var _last_pointer_advance_ms: int = 0

var _bar_tween: Tween = null
var _portrait_tween: Tween = null
var _credits_tween: Tween = null
var _portrait_cache: Dictionary = {}


func _ready() -> void:
	layer = 60
	_build_ui()
	_set_letterbox_height(0.0)
	_top_bar.visible = false
	_bottom_bar.visible = false
	_peephole_root.visible = false
	_silent_card_wrap.visible = false
	_dialogue_wrap.visible = false
	_credits_backdrop.visible = false
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_responsive_layout):
		vp.size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()


func _is_mobile_web() -> bool:
	return GameState != null and ("is_mobile_web" in GameState) and bool(GameState.get("is_mobile_web"))


func _update_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null or _dialogue_wrap == null or _credits_card == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var vp_w: float = vp_sz.x
	var vp_h: float = vp_sz.y
	var is_mob := _is_mobile_web()
	var is_narrow := vp_w < 960.0

	if not is_mob and vp_w >= 1024.0:
		# Desktop 1920x1080 — 100% unchanged
		_dialogue_wrap.offset_left = 150.0
		_dialogue_wrap.offset_right = -150.0
		_dialogue_wrap.offset_top = -290.0
		_dialogue_wrap.offset_bottom = -32.0
		_silent_card_wrap.offset_top = -352.0
		_silent_card_wrap.offset_bottom = -302.0
		if _portrait_frame != null:
			_portrait_frame.custom_minimum_size = Vector2(PORTRAIT_SIZE + 12, PORTRAIT_SIZE + 12)
		_portrait_rect.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
		_body_lbl.add_theme_font_size_override("font_size", 24)
		_speaker_lbl.add_theme_font_size_override("font_size", 24)
		_next_btn.custom_minimum_size = Vector2(0, 0)
		_skip_btn.custom_minimum_size = Vector2(0, 0)

		_credits_card.offset_left = -490.0
		_credits_card.offset_right = 490.0
		_credits_card.offset_top = -370.0
		_credits_card.offset_bottom = 370.0
		_continue_roam_btn.custom_minimum_size = Vector2(300, 48)
		_return_title_btn.custom_minimum_size = Vector2(260, 48)
		return

	# Responsive Mobile Portrait & Landscape Cutscene & Credits Layout
	var dlg_w := minf(vp_w - 28.0, 1180.0)
	var margin_x := maxf(14.0, (vp_w - dlg_w) * 0.5)
	_dialogue_wrap.offset_left = margin_x
	_dialogue_wrap.offset_right = -margin_x
	if is_narrow:
		_dialogue_wrap.offset_top = -336.0
		_dialogue_wrap.offset_bottom = -42.0
		_silent_card_wrap.offset_top = -402.0
		_silent_card_wrap.offset_bottom = -348.0
		if _portrait_frame != null:
			_portrait_frame.custom_minimum_size = Vector2(108, 108)
		_portrait_rect.custom_minimum_size = Vector2(96, 96)
		_body_lbl.add_theme_font_size_override("font_size", 21)
		_speaker_lbl.add_theme_font_size_override("font_size", 21)
	else:
		_dialogue_wrap.offset_top = -274.0
		_dialogue_wrap.offset_bottom = -26.0
		_silent_card_wrap.offset_top = -334.0
		_silent_card_wrap.offset_bottom = -284.0
		if _portrait_frame != null:
			_portrait_frame.custom_minimum_size = Vector2(PORTRAIT_SIZE + 12, PORTRAIT_SIZE + 12)
		_portrait_rect.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
		_body_lbl.add_theme_font_size_override("font_size", 22)
		_speaker_lbl.add_theme_font_size_override("font_size", 22)
	_next_btn.custom_minimum_size = Vector2(116, 48)
	_skip_btn.custom_minimum_size = Vector2(84, 48)

	var cw := minf(vp_w - 28.0, 980.0)
	var ch := minf(vp_h - 48.0, 740.0)
	_credits_card.offset_left = -cw * 0.5
	_credits_card.offset_right = cw * 0.5
	_credits_card.offset_top = -ch * 0.5
	_credits_card.offset_bottom = ch * 0.5
	_continue_roam_btn.custom_minimum_size = Vector2(minf(300.0, cw * 0.44), 52.0)
	_return_title_btn.custom_minimum_size = Vector2(minf(260.0, cw * 0.40), 52.0)


func _make_gold_panel(bg_color: Color, border_color: Color = GOLD_BORDER_COLOR, margin: int = 16, border_w: int = 2, corner_r: int = 6) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(corner_r)
	sb.set_content_margin_all(margin)
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _style_gold_button(btn: Button, accent: bool = false) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", GOLD_TEXT_COLOR if accent else IVORY_TEXT_COLOR)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.68))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.88, 0.50))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.14, 0.13, 0.10, 0.95) if accent else Color(0.09, 0.11, 0.17, 0.92)
	normal.border_color = Color(0.92, 0.77, 0.44, 0.94) if accent else Color(0.76, 0.64, 0.40, 0.76)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(5)
	normal.set_content_margin_all(10)
	normal.content_margin_left = 18
	normal.content_margin_right = 18

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.22, 0.19, 0.12, 0.98) if accent else Color(0.14, 0.17, 0.24, 0.96)
	hover.border_color = Color(1.0, 0.88, 0.52, 1.0)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.28, 0.23, 0.14, 1.0) if accent else Color(0.18, 0.21, 0.30, 1.0)
	pressed.border_color = Color(1.0, 0.92, 0.62, 1.0)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)


func _build_ui() -> void:
	_root.name = "CinematicCutsceneRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	# 0. Torn Paper Lattice Peephole Vignette Frame (active during window_peek_climax)
	_build_peephole_vignette()

	# 1. Top Cinema Letterbox Bar
	_top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_bar.color = LETTERBOX_COLOR
	_top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_bar)

	_top_bar_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_top_bar_line.offset_top = -2
	_top_bar_line.offset_bottom = 0
	_top_bar_line.color = Color(0.84, 0.70, 0.42, 0.45)
	_top_bar_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_top_bar_line)

	_chapter_banner_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chapter_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chapter_banner_lbl.add_theme_font_size_override("font_size", 22)
	_chapter_banner_lbl.add_theme_color_override("font_color", Color(0.95, 0.82, 0.48, 0.92))
	_top_bar.add_child(_chapter_banner_lbl)

	# 2. Bottom Cinema Letterbox Bar
	_bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bottom_bar.color = LETTERBOX_COLOR
	_bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bottom_bar)

	_bottom_bar_line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_bottom_bar_line.offset_top = 0
	_bottom_bar_line.offset_bottom = 2
	_bottom_bar_line.color = Color(0.84, 0.70, 0.42, 0.45)
	_bottom_bar_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_bar.add_child(_bottom_bar_line)

	# 2b. Vermilion-Seal Classical Silent Title Card Tag (centered right above cinema dialogue panel)
	_silent_card_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_silent_card_wrap.offset_top = -352
	_silent_card_wrap.offset_bottom = -302
	_silent_card_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_silent_card_wrap)

	_silent_card_panel = _make_gold_panel(
		Color(0.055, 0.04, 0.06, 0.92),
		Color(0.86, 0.26, 0.22, 0.94),
		10,
		2,
		5
	)
	var sc_sb := _silent_card_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if sc_sb != null:
		sc_sb.content_margin_left = 24
		sc_sb.content_margin_right = 24
		sc_sb.content_margin_top = 7
		sc_sb.content_margin_bottom = 7
		sc_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		sc_sb.shadow_size = 6
	_silent_card_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_silent_card_wrap.add_child(_silent_card_panel)

	_silent_card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_silent_card_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_silent_card_lbl.add_theme_font_size_override("font_size", 21)
	_silent_card_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	_silent_card_lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.03, 0.03))
	_silent_card_lbl.add_theme_constant_override("outline_size", 3)
	_silent_card_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_silent_card_panel.add_child(_silent_card_lbl)

	# 3. Anchor-Locked Bottom Dialogue Panel with 136x136 Framed Character Portrait
	_dialogue_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_dialogue_wrap.offset_left = 150
	_dialogue_wrap.offset_right = -150
	_dialogue_wrap.offset_top = -290
	_dialogue_wrap.offset_bottom = -32
	_dialogue_wrap.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_dialogue_wrap)

	_dialogue_panel = _make_gold_panel(Color(0.06, 0.08, 0.13, 0.94), GOLD_BORDER_COLOR, 18, 2, 8)
	_dialogue_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dialogue_wrap.add_child(_dialogue_panel)

	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 22)
	_dialogue_panel.add_child(main_row)

	# Left Portrait Slot (136x136 Framed)
	var portrait_col := VBoxContainer.new()
	portrait_col.alignment = BoxContainer.ALIGNMENT_CENTER
	main_row.add_child(portrait_col)

	_portrait_frame = _make_gold_panel(Color(0.04, 0.05, 0.09, 0.98), GOLD_BORDER_COLOR, 6, 2, 6)
	_portrait_frame.custom_minimum_size = Vector2(PORTRAIT_SIZE + 12, PORTRAIT_SIZE + 12)
	portrait_col.add_child(_portrait_frame)

	_portrait_rect.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_portrait_frame.add_child(_portrait_rect)

	# Right Text & Controls Column
	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 10)
	main_row.add_child(text_col)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	text_col.add_child(header_row)

	_speaker_lbl.add_theme_font_size_override("font_size", 24)
	_speaker_lbl.add_theme_color_override("font_color", GOLD_TEXT_COLOR)
	header_row.add_child(_speaker_lbl)

	_mood_lbl.add_theme_font_size_override("font_size", 18)
	_mood_lbl.add_theme_color_override("font_color", Color(0.78, 0.85, 0.94))
	_mood_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_row.add_child(_mood_lbl)

	_progress_lbl.add_theme_font_size_override("font_size", 18)
	_progress_lbl.add_theme_color_override("font_color", Color(0.88, 0.76, 0.46))
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header_row.add_child(_progress_lbl)

	var header_sep := HSeparator.new()
	header_sep.modulate = Color(0.84, 0.70, 0.42, 0.55)
	text_col.add_child(header_sep)

	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.add_theme_font_size_override("font_size", 24)
	_body_lbl.add_theme_color_override("font_color", IVORY_TEXT_COLOR)
	text_col.add_child(_body_lbl)

	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 12)
	text_col.add_child(footer_row)

	_input_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_input_hint_lbl.add_theme_font_size_override("font_size", 16)
	_input_hint_lbl.add_theme_color_override("font_color", MUTED_TEXT_COLOR)
	footer_row.add_child(_input_hint_lbl)

	_style_gold_button(_next_btn, true)
	_next_btn.pressed.connect(_on_next_pressed)
	footer_row.add_child(_next_btn)

	_style_gold_button(_skip_btn, false)
	_skip_btn.pressed.connect(skip_cutscene)
	footer_row.add_child(_skip_btn)

	# 4. Painted Skin Clear & End Credits Card Overlay
	_credits_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_credits_backdrop.color = Color(0.03, 0.04, 0.07, 0.88)
	_credits_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(_credits_backdrop)

	_credits_card = _make_gold_panel(Color(0.07, 0.07, 0.12, 0.97), Color(0.88, 0.74, 0.44, 0.94), 28, 3, 10)
	_credits_card.anchor_left = 0.5
	_credits_card.anchor_right = 0.5
	_credits_card.anchor_top = 0.5
	_credits_card.anchor_bottom = 0.5
	_credits_card.offset_left = -490
	_credits_card.offset_right = 490
	_credits_card.offset_top = -370
	_credits_card.offset_bottom = 370
	_credits_backdrop.add_child(_credits_card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 14)
	_credits_card.add_child(cv)

	_credits_kicker_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_credits_kicker_lbl.add_theme_font_size_override("font_size", 19)
	_credits_kicker_lbl.add_theme_color_override("font_color", Color(0.92, 0.78, 0.44))
	cv.add_child(_credits_kicker_lbl)

	_credits_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_credits_title_lbl.add_theme_font_size_override("font_size", 34)
	_credits_title_lbl.add_theme_color_override("font_color", GOLD_TEXT_COLOR)
	cv.add_child(_credits_title_lbl)

	_credits_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_credits_subtitle_lbl.add_theme_font_size_override("font_size", 19)
	_credits_subtitle_lbl.add_theme_color_override("font_color", IVORY_TEXT_COLOR)
	cv.add_child(_credits_subtitle_lbl)

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 16)
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_child(stats_row)

	stats_row.add_child(_make_stat_badge(_stat_level_lbl))
	stats_row.add_child(_make_stat_badge(_stat_gold_lbl))
	stats_row.add_child(_make_stat_badge(_stat_spirits_lbl))

	var c_sep1 := HSeparator.new()
	c_sep1.modulate = Color(0.84, 0.70, 0.42, 0.65)
	cv.add_child(c_sep1)

	var credits_box := _make_gold_panel(Color(0.05, 0.06, 0.10, 0.90), Color(0.76, 0.64, 0.40, 0.55), 14, 1, 6)
	credits_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(credits_box)

	_credits_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	credits_box.add_child(_credits_scroll)

	_credits_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_credits_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_credits_body_lbl.add_theme_font_size_override("font_size", 20)
	_credits_body_lbl.add_theme_color_override("font_color", IVORY_TEXT_COLOR)
	_credits_scroll.add_child(_credits_body_lbl)

	var c_sep2 := HSeparator.new()
	c_sep2.modulate = Color(0.84, 0.70, 0.42, 0.55)
	cv.add_child(c_sep2)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 24)
	cv.add_child(btn_row)

	_style_gold_button(_continue_roam_btn, true)
	_continue_roam_btn.custom_minimum_size = Vector2(300, 48)
	_continue_roam_btn.pressed.connect(_on_credits_continue_roam)
	btn_row.add_child(_continue_roam_btn)

	_style_gold_button(_return_title_btn, false)
	_return_title_btn.custom_minimum_size = Vector2(260, 48)
	_return_title_btn.pressed.connect(_on_credits_return_title)
	btn_row.add_child(_return_title_btn)

	_credits_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_credits_hint_lbl.add_theme_font_size_override("font_size", 16)
	_credits_hint_lbl.add_theme_color_override("font_color", MUTED_TEXT_COLOR)
	cv.add_child(_credits_hint_lbl)


func _build_peephole_vignette() -> void:
	_peephole_root.name = "PeepholeLatticeVignette"
	_peephole_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_peephole_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_peephole_root)

	# Layered dark-ink vignette edges around a crystal-clear central viewing window (22%..78% X, 12%..68% Y)
	var outer_ink := Color(0.02, 0.025, 0.04, 0.80)
	var mid_ink := Color(0.04, 0.045, 0.065, 0.44)
	var lattice_bar := Color(0.10, 0.075, 0.055, 0.72)

	# Outer left / right / top / bottom dark-ink bands
	_add_vignette_rect(0.0, 0.0, 0.22, 1.0, outer_ink)
	_add_vignette_rect(0.78, 0.0, 1.0, 1.0, outer_ink)
	_add_vignette_rect(0.22, 0.0, 0.78, 0.12, outer_ink)
	_add_vignette_rect(0.22, 0.68, 0.78, 1.0, outer_ink)

	# Soft inner ink feather strips (leaves central 26%..74% X, 16%..64% Y completely untouched!)
	_add_vignette_rect(0.22, 0.12, 0.26, 0.68, mid_ink)
	_add_vignette_rect(0.74, 0.12, 0.78, 0.68, mid_ink)
	_add_vignette_rect(0.26, 0.12, 0.74, 0.16, mid_ink)
	_add_vignette_rect(0.26, 0.64, 0.74, 0.68, mid_ink)

	# Subtle dark-wood window lattice mullions on outer flanks (reads immediately as torn window lattice)
	_add_vignette_rect(0.11, 0.0, 0.118, 1.0, lattice_bar)
	_add_vignette_rect(0.882, 0.0, 0.89, 1.0, lattice_bar)
	_add_vignette_rect(0.0, 0.38, 0.22, 0.392, lattice_bar)
	_add_vignette_rect(0.78, 0.38, 1.0, 0.392, lattice_bar)

	# Warm trembling amber torn-paper aperture border around the central opening
	_peephole_aperture.anchor_left = 0.22
	_peephole_aperture.anchor_right = 0.78
	_peephole_aperture.anchor_top = 0.12
	_peephole_aperture.anchor_bottom = 0.68
	_peephole_aperture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ap_sb := StyleBoxFlat.new()
	ap_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	ap_sb.border_color = Color(0.96, 0.72, 0.34, 0.72)
	ap_sb.set_border_width_all(3)
	ap_sb.set_corner_radius_all(28)
	ap_sb.shadow_color = Color(0.94, 0.56, 0.20, 0.24)
	ap_sb.shadow_size = 12
	_peephole_aperture.add_theme_stylebox_override("panel", ap_sb)
	_peephole_root.add_child(_peephole_aperture)


func _add_vignette_rect(a_left: float, a_top: float, a_right: float, a_bottom: float, col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.anchor_left = a_left
	r.anchor_top = a_top
	r.anchor_right = a_right
	r.anchor_bottom = a_bottom
	r.color = col
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_peephole_root.add_child(r)
	return r


func _make_stat_badge(target_lbl: Label) -> PanelContainer:
	var pc := _make_gold_panel(Color(0.10, 0.11, 0.18, 0.92), Color(0.84, 0.70, 0.42, 0.72), 10, 1, 6)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_lbl.add_theme_font_size_override("font_size", 20)
	target_lbl.add_theme_color_override("font_color", GOLD_TEXT_COLOR)
	pc.add_child(target_lbl)
	return pc


func is_playing() -> bool:
	return _playing or _credits_open


func play_cutscene(scene_key: String) -> void:
	_credits_open = false
	_credits_backdrop.visible = false

	var script_lines := _StoryDirector.get_cutscene(scene_key)
	if script_lines.is_empty():
		_playing = false
		cutscene_finished.emit(scene_key)
		return

	_current_scene_key = scene_key
	_lines = script_lines
	_line_index = 0
	_visible_chars_f = 0.0
	_last_visible_int = 0
	_blip_cooldown = 0.0
	_last_speaker_id = ""
	_playing = true

	_chapter_banner_lbl.text = _StoryDirector.get_scene_header(scene_key, _locale())
	_peephole_time = 0.0
	_peephole_root.visible = (scene_key == "window_peek_climax")
	_dialogue_wrap.visible = true
	_animate_letterbox(true)
	_refresh_cutscene_line(true)
	_play_ui_tick_safe()


func skip_cutscene() -> void:
	if not _playing:
		return
	_play_ui_tick_safe()
	_finish_cutscene()


func show_epilogue_credits() -> void:
	_playing = false
	_peephole_root.visible = false
	_silent_card_wrap.visible = false
	_dialogue_wrap.visible = false
	_credits_open = true
	_credits_focus_idx = 0

	_top_bar.visible = true
	_bottom_bar.visible = true
	_chapter_banner_lbl.text = _t("◆ 《画皮 · 太原诡夜》完结 ◆", "◆ PAINTED SKIN: TAIYUAN NOCTURNE — CLEAR ◆")
	_animate_letterbox(true)

	_refresh_credits_view()
	_credits_backdrop.visible = true
	_credits_scroll.scroll_vertical = 0

	if _credits_tween != null and _credits_tween.is_valid():
		_credits_tween.kill()
	if _is_reduced_motion() or not is_inside_tree():
		_credits_backdrop.modulate = Color(1, 1, 1, 1)
	else:
		_credits_backdrop.modulate = Color(1, 1, 1, 0)
		_credits_tween = create_tween()
		_credits_tween.tween_property(_credits_backdrop, "modulate:a", 1.0, 0.36)

	_play_boost_chime_safe(2)


func _finish_cutscene() -> void:
	var finished_key := _current_scene_key
	_playing = false
	_current_scene_key = ""
	_lines.clear()
	_peephole_root.visible = false
	_silent_card_wrap.visible = false
	_dialogue_wrap.visible = false
	_animate_letterbox(false)
	cutscene_finished.emit(finished_key)


func _animate_letterbox(open_bars: bool) -> void:
	if _bar_tween != null and _bar_tween.is_valid():
		_bar_tween.kill()

	var target_h: float = TOP_BAR_HEIGHT if open_bars else 0.0
	if open_bars:
		_top_bar.visible = true
		_bottom_bar.visible = true

	if _is_reduced_motion() or not is_inside_tree():
		_set_letterbox_height(target_h)
		if not open_bars:
			_top_bar.visible = false
			_bottom_bar.visible = false
		return

	_bar_tween = create_tween().set_parallel(true)
	_bar_tween.tween_method(_set_letterbox_height, _top_bar.offset_bottom, target_h, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not open_bars:
		_bar_tween.chain().tween_callback(func():
			if not _playing and not _credits_open:
				_top_bar.visible = false
				_bottom_bar.visible = false
		)


func _set_letterbox_height(h: float) -> void:
	var clamped_h := maxf(0.0, h)
	_top_bar.offset_top = 0.0
	_top_bar.offset_bottom = clamped_h
	_bottom_bar.offset_top = -clamped_h
	_bottom_bar.offset_bottom = 0.0
	var alpha := clampf(clamped_h / maxf(1.0, TOP_BAR_HEIGHT), 0.0, 1.0)
	_chapter_banner_lbl.modulate.a = alpha


func _current_entry() -> Dictionary:
	if _lines.is_empty():
		return {}
	return _lines[clampi(_line_index, 0, _lines.size() - 1)]


func _current_line_text() -> String:
	var entry := _current_entry()
	if entry.is_empty():
		return ""
	return str(entry.get("text_zh" if _locale() == "zh" else "text_en", ""))


func _load_portrait_texture(speaker_id: String) -> Texture2D:
	if _portrait_cache.has(speaker_id):
		return _portrait_cache[speaker_id] as Texture2D
	var path := _StoryDirector.get_portrait_path(speaker_id)
	if path.is_empty():
		return null
	var tex: Texture2D = ResourceLoader.load(path) as Texture2D
	if tex != null:
		_portrait_cache[speaker_id] = tex
	return tex


func _refresh_cutscene_line(reset_typewriter: bool) -> void:
	var entry := _current_entry()
	if entry.is_empty():
		return

	var speaker_id := str(entry.get("speaker_id", ""))
	var accent := _StoryDirector.get_speaker_accent_color(speaker_id)
	var speaker_name := str(entry.get("name_zh" if _locale() == "zh" else "name_en", ""))
	var mood_key := str(entry.get("mood", ""))
	var mood_text := _StoryDirector.get_mood_label(mood_key, _locale())

	_speaker_lbl.text = "◆ %s" % speaker_name
	_speaker_lbl.add_theme_color_override("font_color", accent.lerp(GOLD_TEXT_COLOR, 0.38))
	_mood_lbl.text = "[%s]" % mood_text if not mood_text.is_empty() else ""
	_progress_lbl.text = "(%d / %d)" % [_line_index + 1, maxi(1, _lines.size())]

	var portrait_sb := _portrait_frame.get_theme_stylebox("panel") as StyleBoxFlat
	if portrait_sb != null:
		portrait_sb.border_color = accent.lerp(GOLD_BORDER_COLOR, 0.45)

	if speaker_id != _last_speaker_id:
		_last_speaker_id = speaker_id
		_portrait_rect.texture = _load_portrait_texture(speaker_id)
		if _portrait_tween != null and _portrait_tween.is_valid():
			_portrait_tween.kill()
		if not _is_reduced_motion() and is_inside_tree():
			_portrait_rect.modulate = Color(1, 1, 1, 0.25)
			_portrait_tween = create_tween()
			_portrait_tween.tween_property(_portrait_rect, "modulate:a", 1.0, 0.18)
		else:
			_portrait_rect.modulate = Color(1, 1, 1, 1)

	var full_text := _current_line_text()
	if reset_typewriter:
		if _is_reduced_motion():
			_visible_chars_f = float(full_text.length())
		else:
			_visible_chars_f = 0.0
		_last_visible_int = int(_visible_chars_f)

	# Vermilion-Seal Classical Silent Title Tag + eerie BGM duck when silent_card_zh is present
	var card_zh := str(entry.get("silent_card_zh", ""))
	var card_en := str(entry.get("silent_card_en", ""))
	var card_text := card_zh if (_locale() == "zh" or card_en.is_empty()) else card_en
	if not card_text.is_empty():
		_silent_card_lbl.text = "◆ %s ◆" % card_text
		_silent_card_wrap.visible = true
		if reset_typewriter:
			_duck_bgm_for_silence_safe()
			if _silent_card_tween != null and _silent_card_tween.is_valid():
				_silent_card_tween.kill()
			if _is_reduced_motion() or not is_inside_tree():
				_silent_card_wrap.modulate = Color(1, 1, 1, 1)
			else:
				_silent_card_wrap.modulate = Color(1, 1, 1, 0)
				_silent_card_tween = create_tween()
				_silent_card_tween.tween_property(_silent_card_wrap, "modulate:a", 1.0, 0.34).set_trans(Tween.TRANS_SINE)
	else:
		_silent_card_wrap.visible = false

	_body_lbl.text = full_text
	_body_lbl.visible_characters = mini(full_text.length(), int(_visible_chars_f))

	var is_last := _line_index >= _lines.size() - 1
	var is_done_typing := int(_visible_chars_f) >= full_text.length()
	if is_last and is_done_typing:
		_next_btn.text = _t("继续 ◆ 结束", "Finish ◆")
	else:
		_next_btn.text = _t("继续 ◆", "Next ◆")
	_skip_btn.text = _t("跳过", "Skip")
	if _is_mobile_web():
		_input_hint_lbl.text = _t("点击对话框继续", "Tap dialogue to continue")
	else:
		_input_hint_lbl.text = _t(
			"[Enter / Space / E / A] 继续   ·   [Esc / B] 跳过剧情",
			"[Enter / Space / E / A] Next   ·   [Esc / B] Skip"
		)


func _refresh_credits_view() -> void:
	_credits_kicker_lbl.text = _t("◆ 聊斋志异 · 全剧终 ◆", "◆ LIAOZHAI TALE COMPLETE ◆")
	_credits_title_lbl.text = _t("《画皮 · 太原诡夜》完结", "PAINTED SKIN: TAIYUAN NOCTURNE — CLEAR")
	_credits_subtitle_lbl.text = _t(
		"画皮灰飞烟灭，奇丐还心续命，太原城终迎破晓晨光",
		"The painted skin turns to ash, the Mad Beggar restores the heart, and dawn breaks over Taiyuan."
	)

	var lv: int = 1
	var gold_amt: int = 0
	var defeated_count: int = 0
	if GameState != null:
		lv = GameState.get_party_level()
		gold_amt = GameState.gold
		var road_arr: Variant = GameState.get("defeated_road_enemies")
		if typeof(road_arr) == TYPE_ARRAY:
			defeated_count = (road_arr as Array).size()
		defeated_count += (1 if GameState.boss_defeated else 0)

	_stat_level_lbl.text = _t("◆ 队伍等级 Lv.%d" % lv, "◆ Party Level Lv.%d" % lv)
	_stat_gold_lbl.text = _t("◆ 所持文钱 %d文" % gold_amt, "◆ Cash %d Wen" % gold_amt)
	_stat_spirits_lbl.text = _t("◆ 伏魔降妖 %d 尊" % defeated_count, "◆ Demons Exorcised %d" % defeated_count)

	var credits_lines := _StoryDirector.get_credits_lines(_locale())
	_credits_body_lbl.text = "\n".join(credits_lines)

	var roam_prefix := "◆ " if _credits_focus_idx == 0 else ""
	var title_prefix := "◆ " if _credits_focus_idx == 1 else ""
	_continue_roam_btn.text = roam_prefix + _t("继续自由探索", "Continue Free Roam")
	_return_title_btn.text = title_prefix + _t("返回标题", "Return to Title")
	_style_gold_button(_continue_roam_btn, _credits_focus_idx == 0)
	_style_gold_button(_return_title_btn, _credits_focus_idx == 1)

	_credits_hint_lbl.text = _t(
		"A / D 或 方向键切换   ·   Enter / Space / A 确认   ·   Esc / B 继续自由探索",
		"A / D or Arrows Select   ·   Enter / Space / A Confirm   ·   Esc / B Continue Roam"
	)


func _on_next_pressed() -> void:
	if not _playing:
		return
	var full_text := _current_line_text()
	if int(_visible_chars_f) < full_text.length():
		_visible_chars_f = float(full_text.length())
		_last_visible_int = full_text.length()
		_refresh_cutscene_line(false)
		return
	if _line_index < _lines.size() - 1:
		_line_index += 1
		_play_ui_tick_safe()
		_refresh_cutscene_line(true)
	else:
		_play_ui_tick_safe()
		_finish_cutscene()


func _on_credits_continue_roam() -> void:
	if not _credits_open:
		return
	_credits_open = false
	_credits_backdrop.visible = false
	_animate_letterbox(false)
	_play_ui_tick_safe()
	credits_continue_roam.emit()


func _on_credits_return_title() -> void:
	if not _credits_open:
		return
	_credits_open = false
	_credits_backdrop.visible = false
	_animate_letterbox(false)
	_play_ui_tick_safe()
	credits_return_title.emit()


func _process(delta: float) -> void:
	if _nav_timer > 0.0:
		_nav_timer = maxf(0.0, _nav_timer - delta)
	if _blip_cooldown > 0.0:
		_blip_cooldown = maxf(0.0, _blip_cooldown - delta)

	if _playing:
		if _peephole_root.visible and not _is_reduced_motion():
			_peephole_time += delta
			var tremble := sin(_peephole_time * 5.2) * 0.14 + sin(_peephole_time * 13.7) * 0.06
			var ap_sb := _peephole_aperture.get_theme_stylebox("panel") as StyleBoxFlat
			if ap_sb != null:
				ap_sb.border_color = Color(0.96, 0.72 + tremble * 0.18, 0.34, clampf(0.68 + tremble, 0.48, 0.90))
		var full_text := _current_line_text()
		var target_len := full_text.length()
		if int(_visible_chars_f) < target_len:
			_visible_chars_f = minf(float(target_len), _visible_chars_f + TYPEWRITER_CPS * delta)
			var cur_int := int(_visible_chars_f)
			_body_lbl.visible_characters = cur_int
			if cur_int > _last_visible_int:
				if cur_int - _last_visible_int >= 3 or cur_int == target_len:
					_last_visible_int = cur_int
					if _blip_cooldown <= 0.0 and cur_int < target_len:
						_play_ui_tick_safe()
						_blip_cooldown = BLIP_INTERVAL
			if cur_int >= target_len:
				_refresh_cutscene_line(false)

	if _credits_open and _nav_timer <= 0.0:
		var axis := Input.get_axis("move_left", "move_right")
		if axis < -0.55 and _credits_focus_idx != 0:
			_credits_focus_idx = 0
			_nav_timer = NAV_COOLDOWN
			_play_ui_tick_safe()
			_refresh_credits_view()
		elif axis > 0.55 and _credits_focus_idx != 1:
			_credits_focus_idx = 1
			_nav_timer = NAV_COOLDOWN
			_play_ui_tick_safe()
			_refresh_credits_view()


func _input(event: InputEvent) -> void:
	if not is_playing():
		return

	var is_advance: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")
	var is_cancel: bool = event.is_action_pressed("ui_cancel")
	var is_left: bool = event.is_action_pressed("move_left") or event.is_action_pressed("ui_left")
	var is_right: bool = event.is_action_pressed("move_right") or event.is_action_pressed("ui_right")

	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER or kev.keycode == KEY_SPACE or kev.keycode == KEY_E:
				is_advance = true
			elif kev.keycode == KEY_ESCAPE:
				is_cancel = true
			elif kev.keycode == KEY_A or kev.keycode == KEY_LEFT:
				is_left = true
			elif kev.keycode == KEY_D or kev.keycode == KEY_RIGHT:
				is_right = true
	elif event is InputEventJoypadButton:
		var jev := event as InputEventJoypadButton
		if jev.pressed:
			if jev.button_index == JOY_BUTTON_A:
				is_advance = true
			elif jev.button_index == JOY_BUTTON_B:
				is_cancel = true
			elif jev.button_index == JOY_BUTTON_DPAD_LEFT:
				is_left = true
			elif jev.button_index == JOY_BUTTON_DPAD_RIGHT:
				is_right = true

	if _playing:
		# Mobile/Pointer: tap anywhere on dialogue panel (excluding Skip / Next buttons) to advance cleanly
		if event is InputEventScreenTouch:
			var tev := event as InputEventScreenTouch
			if tev.pressed and _dialogue_panel != null and _dialogue_panel.get_global_rect().has_point(tev.position):
				if not _skip_btn.get_global_rect().has_point(tev.position) and not _next_btn.get_global_rect().has_point(tev.position):
					var now_ms := Time.get_ticks_msec()
					if now_ms - _last_pointer_advance_ms >= 140:
						_last_pointer_advance_ms = now_ms
						get_viewport().set_input_as_handled()
						_on_next_pressed()
						return
		elif event is InputEventMouseButton:
			var mev := event as InputEventMouseButton
			if mev.pressed and mev.button_index == MOUSE_BUTTON_LEFT and _dialogue_panel != null and _dialogue_panel.get_global_rect().has_point(mev.position):
				if not _skip_btn.get_global_rect().has_point(mev.position) and not _next_btn.get_global_rect().has_point(mev.position):
					var now_ms := Time.get_ticks_msec()
					if now_ms - _last_pointer_advance_ms >= 140:
						_last_pointer_advance_ms = now_ms
						get_viewport().set_input_as_handled()
						_on_next_pressed()
						return
		if is_cancel:
			get_viewport().set_input_as_handled()
			skip_cutscene()
			return
		if is_advance:
			get_viewport().set_input_as_handled()
			_on_next_pressed()
			return
		return

	if _credits_open:
		if is_cancel:
			get_viewport().set_input_as_handled()
			_on_credits_continue_roam()
			return
		if is_left and _credits_focus_idx != 0:
			get_viewport().set_input_as_handled()
			_credits_focus_idx = 0
			_play_ui_tick_safe()
			_refresh_credits_view()
			return
		if is_right and _credits_focus_idx != 1:
			get_viewport().set_input_as_handled()
			_credits_focus_idx = 1
			_play_ui_tick_safe()
			_refresh_credits_view()
			return
		if is_advance:
			get_viewport().set_input_as_handled()
			if _credits_focus_idx == 0:
				_on_credits_continue_roam()
			else:
				_on_credits_return_title()
			return


func _locale() -> String:
	if GameState != null:
		return GameState.locale
	return "zh"


func _t(zh: String, en: String) -> String:
	if GameState != null:
		return GameState.t(zh, en)
	return zh


func _is_reduced_motion() -> bool:
	if GameState != null:
		return GameState.reduced_motion
	return false


func _play_ui_tick_safe() -> void:
	if AudioSynth != null:
		AudioSynth.play_ui_tick()


func _play_boost_chime_safe(level: int) -> void:
	if AudioSynth != null:
		AudioSynth.play_boost_chime(level)


func _duck_bgm_for_silence_safe() -> void:
	if AdaptiveBGM != null and AdaptiveBGM.has_method("duck_for_impact"):
		AdaptiveBGM.duck_for_impact(1.6, -18.0)
