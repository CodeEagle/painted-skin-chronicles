class_name TaiyuanMarketScene
extends Node3D
## Painted Skin: Taiyuan Nocturne — Rainy Taiyuan Dusk Market & Wang's Study Courtyard
## Features matte flagstones, misty canal under arched bridge, Scholar's Study Pavilion with
## smooth 0.45s detachable Roof dissolve + study interior, Watchtower, outer-framed bokeh trees,
## candlelit Study Window Peek trigger, Watchman Zhao & Apothecary Zhou (Rest 30 文 + Shop),
## 4 animated Ming-Qing heroes with 1.55m follow stagger, behind-wall golden rim silhouette,
## 4-surface footsteps + wet dust, and North Ghost-Jade Gate to Desolate Temple Road.

signal enter_desolate_road
signal enter_boss_battle
signal window_peek_triggered

const HERO_IDS: Array[String] = ["wang_sheng", "lady_chen", "iron_daoist", "mad_beggar"]
const HERO_PIXEL_SIZE: float = 0.0086
const FOLLOW_STAGGER_M: float = 1.55
const MOVE_SPEED: float = 4.65
const STEP_DIST_INTERVAL: float = 0.72
const ROOF_DISSOLVE_DURATION: float = 0.45

const PAVILION_POS := Vector3(4.8, 0.0, -3.2)
const PAVILION_SCALE: float = 1.15
const WINDOW_PEEK_POS := Vector3(3.2, 0.0, -0.8)
const WATCHMAN_POS := Vector3(-5.8, 0.0, 3.45)
const APOTHECARY_POS := Vector3(4.3, 0.0, 1.35)
const WATCHTOWER_POS := Vector3(-6.2, 0.0, -4.6)

var _portal_pos: Vector3 = Vector3(0.0, 0.2, -7.2)

var _camera_rig: HD2DCameraRig
var _atmo: GothicRainAtmosphere
var _dialogue_ui: RPGDialogueShopUI

var _heroes: Array[Dictionary] = []
var _trail_points: Array[Vector3] = []
var _step_dist_accum: float = 0.0
var _portal_cooldown: float = 0.0

# Detachable Roof dissolve state
var _roof_meshes: Array[MeshInstance3D] = []
var _roof_dissolved: bool = false
var _roof_tween: Tween = null
var _roof_alpha: float = 0.0

# Interactable visual markers
var _window_beacon: MeshInstance3D = null
var _portal_beacon: MeshInstance3D = null
var _npc_zhao: HD2DAnimatedActor = null
var _npc_zhou: HD2DAnimatedActor = null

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


func _ready() -> void:
	_build_environment_and_diorama()
	_build_npcs_and_party()
	_build_hud_and_dialogue_ui()
	_setup_camera()
	_refresh_quest_banner()
	refresh_ui()
	if AdaptiveBGM != null and AdaptiveBGM.has_method("set_mood"):
		AdaptiveBGM.set_mood("town")


func _t(zh: String, en: String) -> String:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and gs.has_method("t"):
		return str(gs.call("t", zh, en))
	return zh


func _is_reduced_motion() -> bool:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "reduced_motion" in gs:
		return bool(gs.get("reduced_motion"))
	return false


func _get_gold() -> int:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "gold" in gs:
		return int(gs.get("gold"))
	return 180


func _get_inventory() -> Dictionary:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "inventory" in gs and typeof(gs.get("inventory")) == TYPE_DICTIONARY:
		return gs.get("inventory")
	return {}


