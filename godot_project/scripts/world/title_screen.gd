class_name TitleScreenScene
extends Node3D
## Painted Skin: Taiyuan Nocturne — Live-3D HD-2D Rainy Taiyuan Title Screen
## Features Ming-Qing Bell Tower, Scholar's Study Pavilion, Arched Stone Bridge over misty canal,
## GothicRainAtmosphere, Tilt-Shift Bokeh HD2DCameraRig, and Dark-Slate + Vermilion-Gold Title Crest.

signal start_new_game
signal continue_game
signal locale_toggled

const NAV_COOLDOWN: float = 0.18

var _camera_rig: HD2DCameraRig
var _camera_anchor := Node3D.new()
var _atmo: GothicRainAtmosphere
var _elapsed: float = 0.0
var _capture_frozen: bool = false

# UI nodes
var _ui_layer := CanvasLayer.new()
var _root := Control.new()
var _crest_panel: PanelContainer
var _menu_wrap: PanelContainer
var _ribbon_lbl := Label.new()
var _title_lbl := Label.new()
var _subtitle_lbl := Label.new()
var _menu_vbox := VBoxContainer.new()
var _footer_lbl := Label.new()

var _menu_actions: Array[String] = []
var _menu_buttons: Array[Button] = []
var _selected_idx: int = 0
var _nav_timer: float = 0.0

var _btn_normal_style: StyleBoxFlat
var _btn_selected_style: StyleBoxFlat
var _btn_hover_style: StyleBoxFlat


func _ready() -> void:
	_build_diorama()
	_init_ui_styles()
	_build_ui()
	refresh_ui()
	if AdaptiveBGM != null and AdaptiveBGM.has_method("set_mood"):
		AdaptiveBGM.set_mood("title")


func _is_reduced_motion() -> bool:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "reduced_motion" in gs:
		return bool(gs.get("reduced_motion"))
	return false


func _is_mobile_web() -> bool:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "is_mobile_web" in gs:
		return bool(gs.get("is_mobile_web"))
	return false


func _t(zh: String, en: String) -> String:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and gs.has_method("t"):
		return str(gs.call("t", zh, en))
	return zh


func _get_locale() -> String:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "locale" in gs:
		return str(gs.get("locale"))
	return "zh"


func _has_save_file() -> bool:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null:
		if gs.has_method("has_save_file"):
			return bool(gs.call("has_save_file"))
		if gs.has_method("has_save"):
			return bool(gs.call("has_save"))
		if "SAVE_PATH" in gs:
			return FileAccess.file_exists(str(gs.get("SAVE_PATH")))
	return (
		FileAccess.file_exists("user://painted_skin_save_0.json")
		or FileAccess.file_exists("user://taiyuan_save_0.json")
		or FileAccess.file_exists("user://save_0.json")
	)


