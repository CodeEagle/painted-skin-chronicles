class_name DesolateTempleRoadScene
extends Node3D
## Painted Skin: Taiyuan Nocturne — Mist-Shrouded Desolate Temple Road
## Connects Taiyuan Market (South Gate) to the South Courtyard Exorcism Arena (North Gate).
## Features dynamic story-driven party projection (1, 2, or 4 heroes), true 8-direction locomotion
## (HD2D-8DIR-01) with uniform 2.15m world height, act-aware Iron-Crown Daoist shrine camp
## (Act 3 whisk grant & Act 4A rally), Daoist Exorcism Brazier, 2 animated roaming ghosts
## (paper_wisp & grave_specter) with Millington perception + 0.55s '!' telegraph,
## iron-strapped Offering Chest (+90 文 + anshen_soup), and Ancient Exorcism Stele.

signal return_to_market
signal enter_boss_courtyard
signal enter_boss_sanctum
signal encounter_triggered(enemy_id: String)
signal brazier_banter_requested
signal daoist_whisk_requested
signal daoist_rally_requested

const HERO_PIXEL_SIZE: float = 0.0086
const HERO_WORLD_HEIGHT: float = 2.15
const FOLLOW_STAGGER_M: float = 1.55
const MOVE_SPEED: float = 4.65
const STEP_DIST_INTERVAL: float = 0.72
const GHOST_TELEGRAPH_DURATION: float = 0.55

const BRAZIER_POS := Vector3(-3.6, 0.0, 5.2)
const DAOIST_SHRINE_POS := Vector3(-2.6, 0.0, 4.9)
const CHEST_POS := Vector3(4.8, 0.0, 4.6)
const STELE_POS := Vector3(4.5, 0.0, -4.4)
const SOUTH_GATE_POS := Vector3(0.0, 0.2, 7.6)
const NORTH_GATE_POS := Vector3(0.0, 0.2, -7.8)

# Stream & 90-degree Arched Stone Bridge physics constants (exact match to hd2d_stone_bridge.glb at scale 1.0)
const BRIDGE_X: float = 0.0
const BRIDGE_Z: float = -0.3
const BRIDGE_SCALE: float = 1.0
const BRIDGE_HALF_SPAN: float = 3.60
const BRIDGE_WALK_HALF_W: float = 1.15

var _camera_rig: HD2DCameraRig
var _atmo: GothicRainAtmosphere
var _dialogue_ui: RPGDialogueShopUI

var _heroes: Array[Dictionary] = []
var _trail_points: Array[Vector3] = []
var _step_dist_accum: float = 0.0
var _portal_cooldown: float = 0.0
var _capture_frozen: bool = false
var _elapsed: float = 0.0

# Act-aware Iron-Crown Daoist NPC beside Brazier
var _npc_daoist: HD2DAnimatedActor = null
var _npc_daoist_blocker: StaticBody3D = null

# Roaming field ghosts (Millington perception + 0.55s '!' telegraph)
var _ghosts: Array[Dictionary] = []
var _defeated_ids: Dictionary = {}

# Offering Chest state
var _chest_opened: bool = false
var _chest_lid: Node3D = null
var _chest_light: OmniLight3D = null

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


func _ready() -> void:
	_load_persistent_flags()
	_build_environment_and_diorama()
	_build_daoist_npc()
	rebuild_active_party(false)
	_build_roaming_ghosts()
	_build_hud_and_dialogue_ui()
	_setup_camera()
	_connect_gamestate_signals()
	refresh_act_staging()
	refresh_ui()
	if AdaptiveBGM != null and AdaptiveBGM.has_method("set_mood"):
		AdaptiveBGM.set_mood("trail")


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


func _get_story_act() -> String:
	var gs := _get_gs()
	if gs != null and "story_act" in gs:
		var act_val := str(gs.get("story_act"))
		if not act_val.is_empty():
			return act_val
	return "act3_seek_whisk_midnight_terror"


func _is_hero_in_party(hero_id: String) -> bool:
	var gs := _get_gs()
	if gs != null and "party" in gs:
		var p_val: Variant = gs.get("party")
		if typeof(p_val) == TYPE_ARRAY:
			for m in (p_val as Array):
				if typeof(m) == TYPE_DICTIONARY and str((m as Dictionary).get("id", "")) == hero_id:
					return true
	return false


func _has_story_flag(flag_name: String) -> bool:
	var gs := _get_gs()
	if gs == null:
		return false
	if gs.has_method("has_flag") and bool(gs.call("has_flag", flag_name)):
		return true
	if gs.has_method("has_key_item") and bool(gs.call("has_key_item", flag_name)):
		return true
	return false


func _load_persistent_flags() -> void:
	var gs := _get_gs()
	if gs == null:
		return
	if "defeated_road_enemies" in gs:
		var arr: Variant = gs.get("defeated_road_enemies")
		if typeof(arr) == TYPE_ARRAY:
			for eid in (arr as Array):
				_defeated_ids[str(eid)] = true
	if "road_chest_opened" in gs and bool(gs.get("road_chest_opened")):
		_chest_opened = true
	elif gs.has_method("has_flag") and bool(gs.call("has_flag", "road_offering_chest_opened")):
		_chest_opened = true
	elif bool(gs.get_meta("road_offering_chest_opened", false)):
		_chest_opened = true


