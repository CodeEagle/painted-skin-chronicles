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
const HERO_WORLD_HEIGHT: float = 1.68
const FOLLOW_STAGGER_M: float = 1.55
const ESCORT_LAG_M: float = 1.45
const MOVE_SPEED: float = 4.65
const STEP_DIST_INTERVAL: float = 0.72
const ROOF_DISSOLVE_DURATION: float = 0.45

const PAVILION_POS := Vector3(4.8, 0.0, -3.2)
const PAVILION_SCALE: float = 0.94
const WINDOW_PEEK_POS := Vector3(3.2, 0.0, -0.8)
const WATCHMAN_POS := Vector3(-5.65, 0.0, 3.25)
const APOTHECARY_POS := Vector3(4.3, 0.0, 1.35)
const WATCHTOWER_POS := Vector3(-6.2, 0.0, -4.6)
const NOTICEBOARD_POS := Vector3(-7.45, 0.0, -1.65)

# Canal & Arched Stone Bridge physics constants (exact match to hd2d_stone_bridge.glb at scale 1.0)
const BRIDGE_X: float = -3.0
const BRIDGE_Z: float = 0.8
const BRIDGE_CENTER := Vector3(BRIDGE_X, 0.0, BRIDGE_Z)
const BRIDGE_SCALE: float = 1.0
const BRIDGE_HALF_SPAN: float = 3.60
const BRIDGE_WALK_HALF_W: float = 1.15

# Act-aware Story NPC coordinates (strictly on West Bank or East Courtyard — ZERO over canal!)
const BEAUTY_NPC_POS := Vector3(-6.2, 0.0, 1.05)
const DAOIST_NPC_POS := Vector3(1.65, 0.0, 2.95)
const BEGGAR_NPC_POS := Vector3(-5.8, 0.0, 2.45)

var _portal_pos: Vector3 = Vector3(0.75, 0.2, -7.2)

var _world_env: WorldEnvironment = null
var _morning_sky: Sky = null
var _moon_light: DirectionalLight3D = null
var _night_horizon: MeshInstance3D = null
var _morning_sky_backdrop: MeshInstance3D = null
var _west_stone_mat: StandardMaterial3D = null
var _east_stone_mat: StandardMaterial3D = null
var _walkable_road_mat: StandardMaterial3D = null
var _grass_mat: StandardMaterial3D = null
var _canal_mat: ShaderMaterial = null
var _pollen_root: Node3D = null
var _pollen_motes: Array[Dictionary] = []
var _dusk_beams: Array[Node3D] = []
var _morning_beams: Array[Node3D] = []
var _scene_lantern_lights: Array[Dictionary] = []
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
var _npc_beauty_blocker: StaticBody3D = null
var _npc_daoist_blocker: StaticBody3D = null
var _npc_beggar_blocker: StaticBody3D = null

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
var _sway_banners: Array[Dictionary] = []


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


func _is_mobile_web() -> bool:
	var gs := _get_gs()
	if gs != null and "is_mobile_web" in gs:
		return bool(gs.get("is_mobile_web"))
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
	_world_env = HD2DSceneHelpers.build_hd2d_environment(false, true)
	add_child(_world_env)
	_morning_sky = _world_env.environment.sky

	_moon_light = DirectionalLight3D.new()
	_moon_light.name = "TaiyuanMoonlight"
	_moon_light.light_color = Color(1.0, 0.84, 0.58)
	_moon_light.light_energy = 1.04
	_moon_light.shadow_enabled = true
	_moon_light.shadow_bias = 0.04
	_moon_light.rotation_degrees = Vector3(-34.0, -42.0, 0.0)
	add_child(_moon_light)

	# Distant misty mountain & moonlit pagoda horizon panorama (Acts 2-5 twilight/night)
	_night_horizon = HD2DSceneHelpers.spawn_horizon_backdrop(
		"res://assets/textures/hd2d/bg_night_horizon.png",
		Vector3(0.0, 7.2, -23.5),
		Vector2(48.0, 26.0)
	)
	_night_horizon.visible = false
	add_child(_night_horizon)

	# Luminous Octopath morning-dawn cloudy cerulean sky backdrop (opens 15-18% cloudy sky above treeline!)
	_morning_sky_backdrop = HD2DSceneHelpers.spawn_morning_sky_backdrop(
		Vector3(1.5, 4.6, -24.5),
		Vector2(88.0, 26.0)
	)
	add_child(_morning_sky_backdrop)

	# Split Flagstone Plaza cleanly around the recessed canal trench (x in [-5.0, -1.0])
	_west_stone_mat = HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(2.2, 5.6, 1.0))
	_west_stone_mat.albedo_color = Color(0.78, 0.75, 0.69)
	var west_bank := MeshInstance3D.new()
	west_bank.name = "MarketWestBankPlaza"
	var wbm := PlaneMesh.new()
	wbm.size = Vector2(11.0, 28.0)
	west_bank.mesh = wbm
	west_bank.position = Vector3(-10.5, 0.0, 0.0)
	west_bank.material_override = _west_stone_mat
	add_child(west_bank)
	HD2DPhysicsBoundaryKit.add_walkable_floor_slab(self, "WestBankWalkableFloor", Vector3(-10.5, 0.0, 0.0), 11.0, 28.0)

	_east_stone_mat = HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(3.4, 5.6, 1.0))
	_east_stone_mat.albedo_color = Color(0.78, 0.75, 0.69)
	var east_courtyard := MeshInstance3D.new()
	east_courtyard.name = "MarketEastCourtyardPlaza"
	var ecm := PlaneMesh.new()
	ecm.size = Vector2(17.0, 28.0)
	east_courtyard.mesh = ecm
	east_courtyard.position = Vector3(7.5, 0.0, 0.0)
	east_courtyard.material_override = _east_stone_mat
	add_child(east_courtyard)
	HD2DPhysicsBoundaryKit.add_walkable_floor_slab(self, "EastCourtyardWalkableFloor", Vector3(7.5, 0.0, 0.0), 17.0, 28.0)

	# Wide lush grassy flanks framing the telephoto village edges (zero side void!)
	_grass_mat = HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(6.5, 12.0, 1.0), 1.3, false)
	_grass_mat.albedo_color = Color(0.88, 1.04, 0.68)
	for gx in [-15.8, 15.8]:
		var flank := MeshInstance3D.new()
		var fm := PlaneMesh.new()
		fm.size = Vector2(16.0, 34.0)
		flank.mesh = fm
		flank.material_override = _grass_mat
		flank.position = Vector3(gx, 0.02, -1.0)
		add_child(flank)

	# Dark sunken canal bed beneath translucent water
	var canal_bed := MeshInstance3D.new()
	canal_bed.name = "TaiyuanCanalBed"
	var bed_m := PlaneMesh.new()
	bed_m.size = Vector2(4.4, 28.0)
	canal_bed.mesh = bed_m
	canal_bed.position = Vector3(BRIDGE_X, -0.44, 0.0)
	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_color = Color(0.07, 0.12, 0.16)
	bed_mat.roughness = 0.98
	bed_mat.metallic = 0.0
	canal_bed.material_override = bed_mat
	add_child(canal_bed)

	# Recessed Sparkling Canal Water (100% visible beneath arched stone bridge!)
	var puddle_shader := ResourceLoader.load("res://shaders/hd2d_water.gdshader") as Shader
	var canal := MeshInstance3D.new()
	canal.name = "TaiyuanMistyCanal"
	var cm := PlaneMesh.new()
	cm.size = Vector2(4.4, 28.0)
	canal.mesh = cm
	canal.position = Vector3(BRIDGE_X, -0.22, 0.0)
	if puddle_shader != null:
		_canal_mat = ShaderMaterial.new()
		_canal_mat.shader = puddle_shader
		_canal_mat.set_shader_parameter("deep_color", Color(0.14, 0.28, 0.42, 0.95))
		_canal_mat.set_shader_parameter("shallow_color", Color(0.26, 0.46, 0.58, 0.95))
		_canal_mat.set_shader_parameter("foam_color", Color(0.78, 0.90, 0.94, 0.94))
		_canal_mat.set_shader_parameter("lantern_reflect_color", Color(1.0, 0.92, 0.72, 1.0))
		_canal_mat.set_shader_parameter("pixel_steps", 56.0)
		canal.material_override = _canal_mat
	add_child(canal)

	# Stone Canal Embankment Retaining Walls (石砌河岸) lining both canal edges
	var wall_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(0.5, 10.0, 1.0))
	wall_mat.albedo_color = Color(0.72, 0.74, 0.76)
	var wall_mesh := BoxMesh.new()
	wall_mesh.size = Vector3(0.32, 0.44, 28.0)
	for wall_spec in [["CanalEmbankmentWest", -5.05], ["CanalEmbankmentEast", -0.95]]:
		var wall := MeshInstance3D.new()
		wall.name = str(wall_spec[0])
		wall.mesh = wall_mesh
		wall.material_override = wall_mat
		wall.position = Vector3(float(wall_spec[1]), -0.14, 0.0)
		add_child(wall)

	# Arched Stone Bridge spanning the canal at exact scale 1.0 (flush ramps, 0.00m foot-sink!)
	var bridge := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_stone_bridge.glb", Vector3(BRIDGE_SCALE, BRIDGE_SCALE, BRIDGE_SCALE))
	bridge.name = "TaiyuanStoneBridge"
	bridge.position = BRIDGE_CENTER
	add_child(bridge)

	# Scholar's Study Pavilion (hd2d_teahouse_inn.glb at miniature-diorama scale) + detachable Roof
	var pavilion := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_teahouse_inn.glb",
		Vector3(PAVILION_SCALE, PAVILION_SCALE, PAVILION_SCALE)
	)
	pavilion.name = "ScholarsStudyPavilion"
	pavilion.position = PAVILION_POS
	add_child(pavilion)
	_collect_roof_meshes(pavilion)

	# Taiyuan Watchtower (proportioned cleanly so hillside terrace & pines breathe)
	var tower := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_bell_tower.glb", Vector3(0.88, 0.88, 0.88))
	tower.name = "TaiyuanWatchtower"
	tower.position = WATCHTOWER_POS
	add_child(tower)

	# Rich Midground Environmental Storytelling: Wooden Market & Apothecary Stalls
	var east_stall := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_market_stall.glb", Vector3(0.95, 0.95, 0.95))
	east_stall.name = "EastApothecaryStall"
	east_stall.position = Vector3(7.35, 0.0, 2.55)
	east_stall.rotation_degrees.y = -28.0
	add_child(east_stall)

	var west_stall := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_market_stall.glb", Vector3(0.95, 0.95, 0.95))
	west_stall.name = "WestMarketStall"
	west_stall.position = Vector3(-8.85, 0.0, 3.85)
	west_stall.rotation_degrees.y = 26.0
	add_child(west_stall)

	# Micro-detail town props: swaying embroidered shop banners & Taiyuan Noticeboard
	_build_town_micro_props()

	# Mid-ground lush village framing trees outside walkable lanes (full richness on Desktop & Mobile!)
	var tree_spots := [
		["pine", Vector3(-9.2, 0.0, -2.0), 1.12, 12.0],
		["maple", Vector3(-9.5, 0.0, 3.2), 1.06, -25.0],
		["pine", Vector3(-9.8, 0.0, -6.6), 1.18, 48.0],
		["pine", Vector3(9.2, 0.0, 2.4), 1.04, 20.0],
		["pine", Vector3(9.5, 0.0, -3.6), 1.16, -32.0],
		["maple", Vector3(9.8, 0.0, -7.0), 1.10, 60.0],
		# Scenic courtyard-edge focal green tree anchoring east plaza foreground
		["pine", Vector3(11.6, 0.0, 0.2), 1.14, 15.0],
		["maple", Vector3(-11.8, 0.0, 0.4), 1.12, -18.0],
	]
	for ts in tree_spots:
		var mpath := "res://assets/models/hd2d_tree_pine.glb" if ts[0] == "pine" else "res://assets/models/hd2d_tree_maple.glb"
		var sc: float = float(ts[2])
		var tr := HD2DSceneHelpers.load_glb_matte(mpath, Vector3(sc, sc, sc))
		tr.position = ts[1]
		tr.rotation_degrees.y = float(ts[3])
		add_child(tr)

	# 4-Tier Octopath Miniature Town Diorama Architecture & Lush Foliage Breakup:
	# Tier 0: Foreground Below-Road Embankment + bokeh bushes & framing trees (z = +5.8..+10.5)
	_build_foreground_embankment()
	# Tier 1: Courtyard curbs, diegetic perimeter walls + lush mossy grass verges, bushes & wildflowers
	_build_foreground_curb_flanks()
	_build_walkable_path_affordances()
	_build_diegetic_perimeter_barriers()
	_build_courtyard_foliage_and_wildflowers()
	# Tier 2 & 3: Elevated Northern Village Terrace, stepped wooden-log hillside, scenic houses,
	# Hilltop Temple Pagoda & 16-tree Pine/Cypress Skyline Forest against luminous sky!
	_build_northern_village_terrace()

	for fg_idx in range(2):
		var fg_pos := Vector3(-5.8, 0.0, 5.9) if fg_idx == 0 else Vector3(5.8, 0.0, 5.9)
		var fg_lantern := _build_stone_lantern_prop(fg_pos, Color(1.0, 0.64, 0.28), 0.92, 1.8, 7.2, false, true, true)
		fg_lantern.name = "ForegroundStoneLantern_%s" % ("W" if fg_idx == 0 else "E")
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(self, fg_lantern, Vector3(0.52, 2.15, 0.52), Transform3D(Basis.IDENTITY, fg_pos))

	# Gothic Rain Atmosphere + Study Interior nested inside the Pavilion + Morning Golden Bokeh Pollen
	_atmo = GothicRainAtmosphere.new()
	_atmo.name = "MarketRainAtmosphere"
	add_child(_atmo)
	_atmo.setup_biome("market", Vector3(-11.0, 0.0, -9.5), Vector3(11.0, 8.2, 8.5))
	var study_int := _atmo.build_study_interior(PAVILION_POS)
	add_child(study_int)
	_build_morning_pollen_motes()

	# Sculpted Eastern hexagonal stone lanterns replacing boxy wooden posts (zero actor/NPC/canal occlusion!)
	var lantern_posts := [
		Vector3(-7.6, 0.0, 2.3),
		Vector3(1.1, 0.0, -1.6),
		Vector3(6.8, 0.0, 1.4),
		Vector3(-5.45, 0.0, -2.2),
	]
	for lp in lantern_posts:
		var l_prop := _build_stone_lantern_prop(lp, Color(0.98, 0.48, 0.24), 0.96, 1.85, 7.0, false, false, true)
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(self, l_prop, Vector3(0.54, 2.20, 0.54), Transform3D(Basis.IDENTITY, lp))

	# 2 Hero Shadow-Casting Warm Octopath Lanterns (Study Porch & Bridge Center) + Watchtower Belfry Glow
	var porch_l := HD2DSceneHelpers.make_warm_lantern_light(Vector3(3.8, 2.6, 0.4), Color(1.0, 0.68, 0.34), 2.2, 8.8, true)
	add_child(porch_l)
	_scene_lantern_lights.append({"light": porch_l, "base_energy": 2.2, "morning_scale": 0.45})

	var bridge_l := HD2DSceneHelpers.make_warm_lantern_light(Vector3(-3.0, 2.5, 1.2), Color(1.0, 0.62, 0.32), 2.1, 8.5, true)
	add_child(bridge_l)
	_scene_lantern_lights.append({"light": bridge_l, "base_energy": 2.1, "morning_scale": 0.40})

	var belfry_l := HD2DSceneHelpers.make_warm_lantern_light(Vector3(-6.2, 4.8, -4.2), Color(0.98, 0.52, 0.28), 2.4, 9.6, false)
	add_child(belfry_l)
	_scene_lantern_lights.append({"light": belfry_l, "base_energy": 2.4, "morning_scale": 0.55})

	# Dusk/Night Volumetric Light Shafts (Acts 2-5)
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
	_dusk_beams.append(study_beam)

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
	_dusk_beams.append(bridge_beam)

	var gate_beam := HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(_portal_pos.x, 3.6, -7.0),
		Color(0.32, 0.90, 0.72, 0.11),
		0.42,
		2.5,
		7.2,
		Vector3(8.0, 0.0, -10.0)
	)
	gate_beam.name = "NorthGateJadeVolumetricBeam"
	add_child(gate_beam)
	_dusk_beams.append(gate_beam)

	# Warm Golden-Hour Morning Sunbeams slanting across the arched bridge & open courtyard (clear of roofs!)
	for sun_spec in [
		[Vector3(-2.6, 4.6, 1.0), Color(1.0, 0.84, 0.54, 0.09), 0.55, 2.9, 8.8, Vector3(12.0, 0.0, -22.0)],
		[Vector3(3.6, 4.6, 1.4), Color(1.0, 0.82, 0.50, 0.08), 0.50, 2.6, 7.8, Vector3(14.0, 0.0, -24.0)],
		[Vector3(0.4, 5.2, -4.4), Color(0.76, 0.84, 0.98, 0.06), 0.65, 3.2, 9.6, Vector3(10.0, 0.0, 16.0)],
	]:
		var sbeam := HD2DSceneHelpers.spawn_volumetric_beam(
			sun_spec[0], sun_spec[1], float(sun_spec[2]), float(sun_spec[3]), float(sun_spec[4]), sun_spec[5]
		)
		add_child(sbeam)
		_morning_beams.append(sbeam)

	# Candlelit Study Lattice Window Marker at Vector3(3.2, 0.0, -0.8)
	_build_window_peek_marker()

	# North Ghost-Jade Gate at _portal_pos = Vector3(0.75, 0.2, -7.2)
	_build_north_ghost_gate()