func _build_diorama() -> void:
	var is_mob := _is_mobile_web()
	# 1. Atmospheric Gothic Rainy Dusk WorldEnvironment (Gurney muted ink-slate gamut + warm lantern accents)
	var we := HD2DSceneHelpers.build_hd2d_environment(false)
	if is_mob:
		we.environment.glow_enabled = false
		we.environment.fog_enabled = false
		we.environment.ambient_light_energy = 0.66
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.name = "MoonlightKey"
	moon.light_color = Color(0.76, 0.80, 0.86)
	moon.light_energy = 0.78
	moon.shadow_enabled = not is_mob
	moon.rotation_degrees = Vector3(-44.0, 32.0, 0.0)
	add_child(moon)

	# Distant misty mountain & moonlit pagoda horizon panorama
	add_child(HD2DSceneHelpers.spawn_horizon_backdrop(
		"res://assets/textures/hd2d/bg_night_horizon.png",
		Vector3(0.0, 7.2, -23.5),
		Vector2(48.0, 26.0)
	))

	# 2. Split Matte Rain-Slick Flagstone Plazas cleanly around the visible recessed canal (x in [-3.4, +0.6])
	var west_stone_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(3.2, 6.0, 1.0))
	west_stone_mat.albedo_color = Color(0.76, 0.80, 0.88)
	var west_bank := MeshInstance3D.new()
	west_bank.name = "TitleWestBankPlaza"
	var wbm := PlaneMesh.new()
	wbm.size = Vector2(12.6, 28.0)
	west_bank.mesh = wbm
	west_bank.position = Vector3(-9.7, 0.0, 0.0)
	west_bank.material_override = west_stone_mat
	add_child(west_bank)

	var east_stone_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(3.9, 6.0, 1.0))
	east_stone_mat.albedo_color = Color(0.76, 0.80, 0.88)
	var east_courtyard := MeshInstance3D.new()
	east_courtyard.name = "TitleEastCourtyardPlaza"
	var ecm := PlaneMesh.new()
	ecm.size = Vector2(15.4, 28.0)
	east_courtyard.mesh = ecm
	east_courtyard.position = Vector3(8.3, 0.0, 0.0)
	east_courtyard.material_override = east_stone_mat
	add_child(east_courtyard)

	# Outer damp grass flanks
	var grass_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(4, 10, 1))
	grass_mat.albedo_color = Color(0.60, 0.68, 0.62)
	for gx in [-11.5, 11.5]:
		var bank := MeshInstance3D.new()
		var bm := PlaneMesh.new()
		bm.size = Vector2(9.0, 26.0)
		bank.mesh = bm
		bank.material_override = grass_mat
		bank.position = Vector3(gx, 0.02, -1.0)
		add_child(bank)

	# 3. Dark Sunken Canal Bed + Visible Recessed Shimmering Canal (y = -0.22) + Stone Embankment Retaining Walls
	var canal_bed := MeshInstance3D.new()
	canal_bed.name = "TitleCanalBed"
	var bed_m := PlaneMesh.new()
	bed_m.size = Vector2(4.4, 28.0)
	canal_bed.mesh = bed_m
	canal_bed.position = Vector3(-1.4, -0.44, 0.0)
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_color = Color(0.03, 0.05, 0.08)
	bed_mat.roughness = 0.98
	bed_mat.metallic = 0.0
	canal_bed.material_override = bed_mat
	add_child(canal_bed)

	var canal := MeshInstance3D.new()
	canal.name = "MistyCanal"
	var c_mesh := PlaneMesh.new()
	c_mesh.size = Vector2(4.4, 28.0)
	canal.mesh = c_mesh
	canal.position = Vector3(-1.4, -0.22, 0.0)
	var water_shader := ResourceLoader.load("res://shaders/hd2d_water.gdshader") as Shader
	if water_shader != null:
		var wmat := ShaderMaterial.new()
		wmat.shader = water_shader
		wmat.set_shader_parameter("deep_color", Color(0.05, 0.09, 0.16, 0.95))
		wmat.set_shader_parameter("shallow_color", Color(0.10, 0.18, 0.27, 0.95))
		wmat.set_shader_parameter("foam_color", Color(0.36, 0.62, 0.68, 0.95))
		wmat.set_shader_parameter("lantern_reflect_color", Color(1.0, 0.70, 0.34, 1.0))
		wmat.set_shader_parameter("pixel_steps", 56.0)
		canal.material_override = wmat
	add_child(canal)

	var wall_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(0.5, 10.0, 1.0))
	wall_mat.albedo_color = Color(0.54, 0.59, 0.68)
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(0.32, 0.44, 28.0)
	for wall_spec in [["TitleCanalEmbankmentWest", -3.45], ["TitleCanalEmbankmentEast", 0.65]]:
		var wall := MeshInstance3D.new()
		wall.name = str(wall_spec[0])
		wall.mesh = wall_mesh
		wall.material_override = wall_mat
		wall.position = Vector3(float(wall_spec[1]), -0.14, 0.0)
		add_child(wall)

	# 4. Ming-Qing Hero Landmarks (Bell Tower, Study Pavilion, Arched Stone Bridge at scale 1.0)
	var tower := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_bell_tower.glb", Vector3(1.12, 1.12, 1.12))
	tower.name = "TaiyuanBellTower"
	tower.position = Vector3(-6.2, 0.0, -4.6)
	add_child(tower)

	var pavilion := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_teahouse_inn.glb", Vector3(1.10, 1.10, 1.10))
	pavilion.name = "ScholarStudyPavilion"
	pavilion.position = Vector3(5.2, 0.0, -3.4)
	pavilion.rotation_degrees.y = -12.0
	add_child(pavilion)

	var bridge := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_stone_bridge.glb", Vector3.ONE)
	bridge.name = "TaiyuanStoneBridge"
	bridge.position = Vector3(-1.4, 0.0, 1.5)
	add_child(bridge)

	var market_stall := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_market_stall.glb", Vector3.ONE)
	market_stall.name = "TitleMarketStall"
	market_stall.position = Vector3(7.6, 0.0, 2.2)
	market_stall.rotation_degrees.y = -26.0
	add_child(market_stall)

	# 5. Outer Bokeh Cypress & Crimson-Plum Trees (framing edges cleanly)
	var tree_placements := [
		["pine", Vector3(-9.4, 0.0, -1.6), 1.18, 18.0],
		["maple", Vector3(9.0, 0.0, 1.8), 1.12, 30.0],
		["pine", Vector3(9.6, 0.0, -5.2), 1.24, -15.0],
	] if is_mob else [
		["pine", Vector3(-9.4, 0.0, -1.6), 1.18, 18.0],
		["maple", Vector3(-8.8, 0.0, 3.6), 1.08, -24.0],
		["pine", Vector3(-8.4, 0.0, -7.2), 1.25, 42.0],
		["maple", Vector3(9.0, 0.0, 1.8), 1.12, 30.0],
		["pine", Vector3(9.6, 0.0, -5.2), 1.24, -15.0],
		["maple", Vector3(1.2, 0.0, -8.2), 1.15, 65.0],
	]
	for tp in tree_placements:
		var path := "res://assets/models/hd2d_tree_pine.glb" if tp[0] == "pine" else "res://assets/models/hd2d_tree_maple.glb"
		var sc: float = float(tp[2])
		var tree := HD2DSceneHelpers.load_glb_matte(path, Vector3(sc, sc, sc))
		tree.position = tp[1]
		tree.rotation_degrees.y = float(tp[3])
		add_child(tree)

	# 6. Sculpted Eastern Stone Lanterns & Warm Gothic Light Pools (clear of bridge ramps & canal!)
	var lantern_coords := [
		Vector3(-5.35, 0.0, 2.35),
		Vector3(2.55, 0.0, 2.35),
		Vector3(3.4, 0.0, -0.4),
		Vector3(-4.2, 0.0, -3.0),
	]
	for lp in lantern_coords:
		add_child(_build_stone_lantern_prop(lp, 1.0, not is_mob))

	# Warm study window, bridge & tower belfry glows (mobile caps to 1 broad warm OmniLight3D for 60fps!)
	if is_mob:
		add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(1.8, 3.2, 0.2), Color(1.0, 0.62, 0.28), 2.8, 13.5, false))
	else:
		add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(5.0, 2.2, -1.0), Color(1.0, 0.62, 0.28), 3.0, 9.0, true))
		add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(-6.2, 5.4, -4.2), Color(0.98, 0.42, 0.24), 2.8, 10.5, false))
		add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(-1.4, 2.2, 1.5), Color(1.0, 0.54, 0.26), 2.6, 8.4, true))

	# 2 Volumetric Light Shafts (desktop only: avoids large transparent overdraw on mobile TBDR GPUs)
	if not is_mob:
		var study_beam := HD2DSceneHelpers.spawn_volumetric_beam(
			Vector3(4.6, 2.9, -1.0),
			Color(1.0, 0.68, 0.30, 0.14),
			0.38,
			2.5,
			5.8,
			Vector3(14.0, 0.0, -20.0)
		)
		study_beam.name = "TitleStudyVolumetricBeam"
		add_child(study_beam)

		var bridge_beam := HD2DSceneHelpers.spawn_volumetric_beam(
			Vector3(-1.4, 4.2, 1.2),
			Color(0.68, 0.80, 0.98, 0.10),
			0.55,
			3.1,
			8.4,
			Vector3(10.0, 0.0, 16.0)
		)
		bridge_beam.name = "TitleBridgeMoonbeam"
		add_child(bridge_beam)

	# 7. Unobstructed Hero Cameos flanking the centered menu on East Courtyard & West Bank
	var wang := HD2DAnimatedActor.create_from_frames("res://assets/sprites/animated/wang_sheng_frames.tres", 0.0088, 2.20)
	wang.name = "TitleWangSheng"
	wang.position = Vector3(3.6, 0.0, 3.15)
	wang.set_facing_dir8("sw", "idle", true)
	add_child(wang)

	var chen := HD2DAnimatedActor.create_from_frames("res://assets/sprites/animated/lady_chen_frames.tres", 0.0088, 2.20)
	chen.name = "TitleLadyChen"
	chen.position = Vector3(-5.6, 0.0, 3.65)
	chen.set_facing_dir8("se", "idle", true)
	add_child(chen)

	# 8. Gothic Rain & Lantern Embers Atmosphere
	_atmo = GothicRainAtmosphere.new()
	_atmo.name = "TitleRainAtmosphere"
	add_child(_atmo)
	_atmo.setup_biome("title", Vector3(-11.5, 0.0, -9.5), Vector3(11.5, 8.2, 7.5))

	# 9. HD-2D Telephoto Miniature Camera Rig (-26 deg pitch, FOV 24.5, Bokeh DoF)
	_camera_anchor.name = "TitleCameraAnchor"
	_camera_anchor.position = Vector3(0.0, 1.0, -0.8)
	add_child(_camera_anchor)

	_camera_rig = HD2DCameraRig.new()
	_camera_rig.name = "TitleCameraRig"
	_camera_rig.target = _camera_anchor
	_camera_rig.pitch_degrees = -26.0
	_camera_rig.default_fov = 24.5
	_camera_rig.distance = 22.8
	_camera_rig.focus_height = 1.0
	_camera_rig.blur_amount = 0.075
	_camera_rig.follow_bounds = Rect2(-10.0, -10.0, 20.0, 20.0)
	add_child(_camera_rig)