func _build_environment_and_diorama() -> void:
	var is_mob := _is_mobile_web()
	var we := HD2DSceneHelpers.build_hd2d_environment(false)
	we.environment.fog_density = 0.017
	if is_mob:
		we.environment.glow_enabled = false
		we.environment.fog_enabled = false
		we.environment.ambient_light_energy = 0.68
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.name = "DesolateMoonlight"
	moon.light_color = Color(0.72, 0.78, 0.85)
	moon.light_energy = 0.72
	moon.shadow_enabled = not is_mob
	moon.rotation_degrees = Vector3(-42.0, -26.0, 0.0)
	add_child(moon)

	# Distant misty mountain & moonlit pagoda horizon panorama
	add_child(HD2DSceneHelpers.spawn_horizon_backdrop(
		"res://assets/textures/hd2d/bg_night_horizon.png",
		Vector3(0.0, 7.6, -24.0),
		Vector2(50.0, 27.0)
	))

	# Outer misty dark grass banks (clearly darker non-walkable verge framing the bright central stone road!)
	var grass_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(14.0, 6.5, 1.0))
	grass_mat.albedo_color = Color(0.36, 0.45, 0.39)
	for gspec in [["GrassBankSouth", Vector3(0.0, -0.015, 8.95)], ["GrassBankNorth", Vector3(0.0, -0.015, -9.55)]]:
		var grass_bank := MeshInstance3D.new()
		grass_bank.name = str(gspec[0])
		var gbm := PlaneMesh.new()
		gbm.size = Vector2(36.0, 15.0)
		grass_bank.mesh = gbm
		grass_bank.position = gspec[1]
		grass_bank.material_override = grass_mat
		add_child(grass_bank)

	# Bright walkable central temple road flagstones (HD2D-WAYFIND-01: unmistakable contrast vs dark grass!)
	var south_stone_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(2.2, 2.0, 1.0))
	south_stone_mat.albedo_color = Color(0.88, 0.85, 0.78)
	var south_road := MeshInstance3D.new()
	south_road.name = "TempleStoneRoadSouth"
	var srm := PlaneMesh.new()
	srm.size = Vector2(10.8, 10.1)
	south_road.mesh = srm
	south_road.material_override = south_stone_mat
	south_road.position = Vector3(0.0, 0.0, 6.45)
	add_child(south_road)
	HD2DPhysicsBoundaryKit.add_walkable_floor_slab(self, "SouthRoadWalkableFloor", Vector3(0.0, 0.0, 6.45), 14.0, 10.1)

	var north_stone_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(2.2, 1.9, 1.0))
	north_stone_mat.albedo_color = Color(0.88, 0.85, 0.78)
	var north_road := MeshInstance3D.new()
	north_road.name = "TempleStoneRoadNorth"
	var nrm := PlaneMesh.new()
	nrm.size = Vector2(10.8, 9.5)
	north_road.mesh = nrm
	north_road.material_override = north_stone_mat
	north_road.position = Vector3(0.0, 0.0, -6.75)
	add_child(north_road)
	HD2DPhysicsBoundaryKit.add_walkable_floor_slab(self, "NorthRoadWalkableFloor", Vector3(0.0, 0.0, -6.75), 14.0, 9.5)

	# Dark sunken stream bed beneath translucent shimmering water
	var stream_bed := MeshInstance3D.new()
	stream_bed.name = "DesolateStreamBed"
	var sbed_m := PlaneMesh.new()
	sbed_m.size = Vector2(36.0, 4.2)
	stream_bed.mesh = sbed_m
	stream_bed.position = Vector3(0.0, -0.40, BRIDGE_Z)
	var sbed_mat := StandardMaterial3D.new()
	sbed_mat.albedo_color = Color(0.03, 0.06, 0.09)
	sbed_mat.roughness = 0.98
	sbed_mat.metallic = 0.0
	stream_bed.material_override = sbed_mat
	add_child(stream_bed)

	# Recessed Sparkling Stream (y = -0.20, z in [-2.05, +1.45]) rotated 90 deg so shoreline foam hugs both banks!
	var stream := MeshInstance3D.new()
	stream.name = "DesolateMistyStream"
	var sm := PlaneMesh.new()
	sm.size = Vector2(3.8, 36.0)
	stream.mesh = sm
	stream.position = Vector3(0.0, -0.20, BRIDGE_Z)
	stream.rotation_degrees.y = 90.0
	var water_shader := ResourceLoader.load("res://shaders/hd2d_water.gdshader") as Shader
	if water_shader != null:
		var wmat := ShaderMaterial.new()
		wmat.shader = water_shader
		wmat.set_shader_parameter("deep_color", Color(0.05, 0.11, 0.18, 0.95))
		wmat.set_shader_parameter("shallow_color", Color(0.09, 0.19, 0.26, 0.95))
		wmat.set_shader_parameter("foam_color", Color(0.32, 0.72, 0.66, 0.94))
		wmat.set_shader_parameter("lantern_reflect_color", Color(1.0, 0.66, 0.34, 1.0))
		wmat.set_shader_parameter("pixel_steps", 56.0)
		stream.material_override = wmat
	add_child(stream)

	# Carved Stone Stream Embankment Curbs at z = +1.48 and z = -2.08
	var curb_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(7.2, 0.5, 1.0))
	curb_mat.albedo_color = Color(0.52, 0.58, 0.66)
	var curb_mesh := BoxMesh.new()
	curb_mesh.size = Vector3(36.0, 0.42, 0.32)
	for cspec in [["StreamEmbankmentSouth", 1.48], ["StreamEmbankmentNorth", -2.08]]:
		var curb := MeshInstance3D.new()
		curb.name = str(cspec[0])
		curb.mesh = curb_mesh
		curb.material_override = curb_mat
		curb.position = Vector3(0.0, -0.13, float(cspec[1]))
		add_child(curb)

	# Arched Stone Bridge rotated 90 deg at scale 1.0 (flush ramps z in [-3.90, +3.30], 0.00m foot-sink!)
	var bridge := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_stone_bridge.glb", Vector3(BRIDGE_SCALE, BRIDGE_SCALE, BRIDGE_SCALE))
	bridge.name = "TempleRoadBridge"
	bridge.position = Vector3(BRIDGE_X, 0.0, BRIDGE_Z)
	bridge.rotation_degrees.y = 90.0
	add_child(bridge)

	# Gothic Cypress & Crimson-Plum Bokeh Groves framing the road (zero occlusion of actors)
	var grove_spots := [
		["pine", Vector3(-8.8, 0.0, 6.2), 1.24, 15.0],
		["pine", Vector3(9.0, 0.0, 1.4), 1.26, -40.0],
		["maple", Vector3(-8.6, 0.0, -7.2), 1.15, -10.0],
	] if is_mob else [
		["pine", Vector3(-8.8, 0.0, 6.2), 1.24, 15.0],
		["maple", Vector3(-8.6, 0.0, 1.8), 1.12, -28.0],
		["pine", Vector3(-9.0, 0.0, -3.4), 1.28, 42.0],
		["maple", Vector3(-8.6, 0.0, -7.2), 1.15, -10.0],
		["maple", Vector3(8.6, 0.0, 6.0), 1.14, 34.0],
		["pine", Vector3(9.0, 0.0, 1.4), 1.26, -40.0],
		["maple", Vector3(8.7, 0.0, -3.6), 1.16, 22.0],
		["pine", Vector3(9.2, 0.0, -7.4), 1.28, -18.0],
	]
	for gs_item in grove_spots:
		var path := "res://assets/models/hd2d_tree_pine.glb" if gs_item[0] == "pine" else "res://assets/models/hd2d_tree_maple.glb"
		var sc: float = float(gs_item[2])
		var tree := HD2DSceneHelpers.load_glb_matte(path, Vector3(sc, sc, sc))
		tree.position = gs_item[1]
		tree.rotation_degrees.y = float(gs_item[3])
		add_child(tree)

	# Distant ruined shrine bell-tower silhouette beyond the north mist
	var distant_shrine := HD2DSceneHelpers.load_glb_matte("res://assets/models/hd2d_bell_tower.glb", Vector3(0.92, 0.92, 0.92))
	distant_shrine.name = "DistantDesolateShrine"
	distant_shrine.position = Vector3(-5.8, 0.0, -10.6)
	add_child(distant_shrine)

	# Gothic Rain Atmosphere + Shadow-Casting Daoist Exorcism Brazier coupled 1:1 with StaticBody3D barrier
	_atmo = GothicRainAtmosphere.new()
	_atmo.name = "RoadRainAtmosphere"
	add_child(_atmo)
	_atmo.setup_biome("road", Vector3(-11.0, 0.0, -10.5), Vector3(11.0, 8.2, 9.5))
	var brazier := _atmo.build_daoist_brazier(BRAZIER_POS, not is_mob)
	brazier.position = Vector3.ZERO
	HD2DPhysicsBoundaryKit.add_diegetic_barrier(
		self,
		brazier,
		Vector3(1.42, 1.35, 1.42),
		Transform3D(Basis.IDENTITY, BRAZIER_POS)
	)

	# Sculpted Eastern Stone Lanterns lining the temple road + foreground flanking lanterns (solid 1:1 barriers)
	var road_lanterns := [Vector3(-4.8, 0.0, 2.2), Vector3(4.8, 0.0, 2.0), Vector3(-4.6, 0.0, -3.4), Vector3(4.6, 0.0, -6.2)]
	for l_idx in range(road_lanterns.size()):
		var lp: Vector3 = road_lanterns[l_idx]
		var want_light := (not is_mob) or (l_idx == 1 or l_idx == 2)
		var lp_prop := _build_stone_lantern_prop(lp, 1.0, 2.15, 7.0, want_light)
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(self, lp_prop, Vector3(0.54, 2.15, 0.54), Transform3D(Basis.IDENTITY, lp))

	for fg_lp in [Vector3(-5.2, 0.0, 6.8), Vector3(5.2, 0.0, 6.8)]:
		var fg_prop := _build_stone_lantern_prop(fg_lp, 0.95, 2.35, 7.4, not is_mob)
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(self, fg_prop, Vector3(0.52, 2.10, 0.52), Transform3D(Basis.IDENTITY, fg_lp))

	# 2 Volumetric Moonlight & Ghost-Mist Light Shafts
	var bridge_moonbeam := HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(0.2, 4.4, -0.3),
		Color(0.66, 0.80, 0.98, 0.11),
		0.55,
		3.0,
		8.6,
		Vector3(12.0, 0.0, 18.0)
	)
	bridge_moonbeam.name = "TempleBridgeMoonbeam"
	add_child(bridge_moonbeam)

	var ghost_mist_beam := HD2DSceneHelpers.spawn_volumetric_beam(
		Vector3(1.4, 3.8, -5.6),
		Color(0.30, 0.90, 0.72, 0.11),
		0.45,
		2.6,
		7.4,
		Vector3(10.0, 0.0, -15.0)
	)
	ghost_mist_beam.name = "NorthShrineGhostMistBeam"
	add_child(ghost_mist_beam)

	# Sculpted Iron-Strapped Offering Chest (+90 文 + anshen_soup)
	_build_offering_chest()

	# Ancient Exorcism Stele (restrained glow)
	_build_exorcism_stele()

	# South Gate (Return to Market) & North Gate (Enter Boss Courtyard) + Physical Area3D Exit Triggers + Diegetic Barriers
	_build_gate_marker("SouthMarketGate", SOUTH_GATE_POS, Color(1.0, 0.64, 0.28))
	_build_gate_marker("NorthBossGate", NORTH_GATE_POS, Color(0.92, 0.28, 0.24))

	var south_exit_trigger := HD2DPhysicsBoundaryKit.add_zone_exit_trigger(
		self,
		"SouthMarketGateExitTrigger",
		Vector3(SOUTH_GATE_POS.x, 0.0, SOUTH_GATE_POS.z),
		Vector3(6.6, 2.2, 1.4)
	)
	south_exit_trigger.body_entered.connect(_on_south_gate_body_entered)

	var north_exit_trigger := HD2DPhysicsBoundaryKit.add_zone_exit_trigger(
		self,
		"NorthBossGateExitTrigger",
		Vector3(NORTH_GATE_POS.x, 0.0, NORTH_GATE_POS.z),
		Vector3(3.4, 2.2, 1.4)
	)
	north_exit_trigger.body_entered.connect(_on_north_gate_body_entered)

	_build_diegetic_perimeter_barriers()


