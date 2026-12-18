class_name PaintedSkinBattleScene
extends Node3D
## Painted Skin: Taiyuan Nocturne — Dynamic-Party Octopath-Style HD-2D Break & Boost Tactical Battle
## Supports 1-Hero Solo Skirmishes (Act 3 Wang Sheng), 2-Hero Exorcism Showdown (Act 4B Daoist + Lady Chen),
## and 4-Hero Reunion Post-Game Mastery ("painted_beauty" -> LIVE Phase-2 "azure_yaksha" Transformation)!
## Features:
## - Uniform world-height normalized HD2DAnimatedActor heroes (2.35m facing W) & Boss (2.55m -> 3.25m facing E)
## - Party-size dynamic HP/Shield/ATK/Weakness scaling
## - LIVE Phase-2 Transformation (<= 50% HP): live boss sprite swap to azure_yaksha_frames.tres,
##   vermilion-crimson -> ghost-emerald storm arena light flip, 36 spectral jade+crimson crystal shards,
##   AdaptiveBGM.set_mood("boss_p2"), and phase2_transform_requested signal!
## - BattleVFXLayer: 3D World-Space Floating Damage/Heal Numbers + 5-Element 3D Skill VFX
## - GothicRainAtmosphere ("sanctum"), Clickable Web/Desktop Command Panel + Keyboard/Gamepad support

signal return_to_market
signal battle_finished(victory: bool, enemy_id: String)
signal phase2_transform_requested

const PAINTED_BEAUTY_FRAMES := "res://assets/sprites/animated/painted_beauty_frames.tres"
const AZURE_YAKSHA_FRAMES := "res://assets/sprites/animated/azure_yaksha_frames.tres"
const PAINTED_BEAUTY_SPRITE := "res://assets/sprites/boss/foe_painted_beauty.png"
const AZURE_YAKSHA_SPRITE := "res://assets/sprites/boss/foe_azure_yaksha.png"
const BOOST_AURA_SHADER := "res://shaders/boost_aura.gdshader"

const VERMILION_BRAZIER_COLOR := Color(1.0, 0.42, 0.24)
const VERMILION_AURA_COLOR := Color(0.96, 0.30, 0.26)
const GHOST_EMERALD_COLOR := Color(0.24, 0.96, 0.68)
const CINNABAR_SHARD_COLOR := Color(0.96, 0.28, 0.26)

const HERO_WORLD_HEIGHT: float = 2.35
const BOSS_P1_WORLD_HEIGHT: float = 2.55
const BOSS_P2_WORLD_HEIGHT: float = 3.25

var enemy_id: String = "painted_beauty"
var enemy_data: Dictionary = {}
var is_boss_fight: bool = true

var cam_rig: HD2DCameraRig
var _world_env: WorldEnvironment = null
var _vfx := BattleVFXLayer.new()
var _atmosphere := GothicRainAtmosphere.new()
var boss_node := Node3D.new()
var boss_actor: HD2DAnimatedActor = null
var boss_sprite: Sprite3D = null

var _perimeter_braziers: Array[OmniLight3D] = []
var _boss_aura_light: OmniLight3D = null
var _boss_beam: MeshInstance3D = null
var _hero_beam: MeshInstance3D = null
var _gate_beam: MeshInstance3D = null

var boss_hp: int = 2400
var boss_max_hp: int = 2400
var boss_shield: int = 6
var boss_max_shield: int = 6
var phase2_max_shield: int = 8
var enemy_atk: int = 112
var boss_broken: bool = false
var boss_phase2: bool = false
var boss_weaknesses: Array = ["sword", "fire", "light", "frost"]
var revealed_weaknesses: Dictionary = {}

var party_nodes: Array[Node3D] = []
var party_actors: Array[HD2DAnimatedActor] = []
var party_base_pos: Array[Vector3] = []
var active_aura_mesh: MeshInstance3D
var active_aura_mat: ShaderMaterial

var active_hero_idx: int = 0
var selected_cmd_idx: int = 0
var boost_level: int = 0
var turn_busy: bool = false
var battle_over: bool = false
var _hitstop_timer: float = 0.0
var _shards: Array[Dictionary] = []

var _hud := CanvasLayer.new()
var _timeline_row := HBoxContainer.new()
var _timeline_lbl := Label.new()
var _boss_lbl := Label.new()
var _boss_world_badge: PanelContainer = null
var _boss_shield_panel: PanelContainer = null
var _boss_shield_lbl := Label.new()
var _boss_weak_row := HBoxContainer.new()
var _boss_hp_fill := ColorRect.new()
var _boss_hp_bg := ColorRect.new()
var _portrait_cache: Dictionary = {}
var _party_lbl := Label.new()
var _cmd_header_lbl := Label.new()
var _cmd_vbox := VBoxContainer.new()
var _cmd_buttons: Array[Button] = []
var _banner_lbl := Label.new()
var _banner_timer: float = 0.0
var _hint_lbl := Label.new()
var _retreat_btn := Button.new()


func _ready() -> void:
	if GameState.party.is_empty():
		GameState.set_active_party(["wang_sheng"], false)

	enemy_id = GameState.active_enemy_id
	if enemy_id.is_empty():
		enemy_id = "painted_beauty"
	enemy_data = RPGData.get_enemy(enemy_id)
	if enemy_data.is_empty():
		enemy_id = "painted_beauty"
		enemy_data = RPGData.get_enemy(enemy_id)

	is_boss_fight = bool(enemy_data.get("is_boss", enemy_id == "painted_beauty" or enemy_id == "azure_yaksha"))
	_apply_party_scaling()

	_world_env = HD2DSceneHelpers.build_hd2d_environment(true)
	add_child(_world_env)
	add_child(_vfx)
	add_child(_atmosphere)
	_atmosphere.setup_biome("sanctum", Vector3(-9.0, 0.0, -9.0), Vector3(9.0, 6.0, 9.0))
	_build_sanctum_stage()
	_build_combatants()
	_build_camera()
	_build_battle_hud()
	_begin_hero_turn(0)

	if enemy_id == "azure_yaksha":
		_trigger_yaksha_phase2_transformation(false)