func _build_stone_lantern_prop(pos: Vector3, scale_val: float = 1.0, add_light: bool = true) -> Node3D:
	var post_root := Node3D.new()
	post_root.position = pos

	var lantern_glb := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_stone_lantern_prop.glb",
		Vector3(scale_val, scale_val, scale_val)
	)
	lantern_glb.name = "TitleStoneLanternMesh"
	post_root.add_child(lantern_glb)

	if add_light:
		post_root.add_child(HD2DSceneHelpers.make_warm_lantern_light(
			Vector3(0.0, 1.62 * scale_val, 0.0),
			Color(1.0, 0.54, 0.26),
			2.35,
			7.2,
			false
		))
	return post_root


func _init_ui_styles() -> void:
	_btn_normal_style = StyleBoxFlat.new()
	_btn_normal_style.bg_color = Color(0.08, 0.10, 0.16, 0.84)
	_btn_normal_style.border_color = Color(0.76, 0.56, 0.32, 0.72)
	_btn_normal_style.set_border_width_all(2)
	_btn_normal_style.set_corner_radius_all(6)
	_btn_normal_style.set_content_margin_all(12)

	_btn_hover_style = StyleBoxFlat.new()
	_btn_hover_style.bg_color = Color(0.16, 0.12, 0.14, 0.94)
	_btn_hover_style.border_color = Color(0.95, 0.68, 0.36, 0.94)
	_btn_hover_style.set_border_width_all(2)
	_btn_hover_style.set_corner_radius_all(6)
	_btn_hover_style.set_content_margin_all(12)

	_btn_selected_style = StyleBoxFlat.new()
	_btn_selected_style.bg_color = Color(0.24, 0.11, 0.12, 0.96)
	_btn_selected_style.border_color = Color(0.98, 0.78, 0.38, 1.0)
	_btn_selected_style.set_border_width_all(3)
	_btn_selected_style.set_corner_radius_all(6)
	_btn_selected_style.set_content_margin_all(12)


