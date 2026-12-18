class_name TaiyuanMarketScene
extends Node3D
## Painted Skin: Taiyuan Nocturne — Rainy Taiyuan Dusk Market & Wang's Study Courtyard
## Dynamic 6-Act Living World with True 8-Direction Locomotion (HD2D-8DIR-01),
## organic story-driven party projection (1, 2, or 4 heroes + Act 1 escort NPC),
## act-aware world NPCs & Gurney desaturated ink-slate time-of-day atmospheres,
## detachable 0.45s Study Roof dissolve, behind-wall golden rim silhouettes,
## 4-surface footsteps + wet dust, and North Ghost-Jade Gate to Desolate Temple Road.

signal enter_desolate_road
signal enter_boss_battle
signal window_peek_triggered
signal beauty_encounter_triggered
signal daoist_warning_triggered
signal midnight_terror_triggered
signal beggar_trial_triggered
signal heart_restoration_triggered

const HERO_PIXEL_SIZE: float = 0.0086
const HERO_WORLD_HEIGHT: float = 2.15
const FOLLOW_STAGGER_M: float = 1.55
const ESCORT_LAG_M: float = 1.45
const MOVE_SPEED: float = 4.65
const STEP_DIST_INTERVAL: float = 0.72
const ROOF_DISSOLVE_DURATION: float = 0.45

const PAVILION_POS := Vector3(4.8, 0.0, -3.2)
const PAVILION_SCALE: float = 1.15
const WINDOW_PEEK_POS := Vector3(3.2, 0.0, -0.8)
const WATCHMAN_POS := Vector3(-5.05, 0.0, 3.55)
const APOTHECARY_POS := Vector3(4.3, 0.0, 1.35)
const WATCHTOWER_POS := Vector3(-6.2, 0.0, -4.6)

# Act-aware Story NPC coordinates (unobstructed foreground rain-slick courtyard south of bridge parapet!)
const BEAUTY_NPC_POS := Vector3(-1.15, 0.0, 3.30)
const DAOIST_NPC_POS := Vector3(-1.35, 0.0, 3.35)
const BEGGAR_NPC_POS := Vector3(-1.25, 0.0, 3.35)

var _portal_pos: Vector3 = Vector3(0.0, 0.2, -7.2)

var _world_env: WorldEnvironment = null
var _moon_light: DirectionalLight3D = null
var _camera_rig: HD2DCameraRig
var _atmo: GothicRainAtmosphere
var _dialogue_ui: RPGDialogueShopUI

var _heroes: Array[Dictionary] = []
var _escort_id: String = ""
var _escort_holder: Node3D = null
var _escort_actor: HD2DAnimatedActor = null
var _trail_points: Array[Vector3] = []
var _step_dist_accum: float = 0.0
var _portal_cooldown: float = 0.0
var _capture_frozen: bool = false

# Detachable Roof dissolve state
var _roof_meshes: Array[MeshInstance3D] = []
var _roof_dissolved: bool = false
var _roof_tween: Tween = null
var _roof_alpha: float = 0.0

# Interactable visual markers & persistent + act-aware NPCs
var _window_beacon: MeshInstance3D = null
var _portal_beacon: MeshInstance3D = null
var _npc_zhao: HD2DAnimatedActor = null
var _npc_zhou: HD2DAnimatedActor = null
var _npc_beauty: HD2DAnimatedActor = null
var _npc_daoist: HD2DAnimatedActor = null
var _npc_beggar: HD2DAnimatedActor = null

# Exploration HUD
var _hud_layer := CanvasLayer.new()
var _hud_root := Control.new()
var _zone_panel: PanelContainer
var _zone_title_lbl := Label.new()
var _zone_sub_lbl := Label.new()
var _prompt_panel: PanelContainer
var _prompt_lbl := Label.new()
var _controls_lbl := Label.new()
var _toast_lbl := Label.new()
var _toast_timer: float = 0.0
var _hud_visible: bool = true

var _active_interactable: String = ""
var _elapsed: float = 0.0
var _flicker_lights: Array[Dictionary] = []


func _ready() -> void:
	_build_environment_and_diorama()
	_build_persistent_npcs()
	_build_story_npcs()
	rebuild_active_party(false)
	_build_hud_and_dialogue_ui()
	_setup_camera()
	_connect_gamestate_signals()
	refresh_act_staging()
	refresh_ui()
	if AdaptiveBGM != null and AdaptiveBGM.has_method("set_mood"):
		AdaptiveBGM.set_mood("town")


func _get_gs() -> Node:
	return get_node_or_null("/root/GameState") if is_inside_tree() else null


func _connect_gamestate_signals() -> void:
	var gs := _get_gs()
	if gs == null:
		return
	if gs.has_signal("party_changed") and not gs.is_connected("party_changed", _on_gamestate_party_changed):
		gs.connect("party_changed", _on_gamestate_party_changed)


func _on_gamestate_party_changed() -> void:
	if _capture_frozen:
		return
	rebuild_active_party(true)
	refresh_act_staging()
	refresh_ui()


func _t(zh: String, en: String) -> String:
	var gs := _get_gs()
	if gs != null and gs.has_method("t"):
		return str(gs.call("t", zh, en))
	return zh


func _is_reduced_motion() -> bool:
	var gs := _get_gs()
	if gs != null and "reduced_motion" in gs:
		return bool(gs.get("reduced_motion"))
	return false


func _get_gold() -> int:
	var gs := _get_gs()
	if gs != null and "gold" in gs:
		return int(gs.get("gold"))
	return 180


func _get_inventory() -> Dictionary:
	var gs := _get_gs()
	if gs != null and "inventory" in gs and typeof(gs.get("inventory")) == TYPE_DICTIONARY:
		return gs.get("inventory")
	return {}


func _get_story_act() -> String:
	var gs := _get_gs()
	if gs != null and "story_act" in gs:
		var act_val := str(gs.get("story_act"))
		if not act_val.is_empty():
			return act_val
	return "act2_market_warning_and_peek"


func _get_escort_npc_id() -> String:
	var gs := _get_gs()
	if gs != null and "escort_npc_id" in gs:
		return str(gs.get("escort_npc_id"))
	return ""


func _has_story_flag(flag_name: String) -> bool:
	var gs := _get_gs()
	if gs == null:
		return false
	if gs.has_method("has_flag") and bool(gs.call("has_flag", flag_name)):
		return true
	if gs.has_method("has_key_item") and bool(gs.call("has_key_item", flag_name)):
		return true
	return false