func _on_south_gate_body_entered(body: Node3D) -> void:
	if _capture_frozen or _portal_cooldown > 0.0 or _heroes.is_empty():
		return
	if body != _heroes[0]["holder"]:
		return
	var modal_open := is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()
	if not _hud_visible or modal_open or (get_tree() != null and get_tree().paused):
		return
	_portal_cooldown = 1.0
	if AudioSynth != null:
		AudioSynth.play_ui_tick()
	return_to_market.emit()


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
	enter_boss_courtyard.emit()
	enter_boss_sanctum.emit()


func _build_stone_lantern_prop(_pos: Vector3, scale_val: float = 1.0, energy: float = 2.15, range_m: float = 7.0, add_light: bool = true) -> Node3D:
	var root := Node3D.new()
	root.name = "RoadStoneLanternProp"

	var lantern_glb := HD2DSceneHelpers.load_glb_matte(
		"res://assets/models/hd2d_stone_lantern_prop.glb",
		Vector3(scale_val, scale_val, scale_val)
	)
	lantern_glb.name = "RoadStoneLanternMesh"
	root.add_child(lantern_glb)

	if add_light:
		root.add_child(HD2DSceneHelpers.make_warm_lantern_light(
			Vector3(0.0, 1.62 * scale_val, 0.0),
			Color(1.0, 0.52, 0.26),
			energy,
			range_m,
			false
		))
	return root


func _build_offering_chest() -> void:
	var chest := Node3D.new()
	chest.name = "IronStrappedOfferingChest"

	var wood_mat := StandardMaterial3D.new()
	var wtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if wtex != null:
		wood_mat.albedo_texture = wtex
	wood_mat.albedo_color = Color(0.46, 0.30, 0.20)
	wood_mat.roughness = 0.97
	wood_mat.metallic = 0.0
	wood_mat.metallic_specular = 0.02
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var iron_mat := StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.22, 0.25, 0.30)
	iron_mat.roughness = 0.96
	iron_mat.metallic = 0.0
	iron_mat.metallic_specular = 0.02
	iron_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var clasp_mat := StandardMaterial3D.new()
	clasp_mat.albedo_color = Color(0.92, 0.74, 0.34)
	clasp_mat.emission_enabled = true
	clasp_mat.emission = Color(0.95, 0.72, 0.28)
	clasp_mat.emission_energy_multiplier = 0.85
	clasp_mat.roughness = 0.96
	clasp_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.96, 0.48, 0.64)
	body.mesh = bm
	body.material_override = wood_mat
	body.position = Vector3(0.0, 0.24, 0.0)
	chest.add_child(body)

	var strap_m := BoxMesh.new()
	strap_m.size = Vector3(0.09, 0.50, 0.68)
	for sx in [-0.36, 0.36]:
		var strap := MeshInstance3D.new()
		strap.mesh = strap_m
		strap.material_override = iron_mat
		strap.position = Vector3(sx, 0.25, 0.0)
		chest.add_child(strap)

	_chest_lid = Node3D.new()
	_chest_lid.name = "ChestLidPivot"
	_chest_lid.position = Vector3(0.0, 0.48, -0.32)
	chest.add_child(_chest_lid)

	var lid_mesh_node := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.98, 0.20, 0.66)
	lid_mesh_node.mesh = lm
	lid_mesh_node.material_override = wood_mat
	lid_mesh_node.position = Vector3(0.0, 0.10, 0.32)
	_chest_lid.add_child(lid_mesh_node)

	var clasp := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.18, 0.16, 0.08)
	clasp.mesh = cm
	clasp.material_override = clasp_mat
	clasp.position = Vector3(0.0, 0.04, 0.66)
	_chest_lid.add_child(clasp)

	if not _is_mobile_web():
		_chest_light = HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.0, 0.95, 0.1), Color(1.0, 0.78, 0.34), 1.4, 4.2)
		chest.add_child(_chest_light)

	if _chest_opened:
		_chest_lid.rotation_degrees.x = -76.0
		if is_instance_valid(_chest_light):
			_chest_light.light_energy = 0.25

	var chest_xform := Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(-24.0), 0.0)), CHEST_POS)
	HD2DPhysicsBoundaryKit.add_diegetic_barrier(self, chest, Vector3(1.00, 0.72, 0.68), chest_xform)


func _build_exorcism_stele() -> void:
	var stele := Node3D.new()
	stele.name = "AncientExorcismStele"

	var stone_mat := StandardMaterial3D.new()
	var stex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_stone_flag.png")
	if stex != null:
		stone_mat.albedo_texture = stex
	stone_mat.albedo_color = Color(0.46, 0.52, 0.58)
	stone_mat.roughness = 0.98
	stone_mat.metallic = 0.0
	stone_mat.metallic_specular = 0.02
	stone_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var rune_mat := StandardMaterial3D.new()
	rune_mat.albedo_color = Color(0.22, 0.58, 0.48)
	rune_mat.emission_enabled = true
	rune_mat.emission = Color(0.18, 0.56, 0.46)
	rune_mat.emission_energy_multiplier = 0.55
	rune_mat.roughness = 0.96
	rune_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var plinth := MeshInstance3D.new()
	var plm := BoxMesh.new()
	plm.size = Vector3(1.25, 0.34, 0.82)
	plinth.mesh = plm
	plinth.material_override = stone_mat
	plinth.position = Vector3(0.0, 0.17, 0.0)
	stele.add_child(plinth)

	var slab := MeshInstance3D.new()
	var slm := BoxMesh.new()
	slm.size = Vector3(0.92, 2.25, 0.34)
	slab.mesh = slm
	slab.material_override = stone_mat
	slab.position = Vector3(0.0, 1.45, 0.0)
	stele.add_child(slab)

	var rune_plate := MeshInstance3D.new()
	var rpm := BoxMesh.new()
	rpm.size = Vector3(0.48, 1.42, 0.05)
	rune_plate.mesh = rpm
	rune_plate.material_override = rune_mat
	rune_plate.position = Vector3(0.0, 1.48, 0.18)
	stele.add_child(rune_plate)

	if not _is_mobile_web():
		stele.add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.0, 1.5, 0.55), Color(0.24, 0.68, 0.56), 0.70, 4.0))

	var stele_xform := Transform3D(Basis.from_euler(Vector3(0.0, deg_to_rad(-18.0), 0.0)), STELE_POS)
	HD2DPhysicsBoundaryKit.add_diegetic_barrier(self, stele, Vector3(1.26, 2.55, 0.84), stele_xform)