func _make_bush_cluster(
	parent: Node3D,
	pos: Vector3,
	scale_val: float,
	foliage_mats: Array[StandardMaterial3D],
	flower_mats: Array[StandardMaterial3D],
	seed_idx: int,
	add_flowers: bool = true
) -> void:
	## Octopath stepped pixel-bush cluster (layered rotated pixel-textured BoxMesh cards)
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = fposmod(float(seed_idx) * 47.3, 360.0)
	parent.add_child(holder)

	var offsets := [
		[Vector3(0.0, 0.26, 0.0), Vector3(0.74, 0.48, 0.68), Vector3(4.0, 12.0, -6.0), 0],
		[Vector3(-0.32, 0.20, 0.14), Vector3(0.56, 0.38, 0.54), Vector3(-8.0, 38.0, 7.0), 1],
		[Vector3(0.30, 0.22, -0.12), Vector3(0.58, 0.42, 0.52), Vector3(7.0, -28.0, 5.0), 2],
		[Vector3(0.04, 0.44, -0.05), Vector3(0.46, 0.30, 0.44), Vector3(-5.0, 54.0, -4.0), 2],
	]
	for o in offsets:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var sz: Vector3 = (o[1] as Vector3) * scale_val
		sm.radius = 0.55
		sm.height = 1.0
		sm.radial_segments = 6
		sm.rings = 4
		mi.mesh = sm
		mi.scale = Vector3(sz.x, sz.y * 0.92, sz.z)
		mi.position = (o[0] as Vector3) * scale_val
		mi.rotation_degrees = o[2] as Vector3
		var mat_idx: int = int(o[3]) % foliage_mats.size()
		mi.material_override = foliage_mats[mat_idx]
		holder.add_child(mi)

	if add_flowers and not flower_mats.is_empty():
		var f_mat: StandardMaterial3D = flower_mats[seed_idx % flower_mats.size()]
		var f_mat2: StandardMaterial3D = flower_mats[(seed_idx + 1) % flower_mats.size()]
		for fi in range(3):
			var ang := float(fi) * 2.15 + float(seed_idx) * 0.7
			var rad := (0.24 + float(fi % 2) * 0.14) * scale_val
			var fmi := MeshInstance3D.new()
			var fbm := BoxMesh.new()
			fbm.size = Vector3(0.11, 0.10, 0.11) * scale_val
			fmi.mesh = fbm
			fmi.position = Vector3(cos(ang) * rad, (0.42 + float(fi % 2) * 0.10) * scale_val, sin(ang) * rad)
			fmi.rotation_degrees = Vector3(12.0, ang * 57.3, -8.0)
			fmi.material_override = f_mat if fi < 2 else f_mat2
			fmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(fmi)


func _make_foliage_palette() -> Dictionary:
	var bush_mats: Array[StandardMaterial3D] = []
	for col in [
		Color(0.18, 0.28, 0.12), # deep Octopath forest-shadow moss
		Color(0.32, 0.40, 0.15), # warm olive shrubbery
		Color(0.52, 0.56, 0.21), # golden morning-sunlit crown
	]:
		var m := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(1.4, 1.4, 1.0), 1.2, false)
		m.albedo_color = col
		m.roughness = 0.96
		bush_mats.append(m)

	var flower_mats: Array[StandardMaterial3D] = []
	for fcol in [
		Color(0.98, 0.96, 0.86), # sunlit daisy white
		Color(0.76, 0.62, 0.98), # meadow lavender
		Color(0.98, 0.84, 0.30), # warm buttercup gold
		Color(0.94, 0.36, 0.40), # wild crimson blossom
	]:
		var fm := StandardMaterial3D.new()
		fm.albedo_color = fcol
		fm.roughness = 0.95
		fm.metallic = 0.0
		fm.metallic_specular = 0.04
		fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		flower_mats.append(fm)

	return {"bushes": bush_mats, "flowers": flower_mats}


func _build_foreground_embankment() -> void:
	## Tier 0 (z = +5.8..+10.5): Mossy grassy retaining bank, vertical wooden stakes,
	## lush curved-leaf pixel bushes, wildflowers & foreground bokeh pine/maple trees framing bottom corners!
	var fg_root := Node3D.new()
	fg_root.name = "Tier0ForegroundEmbankment"
	add_child(fg_root)

	var bank_grass_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(5.0, 2.2, 1.0), 1.35, false)
	bank_grass_mat.albedo_color = Color(0.52, 0.56, 0.27)

	var earth_face_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(3.6, 1.0, 1.0), 0.35, false)
	earth_face_mat.albedo_color = Color(0.46, 0.36, 0.26)

	var stake_mat := StandardMaterial3D.new()
	var btex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if btex != null:
		stake_mat.albedo_texture = btex
	stake_mat.albedo_color = Color(0.44, 0.32, 0.22)
	stake_mat.roughness = 0.96
	stake_mat.metallic = 0.0
	stake_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# Stepped grassy foreground terraces on both sides of the canal (strictly South of z = 6.15 curb barrier)
	for side_spec in [
		["West", -10.8, 11.4],
		["East", 7.8, 17.5],
	]:
		var sx: float = float(side_spec[1])
		var sw: float = float(side_spec[2])
		var turf := MeshInstance3D.new()
		turf.name = "ForegroundTurf_%s" % str(side_spec[0])
		var tm := BoxMesh.new()
		tm.size = Vector3(sw, 0.24, 3.2)
		turf.mesh = tm
		turf.material_override = bank_grass_mat
		turf.position = Vector3(sx, -0.06, 7.85)
		fg_root.add_child(turf)

		# Earthen/stone retaining cliff face dropping South at z = 9.4 (strong foreground tilt-shift depth!)
		var cliff := MeshInstance3D.new()
		cliff.name = "ForegroundEarthDrop_%s" % str(side_spec[0])
		var cm := BoxMesh.new()
		cm.size = Vector3(sw, 1.85, 2.2)
		cliff.mesh = cm
		cliff.material_override = earth_face_mat
		cliff.position = Vector3(sx, -0.98, 9.65)
		fg_root.add_child(cliff)

		# Timber retaining stakes lining the embankment edge (Octopath foreground diorama craft!)
		var stake_m := BoxMesh.new()
		stake_m.size = Vector3(0.18, 1.35, 0.18)
		var count: int = int(sw / 0.95)
		for si in range(count):
			var stx := sx - sw * 0.5 + 0.45 + float(si) * 0.95
			var stake := MeshInstance3D.new()
			stake.mesh = stake_m
			stake.material_override = stake_mat
			stake.position = Vector3(stx, -0.52 + sin(float(si) * 1.7) * 0.06, 9.35)
			stake.rotation_degrees.z = sin(float(si) * 2.3) * 3.5
			fg_root.add_child(stake)

	# Lush foreground bushes & wildflowers hugging z = 6.4..8.8 (soft near-DoF bokeh on BOTH desktop & mobile!)
	var pal := _make_foliage_palette()
	var bush_mats: Array[StandardMaterial3D] = pal["bushes"]
	var flower_mats: Array[StandardMaterial3D] = pal["flowers"]
	var fg_bushes := [
		[Vector3(-12.2, 0.0, 7.0), 1.45],
		[Vector3(-10.4, 0.0, 7.6), 1.30],
		[Vector3(-8.6, 0.0, 6.9), 1.25],
		[Vector3(-6.8, 0.0, 7.5), 1.35],
		[Vector3(-5.5, 0.0, 6.8), 1.05],
		[Vector3(-0.3, 0.0, 6.8), 1.08],
		[Vector3(1.6, 0.0, 7.4), 1.28],
		[Vector3(3.8, 0.0, 7.1), 1.35],
		[Vector3(6.4, 0.0, 7.6), 1.25],
		[Vector3(8.5, 0.0, 7.0), 1.40],
		[Vector3(10.8, 0.0, 7.5), 1.48],
		[Vector3(13.0, 0.0, 7.2), 1.42],
	]
	for idx in range(fg_bushes.size()):
		_make_bush_cluster(fg_root, fg_bushes[idx][0], float(fg_bushes[idx][1]), bush_mats, flower_mats, idx + 11, true)

	# Foreground bokeh framing trees anchoring bottom-left & bottom-right corners!
	var fg_trees := [
		["maple", Vector3(-11.4, -0.35, 7.8), 1.26, 22.0],
		["pine", Vector3(-8.4, -0.45, 8.9), 1.18, -18.0],
		["pine", Vector3(9.4, -0.35, 7.6), 1.24, -26.0],
		["maple", Vector3(12.2, -0.40, 8.2), 1.28, 34.0],
	]
	for ft in fg_trees:
		var mpath := "res://assets/models/hd2d_tree_pine.glb" if ft[0] == "pine" else "res://assets/models/hd2d_tree_maple.glb"
		var sc: float = float(ft[2])
		var tr := HD2DSceneHelpers.load_glb_matte(mpath, Vector3(sc, sc, sc))
		tr.position = ft[1]
		tr.rotation_degrees.y = float(ft[3])
		fg_root.add_child(tr)