func _apply_party_scaling() -> void:
	var party_count := maxi(1, GameState.party.size())
	var base_hp := int(enemy_data.get("max_hp", 2400))
	var base_shield := int(enemy_data.get("max_shield", 6))
	var base_atk := int(enemy_data.get("atk", 112))
	boss_weaknesses = Array(enemy_data.get("weaknesses", ["sword", "fire", "light", "frost"])).duplicate()

	if is_boss_fight:
		if party_count <= 2:
			# Act 4B 2-Hero Exorcism Showdown (Iron-Crown Daoist + Lady Chen)
			boss_max_hp = 1650
			boss_max_shield = 4
			phase2_max_shield = 6
			enemy_atk = 78
			boss_weaknesses = ["sword", "light", "fire"]
		else:
			# Post-Game 4-Hero Reunion Mastery Balance
			boss_max_hp = 2400
			boss_max_shield = 6
			phase2_max_shield = 8
			enemy_atk = 112
			boss_weaknesses = ["sword", "light", "fire", "frost"]
	else:
		if party_count == 1:
			# Solo skirmish scaling (0.55x HP)
			boss_max_hp = maxi(160, int(round(float(base_hp) * 0.55)))
			boss_max_shield = maxi(2, base_shield - 1)
			phase2_max_shield = boss_max_shield
			enemy_atk = maxi(24, int(round(float(base_atk) * 0.58)))
		elif party_count == 2:
			boss_max_hp = maxi(240, int(round(float(base_hp) * 0.72)))
			boss_max_shield = maxi(3, base_shield - 1)
			phase2_max_shield = boss_max_shield
			enemy_atk = maxi(34, int(round(float(base_atk) * 0.72)))
		else:
			boss_max_hp = base_hp
			boss_max_shield = base_shield
			phase2_max_shield = base_shield
			enemy_atk = base_atk

	# Guarantee at least one active hero attack type can break shields
	var has_counter := false
	var first_attack_type := ""
	for m in GameState.party:
		var skills: Array = m.get("skills", [])
		for sk in skills:
			if typeof(sk) != TYPE_DICTIONARY:
				continue
			if str((sk as Dictionary).get("target", "enemy")) == "party":
				continue
			var wt := str((sk as Dictionary).get("type", ""))
			if first_attack_type.is_empty() and not wt.is_empty():
				first_attack_type = wt
			if boss_weaknesses.has(wt):
				has_counter = true
				break
		if has_counter:
			break
	if not has_counter and not first_attack_type.is_empty():
		boss_weaknesses.append(first_attack_type)

	boss_hp = boss_max_hp
	boss_shield = boss_max_shield


func _get_battle_slots(party_count: int) -> Array[Vector3]:
	if party_count <= 1:
		return [Vector3(3.1, 0.0, 0.6)]
	if party_count == 2:
		return [
			Vector3(2.5, 0.0, 1.45),
			Vector3(4.2, 0.0, -0.75),
		]
	return [
		Vector3(2.2, 0.0, 2.3),
		Vector3(3.45, 0.0, 0.65),
		Vector3(4.65, 0.0, -1.05),
		Vector3(5.85, 0.0, -2.55),
	]


func _build_sanctum_stage() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(0.92, 0.84, 0.78)
	sun.light_energy = 1.12
	sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)

	var arena := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_boss_sanctum.glb", Vector3.ONE)
	add_child(arena)

	# Distant moonlit mountain & pagoda panorama anchoring the ruined temple horizon
	var horizon := HD2DSceneHelpers.spawn_horizon_backdrop(
		"res://assets/textures/hd2d/bg_night_horizon.png",
		Vector3(0.0, 8.0, -24.0),
		Vector2(54.0, 28.0)
	)
	add_child(horizon)

	# 2 sculpted stone lanterns flanking the rear courtyard edges
	for lantern_pos in [Vector3(-7.4, 0.0, -5.2), Vector3(7.4, 0.0, -5.2)]:
		var lantern := HD2DSceneHelpers.load_glb_matte(
			"res://assets/models/hd2d_stone_lantern_prop.glb",
			Vector3.ONE
		)
		lantern.position = lantern_pos
		add_child(lantern)

	# 3 dramatic diagonal Octopath Volumetric Light Shafts (Boss, Heroes, Ruined Temple Gate)
	var boss_beam_col := Color(1.0, 0.54, 0.26, 0.14) if is_boss_fight else Color(0.22, 0.96, 0.68, 0.16)
	_boss_beam = HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(-3.8, 3.8, -1.0),
		boss_beam_col,
		0.40,
		2.8,
		7.2,
		Vector3(12.0, 0.0, -18.0)
	)
	add_child(_boss_beam)

	_hero_beam = HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(3.4, 3.8, 0.6),
		Color(1.0, 0.78, 0.42, 0.13),
		0.40,
		2.9,
		7.0,
		Vector3(10.0, 0.0, 14.0)
	)
	add_child(_hero_beam)

	_gate_beam = HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(0.0, 4.4, -7.8),
		Color(0.58, 0.74, 0.98, 0.12),
		0.55,
		3.4,
		8.2,
		Vector3(14.0, 0.0, -10.0)
	)
	add_child(_gate_beam)

	for k in range(10):
		var ang := (float(k) / 10.0) * TAU + 0.2
		var r := 12.2 if k % 2 == 0 else 14.5
		var path := "res://assets/models/hd2d_tree_pine.glb" if k % 3 != 0 else "res://assets/models/hd2d_tree_maple.glb"
		var tr := HD2DSceneHelpers.load_glb_matte(path, Vector3(1.35, 1.35, 1.35))
		tr.position = Vector3(cos(ang) * r, -0.4, sin(ang) * r)
		add_child(tr)

	# 8 perimeter vermilion-crimson braziers + 2 foreground lantern glows (flip to ghost-emerald in Phase 2!)
	_perimeter_braziers.clear()
	for k in range(8):
		var ang := (float(k) / 8.0) * TAU + 0.35
		var brazier := HD2DSceneHelpers.make_warm_lantern_light(
			Vector3(cos(ang) * 8.4, 4.2, sin(ang) * 8.4),
			VERMILION_BRAZIER_COLOR,
			2.9,
			9.5
		)
		add_child(brazier)
		_perimeter_braziers.append(brazier)

	for lantern_light_pos in [Vector3(-7.4, 2.2, -5.2), Vector3(7.4, 2.2, -5.2)]:
		var l_glow := HD2DSceneHelpers.make_warm_lantern_light(
			lantern_light_pos,
			Color(1.0, 0.68, 0.32),
			2.4,
			8.0
		)
		add_child(l_glow)
		_perimeter_braziers.append(l_glow)

	# Boss sanctum aura light with real shadow casting!
	var initial_aura := VERMILION_AURA_COLOR if is_boss_fight else GHOST_EMERALD_COLOR
	_boss_aura_light = HD2DSceneHelpers.make_warm_lantern_light(
		Vector3(-3.5, 2.7, -1.1),
		initial_aura,
		3.6,
		10.5,
		true
	)
	add_child(_boss_aura_light)