func _build_gate_marker(node_name: String, pos: Vector3, col: Color) -> void:
	var gate := Node3D.new()
	gate.name = node_name
	gate.position = Vector3(pos.x, 0.0, pos.z)
	add_child(gate)

	var wood_mat := StandardMaterial3D.new()
	var wtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if wtex != null:
		wood_mat.albedo_texture = wtex
	wood_mat.albedo_color = Color(0.26, 0.22, 0.24)
	wood_mat.roughness = 0.98
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var pm := BoxMesh.new()
	pm.size = Vector3(0.22, 2.25, 0.22)
	var span_x := 3.55 if pos.z > 0.0 else 1.85
	for px in [-span_x, span_x]:
		var p := MeshInstance3D.new()
		p.name = "%s_Post_%s" % [node_name, "W" if px < 0.0 else "E"]
		p.mesh = pm
		p.material_override = wood_mat
		p.position = Vector3(0.0, 1.125, 0.0)
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(
			gate,
			p,
			Vector3(0.24, 2.25, 0.24),
			Transform3D(Basis.IDENTITY, Vector3(px, 0.0, 0.0))
		)

	# Subtle Octopath-authentic glowing rune-ring portal sigil (replaces flat solid cylinder)
	var ring := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.35, 2.35)
	ring.mesh = qm
	ring.rotation_degrees.x = -90.0
	ring.position = Vector3(0.0, 0.035, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rune_shader := ResourceLoader.load("res://shaders/boost_aura.gdshader") as Shader
	if rune_shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = rune_shader
		smat.set_shader_parameter("ring_color", Color(col.r, col.g, col.b, 0.42))
		smat.set_shader_parameter("boost_level", 0.75)
		ring.material_override = smat
	gate.add_child(ring)

	if not _is_mobile_web():
		gate.add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.0, 2.2, 0.0), col, 1.55, 6.4))


func _build_diegetic_perimeter_barriers() -> void:
	## ZERO INVISIBLE WALLS: Physical timber-and-stone trail fences, weathered temple north walls,
	## low south gate stone curbs, and riverside stone bollards + guardrails coupled 1:1 with StaticBody3D!
	var root := Node3D.new()
	root.name = "RoadDiegeticPerimeterBarriers"
	add_child(root)

	var stone_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(1.5, 0.6, 1.0))
	stone_mat.albedo_color = Color(0.54, 0.60, 0.68)
	var plaster_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_plaster_timber.png", Vector3(2.5, 1.0, 1.0), 1.1, false)
	plaster_mat.albedo_color = Color(0.68, 0.70, 0.72)
	var slate_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_roof_slate.png", Vector3(3.0, 0.6, 1.0), 1.2, false)
	slate_mat.albedo_color = Color(0.36, 0.42, 0.50)
	var wood_mat := StandardMaterial3D.new()
	var wtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if wtex != null:
		wood_mat.albedo_texture = wtex
	wood_mat.albedo_color = Color(0.30, 0.23, 0.19)
	wood_mat.roughness = 0.97
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var hedge_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_grass.png", Vector3(3.0, 1.0, 1.0), 1.0, false)
	hedge_mat.albedo_color = Color(0.24, 0.34, 0.28)

	# 1) East & West Road Timber-and-Stone Post-and-Rail Fences + Low Pine/Bamboo Hedges (x = +-6.25)
	var post_m := BoxMesh.new()
	post_m.size = Vector3(0.24, 0.88, 0.24)
	for side_idx in range(2):
		var side_x: float = -6.25 if side_idx == 0 else 6.25
		var side_tag: String = "West" if side_idx == 0 else "East"
		var z_spans := [[-8.15, -2.18], [1.58, 7.95]]
		for seg_idx in range(z_spans.size()):
			var z_span: Array = z_spans[seg_idx]
			var z0: float = float(z_span[0])
			var z1: float = float(z_span[1])
			var span_len: float = z1 - z0
			var z_mid: float = (z0 + z1) * 0.5

			var fence_vis := Node3D.new()
			fence_vis.name = "RoadFence_%s_%d" % [side_tag, seg_idx]

			for ry in [0.38, 0.72]:
				var rail := MeshInstance3D.new()
				var rm := BoxMesh.new()
				rm.size = Vector3(0.10, 0.09, span_len)
				rail.mesh = rm
				rail.material_override = wood_mat
				rail.position = Vector3(0.0, ry, 0.0)
				fence_vis.add_child(rail)

			var hedge := MeshInstance3D.new()
			var hm := BoxMesh.new()
			hm.size = Vector3(0.55, 0.52, span_len)
			hedge.mesh = hm
			hedge.material_override = hedge_mat
			hedge.position = Vector3(signf(side_x) * 0.42, 0.26, 0.0)
			fence_vis.add_child(hedge)

			var steps: int = maxi(2, int(round(span_len / 1.65)))
			for si in range(steps + 1):
				var pz := lerpf(z0, z1, float(si) / float(steps)) - z_mid
				var post := MeshInstance3D.new()
				post.mesh = post_m
				post.material_override = stone_mat
				post.position = Vector3(0.0, 0.44, pz)
				fence_vis.add_child(post)

			HD2DPhysicsBoundaryKit.add_diegetic_barrier(
				root,
				fence_vis,
				Vector3(0.32, 0.88, span_len + 0.24),
				Transform3D(Basis.IDENTITY, Vector3(side_x, 0.0, z_mid))
			)

	# 2) North Desolate Temple Garden Wall flanking NorthBossGate (z = -8.15, open ONLY at x in [-1.85, +1.85])
	var north_spans := [[-6.25, -1.85], [1.85, 6.25]]
	for nw_idx in range(north_spans.size()):
		var x_span: Array = north_spans[nw_idx]
		var x0: float = float(x_span[0])
		var x1: float = float(x_span[1])
		var w: float = x1 - x0
		var cx: float = (x0 + x1) * 0.5

		var wall_vis := Node3D.new()
		wall_vis.name = "NorthTempleWall_%d" % nw_idx

		var plinth := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(w + 0.12, 0.34, 0.46)
		plinth.mesh = pm
		plinth.material_override = stone_mat
		plinth.position = Vector3(0.0, 0.17, 0.0)
		wall_vis.add_child(plinth)

		var wall := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(w, 1.24, 0.34)
		wall.mesh = wm
		wall.material_override = plaster_mat
		wall.position = Vector3(0.0, 0.96, 0.0)
		wall_vis.add_child(wall)

		var cap := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(w + 0.20, 0.16, 0.56)
		cap.mesh = cm
		cap.material_override = slate_mat
		cap.position = Vector3(0.0, 1.64, 0.0)
		wall_vis.add_child(cap)

		HD2DPhysicsBoundaryKit.add_diegetic_barrier(
			root,
			wall_vis,
			Vector3(w + 0.12, 1.72, 0.48),
			Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, -8.15))
		)

	# 3) Low South Gate Stone Curbs flanking SouthMarketGate (z = +7.95, open ONLY at x in [-3.55, +3.55])
	var south_spans := [[-6.25, -3.55], [3.55, 6.25]]
	for sc_idx in range(south_spans.size()):
		var x_span: Array = south_spans[sc_idx]
		var x0: float = float(x_span[0])
		var x1: float = float(x_span[1])
		var w: float = x1 - x0
		var cx: float = (x0 + x1) * 0.5

		var curb := MeshInstance3D.new()
		curb.name = "SouthGateCurb_%d" % sc_idx
		var cbm := BoxMesh.new()
		cbm.size = Vector3(w, 0.42, 0.48)
		curb.mesh = cbm
		curb.material_override = stone_mat
		curb.position = Vector3(0.0, 0.21, 0.0)
		HD2DPhysicsBoundaryKit.add_diegetic_barrier(
			root,
			curb,
			Vector3(w, 0.42, 0.48),
			Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, 7.95))
		)

	# 4) Low Stream Embankment Stone Bollards + Timber Guardrails (open ONLY at bridge ramps x in [-1.65, +1.65])
	var bank_post_m := BoxMesh.new()
	bank_post_m.size = Vector3(0.22, 0.70, 0.22)
	for bank_idx in range(2):
		var bank_z: float = 1.54 if bank_idx == 0 else -2.14
		var bank_tag: String = "South" if bank_idx == 0 else "North"
		var x_spans := [[-6.15, -1.65], [1.65, 6.15]]
		for seg_idx in range(x_spans.size()):
			var x_span: Array = x_spans[seg_idx]
			var x0: float = float(x_span[0])
			var x1: float = float(x_span[1])
			var w: float = x1 - x0
			var cx: float = (x0 + x1) * 0.5

			var bank_vis := Node3D.new()
			bank_vis.name = "StreamGuardrail_%s_%d" % [bank_tag, seg_idx]

			var rail := MeshInstance3D.new()
			var rm := BoxMesh.new()
			rm.size = Vector3(w, 0.10, 0.10)
			rail.mesh = rm
			rail.material_override = wood_mat
			rail.position = Vector3(0.0, 0.54, 0.0)
			bank_vis.add_child(rail)

			var steps: int = maxi(2, int(round(w / 1.55)))
			for si in range(steps + 1):
				var px := lerpf(x0, x1, float(si) / float(steps)) - cx
				var post := MeshInstance3D.new()
				post.mesh = bank_post_m
				post.material_override = stone_mat
				post.position = Vector3(px, 0.35, 0.0)
				bank_vis.add_child(post)

			HD2DPhysicsBoundaryKit.add_diegetic_barrier(
				root,
				bank_vis,
				Vector3(w + 0.22, 0.70, 0.28),
				Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, bank_z))
			)