func _build_environment_and_diorama() -> void:
	_world_env = HD2DSceneHelpers.build_hd2d_environment(false)
	add_child(_world_env)

	_moon_light = DirectionalLight3D.new()
	_moon_light.name = "TaiyuanMoonlight"
	_moon_light.light_color = Color(0.76, 0.80, 0.86)
	_moon_light.light_energy = 0.78
	_moon_light.shadow_enabled = true
	_moon_light.rotation_degrees = Vector3(-45.0, 28.0, 0.0)
	add_child(_moon_light)

	# Distant misty mountain & moonlit pagoda horizon panorama
	add_child(HD2DSceneHelpers.spawn_horizon_backdrop(
		"res://assets/textures/hd2d/bg_night_horizon.png",
		Vector3(0.0, 7.2, -23.5),
		Vector2(48.0, 26.0)
	))

	# Rain-slicked dark flagstones plaza (natural Octopath cobblestone UV scale 7x6 + PBR wet sheen!)
	var ground := MeshInstance3D.new()
	ground.name = "MarketFlagstones"
	var gm := PlaneMesh.new()
	gm.size = Vector2(36.0, 28.0)
	ground.mesh = gm
	var stone_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(7, 6, 1))
	stone_mat.albedo_color = Color(0.75, 0.79, 0.87)
	ground.material_override = stone_mat
	add_child(ground)

	# Outer damp grass flanks
	var grass_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(4, 10, 1))
	grass_mat.albedo_color = Color(0.58, 0.66, 0.60)
	for gx in [-11.5, 11.5]:
		var flank := MeshInstance3D.new()
		var fm := PlaneMesh.new()
		fm.size = Vector2(8.5, 26.0)
		flank.mesh = fm
		flank.material_override = grass_mat
		flank.position = Vector3(gx, 0.02, -0.5)
		add_child(flank)

	# Rain puddles / canal along flagstones for water-step contrast
	var puddle_shader := ResourceLoader.load("res://shaders/hd2d_water.gdshader") as Shader
	var canal := MeshInstance3D.new()
	canal.name = "TaiyuanMistyCanal"
	var cm := PlaneMesh.new()
	cm.size = Vector2(4.6, 26.0)
	canal.mesh = cm
	canal.position = Vector3(-3.0, -0.05, 0.0)
	if puddle_shader != null:
		var wmat := ShaderMaterial.new()
		wmat.shader = puddle_shader
		wmat.set_shader_parameter("deep_color", Color(0.08, 0.14, 0.22, 0.94))
		wmat.set_shader_parameter("foam_color", Color(0.36, 0.62, 0.68, 0.94))
		wmat.set_shader_parameter("pixel_steps", 48.0)
		canal.material_override = wmat
	add_child(canal)

	# Arched Stone Bridge spanning the canal
	var bridge := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_stone_bridge.glb", Vector3(1.16, 1.16, 1.16))
	bridge.name = "TaiyuanStoneBridge"
	bridge.position = Vector3(-3.0, 0.0, 0.8)
	add_child(bridge)

	# Scholar's Study Pavilion (hd2d_teahouse_inn.glb at scale 1.15) + detachable Roof
	var pavilion := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_teahouse_inn.glb",
		Vector3(PAVILION_SCALE, PAVILION_SCALE, PAVILION_SCALE)
	)
	pavilion.name = "ScholarsStudyPavilion"
	pavilion.position = PAVILION_POS
	add_child(pavilion)
	_collect_roof_meshes(pavilion)

	# Taiyuan Watchtower
	var tower := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_bell_tower.glb", Vector3(1.06, 1.06, 1.06))
	tower.name = "TaiyuanWatchtower"
	tower.position = WATCHTOWER_POS
	add_child(tower)

	# Rich Midground Environmental Storytelling: Wooden Market & Apothecary Stalls
	var east_stall := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_market_stall.glb", Vector3.ONE)
	east_stall.name = "EastApothecaryStall"
	east_stall.position = Vector3(7.35, 0.0, 2.55)
	east_stall.rotation_degrees.y = -28.0
	add_child(east_stall)

	var west_stall := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_market_stall.glb", Vector3.ONE)
	west_stall.name = "WestMarketStall"
	west_stall.position = Vector3(-8.85, 0.0, 3.85)
	west_stall.rotation_degrees.y = 26.0
	add_child(west_stall)

	# Outer-framed bokeh cypress & plum trees strictly at x <= -8.8 / x >= +8.5 (ZERO hero/NPC occlusion!)
	var tree_spots := [
		["pine", Vector3(-8.9, 0.0, -2.0), 1.18, 12.0],
		["maple", Vector3(-9.2, 0.0, 3.2), 1.12, -25.0],
		["pine", Vector3(-9.4, 0.0, -6.8), 1.26, 48.0],
		["maple", Vector3(8.5, 0.0, 2.2), 1.10, 20.0],
		["pine", Vector3(8.9, 0.0, -3.8), 1.22, -32.0],
		["maple", Vector3(9.2, 0.0, -7.2), 1.16, 60.0],
		# Soft-bokeh foreground crimson-plum & cypress framing trees anchoring bottom corners
		["maple", Vector3(-8.8, -0.2, 6.4), 1.14, 24.0],
		["pine", Vector3(8.8, -0.2, 6.4), 1.16, -28.0],
	]
	for ts in tree_spots:
		var mpath := "res://assets/models/hd2d_tree_pine.glb" if ts[0] == "pine" else "res://assets/models/hd2d_tree_maple.glb"
		var sc: float = float(ts[2])
		var tr := HD2DSceneHelpers.load_glb_matte(mpath, Vector3(sc, sc, sc))
		tr.position = ts[1]
		tr.rotation_degrees.y = float(ts[3])
		add_child(tr)

	# Foreground Bokeh Framing (z = 5.4..7.2): Low carved stone curb ledges + 2 sculpted foreground stone lanterns
	_build_foreground_curb_flanks()
	for fg_idx in range(2):
		var fg_pos := Vector3(-5.8, 0.0, 5.9) if fg_idx == 0 else Vector3(5.8, 0.0, 5.9)
		var fg_lantern := _build_stone_lantern_prop(fg_pos, Color(1.0, 0.64, 0.28), 0.95, 2.4, 7.6, false, true)
		fg_lantern.name = "ForegroundStoneLantern_%s" % ("W" if fg_idx == 0 else "E")
		add_child(fg_lantern)

	# Gothic Rain Atmosphere + Study Interior nested inside the Pavilion
	_atmo = GothicRainAtmosphere.new()
	_atmo.name = "MarketRainAtmosphere"
	add_child(_atmo)
	_atmo.setup_biome("market", Vector3(-11.0, 0.0, -9.5), Vector3(11.0, 8.2, 8.5))
	add_child(_atmo.build_study_interior(PAVILION_POS))

	# Sculpted Eastern hexagonal stone lanterns replacing boxy wooden posts (zero actor/NPC occlusion!)
	var lantern_posts := [
		Vector3(-7.6, 0.0, 2.3),
		Vector3(1.1, 0.0, -1.6),
		Vector3(6.8, 0.0, 1.4),
		Vector3(-4.8, 0.0, -2.6),
	]
	for lp in lantern_posts:
		add_child(_build_stone_lantern_prop(lp, Color(0.98, 0.42, 0.22), 1.0, 2.35, 7.2, false, false))

	# 2 Hero Shadow-Casting Warm Octopath Lanterns (Study Porch & Bridge Center) + Watchtower Belfry Glow
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(3.8, 2.6, 0.4), Color(1.0, 0.64, 0.30), 2.8, 9.0, true))
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(-3.0, 2.5, 1.2), Color(1.0, 0.56, 0.28), 2.7, 8.8, true))
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(-6.2, 5.2, -4.2), Color(0.96, 0.40, 0.24), 2.6, 10.0, false))

	# 3 Soft Octopath Volumetric Light Shafts (Study Doorway Candle, Arched Bridge Moonbeam, North Gate Ghost-Jade)
	var study_beam := HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(4.5, 2.8, -0.6),
		Color(1.0, 0.68, 0.30, 0.14),
		0.38,
		2.45,
		5.6,
		Vector3(14.0, 0.0, -20.0)
	)
	study_beam.name = "StudyDoorwayVolumetricBeam"
	add_child(study_beam)

	var bridge_beam := HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(-2.8, 4.2, 0.6),
		Color(0.68, 0.80, 0.98, 0.10),
		0.55,
		3.1,
		8.4,
		Vector3(10.0, 0.0, 16.0)
	)
	bridge_beam.name = "BridgeMoonlightVolumetricBeam"
	add_child(bridge_beam)

	var gate_beam := HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(0.0, 3.6, -7.0),
		Color(0.32, 0.90, 0.72, 0.11),
		0.42,
		2.5,
		7.2,
		Vector3(8.0, 0.0, -10.0)
	)
	gate_beam.name = "NorthGateJadeVolumetricBeam"
	add_child(gate_beam)

	# Candlelit Study Lattice Window Marker at Vector3(3.2, 0.0, -0.8)
	_build_window_peek_marker()

	# North Ghost-Jade Gate at _portal_pos = Vector3(0.0, 0.2, -7.2)
	_build_north_ghost_gate()


func apply_act_atmosphere(act_id: String) -> void:
	## Act-aware atmosphere modulation keeping Gurney desaturated ink-slate gamut
	## (adjustment_saturation = 0.68, glow_hdr_threshold = 1.08) across all 6 Acts.
	if _world_env == null or _world_env.environment == null or _moon_light == null:
		return
	var env := _world_env.environment
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.68
	env.glow_hdr_threshold = 1.08

	match act_id:
		"act1_morning_encounter":
			# Soft misty pale dawn
			_moon_light.light_color = Color(0.84, 0.86, 0.90)
			_moon_light.light_energy = 0.86
			env.background_color = Color(0.11, 0.13, 0.17)
			env.ambient_light_color = Color(0.35, 0.38, 0.42)
			env.ambient_light_energy = 0.54
			env.fog_light_color = Color(0.24, 0.27, 0.32)
			env.fog_density = 0.013
		"act3_seek_whisk_midnight_terror":
			# Tense midnight terror
			_moon_light.light_color = Color(0.64, 0.70, 0.82)
			_moon_light.light_energy = 0.62
			env.background_color = Color(0.05, 0.07, 0.11)
			env.ambient_light_color = Color(0.22, 0.25, 0.32)
			env.ambient_light_energy = 0.40
			env.fog_light_color = Color(0.12, 0.15, 0.21)
			env.fog_density = 0.019
		"act6_heart_restoration_epilogue", "postgame_free_roam":
			# Warm dawn clearing
			_moon_light.light_color = Color(0.94, 0.88, 0.78)
			_moon_light.light_energy = 0.92
			env.background_color = Color(0.14, 0.13, 0.14)
			env.ambient_light_color = Color(0.40, 0.38, 0.35)
			env.ambient_light_energy = 0.56
			env.fog_light_color = Color(0.26, 0.24, 0.22)
			env.fog_density = 0.012
		_:
			# Act 2, Act 4, Act 5 — Rainy gothic dusk
			_moon_light.light_color = Color(0.76, 0.80, 0.86)
			_moon_light.light_energy = 0.78
			env.background_color = Color(0.08, 0.09, 0.11)
			env.ambient_light_color = Color(0.30, 0.32, 0.36)
			env.ambient_light_energy = 0.48
			env.fog_light_color = Color(0.18, 0.20, 0.24)
			env.fog_density = 0.017 if act_id == "act5_beggar_trial" else 0.015