func _build_environment_and_diorama() -> void:
	var we := HD2DSceneHelpers.build_hd2d_environment(false)
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.name = "TaiyuanMoonlight"
	moon.light_color = Color(0.76, 0.80, 0.86)
	moon.light_energy = 0.78
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-45.0, 28.0, 0.0)
	add_child(moon)

	# Rain-slicked dark flagstones plaza
	var ground := MeshInstance3D.new()
	ground.name = "MarketFlagstones"
	var gm := PlaneMesh.new()
	gm.size = Vector2(36.0, 28.0)
	ground.mesh = gm
	var stone_mat := HD2DSceneHelpers.make_matte_ground_material("res://assets/textures/hd2d/px_stone_flag.png", Vector3(14, 12, 1))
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

	# Rain puddles along flagstones for water-step contrast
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

	# Outer-framed bokeh cypress & plum trees strictly at x <= -8.9 / x >= +8.5 (ZERO hero/NPC occlusion!)
	var tree_spots := [
		["pine", Vector3(-8.9, 0.0, -2.0), 1.18, 12.0],
		["maple", Vector3(-9.2, 0.0, 3.2), 1.12, -25.0],
		["pine", Vector3(-9.4, 0.0, -6.8), 1.26, 48.0],
		["maple", Vector3(8.5, 0.0, 2.2), 1.10, 20.0],
		["pine", Vector3(8.9, 0.0, -3.8), 1.22, -32.0],
		["maple", Vector3(9.2, 0.0, -7.2), 1.16, 60.0],
	]
	for ts in tree_spots:
		var mpath := "res://assets/models/hd2d_tree_pine.glb" if ts[0] == "pine" else "res://assets/models/hd2d_tree_maple.glb"
		var sc: float = float(ts[2])
		var tr := HD2DSceneHelpers.load_glb_matte(mpath, Vector3(sc, sc, sc))
		tr.position = ts[1]
		tr.rotation_degrees.y = float(ts[3])
		add_child(tr)

	# Gothic Rain Atmosphere + Study Interior nested inside the Pavilion
	_atmo = GothicRainAtmosphere.new()
	_atmo.name = "MarketRainAtmosphere"
	add_child(_atmo)
	_atmo.setup_biome("market", Vector3(-11.0, 0.0, -9.5), Vector3(11.0, 8.2, 8.5))
	add_child(_atmo.build_study_interior(PAVILION_POS))

	# Warm vermilion-crimson lantern posts & lights (zero actor/NPC occlusion!)
	var lantern_posts := [
		Vector3(-7.6, 0.0, 2.3),
		Vector3(1.1, 0.0, -1.6),
		Vector3(6.8, 0.0, 1.4),
		Vector3(-4.8, 0.0, -2.6),
	]
	for lp in lantern_posts:
		add_child(_build_lantern_post(lp, Color(0.98, 0.34, 0.20)))

	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(-3.0, 2.0, 0.8), Color(1.0, 0.52, 0.26), 2.5, 8.2))
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(4.2, 2.3, 1.2), Color(1.0, 0.60, 0.30), 2.6, 8.4))
	add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(-6.2, 5.2, -4.2), Color(0.96, 0.40, 0.24), 2.6, 10.0))

	# Candlelit Study Lattice Window Marker at Vector3(3.2, 0.0, -0.8)
	_build_window_peek_marker()

	# North Ghost-Jade Gate at _portal_pos = Vector3(0.0, 0.2, -7.2)
	_build_north_ghost_gate()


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