func _build_courtyard_foliage_and_wildflowers() -> void:
	## Tier 1 (y = 0.0): Lush grassy verge patches, bushes & wildflowers hugging EVERY wall base,
	## bridge abutment, canal bank & house foundation seam — ZERO bare sterile stone edges!
	var foliage_root := Node3D.new()
	foliage_root.name = "Tier1CourtyardFoliage"
	add_child(foliage_root)

	var verge_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(2.2, 2.2, 1.0), 1.25, false)
	verge_mat.albedo_color = Color(0.54, 0.58, 0.28)

	# Irregular mossy grass turf verges softening stone seams along walls, canal edges & building bases
	var turf_patches := [
		[Vector3(-7.75, 0.015, -4.2), Vector3(1.15, 0.03, 5.8)],
		[Vector3(-7.75, 0.015, 2.6), Vector3(1.10, 0.03, 6.2)],
		[Vector3(7.55, 0.015, -4.5), Vector3(1.20, 0.03, 5.4)],
		[Vector3(7.55, 0.015, 4.2), Vector3(1.25, 0.03, 3.6)],
		[Vector3(-6.6, 0.015, -7.15), Vector3(3.2, 0.03, 1.15)],
		[Vector3(5.2, 0.015, -7.15), Vector3(5.8, 0.03, 1.20)],
		# Canal bank grassy strips flanking bridge abutments
		[Vector3(-5.55, 0.015, -4.4), Vector3(0.95, 0.03, 5.8)],
		[Vector3(-5.55, 0.015, 4.3), Vector3(0.95, 0.03, 3.2)],
		[Vector3(-0.45, 0.015, -4.4), Vector3(0.95, 0.03, 5.8)],
		[Vector3(-0.45, 0.015, 4.3), Vector3(0.95, 0.03, 3.2)],
		# Study pavilion foundation grass apron
		[Vector3(4.8, 0.015, -0.35), Vector3(4.6, 0.03, 0.85)],
		[Vector3(1.3, 0.015, -3.2), Vector3(1.1, 0.03, 4.8)],
		# South curb inner mossy trim
		[Vector3(-6.7, 0.015, 5.65), Vector3(2.8, 0.03, 0.75)],
		[Vector3(3.5, 0.015, 5.65), Vector3(8.2, 0.03, 0.75)],
	]
	for tp in turf_patches:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = tp[1]
		mi.mesh = bm
		mi.material_override = verge_mat
		mi.position = tp[0]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		foliage_root.add_child(mi)

	var pal := _make_foliage_palette()
	var bush_mats: Array[StandardMaterial3D] = pal["bushes"]
	var flower_mats: Array[StandardMaterial3D] = pal["flowers"]

	# Lush bushes & wildflowers hugging wall corners, bridge abutments, lanterns & house seams
	var courtyard_bushes := [
		# Bridge abutment floral corners
		[Vector3(-5.55, 0.0, -0.95), 0.78],
		[Vector3(-5.55, 0.0, 2.55), 0.76],
		[Vector3(-0.45, 0.0, -0.95), 0.82],
		[Vector3(-0.45, 0.0, 2.55), 0.78],
		# Study Pavilion foundation corners & garden flank
		[Vector3(1.55, 0.0, -0.95), 0.85],
		[Vector3(1.55, 0.0, -4.65), 0.92],
		[Vector3(7.45, 0.0, -0.85), 0.88],
		[Vector3(7.45, 0.0, -5.85), 1.02],
		# North wall & Gate framing foliage
		[Vector3(-6.8, 0.0, -7.05), 0.95],
		[Vector3(-5.35, 0.0, -7.05), 0.88],
		[Vector3(-0.65, 0.0, -7.05), 0.84],
		[Vector3(2.75, 0.0, -7.05), 0.94],
		[Vector3(5.65, 0.0, -7.05), 1.00],
		# West & East courtyard perimeter pockets (outside player walk lanes!)
		[Vector3(-7.75, 0.0, -2.55), 0.86],
		[Vector3(-7.75, 0.0, 0.25), 0.80],
		[Vector3(-7.75, 0.0, 5.35), 0.90],
		[Vector3(7.55, 0.0, 5.25), 0.94],
		[Vector3(3.65, 0.0, 5.55), 0.84],
		[Vector3(0.45, 0.0, 5.55), 0.82],
	]
	for idx in range(courtyard_bushes.size()):
		_make_bush_cluster(foliage_root, courtyard_bushes[idx][0], float(courtyard_bushes[idx][1]), bush_mats, flower_mats, idx + 31, true)


func _build_northern_village_terrace() -> void:
	## Tier 2 (z = -8.5..-16.2, y = +0.75..+1.85m): Elevated grassy hillside village terrace,
	## wooden-log retaining steps, scenic Ming-Qing terrace houses & hilltop Temple Pagoda focal silhouette.
	## Tier 3 (z = -14.5..-20.5): 16 varied-scale Pine & Cypress skyline trees silhouetted against bright sky!
	var north_root := Node3D.new()
	north_root.name = "Tier2And3NorthernVillageTerrace"
	add_child(north_root)

	var terrace_grass_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(12.0, 4.5, 1.0), 1.35, false)
	terrace_grass_mat.albedo_color = Color(0.54, 0.58, 0.28)

	var upper_hill_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(14.0, 5.0, 1.0), 1.30, false)
	upper_hill_mat.albedo_color = Color(0.46, 0.50, 0.24)

	var log_mat := StandardMaterial3D.new()
	var wtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if wtex != null:
		log_mat.albedo_texture = wtex
	log_mat.albedo_color = Color(0.46, 0.34, 0.23)
	log_mat.roughness = 0.96
	log_mat.metallic = 0.0
	log_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var riser_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(6.5, 0.9, 1.0), 0.35, false)
	riser_mat.albedo_color = Color(0.56, 0.48, 0.38)

	# 1) Lower stepped hillside terrace (z = -8.4..-11.6, top at y = +0.85)
	var low_terrace := MeshInstance3D.new()
	low_terrace.name = "NorthernHillsideLowerTerrace"
	var ltm := BoxMesh.new()
	ltm.size = Vector3(44.0, 0.85, 3.8)
	low_terrace.mesh = ltm
	low_terrace.material_override = terrace_grass_mat
	low_terrace.position = Vector3(0.0, 0.425, -9.8)
	north_root.add_child(low_terrace)

	# 2) Upper elevated village terrace (z = -10.8..-17.0, top at y = +1.58)
	var high_terrace := MeshInstance3D.new()
	high_terrace.name = "NorthernHillsideUpperTerrace"
	var htm := BoxMesh.new()
	htm.size = Vector3(48.0, 1.58, 6.6)
	high_terrace.mesh = htm
	high_terrace.material_override = upper_hill_mat
	high_terrace.position = Vector3(0.0, 0.79, -13.9)
	north_root.add_child(high_terrace)

	# 3) Hilltop pagoda green knoll crest (under Hilltop Temple Pagoda at (3.8, 1.95, -15.5))
	var knoll := MeshInstance3D.new()
	knoll.name = "HilltopPagodaKnoll"
	var km := BoxMesh.new()
	km.size = Vector3(11.5, 0.48, 5.2)
	knoll.mesh = km
	knoll.material_override = upper_hill_mat
	knoll.position = Vector3(3.8, 1.78, -15.4)
	north_root.add_child(knoll)

	# 4) Iconic Octopath horizontal wooden-log retaining steps ascending behind the courtyard & North Gate
	for step_i in range(3):
		var sy := 0.38 + float(step_i) * 0.46
		var sz := -8.15 - float(step_i) * 1.15
		for log_span in [[-14.5, -2.2], [-1.8, 3.2], [3.6, 15.5]]:
			var lx0: float = float(log_span[0])
			var lx1: float = float(log_span[1])
			var lw: float = lx1 - lx0
			var lcx: float = (lx0 + lx1) * 0.5
			var log_bar := MeshInstance3D.new()
			var lbm := BoxMesh.new()
			lbm.size = Vector3(lw, 0.22, 0.26)
			log_bar.mesh = lbm
			log_bar.material_override = log_mat
			log_bar.position = Vector3(lcx, sy, sz)
			north_root.add_child(log_bar)

			var riser := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(lw, 0.36, 0.14)
			riser.mesh = rm
			riser.material_override = riser_mat
			riser.position = Vector3(lcx, sy - 0.18, sz + 0.08)
			north_root.add_child(riser)

	# 5) Tier 2 Scenic Ming-Qing Hillside Houses (full Octopath village depth on BOTH Desktop & Mobile!)
	var terrace_houses := [
		["TerraceHouseWest", Vector3(-9.5, 1.5, -10.5), 0.85, 14.0],
		["TerraceHouseEast", Vector3(10.5, 1.6, -11.0), 0.85, -16.0],
		["TerraceHouseCenterWest", Vector3(-3.6, 1.58, -12.8), 0.72, 6.0],
		["TerraceHouseFarWest", Vector3(-16.2, 1.35, -9.2), 0.82, 22.0],
		["TerraceHouseFarEast", Vector3(16.6, 1.40, -9.6), 0.80, -20.0],
	]
	for hspec in terrace_houses:
		var hsc: float = float(hspec[2])
		var house := HD2DSceneHelpers.load_glb_matte(
			"res://assets/models/hd2d_teahouse_inn.glb",
			Vector3(hsc, hsc, hsc)
		)
		house.name = str(hspec[0])
		house.position = hspec[1]
		house.rotation_degrees.y = float(hspec[3])
		north_root.add_child(house)

	# 6) Hilltop Temple Pagoda Focal Silhouette standing proudly against the luminous sky!
	var hilltop_pagoda := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_bell_tower.glb",
		Vector3(0.64, 0.64, 0.64)
	)
	hilltop_pagoda.name = "HilltopTemplePagoda"
	hilltop_pagoda.position = Vector3(3.8, 1.98, -15.5)
	hilltop_pagoda.rotation_degrees.y = -8.0
	north_root.add_child(hilltop_pagoda)

	# Warm golden sanctuary window glow on the hilltop pagoda (subtle focal beacon like Reference 1's chapel!)
	var pagoda_glow := HD2DSceneHelpers.make_warm_lantern_light(
		Vector3(3.8, 3.6, -14.2),
		Color(1.0, 0.78, 0.40),
		2.8,
		9.5,
		false
	)
	north_root.add_child(pagoda_glow)

	# Lush terrace bushes & wildflowers lining the hillside crest
	var pal := _make_foliage_palette()
	var bush_mats: Array[StandardMaterial3D] = pal["bushes"]
	var flower_mats: Array[StandardMaterial3D] = pal["flowers"]
	for b_idx in range(12):
		var bx := lerpf(-15.5, 16.5, float(b_idx) / 11.0)
		var bz := -9.6 - fposmod(float(b_idx) * 1.37, 2.8)
		var by := 0.85 if bz > -10.8 else 1.58
		_make_bush_cluster(north_root, Vector3(bx, by, bz), 1.08 + fposmod(float(b_idx) * 0.19, 0.36), bush_mats, flower_mats, b_idx + 60, true)

	# 7) Tier 3: 16 Varied-Scale Pine & Cypress Skyline Forest Trees across x = -19..+19, z = -14.8..-20.2
	# Silhouetted cleanly against the bright luminous cloudy blue sky — framing the hilltop pagoda!
	var skyline_trees := [
		["pine",  Vector3(-19.0, 1.45, -15.6), 1.24,  18.0],
		["maple", Vector3(-16.4, 1.55, -17.4), 1.18, -32.0],
		["pine",  Vector3(-14.0, 1.60, -16.2), 1.34,  44.0],
		["pine",  Vector3(-11.4, 1.62, -18.2), 1.28, -14.0],
		["pine",  Vector3(-8.8,  1.58, -16.4), 1.22,  62.0],
		["maple", Vector3(-6.2,  1.65, -18.6), 1.16, -48.0],
		["pine",  Vector3(-3.8,  1.60, -17.0), 1.30,  26.0],
		["pine",  Vector3(-1.2,  1.56, -18.8), 1.12, -22.0],
		# Framing left & right of Hilltop Temple Pagoda at (3.8, 1.98, -15.5) with open sky gap above pagoda!
		["pine",  Vector3(1.1,   1.72, -16.2), 1.06,  35.0],
		["pine",  Vector3(6.8,   1.76, -16.4), 1.12, -40.0],
		["maple", Vector3(9.4,   1.65, -18.0), 1.26,  16.0],
		["pine",  Vector3(11.6,  1.62, -16.0), 1.32, -55.0],
		["pine",  Vector3(13.8,  1.68, -18.4), 1.38,  48.0],
		["maple", Vector3(16.0,  1.58, -16.8), 1.22, -18.0],
		["pine",  Vector3(17.8,  1.55, -18.2), 1.36,  72.0],
		["pine",  Vector3(19.2,  1.48, -16.0), 1.28, -28.0],
	]
	for st in skyline_trees:
		var mpath := "res://assets/models/hd2d_tree_pine.glb" if st[0] == "pine" else "res://assets/models/hd2d_tree_maple.glb"
		var sc: float = float(st[2])
		var tr := HD2DSceneHelpers.load_glb_matte(mpath, Vector3(sc, sc, sc))
		tr.position = st[1]
		tr.rotation_degrees.y = float(st[3])
		north_root.add_child(tr)