func _build_ui() -> void:
	_ui_layer.name = "TitleUILayer"
	_ui_layer.layer = 15
	add_child(_ui_layer)

	_root.name = "TitleUIRoot"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_layer.add_child(_root)

	# Subtle top/bottom vignette scrims for high-contrast calligraphy legibility
	var top_vignette := ColorRect.new()
	top_vignette.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_vignette.offset_bottom = 110
	top_vignette.color = Color(0.03, 0.04, 0.08, 0.42)
	top_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(top_vignette)

	var bot_vignette := ColorRect.new()
	bot_vignette.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_vignette.offset_top = -96
	bot_vignette.color = Color(0.03, 0.04, 0.08, 0.56)
	bot_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bot_vignette)

	# 1. Ornate Dark-Slate + Vermilion-Gold Title Crest (Upper-Center Anchor-Locked)
	_crest_panel = PanelContainer.new()
	var crest_sb := StyleBoxFlat.new()
	crest_sb.bg_color = Color(0.06, 0.08, 0.13, 0.84)
	crest_sb.border_color = Color(0.86, 0.54, 0.28, 0.92)
	crest_sb.set_border_width_all(3)
	crest_sb.set_corner_radius_all(8)
	crest_sb.content_margin_left = 42
	crest_sb.content_margin_right = 42
	crest_sb.content_margin_top = 24
	crest_sb.content_margin_bottom = 24
	crest_sb.shadow_color = Color(0.02, 0.02, 0.05, 0.65)
	crest_sb.shadow_size = 0 if _is_mobile_web() else 18
	_crest_panel.add_theme_stylebox_override("panel", crest_sb)
	_crest_panel.anchor_left = 0.5
	_crest_panel.anchor_right = 0.5
	_crest_panel.anchor_top = 0.0
	_crest_panel.anchor_bottom = 0.0
	_crest_panel.offset_left = -460
	_crest_panel.offset_right = 460
	_crest_panel.offset_top = 74
	_crest_panel.offset_bottom = 320
	_root.add_child(_crest_panel)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 10)
	_crest_panel.add_child(cv)

	_ribbon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ribbon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ribbon_lbl.add_theme_font_size_override("font_size", 21)
	_ribbon_lbl.add_theme_color_override("font_color", Color(0.92, 0.42, 0.30))
	_ribbon_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08))
	_ribbon_lbl.add_theme_constant_override("outline_size", 4)
	cv.add_child(_ribbon_lbl)

	var rule_top := ColorRect.new()
	rule_top.custom_minimum_size = Vector2(0, 2)
	rule_top.color = Color(0.86, 0.62, 0.32, 0.70)
	cv.add_child(rule_top)

	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.add_theme_font_size_override("font_size", 58)
	_title_lbl.add_theme_color_override("font_color", Color(0.99, 0.88, 0.56))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.16, 0.05, 0.06))
	_title_lbl.add_theme_constant_override("outline_size", 8)
	cv.add_child(_title_lbl)

	var rule_bot := ColorRect.new()
	rule_bot.custom_minimum_size = Vector2(0, 2)
	rule_bot.color = Color(0.84, 0.34, 0.24, 0.72)
	cv.add_child(rule_bot)

	_subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_lbl.add_theme_font_size_override("font_size", 22)
	_subtitle_lbl.add_theme_color_override("font_color", Color(0.90, 0.88, 0.80))
	_subtitle_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.08))
	_subtitle_lbl.add_theme_constant_override("outline_size", 4)
	cv.add_child(_subtitle_lbl)

	# 2. Lower-Center Clickable + Keyboard + Gamepad Button Menu
	_menu_wrap = PanelContainer.new()
	var menu_sb := StyleBoxFlat.new()
	menu_sb.bg_color = Color(0.05, 0.07, 0.12, 0.76)
	menu_sb.border_color = Color(0.82, 0.62, 0.34, 0.75)
	menu_sb.set_border_width_all(2)
	menu_sb.set_corner_radius_all(8)
	menu_sb.set_content_margin_all(18)
	_menu_wrap.add_theme_stylebox_override("panel", menu_sb)
	_menu_wrap.anchor_left = 0.5
	_menu_wrap.anchor_right = 0.5
	_menu_wrap.anchor_top = 1.0
	_menu_wrap.anchor_bottom = 1.0
	_menu_wrap.offset_left = -240
	_menu_wrap.offset_right = 240
	_menu_wrap.offset_top = -356
	_menu_wrap.offset_bottom = -84
	_root.add_child(_menu_wrap)

	_menu_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_menu_vbox.add_theme_constant_override("separation", 12)
	_menu_wrap.add_child(_menu_vbox)

	# 3. Bottom Control Hint Footer
	_footer_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_footer_lbl.offset_left = 18
	_footer_lbl.offset_right = -18
	_footer_lbl.offset_top = -56
	_footer_lbl.offset_bottom = -18
	_footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_footer_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer_lbl.add_theme_font_size_override("font_size", 18)
	_footer_lbl.add_theme_color_override("font_color", Color(0.86, 0.82, 0.70))
	_footer_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.07))
	_footer_lbl.add_theme_constant_override("outline_size", 4)
	_root.add_child(_footer_lbl)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_responsive_layout):
		vp.size_changed.connect(_update_responsive_layout)