func _build_combatants() -> void:
	boss_node.position = Vector3(-3.8, 0.0, -1.0)
	add_child(boss_node)

	var enemy_frames := str(enemy_data.get("frames_path", PAINTED_BEAUTY_FRAMES))
	var enemy_px := 0.0155 if is_boss_fight else 0.0145
	var enemy_world_h := BOSS_P1_WORLD_HEIGHT if enemy_id == "painted_beauty" else (BOSS_P2_WORLD_HEIGHT if is_boss_fight else 2.55)
	if ResourceLoader.exists(enemy_frames):
		boss_actor = HD2DAnimatedActor.create_from_frames(enemy_frames, enemy_px, enemy_world_h)
		if boss_actor.is_8way_capable:
			boss_actor.set_facing_dir8("e", "idle", true)
		boss_node.add_child(boss_actor)
	else:
		var sp_path := str(enemy_data.get("sprite_path", PAINTED_BEAUTY_SPRITE))
		var sp := HD2DSceneHelpers.make_pixel_sprite3d(sp_path, enemy_px)
		boss_sprite = sp
		boss_node.add_child(sp)

	var slots := _get_battle_slots(GameState.party.size())
	party_nodes.clear()
	party_actors.clear()
	party_base_pos.clear()
	for i in range(GameState.party.size()):
		var n := Node3D.new()
		n.position = slots[i % slots.size()]
		add_child(n)
		var frames_path := str(GameState.party[i].get("frames", ""))
		var actor := HD2DAnimatedActor.create_from_frames(frames_path, 0.0138, HERO_WORLD_HEIGHT)
		actor.set_facing_dir8("w", "idle", true)
		n.add_child(actor)
		party_nodes.append(n)
		party_actors.append(actor)
		party_base_pos.append(n.position)

	active_aura_mesh = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.3, 2.3)
	active_aura_mesh.mesh = pm
	active_aura_mat = ShaderMaterial.new()
	active_aura_mat.shader = ResourceLoader.load(BOOST_AURA_SHADER) as Shader
	active_aura_mesh.material_override = active_aura_mat
	add_child(active_aura_mesh)


func _build_camera() -> void:
	cam_rig = HD2DCameraRig.new()
	cam_rig.position = Vector3(0.4, 1.4, 0.2)
	cam_rig.pitch_degrees = -28.0
	cam_rig.default_fov = 24.5
	cam_rig.distance = 22.0
	cam_rig.blur_amount = 0.075
	add_child(cam_rig)


func _make_rpg_panel() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.065, 0.10, 0.90)
	sb.border_color = Color(0.86, 0.70, 0.36, 0.92)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(12)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 5
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _load_portrait_cached(portrait_id: String) -> Texture2D:
	if _portrait_cache.has(portrait_id):
		return _portrait_cache[portrait_id] as Texture2D
	var path := StoryDirector.get_portrait_path(portrait_id)
	if path.is_empty():
		return null
	var tex := ResourceLoader.load(path) as Texture2D
	if tex != null:
		_portrait_cache[portrait_id] = tex
	return tex


func _make_turn_portrait_slot(portrait_id: String, is_active: bool, is_boss_slot: bool) -> PanelContainer:
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	if is_boss_slot:
		sb.bg_color = Color(0.06, 0.14, 0.12, 0.95) if boss_phase2 else Color(0.16, 0.06, 0.08, 0.95)
		sb.border_color = Color(0.32, 0.96, 0.70, 0.98) if boss_phase2 else Color(0.94, 0.38, 0.36, 0.95)
		sb.set_border_width_all(2)
	elif is_active:
		sb.bg_color = Color(0.22, 0.17, 0.08, 0.98)
		sb.border_color = Color(1.0, 0.88, 0.38, 1.0)
		sb.set_border_width_all(3)
	else:
		sb.bg_color = Color(0.05, 0.065, 0.10, 0.92)
		sb.border_color = Color(0.62, 0.52, 0.32, 0.78)
		sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	sb.set_content_margin_all(3)
	frame.add_theme_stylebox_override("panel", sb)

	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(38, 38)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tr.texture = _load_portrait_cached(portrait_id)
	if not is_active and not is_boss_slot:
		tr.modulate = Color(0.76, 0.78, 0.84, 0.90)
	frame.add_child(tr)
	return frame


func _get_weakness_pill_spec(wtype: String) -> Dictionary:
	var low := wtype.to_lower()
	match low:
		"sword":
			return {"zh": "剑", "en": "SWD", "bg": Color(0.22, 0.18, 0.10, 0.95), "fg": Color(0.98, 0.88, 0.58)}
		"light":
			return {"zh": "光", "en": "LGT", "bg": Color(0.28, 0.23, 0.07, 0.95), "fg": Color(1.0, 0.96, 0.62)}
		"fire":
			return {"zh": "火", "en": "FIR", "bg": Color(0.32, 0.10, 0.08, 0.95), "fg": Color(1.0, 0.66, 0.42)}
		"frost":
			return {"zh": "冰", "en": "ICE", "bg": Color(0.08, 0.22, 0.28, 0.95), "fg": Color(0.62, 0.95, 1.0)}
		"spear":
			return {"zh": "枪", "en": "SPR", "bg": Color(0.24, 0.16, 0.10, 0.95), "fg": Color(0.96, 0.80, 0.52)}
		"staff":
			return {"zh": "杖", "en": "STF", "bg": Color(0.20, 0.12, 0.26, 0.95), "fg": Color(0.90, 0.78, 1.0)}
		_:
			return {"zh": low.to_upper(), "en": low.to_upper(), "bg": Color(0.14, 0.16, 0.22, 0.95), "fg": Color(0.92, 0.92, 0.94)}


func _make_weakness_pill(wtype: String, revealed: bool) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 15)

	if revealed:
		var spec := _get_weakness_pill_spec(wtype)
		sb.bg_color = spec["bg"]
		sb.border_color = (spec["fg"] as Color).lerp(Color(0.86, 0.70, 0.36), 0.35)
		lbl.text = GameState.t(str(spec["zh"]), str(spec["en"]))
		lbl.add_theme_color_override("font_color", spec["fg"])
	else:
		sb.bg_color = Color(0.08, 0.095, 0.14, 0.92)
		sb.border_color = Color(0.56, 0.48, 0.32, 0.72)
		lbl.text = "?"
		lbl.add_theme_color_override("font_color", Color(0.76, 0.74, 0.66))

	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)
	pc.add_child(lbl)
	return pc


func _style_cmd_btn(btn: Button, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.18, 0.10, 0.92) if selected else Color(0.10, 0.13, 0.20, 0.78)
	sb.border_color = Color(0.98, 0.82, 0.36, 0.95) if selected else Color(0.55, 0.48, 0.32, 0.45)
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(4)
	sb.set_content_margin_all(6)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.74) if selected else Color(0.90, 0.92, 0.95))
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT


func _build_battle_hud() -> void:
	add_child(_hud)
	var root_ui := Control.new()
	root_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(root_ui)

	var tl_box := _make_rpg_panel()
	tl_box.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl_box.offset_left = 28
	tl_box.offset_top = 22
	var tl_col := VBoxContainer.new()
	tl_col.add_theme_constant_override("separation", 6)
	tl_box.add_child(tl_col)

	_timeline_row.add_theme_constant_override("separation", 8)
	_timeline_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	tl_col.add_child(_timeline_row)

	_timeline_lbl.add_theme_font_size_override("font_size", 16)
	_timeline_lbl.add_theme_color_override("font_color", Color(0.96, 0.88, 0.68))
	tl_col.add_child(_timeline_lbl)
	root_ui.add_child(tl_box)

	var p_box := _make_rpg_panel()
	p_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	p_box.offset_left = -568
	p_box.offset_right = -24
	p_box.offset_top = 22
	_party_lbl.add_theme_font_size_override("font_size", 18)
	_party_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 0.98))
	p_box.add_child(_party_lbl)
	root_ui.add_child(p_box)

	# Floating World-Space Projected Boss Shield Crest, Weakness Pills & HP Bar
	_boss_world_badge = _make_rpg_panel()
	_boss_world_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wb_sb := (_boss_world_badge.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	wb_sb.set_content_margin_all(8)
	wb_sb.content_margin_left = 10
	wb_sb.content_margin_right = 10
	_boss_world_badge.add_theme_stylebox_override("panel", wb_sb)

	var wb_col := VBoxContainer.new()
	wb_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wb_col.add_theme_constant_override("separation", 6)
	_boss_world_badge.add_child(wb_col)

	var wb_top := HBoxContainer.new()
	wb_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wb_top.add_theme_constant_override("separation", 8)
	wb_col.add_child(wb_top)

	_boss_shield_panel = PanelContainer.new()
	_boss_shield_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.20, 0.15, 0.06, 0.96)
	sh_sb.border_color = Color(0.98, 0.82, 0.36, 0.98)
	sh_sb.set_border_width_all(2)
	sh_sb.set_corner_radius_all(5)
	sh_sb.content_margin_left = 8
	sh_sb.content_margin_right = 8
	sh_sb.content_margin_top = 2
	sh_sb.content_margin_bottom = 2
	_boss_shield_panel.add_theme_stylebox_override("panel", sh_sb)
	_boss_shield_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_shield_lbl.add_theme_font_size_override("font_size", 16)
	_boss_shield_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50))
	_boss_shield_panel.add_child(_boss_shield_lbl)
	wb_top.add_child(_boss_shield_panel)

	_boss_weak_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_weak_row.add_theme_constant_override("separation", 4)
	wb_top.add_child(_boss_weak_row)

	var hp_frame := PanelContainer.new()
	hp_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hp_sb := StyleBoxFlat.new()
	hp_sb.bg_color = Color(0.04, 0.05, 0.08, 0.96)
	hp_sb.border_color = Color(0.84, 0.68, 0.36, 0.85)
	hp_sb.set_border_width_all(1)
	hp_sb.set_corner_radius_all(3)
	hp_sb.set_content_margin_all(2)
	hp_frame.add_theme_stylebox_override("panel", hp_sb)
	wb_col.add_child(hp_frame)

	var hp_track := Control.new()
	hp_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.custom_minimum_size = Vector2(210, 9)
	hp_frame.add_child(hp_track)

	_boss_hp_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_hp_bg.color = Color(0.12, 0.13, 0.18, 0.95)
	_boss_hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.add_child(_boss_hp_bg)

	_boss_hp_fill.anchor_left = 0.0
	_boss_hp_fill.anchor_top = 0.0
	_boss_hp_fill.anchor_bottom = 1.0
	_boss_hp_fill.anchor_right = 1.0
	_boss_hp_fill.color = Color(0.90, 0.26, 0.28, 1.0)
	_boss_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_track.add_child(_boss_hp_fill)

	root_ui.add_child(_boss_world_badge)

	var b_box := _make_rpg_panel()
	b_box.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b_box.offset_left = 28
	b_box.offset_top = -114
	b_box.offset_bottom = -24
	_boss_lbl.add_theme_font_size_override("font_size", 20)
	_boss_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.65))
	b_box.add_child(_boss_lbl)
	root_ui.add_child(b_box)

	# Interactive Clickable + Keyboard/Gamepad Octopath Command Panel (Web & Desktop ready!)
	var c_box := _make_rpg_panel()
	c_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	c_box.offset_left = -520
	c_box.offset_right = -32
	c_box.offset_top = -276
	c_box.offset_bottom = -24
	var c_col := VBoxContainer.new()
	c_col.add_theme_constant_override("separation", 6)
	c_box.add_child(c_col)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	_cmd_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cmd_header_lbl.add_theme_font_size_override("font_size", 20)
	_cmd_header_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	top_row.add_child(_cmd_header_lbl)

	var btn_bm := Button.new()
	btn_bm.text = " BP- [Q] "
	_style_cmd_btn(btn_bm, false)
	btn_bm.pressed.connect(func(): _adjust_boost(-1))
	top_row.add_child(btn_bm)

	var btn_bp := Button.new()
	btn_bp.text = " BP+ [E] "
	_style_cmd_btn(btn_bp, true)
	btn_bp.pressed.connect(func(): _adjust_boost(1))
	top_row.add_child(btn_bp)
	c_col.add_child(top_row)

	_cmd_vbox.add_theme_constant_override("separation", 5)
	c_col.add_child(_cmd_vbox)

	var hint_row := HBoxContainer.new()
	_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_lbl.add_theme_font_size_override("font_size", 16)
	_hint_lbl.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84))
	hint_row.add_child(_hint_lbl)

	_style_cmd_btn(_retreat_btn, false)
	_retreat_btn.pressed.connect(func():
		battle_finished.emit(battle_over, enemy_id)
		return_to_market.emit()
	)
	hint_row.add_child(_retreat_btn)
	c_col.add_child(hint_row)
	root_ui.add_child(c_box)

	_banner_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_banner_lbl.offset_top = 74
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.add_theme_font_size_override("font_size", 46)
	_banner_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34))
	_banner_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14))
	_banner_lbl.add_theme_constant_override("outline_size", 9)
	root_ui.add_child(_banner_lbl)


func _adjust_boost(delta_bp: int) -> void:
	if turn_busy or battle_over or GameState.party.is_empty():
		return
	var hero := GameState.party[active_hero_idx]
	var max_b := mini(3, int(hero["bp"]))
	var next_b := clampi(boost_level + delta_bp, 0, max_b)
	if next_b != boost_level:
		boost_level = next_b
		active_aura_mat.set_shader_parameter("boost_level", float(boost_level))
		if delta_bp > 0:
			AudioSynth.play_boost_chime(boost_level)
		else:
			AudioSynth.play_ui_tick()
		_refresh_hud()


func _get_active_commands() -> Array[Dictionary]:
	if GameState.party.is_empty():
		return []
	var hero := GameState.party[active_hero_idx]
	var cmds: Array[Dictionary] = []
	for sk in hero["skills"]:
		cmds.append({"kind": "skill", "data": sk})
	for item_id in ["anshen_soup", "qingxin_tea"]:
		var qty := int(GameState.inventory.get(item_id, 0))
		if qty > 0:
			var it := RPGData.get_shop_item(item_id)
			if not it.is_empty():
				cmds.append({"kind": "item", "item_id": item_id, "qty": qty, "data": it})
	return cmds