func _build_lantern_post(pos: Vector3, glow_color: Color) -> Node3D:
	var root := Node3D.new()
	root.position = pos

	var wood_mat := StandardMaterial3D.new()
	var wtex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_wood_beam.png")
	if wtex != null:
		wood_mat.albedo_texture = wtex
	wood_mat.albedo_color = Color(0.32, 0.24, 0.20)
	wood_mat.roughness = 0.98
	wood_mat.metallic = 0.0
	wood_mat.metallic_specular = 0.02
	wood_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	var lan_mat := StandardMaterial3D.new()
	var ltex := HD2DSceneHelpers.load_pixel_texture("res://assets/textures/hd2d/px_lantern_glow.png")
	if ltex != null:
		lan_mat.albedo_texture = ltex
	lan_mat.albedo_color = glow_color
	lan_mat.emission_enabled = true
	lan_mat.emission = glow_color
	lan_mat.emission_energy_multiplier = 2.15
	lan_mat.roughness = 0.96
	lan_mat.metallic = 0.0
	lan_mat.metallic_specular = 0.0
	lan_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

	var pole := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.14, 2.35, 0.14)
	pole.mesh = pm
	pole.material_override = wood_mat
	pole.position = Vector3(0.0, 1.175, 0.0)
	root.add_child(pole)

	var arm := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(0.52, 0.10, 0.12)
	arm.mesh = am
	arm.material_override = wood_mat
	arm.position = Vector3(0.20, 2.24, 0.0)
	root.add_child(arm)

	var globe := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.32, 0.42, 0.32)
	globe.mesh = gm
	globe.material_override = lan_mat
	globe.position = Vector3(0.38, 1.94, 0.0)
	root.add_child(globe)

	root.add_child(HD2DSceneHelpers.make_warm_lantern_light(Vector3(0.38, 1.90, 0.0), glow_color.lerp(Color(1.0, 0.72, 0.36), 0.35), 2.35, 7.2))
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
	lbl.position = Vector3(0.0, 2.78, 0.0)
	return lbl


func _build_npcs_and_party() -> void:
	# 1. Watchman Zhao by the stone bridge
	_npc_zhao = HD2DAnimatedActor.create_from_frames("res://assets/sprites/animated/watchman_zhao_frames.tres", HERO_PIXEL_SIZE)
	_npc_zhao.name = "WatchmanZhao"
	_npc_zhao.position = WATCHMAN_POS
	_npc_zhao.add_child(_make_nameplate_3d("更夫赵伯", Color(0.86, 0.92, 0.98)))
	add_child(_npc_zhao)

	# 2. Apothecary Zhou by the lantern porch
	_npc_zhou = HD2DAnimatedActor.create_from_frames("res://assets/sprites/animated/apothecary_zhou_frames.tres", HERO_PIXEL_SIZE)
	_npc_zhou.name = "ApothecaryZhou"
	_npc_zhou.position = APOTHECARY_POS
	_npc_zhou.add_child(_make_nameplate_3d("济世堂周掌柜", Color(1.0, 0.84, 0.46)))
	add_child(_npc_zhou)

	# 3. 4 Animated Ming-Qing Heroes in wide uncluttered heroic courtyard line (zero parapet clipping!)
	var sil_shader := ResourceLoader.load("res://shaders/occluded_silhouette.gdshader") as Shader
	var start_positions := [
		Vector3(1.55, 0.0, 3.05),
		Vector3(-0.05, 0.0, 3.55),
		Vector3(-1.65, 0.0, 3.85),
		Vector3(-3.25, 0.0, 4.05),
	]
	for i in range(HERO_IDS.size()):
		var hid := HERO_IDS[i]
		var holder := Node3D.new()
		holder.name = "Hero_%s" % hid
		holder.position = start_positions[i]
		add_child(holder)

		var actor := HD2DAnimatedActor.create_from_frames(
			"res://assets/sprites/animated/%s_frames.tres" % hid,
			HERO_PIXEL_SIZE
		)
		actor.name = "Sprite"
		holder.add_child(actor)

		# Golden occluded silhouette overlay (uses hero static portrait/sprite for exact 0..1 UV edge rim)
		var sil_mat: ShaderMaterial = null
		var sil_quad: MeshInstance3D = null
		if sil_shader != null:
			var sp_tex := HD2DSceneHelpers.load_pixel_texture("res://assets/sprites/party/hero_%s.png" % hid)
			if sp_tex != null:
				sil_mat = ShaderMaterial.new()
				sil_mat.shader = sil_shader
				sil_mat.set_shader_parameter("sprite_tex", sp_tex)
				sil_mat.set_shader_parameter("rim_color", Color(0.98, 0.76, 0.30, 0.78))
				sil_mat.set_shader_parameter("rim_strength", 0.0)
				sil_quad = MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(1.75, 2.35)
				sil_quad.mesh = qm
				sil_quad.material_override = sil_mat
				sil_quad.position = Vector3(0.0, 1.18, 0.0)
				sil_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				holder.add_child(sil_quad)

		_heroes.append({
			"id": hid,
			"holder": holder,
			"actor": actor,
			"sil_mat": sil_mat,
			"sil_quad": sil_quad,
			"rim_strength": 0.0,
		})

	# Initialize breadcrumb trail along the uncluttered horizontal courtyard line
	_trail_points.clear()
	for k in range(36):
		_trail_points.append(Vector3(1.55 - float(k) * 0.16, 0.0, 3.05 + float(k) * 0.032))