func _collect_roof_meshes(pavilion: Node) -> void:
	var roof_node := pavilion.find_child("Roof", true, false)
	if roof_node == null:
		return
	var stack: Array[Node] = [roof_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			_roof_meshes.append(cur as MeshInstance3D)
		for child in cur.get_children():
			stack.append(child)


func _set_roof_dissolve_alpha(a: float) -> void:
	_roof_alpha = clampf(a, 0.0, 1.0)
	for mi in _roof_meshes:
		if not is_instance_valid(mi):
			continue
		mi.transparency = _roof_alpha
		mi.visible = _roof_alpha < 0.98


func _update_roof_dissolve(should_dissolve: bool) -> void:
	if should_dissolve == _roof_dissolved:
		return
	_roof_dissolved = should_dissolve
	if _roof_tween != null and _roof_tween.is_valid():
		_roof_tween.kill()
	var target_a := 1.0 if should_dissolve else 0.0
	if _is_reduced_motion():
		_set_roof_dissolve_alpha(target_a)
		return
	_roof_tween = create_tween()
	_roof_tween.tween_method(_set_roof_dissolve_alpha, _roof_alpha, target_a, ROOF_DISSOLVE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _build_foreground_curb_flanks() -> void:
	## Low carved stone curb ledges along the foreground flanks (x = -7.8..-3.2 & +3.2..+7.8 at z = 6.2)
	var curb_root := Node3D.new()
	curb_root.name = "ForegroundStoneCurbs"
	add_child(curb_root)

	var curb_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(2.2, 0.65, 1.0))
	curb_mat.albedo_color = Color(0.66, 0.72, 0.80)
	var cap_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(2.4, 0.45, 1.0))
	cap_mat.albedo_color = Color(0.74, 0.79, 0.86)

	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(4.6, 0.34, 0.56)
	var cap_mesh := BoxMesh.new()
	cap_mesh.size = Vector3(4.76, 0.10, 0.66)
	var bollard_mesh := BoxMesh.new()
	bollard_mesh.size = Vector3(0.42, 0.58, 0.42)

	for side in [-1.0, 1.0]:
		var cx: float = side * 5.5
		var base_mi := MeshInstance3D.new()
		base_mi.mesh = base_mesh
		base_mi.material_override = curb_mat
		base_mi.position = Vector3(cx, 0.17, 6.2)
		curb_root.add_child(base_mi)

		var cap_mi := MeshInstance3D.new()
		cap_mi.mesh = cap_mesh
		cap_mi.material_override = cap_mat
		cap_mi.position = Vector3(cx, 0.39, 6.2)
		curb_root.add_child(cap_mi)

		for end_x in [side * 3.3, side * 7.7]:
			var bol := MeshInstance3D.new()
			bol.mesh = bollard_mesh
			bol.material_override = cap_mat
			bol.position = Vector3(end_x, 0.29, 6.2)
			curb_root.add_child(bol)


func _build_stone_lantern_prop(
	pos: Vector3,
	glow_color: Color,
	scale_val: float = 1.0,
	energy: float = 2.35,
	range_m: float = 7.2,
	cast_shadows: bool = false,
	flicker: bool = false
) -> Node3D:
	var root := Node3D.new()
	root.position = pos

	var lantern_glb := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_stone_lantern_prop.glb",
		Vector3(scale_val, scale_val, scale_val)
	)
	lantern_glb.name = "StoneLanternMesh"
	root.add_child(lantern_glb)

	var light := HD2DSceneHelpers.make_warm_lantern_light(
		Vector3(0.0, 1.62 * scale_val, 0.0),
		glow_color.lerp(Color(1.0, 0.72, 0.36), 0.35),
		energy,
		range_m,
		cast_shadows
	)
	root.add_child(light)
	if flicker:
		_flicker_lights.append({
			"light": light,
			"base_energy": energy,
			"phase": pos.x * 0.73 + pos.z * 0.41,
			"speed": 5.8,
		})
	return root


func _build_window_peek_marker() -> void:
	var marker := Node3D.new()
	marker.name = "StudyWindowPeekMarker"
	marker.position = WINDOW_PEEK_POS
	add_child(marker)

	# Ground candlelit sigil ring
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.58
	rm.bottom_radius = 0.58
	rm.height = 0.03
	rm.radial_segments = 12
	ring.mesh = rm
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.68, 0.28, 0.46)
	ring_mat.emission_enabled = true
	ring_mat.emission = Color(1.0, 0.56, 0.20)
	ring_mat.emission_energy_multiplier = 1.45
	ring_mat.roughness = 0.98
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ring.material_override = ring_mat
	ring.position = Vector3(0.0, 0.02, 0.0)
	marker.add_child(ring)

	# Floating candle-amber diamond beacon
	_window_beacon = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.20, 0.28, 0.20)
	_window_beacon.mesh = bm
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.76, 0.34)
	bmat.emission_enabled = true
	bmat.emission = Color(1.0, 0.58, 0.22)
	bmat.emission_energy_multiplier = 2.1
	bmat.roughness = 0.96
	bmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_window_beacon.material_override = bmat
	_window_beacon.position = Vector3(0.0, 1.35, 0.0)
	_window_beacon.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	marker.add_child(_window_beacon)

	marker.add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.0, 1.45, 0.0), Color(1.0, 0.68, 0.30), 2.1, 5.4))


func _build_north_ghost_gate() -> void:
	var gate := Node3D.new()
	gate.name = "NorthGhostJadeGate"
	gate.position = Vector3(_portal_pos.x, 0.0, _portal_pos.z)
	add_child(gate)

	var wood_mat := StandardMaterial3D.new()
	var wtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if wtex != null:
		wood_mat.albedo_texture = wtex
	wood_mat.albedo_color = Color(0.28, 0.24, 0.26)
	wood_mat.roughness = 0.98
	wood_mat.metallic = 0.0
	wood_mat.metallic_specular = 0.02
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	var roof_mat := StandardMaterial3D.new()
	var rtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_roof_slate.png")
	if rtex != null:
		roof_mat.albedo_texture = rtex
	roof_mat.albedo_color = Color(0.42, 0.48, 0.56)
	roof_mat.roughness = 0.98
	roof_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	var jade_mat := StandardMaterial3D.new()
	jade_mat.albedo_color = Color(0.26, 0.78, 0.62)
	jade_mat.emission_enabled = true
	jade_mat.emission = Color(0.22, 0.76, 0.60)
	jade_mat.emission_energy_multiplier = 1.05
	jade_mat.roughness = 0.96
	jade_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	var pillar_m := BoxMesh.new()
	pillar_m.size = Vector3(0.28, 3.2, 0.28)
	for px in [-1.55, 1.55]:
		var pil := MeshInstance3D.new()
		pil.mesh = pillar_m
		pil.material_override = wood_mat
		pil.position = Vector3(px, 1.6, 0.0)
		gate.add_child(pil)

	var lintel := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(4.1, 0.28, 0.46)
	lintel.mesh = lm
	lintel.material_override = roof_mat
	lintel.position = Vector3(0.0, 3.25, 0.0)
	gate.add_child(lintel)

	_portal_beacon = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.34, 0.42, 0.34)
	_portal_beacon.mesh = bm
	_portal_beacon.material_override = jade_mat
	_portal_beacon.position = Vector3(0.0, 2.75, 0.0)
	gate.add_child(_portal_beacon)

	var sigil := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 1.15
	sm.bottom_radius = 1.15
	sm.height = 0.03
	sm.radial_segments = 16
	sigil.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.28, 0.92, 0.72, 0.40)
	smat.emission_enabled = true
	smat.emission = Color(0.26, 0.90, 0.70)
	smat.emission_energy_multiplier = 0.85
	smat.roughness = 0.98
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sigil.material_override = smat
	sigil.position = Vector3(0.0, 0.02, 0.0)
	gate.add_child(sigil)

	gate.add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.0, 2.5, 0.4), Color(0.28, 0.84, 0.66), 1.55, 7.2))


func _make_nameplate_3d(text_str: String, color: Color = Color(0.98, 0.90, 0.64)) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text_str
	lbl.pixel_size = 0.0082
	lbl.font_size = 28
	lbl.modulate = color
	lbl.outline_modulate = Color(0.04, 0.05, 0.09, 0.95)
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = false
	lbl.position = Vector3(0.0, 2.62, 0.0)
	return lbl


func _build_persistent_npcs() -> void:
	# 1. Watchman Zhao by the stone bridge (uniform 2.15m world height)
	_npc_zhao = HD2DAnimatedActor.create_from_frames(
		"res://assets/sprites/animated/watchman_zhao_frames.tres",
		HERO_PIXEL_SIZE,
		HERO_WORLD_HEIGHT
	)
	_npc_zhao.name = "WatchmanZhao"
	_npc_zhao.position = WATCHMAN_POS
	_npc_zhao.add_child(_make_nameplate_3d("更夫赵伯", Color(0.86, 0.92, 0.98)))
	add_child(_npc_zhao)

	# 2. Apothecary Zhou by the lantern porch (uniform 2.15m world height)
	_npc_zhou = HD2DAnimatedActor.create_from_frames(
		"res://assets/sprites/animated/apothecary_zhou_frames.tres",
		HERO_PIXEL_SIZE,
		HERO_WORLD_HEIGHT
	)
	_npc_zhou.name = "ApothecaryZhou"
	_npc_zhou.position = APOTHECARY_POS
	_npc_zhou.add_child(_make_nameplate_3d("济世堂周掌柜", Color(1.0, 0.84, 0.46)))
	add_child(_npc_zhou)