func _begin_hero_turn(idx: int) -> void:
	if GameState.party.is_empty() or party_nodes.is_empty():
		return
	active_hero_idx = clampi(idx, 0, maxi(0, GameState.party.size() - 1))
	selected_cmd_idx = 0
	boost_level = 0
	turn_busy = false
	var hero := GameState.party[active_hero_idx]
	hero["bp"] = mini(5, int(hero["bp"]) + 1)

	for i in range(party_nodes.size()):
		var dest := party_base_pos[i] + (Vector3(-1.35, 0, 0.15) if i == active_hero_idx else Vector3.ZERO)
		party_nodes[i].position = dest
		if party_actors[i].is_8way_capable:
			party_actors[i].set_facing_dir8("w", "idle")
		else:
			party_actors[i].play_state("idle")
	active_aura_mesh.position = party_nodes[active_hero_idx].position + Vector3(0, 0.04, 0)
	active_aura_mat.set_shader_parameter("boost_level", 0.0)
	cam_rig.rack_focus_to(party_nodes[active_hero_idx].position + Vector3(0, 1.0, 0), 0.78, -6.5)
	_refresh_hud()


func _get_current_enemy_display_name() -> String:
	if is_boss_fight and boss_phase2:
		return GameState.t("青面獠牙夜叉", "Azure-Fanged Yaksha")
	return GameState.t(
		str(enemy_data.get("name_zh", "胭脂画皮")),
		str(enemy_data.get("name_en", "Crimson Painted Beauty"))
	)


func _get_current_boss_hud_title() -> String:
	if is_boss_fight and boss_phase2:
		var base_p2 := GameState.t(
			"青面獠牙夜叉 · 画皮真身 ★ PHASE 2",
			"Azure-Fanged Yaksha · True Form ★ PHASE 2"
		)
		return (base_p2 + "  ★ BREAK!") if boss_broken else base_p2
	var ename := _get_current_enemy_display_name()
	var etitle := GameState.t(
		str(enemy_data.get("title_zh", ename)),
		str(enemy_data.get("title_en", ename))
	)
	if is_boss_fight and GameState.story_act == "act4_chen_seeks_daoist_exorcism":
		etitle = GameState.t("南院老妪 · 胭脂画皮", "South Courtyard · Painted Beauty")
	return (etitle + "  ★ BREAK!") if boss_broken else etitle


func _refresh_hud() -> void:
	if GameState.party.is_empty():
		return
	var ename := _get_current_enemy_display_name()

	# 1. Octopath Top-Left Turn Order Bar with Mini Framed Character Portraits (38x38)
	for ch in _timeline_row.get_children():
		ch.queue_free()

	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		var pid := str(m.get("id", "wang_sheng"))
		_timeline_row.add_child(_make_turn_portrait_slot(pid, i == active_hero_idx, false))

	var sep_lbl := Label.new()
	sep_lbl.text = "◆"
	sep_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sep_lbl.add_theme_font_size_override("font_size", 18)
	sep_lbl.add_theme_color_override("font_color", Color(0.96, 0.80, 0.38))
	_timeline_row.add_child(sep_lbl)

	var boss_pid := "azure_yaksha" if (is_boss_fight and boss_phase2) else ("painted_beauty" if is_boss_fight else enemy_id)
	if StoryDirector.get_portrait_path(boss_pid).is_empty():
		boss_pid = "azure_yaksha"
	_timeline_row.add_child(_make_turn_portrait_slot(boss_pid, false, true))

	var active_hero := GameState.party[active_hero_idx]
	var active_nm := GameState.t(active_hero["name_zh"], active_hero["name_en"])
	_timeline_lbl.text = GameState.t(
		"◆ 当前行动: [%s]  ·  敌首: %s" % [active_nm, ename],
		"◆ TURN: [%s]  ·  FOE: %s" % [active_nm, ename]
	)

	# 2. Floating World-Space Projected Boss Shield Crest, Weakness Pills & HP Bar
	if _boss_shield_panel != null:
		var sh_sb := _boss_shield_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if boss_broken:
			_boss_shield_lbl.text = "★ BREAK!"
			_boss_shield_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.72))
			if sh_sb != null:
				sh_sb.bg_color = Color(0.56, 0.14, 0.10, 0.98)
				sh_sb.border_color = Color(1.0, 0.84, 0.32, 1.0)
		else:
			_boss_shield_lbl.text = GameState.t("◆ 护盾 %d" % boss_shield, "◆ SHIELD %d" % boss_shield)
			_boss_shield_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50))
			if sh_sb != null:
				sh_sb.bg_color = Color(0.20, 0.15, 0.06, 0.96)
				sh_sb.border_color = Color(0.98, 0.82, 0.36, 0.98)

	for ch in _boss_weak_row.get_children():
		ch.queue_free()
	for w in boss_weaknesses:
		var ws := str(w)
		_boss_weak_row.add_child(_make_weakness_pill(ws, revealed_weaknesses.has(ws)))

	var hp_ratio := clampf(float(boss_hp) / float(maxi(1, boss_max_hp)), 0.0, 1.0)
	_boss_hp_fill.anchor_right = hp_ratio
	_boss_hp_fill.color = Color(0.24, 0.92, 0.66, 1.0) if boss_phase2 else Color(0.90, 0.24, 0.26, 1.0)

	# Sleek compact bottom-left Boss summary (non-overlapping with projected world badge)
	_boss_lbl.text = "%s\nHP %d / %d  ·  %s" % [
		_get_current_boss_hud_title(),
		boss_hp,
		boss_max_hp,
		GameState.t("破防中 ★" if boss_broken else ("护盾 %d/%d" % [boss_shield, boss_max_shield]), "BROKEN ★" if boss_broken else ("SHIELD %d/%d" % [boss_shield, boss_max_shield]))
	]
	_boss_lbl.add_theme_color_override(
		"font_color",
		Color(0.46, 0.98, 0.78) if boss_phase2 else Color(0.98, 0.88, 0.65)
	)

	var p_lines := ""
	var lv := GameState.get_party_level()
	for i in range(GameState.party.size()):
		var m := GameState.party[i]
		var bp_val := clampi(int(m["bp"]), 0, 5)
		var bp_dots := "◆".repeat(bp_val) + "◇".repeat(5 - bp_val)
		var arrow := "◆ " if i == active_hero_idx else "   "
		p_lines += "%s%s Lv.%d  HP %d/%d  SP %d  BP %s" % [
			arrow, GameState.t(m["name_zh"], m["name_en"]), lv, m["hp"], m["max_hp"], m["sp"], bp_dots
		]
		if i < GameState.party.size() - 1:
			p_lines += "\n"
	_party_lbl.text = p_lines

	_hint_lbl.text = GameState.t("[W/S] 选指令 · [Enter]/点击出手", "[W/S] Select · [Enter]/Click Act")
	if not is_boss_fight and GameState.party.size() == 1:
		_retreat_btn.text = GameState.t("脱身逃离 [F1]", "Flee [F1]")
	else:
		_retreat_btn.text = GameState.t("撤退 [F1]", "Retreat [F1]")

	var hero := GameState.party[active_hero_idx]
	var cmds := _get_active_commands()
	selected_cmd_idx = clampi(selected_cmd_idx, 0, maxi(0, cmds.size() - 1))
	_cmd_header_lbl.text = "%s · BOOST LV.%d" % [GameState.t(hero["name_zh"], hero["name_en"]), boost_level]

	for ch in _cmd_vbox.get_children():
		ch.queue_free()
	_cmd_buttons.clear()
	for c_idx in range(cmds.size()):
		var entry := cmds[c_idx]
		var btn := Button.new()
		var mark := "◆ " if c_idx == selected_cmd_idx else "   "
		if entry["kind"] == "skill":
			var sk: Dictionary = entry["data"]
			btn.text = "%s%s (SP %d · %s)" % [
				mark,
				GameState.t(sk["name_zh"], sk["name_en"]),
				sk["sp"],
				str(sk["type"]).to_upper()
			]
		else:
			var it: Dictionary = entry["data"]
			btn.text = "%s[%s] %s ×%d" % [
				mark,
				GameState.t("药剂", "ITEM"),
				GameState.t(it["name_zh"], it["name_en"]),
				int(entry["qty"])
			]
		_style_cmd_btn(btn, c_idx == selected_cmd_idx)
		var captured_idx := c_idx
		btn.pressed.connect(func():
			selected_cmd_idx = captured_idx
			_execute_selected_command()
		)
		_cmd_vbox.add_child(btn)
		_cmd_buttons.append(btn)