func _setup_camera() -> void:
	_camera_rig = HD2DCameraRig.new()
	_camera_rig.name = "MarketCameraRig"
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
	_zone_panel.offset_right = 400
	_zone_panel.offset_bottom = 82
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
	_prompt_panel.offset_left = -280
	_prompt_panel.offset_right = 280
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
	_zone_title_lbl.text = _t("◆ 太原暮市 · 王生书斋外院", "◆ Taiyuan Dusk Market · Wang's Courtyard")
	_zone_sub_lbl.text = _t("雨夜灯火 · 往北可赴荒郊破庙古道", "Rainy Lantern Dusk · North Gate leads to Desolate Temple Road")
	_controls_lbl.text = _t(
		"WASD 移动   ·   E 交互/窥窗/药铺   ·   Tab 队伍   ·   F3 赴破庙古道   ·   F2 直入书斋决战",
		"WASD Move   ·   E Interact/Peek/Shop   ·   Tab Party   ·   F3 Temple Road   ·   F2 Boss Battle"
	)
	_refresh_quest_banner()
	_update_interact_prompt()


func _refresh_quest_banner() -> void:
	if not is_instance_valid(_dialogue_ui) or not _hud_visible:
		return
	var step_txt := _t("◆ 主线：探访太原暮市，轻舐书斋窗纸窥探真相", "◆ Quest: Investigate Taiyuan Market and peek through the study window")
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "quest_step" in gs:
		var q := RPGData.get_quest_banner_text(str(gs.get("quest_step")), str(gs.get("locale")), bool(gs.get("boss_defeated")))
		if not q.is_empty():
			step_txt = q
	_dialogue_ui.update_quest_banner(step_txt, _get_gold())


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_timer = 2.8


func _on_shop_rest_requested(cost: int) -> void:
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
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
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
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
	# Bridge wooden/timber deck & study porch
	if absf(pos.x + 3.0) < 2.2 and absf(pos.z - 0.8) < 1.55:
		return "wood"
	if pos.x > 2.2 and pos.x < 7.4 and pos.z > -5.5 and pos.z < -0.3:
		return "wood"
	# Canal embankment splash
	if absf(pos.x + 3.0) < 2.8:
		return "water"
	# Outer grass flanks
	if absf(pos.x) > 7.4:
		return "grass"
	return "stone"


func _clamp_walkable_position(candidate: Vector3, prev_pos: Vector3) -> Vector3:
	var p := Vector3(clampf(candidate.x, -7.8, 7.6), 0.0, clampf(candidate.z, -7.4, 6.8))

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

	# Keep slight separation around NPCs
	for npc_pos in [WATCHMAN_POS, APOTHECARY_POS]:
		var diff := Vector2(p.x - npc_pos.x, p.z - npc_pos.z)
		var dist := diff.length()
		if dist < 0.85 and dist > 0.001:
			var push := diff.normalized() * 0.85
			p.x = npc_pos.x + push.x
			p.z = npc_pos.z + push.y

	# Slight bridge arch lift
	if absf(p.x + 3.0) < 2.1 and on_bridge_z:
		var u := 1.0 - clampf(absf(p.x + 3.0) / 2.1, 0.0, 1.0)
		p.y = 0.28 * sin(u * PI * 0.5)
	elif p.x > 2.2 and p.x < 7.2 and p.z > -4.6 and p.z < -1.2:
		p.y = 0.22
	else:
		p.y = 0.0

	return p