func _build_story_npcs() -> void:
	# Act 1 — Crimson Painted Beauty waiting in the misty West Lane
	_npc_beauty = HD2DAnimatedActor.create_from_frames(
		"res://assets/sprites/animated/painted_beauty_frames.tres",
		HERO_PIXEL_SIZE,
		HERO_WORLD_HEIGHT
	)
	_npc_beauty.name = "StoryPaintedBeauty"
	_npc_beauty.position = BEAUTY_NPC_POS
	_npc_beauty.set_facing_dir8("se", "idle", true)
	_npc_beauty.add_child(_make_nameplate_3d("红衣孤女", Color(0.98, 0.48, 0.44)))
	_npc_beauty.visible = false
	add_child(_npc_beauty)

	# Act 2 — Iron-Crown Daoist warning Wang Sheng in the market plaza
	_npc_daoist = HD2DAnimatedActor.create_from_frames(
		"res://assets/sprites/animated/iron_daoist_frames.tres",
		HERO_PIXEL_SIZE,
		HERO_WORLD_HEIGHT
	)
	_npc_daoist.name = "StoryIronDaoist"
	_npc_daoist.position = DAOIST_NPC_POS
	_npc_daoist.set_facing_dir8("e", "idle", true)
	_npc_daoist.add_child(_make_nameplate_3d("铁冠道人", Color(0.96, 0.84, 0.48)))
	_npc_daoist.visible = false
	add_child(_npc_daoist)

	# Act 5 — Mad Beggar in the rainy market square
	_npc_beggar = HD2DAnimatedActor.create_from_frames(
		"res://assets/sprites/animated/mad_beggar_frames.tres",
		HERO_PIXEL_SIZE,
		HERO_WORLD_HEIGHT
	)
	_npc_beggar.name = "StoryMadBeggar"
	_npc_beggar.position = BEGGAR_NPC_POS
	_npc_beggar.set_facing_dir8("se", "idle", true)
	_npc_beggar.add_child(_make_nameplate_3d("市井奇丐", Color(0.56, 0.92, 0.78)))
	_npc_beggar.visible = false
	add_child(_npc_beggar)


func _get_active_party_specs() -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var gs := _get_gs()
	if gs != null and "party" in gs:
		var party_val: Variant = gs.get("party")
		if typeof(party_val) == TYPE_ARRAY:
			for entry in (party_val as Array):
				if typeof(entry) == TYPE_DICTIONARY:
					var d := entry as Dictionary
					var hid := str(d.get("id", ""))
					if hid.is_empty():
						continue
					var fpath := str(d.get("frames", "res://assets/sprites/animated/%s_frames.tres" % hid))
					specs.append({"id": hid, "frames": fpath})
	if specs.is_empty():
		specs.append({"id": "wang_sheng", "frames": "res://assets/sprites/animated/wang_sheng_frames.tres"})
	return specs


func _default_party_positions(count: int) -> Array[Vector3]:
	match count:
		1:
			return [Vector3(1.10, 0.0, 3.25)]
		2:
			return [
				Vector3(1.15, 0.0, 3.25),
				Vector3(-0.45, 0.0, 3.55),
			]
		_:
			return [
				Vector3(1.55, 0.0, 3.20),
				Vector3(-0.05, 0.0, 3.45),
				Vector3(-1.65, 0.0, 3.65),
				Vector3(-3.25, 0.0, 3.80),
			]


func _create_hero_entry(hid: String, frames_path: String, spawn_pos: Vector3) -> Dictionary:
	var holder := Node3D.new()
	holder.name = "Hero_%s" % hid
	holder.position = spawn_pos
	add_child(holder)

	var actor := HD2DAnimatedActor.create_from_frames(frames_path, HERO_PIXEL_SIZE, HERO_WORLD_HEIGHT)
	actor.name = "Sprite"
	actor.set_facing_dir8("s", "idle", true)
	actor.enable_occluded_silhouette(Color(1.0, 0.82, 0.34, 0.94), 2.0)
	holder.add_child(actor)

	return {
		"id": hid,
		"holder": holder,
		"actor": actor,
	}


func rebuild_active_party(preserve_pos: bool = false) -> void:
	## Dynamically spawns active heroes from GameState.party (1, 2, or 4) plus optional
	## GameState.escort_npc_id trailing companion with true 8-direction locomotion.
	var saved_leader_pos := Vector3(1.10, 0.0, 3.25)
	var saved_dir8 := "s"
	if preserve_pos and not _heroes.is_empty():
		var old_holder: Node3D = _heroes[0]["holder"]
		var old_actor: HD2DAnimatedActor = _heroes[0]["actor"]
		if is_instance_valid(old_holder):
			saved_leader_pos = old_holder.position
		if is_instance_valid(old_actor):
			saved_dir8 = old_actor.current_dir8

	# Clean up previous hero nodes
	for h in _heroes:
		var old_h: Node3D = h["holder"]
		if is_instance_valid(old_h):
			old_h.queue_free()
	_heroes.clear()

	# Clean up previous escort NPC node
	if is_instance_valid(_escort_holder):
		_escort_holder.queue_free()
	_escort_holder = null
	_escort_actor = null
	_escort_id = ""

	var specs := _get_active_party_specs()
	var default_positions := _default_party_positions(specs.size())
	var active_ids: Array[String] = []

	for i in range(specs.size()):
		var hid: String = str(specs[i]["id"])
		var fpath: String = str(specs[i]["frames"])
		active_ids.append(hid)
		var pos: Vector3
		if preserve_pos:
			pos = saved_leader_pos + Vector3(-float(i) * FOLLOW_STAGGER_M, 0.0, float(i) * 0.25)
		else:
			pos = default_positions[mini(i, default_positions.size() - 1)]
		var entry := _create_hero_entry(hid, fpath, pos)
		var actor: HD2DAnimatedActor = entry["actor"]
		if preserve_pos:
			actor.set_facing_dir8(saved_dir8, "idle", true)
		_heroes.append(entry)

	# Initialize breadcrumb trail behind the leader
	var lead_pos: Vector3 = (_heroes[0]["holder"] as Node3D).position
	_trail_points.clear()
	for k in range(42):
		_trail_points.append(Vector3(lead_pos.x - float(k) * 0.16, lead_pos.y, lead_pos.z + float(k) * 0.032))

	# Spawn dynamic non-combat escort NPC (e.g. "painted_beauty" in Act 1 at 1.45m lag)
	var escort_req := _get_escort_npc_id()
	if not escort_req.is_empty() and not (escort_req in active_ids):
		_escort_id = escort_req
		_escort_holder = Node3D.new()
		_escort_holder.name = "EscortNPC_%s" % _escort_id
		var escort_dist := FOLLOW_STAGGER_M * float(maxi(0, _heroes.size() - 1)) + ESCORT_LAG_M
		_escort_holder.position = _sample_trail_at_distance(escort_dist)
		add_child(_escort_holder)

		_escort_actor = HD2DAnimatedActor.create_from_frames(
			"res://assets/sprites/animated/%s_frames.tres" % _escort_id,
			HERO_PIXEL_SIZE,
			HERO_WORLD_HEIGHT
		)
		_escort_actor.name = "EscortSprite"
		_escort_actor.set_facing_dir8(saved_dir8 if preserve_pos else "e", "idle", true)
		_escort_actor.enable_occluded_silhouette(Color(1.0, 0.82, 0.34, 0.94), 2.0)
		if _escort_id == "painted_beauty":
			_escort_actor.add_child(_make_nameplate_3d("红衣孤女", Color(0.98, 0.50, 0.44)))
		_escort_holder.add_child(_escort_actor)

	# Re-bind camera rig target to new active leader
	if is_instance_valid(_camera_rig) and not _heroes.is_empty():
		_camera_rig.target = _heroes[0]["holder"] as Node3D


func refresh_act_staging() -> void:
	## Synchronizes act-aware world NPCs, atmosphere, and zone headers for Acts 1-6 & Post-Game.
	var act_id := _get_story_act()
	var escort_id := _get_escort_npc_id()
	apply_act_atmosphere(act_id)

	if is_instance_valid(_npc_beauty):
		var show_beauty := (
			act_id == "act1_morning_encounter"
			and escort_id != "painted_beauty"
			and not _has_story_flag("act1_study_hidden")
		)
		_npc_beauty.visible = show_beauty
		if show_beauty:
			_npc_beauty.position = BEAUTY_NPC_POS
			_npc_beauty.set_facing_dir8("se", "idle", false)

	if is_instance_valid(_npc_daoist):
		var show_daoist := (
			act_id == "act2_market_warning_and_peek"
			and not _has_story_flag("daoist_warned_wang")
		)
		_npc_daoist.visible = show_daoist
		if show_daoist:
			_npc_daoist.position = DAOIST_NPC_POS
			_npc_daoist.set_facing_dir8("e", "idle", false)

	if is_instance_valid(_npc_beggar):
		var show_beggar := (
			act_id == "act5_beggar_trial"
			and not _has_story_flag("swallowed_phlegm_pill")
		)
		_npc_beggar.visible = show_beggar
		if show_beggar:
			_npc_beggar.position = BEGGAR_NPC_POS
			_npc_beggar.set_facing_dir8("se", "idle", false)

	_update_zone_plate_for_act(act_id)
	_update_interact_prompt()