func _spawn_36_crystal_shards(origin: Vector3, yaksha_spectral_palette: bool = false) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_ticks_msec() + _shards.size()
	for i in range(36):
		var sh := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.14, 0.30, 0.12)
		sh.mesh = pm
		var mat := StandardMaterial3D.new()
		if yaksha_spectral_palette or boss_phase2:
			mat.albedo_color = GHOST_EMERALD_COLOR if i % 2 == 0 else CINNABAR_SHARD_COLOR
		else:
			mat.albedo_color = Color(0.98, 0.44, 0.30) if i % 2 == 0 else Color(1.0, 0.80, 0.34)
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mat.emission_energy_multiplier = 2.2
		mat.roughness = 0.24
		sh.material_override = mat
		var ang := (float(i) / 36.0) * TAU + rng.randf_range(-0.08, 0.08)
		var ring_r := rng.randf_range(1.65, 2.35)
		sh.position = origin + Vector3(cos(ang) * ring_r, rng.randf_range(0.5, 2.6), sin(ang) * ring_r * 0.7)
		add_child(sh)
		var spd := rng.randf_range(4.8, 9.6)
		_shards.append({
			"node": sh,
			"vel": Vector3(cos(ang) * spd, rng.randf_range(3.2, 7.6), sin(ang) * spd),
			"life": rng.randf_range(0.90, 1.40),
		})


func _trigger_yaksha_phase2_transformation(emit_bark: bool = true) -> void:
	if boss_phase2:
		return
	boss_phase2 = true
	boss_max_shield = phase2_max_shield
	if not boss_broken:
		boss_shield = boss_max_shield

	# 1. LIVE in-battle sprite swap: Painted Beauty -> towering Azure-Fanged Yaksha (3.25m world height)!
	if boss_actor != null and is_instance_valid(boss_actor):
		boss_actor.queue_free()
		boss_actor = null
	if boss_sprite != null and is_instance_valid(boss_sprite):
		boss_sprite.queue_free()
		boss_sprite = null

	if ResourceLoader.exists(AZURE_YAKSHA_FRAMES):
		boss_actor = HD2DAnimatedActor.create_from_frames(AZURE_YAKSHA_FRAMES, 0.0168, BOSS_P2_WORLD_HEIGHT)
		boss_actor._base_modulate = Color(0.90, 1.0, 0.95, 1.0)
		boss_actor.modulate = boss_actor._base_modulate
		if boss_actor.is_8way_capable:
			boss_actor.set_facing_dir8("e", "idle", true)
		boss_node.add_child(boss_actor)
		boss_actor.play_oneshot_then_idle("cast")
		boss_actor.flash_hit(Color(0.55, 2.6, 1.9, 1.0), 0.24)
	else:
		boss_sprite = HD2DSceneHelpers.make_pixel_sprite3d(AZURE_YAKSHA_SPRITE, 0.0168)
		boss_node.add_child(boss_sprite)

	# 2. Flip arena aura light, Boss volumetric beam & perimeter braziers from vermilion-crimson -> eerie ghost-emerald storm!
	if _boss_aura_light != null and is_instance_valid(_boss_aura_light):
		_boss_aura_light.light_color = GHOST_EMERALD_COLOR
		_boss_aura_light.light_energy = 4.6
		_boss_aura_light.omni_range = 12.5
	if _boss_beam != null and is_instance_valid(_boss_beam):
		var b_mat := _boss_beam.material_override as ShaderMaterial
		if b_mat != null:
			b_mat.set_shader_parameter("beam_color", Color(0.22, 0.96, 0.68, 0.16))
	for brazier in _perimeter_braziers:
		if is_instance_valid(brazier):
			brazier.light_color = GHOST_EMERALD_COLOR
			brazier.light_energy = 3.5
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.fog_light_color = Color(0.08, 0.28, 0.24)
		_world_env.environment.ambient_light_color = Color(0.14, 0.34, 0.30)

	# 3. Burst 36 spectral jade+crimson crystal shards around the transforming Boss
	_spawn_36_crystal_shards(boss_node.position + Vector3(0.0, 1.9, 0.0), true)

	# 4. Shift AdaptiveBGM to elevated Phase 2 & update banner + camera trauma
	AdaptiveBGM.set_mood("boss_p2")
	if not GameState.reduced_motion and cam_rig != null:
		cam_rig.add_trauma(0.72)
	_banner_lbl.text = GameState.t(
		"画皮剥落 · 青面獠牙夜叉现形！",
		"PHASE 2 · AZURE-FANGED YAKSHA UNLEASHED!"
	)
	_banner_timer = 2.4
	_refresh_hud()

	if emit_bark:
		phase2_transform_requested.emit()


func _map_vfx_type(raw_type: String) -> String:
	var t_low := raw_type.to_lower()
	match t_low:
		"sword", "spear", "fire", "frost", "light", "heal":
			return t_low
		"lightning", "thunder":
			return "light"
		"seal", "talisman":
			return "fire"
		_:
			return "sword"