func _make_nameplate_3d(text_str: String, color: Color = Color(0.98, 0.88, 0.56)) -> Label3D:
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


func _build_daoist_npc() -> void:
	_npc_daoist = HD2DAnimatedActor.create_from_frames(
		"res://assets/sprites/animated/iron_daoist_frames.tres",
		HERO_PIXEL_SIZE,
		HERO_WORLD_HEIGHT
	)
	_npc_daoist.name = "RoadIronDaoistNPC"
	_npc_daoist.position = DAOIST_SHRINE_POS
	_npc_daoist.set_facing_dir8("se", "idle", true)
	_npc_daoist.add_child(_make_nameplate_3d("铁冠道人", Color(0.98, 0.84, 0.46)))
	_npc_daoist.visible = false
	add_child(_npc_daoist)
	_npc_daoist_blocker = HD2DPhysicsBoundaryKit.add_npc_blocker(self, DAOIST_SHRINE_POS, 0.34, 1.60, 0)
	_npc_daoist_blocker.name = "RoadIronDaoist_BlockerBody"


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
			return [Vector3(0.0, 0.0, 5.35)]
		2:
			return [
				Vector3(-0.85, 0.0, 5.20),
				Vector3(0.85, 0.0, 5.55),
			]
		_:
			return [
				Vector3(0.0, 0.0, 5.20),
				Vector3(0.35, 0.0, 5.95),
				Vector3(-0.35, 0.0, 6.45),
				Vector3(0.45, 0.0, 6.90),
			]


func _create_hero_entry(hid: String, frames_path: String, spawn_pos: Vector3, facing_dir8: String = "n") -> Dictionary:
	var holder := HD2DPhysicsBoundaryKit.make_actor_body("HeroBody_%s" % hid, 0.26, 1.45)
	var grounded_pos := spawn_pos
	grounded_pos.y = _sample_surface_y(grounded_pos)
	holder.position = grounded_pos
	add_child(holder)

	var actor := HD2DAnimatedActor.create_from_frames(frames_path, HERO_PIXEL_SIZE, HERO_WORLD_HEIGHT)
	actor.name = "Sprite"
	actor.set_facing_dir8(facing_dir8, "idle", true)
	actor.enable_occluded_silhouette(Color(1.0, 0.82, 0.34, 0.94), 2.0)
	holder.add_child(actor)

	return {
		"id": hid,
		"holder": holder,
		"actor": actor,
	}


func rebuild_active_party(preserve_pos: bool = false) -> void:
	## Dynamically spawns active heroes from GameState.party (1, 2, or 4) with uniform 2.15m height
	## and true 8-direction locomotion.
	var saved_leader_pos := Vector3(0.0, 0.0, 5.35)
	var saved_dir8 := "n"
	if preserve_pos and not _heroes.is_empty():
		var old_holder: Node3D = _heroes[0]["holder"]
		var old_actor: HD2DAnimatedActor = _heroes[0]["actor"]
		if is_instance_valid(old_holder):
			saved_leader_pos = old_holder.position
		if is_instance_valid(old_actor):
			saved_dir8 = old_actor.current_dir8

	for h in _heroes:
		var old_h: Node3D = h["holder"]
		if is_instance_valid(old_h):
			old_h.queue_free()
	_heroes.clear()

	var specs := _get_active_party_specs()
	var default_positions := _default_party_positions(specs.size())

	for i in range(specs.size()):
		var hid: String = str(specs[i]["id"])
		var fpath: String = str(specs[i]["frames"])
		var spawn_pos: Vector3
		if preserve_pos:
			if i == 0:
				spawn_pos = saved_leader_pos
			elif not _trail_points.is_empty():
				spawn_pos = _sample_trail_at_distance(FOLLOW_STAGGER_M * float(i))
			else:
				spawn_pos = saved_leader_pos + Vector3(0.0, 0.0, float(i) * FOLLOW_STAGGER_M * 0.65)
		else:
			spawn_pos = default_positions[mini(i, default_positions.size() - 1)]
		var entry := _create_hero_entry(hid, fpath, spawn_pos, saved_dir8 if preserve_pos else "n")
		_heroes.append(entry)

	var lead_pos: Vector3 = (_heroes[0]["holder"] as Node3D).position
	_trail_points.clear()
	for k in range(40):
		_trail_points.append(Vector3(lead_pos.x, lead_pos.y, lead_pos.z + float(k) * 0.12))

	if is_instance_valid(_camera_rig) and not _heroes.is_empty():
		_camera_rig.target = _heroes[0]["holder"] as Node3D


func refresh_act_staging() -> void:
	## Shows Iron-Crown Daoist beside BRAZIER_POS during Act 3 (whisk grant) and Act 4A (rally),
	## hiding him once he joins GameState.party!
	var act_id := _get_story_act()
	var daoist_in_party := _is_hero_in_party("iron_daoist")
	var show_daoist := false
	if not daoist_in_party:
		if act_id == "act3_seek_whisk_midnight_terror":
			show_daoist = true
		elif act_id == "act4_chen_seeks_daoist_exorcism":
			show_daoist = true

	if is_instance_valid(_npc_daoist):
		_npc_daoist.visible = show_daoist
		if show_daoist:
			_npc_daoist.position = DAOIST_SHRINE_POS
			_npc_daoist.set_facing_dir8("se", "idle", false)
	if is_instance_valid(_npc_daoist_blocker):
		_npc_daoist_blocker.position = DAOIST_SHRINE_POS
		_npc_daoist_blocker.collision_layer = 1 if show_daoist else 0

	_update_zone_plate_for_act(act_id, daoist_in_party)
	_update_interact_prompt()


func _update_zone_plate_for_act(act_id: String, daoist_in_party: bool) -> void:
	match act_id:
		"act3_seek_whisk_midnight_terror":
			_zone_title_lbl.text = _t("◆ 第三幕 · 荒郊破庙古道", "◆ Act III · Desolate Temple Road")
			if _has_story_flag("whisk_talisman"):
				_zone_sub_lbl.text = _t("已得镇邪拂尘 · 速从南门归家悬于寝门", "Whisk Obtained · Return South to Hang on Bedroom Door")
			else:
				_zone_sub_lbl.text = _t("阴雾绕石桥 · 火盆旁长跪求铁冠道人赐拂尘", "Misty Road · Kneel Before Iron-Crown Daoist by Brazier")
		"act4_chen_seeks_daoist_exorcism":
			if daoist_in_party:
				_zone_title_lbl.text = _t("◆ 第四幕 · 铁冠道人与陈氏同赴南院", "◆ Act IV · Daoist & Lady Chen March North")
				_zone_sub_lbl.text = _t("双人同行 · 越石桥直入北门南院驱魔", "Duo Exorcism · Cross Bridge to North South-Courtyard Gate")
			else:
				_zone_title_lbl.text = _t("◆ 第四幕 · 陈氏独行破庙古道", "◆ Act IV · Lady Chen on Temple Road")
				_zone_sub_lbl.text = _t("凄雨寒雾 · 速至火盆旁泣请铁冠道人同归伏妖", "Rainy Mist · Rally Iron-Crown Daoist Beside the Brazier")
		_:
			_zone_title_lbl.text = _t("◆ 荒郊破庙古道", "◆ Desolate Temple Road")
			_zone_sub_lbl.text = _t("阴雾绕石桥 · 北行直抵南院驱魔场", "Misty Stone Bridge · North to Exorcism Courtyard")