func _update_zone_plate_for_act(act_id: String) -> void:
	match act_id:
		"act1_morning_encounter":
			_zone_title_lbl.text = _t("◆ 第一幕 · 太原早行·城西遇姝", "◆ Act I · Taiyuan Misty Dawn")
			if _get_escort_npc_id() == "painted_beauty":
				_zone_sub_lbl.text = _t("薄雾晨光 · 引导红衣孤女赴书斋密室暂避", "Pale Dawn Mist · Escort the Maiden to the Study")
			else:
				_zone_sub_lbl.text = _t("薄雾晨光 · 西巷似乎有红衣女子抱襆独行", "Pale Dawn Mist · A Crimson Maiden Weeps in West Lane")
		"act2_market_warning_and_peek":
			_zone_title_lbl.text = _t("◆ 第二幕 · 暮市遇道·窗纸窥皮", "◆ Act II · Market Warning & Lattice Peek")
			_zone_sub_lbl.text = _t("雨夜灯火 · 听铁冠道人示警，往书斋窗下窥探", "Rainy Dusk · Heed the Daoist & Peek Into the Study")
		"act3_seek_whisk_midnight_terror":
			_zone_title_lbl.text = _t("◆ 第三幕 · 荒郊求拂·一更剜心", "◆ Act III · Exorcism Whisk & Midnight Watch")
			if _has_story_flag("whisk_talisman"):
				_zone_sub_lbl.text = _t("子夜阴风 · 速至书斋寝门悬镇邪拂尘夜宿", "Tense Midnight · Hang the Exorcism Whisk on Study Door")
			else:
				_zone_sub_lbl.text = _t("子夜阴风 · 急赴北门荒郊破庙古道寻铁冠道人", "Tense Midnight · Flee North to Find Iron-Crown Daoist")
		"act4_chen_seeks_daoist_exorcism":
			_zone_title_lbl.text = _t("◆ 第四幕 · 陈氏独行·冒雨寻道", "◆ Act IV · Lady Chen Seeks the Daoist")
			_zone_sub_lbl.text = _t("凄雨夜巷 · 速赴北门荒郊破庙古道泣请铁冠道人", "Rainy Night · Rush North to Temple Road for the Daoist")
		"act5_beggar_trial":
			_zone_title_lbl.text = _t("◆ 第五幕 · 雨市乞药·疯丐试心", "◆ Act V · Rainy Market & The Mad Beggar")
			_zone_sub_lbl.text = _t("大雨倾盆 · 寻访太原雨市中的市井奇丐求还心之药", "Heavy Rain · Seek the Mad Beggar in Taiyuan Market")
		"act6_heart_restoration_epilogue":
			_zone_title_lbl.text = _t("◆ 第六幕 · 敛尸还心·天明复生", "◆ Act VI · Heart Restoration & Dawn Clearing")
			_zone_sub_lbl.text = _t("晓雾初散 · 速回书斋抱尸敛心，裂帛急束", "Warm Dawn Clearing · Return to Study to Restore Wang Sheng")
		"postgame_free_roam":
			_zone_title_lbl.text = _t("◆ 太原晨市 · 四杰重聚自由漫游", "◆ Taiyuan Dawn · Four-Hero Reunion Free Roam")
			_zone_sub_lbl.text = _t("晓日清朗 · 济世堂备药、北门古道与旧影重游", "Clear Dawn · Explore Taiyuan Market & Temple Road")
		_:
			_zone_title_lbl.text = _t("◆ 太原暮市 · 王生书斋外院", "◆ Taiyuan Dusk Market · Wang's Courtyard")
			_zone_sub_lbl.text = _t("雨夜灯火 · 往北可赴荒郊破庙古道", "Rainy Lantern Dusk · North Gate leads to Desolate Temple Road")


func _setup_camera() -> void:
	_camera_rig = HD2DCameraRig.new()
	_camera_rig.name = "MarketCameraRig"
	if not _heroes.is_empty():
		_camera_rig.target = _heroes[0]["holder"] as Node3D
	_camera_rig.pitch_degrees = -29.0
	_camera_rig.default_fov = 24.5
	_camera_rig.distance = 23.5
	_camera_rig.focus_height = 1.05
	_camera_rig.follow_bounds = Rect2(-6.5, -5.5, 13.0, 11.5)
	add_child(_camera_rig)


func _make_hud_panel(bg_alpha: float = 0.84, border_col: Color = Color(0.84, 0.66, 0.36, 0.88), margin: int = 12) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.13, bg_alpha)
	sb.border_color = border_col
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(margin)
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _build_hud_and_dialogue_ui() -> void:
	_hud_layer.name = "MarketHUDLayer"
	_hud_layer.layer = 12
	add_child(_hud_layer)

	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)

	# Top-Left Zone Plate
	_zone_panel = _make_hud_panel(0.84, Color(0.86, 0.56, 0.30, 0.88), 10)
	_zone_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_zone_panel.offset_left = 28
	_zone_panel.offset_top = 20
	_zone_panel.offset_right = 450
	_zone_panel.offset_bottom = 84
	var zv := VBoxContainer.new()
	zv.add_theme_constant_override("separation", 2)
	_zone_title_lbl.add_theme_font_size_override("font_size", 21)
	_zone_title_lbl.add_theme_color_override("font_color", Color(0.99, 0.86, 0.48))
	zv.add_child(_zone_title_lbl)
	_zone_sub_lbl.add_theme_font_size_override("font_size", 15)
	_zone_sub_lbl.add_theme_color_override("font_color", Color(0.82, 0.86, 0.92))
	zv.add_child(_zone_sub_lbl)
	_zone_panel.add_child(zv)
	_hud_root.add_child(_zone_panel)

	# Bottom-Center Interaction Prompt
	_prompt_panel = _make_hud_panel(0.92, Color(0.96, 0.72, 0.34, 0.95), 12)
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -310
	_prompt_panel.offset_right = 310
	_prompt_panel.offset_top = -126
	_prompt_panel.offset_bottom = -70
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 21)
	_prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	_prompt_panel.add_child(_prompt_lbl)
	_prompt_panel.visible = false
	_hud_root.add_child(_prompt_panel)

	# Toast Notification
	_toast_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_lbl.offset_top = -176
	_toast_lbl.offset_bottom = -138
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 22)
	_toast_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.80))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08))
	_toast_lbl.add_theme_constant_override("outline_size", 5)
	_hud_root.add_child(_toast_lbl)

	# Bottom Controls Bar
	_controls_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_controls_lbl.offset_top = -48
	_controls_lbl.offset_bottom = -14
	_controls_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls_lbl.add_theme_font_size_override("font_size", 16)
	_controls_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.74))
	_controls_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08))
	_controls_lbl.add_theme_constant_override("outline_size", 4)
	_hud_root.add_child(_controls_lbl)

	# Reusable Dialogue & Apothecary Shop UI
	_dialogue_ui = RPGDialogueShopUI.new()
	_dialogue_ui.name = "MarketDialogueShopUI"
	_dialogue_ui.rest_requested.connect(_on_shop_rest_requested)
	_dialogue_ui.item_purchased.connect(_on_shop_item_purchased)
	add_child(_dialogue_ui)


func set_exploration_hud_visible(vis: bool) -> void:
	_hud_visible = vis
	_hud_layer.visible = vis
	if is_instance_valid(_dialogue_ui):
		if vis:
			_refresh_quest_banner()
		else:
			_dialogue_ui.update_quest_banner("", -1)


func refresh_ui() -> void:
	_update_zone_plate_for_act(_get_story_act())
	_controls_lbl.text = _t(
		"WASD 八向移动   ·   E 交互/剧情/药铺   ·   Tab 队伍   ·   F3 赴破庙古道   ·   F2 直入南院决战",
		"WASD 8-Dir Move   ·   E Interact/Story/Shop   ·   Tab Party   ·   F3 Temple Road   ·   F2 Boss Battle"
	)
	_refresh_quest_banner()
	_update_interact_prompt()


func _refresh_quest_banner() -> void:
	if not is_instance_valid(_dialogue_ui) or not _hud_visible:
		return
	var step_txt := _t("◆ 主线：探访太原暮市，轻舐书斋窗纸窥探真相", "◆ Quest: Investigate Taiyuan Market and peek through the study window")
	var gs := _get_gs()
	if gs != null and "quest_step" in gs:
		var q := RPGData.get_quest_banner_text(str(gs.get("quest_step")), str(gs.get("locale")), bool(gs.get("boss_defeated")))
		if not q.is_empty():
			step_txt = q
	_dialogue_ui.update_quest_banner(step_txt, _get_gold())


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_timer = 2.8


func _on_shop_rest_requested(cost: int) -> void:
	var gs := _get_gs()
	if gs != null:
		if gs.has_method("rest_at_inn"):
			gs.call("rest_at_inn", cost)
		else:
			if "gold" in gs:
				gs.set("gold", maxi(0, int(gs.get("gold")) - cost))
			if gs.has_method("full_heal_party"):
				gs.call("full_heal_party")
			elif "party" in gs:
				var party_arr: Array = gs.get("party")
				for m in party_arr:
					if typeof(m) == TYPE_DICTIONARY:
						m["hp"] = int(m.get("max_hp", 100))
						m["sp"] = int(m.get("max_sp", 40))
			if gs.has_method("save_game"):
				gs.call("save_game")
	_dialogue_ui.sync_shop_state(_get_gold(), _get_inventory())
	_refresh_quest_banner()
	_show_toast(_t("◆ 济世堂歇息完毕，全队 HP 与 SP 已回满！", "◆ Rested at the Apothecary — Party HP & SP fully restored!"))