func trigger_demo_yaksha_break_showcase() -> void:
	if GameState.party.is_empty() or party_nodes.is_empty():
		return

	# 1. Transform Boss live into Phase-2 Azure-Fanged Yaksha (eerie ghost-emerald arena + 3.25m sprite + 36 shards)
	is_boss_fight = true
	boss_hp = maxi(420, int(boss_max_hp * 0.44))
	_trigger_yaksha_phase2_transformation(false)

	# 2. Pick a hero (prefer Iron-Crown Daoist / sword-weakness breaker; works for 1, 2, or 4 heroes!)
	var chosen_hero := 0
	var chosen_cmd := 0
	for i in range(GameState.party.size()):
		var h := GameState.party[i]
		var skills: Array = h.get("skills", [])
		for s_idx in range(skills.size()):
			var sk: Dictionary = skills[s_idx]
			if str(sk.get("target", "enemy")) != "party" and boss_weaknesses.has(str(sk.get("type", ""))):
				chosen_hero = i
				chosen_cmd = s_idx
				if str(h.get("id", "")) == "iron_daoist" or str(sk.get("type", "")) == "sword":
					break
		if str(GameState.party[chosen_hero].get("id", "")) == "iron_daoist":
			break

	GameState.party[chosen_hero]["bp"] = 5
	GameState.party[chosen_hero]["sp"] = int(GameState.party[chosen_hero]["max_sp"])
	_begin_hero_turn(chosen_hero)
	selected_cmd_idx = chosen_cmd
	boost_level = 3
	boss_shield = 1
	boss_broken = false
	active_aura_mat.set_shader_parameter("boost_level", 3.0)

	# Guarantee dramatic 3D slash ribbon + Lv.3 Boost Break showcase
	var caster_pos := party_nodes[active_hero_idx].position + Vector3(0.0, 1.2, 0.0)
	var target_center := boss_node.position + Vector3(0.0, 1.9, 0.0)
	_vfx.spawn_skill_vfx("sword", caster_pos, target_center, 3)
	_execute_selected_command()
	_hitstop_timer = 0.0


func _execute_selected_command() -> void:
	if turn_busy or battle_over or GameState.party.is_empty():
		return
	var cmds := _get_active_commands()
	if cmds.is_empty():
		return
	var entry := cmds[clampi(selected_cmd_idx, 0, cmds.size() - 1)]
	var caster_pos := party_nodes[active_hero_idx].position + Vector3(0.0, 1.2, 0.0)

	if entry["kind"] == "item":
		turn_busy = true
		party_actors[active_hero_idx].play_oneshot_then_idle("cast")
		var res := GameState.use_consumable(str(entry["item_id"]), active_hero_idx)
		_vfx.spawn_skill_vfx("heal", caster_pos, caster_pos, 1)
		_vfx.spawn_damage_number(caster_pos + Vector3(0, 1.2, 0), str(res.get("msg", "+HP")), "heal")
		_banner_lbl.text = str(res.get("msg", ""))
		_banner_timer = 1.4
		AudioSynth.play_boost_chime(2)
		_refresh_hud()
		await get_tree().create_timer(0.75).timeout
		_advance_turn()
		return

	var hero := GameState.party[active_hero_idx]
	var sk: Dictionary = entry["data"]
	if int(hero["sp"]) < int(sk["sp"]):
		_banner_lbl.text = GameState.t("SP 不足！", "Not enough SP!")
		_banner_timer = 1.2
		return

	turn_busy = true
	hero["sp"] = int(hero["sp"]) - int(sk["sp"])
	hero["bp"] = maxi(0, int(hero["bp"]) - boost_level)
	var boost_mults := [1.0, 1.85, 2.75, 3.8]
	var mult: float = boost_mults[clampi(boost_level, 0, 3)]

	if str(sk.get("target", "enemy")) == "party":
		party_actors[active_hero_idx].play_oneshot_then_idle("cast")
		var heal := int(165.0 * mult)
		for i in range(GameState.party.size()):
			var m := GameState.party[i]
			m["hp"] = mini(int(m["max_hp"]), int(m["hp"]) + heal)
			_vfx.spawn_skill_vfx("heal", caster_pos, party_nodes[i].position + Vector3(0, 0.4, 0), boost_level)
			_vfx.spawn_damage_number(party_nodes[i].position + Vector3(0, 2.2, 0), "+%d HP" % heal, "heal")
		var sk_label := GameState.t(str(sk.get("name_zh", "护心回春")), str(sk.get("name_en", "Sanctuary Mend")))
		_banner_lbl.text = "%s +%d HP!" % [sk_label, heal]
		_banner_timer = 1.4
		AudioSynth.play_boost_chime(2)
	else:
		var wtype := str(sk.get("type", "sword"))
		var is_magic := wtype in ["fire", "frost", "light", "lightning", "seal", "staff"]
		party_actors[active_hero_idx].play_oneshot_then_idle("cast" if is_magic else "attack")
		cam_rig.rack_focus_to(boss_node.position + Vector3(0, 2.2, 0), 0.92, 9.5)
		var target_center := boss_node.position + Vector3(0.0, 1.8, 0.0)
		_vfx.spawn_skill_vfx(_map_vfx_type(wtype), caster_pos, target_center, boost_level)

		var is_weak := boss_weaknesses.has(wtype)
		if is_weak:
			revealed_weaknesses[wtype] = true
		var total_hits := int(sk.get("hits", 1)) + (boost_level if int(sk.get("sp", 0)) == 0 else 0)
		var dmg := int(float(hero["atk"]) * float(sk.get("power", 1.0)) * mult * (2.0 if boss_broken else (1.35 if is_weak else 1.0)))
		boss_hp = maxi(0, boss_hp - dmg)

		if boss_actor != null:
			boss_actor.play_oneshot_then_idle("hurt")
			boss_actor.flash_hit()
		elif boss_sprite != null:
			boss_sprite.modulate = Color(2.4, 2.4, 2.4, 1.0)
			create_tween().tween_property(boss_sprite, "modulate", Color.WHITE, 0.14)

		var triggered_break := false
		if is_weak and not boss_broken:
			boss_shield = maxi(0, boss_shield - total_hits)
			if boss_shield == 0:
				boss_broken = true
				triggered_break = true
				_hitstop_timer = 0.085
				if not GameState.reduced_motion:
					cam_rig.add_trauma(0.88)
				_spawn_36_crystal_shards(target_center, boss_phase2)
				_vfx.spawn_damage_number(boss_node.position + Vector3(-0.7, 2.7, 0.5), "BREAK! -%d" % dmg, "break")
				AdaptiveBGM.duck_for_impact(0.45, -11.0)
				_banner_lbl.text = GameState.t("破防 BREAK!  %d 伤害!" % dmg, "BREAK!  %d DMG!" % dmg)
				_banner_timer = 1.9
		if not triggered_break:
			if not GameState.reduced_motion:
				cam_rig.add_trauma(0.45 if is_weak else 0.22)
			_vfx.spawn_damage_number(
				boss_node.position + Vector3(-0.7, 2.7, 0.5),
				("WEAK! -%d" % dmg) if is_weak else ("-%d" % dmg),
				"weak" if is_weak else "normal"
			)
			AdaptiveBGM.duck_for_impact(0.22, -6.0)
			_banner_lbl.text = "%s %d!" % [("WEAK! " if is_weak else ""), dmg]
			_banner_timer = 1.3
		AudioSynth.play_hit_or_break(triggered_break, is_weak)

		# LIVE PHASE-2 TRANSFORMATION (<= 50% HP on Painted Beauty Boss!)
		if is_boss_fight and not boss_phase2 and boss_hp > 0 and boss_hp <= int(boss_max_hp * 0.5):
			_trigger_yaksha_phase2_transformation(true)

		if boss_hp <= 0:
			battle_over = true
			var rewards := GameState.award_battle_victory(enemy_id)
			for actor in party_actors:
				actor.play_state("victory", true)
			var lv_note := ""
			if bool(rewards.get("leveled_up", false)):
				lv_note = GameState.t(
					" · ★ 全员升至 Lv.%d!" % int(rewards["new_level"]),
					" · ★ LEVEL UP Lv.%d!" % int(rewards["new_level"])
				)
			_banner_lbl.text = GameState.t(
				"伏魔胜利！+%d文 · +%d EXP%s  按 [Enter]/[F1] 返回" % [rewards["gold"], rewards["exp"], lv_note],
				"VICTORY! +%d Wen · +%d EXP%s  Press [Enter]/[F1]" % [rewards["gold"], rewards["exp"], lv_note]
			)
			_banner_timer = 99.0

	_refresh_hud()
	if not battle_over:
		await get_tree().create_timer(0.85).timeout
		_advance_turn()