func _is_hero_occluded(world_pos: Vector3) -> bool:
	# Behind Study Pavilion front/side walls or behind Watchtower
	if world_pos.x > 1.8 and world_pos.x < 7.6 and world_pos.z < -1.5 and world_pos.z > -5.8 and not _roof_dissolved:
		return true
	if world_pos.x < -3.8 and world_pos.z < -2.4:
		return true
	return false


func _update_interact_prompt() -> void:
	if _heroes.is_empty():
		return
	var leader_pos: Vector3 = (_heroes[0]["holder"] as Node3D).position
	var best_id := ""
	var best_dist := 999.0

	var checks := [
		["window_peek", WINDOW_PEEK_POS, 2.05],
		["watchman_zhao", WATCHMAN_POS, 2.15],
		["apothecary_zhou", APOTHECARY_POS, 2.25],
		["north_gate", _portal_pos, 2.30],
	]
	for chk in checks:
		var cid: String = chk[0]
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
		"window_peek":
			_prompt_lbl.text = _t("[E] 轻舐窗纸 · 窥探书斋", "[E] Wet Paper Lattice · Peek Into Study")
		"watchman_zhao":
			_prompt_lbl.text = _t("[E] 询问更夫赵伯", "[E] Speak with Watchman Zhao")
		"apothecary_zhou":
			_prompt_lbl.text = _t("[E] 济世堂周掌柜 · 歇息(30文)与药铺", "[E] Apothecary Zhou · Rest (30) & Shop")
		"north_gate":
			_prompt_lbl.text = _t("[E] 踏上荒郊破庙古道", "[E] Enter Desolate Temple Road")


func _trigger_interaction() -> void:
	if _active_interactable.is_empty():
		return
	match _active_interactable:
		"window_peek":
			_update_roof_dissolve(true)
			var gs_w: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
			if gs_w != null and "quest_step" in gs_w and str(gs_w.get("quest_step")) in ["investigate_market", "peek_study_window"]:
				gs_w.set("quest_step", "clear_desolate_road")
				_refresh_quest_banner()
			if AudioSynth != null:
				AudioSynth.play_ui_tick()
			window_peek_triggered.emit()
		"watchman_zhao":
			var gs_z: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
			if gs_z != null and "quest_step" in gs_z and str(gs_z.get("quest_step")) == "investigate_market":
				gs_z.set("quest_step", "peek_study_window")
				_refresh_quest_banner()
			var zhao := RPGData.get_npc("watchman_zhao")
			_dialogue_ui.open_dialogue(
				str(zhao.get("name_zh", "更夫 · 老赵")),
				str(zhao.get("name_en", "Night Watchman Zhao")),
				zhao.get("lines_zh", ["三更雨紧，书斋窗纸透出的红光邪门得很，千万带着道长与夫人去窗外瞧个明白！"]),
				zhao.get("lines_en", ["Heavy rain at the third watch... The candle glow behind your study lattice looks unnatural. Take the Daoist and your wife when you look inside!"]),
				false,
				"watchman_zhao"
			)
		"apothecary_zhou":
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
	var pose_positions := [
		Vector3(1.55, 0.0, 3.05),
		Vector3(-0.05, 0.0, 3.55),
		Vector3(-1.65, 0.0, 3.85),
		Vector3(-3.25, 0.0, 4.05),
	]
	for i in range(mini(_heroes.size(), pose_positions.size())):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		holder.position = pose_positions[i]
		actor.flip_h = false
		actor.play_state("idle")
	_trail_points.clear()
	for k in range(36):
		_trail_points.append(Vector3(1.55 - float(k) * 0.16, 0.0, 3.05 + float(k) * 0.032))
	_update_roof_dissolve(false)
	if is_instance_valid(_camera_rig):
		_camera_rig.snap_to_target()
	_update_interact_prompt()