func _build_morning_pollen_motes() -> void:
	## Floating warm golden-lime sunlit bokeh pollen motes drifting gently in Act 1 morning mist.
	_pollen_root = Node3D.new()
	_pollen_root.name = "MorningBokehPollenMotes"
	add_child(_pollen_root)

	var mote_mesh := QuadMesh.new()
	mote_mesh.size = Vector2(0.16, 0.16)

	var cols := [
		Color(1.0, 0.94, 0.62, 0.68),
		Color(0.84, 0.96, 0.56, 0.60),
		Color(1.0, 0.98, 0.84, 0.72),
	]
	var mats: Array[StandardMaterial3D] = []
	for col in cols:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = Color(col.r, col.g, col.b)
		m.emission_energy_multiplier = 1.15
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.roughness = 0.98
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mats.append(m)

	for i in range(22):
		var mi := MeshInstance3D.new()
		mi.mesh = mote_mesh
		mi.material_override = mats[i % mats.size()]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bx := lerpf(-10.5, 11.5, fposmod(float(i) * 0.6180339 + 0.08, 1.0))
		var by := lerpf(0.9, 5.2, fposmod(float(i) * 0.3819660 + 0.17, 1.0))
		var bz := lerpf(-6.5, 6.2, fposmod(float(i) * 0.7548776 + 0.23, 1.0))
		var sc := 0.55 + fposmod(float(i) * 0.29, 0.95)
		mi.position = Vector3(bx, by, bz)
		mi.scale = Vector3(sc, sc, sc)
		_pollen_root.add_child(mi)
		_pollen_motes.append({
			"node": mi,
			"base": Vector3(bx, by, bz),
			"phase": float(i) * 1.13,
			"speed": 0.45 + fposmod(float(i) * 0.17, 0.45),
		})


func apply_act_atmosphere(act_id: String) -> void:
	## Act-aware atmosphere: Act 1 shines in crisp sunlit Octopath morning dawn (sky dome, golden sun,
	## lush saturation & bokeh pollen); Acts 2-5 retain atmospheric rainy gothic twilight with lifted shadows.
	if _world_env == null or _world_env.environment == null or _moon_light == null:
		return
	var env := _world_env.environment
	env.adjustment_enabled = true

	var is_morning := (act_id == "act1_morning_encounter" or act_id == "act6_heart_restoration_epilogue" or act_id == "postgame_free_roam")

	# Toggle sky backdrop, rain needles, sunbeams & golden pollen motes per time-of-day
	if is_instance_valid(_morning_sky_backdrop):
		_morning_sky_backdrop.visible = is_morning
	if is_instance_valid(_night_horizon):
		_night_horizon.visible = not is_morning
	if is_instance_valid(_pollen_root):
		_pollen_root.visible = is_morning
	for b in _morning_beams:
		if is_instance_valid(b):
			b.visible = is_morning
	for b in _dusk_beams:
		if is_instance_valid(b):
			b.visible = not is_morning
	if is_instance_valid(_atmo):
		var rain_n := _atmo.get_node_or_null("RainStreaks")
		if rain_n != null:
			rain_n.visible = not is_morning
		var rip_n := _atmo.get_node_or_null("PuddleRipples")
		if rip_n != null:
			rip_n.visible = not is_morning

	# Night-inspired cinematic chiaroscuro + HD2D-WAYFIND-01 Walkable vs Non-Walkable surface contrast!
	# Outer non-walkable setback stone stays cool & darker (~0.48), while WalkableRoadDeck pops warm & bright (~0.88)!
	var stone_tint := Color(0.46, 0.50, 0.56) if is_morning else Color(0.48, 0.52, 0.60)
	if _west_stone_mat != null:
		_west_stone_mat.albedo_color = stone_tint
	if _east_stone_mat != null:
		_east_stone_mat.albedo_color = stone_tint
	if _walkable_road_mat != null:
		_walkable_road_mat.albedo_color = Color(0.90, 0.85, 0.75) if is_morning else Color(0.86, 0.84, 0.78)
	if _grass_mat != null:
		_grass_mat.albedo_color = Color(0.42, 0.54, 0.34) if is_morning else Color(0.46, 0.56, 0.46)
	if _canal_mat != null:
		if is_morning:
			_canal_mat.set_shader_parameter("deep_color", Color(0.06, 0.12, 0.20, 0.95))
			_canal_mat.set_shader_parameter("shallow_color", Color(0.13, 0.24, 0.34, 0.95))
			_canal_mat.set_shader_parameter("foam_color", Color(0.46, 0.64, 0.72, 0.92))
			_canal_mat.set_shader_parameter("lantern_reflect_color", Color(1.0, 0.74, 0.36, 0.96))
		else:
			_canal_mat.set_shader_parameter("deep_color", Color(0.06, 0.11, 0.18, 0.95))
			_canal_mat.set_shader_parameter("shallow_color", Color(0.12, 0.21, 0.31, 0.95))
			_canal_mat.set_shader_parameter("foam_color", Color(0.40, 0.66, 0.72, 0.94))
			_canal_mat.set_shader_parameter("lantern_reflect_color", Color(1.0, 0.70, 0.34, 1.0))
	for sl in _scene_lantern_lights:
		var lnode: OmniLight3D = sl["light"]
		if is_instance_valid(lnode):
			# Keep misty-dawn lanterns & study windows glowing warmly against cool blue morning shadows!
			var mult: float = maxf(0.72, float(sl["morning_scale"]) * 1.15) if is_morning else 1.0
			lnode.light_energy = float(sl["base_energy"]) * mult

	match act_id:
		"act1_morning_encounter":
			# Cinematic Misty Golden-Hour Dawn (transfers Title Screen's cool-shadow / warm-lantern bloom & depth fog to daytime!)
			if _morning_sky == null:
				_morning_sky = HD2DSceneHelpers.make_morning_dawn_sky()
			env.background_mode = Environment.BG_SKY
			env.sky = _morning_sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_sky_contribution = 0.16
			env.ambient_light_color = Color(0.28, 0.36, 0.50)
			env.ambient_light_energy = 0.40
			env.tonemap_exposure = 0.90
			env.adjustment_brightness = 1.00
			env.adjustment_contrast = 1.04
			env.adjustment_saturation = 1.06
			env.fog_light_color = Color(0.24, 0.31, 0.43)
			env.fog_density = 0.010
			env.fog_aerial_perspective = 0.22
			env.glow_intensity = 0.48
			env.glow_bloom = 0.16
			env.glow_hdr_threshold = 1.06
			if not OS.has_feature("web"):
				env.volumetric_fog_density = 0.012
				env.volumetric_fog_albedo = Color(0.30, 0.38, 0.50)
				env.volumetric_fog_emission = Color(0.03, 0.035, 0.045)
			_moon_light.light_color = Color(1.0, 0.84, 0.58)
			_moon_light.light_energy = 1.04
			_moon_light.rotation_degrees = Vector3(-34.0, -42.0, 0.0)
		"act6_heart_restoration_epilogue", "postgame_free_roam":
			# Clear golden-hour dawn epilogue (warm raking sunlight over cool blue morning shadows)
			if _morning_sky == null:
				_morning_sky = HD2DSceneHelpers.make_morning_dawn_sky()
			env.background_mode = Environment.BG_SKY
			env.sky = _morning_sky
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_sky_contribution = 0.20
			env.ambient_light_color = Color(0.32, 0.40, 0.54)
			env.ambient_light_energy = 0.44
			env.tonemap_exposure = 0.94
			env.adjustment_brightness = 1.01
			env.adjustment_contrast = 1.04
			env.adjustment_saturation = 1.08
			env.fog_light_color = Color(0.28, 0.35, 0.48)
			env.fog_density = 0.0085
			env.fog_aerial_perspective = 0.20
			env.glow_intensity = 0.46
			env.glow_bloom = 0.15
			env.glow_hdr_threshold = 1.08
			if not OS.has_feature("web"):
				env.volumetric_fog_density = 0.009
				env.volumetric_fog_albedo = Color(0.32, 0.40, 0.52)
				env.volumetric_fog_emission = Color(0.03, 0.035, 0.045)
			_moon_light.light_color = Color(1.0, 0.86, 0.62)
			_moon_light.light_energy = 1.16
			_moon_light.rotation_degrees = Vector3(-34.0, -38.0, 0.0)
		"act3_seek_whisk_midnight_terror":
			# Tense midnight terror (atmospheric & legible, never pitch-black mud)
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.06, 0.08, 0.13)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.25, 0.29, 0.38)
			env.ambient_light_energy = 0.48
			env.tonemap_exposure = 1.02
			env.adjustment_brightness = 1.03
			env.adjustment_contrast = 1.08
			env.adjustment_saturation = 0.86
			env.fog_light_color = Color(0.14, 0.18, 0.25)
			env.fog_density = 0.015
			env.glow_hdr_threshold = 1.06
			if not OS.has_feature("web"):
				env.volumetric_fog_density = 0.020
				env.volumetric_fog_albedo = Color(0.24, 0.30, 0.40)
				env.volumetric_fog_emission = Color(0.04, 0.05, 0.08)
			_moon_light.light_color = Color(0.72, 0.78, 0.90)
			_moon_light.light_energy = 0.88
			_moon_light.rotation_degrees = Vector3(-45.0, 28.0, 0.0)
		_:
			# Act 2, Act 4, Act 5 — Atmospheric rainy gothic twilight with lifted shadows
			env.background_mode = Environment.BG_COLOR
			env.background_color = Color(0.09, 0.11, 0.15)
			env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
			env.ambient_light_color = Color(0.32, 0.35, 0.42)
			env.ambient_light_energy = 0.54
			env.tonemap_exposure = 1.05
			env.adjustment_brightness = 1.04
			env.adjustment_contrast = 1.08
			env.adjustment_saturation = 0.88
			env.fog_light_color = Color(0.19, 0.22, 0.28)
			env.fog_density = 0.014 if act_id == "act5_beggar_trial" else 0.012
			env.glow_hdr_threshold = 1.06
			if not OS.has_feature("web"):
				env.volumetric_fog_density = 0.018
				env.volumetric_fog_albedo = Color(0.28, 0.34, 0.42)
				env.volumetric_fog_emission = Color(0.05, 0.06, 0.08)
			_moon_light.light_color = Color(0.82, 0.86, 0.92)
			_moon_light.light_energy = 1.02
			_moon_light.rotation_degrees = Vector3(-45.0, 28.0, 0.0)

	# Preserve full Octopath lighting, shadows, fog & glow on mobile (zero visual degradation!)
	env.fog_enabled = true
	env.glow_enabled = true
	_moon_light.shadow_enabled = true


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