func _update_responsive_layout() -> void:
	var vp := get_viewport()
	if vp == null or _crest_panel == null or _menu_wrap == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var vp_w: float = vp_sz.x
	var vp_h: float = vp_sz.y
	var is_mob := _is_mobile_web()
	var is_narrow := vp_w < 960.0
	var is_portrait := vp_w < vp_h
	var is_zh := _get_locale() == "zh"

	if not is_mob and vp_w >= 1024.0:
		# Desktop 1920x1080 — 100% preserved
		var crest_sb := _crest_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if crest_sb != null:
			crest_sb.content_margin_left = 42
			crest_sb.content_margin_right = 42
			crest_sb.content_margin_top = 24
			crest_sb.content_margin_bottom = 24
		_crest_panel.offset_left = -460.0
		_crest_panel.offset_right = 460.0
		_crest_panel.offset_top = 74.0
		_crest_panel.offset_bottom = 320.0
		_ribbon_lbl.add_theme_font_size_override("font_size", 21)
		_title_lbl.add_theme_font_size_override("font_size", 58 if is_zh else 40)
		_subtitle_lbl.add_theme_font_size_override("font_size", 22)

		_menu_wrap.offset_left = -240.0
		_menu_wrap.offset_right = 240.0
		_menu_wrap.offset_top = -356.0
		_menu_wrap.offset_bottom = -84.0
		for btn in _menu_buttons:
			btn.custom_minimum_size = Vector2(400.0, 52.0)
			btn.add_theme_font_size_override("font_size", 23)
		_footer_lbl.offset_top = -56.0
		_footer_lbl.offset_bottom = -18.0
		_footer_lbl.text = _t(
			"W/S 或 方向键 选择   ·   Enter / E / 鼠标点击 确认   ·   支持手柄操作",
			"W/S or Arrows Select   ·   Enter / E / Click Confirm   ·   Controller Supported"
		)
		return

	# Responsive Mobile Portrait & Landscape Title Layout (zero horizontal clipping!)
	var crest_w := minf(vp_w - 36.0, 860.0)
	var crest_sb := _crest_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if crest_sb != null:
		crest_sb.content_margin_left = 20 if is_narrow else 34
		crest_sb.content_margin_right = 20 if is_narrow else 34
		crest_sb.content_margin_top = 18 if is_narrow else 20
		crest_sb.content_margin_bottom = 18 if is_narrow else 20
	_crest_panel.offset_left = -crest_w * 0.5
	_crest_panel.offset_right = crest_w * 0.5
	var top_y := 86.0 if is_portrait else 24.0
	var crest_h := 228.0 if is_portrait else 192.0
	_crest_panel.offset_top = top_y
	_crest_panel.offset_bottom = top_y + crest_h

	_ribbon_lbl.add_theme_font_size_override("font_size", 18 if is_narrow else 20)
	_title_lbl.add_theme_font_size_override("font_size", (42 if is_zh else 28) if is_narrow else (50 if is_zh else 34))
	_subtitle_lbl.add_theme_font_size_override("font_size", 18 if is_narrow else 20)

	var menu_w := minf(vp_w - 48.0, 440.0)
	var btn_h := 60.0
	var btn_w := maxf(200.0, menu_w - 40.0)
	for btn in _menu_buttons:
		btn.custom_minimum_size = Vector2(btn_w, btn_h)
		btn.add_theme_font_size_override("font_size", 24 if is_narrow else 22)

	var btn_count := maxi(1, _menu_buttons.size())
	var menu_h := float(btn_count) * btn_h + float(maxi(0, btn_count - 1)) * 12.0 + 42.0
	var bottom_pad := 96.0 if is_portrait else 62.0
	_menu_wrap.offset_left = -menu_w * 0.5
	_menu_wrap.offset_right = menu_w * 0.5
	_menu_wrap.offset_bottom = -bottom_pad
	_menu_wrap.offset_top = -(bottom_pad + menu_h)

	_footer_lbl.offset_top = -70.0 if is_portrait else -48.0
	_footer_lbl.offset_bottom = -22.0 if is_portrait else -10.0
	_footer_lbl.text = _t(
		"点击按钮开始旅程 · 支持竖屏/横屏触控",
		"Tap a button to begin · Portrait & Landscape Touch"
	)