func _on_shop_item_purchased(item_id: String, cost: int) -> void:
	var gs := _get_gs()
	if gs != null:
		if gs.has_method("buy_item"):
			gs.call("buy_item", item_id, cost)
		elif gs.has_method("buy_shop_item"):
			gs.call("buy_shop_item", item_id, cost)
		else:
			if "gold" in gs:
				gs.set("gold", maxi(0, int(gs.get("gold")) - cost))
			if "inventory" in gs and typeof(gs.get("inventory")) == TYPE_DICTIONARY:
				var inv: Dictionary = gs.get("inventory")
				inv[item_id] = int(inv.get(item_id, 0)) + 1
		if gs.has_method("save_game"):
			gs.call("save_game")
	_dialogue_ui.sync_shop_state(_get_gold(), _get_inventory())
	_refresh_quest_banner()


func _detect_surface(pos: Vector3) -> String:
	if absf(pos.x + 3.0) < 2.2 and absf(pos.z - 0.8) < 1.55:
		return "wood"
	if pos.x > 2.2 and pos.x < 7.4 and pos.z > -5.5 and pos.z < -0.3:
		return "wood"
	if absf(pos.x + 3.0) < 2.8:
		return "water"
	if absf(pos.x) > 7.4:
		return "grass"
	return "stone"


func _clamp_walkable_position(candidate: Vector3, prev_pos: Vector3) -> Vector3:
	var p := Vector3(clampf(candidate.x, -7.8, 7.6), 0.0, clampf(candidate.z, -7.4, 6.8))

	# Keep slight separation around visible NPCs first
	var npc_obstacles: Array[Vector3] = [WATCHMAN_POS, APOTHECARY_POS]
	if is_instance_valid(_npc_beauty) and _npc_beauty.visible:
		npc_obstacles.append(_npc_beauty.position)
	if is_instance_valid(_npc_daoist) and _npc_daoist.visible:
		npc_obstacles.append(_npc_daoist.position)
	if is_instance_valid(_npc_beggar) and _npc_beggar.visible:
		npc_obstacles.append(_npc_beggar.position)

	for npc_pos in npc_obstacles:
		var diff := Vector2(p.x - npc_pos.x, p.z - npc_pos.z)
		var dist := diff.length()
		if dist < 0.78 and dist > 0.001:
			var push := diff.normalized() * 0.78
			p.x = npc_pos.x + push.x
			p.z = npc_pos.z + push.y

	# Canal water barrier except across the Stone Bridge deck (z in [-0.45, 2.05])
	var in_canal_x := (p.x > -4.85 and p.x < -1.15)
	var on_bridge_z := (p.z >= -0.45 and p.z <= 2.05)
	if in_canal_x and not on_bridge_z:
		if absf(prev_pos.x - (-4.85)) < absf(prev_pos.x - (-1.15)):
			p.x = -4.85
		else:
			p.x = -1.15

	# Watchtower solid footprint
	if p.x < -4.2 and p.z < -2.6:
		if prev_pos.z >= -2.6:
			p.z = -2.6
		else:
			p.x = -4.2

	# Study pavilion back/side walls (front porch & doorway remain walkable so Roof dissolves!)
	if p.x > 1.9 and p.x < 7.8 and p.z < -4.6:
		p.z = -4.6

	# Slight bridge arch lift
	if absf(p.x + 3.0) < 2.1 and on_bridge_z:
		var u := 1.0 - clampf(absf(p.x + 3.0) / 2.1, 0.0, 1.0)
		p.y = 0.28 * sin(u * PI * 0.5)
	elif p.x > 2.2 and p.x < 7.2 and p.z > -4.6 and p.z < -1.2:
		p.y = 0.22
	else:
		p.y = 0.0

	return p


func _update_interact_prompt() -> void:
	if _heroes.is_empty():
		return
	var leader_pos: Vector3 = (_heroes[0]["holder"] as Node3D).position
	var act_id := _get_story_act()
	var best_id := ""
	var best_dist := 999.0

	var checks: Array = [
		["study_point", WINDOW_PEEK_POS, 2.15],
		["watchman_zhao", WATCHMAN_POS, 2.15],
		["apothecary_zhou", APOTHECARY_POS, 2.25],
		["north_gate", _portal_pos, 2.35],
	]
	if is_instance_valid(_npc_beauty) and _npc_beauty.visible:
		checks.append(["story_beauty", _npc_beauty.position, 2.25])
	if is_instance_valid(_npc_daoist) and _npc_daoist.visible:
		checks.append(["story_daoist", _npc_daoist.position, 2.25])
	if is_instance_valid(_npc_beggar) and _npc_beggar.visible:
		checks.append(["story_beggar", _npc_beggar.position, 2.30])

	for chk in checks:
		var cid: String = str(chk[0])
		var cpos: Vector3 = chk[1]
		var rad: float = float(chk[2])
		var d := Vector2(leader_pos.x - cpos.x, leader_pos.z - cpos.z).length()
		if d <= rad and d < best_dist:
			best_dist = d
			best_id = cid

	_active_interactable = best_id
	if best_id.is_empty() or not _hud_visible or (is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()):
		_prompt_panel.visible = false
		return

	_prompt_panel.visible = true
	match best_id:
		"story_beauty":
			_prompt_lbl.text = _t("[E] 询问红衣孤女", "[E] Speak with the Crimson Maiden")
		"story_daoist":
			_prompt_lbl.text = _t("[E] 听取铁冠道人示警", "[E] Hear Iron-Crown Daoist's Warning")
		"story_beggar":
			_prompt_lbl.text = _t("[E] 膝行泣求市井奇丐", "[E] Kneel & Implore the Mad Beggar")
		"study_point":
			match act_id:
				"act1_morning_encounter":
					if _get_escort_npc_id() == "painted_beauty":
						_prompt_lbl.text = _t("[E] 导红衣孤女入书斋密室", "[E] Shelter Crimson Maiden in Study")
					else:
						_prompt_lbl.text = _t("[E] 王生书斋外院 · 先赴西巷查看", "[E] Wang's Study · Check West Lane First")
				"act2_market_warning_and_peek":
					_prompt_lbl.text = _t("[E] 轻舐窗纸 · 窥探书斋", "[E] Wet Paper Lattice · Peek Into Study")
				"act3_seek_whisk_midnight_terror":
					if _has_story_flag("whisk_talisman"):
						_prompt_lbl.text = _t("[E] 悬镇邪拂尘于寝门 · 夜宿", "[E] Hang Exorcism Whisk on Door · Rest")
					else:
						_prompt_lbl.text = _t("[E] 书斋妖气森然 · 急赴北门寻道人", "[E] Demonic Aura · Flee North to Daoist")
				"act4_chen_seeks_daoist_exorcism":
					_prompt_lbl.text = _t("[E] 夫君遇害之处 · 速赴北门请道人", "[E] Study of Tragedy · Rush North for Daoist")
				"act6_heart_restoration_epilogue":
					_prompt_lbl.text = _t("[E] 抱尸敛心 · 裂帛急束", "[E] Embrace Corpse · Restore Heart & Bind")
				_:
					_prompt_lbl.text = _t("[E] 轻舐窗纸 · 窥探书斋", "[E] Wet Paper Lattice · Peek Into Study")
		"watchman_zhao":
			_prompt_lbl.text = _t("[E] 询问更夫赵伯", "[E] Speak with Watchman Zhao")
		"apothecary_zhou":
			_prompt_lbl.text = _t("[E] 济世堂周掌柜 · 歇息(30文)与药铺", "[E] Apothecary Zhou · Rest (30) & Shop")
		"north_gate":
			if act_id == "act4_chen_seeks_daoist_exorcism":
				_prompt_lbl.text = _t("[E] 冒雨赴荒郊破庙古道 · 寻铁冠道人", "[E] Rush to Desolate Road · Summon Daoist")
			else:
				_prompt_lbl.text = _t("[E] 踏上荒郊破庙古道", "[E] Enter Desolate Temple Road")


func _face_pair_toward_each_other(npc_actor: HD2DAnimatedActor) -> void:
	if _heroes.is_empty() or not is_instance_valid(npc_actor):
		return
	var leader_holder: Node3D = _heroes[0]["holder"]
	var leader_actor: HD2DAnimatedActor = _heroes[0]["actor"]
	var to_npc := Vector2(npc_actor.position.x - leader_holder.position.x, npc_actor.position.z - leader_holder.position.z)
	if to_npc.length_squared() > 0.0004:
		leader_actor.set_facing_dir8(HD2DAnimatedActor.vector_to_dir8(to_npc), "idle", false)
		npc_actor.update_locomotion(-to_npc, false)