func _build_town_micro_props() -> void:
	## Hanging vertical embroidered cloth banners (swaying gently in _process) & carved Taiyuan Noticeboard.
	var props_root := Node3D.new()
	props_root.name = "TaiyuanTownMicroProps"
	add_child(props_root)

	var wood_mat := StandardMaterial3D.new()
	var wtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if wtex != null:
		wood_mat.albedo_texture = wtex
	wood_mat.albedo_color = Color(0.32, 0.24, 0.20)
	wood_mat.roughness = 0.96
	wood_mat.metallic = 0.0
	wood_mat.metallic_specular = 0.04
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var gold_trim_mat := StandardMaterial3D.new()
	gold_trim_mat.albedo_color = Color(0.86, 0.68, 0.30)
	gold_trim_mat.roughness = 0.85
	gold_trim_mat.metallic = 0.0
	gold_trim_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# 1) Two swaying vertical embroidered cloth shop banners
	var banner_specs := [
		{
			"name": "EastApothecaryBanner",
			"pos": Vector3(6.25, 0.0, 2.25),
			"rot_y": -24.0,
			"cloth_color": Color(0.66, 0.14, 0.14),
			"text": "药",
			"text_color": Color(0.99, 0.88, 0.46),
			"phase": 0.0,
		},
		{
			"name": "WestTaiyuanBanner",
			"pos": Vector3(-7.75, 0.0, 3.45),
			"rot_y": 24.0,
			"cloth_color": Color(0.14, 0.22, 0.38),
			"text": "太\n原",
			"text_color": Color(0.96, 0.88, 0.58),
			"phase": 1.65,
		},
	]
	for bspec in banner_specs:
		var holder := Node3D.new()
		holder.name = str(bspec["name"])
		holder.position = bspec["pos"]
		holder.rotation_degrees.y = float(bspec["rot_y"])
		props_root.add_child(holder)

		var pole := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.10, 2.95, 0.10)
		pole.mesh = pm
		pole.material_override = wood_mat
		pole.position = Vector3(0.0, 1.475, 0.0)
		holder.add_child(pole)

		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(0.95, 0.08, 0.08)
		arm.mesh = am
		arm.material_override = wood_mat
		arm.position = Vector3(0.42, 2.86, 0.0)
		holder.add_child(arm)

		var sway_pivot := Node3D.new()
		sway_pivot.name = "ClothSwayPivot"
		sway_pivot.position = Vector3(0.50, 2.82, 0.0)
		holder.add_child(sway_pivot)

		var cloth_mat := StandardMaterial3D.new()
		cloth_mat.albedo_color = bspec["cloth_color"]
		cloth_mat.roughness = 0.95
		cloth_mat.metallic = 0.0
		cloth_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

		var cloth := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.58, 1.24, 0.03)
		cloth.mesh = cm
		cloth.material_override = cloth_mat
		cloth.position = Vector3(0.0, -0.64, 0.0)
		sway_pivot.add_child(cloth)

		for trim_y in [-0.05, -1.24]:
			var trim := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(0.64, 0.06, 0.05)
			trim.mesh = tm
			trim.material_override = gold_trim_mat
			trim.position = Vector3(0.0, trim_y, 0.0)
			sway_pivot.add_child(trim)

		for side_z in [0.025, -0.025]:
			var lbl := Label3D.new()
			lbl.text = str(bspec["text"])
			lbl.pixel_size = 0.0092
			lbl.font_size = 38
			lbl.modulate = bspec["text_color"]
			lbl.outline_modulate = Color(0.08, 0.05, 0.04, 0.96)
			lbl.outline_size = 6
			lbl.line_spacing = -4.0
			lbl.position = Vector3(0.0, -0.62, side_z)
			if side_z < 0.0:
				lbl.rotation_degrees.y = 180.0
			sway_pivot.add_child(lbl)

		_sway_banners.append({
			"pivot": sway_pivot,
			"phase": float(bspec["phase"]),
		})

	# 2) Carved Wooden Taiyuan Noticeboard (太原告示牌) coupled 1:1 with StaticBody3D barrier
	var board := Node3D.new()
	board.name = "TaiyuanNoticeboard"

	var roof_mat := StandardMaterial3D.new()
	var rtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_roof_slate.png")
	if rtex != null:
		roof_mat.albedo_texture = rtex
	roof_mat.albedo_color = Color(0.42, 0.48, 0.56)
	roof_mat.roughness = 0.97
	roof_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_color = Color(0.86, 0.80, 0.66)
	paper_mat.roughness = 0.96
	paper_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var post_m := BoxMesh.new()
	post_m.size = Vector3(0.14, 2.35, 0.14)
	for px in [-0.74, 0.74]:
		var post := MeshInstance3D.new()
		post.mesh = post_m
		post.material_override = wood_mat
		post.position = Vector3(px, 1.175, 0.0)
		board.add_child(post)

	var panel := MeshInstance3D.new()
	var pnl_m := BoxMesh.new()
	pnl_m.size = Vector3(1.52, 1.05, 0.10)
	panel.mesh = pnl_m
	panel.material_override = wood_mat
	panel.position = Vector3(0.0, 1.56, 0.0)
	board.add_child(panel)

	# Pinned official edict notices
	var notice_specs := [
		[Vector3(-0.34, 1.60, 0.06), Vector3(0.44, 0.56, 0.02), 3.0],
		[Vector3(0.28, 1.54, 0.06), Vector3(0.50, 0.64, 0.02), -2.5],
	]
	for nspec in notice_specs:
		var sheet := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = nspec[1]
		sheet.mesh = sm
		sheet.material_override = paper_mat
		sheet.position = nspec[0]
		sheet.rotation_degrees.z = float(nspec[2])
		board.add_child(sheet)

	var eave := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(1.94, 0.18, 0.66)
	eave.mesh = em
	eave.material_override = roof_mat
	eave.position = Vector3(0.0, 2.32, 0.04)
	eave.rotation_degrees.x = 12.0
	board.add_child(eave)

	var plaque_lbl := Label3D.new()
	plaque_lbl.text = "太原告示"
	plaque_lbl.pixel_size = 0.0068
	plaque_lbl.font_size = 26
	plaque_lbl.modulate = Color(0.96, 0.86, 0.52)
	plaque_lbl.outline_modulate = Color(0.06, 0.05, 0.05, 0.96)
	plaque_lbl.outline_size = 6
	plaque_lbl.position = Vector3(0.0, 2.02, 0.08)
	board.add_child(plaque_lbl)

	var board_xform := Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(18.0), 0.0)), NOTICEBOARD_POS)
	HD2DPhysicsBoundaryKit.add_diegetic_barrier(props_root, board, Vector3(1.66, 2.35, 0.44), board_xform)


func _build_foreground_curb_flanks() -> void:
	## Low carved stone curb ledges coupled 1:1 with StaticBody3D barriers along South boundary
	var curb_root := Node3D.new()
	curb_root.name = "ForegroundStoneCurbs"
	add_child(curb_root)

	var curb_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(2.2, 0.65, 1.0))
	curb_mat.albedo_color = Color(0.66, 0.72, 0.80)
	var cap_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(2.4, 0.45, 1.0))
	cap_mat.albedo_color = Color(0.74, 0.79, 0.86)

	var bollard_mesh := BoxMesh.new()
	bollard_mesh.size = Vector3(0.42, 0.58, 0.42)

	var curb_spans := [
		[-8.3, -5.05],
		[-0.95, 8.1],
	]
	for span_idx in range(curb_spans.size()):
		var span: Array = curb_spans[span_idx]
		var x0: float = float(span[0])
		var x1: float = float(span[1])
		var w: float = x1 - x0
		var cx: float = (x0 + x1) * 0.5

		var curb_vis := Node3D.new()
		curb_vis.name = "ForegroundStoneCurb_%d" % span_idx

		var base_mesh := BoxMesh.new()
		base_mesh.size = Vector3(w, 0.34, 0.56)
		var base_mi := MeshInstance3D.new()
		base_mi.mesh = base_mesh
		base_mi.material_override = curb_mat
		base_mi.position = Vector3(0.0, 0.17, 0.0)
		curb_vis.add_child(base_mi)

		var cap_mesh := BoxMesh.new()
		cap_mesh.size = Vector3(w + 0.14, 0.10, 0.66)
		var cap_mi := MeshInstance3D.new()
		cap_mi.mesh = cap_mesh
		cap_mi.material_override = cap_mat
		cap_mi.position = Vector3(0.0, 0.39, 0.0)
		curb_vis.add_child(cap_mi)

		for end_x in [-w * 0.5 + 0.18, w * 0.5 - 0.18]:
			var bol := MeshInstance3D.new()
			bol.mesh = bollard_mesh
			bol.material_override = cap_mat
			bol.position = Vector3(end_x, 0.29, 0.0)
			curb_vis.add_child(bol)

		HD2DPhysicsBoundaryKit.add_diegetic_barrier(
			curb_root,
			curb_vis,
			Vector3(w + 0.14, 0.58, 0.66),
			Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, 6.15))
		)


func _build_walkable_path_affordances() -> void:
	## HD2D-WAYFIND-01 (v7.8): Unmistakable Walkable Thoroughfare vs Non-Walkable Border Contrast!
	## Lays bright warm swept-sandstone road ribbons framed by crisp dark runner curbs & warm stepping stones
	## tracing EVERY valid route (West Alley <-> Stone Bridge <-> East Courtyard <-> North Ghost-Jade Gate).
	var way_root := Node3D.new()
	way_root.name = "WalkableRoadAffordances"
	add_child(way_root)

	_walkable_road_mat = HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(1.6, 1.0, 1.0), 0.35, false)
	_walkable_road_mat.albedo_color = Color(0.90, 0.85, 0.75)

	var runner_curb_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(2.0, 0.35, 1.0), 0.35, false)
	runner_curb_mat.albedo_color = Color(0.28, 0.32, 0.38)

	var paver_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(0.5, 0.5, 1.0), 0.35, false)
	paver_mat.albedo_color = Color(0.98, 0.92, 0.80)

	var add_road_ribbon := func(rname: String, center_xz: Vector2, size_xz: Vector2, border_ns: bool, border_ew: bool) -> void:
		var mat_inst := _walkable_road_mat.duplicate() as StandardMaterial3D
		mat_inst.uv1_scale = Vector3(maxf(0.5, size_xz.x * 0.24), maxf(0.5, size_xz.y * 0.24), 1.0)
		var deck := MeshInstance3D.new()
		deck.name = rname
		var pm := PlaneMesh.new()
		pm.size = size_xz
		deck.mesh = pm
		deck.position = Vector3(center_xz.x, 0.016, center_xz.y)
		deck.material_override = mat_inst
		deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		way_root.add_child(deck)

		# Crisp dark stone runner curbs framing walkable borders (instant visual figure-ground separation!)
		if border_ns:
			for dz in [-size_xz.y * 0.5 - 0.11, size_xz.y * 0.5 + 0.11]:
				var cb := MeshInstance3D.new()
				var cm := BoxMesh.new()
				cm.size = Vector3(size_xz.x + 0.24, 0.045, 0.20)
				cb.mesh = cm
				cb.position = Vector3(center_xz.x, 0.022, center_xz.y + dz)
				cb.material_override = runner_curb_mat
				way_root.add_child(cb)
		if border_ew:
			for dx in [-size_xz.x * 0.5 - 0.11, size_xz.x * 0.5 + 0.11]:
				var cb2 := MeshInstance3D.new()
				var cm2 := BoxMesh.new()
				cm2.size = Vector3(0.20, 0.045, size_xz.y + 0.24)
				cb2.mesh = cm2
				cb2.position = Vector3(center_xz.x + dx, 0.022, center_xz.y)
				cb2.material_override = runner_curb_mat
				way_root.add_child(cb2)

	# 1. East Courtyard Primary Walkable Avenue (connects East Bridge Mouth -> Wang Sheng -> Apothecary -> Study Porch)
	add_road_ribbon.call("WalkableRoad_EastMain", Vector2(2.75, 2.35), Vector2(7.5, 4.1), true, false)
	# 2. West Alley Walkable Promenade (connects West Bridge Mouth -> Watchman Zhao -> Red-Clad Beauty)
	add_road_ribbon.call("WalkableRoad_WestAlley", Vector2(-6.45, 1.55), Vector2(2.9, 6.2), false, true)
	# 3. North Ghost-Jade Gate Avenue (clear unmistakable path straight North to Desolate Temple Road!)
	add_road_ribbon.call("WalkableRoad_NorthGate", Vector2(0.75, -3.45), Vector2(2.35, 7.7), false, true)

	# 4. Warm sunlit leading-line stepping stones guiding eyes onto the bridge & straight into North Gate!
	var step_mesh := BoxMesh.new()
	step_mesh.size = Vector3(0.76, 0.032, 0.44)
	for gz in [-0.8, -2.0, -3.2, -4.4, -5.6, -6.7]:
		var st := MeshInstance3D.new()
		st.mesh = step_mesh
		st.material_override = paver_mat
		st.position = Vector3(0.75 + (0.08 if int(absf(gz)) % 2 == 0 else -0.08), 0.022, gz)
		way_root.add_child(st)

	# 5. Crisp Ming-Qing Wooden Crossroads Signpost (`路牌：← 西巷石桥 ｜ ↑ 北门古道`) on East Plaza edge
	var wood_m := StandardMaterial3D.new()
	wood_m.albedo_color = Color(0.30, 0.20, 0.14)
	wood_m.roughness = 0.95
	var sign_root := Node3D.new()
	sign_root.name = "CrossroadsWayfindingSignpost"
	var post := MeshInstance3D.new()
	var post_box := BoxMesh.new()
	post_box.size = Vector3(0.14, 1.65, 0.14)
	post.mesh = post_box
	post.material_override = wood_m
	post.position = Vector3(0.0, 0.82, 0.0)
	sign_root.add_child(post)
	var plank := MeshInstance3D.new()
	var plank_box := BoxMesh.new()
	plank_box.size = Vector3(1.18, 0.34, 0.08)
	plank.mesh = plank_box
	plank.material_override = wood_m
	plank.position = Vector3(0.0, 1.38, 0.06)
	sign_root.add_child(plank)
	var sign_lbl := Label3D.new()
	sign_lbl.text = _t("← 石桥西巷  ↑ 北门古道", "← West Bridge  ↑ North Gate")
	sign_lbl.font_size = 24
	sign_lbl.pixel_size = 0.0052
	sign_lbl.modulate = Color(1.0, 0.90, 0.66)
	sign_lbl.outline_modulate = Color(0.06, 0.05, 0.04)
	sign_lbl.outline_size = 6
	sign_lbl.position = Vector3(0.0, 1.38, 0.11)
	sign_root.add_child(sign_lbl)
	HD2DPhysicsBoundaryKit.add_diegetic_barrier(
		way_root,
		sign_root,
		Vector3(0.36, 1.65, 0.36),
		Transform3D(Basis.IDENTITY, Vector3(2.25, 0.0, -0.35))
	)