func setup_window_peek_pose() -> void:
	var pose_positions := [
		Vector3(2.10, 0.0, 1.35),
		Vector3(0.45, 0.0, 2.85),
		Vector3(-1.10, 0.0, 3.25),
		Vector3(-2.65, 0.0, 3.55),
	]
	for i in range(mini(_heroes.size(), pose_positions.size())):
		var holder: Node3D = _heroes[i]["holder"]
		var actor: HD2DAnimatedActor = _heroes[i]["actor"]
		holder.position = pose_positions[i]
		actor.flip_h = false
		actor.play_state("idle")
	_set_roof_dissolve_alpha(1.0)
	_roof_dissolved = true
	if is_instance_valid(_camera_rig):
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

	# Animate beacons
	if is_instance_valid(_window_beacon):
		_window_beacon.position.y = 1.35 + sin(_elapsed * 3.2) * 0.12
		_window_beacon.rotation_degrees.y = fmod(_elapsed * 48.0, 360.0)
	if is_instance_valid(_portal_beacon):
		_portal_beacon.position.y = 2.75 + sin(_elapsed * 2.4) * 0.08

	var modal_open := is_instance_valid(_dialogue_ui) and _dialogue_ui.is_modal_open()
	var can_move := _hud_visible and not modal_open and (get_tree() == null or not get_tree().paused)

	if _heroes.is_empty():
		return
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
		if absf(move_vec.x) > 0.08:
			leader_actor.flip_h = move_vec.x < 0.0
		leader_actor.play_state("walk")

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
		leader_actor.play_state("idle")

	# Update 3 companion heroes along trail with 1.55m follow stagger
	for idx in range(1, _heroes.size()):
		var target_dist := FOLLOW_STAGGER_M * float(idx)
		var desired_pos := _sample_trail_at_distance(target_dist)
		var h_holder: Node3D = _heroes[idx]["holder"]
		var h_actor: HD2DAnimatedActor = _heroes[idx]["actor"]
		var prev_h := h_holder.position
		h_holder.position = prev_h.lerp(desired_pos, 1.0 - exp(-9.5 * delta))
		var h_vel := h_holder.position - prev_h
		var h_spd := Vector2(h_vel.x, h_vel.z).length() / maxf(delta, 0.001)
		if h_spd > 0.45:
			h_actor.play_state("walk")
			if absf(h_vel.x) > 0.003:
				h_actor.flip_h = h_vel.x < 0.0
		else:
			h_actor.play_state("idle")

	# Behind-wall golden silhouette rim update for all 4 heroes
	for h in _heroes:
		var holder: Node3D = h["holder"]
		var sil_mat: ShaderMaterial = h["sil_mat"]
		var sil_quad: MeshInstance3D = h["sil_quad"]
		if sil_mat != null:
			var target_rim := 0.86 if _is_hero_occluded(holder.position) else 0.0
			var cur_rim: float = lerpf(float(h["rim_strength"]), target_rim, 1.0 - exp(-10.0 * delta))
			h["rim_strength"] = cur_rim
			sil_mat.set_shader_parameter("rim_strength", cur_rim)
			if is_instance_valid(sil_quad):
				sil_quad.visible = cur_rim > 0.02
				var h_actor: HD2DAnimatedActor = h["actor"]
				sil_quad.scale.x = -1.0 if h_actor.flip_h else 1.0

	# Smooth 0.45s detachable Roof dissolve when Wang Sheng nears or enters the Study Pavilion
	var lp := leader_holder.position
	var near_study := (lp.x > 1.8 and lp.x < 7.8 and lp.z > -6.0 and lp.z < -0.3)
	_update_roof_dissolve(near_study)

	# Face NPCs subtly toward Wang Sheng
	if is_instance_valid(_npc_zhao):
		_npc_zhao.flip_h = lp.x < WATCHMAN_POS.x
	if is_instance_valid(_npc_zhou):
		_npc_zhou.flip_h = lp.x < APOTHECARY_POS.x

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