func _build_roaming_ghosts() -> void:
	var ghost_specs := [
		{
			"id": "paper_wisp",
			"name_zh": "纸人灯魅",
			"name_en": "Paper-Doll Lantern Wisp",
			"frames": "res://assets/sprites/animated/paper_wisp_frames.tres",
			"px_size": 0.0078,
			"home": Vector3(3.4, 0.0, 1.8),
			"waypoints": [Vector3(3.4, 0.0, 1.8), Vector3(1.8, 0.0, 3.0), Vector3(4.2, 0.0, 3.2)],
			"glow": Color(0.32, 0.94, 0.76),
			"detect_r": 4.3,
		},
		{
			"id": "grave_specter",
			"name_zh": "荒坟鬼卒",
			"name_en": "Graveyard Specter",
			"frames": "res://assets/sprites/animated/grave_specter_frames.tres",
			"px_size": 0.0080,
			"home": Vector3(-2.6, 0.0, -3.2),
			"waypoints": [Vector3(-2.6, 0.0, -3.2), Vector3(1.4, 0.0, -3.8), Vector3(-1.2, 0.0, -5.2)],
			"glow": Color(0.92, 0.34, 0.28),
			"detect_r": 4.5,
		},
	]

	for spec in ghost_specs:
		var gid: String = spec["id"]
		var root := Node3D.new()
		root.name = "RoamingGhost_%s" % gid
		root.position = spec["home"]
		add_child(root)

		var sprite_actor: SpriteBase3D = HD2DAnimatedActor.create_from_frames(spec["frames"], float(spec["px_size"]))
		sprite_actor.name = "GhostSprite"
		root.add_child(sprite_actor)

		if not _is_mobile_web():
			var light_energy := 0.55 if gid == "paper_wisp" else 1.15
			var glight := HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.0, 1.4, -0.55), spec["glow"], light_energy, 4.4)
			root.add_child(glight)

		var alert_lbl := Label3D.new()
		alert_lbl.name = "TelegraphBang"
		alert_lbl.text = "!"
		alert_lbl.pixel_size = 0.0115
		alert_lbl.font_size = 64
		alert_lbl.modulate = Color(1.0, 0.26, 0.22)
		alert_lbl.outline_modulate = Color(1.0, 0.90, 0.44)
		alert_lbl.outline_size = 10
		alert_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		alert_lbl.no_depth_test = true
		alert_lbl.position = Vector3(0.0, 3.05, 0.0)
		alert_lbl.visible = false
		root.add_child(alert_lbl)

		var defeated := _defeated_ids.has(gid)
		root.visible = not defeated

		_ghosts.append({
			"id": gid,
			"root": root,
			"actor": sprite_actor,
			"alert_lbl": alert_lbl,
			"home": spec["home"],
			"waypoints": spec["waypoints"],
			"wp_idx": 0,
			"detect_r": float(spec["detect_r"]),
			"state": "defeated" if defeated else "patrol",
			"alert_timer": 0.0,
			"triggered": false,
			"bob_phase": 0.0 if gid == "paper_wisp" else 2.1,
		})


func mark_enemy_defeated(enemy_id: String) -> void:
	_defeated_ids[enemy_id] = true
	var gs := _get_gs()
	if gs != null and "defeated_road_enemies" in gs:
		var arr: Variant = gs.get("defeated_road_enemies")
		if typeof(arr) == TYPE_ARRAY and not (arr as Array).has(enemy_id):
			(arr as Array).append(enemy_id)
	for g in _ghosts:
		if str(g["id"]) == enemy_id:
			g["state"] = "defeated"
			g["triggered"] = true
			var root: Node3D = g["root"]
			if is_instance_valid(root):
				root.visible = false
	_refresh_quest_banner()


func _setup_camera() -> void:
	_camera_rig = HD2DCameraRig.new()
	_camera_rig.name = "RoadCameraRig"
	if not _heroes.is_empty():
		_camera_rig.target = _heroes[0]["holder"] as Node3D
	_camera_rig.pitch_degrees = -29.0
	_camera_rig.default_fov = 24.5
	_camera_rig.distance = 23.5
	_camera_rig.focus_height = 1.05
	_camera_rig.follow_bounds = Rect2(-5.5, -5.8, 11.0, 11.8)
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
	_hud_layer.name = "RoadHUDLayer"
	_hud_layer.layer = 12
	add_child(_hud_layer)

	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_layer.add_child(_hud_root)

	_zone_panel = _make_hud_panel(0.84, Color(0.42, 0.82, 0.68, 0.86), 10)
	_zone_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_zone_panel.offset_left = 28
	_zone_panel.offset_top = 20
	_zone_panel.offset_right = 450
	_zone_panel.offset_bottom = 84
	var zv := VBoxContainer.new()
	zv.add_theme_constant_override("separation", 2)
	_zone_title_lbl.add_theme_font_size_override("font_size", 21)
	_zone_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zone_title_lbl.add_theme_color_override("font_color", Color(0.99, 0.86, 0.48))
	zv.add_child(_zone_title_lbl)
	_zone_sub_lbl.add_theme_font_size_override("font_size", 15)
	_zone_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zone_sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 0.86))
	zv.add_child(_zone_sub_lbl)
	_zone_panel.add_child(zv)
	_hud_root.add_child(_zone_panel)

	_prompt_panel = _make_hud_panel(0.92, Color(0.96, 0.72, 0.34, 0.95), 12)
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -310
	_prompt_panel.offset_right = 310
	_prompt_panel.offset_top = -126
	_prompt_panel.offset_bottom = -70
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
	_prompt_lbl.add_theme_font_size_override("font_size", 21)
	_prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54))
	_prompt_panel.add_child(_prompt_lbl)
	_prompt_panel.visible = false
	_hud_root.add_child(_prompt_panel)

	_toast_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_lbl.offset_top = -176
	_toast_lbl.offset_bottom = -138
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 22)
	_toast_lbl.add_theme_color_override("font_color", Color(0.42, 0.96, 0.80))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08))
	_toast_lbl.add_theme_constant_override("outline_size", 5)
	_hud_root.add_child(_toast_lbl)

	_controls_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_controls_lbl.offset_top = -48
	_controls_lbl.offset_bottom = -14
	_controls_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_controls_lbl.add_theme_font_size_override("font_size", 16)
	_controls_lbl.add_theme_color_override("font_color", Color(0.84, 0.82, 0.74))
	_controls_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.08))
	_controls_lbl.add_theme_constant_override("outline_size", 4)
	_hud_root.add_child(_controls_lbl)

	_dialogue_ui = RPGDialogueShopUI.new()
	_dialogue_ui.name = "RoadDialogueUI"
	add_child(_dialogue_ui)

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
		_zone_panel.offset_bottom = 96.0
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
				qp.offset_bottom = 96.0
	else:
		_zone_panel.offset_left = 28.0
		_zone_panel.offset_top = 20.0
		_zone_panel.offset_right = 450.0
		_zone_panel.offset_bottom = 84.0
		_zone_title_lbl.add_theme_font_size_override("font_size", 21)
		_zone_sub_lbl.add_theme_font_size_override("font_size", 15)
		if is_instance_valid(_dialogue_ui):
			var qpanel_v: Variant = _dialogue_ui.get("_quest_panel")
			if qpanel_v is PanelContainer:
				var qp := qpanel_v as PanelContainer
				qp.offset_left = -540.0
				qp.offset_right = -32.0
				qp.offset_top = 22.0
				qp.offset_bottom = 112.0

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
		_prompt_panel.offset_left = -310.0
		_prompt_panel.offset_right = 310.0
		_prompt_panel.offset_top = -126.0
		_prompt_panel.offset_bottom = -70.0
		_prompt_lbl.add_theme_font_size_override("font_size", 21)
		_toast_lbl.offset_top = -176.0
		_toast_lbl.offset_bottom = -138.0


func set_exploration_hud_visible(vis: bool) -> void:
	_hud_visible = vis
	_hud_layer.visible = vis
	if is_instance_valid(_dialogue_ui):
		if vis:
			_refresh_quest_banner()
		else:
			_dialogue_ui.update_quest_banner("", -1)