func _build_diegetic_perimeter_barriers() -> void:
	## ZERO INVISIBLE WALLS: Physical Ming-Qing white-plaster tiled walls, riverside stone bollards +
	## timber guardrails, stacked market crates & watchtower stone balustrade coupled 1:1 with StaticBody3D!
	var root := Node3D.new()
	root.name = "DiegeticPerimeterBarriers"
	add_child(root)

	var plaster_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_plaster_timber.png", Vector3(3.0, 1.0, 1.0), 1.1, false)
	plaster_mat.albedo_color = Color(0.76, 0.77, 0.78)
	var slate_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_roof_slate.png", Vector3(4.0, 0.6, 1.0), 1.2, false)
	slate_mat.albedo_color = Color(0.40, 0.46, 0.54)
	var stone_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(1.5, 0.6, 1.0))
	stone_mat.albedo_color = Color(0.56, 0.61, 0.70)
	var wood_mat := StandardMaterial3D.new()
	var wtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if wtex != null:
		wood_mat.albedo_texture = wtex
	wood_mat.albedo_color = Color(0.36, 0.27, 0.21)
	wood_mat.roughness = 0.96
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	# Helper closure to build a Ming-Qing white-plaster courtyard garden wall coupled 1:1 with StaticBody3D
	var add_courtyard_wall := func(wall_name: String, p0: Vector3, p1: Vector3, wall_h: float = 1.50) -> void:
		var seg := p1 - p0
		var length := seg.length()
		if length < 0.15:
			return
		var mid := (p0 + p1) * 0.5
		var ang := atan2(seg.x, seg.z)
		var wroot := Node3D.new()
		wroot.name = wall_name

		var plinth := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.46, 0.32, length + 0.10)
		plinth.mesh = pm
		plinth.material_override = stone_mat
		plinth.position = Vector3(0.0, 0.16, 0.0)
		wroot.add_child(plinth)

		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.34, wall_h - 0.32, length)
		body.mesh = bm
		body.material_override = plaster_mat
		body.position = Vector3(0.0, 0.32 + (wall_h - 0.32) * 0.5, 0.0)
		wroot.add_child(body)

		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.58, 0.16, length + 0.18)
		cap.mesh = cm
		cap.material_override = slate_mat
		cap.position = Vector3(0.0, wall_h + 0.06, 0.0)
		wroot.add_child(cap)

		# Stone pilasters at wall ends
		var pil_m := BoxMesh.new()
		pil_m.size = Vector3(0.50, wall_h + 0.18, 0.50)
		for ez in [-length * 0.5, length * 0.5]:
			var pil := MeshInstance3D.new()
			pil.mesh = pil_m
			pil.material_override = stone_mat
			pil.position = Vector3(0.0, (wall_h + 0.18) * 0.5, ez)
			wroot.add_child(pil)

		var xform := Transform3D(Basis.from_euler(Vector3(0.0, ang, 0.0)), mid)
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(root, wroot, Vector3(0.50, wall_h + 0.18, length + 0.20), xform)

	# 1) West, East & North Ming-Qing Courtyard Garden Walls (leaving ONLY NorthGhostJadeGate open!)
	add_courtyard_wall.call("WestCourtyardWall", Vector3(-8.25, 0.0, -7.65), Vector3(-8.25, 0.0, 6.15), 1.48)
	add_courtyard_wall.call("EastCourtyardWall", Vector3(8.10, 0.0, -7.65), Vector3(8.10, 0.0, 6.15), 1.48)
	add_courtyard_wall.call("NorthWestCourtyardWall", Vector3(-8.25, 0.0, -7.65), Vector3(-5.05, 0.0, -7.65), 1.62)
	add_courtyard_wall.call("NorthEastCourtyardWall", Vector3(2.30, 0.0, -7.65), Vector3(8.10, 0.0, -7.65), 1.62)

	# 2) Low Riverside Stone Bollards + Timber Guardrails along BOTH canal banks (open ONLY at bridge approaches!)
	var post_m := BoxMesh.new()
	post_m.size = Vector3(0.24, 0.72, 0.24)
	for bank_idx in range(2):
		var bank_x: float = -5.08 if bank_idx == 0 else -0.92
		var bank_tag: String = "West" if bank_idx == 0 else "East"
		var z_spans := [[-7.55, -1.05], [2.65, 6.05]]
		for seg_idx in range(z_spans.size()):
			var z_span: Array = z_spans[seg_idx]
			var z0: float = float(z_span[0])
			var z1: float = float(z_span[1])
			var span_len: float = z1 - z0
			var z_mid: float = (z0 + z1) * 0.5

			var rail_vis := Node3D.new()
			rail_vis.name = "RiversideGuardrail_%s_%d" % [bank_tag, seg_idx]

			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(0.14, 0.12, span_len)
			rail.mesh = rm
			rail.material_override = wood_mat
			rail.position = Vector3(0.0, 0.66, 0.0)
			rail_vis.add_child(rail)

			var rail_low := MeshInstance3D.new()
			var rml := BoxMesh.new()
			rml.size = Vector3(0.11, 0.09, span_len)
			rail_low.mesh = rml
			rail_low.material_override = wood_mat
			rail_low.position = Vector3(0.0, 0.36, 0.0)
			rail_vis.add_child(rail_low)

			var curb_base := MeshInstance3D.new()
			var cbm := BoxMesh.new()
			cbm.size = Vector3(0.28, 0.16, span_len + 0.12)
			curb_base.mesh = cbm
			curb_base.material_override = stone_mat
			curb_base.position = Vector3(0.0, 0.08, 0.0)
			rail_vis.add_child(curb_base)

			var steps: int = maxi(2, int(round(span_len / 1.50)))
			for si in range(steps + 1):
				var pz := lerpf(z0, z1, float(si) / float(steps)) - z_mid
				var post := MeshInstance3D.new()
				post.mesh = post_m
				post.material_override = stone_mat
				post.position = Vector3(0.0, 0.40, pz)
				rail_vis.add_child(post)

			HD2DPhysicsBoundaryKit.add_diegetic_barrier(
				root,
				rail_vis,
				Vector3(0.28, 0.72, span_len + 0.24),
				Transform3D(Basis.IDENTITY, Vector3(bank_x, 0.0, z_mid))
			)

	# 3) Watchtower Courtyard Stone Balustrade marking Watchtower footprint (z = -2.85 on West Bank)
	var wt_rail := MeshInstance3D.new()
	wt_rail.name = "WatchtowerBalustrade"
	var wtr_m := BoxMesh.new()
	wtr_m.size = Vector3(3.15, 0.42, 0.28)
	wt_rail.mesh = wtr_m
	wt_rail.material_override = stone_mat
	wt_rail.position = Vector3(0.0, 0.21, 0.0)
	HD2DPhysicsBoundaryKit.add_diegetic_barrier(
		root,
		wt_rail,
		Vector3(3.15, 0.42, 0.28),
		Transform3D(Basis.IDENTITY, Vector3(-6.65, 0.0, -2.85))
	)

	# 4) Stacked Market Crates anchoring West & East perimeter stalls (coupled 1:1 with StaticBody3D!)
	var crate_specs := [
		[Vector3(-7.95, 0.32, 4.75), Vector3(0.68, 0.64, 0.68), 8.0],
		[Vector3(-7.95, 0.84, 4.82), Vector3(0.46, 0.44, 0.46), -14.0],
		[Vector3(7.78, 0.34, 3.65), Vector3(0.72, 0.68, 0.72), -10.0],
		[Vector3(7.72, 0.86, 3.55), Vector3(0.48, 0.42, 0.48), 16.0],
	]
	for c_idx in range(crate_specs.size()):
		var cspec: Array = crate_specs[c_idx]
		var cpos: Vector3 = cspec[0]
		var csize: Vector3 = cspec[1]
		var crot_deg: float = float(cspec[2])
		var crate := MeshInstance3D.new()
		crate.name = "MarketCrate_%d" % c_idx
		var cm := BoxMesh.new()
		cm.size = csize
		crate.mesh = cm
		crate.material_override = wood_mat
		crate.position = Vector3(0.0, cpos.y, 0.0)
		var cxform := Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(crot_deg), 0.0)), Vector3(cpos.x, 0.0, cpos.z))
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(root, crate, csize, cxform)


func _build_stone_lantern_prop(
	pos: Vector3,
	glow_color: Color,
	scale_val: float = 1.0,
	energy: float = 2.35,
	range_m: float = 7.2,
	cast_shadows: bool = false,
	flicker: bool = false,
	add_light: bool = true
) -> Node3D:
	var root := Node3D.new()
	root.name = "StoneLanternProp"

	var lantern_glb := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_stone_lantern_prop.glb",
		Vector3(scale_val, scale_val, scale_val)
	)
	lantern_glb.name = "StoneLanternMesh"
	root.add_child(lantern_glb)

	if add_light:
		var light := HD2DSceneHelpers.make_warm_lantern_light(
			Vector3(0.0, 1.62 * scale_val, 0.0),
			glow_color.lerp(Color(1.0, 0.72, 0.36), 0.35),
			energy,
			range_m,
			cast_shadows
		)
		root.add_child(light)
		_scene_lantern_lights.append({
			"light": light,
			"base_energy": energy,
			"morning_scale": 0.42,
		})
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
	ring_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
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
	bmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_window_beacon.material_override = bmat
	_window_beacon.position = Vector3(0.0, 1.35, 0.0)
	_window_beacon.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	marker.add_child(_window_beacon)

	if not _is_mobile_web():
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
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var roof_mat := StandardMaterial3D.new()
	var rtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_roof_slate.png")
	if rtex != null:
		roof_mat.albedo_texture = rtex
	roof_mat.albedo_color = Color(0.42, 0.48, 0.56)
	roof_mat.roughness = 0.98
	roof_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var jade_mat := StandardMaterial3D.new()
	jade_mat.albedo_color = Color(0.26, 0.78, 0.62)
	jade_mat.emission_enabled = true
	jade_mat.emission = Color(0.22, 0.76, 0.60)
	jade_mat.emission_energy_multiplier = 1.05
	jade_mat.roughness = 0.96
	jade_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var pillar_m := BoxMesh.new()
	pillar_m.size = Vector3(0.28, 3.2, 0.28)
	for px in [-1.55, 1.55]:
		var pil := MeshInstance3D.new()
		pil.name = "NorthGatePillar_%s" % ("W" if px < 0.0 else "E")
		pil.mesh = pillar_m
		pil.material_override = wood_mat
		pil.position = Vector3(0.0, 1.6, 0.0)
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(
			gate,
			pil,
			Vector3(0.30, 3.2, 0.30),
			Transform3D(Basis.IDENTITY, Vector3(px, 0.0, 0.0))
		)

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
	smat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sigil.material_override = smat
	sigil.position = Vector3(0.0, 0.02, 0.0)
	gate.add_child(sigil)

	if not _is_mobile_web():
		gate.add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.0, 2.5, 0.4), Color(0.28, 0.84, 0.66), 1.55, 7.2))

	# Physical Area3D zone exit trigger flush with the visible North Ghost-Jade Gate opening
	var north_exit_trigger := HD2DPhysicsBoundaryKit.add_zone_exit_trigger(
		self,
		"NorthGateExitTrigger",
		Vector3(_portal_pos.x, 0.0, _portal_pos.z),
		Vector3(2.4, 2.2, 1.4)
	)
	north_exit_trigger.body_entered.connect(_on_north_gate_body_entered)