func _advance_turn() -> void:
	if GameState.party.is_empty():
		return
	if active_hero_idx < GameState.party.size() - 1:
		_begin_hero_turn(active_hero_idx + 1)
	else:
		if boss_broken:
			boss_broken = false
			boss_shield = boss_max_shield
			_banner_lbl.text = GameState.t("妖邪从破防中重聚护盾！", "Foe recovers its guard!")
			_banner_timer = 1.4
		else:
			if boss_actor != null:
				boss_actor.play_oneshot_then_idle("attack")
			cam_rig.rack_focus_to(boss_node.position + Vector3(0, 2.2, 0), 0.9, 11.0)
			var p2_mult := 1.30 if GameState.party.size() <= 2 else 1.35
			var dmg := int(float(enemy_atk) * (p2_mult if boss_phase2 else 1.0))
			var target_i := randi() % GameState.party.size()
			GameState.party[target_i]["hp"] = maxi(1, int(GameState.party[target_i]["hp"]) - dmg)
			party_actors[target_i].play_oneshot_then_idle("hurt")
			party_actors[target_i].flash_hit()
			_vfx.spawn_skill_vfx(
				"frost" if boss_phase2 else "fire",
				boss_node.position + Vector3(0, 1.8, 0),
				party_nodes[target_i].position + Vector3(0, 1.1, 0),
				2 if boss_phase2 else 1
			)
			_vfx.spawn_damage_number(party_nodes[target_i].position + Vector3(0, 2.3, 0), "-%d" % dmg, "enemy_hit")
			if not GameState.reduced_motion:
				cam_rig.add_trauma(0.55)
			AudioSynth.play_hit_or_break(false, false)
			if is_boss_fight and boss_phase2:
				_banner_lbl.text = GameState.t("青面夜叉 · 裂心鬼爪 -%d!" % dmg, "Azure Yaksha · Heart-Rending Claw -%d!" % dmg)
			elif is_boss_fight:
				_banner_lbl.text = GameState.t("胭脂画皮 · 魅影红绫 -%d!" % dmg, "Painted Beauty · Crimson Silk -%d!" % dmg)
			else:
				_banner_lbl.text = GameState.t(
					"%s · 阴风袭来 -%d!" % [_get_current_enemy_display_name(), dmg],
					"%s · Spectral Strike -%d!" % [_get_current_enemy_display_name(), dmg]
				)
			_banner_timer = 1.3
		_refresh_hud()
		await get_tree().create_timer(0.75).timeout
		_begin_hero_turn(0)


func _process(delta: float) -> void:
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - delta)
		return

	var t := Time.get_ticks_msec() * 0.003
	if boss_sprite != null:
		boss_sprite.position.y = sin(t * 2.1) * 0.14

	if boss_phase2 and _boss_aura_light != null and is_instance_valid(_boss_aura_light):
		_boss_aura_light.light_energy = 4.2 + sin(t * 2.6) * 0.75

	for i in range(_shards.size() - 1, -1, -1):
		var s := _shards[i]
		var nd: Node3D = s["node"]
		s["vel"].y -= 18.0 * delta
		nd.position += s["vel"] * delta
		nd.rotation += Vector3(4.5, 6.2, 3.1) * delta
		if nd.position.y < 0.15:
			nd.position.y = 0.15
			s["vel"].y = absf(s["vel"].y) * 0.35
		s["life"] -= delta
		if s["life"] <= 0.0:
			nd.queue_free()
			_shards.remove_at(i)

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_lbl.text = ""

	# Anchor world-space projected Boss Shield Crest, Weakness Pills & HP Bar cleanly beneath Boss
	if _boss_world_badge != null and cam_rig != null and cam_rig.camera != null and is_instance_valid(boss_node):
		var world_anchor := boss_node.global_position + Vector3(0.0, -0.25, 0.0)
		var cam := cam_rig.camera
		var in_front := not cam.is_position_behind(world_anchor)
		_boss_world_badge.visible = in_front
		if in_front:
			var screen_pt := cam.unproject_position(world_anchor)
			var vp_size := get_viewport().get_visible_rect().size
			var badge_sz := _boss_world_badge.size
			if badge_sz.x < 10.0:
				badge_sz = _boss_world_badge.get_combined_minimum_size()
			var bx := clampf(screen_pt.x - badge_sz.x * 0.5, 24.0, maxf(24.0, vp_size.x - badge_sz.x - 24.0))
			var by := clampf(screen_pt.y + 8.0, 108.0, maxf(108.0, vp_size.y - badge_sz.y - 134.0))
			_boss_world_badge.position = Vector2(bx, by)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		battle_finished.emit(battle_over, enemy_id)
		return_to_market.emit()
		return

	if battle_over:
		if event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE)):
			battle_finished.emit(true, enemy_id)
		return

	if turn_busy:
		return

	var cmds := _get_active_commands()
	if event.is_action_pressed("boost_up"):
		_adjust_boost(1)
	elif event.is_action_pressed("boost_down"):
		_adjust_boost(-1)
	elif event.is_action_pressed("move_up"):
		selected_cmd_idx = (selected_cmd_idx - 1 + cmds.size()) % maxi(1, cmds.size())
		AudioSynth.play_ui_tick()
		_refresh_hud()
	elif event.is_action_pressed("move_down"):
		selected_cmd_idx = (selected_cmd_idx + 1) % maxi(1, cmds.size())
		AudioSynth.play_ui_tick()
		_refresh_hud()
	elif event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ENTER or event.keycode == KEY_SPACE)):
		_execute_selected_command()