func refresh_ui() -> void:
	var is_zh := _get_locale() == "zh"
	_ribbon_lbl.text = "◆ 蒲松龄《聊斋志异》改编 ◆" if is_zh else "◆ ADAPTED FROM PU SONGLING'S LIAOZHAI ◆"
	_title_lbl.text = "画 皮 · 太 原 诡 夜" if is_zh else "PAINTED SKIN: TAIYUAN NOCTURNE"
	_title_lbl.add_theme_font_size_override("font_size", 58 if is_zh else 40)
	_subtitle_lbl.text = "HD-2D 东方志怪回合制 RPG · 完整剧情篇" if is_zh else "HD-2D Eastern Gothic Turn-Based RPG · Complete Story"

	_footer_lbl.text = _t(
		"W/S 或 方向键 选择   ·   Enter / E / 鼠标点击 确认   ·   支持手柄操作",
		"W/S or Arrows Select   ·   Enter / E / Click Confirm   ·   Controller Supported"
	)

	var desired_actions: Array[String] = ["new"]
	if _has_save_file():
		desired_actions.append("continue")
	desired_actions.append("locale")
	if not OS.has_feature("web"):
		desired_actions.append("quit")

	if desired_actions != _menu_actions:
		_menu_actions = desired_actions
		for c in _menu_vbox.get_children():
			c.queue_free()
		_menu_buttons.clear()
		for i in range(_menu_actions.size()):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(400, 52)
			btn.focus_mode = Control.FOCUS_NONE
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.add_theme_font_size_override("font_size", 23)
			var idx := i
			btn.mouse_entered.connect(func() -> void:
				if _selected_idx != idx:
					_selected_idx = idx
					_sync_menu_visuals()
					if AudioSynth != null:
						AudioSynth.play_ui_tick()
			)
			btn.pressed.connect(func() -> void:
				_selected_idx = idx
				_sync_menu_visuals()
				_activate_selected()
			)
			_menu_vbox.add_child(btn)
			_menu_buttons.append(btn)

	if _menu_actions.size() > 0:
		_selected_idx = clampi(_selected_idx, 0, _menu_actions.size() - 1)
	_sync_menu_visuals()
	_update_responsive_layout()