func _on_north_gate_body_entered(body: Node3D) -> void:
	if _capture_frozen or _portal_cooldown > 0.0 or _heroes.is_empty():
		return
	if body != _heroes[0]["holder"]:
		return
	var modal_open := is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()
	if not _hud_visible or modal_open or (get_tree() != null and get_tree().paused):
		return
	_portal_cooldown = 1.0
	if AudioSynth != null:
		AudioSynth.play_boost_chime(1)
	enter_desolate_road.emit()


func _make_nameplate_3d(text_str: String, color: Color = Color(0.98, 0.90, 0.64)) -> Label3D:
	var lbl := Label3D.new()
	lbl.text = text_str
	lbl.pixel_size = 0.0074
	lbl.font_size = 26
	lbl.modulate = color
	lbl.outline_modulate = Color(0.04, 0.05, 0.09, 0.95)
	lbl.outline_size = 8
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = false
	lbl.position = Vector3(0.0, 2.08, 0.0)
	return lbl


func _build_persistent_npcs() -> void:
	# 1. Watchman Zhao by the stone bridge (uniform 2.15m world height + physical NPC blocker)
	_npc_zhao = HD2DAnimatedActor.create_from_frames(
		"res://assets/sprites/animated/watchman_zhao_frames.tres",
		HERO_PIXEL_SIZE,
		HERO_WORLD_HEIGHT
	)
	_npc_zhao.name = "WatchmanZhao"
	_npc_zhao.position = WATCHMAN_POS
	_npc_zhao.add_child(_make_nameplate_3d("更夫赵伯", Color(0.86, 0.92, 0.98)))
	add_child(_npc_zhao)
	var zhao_blocker := HD2DPhysicsBoundaryKit.add_npc_blocker(self, WATCHMAN_POS, 0.34, 1.60)
	zhao_blocker.name = "WatchmanZhao_BlockerBody"

	# 2. Apothecary Zhou by the lantern porch (uniform 2.15m world height + physical NPC blocker)
	_npc_zhou = HD2DAnimatedActor.create_from_frames(
		"res://assets/sprites/animated/apothecary_zhou_frames.tres",
		HERO_PIXEL_SIZE,
		HERO_WORLD_HEIGHT
	)
	_npc_zhou.name = "ApothecaryZhou"
	_npc_zhou.position = APOTHECARY_POS
	_npc_zhou.add_child(_make_nameplate_3d("济世堂周掌柜", Color(1.0, 0.84, 0.46)))
	add_child(_npc_zhou)
	var zhou_blocker := HD2DPhysicsBoundaryKit.add_npc_blocker(self, APOTHECARY_POS, 0.34, 1.60)
	zhou_blocker.name = "ApothecaryZhou_BlockerBody"


func _set_story_npc_blocker(blocker: StaticBody3D, active: bool, pos: Vector3) -> void:
	if not is_instance_valid(blocker):
		return
	blocker.position = pos
	blocker.collision_layer = 1 if active else 0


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
	_npc_beauty_blocker = HD2DPhysicsBoundaryKit.add_npc_blocker(self, BEAUTY_NPC_POS, 0.34, 1.60, 0)
	_npc_beauty_blocker.name = "StoryPaintedBeauty_BlockerBody"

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
	_npc_daoist_blocker = HD2DPhysicsBoundaryKit.add_npc_blocker(self, DAOIST_NPC_POS, 0.34, 1.60, 0)
	_npc_daoist_blocker.name = "StoryIronDaoist_BlockerBody"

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
	_npc_beggar_blocker = HD2DPhysicsBoundaryKit.add_npc_blocker(self, BEGGAR_NPC_POS, 0.34, 1.60, 0)
	_npc_beggar_blocker.name = "StoryMadBeggar_BlockerBody"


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
			return [Vector3(1.55, 0.0, 1.35)]
		2:
			return [
				Vector3(1.55, 0.0, 1.35),
				Vector3(2.85, 0.0, 1.70),
			]
		_:
			return [
				Vector3(1.55, 0.0, 1.35),
				Vector3(2.85, 0.0, 1.70),
				Vector3(1.45, 0.0, 2.65),
				Vector3(2.80, 0.0, 2.95),
			]


func _create_hero_entry(hid: String, frames_path: String, spawn_pos: Vector3) -> Dictionary:
	var holder := HD2DPhysicsBoundaryKit.make_actor_body("HeroBody_%s" % hid, 0.26, 1.45)
	var grounded_pos := spawn_pos
	grounded_pos.y = _sample_surface_y(grounded_pos)
	holder.position = grounded_pos
	add_child(holder)

	var actor := HD2DAnimatedActor.create_from_frames(frames_path, HERO_PIXEL_SIZE, HERO_WORLD_HEIGHT)
	actor.name = "Sprite"
	actor.set_facing_dir8("w", "idle", true)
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
	var saved_leader_pos := Vector3(1.55, 0.0, 1.35)
	var saved_dir8 := "w"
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
			if i == 0:
				pos = saved_leader_pos
			elif not _trail_points.is_empty():
				pos = _sample_trail_at_distance(FOLLOW_STAGGER_M * float(i))
			else:
				pos = saved_leader_pos + Vector3(float(i) * FOLLOW_STAGGER_M * 0.45, 0.0, float(i) * 0.15)
		else:
			pos = default_positions[mini(i, default_positions.size() - 1)]
		var entry := _create_hero_entry(hid, fpath, pos)
		var actor: HD2DAnimatedActor = entry["actor"]
		if preserve_pos:
			actor.set_facing_dir8(saved_dir8, "idle", true)
		_heroes.append(entry)

	# Initialize breadcrumb trail behind the leader (extending East onto East Courtyard flagstones)
	var lead_pos: Vector3 = (_heroes[0]["holder"] as Node3D).position
	_trail_points.clear()
	var trail_dir_x := 1.0 if lead_pos.x >= BRIDGE_X else -1.0
	for k in range(42):
		var tp := Vector3(lead_pos.x + trail_dir_x * float(k) * 0.16, 0.0, lead_pos.z + float(k) * 0.025)
		tp.y = _sample_surface_y(tp)
		_trail_points.append(tp)

	# Spawn dynamic non-combat escort NPC (e.g. "painted_beauty" in Act 1 at 1.45m lag)
	var escort_req := _get_escort_npc_id()
	if not escort_req.is_empty() and not (escort_req in active_ids):
		_escort_id = escort_req
		_escort_holder = Node3D.new()
		_escort_holder.name = "EscortNPC_%s" % _escort_id
		var escort_dist := FOLLOW_STAGGER_M * float(maxi(0, _heroes.size() - 1)) + ESCORT_LAG_M
		var escort_pos := _sample_trail_at_distance(escort_dist)
		escort_pos.y = _sample_surface_y(escort_pos)
		_escort_holder.position = escort_pos
		add_child(_escort_holder)

		_escort_actor = HD2DAnimatedActor.create_from_frames(
			"res://assets/sprites/animated/%s_frames.tres" % _escort_id,
			HERO_PIXEL_SIZE,
			HERO_WORLD_HEIGHT
		)
		_escort_actor.name = "EscortSprite"
		_escort_actor.set_facing_dir8(saved_dir8 if preserve_pos else "w", "idle", true)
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
		_set_story_npc_blocker(_npc_beauty_blocker, show_beauty, BEAUTY_NPC_POS)

	if is_instance_valid(_npc_daoist):
		var show_daoist := (
			act_id == "act2_market_warning_and_peek"
			and not _has_story_flag("daoist_warned_wang")
		)
		_npc_daoist.visible = show_daoist
		if show_daoist:
			_npc_daoist.position = DAOIST_NPC_POS
			_npc_daoist.set_facing_dir8("e", "idle", false)
		_set_story_npc_blocker(_npc_daoist_blocker, show_daoist, DAOIST_NPC_POS)

	if is_instance_valid(_npc_beggar):
		var show_beggar := (
			act_id == "act5_beggar_trial"
			and not _has_story_flag("swallowed_phlegm_pill")
		)
		_npc_beggar.visible = show_beggar
		if show_beggar:
			_npc_beggar.position = BEGGAR_NPC_POS
			_npc_beggar.set_facing_dir8("se", "idle", false)
		_set_story_npc_blocker(_npc_beggar_blocker, show_beggar, BEGGAR_NPC_POS)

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
	# Telephoto miniature Octopath diorama framing: flatter pitch reveals 16% cloudy sky & treeline horizon!
	_camera_rig.pitch_degrees = -15.8
	_camera_rig.default_fov = 21.5
	_camera_rig.distance = 36.8
	_camera_rig.focus_height = 3.15
	_camera_rig.focus_margin = 3.2
	_camera_rig.blur_amount = 0.165
	_camera_rig.near_transition = 5.5
	_camera_rig.far_transition = 7.5
	_camera_rig.follow_bounds = Rect2(-6.5, -5.5, 13.0, 11.5)
	add_child(_camera_rig)


func _make_sleek_corner_plate(bg_alpha: float = 0.42, hairline_col: Color = Color(0.94, 0.78, 0.44, 0.78), pad_h: int = 12, pad_v: int = 6) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.11, bg_alpha)
	sb.border_color = hairline_col
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(3)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	pc.add_theme_stylebox_override("panel", sb)
	return pc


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

	# Top-Left Minimal Sleek Frameless Corner Zone Plate (subtle gold hairline, low visual footprint!)
	_zone_panel = _make_sleek_corner_plate(0.42, Color(0.94, 0.76, 0.42, 0.78), 12, 6)
	_zone_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_zone_panel.offset_left = 24
	_zone_panel.offset_top = 16
	_zone_panel.offset_right = 410
	_zone_panel.offset_bottom = 68
	var zv := VBoxContainer.new()
	zv.add_theme_constant_override("separation", 1)
	_zone_title_lbl.add_theme_font_size_override("font_size", 19)
	_zone_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zone_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	_zone_title_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.07, 0.92))
	_zone_title_lbl.add_theme_constant_override("outline_size", 3)
	zv.add_child(_zone_title_lbl)
	_zone_sub_lbl.add_theme_font_size_override("font_size", 14)
	_zone_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zone_sub_lbl.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	_zone_sub_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.07, 0.90))
	_zone_sub_lbl.add_theme_constant_override("outline_size", 3)
	zv.add_child(_zone_sub_lbl)
	_zone_panel.add_child(zv)
	_hud_root.add_child(_zone_panel)

	# Bottom-Center Interaction Prompt
	_prompt_panel = _make_hud_panel(0.86, Color(0.96, 0.76, 0.38, 0.92), 10)
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -300
	_prompt_panel.offset_right = 300
	_prompt_panel.offset_top = -120
	_prompt_panel.offset_bottom = -68
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_prompt_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			if not _active_interactable.is_empty():
				_trigger_interaction()
				get_viewport().set_input_as_handled()
	)
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt_lbl.add_theme_font_size_override("font_size", 20)
	_prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	_prompt_panel.add_child(_prompt_lbl)
	_prompt_panel.visible = false
	_hud_root.add_child(_prompt_panel)

	# Toast Notification
	_toast_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_lbl.offset_top = -172
	_toast_lbl.offset_bottom = -134
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 21)
	_toast_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.80))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08))
	_toast_lbl.add_theme_constant_override("outline_size", 5)
	_hud_root.add_child(_toast_lbl)

	# Bottom Controls Bar
	_controls_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_controls_lbl.offset_top = -42
	_controls_lbl.offset_bottom = -12
	_controls_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls_lbl.add_theme_font_size_override("font_size", 15)
	_controls_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.82))
	_controls_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08))
	_controls_lbl.add_theme_constant_override("outline_size", 4)
	_hud_root.add_child(_controls_lbl)

	# Reusable Dialogue & Apothecary Shop UI (with sleek minimal corner styling for top-right quest banner)
	_dialogue_ui = RPGDialogueShopUI.new()
	_dialogue_ui.name = "MarketDialogueShopUI"
	_dialogue_ui.rest_requested.connect(_on_shop_rest_requested)
	_dialogue_ui.item_purchased.connect(_on_shop_item_purchased)
	add_child(_dialogue_ui)
	var qpanel_v: Variant = _dialogue_ui.get("_quest_panel")
	if qpanel_v is PanelContainer:
		var qp := qpanel_v as PanelContainer
		var qsb := StyleBoxFlat.new()
		qsb.bg_color = Color(0.05, 0.07, 0.11, 0.42)
		qsb.border_color = Color(0.94, 0.78, 0.44, 0.78)
		qsb.border_width_left = 0
		qsb.border_width_right = 0
		qsb.border_width_top = 0
		qsb.border_width_bottom = 1
		qsb.set_corner_radius_all(3)
		qsb.content_margin_left = 12
		qsb.content_margin_right = 12
		qsb.content_margin_top = 6
		qsb.content_margin_bottom = 6
		qp.add_theme_stylebox_override("panel", qsb)
		qp.offset_left = -460
		qp.offset_right = -24
		qp.offset_top = 16
		qp.offset_bottom = 78
	for lbl_key in ["_gold_lbl", "_quest_lbl"]:
		var lv: Variant = _dialogue_ui.get(lbl_key)
		if lv is Label:
			var ql := lv as Label
			ql.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.07, 0.92))
			ql.add_theme_constant_override("outline_size", 3)

	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_responsive_hud):
		vp.size_changed.connect(_update_responsive_hud)
	_update_responsive_hud()