func refresh_ui() -> void:
	_update_zone_plate_for_act(_get_story_act(), _is_hero_in_party("iron_daoist"))
	_controls_lbl.text = _t(
		"WASD 八向移动   ·   E 铁冠道人/火盆/宝箱/古碑/出入关卡   ·   Tab 队伍   ·   避开或迎战巡游孤魂",
		"WASD 8-Dir Move   ·   E Daoist/Brazier/Chest/Stele/Gates   ·   Tab Party   ·   Evade or Fight Ghosts"
	)
	_refresh_quest_banner()
	_update_interact_prompt()
	_update_responsive_hud()


func _refresh_quest_banner() -> void:
	if not is_instance_valid(_dialogue_ui) or not _hud_visible:
		return
	var gs := _get_gs()
	if gs != null and "quest_step" in gs:
		var q := RPGData.get_quest_banner_text(str(gs.get("quest_step")), str(gs.get("locale")), bool(gs.get("boss_defeated")))
		if not q.is_empty():
			_dialogue_ui.update_quest_banner(q, _get_gold())
			return
	var remaining := 0
	for g in _ghosts:
		if str(g["state"]) != "defeated":
			remaining += 1
	var step_txt := _t(
		"★ 穿越破庙古道（余灵 %d）· 步入北门南院驱魔" % remaining,
		"★ Cross Desolate Temple Road (%d Spirits) · Enter North Gate" % remaining
	)
	_dialogue_ui.update_quest_banner(step_txt, _get_gold())


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_timer = 3.0


func _sample_surface_y(pos: Vector3) -> float:
	if absf(pos.z - BRIDGE_Z) < BRIDGE_HALF_SPAN and absf(pos.x - BRIDGE_X) <= BRIDGE_WALK_HALF_W + 0.25:
		return HD2DSceneHelpers.sample_bridge_surface_y(pos.z - BRIDGE_Z, BRIDGE_SCALE)
	return 0.0


func _detect_surface(pos: Vector3) -> String:
	if absf(pos.z - BRIDGE_Z) < BRIDGE_HALF_SPAN and absf(pos.x - BRIDGE_X) <= BRIDGE_WALK_HALF_W + 0.25:
		return "stone"
	if pos.z > -2.25 and pos.z < 1.65:
		return "water"
	if absf(pos.x) > 5.2:
		return "grass"
	return "stone"


func _update_interact_prompt() -> void:
	if _heroes.is_empty():
		return
	var lp: Vector3 = (_heroes[0]["holder"] as Node3D).position
	var act_id := _get_story_act()
	var best_id := ""
	var best_dist := 999.0

	var checks: Array = [
		["brazier", BRAZIER_POS, 2.05],
		["stele", STELE_POS, 2.20],
		["south_gate", SOUTH_GATE_POS, 2.20],
		["north_gate", NORTH_GATE_POS, 2.25],
	]
	if is_instance_valid(_npc_daoist) and _npc_daoist.visible:
		checks.append(["daoist_npc", DAOIST_SHRINE_POS, 2.35])
	if not _chest_opened:
		checks.append(["chest", CHEST_POS, 2.05])

	for chk in checks:
		var cid: String = str(chk[0])
		var cpos: Vector3 = chk[1]
		var rad: float = float(chk[2])
		var d := Vector2(lp.x - cpos.x, lp.z - cpos.z).length()
		if d <= rad and d < best_dist:
			best_dist = d
			best_id = cid

	_active_interactable = best_id
	if best_id.is_empty() or not _hud_visible or (is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()):
		_prompt_panel.visible = false
		return

	_prompt_panel.visible = true
	match best_id:
		"daoist_npc":
			if act_id == "act4_chen_seeks_daoist_exorcism":
				_prompt_lbl.text = _t("[E] 泣告铁冠道人 · 请随我赴南院伏妖", "[E] Rally Iron-Crown Daoist · Exorcise the Demon")
			else:
				_prompt_lbl.text = _t("[E] 长跪求铁冠道人赐【镇邪拂尘】", "[E] Kneel & Implore Daoist for Exorcism Whisk")
		"brazier":
			_prompt_lbl.text = _t("[E] 镇邪火盆 · 夜话回满 HP/SP", "[E] Daoist Brazier · Night Banter & Full Heal")
		"chest":
			_prompt_lbl.text = _t("[E] 开启供奉铁木匣", "[E] Open Iron-Strapped Offering Chest")
		"stele":
			_prompt_lbl.text = _t("[E] 观摩镇魔古碑", "[E] Inspect Ancient Exorcism Stele")
		"south_gate":
			_prompt_lbl.text = _t("[E] 返回太原暮市", "[E] Return to Taiyuan Market")
		"north_gate":
			if act_id == "act4_chen_seeks_daoist_exorcism" and _is_hero_in_party("iron_daoist"):
				_prompt_lbl.text = _t("[E] 步入南院 · 联手诛灭画皮妖鬼", "[E] Enter South Courtyard · Exorcise Painted Skin")
			else:
				_prompt_lbl.text = _t("[E] 步入南院驱魔场", "[E] Enter Exorcism Courtyard")


func _full_heal_party() -> void:
	var gs := _get_gs()
	if gs == null:
		return
	if gs.has_method("full_heal_party"):
		gs.call("full_heal_party")
	elif "party" in gs:
		var party_arr: Variant = gs.get("party")
		if typeof(party_arr) == TYPE_ARRAY:
			for m in (party_arr as Array):
				if typeof(m) == TYPE_DICTIONARY:
					m["hp"] = int(m.get("max_hp", 100))
					m["sp"] = int(m.get("max_sp", 40))
	if gs.has_method("save_game"):
		gs.call("save_game")