func _sync_menu_visuals() -> void:
	for i in range(_menu_buttons.size()):
		var btn := _menu_buttons[i]
		var act := _menu_actions[i]
		var selected := (i == _selected_idx)
		var label_txt := ""
		match act:
			"new":
				label_txt = _t("◆ 开始旅程 ◆", "◆ Start Journey ◆")
			"continue":
				label_txt = _t("继续旅程", "Continue Journey")
			"locale":
				label_txt = "语言：简体中文" if _get_locale() == "zh" else "Language: English"
			"quit":
				label_txt = _t("退出游戏", "Quit Game")

		if selected and act != "new":
			btn.text = "◆ %s ◆" % label_txt
		else:
			btn.text = label_txt

		if selected:
			btn.add_theme_stylebox_override("normal", _btn_selected_style)
			btn.add_theme_stylebox_override("hover", _btn_selected_style)
			btn.add_theme_stylebox_override("pressed", _btn_selected_style)
			btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.64))
		else:
			btn.add_theme_stylebox_override("normal", _btn_normal_style)
			btn.add_theme_stylebox_override("hover", _btn_hover_style)
			btn.add_theme_stylebox_override("pressed", _btn_selected_style)
			btn.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
			btn.add_theme_color_override("font_hover_color", Color(1.0, 0.92, 0.64))