func _update_responsive_hud() -> void:
	var vp := get_viewport()
	if vp == null or _zone_panel == null or _prompt_panel == null:
		return
	var vp_sz := vp.get_visible_rect().size
	var vp_w: float = vp_sz.x
	var is_mob := _is_mobile_web()
	var is_narrow := vp_w < 960.0

	_controls_lbl.visible = not is_mob

	if is_narrow:
		var zw := vp_w * 0.46
		_zone_panel.offset_left = 12.0
		_zone_panel.offset_top = 12.0
		_zone_panel.offset_right = 12.0 + zw
		_zone_panel.offset_bottom = 94.0
		_zone_title_lbl.add_theme_font_size_override("font_size", 15)
		_zone_sub_lbl.add_theme_font_size_override("font_size", 12)
		if is_instance_valid(_dialogue_ui):
			var qpanel_v: Variant = _dialogue_ui.get("_quest_panel")
			if qpanel_v is PanelContainer:
				var qp := qpanel_v as PanelContainer
				var qw := vp_w * 0.48
				qp.offset_left = -(qw + 12.0)
				qp.offset_right = -12.0
				qp.offset_top = 12.0
				qp.offset_bottom = 94.0
	else:
		_zone_panel.offset_left = 24.0
		_zone_panel.offset_top = 16.0
		_zone_panel.offset_right = 410.0
		_zone_panel.offset_bottom = 68.0
		_zone_title_lbl.add_theme_font_size_override("font_size", 19)
		_zone_sub_lbl.add_theme_font_size_override("font_size", 14)
		if is_instance_valid(_dialogue_ui):
			var qpanel_v: Variant = _dialogue_ui.get("_quest_panel")
			if qpanel_v is PanelContainer:
				var qp := qpanel_v as PanelContainer
				qp.offset_left = -460.0
				qp.offset_right = -24.0
				qp.offset_top = 16.0
				qp.offset_bottom = 78.0

	if is_mob or is_narrow:
		var pw := minf(vp_w - 36.0, 560.0)
		_prompt_panel.offset_left = -pw * 0.5
		_prompt_panel.offset_right = pw * 0.5
		_prompt_panel.offset_top = -310.0
		_prompt_panel.offset_bottom = -254.0
		_prompt_lbl.add_theme_font_size_override("font_size", 18 if is_narrow else 20)
		_toast_lbl.offset_top = -358.0
		_toast_lbl.offset_bottom = -318.0
	else:
		_prompt_panel.offset_left = -300.0
		_prompt_panel.offset_right = 300.0
		_prompt_panel.offset_top = -120.0
		_prompt_panel.offset_bottom = -68.0
		_prompt_lbl.add_theme_font_size_override("font_size", 20)
		_toast_lbl.offset_top = -172.0
		_toast_lbl.offset_bottom = -134.0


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
	_update_responsive_hud()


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


func _sample_surface_y(pos: Vector3) -> float:
	if absf(pos.x - BRIDGE_X) < BRIDGE_HALF_SPAN and absf(pos.z - BRIDGE_Z) <= BRIDGE_WALK_HALF_W + 0.25:
		return HD2DSceneHelpers.sample_bridge_surface_y(pos.x - BRIDGE_X, BRIDGE_SCALE)
	if pos.x > 2.2 and pos.x < 7.2 and pos.z > -4.6 and pos.z < -1.2:
		return 0.22
	return 0.0


func _detect_surface(pos: Vector3) -> String:
	if absf(pos.x - BRIDGE_X) < BRIDGE_HALF_SPAN and absf(pos.z - BRIDGE_Z) <= BRIDGE_WALK_HALF_W + 0.25:
		return "stone"
	if pos.x > 2.2 and pos.x < 7.4 and pos.z > -5.5 and pos.z < -0.3:
		return "wood"
	if pos.x > -5.25 and pos.x < -0.75:
		return "water"
	if absf(pos.x) > 7.4:
		return "grass"
	return "stone"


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
		pose_positions = [Vector3(1.55, 0.0, 1.35)]
		pose_dirs = ["w"]
	elif _heroes.size() == 2:
		pose_positions = [Vector3(1.55, 0.0, 1.35), Vector3(2.85, 0.0, 1.70)]
		pose_dirs = ["w", "sw"]
	else:
		pose_positions = [
			Vector3(1.55, 0.0, 1.35),
			Vector3(2.85, 0.0, 1.70),
			Vector3(1.45, 0.0, 2.65),
			Vector3(2.80, 0.0, 2.95),
		]
		pose_dirs = ["w", "sw", "nw", "w"]

	for i in range(mini(_heroes.size(), pose_positions.size())):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		holder.visible = true
		var gp := pose_positions[i]
		gp.y = _sample_surface_y(gp)
		holder.position = gp
		actor.set_facing_dir8(pose_dirs[i], "idle", true)

	if is_instance_valid(_escort_holder) and is_instance_valid(_escort_actor):
		_escort_holder.visible = true
		var ep := Vector3(2.95, 0.0, 1.45)
		ep.y = _sample_surface_y(ep)
		_escort_holder.position = ep
		_escort_actor.set_facing_dir8("w", "idle", true)

	_set_roof_dissolve_alpha(0.0)
	_roof_dissolved = false
	if is_instance_valid(_camera_rig) and not _heroes.is_empty():
		_camera_rig.clear_focus_rack()
		_camera_rig.target = _heroes[0]["holder"] as Node3D
		_camera_rig.snap_to_target()
	_update_interact_prompt()


func setup_act1_solo_capture_pose() -> void:
	## Act 1 Showcase: Wang Sheng on East Courtyard facing "w" across the sparkling canal & arched bridge
	## toward Crimson Painted Beauty on the West Bank facing "e"!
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
			Vector3(1.45, 0.0, 1.25)
		))

	for i in range(_heroes.size()):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		if i == 0:
			holder.visible = true
			var wp := Vector3(1.45, 0.0, 1.25)
			wp.y = _sample_surface_y(wp)
			holder.position = wp
			actor.set_facing_dir8("w", "idle", true)
		else:
			holder.visible = false

	if is_instance_valid(_escort_holder):
		_escort_holder.visible = false

	if is_instance_valid(_npc_beauty):
		_npc_beauty.visible = true
		_npc_beauty.position = Vector3(-6.0, 0.0, 1.10)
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


func setup_bridge_walk_capture_pose() -> void:
	## Bridge Crossing Proof Pose: Wang Sheng squarely at the stone bridge arch apex (0.00m foot sink!)
	## walking West across the sparkling canal toward Crimson Beauty on the West Bank!
	_capture_frozen = true
	apply_act_atmosphere("act1_morning_encounter")

	var apex_pos := Vector3(BRIDGE_X, HD2DSceneHelpers.sample_bridge_surface_y(0.0, BRIDGE_SCALE), BRIDGE_Z)
	if _heroes.is_empty() or str(_heroes[0]["id"]) != "wang_sheng":
		for h in _heroes:
			var old_h: Node3D = h["holder"]
			if is_instance_valid(old_h):
				old_h.queue_free()
		_heroes.clear()
		_heroes.append(_create_hero_entry(
			"wang_sheng",
			"res://assets/sprites/animated/wang_sheng_frames.tres",
			apex_pos
		))

	for i in range(_heroes.size()):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		if i == 0:
			holder.visible = true
			holder.position = apex_pos
			actor.set_facing_dir8("w", "walk", true)
		else:
			holder.visible = false

	if is_instance_valid(_escort_holder):
		_escort_holder.visible = false

	if is_instance_valid(_npc_beauty):
		_npc_beauty.visible = true
		_npc_beauty.position = Vector3(-6.0, 0.0, 1.05)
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
			Vector3(1.25, 0.0, 2.95)
		))

	for i in range(_heroes.size()):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		if i == 0:
			holder.visible = true
			holder.position = Vector3(1.25, 0.0, 2.95)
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
		_npc_zhao.update_locomotion(Vector2(1.25 - WATCHMAN_POS.x, 2.95 - WATCHMAN_POS.z), false)
	if is_instance_valid(_npc_zhou):
		_npc_zhou.visible = true
		_npc_zhou.update_locomotion(Vector2(1.25 - APOTHECARY_POS.x, 2.95 - APOTHECARY_POS.z), false)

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

	for sb in _sway_banners:
		var pivot: Node3D = sb["pivot"]
		if not is_instance_valid(pivot):
			continue
		var sway_amp := 0.02 if reduced else 0.095
		pivot.rotation.z = sin(_elapsed * 2.1 + float(sb["phase"])) * sway_amp
		pivot.rotation.x = cos(_elapsed * 1.5 + float(sb["phase"])) * (sway_amp * 0.45)

	if is_instance_valid(_pollen_root) and _pollen_root.visible:
		var drift_scale := 0.25 if reduced else 1.0
		for pm in _pollen_motes:
			var mnode: MeshInstance3D = pm["node"]
			if not is_instance_valid(mnode):
				continue
			var base_p: Vector3 = pm["base"]
			var ph: float = float(pm["phase"])
			var sp: float = float(pm["speed"])
			mnode.position = Vector3(
				base_p.x + sin(_elapsed * sp + ph) * 0.55 * drift_scale,
				base_p.y + cos(_elapsed * sp * 0.8 + ph * 1.3) * 0.35 * drift_scale,
				base_p.z + sin(_elapsed * sp * 0.6 + ph * 0.7) * 0.30 * drift_scale
			)

	if _capture_frozen or _heroes.is_empty():
		return

	# Smooth 0.45s detachable Roof dissolve when leader nears or enters the Study Pavilion
	var leader_holder: Node3D = _heroes[0]["holder"]
	var lp := leader_holder.position
	var near_study := (lp.x > 1.8 and lp.x < 7.8 and lp.z > -6.0 and lp.z < -0.3)
	_update_roof_dissolve(near_study)

	# Face persistent NPCs subtly toward active leader
	if is_instance_valid(_npc_zhao):
		_npc_zhao.update_locomotion(Vector2(lp.x - WATCHMAN_POS.x, lp.z - WATCHMAN_POS.z), false)
	if is_instance_valid(_npc_zhou):
		_npc_zhou.update_locomotion(Vector2(lp.x - APOTHECARY_POS.x, lp.z - APOTHECARY_POS.z), false)

	_update_interact_prompt()


func _physics_process(delta: float) -> void:
	if _capture_frozen or _heroes.is_empty():
		return

	var modal_open := is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()
	var can_move := _hud_visible and not modal_open and (get_tree() == null or not get_tree().paused)

	var leader_body := _heroes[0]["holder"] as CharacterBody3D
	var leader_actor: HD2DAnimatedActor = _heroes[0]["actor"]
	if leader_body == null:
		return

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
		leader_body.velocity.x = move_vec.x * MOVE_SPEED
		leader_body.velocity.z = move_vec.y * MOVE_SPEED
	else:
		leader_body.velocity.x = 0.0
		leader_body.velocity.z = 0.0

	leader_body.velocity.y = -6.0 if leader_body.is_on_floor() else -16.0

	var prev_pos := leader_body.position
	leader_body.move_and_slide()
	var next_pos := leader_body.position
	var step_delta := Vector2(next_pos.x - prev_pos.x, next_pos.z - prev_pos.z).length()

	if is_moving:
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

	# Update dynamic companion heroes along trail with 1.55m follow stagger & physics-solved bridge height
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

	# Update optional trailing escort NPC (e.g. painted_beauty in Act 1 at 1.45m lag) with physics-solved bridge height
	if is_instance_valid(_escort_holder) and is_instance_valid(_escort_actor) and _escort_holder.visible:
		var escort_dist := FOLLOW_STAGGER_M * float(maxi(0, _heroes.size() - 1)) + ESCORT_LAG_M
		var desired_escort := _sample_trail_at_distance(escort_dist)
		var prev_e := _escort_holder.position
		_escort_holder.position = prev_e.lerp(desired_escort, 1.0 - exp(-7.8 * delta))
		var e_vel := _escort_holder.position - prev_e
		var e_spd := Vector2(e_vel.x, e_vel.z).length() / maxf(delta, 0.001)
		_escort_actor.update_locomotion(Vector2(e_vel.x, e_vel.z), e_spd > 0.35)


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