func _trigger_interaction() -> void:
	if _active_interactable.is_empty():
		return
	var act_id := _get_story_act()
	match _active_interactable:
		"story_beauty":
			_face_pair_toward_each_other(_npc_beauty)
			if AudioSynth != null:
				AudioSynth.play_ui_tick()
			beauty_encounter_triggered.emit()
		"story_daoist":
			_face_pair_toward_each_other(_npc_daoist)
			if AudioSynth != null:
				AudioSynth.play_ui_tick()
			daoist_warning_triggered.emit()
		"story_beggar":
			_face_pair_toward_each_other(_npc_beggar)
			if AudioSynth != null:
				AudioSynth.play_ui_tick()
			beggar_trial_triggered.emit()
		"study_point":
			match act_id:
				"act1_morning_encounter":
					if _get_escort_npc_id() == "painted_beauty":
						_update_roof_dissolve(true)
						if AudioSynth != null:
							AudioSynth.play_ui_tick()
						beauty_encounter_triggered.emit()
					else:
						_show_toast(_t("◆ 城西巷口似有红衣女子抱襆哭泣，不妨先上前探问。", "◆ A weeping crimson maiden stands in West Lane — speak with her first."))
				"act3_seek_whisk_midnight_terror":
					if _has_story_flag("whisk_talisman"):
						_update_roof_dissolve(true)
						if AudioSynth != null:
							AudioSynth.play_ui_tick()
						midnight_terror_triggered.emit()
					else:
						_show_toast(_t("◆ 外斋妖鬼未除！速过北门赴荒郊破庙古道向铁冠道人求拂尘。", "◆ The demon lurks inside! Flee north to Desolate Road to seek the Daoist's whisk."))
				"act4_chen_seeks_daoist_exorcism":
					_show_toast(_t("◆ 夫君遇害于此……速赴北门荒郊破庙古道请铁冠道人前来伏妖！", "◆ Rush north to Desolate Temple Road to summon the Iron-Crown Daoist!"))
				"act6_heart_restoration_epilogue":
					_update_roof_dissolve(true)
					if AudioSynth != null:
						AudioSynth.play_boost_chime(2)
					heart_restoration_triggered.emit()
				_:
					_update_roof_dissolve(true)
					var gs_w := _get_gs()
					if gs_w != null and "quest_step" in gs_w and str(gs_w.get("quest_step")) in ["investigate_market", "peek_study_window", "scale_wall_peek"]:
						gs_w.set("quest_step", "seek_daoist_road")
						_refresh_quest_banner()
					if AudioSynth != null:
						AudioSynth.play_ui_tick()
					window_peek_triggered.emit()
		"watchman_zhao":
			_face_pair_toward_each_other(_npc_zhao)
			var gs_z := _get_gs()
			if gs_z != null and "quest_step" in gs_z and str(gs_z.get("quest_step")) == "investigate_market":
				gs_z.set("quest_step", "peek_study_window")
				_refresh_quest_banner()
			var zhao := RPGData.get_npc("watchman_zhao")
			_dialogue_ui.open_dialogue(
				str(zhao.get("name_zh", "更夫 · 老赵")),
				str(zhao.get("name_en", "Night Watchman Zhao")),
				zhao.get("lines_zh", ["梆——方才提灯路过外斋墙外，瞥见窗内红衣女子灯下竟半点人影也无！"]),
				zhao.get("lines_en", ["Clang! Passing your study with my lantern, I saw that crimson woman cast no shadow beneath the light!"]),
				false,
				"watchman_zhao"
			)
		"apothecary_zhou":
			_face_pair_toward_each_other(_npc_zhou)
			var zhou := RPGData.get_npc("apothecary_zhou")
			_dialogue_ui.open_dialogue(
				str(zhou.get("name_zh", "济世堂 · 周掌柜")),
				str(zhou.get("name_en", "Apothecary Zhou")),
				zhou.get("lines_zh", ["济世堂备有安神定魂汤、清心朱砂茶，还有百年桃木剑与古铜照妖镜；亦可花 30 文在后堂歇脚养神。"]),
				zhou.get("lines_en", ["Jishitang stocks Soul-Calming Soup, Cinnabar Clarity Tea, Century Peachwood Sword, and Ancient Exorcism Mirror; you may also rest for 30 coins."]),
				true,
				"apothecary_zhou"
			)
		"north_gate":
			if AudioSynth != null:
				AudioSynth.play_boost_chime(1)
			enter_desolate_road.emit()


func setup_capture_pose() -> void:
	## Deterministic uncluttered showcase pose respecting current GameState.party size (1, 2, or 4).
	_capture_frozen = true
	rebuild_active_party(false)
	refresh_act_staging()

	var pose_positions: Array[Vector3]
	var pose_dirs: Array[String]
	if _heroes.size() <= 1:
		pose_positions = [Vector3(0.45, 0.0, 3.30)]
		pose_dirs = ["se"]
	elif _heroes.size() == 2:
		pose_positions = [Vector3(1.15, 0.0, 3.25), Vector3(-0.65, 0.0, 3.55)]
		pose_dirs = ["sw", "se"]
	else:
		pose_positions = [
			Vector3(1.55, 0.0, 3.20),
			Vector3(-0.05, 0.0, 3.45),
			Vector3(-1.65, 0.0, 3.65),
			Vector3(-3.25, 0.0, 3.80),
		]
		pose_dirs = ["s", "se", "se", "e"]

	for i in range(mini(_heroes.size(), pose_positions.size())):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		holder.visible = true
		holder.position = pose_positions[i]
		actor.set_facing_dir8(pose_dirs[i], "idle", true)

	if is_instance_valid(_escort_holder) and is_instance_valid(_escort_actor):
		_escort_holder.visible = true
		_escort_holder.position = Vector3(-0.95, 0.0, 3.45)
		_escort_actor.set_facing_dir8("e", "idle", true)

	_set_roof_dissolve_alpha(0.0)
	_roof_dissolved = false
	if is_instance_valid(_camera_rig) and not _heroes.is_empty():
		_camera_rig.clear_focus_rack()
		_camera_rig.target = _heroes[0]["holder"] as Node3D
		_camera_rig.snap_to_target()
	_update_interact_prompt()


func setup_act1_solo_capture_pose() -> void:
	## Act 1 Showcase: Solo Wang Sheng facing "w" meeting Crimson Painted Beauty facing "e" on misty courtyard!
	_capture_frozen = true
	apply_act_atmosphere("act1_morning_encounter")

	if _heroes.is_empty() or str(_heroes[0]["id"]) != "wang_sheng":
		for h in _heroes:
			var old_h: Node3D = h["holder"]
			if is_instance_valid(old_h):
				old_h.queue_free()
		_heroes.clear()
		_heroes.append(_create_hero_entry(
			"wang_sheng",
			"res://assets/sprites/animated/wang_sheng_frames.tres",
			Vector3(1.1, 0.0, 3.25)
		))

	for i in range(_heroes.size()):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		if i == 0:
			holder.visible = true
			holder.position = Vector3(1.1, 0.0, 3.25)
			actor.set_facing_dir8("w", "idle", true)
		else:
			holder.visible = false

	if is_instance_valid(_escort_holder):
		_escort_holder.visible = false

	if is_instance_valid(_npc_beauty):
		_npc_beauty.visible = true
		_npc_beauty.position = Vector3(-1.1, 0.0, 3.25)
		_npc_beauty.set_facing_dir8("e", "idle", true)
	if is_instance_valid(_npc_daoist):
		_npc_daoist.visible = false
	if is_instance_valid(_npc_beggar):
		_npc_beggar.visible = false

	_set_roof_dissolve_alpha(0.0)
	_roof_dissolved = false
	_update_zone_plate_for_act("act1_morning_encounter")
	if is_instance_valid(_camera_rig) and not _heroes.is_empty():
		_camera_rig.clear_focus_rack()
		_camera_rig.target = _heroes[0]["holder"] as Node3D
		_camera_rig.snap_to_target()
	_update_interact_prompt()


func setup_window_peek_pose() -> void:
	## Act 2 Climax Showcase: Solo Wang Sheng showing crisp BACK 8-dir sprite peering into candlelit study!
	_capture_frozen = true
	apply_act_atmosphere("act2_market_warning_and_peek")

	if _heroes.is_empty() or str(_heroes[0]["id"]) != "wang_sheng":
		for h in _heroes:
			var old_h: Node3D = h["holder"]
			if is_instance_valid(old_h):
				old_h.queue_free()
		_heroes.clear()
		_heroes.append(_create_hero_entry(
			"wang_sheng",
			"res://assets/sprites/animated/wang_sheng_frames.tres",
			Vector3(2.15, 0.0, 1.25)
		))

	for i in range(_heroes.size()):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		if i == 0:
			holder.visible = true
			holder.position = Vector3(2.15, 0.0, 1.25)
			actor.set_facing_dir8("ne", "idle", true)
		else:
			holder.visible = false

	if is_instance_valid(_escort_holder):
		_escort_holder.visible = false
	if is_instance_valid(_npc_beauty):
		_npc_beauty.visible = false
	if is_instance_valid(_npc_daoist):
		_npc_daoist.visible = false
	if is_instance_valid(_npc_beggar):
		_npc_beggar.visible = false

	_set_roof_dissolve_alpha(1.0)
	_roof_dissolved = true
	if is_instance_valid(_camera_rig) and not _heroes.is_empty():
		_camera_rig.clear_focus_rack()
		_camera_rig.target = _heroes[0]["holder"] as Node3D
		_camera_rig.snap_to_target()
	_update_interact_prompt()