func _move_selection(step: int) -> void:
	if _menu_actions.is_empty():
		return
	_selected_idx = posmod(_selected_idx + step, _menu_actions.size())
	_nav_timer = NAV_COOLDOWN
	_sync_menu_visuals()
	if AudioSynth != null:
		AudioSynth.play_ui_tick()


func _activate_selected() -> void:
	if _selected_idx < 0 or _selected_idx >= _menu_actions.size():
		return
	var act := _menu_actions[_selected_idx]
	match act:
		"new":
			if AudioSynth != null:
				AudioSynth.play_boost_chime(2)
			start_new_game.emit()
		"continue":
			if AudioSynth != null:
				AudioSynth.play_boost_chime(1)
			continue_game.emit()
		"locale":
			var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
			if gs != null and "locale" in gs:
				gs.set("locale", "en" if str(gs.get("locale")) == "zh" else "zh")
			if AudioSynth != null:
				AudioSynth.play_ui_tick()
			refresh_ui()
			locale_toggled.emit()
		"quit":
			if AudioSynth != null:
				AudioSynth.play_ui_tick()
			if get_tree() != null:
				get_tree().quit(0)


func setup_capture_pose() -> void:
	_capture_frozen = true
	_selected_idx = 0
	_camera_anchor.position = Vector3(0.0, 1.0, -0.8)
	if is_instance_valid(_camera_rig):
		_camera_rig.clear_focus_rack()
		_camera_rig.rotation_degrees.y = 0.0
		_camera_rig.snap_to_target()
	refresh_ui()


func _process(delta: float) -> void:
	if _nav_timer > 0.0:
		_nav_timer = maxf(0.0, _nav_timer - delta)

	if not _capture_frozen and not _is_reduced_motion():
		_elapsed += delta
		_camera_anchor.position.x = sin(_elapsed * 0.24) * 0.65
		_camera_anchor.position.z = -0.8 + cos(_elapsed * 0.18) * 0.35

	if _nav_timer <= 0.0:
		var axis_y := Input.get_axis("move_up", "move_down")
		if axis_y < -0.55:
			_move_selection(-1)
		elif axis_y > 0.55:
			_move_selection(1)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var kev := event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		match kev.keycode:
			KEY_W, KEY_UP:
				_move_selection(-1)
				get_viewport().set_input_as_handled()
			KEY_S, KEY_DOWN:
				_move_selection(1)
				get_viewport().set_input_as_handled()
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
				_activate_selected()
				get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton:
		var jev := event as InputEventJoypadButton
		if not jev.pressed:
			return
		match jev.button_index:
			JOY_BUTTON_DPAD_UP:
				_move_selection(-1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_DPAD_DOWN:
				_move_selection(1)
				get_viewport().set_input_as_handled()
			JOY_BUTTON_A:
				_activate_selected()
				get_viewport().set_input_as_handled()