func _open_offering_chest() -> void:
	if _chest_opened:
		return
	_chest_opened = true
	if is_instance_valid(_chest_lid):
		var tw := create_tween()
		tw.tween_property(_chest_lid, "rotation_degrees:x", -76.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if is_instance_valid(_chest_light):
		_chest_light.light_energy = 0.25

	var gs := _get_gs()
	if gs != null:
		if "gold" in gs:
			gs.set("gold", int(gs.get("gold")) + 90)
		if "inventory" in gs and typeof(gs.get("inventory")) == TYPE_DICTIONARY:
			var inv: Dictionary = gs.get("inventory")
			inv["anshen_soup"] = int(inv.get("anshen_soup", 0)) + 1
		if "road_chest_opened" in gs:
			gs.set("road_chest_opened", true)
		if gs.has_method("set_flag"):
			gs.call("set_flag", "road_offering_chest_opened", true)
		gs.set_meta("road_offering_chest_opened", true)
		if gs.has_method("save_game"):
			gs.call("save_game")

	if AudioSynth != null:
		AudioSynth.play_boost_chime(2)
	_refresh_quest_banner()
	_update_interact_prompt()
	_update_responsive_hud()
	_show_toast(_t("★ 获得 90 文与【安神汤】×1！", "★ Obtained 90 Coins & Calming Soup x1!"))


func _trigger_interaction() -> void:
	if _active_interactable.is_empty():
		return
	var act_id := _get_story_act()
	match _active_interactable:
		"daoist_npc":
			if not _heroes.is_empty() and is_instance_valid(_npc_daoist):
				var lh: Node3D = _heroes[0]["holder"]
				var la: HD2DAnimatedActor = _heroes[0]["actor"]
				var delta_xz := Vector2(_npc_daoist.position.x - lh.position.x, _npc_daoist.position.z - lh.position.z)
				if delta_xz.length_squared() > 0.0004:
					la.set_facing_dir8(HD2DAnimatedActor.vector_to_dir8(delta_xz), "idle", false)
					_npc_daoist.set_facing_dir8(HD2DAnimatedActor.vector_to_dir8(-delta_xz), "idle", false)
			_full_heal_party()
			if AudioSynth != null:
				AudioSynth.play_boost_chime(2)
			if act_id == "act4_chen_seeks_daoist_exorcism":
				daoist_rally_requested.emit()
			else:
				daoist_whisk_requested.emit()
		"brazier":
			_full_heal_party()
			if AudioSynth != null:
				AudioSynth.play_boost_chime(2)
			_show_toast(_t("◆ 镇邪火盆暖意融融，全队 HP/SP 已回满！", "◆ The Daoist Brazier warms the night — Party HP/SP restored!"))
			brazier_banter_requested.emit()
		"chest":
			_open_offering_chest()
		"stele":
			_dialogue_ui.open_dialogue(
				"镇魔古碑铭文",
				"Ancient Exorcism Stele",
				[
					"『太原古道，阴雨易聚画皮妖氛。妖以朱笔绘人皮，昼媚而夜狰。』",
					"『唯有赤火、圣光、剑罡与天雷可破其护盾；待铁冠拂尘落印，真身青面夜叉必现，切忌掉以轻心！』"
				],
				[
					"'Along the rainy Taiyuan temple road gathers the Painted Skin miasma — fair by candlelight, monstrous by night.'",
					"'Fire, Light, Sword, and Lightning shatter its guard. Beware when its painted guise tears to reveal the Azure-Fanged Yaksha!'"
				],
				false,
				"iron_daoist"
			)
		"south_gate":
			if AudioSynth != null:
				AudioSynth.play_ui_tick()
			return_to_market.emit()
		"north_gate":
			if AudioSynth != null:
				AudioSynth.play_boost_chime(1)
			enter_boss_courtyard.emit()
			enter_boss_sanctum.emit()


func setup_capture_pose() -> void:
	## Cleanly stages the current GameState.party (1, 2, or 4 heroes) on the south stone approach
	## (z = 4.0..4.3) facing angled 8-dir sprites with ZERO parapet clipping, plus glowing Daoist
	## brazier & visible Paper-Doll Lantern Wisp & Grave Specter across the bridge!
	_capture_frozen = true
	rebuild_active_party(false)
	refresh_act_staging()

	var hero_poses: Array[Vector3]
	var hero_dirs: Array[String]
	if _heroes.size() <= 1:
		hero_poses = [Vector3(0.0, 0.0, 4.25)]
		hero_dirs = ["nw"]
	elif _heroes.size() == 2:
		hero_poses = [
			Vector3(-1.10, 0.0, 4.15),
			Vector3(1.15, 0.0, 4.45),
		]
		hero_dirs = ["ne", "nw"]
	else:
		hero_poses = [
			Vector3(-1.75, 0.0, 4.15),
			Vector3(-0.40, 0.0, 4.35),
			Vector3(0.95, 0.0, 4.35),
			Vector3(2.30, 0.0, 4.20),
		]
		hero_dirs = ["ne", "ne", "nw", "nw"]

	for i in range(mini(_heroes.size(), hero_poses.size())):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		holder.visible = true
		var hp := hero_poses[i]
		hp.y = _sample_surface_y(hp)
		holder.position = hp
		actor.set_facing_dir8(hero_dirs[i], "idle", true)

	for g in _ghosts:
		var root: Node3D = g["root"]
		var alert_lbl: Label3D = g["alert_lbl"]
		if not is_instance_valid(root):
			continue
		root.visible = true
		if is_instance_valid(alert_lbl):
			alert_lbl.visible = false
		if str(g["id"]) == "paper_wisp":
			root.position = Vector3(3.55, 0.14, 2.15)
		else:
			root.position = Vector3(-2.85, 0.16, -2.65)

	if is_instance_valid(_camera_rig):
		_camera_rig.clear_focus_rack()
		_camera_rig.target = null
		_camera_rig.global_position = Vector3(0.1, 1.05, 1.65)
		_camera_rig.snap_to_target()
	_update_interact_prompt()


func _update_roaming_ghosts(delta: float, leader_pos: Vector3, can_trigger: bool) -> void:
	for g in _ghosts:
		var state: String = str(g["state"])
		if state == "defeated":
			continue
		var root: Node3D = g["root"]
		var actor: HD2DAnimatedActor = g["actor"] as HD2DAnimatedActor
		var alert_lbl: Label3D = g["alert_lbl"]
		if not is_instance_valid(root):
			continue

		var bob := 0.14 + sin(_elapsed * 2.8 + float(g["bob_phase"])) * 0.08
		root.position.y = bob

		if _capture_frozen or not can_trigger:
			if actor != null:
				actor.update_locomotion(Vector2.ZERO, false)
			continue

		var to_player := Vector2(leader_pos.x - root.position.x, leader_pos.z - root.position.z)
		var dist_player := to_player.length()
		var detect_r: float = float(g["detect_r"])

		match state:
			"patrol":
				if is_instance_valid(alert_lbl):
					alert_lbl.visible = false
				var wps: Array = g["waypoints"]
				var wp_idx: int = int(g["wp_idx"])
				var target_wp: Vector3 = wps[wp_idx]
				var to_wp := Vector2(target_wp.x - root.position.x, target_wp.z - root.position.z)
				if to_wp.length() < 0.25:
					g["wp_idx"] = (wp_idx + 1) % wps.size()
				else:
					var dir := to_wp.normalized()
					root.position.x += dir.x * 1.55 * delta
					root.position.z += dir.y * 1.55 * delta
					if actor != null:
						actor.update_locomotion(dir, true)

				# Millington perception check -> enter 0.55s '!' telegraph!
				if dist_player <= detect_r:
					g["state"] = "alert"
					g["alert_timer"] = GHOST_TELEGRAPH_DURATION
					if is_instance_valid(alert_lbl):
						alert_lbl.visible = true
					if actor != null:
						actor.update_locomotion(to_player, false)
					if AudioSynth != null:
						AudioSynth.play_ui_tick()

			"alert":
				var rem: float = float(g["alert_timer"]) - delta
				g["alert_timer"] = rem
				if is_instance_valid(alert_lbl):
					alert_lbl.visible = true
					alert_lbl.position.y = 3.05 + sin(_elapsed * 24.0) * 0.08
				if actor != null:
					actor.update_locomotion(to_player, false)
				if rem <= 0.0:
					if is_instance_valid(alert_lbl):
						alert_lbl.visible = false
					if dist_player <= 1.48 and not bool(g["triggered"]):
						g["triggered"] = true
						g["state"] = "engaged"
						if AudioSynth != null:
							AudioSynth.play_hit_or_break(false, true)
						encounter_triggered.emit(str(g["id"]))
					else:
						g["state"] = "chase"

			"chase":
				if is_instance_valid(alert_lbl):
					alert_lbl.visible = false
				var home_pos: Vector3 = g["home"]
				var dist_home := Vector2(root.position.x - home_pos.x, root.position.z - home_pos.z).length()
				if dist_player > detect_r * 1.55 or dist_home > 6.4:
					g["state"] = "patrol"
				else:
					var cdir := to_player.normalized()
					root.position.x += cdir.x * 3.55 * delta
					root.position.z += cdir.y * 3.55 * delta
					if actor != null:
						actor.update_locomotion(cdir, true)
					if dist_player <= 1.38 and not bool(g["triggered"]):
						g["triggered"] = true
						g["state"] = "engaged"
						if AudioSynth != null:
							AudioSynth.play_hit_or_break(false, true)
						encounter_triggered.emit(str(g["id"]))


func _process(delta: float) -> void:
	_elapsed += delta
	if _portal_cooldown > 0.0:
		_portal_cooldown = maxf(0.0, _portal_cooldown - delta)
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_lbl.text = ""

	if _heroes.is_empty():
		return

	var modal_open := is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()
	var can_move := (not _capture_frozen) and _hud_visible and (not modal_open) and (get_tree() == null or not get_tree().paused)
	var leader_holder: Node3D = _heroes[0]["holder"]

	_update_roaming_ghosts(delta, leader_holder.position, can_move)
	_update_interact_prompt()


func _physics_process(delta: float) -> void:
	if _capture_frozen or _heroes.is_empty():
		return

	var modal_open := is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()
	var can_move := _hud_visible and (not modal_open) and (get_tree() == null or not get_tree().paused)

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

	for idx in range(1, _heroes.size()):
		var desired_pos := _sample_trail_at_distance(FOLLOW_STAGGER_M * float(idx))
		var h_holder: Node3D = _heroes[idx]["holder"]
		var h_actor: HD2DAnimatedActor = _heroes[idx]["actor"]
		var prev_h := h_holder.position
		h_holder.position = prev_h.lerp(desired_pos, 1.0 - exp(-9.5 * delta))
		var h_vel := h_holder.position - prev_h
		var h_spd := Vector2(h_vel.x, h_vel.z).length() / maxf(delta, 0.001)
		h_actor.update_locomotion(Vector2(h_vel.x, h_vel.z), h_spd > 0.35)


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