func setup_act4_chen_pov_capture_pose() -> void:
	## Act 4 POV Switch Showcase: Solo Lady Chen facing "nw" toward the rainy North Gate
	## with Watchman Zhao & Apothecary Zhou visible on the rainy courtyard.
	_capture_frozen = true
	apply_act_atmosphere("act4_chen_seeks_daoist_exorcism")

	if _heroes.is_empty() or str(_heroes[0]["id"]) != "lady_chen":
		for h in _heroes:
			var old_h: Node3D = h["holder"]
			if is_instance_valid(old_h):
				old_h.queue_free()
		_heroes.clear()
		_heroes.append(_create_hero_entry(
			"lady_chen",
			"res://assets/sprites/animated/lady_chen_frames.tres",
			Vector3(0.4, 0.0, 3.25)
		))

	for i in range(_heroes.size()):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		if i == 0:
			holder.visible = true
			holder.position = Vector3(0.4, 0.0, 3.25)
			actor.set_facing_dir8("nw", "idle", true)
		else:
			holder.visible = false

	if is_instance_valid(_escort_holder):
		_escort_holder.visible = false
	if is_instance_valid(_npc_beauty):
		_npc_beauty.visible = false
	if is_instance_valid(_npc_daoist):
		_npc_daoist.visible = false
	if is_instance_valid(_npc_beggar):
		_npc_beggar.visible = false

	if is_instance_valid(_npc_zhao):
		_npc_zhao.visible = true
		_npc_zhao.update_locomotion(Vector2(0.4 - WATCHMAN_POS.x, 3.25 - WATCHMAN_POS.z), false)
	if is_instance_valid(_npc_zhou):
		_npc_zhou.visible = true
		_npc_zhou.update_locomotion(Vector2(0.4 - APOTHECARY_POS.x, 3.25 - APOTHECARY_POS.z), false)

	_set_roof_dissolve_alpha(0.0)
	_roof_dissolved = false
	_update_zone_plate_for_act("act4_chen_seeks_daoist_exorcism")
	if is_instance_valid(_camera_rig) and not _heroes.is_empty():
		_camera_rig.clear_focus_rack()
		_camera_rig.target = _heroes[0]["holder"] as Node3D
		_camera_rig.snap_to_target()
	_update_interact_prompt()


func _process(delta: float) -> void:
	_elapsed += delta
	if _portal_cooldown > 0.0:
		_portal_cooldown = maxf(0.0, _portal_cooldown - delta)
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_lbl.text = ""

	# Animate beacons & foreground amber stone lantern flicker
	if is_instance_valid(_window_beacon):
		_window_beacon.position.y = 1.35 + sin(_elapsed * 3.2) * 0.12
		_window_beacon.rotation_degrees.y = fmod(_elapsed * 48.0, 360.0)
	if is_instance_valid(_portal_beacon):
		_portal_beacon.position.y = 2.75 + sin(_elapsed * 2.4) * 0.08
	var reduced := _is_reduced_motion()
	for fl in _flicker_lights:
		var lnode: OmniLight3D = fl["light"]
		if not is_instance_valid(lnode):
			continue
		var wave := sin(_elapsed * float(fl["speed"]) + float(fl["phase"])) * 0.55 + sin(_elapsed * float(fl["speed"]) * 1.67) * 0.45
		lnode.light_energy = float(fl["base_energy"]) * (1.0 + wave * (0.03 if reduced else 0.10))

	if _capture_frozen or _heroes.is_empty():
		return

	var modal_open := is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()
	var can_move := _hud_visible and not modal_open and (get_tree() == null or not get_tree().paused)

	var leader_holder: Node3D = _heroes[0]["holder"]
	var leader_actor: HD2DAnimatedActor = _heroes[0]["actor"]

	var move_vec := Vector2.ZERO
	if can_move:
		move_vec = Vector2(
			Input.get_axis("move_left", "move_right"),
			Input.get_axis("move_up", "move_down")
		)
	if move_vec.length() > 1.0:
		move_vec = move_vec.normalized()

	var is_moving := move_vec.length() > 0.12
	if is_moving:
		var prev_pos := leader_holder.position
		var next_pos := _clamp_walkable_position(
			prev_pos + Vector3(move_vec.x, 0.0, move_vec.y) * MOVE_SPEED * delta,
			prev_pos
		)
		var step_delta := Vector2(next_pos.x - prev_pos.x, next_pos.z - prev_pos.z).length()
		leader_holder.position = next_pos
		leader_actor.update_locomotion(move_vec, true)

		if step_delta > 0.001:
			_trail_points.push_front(next_pos)
			if _trail_points.size() > 180:
				_trail_points.resize(180)
			_step_dist_accum += step_delta
			if _step_dist_accum >= STEP_DIST_INTERVAL:
				_step_dist_accum = 0.0
				var surf := _detect_surface(next_pos)
				if AudioSynth != null:
					AudioSynth.play_footstep(surf)
				if is_instance_valid(_atmo):
					_atmo.spawn_step_dust(next_pos, surf)
	else:
		leader_actor.update_locomotion(Vector2.ZERO, false)

	# Update dynamic companion heroes along trail with 1.55m follow stagger & 8-dir locomotion
	for idx in range(1, _heroes.size()):
		var target_dist := FOLLOW_STAGGER_M * float(idx)
		var desired_pos := _sample_trail_at_distance(target_dist)
		var h_holder: Node3D = _heroes[idx]["holder"]
		var h_actor: HD2DAnimatedActor = _heroes[idx]["actor"]
		var prev_h := h_holder.position
		h_holder.position = prev_h.lerp(desired_pos, 1.0 - exp(-9.5 * delta))
		var h_vel := h_holder.position - prev_h
		var h_spd := Vector2(h_vel.x, h_vel.z).length() / maxf(delta, 0.001)
		h_actor.update_locomotion(Vector2(h_vel.x, h_vel.z), h_spd > 0.35)

	# Update optional trailing escort NPC (e.g. painted_beauty in Act 1 at 1.45m lag)
	if is_instance_valid(_escort_holder) and is_instance_valid(_escort_actor) and _escort_holder.visible:
		var escort_dist := FOLLOW_STAGGER_M * float(maxi(0, _heroes.size() - 1)) + ESCORT_LAG_M
		var desired_escort := _sample_trail_at_distance(escort_dist)
		var prev_e := _escort_holder.position
		_escort_holder.position = prev_e.lerp(desired_escort, 1.0 - exp(-7.8 * delta))
		var e_vel := _escort_holder.position - prev_e
		var e_spd := Vector2(e_vel.x, e_vel.z).length() / maxf(delta, 0.001)
		_escort_actor.update_locomotion(Vector2(e_vel.x, e_vel.z), e_spd > 0.35)

	# Smooth 0.45s detachable Roof dissolve when leader nears or enters the Study Pavilion
	var lp := leader_holder.position
	var near_study := (lp.x > 1.8 and lp.x < 7.8 and lp.z > -6.0 and lp.z < -0.3)
	_update_roof_dissolve(near_study)

	# Face persistent NPCs subtly toward active leader
	if is_instance_valid(_npc_zhao):
		_npc_zhao.update_locomotion(Vector2(lp.x - WATCHMAN_POS.x, lp.z - WATCHMAN_POS.z), false)
	if is_instance_valid(_npc_zhou):
		_npc_zhou.update_locomotion(Vector2(lp.x - APOTHECARY_POS.x, lp.z - APOTHECARY_POS.z), false)

	# North Ghost-Jade Gate walk-in transition
	if can_move and _portal_cooldown <= 0.0:
		var d_gate := Vector2(lp.x - _portal_pos.x, lp.z - _portal_pos.z).length()
		if d_gate < 1.15 and move_vec.y < -0.2:
			_portal_cooldown = 1.0
			if AudioSynth != null:
				AudioSynth.play_boost_chime(1)
			enter_desolate_road.emit()

	_update_interact_prompt()


func _sample_trail_at_distance(dist_m: float) -> Vector3:
	if _trail_points.is_empty():
		return Vector3.ZERO
	var acc := 0.0
	for i in range(_trail_points.size() - 1):
		var a := _trail_points[i]
		var b := _trail_points[i + 1]
		var seg := Vector2(b.x - a.x, b.z - a.z).length()
		if acc + seg >= dist_m and seg > 0.0001:
			var t := (dist_m - acc) / seg
			return a.lerp(b, t)
		acc += seg
	return _trail_points[_trail_points.size() - 1]


func _unhandled_input(event: InputEvent) -> void:
	if not _hud_visible:
		return
	if is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open():
		return

	if event is InputEventKey:
		var kev := event as InputEventKey
		if not kev.pressed or kev.echo:
			return
		match kev.keycode:
			KEY_F2:
				get_viewport().set_input_as_handled()
				enter_boss_battle.emit()
				return
			KEY_F3:
				get_viewport().set_input_as_handled()
				enter_desolate_road.emit()
				return
			KEY_E, KEY_ENTER, KEY_KP_ENTER:
				if not _active_interactable.is_empty():
					get_viewport().set_input_as_handled()
					_trigger_interaction()
					return
	elif event.is_action_pressed("interact"):
		if not _active_interactable.is_empty():
			get_viewport().set_input_as_handled()
			_trigger_interaction()
			return
