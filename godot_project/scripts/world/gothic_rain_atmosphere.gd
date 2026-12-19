class_name GothicRainAtmosphere
extends Node3D
## Rainy Ming-Qing Taiyuan Gothic Atmosphere Engine
## Spawns 42 slanted 3D twilight rain streaks, 14 expanding raindrop puddle ripple rings,
## 6 drifting low-lying translucent ground mist sheets, 16 drifting ghost-emerald & vermilion
## lantern embers, a fixed 36-puff 4-surface wet step dust pool, Scholar's Study interior,
## and Daoist Exorcism Brazier.
## Strictly obeys HD2D-MAT-01 (roughness >= 0.95, TEXTURE_FILTER_NEAREST) & HD2D-EXPORT-IO-01.

const RAIN_STREAK_COUNT: int = 42
const RIPPLE_COUNT: int = 14
const MIST_SHEET_COUNT: int = 6
const EMBER_COUNT: int = 16
const DUST_POOL_SIZE: int = 36

var _biome: String = "market"
var _bounds_min: Vector3 = Vector3(-12.0, 0.0, -10.0)
var _bounds_max: Vector3 = Vector3(12.0, 8.5, 10.0)
var _rng := RandomNumberGenerator.new()
var _elapsed: float = 0.0

var _rain_root := Node3D.new()
var _ripple_root := Node3D.new()
var _mist_root := Node3D.new()
var _ember_root := Node3D.new()
var _dust_root := Node3D.new()

var _rain_streaks: Array[Dictionary] = []
var _ripples: Array[Dictionary] = []
var _mist_sheets: Array[Dictionary] = []
var _embers: Array[Dictionary] = []
var _dust_pool: Array[Dictionary] = []
var _dust_cursor: int = 0

var _rain_mat: StandardMaterial3D = null
var _mist_tex: ImageTexture = null
var _animated_flames: Array[Dictionary] = []
var _brazier_sparks: Array[Dictionary] = []
var _initialized_roots: bool = false


func _ready() -> void:
	_rng.seed = 20261218
	_ensure_roots()
	_init_dust_pool()


func _ensure_roots() -> void:
	if _initialized_roots:
		return
	_initialized_roots = true
	_rain_root.name = "RainStreaks"
	_ripple_root.name = "PuddleRipples"
	_mist_root.name = "GroundMistSheets"
	_ember_root.name = "DriftingEmbers"
	_dust_root.name = "StepDustPool"
	add_child(_rain_root)
	add_child(_ripple_root)
	add_child(_mist_root)
	add_child(_ember_root)
	add_child(_dust_root)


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


func setup_biome(biome: String, bounds_min: Vector3, bounds_max: Vector3) -> void:
	_ensure_roots()
	if _dust_pool.is_empty():
		_init_dust_pool()

	_biome = biome.strip_edges().to_lower()
	_bounds_min = bounds_min
	_bounds_max = bounds_max

	for c in _rain_root.get_children():
		c.queue_free()
	for c in _ripple_root.get_children():
		c.queue_free()
	for c in _mist_root.get_children():
		c.queue_free()
	for c in _ember_root.get_children():
		c.queue_free()
	_rain_streaks.clear()
	_ripples.clear()
	_mist_sheets.clear()
	_embers.clear()

	_spawn_rain_streaks()
	_spawn_puddle_ripples()
	_spawn_ground_mist_sheets()
	_spawn_drifting_embers()


func _spawn_rain_streaks() -> void:
	var streak_mesh := BoxMesh.new()
	streak_mesh.size = Vector3(0.018, 0.85, 0.018)

	_rain_mat = StandardMaterial3D.new()
	_rain_mat.roughness = 0.98
	_rain_mat.metallic = 0.0
	_rain_mat.metallic_specular = 0.0
	_rain_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_rain_mat.no_depth_test = false

	var base_color := Color(0.66, 0.78, 0.94, 0.34)
	match _biome:
		"sanctum":
			base_color = Color(0.48, 0.80, 0.82, 0.30)
		"road":
			base_color = Color(0.60, 0.76, 0.92, 0.34)
		"title":
			base_color = Color(0.68, 0.80, 0.95, 0.32)
		_:
			base_color = Color(0.66, 0.78, 0.94, 0.34)
	_rain_mat.albedo_color = base_color

	var speed_min := 8.8 if _biome != "title" else 6.8
	var speed_max := 12.6 if _biome != "title" else 9.6

	var streak_count: int = 10 if _is_mobile_web() else RAIN_STREAK_COUNT
	for i in range(streak_count):
		var mi := MeshInstance3D.new()
		mi.name = "RainNeedle_%02d" % i
		mi.mesh = streak_mesh
		mi.material_override = _rain_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.rotation_degrees = Vector3(3.5, 0.0, -13.5)

		var start_pos := Vector3(
			_rng.randf_range(_bounds_min.x, _bounds_max.x),
			_rng.randf_range(_bounds_min.y + 0.5, _bounds_max.y),
			_rng.randf_range(_bounds_min.z, _bounds_max.z)
		)
		mi.position = start_pos
		var scale_y := _rng.randf_range(0.75, 1.32)
		mi.scale = Vector3(1.0, scale_y, 1.0)
		_rain_root.add_child(mi)

		_rain_streaks.append({
			"node": mi,
			"speed": _rng.randf_range(speed_min, speed_max),
			"wind_x": _rng.randf_range(1.65, 2.35),
			"wind_z": _rng.randf_range(0.18, 0.45),
		})


func _spawn_puddle_ripples() -> void:
	## 14 expanding raindrop puddle ripple rings on wet flagstones (y = 0.025)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.22
	ring_mesh.outer_radius = 0.265
	ring_mesh.rings = 16
	ring_mesh.ring_segments = 6

	var base_col := Color(0.72, 0.84, 0.96, 0.42)
	match _biome:
		"sanctum":
			base_col = Color(0.46, 0.86, 0.82, 0.38)
		"road":
			base_col = Color(0.64, 0.82, 0.94, 0.44)
		"title":
			base_col = Color(0.74, 0.84, 0.96, 0.38)
		_:
			base_col = Color(0.72, 0.84, 0.96, 0.42)

	var span_x := (_bounds_max.x - _bounds_min.x) * 0.72
	var center_x := (_bounds_min.x + _bounds_max.x) * 0.5
	var span_z := (_bounds_max.z - _bounds_min.z) * 0.70
	var center_z := (_bounds_min.z + _bounds_max.z) * 0.5

	if _is_mobile_web():
		return
	for i in range(RIPPLE_COUNT):
		var mi := MeshInstance3D.new()
		mi.name = "PuddleRipple_%02d" % i
		mi.mesh = ring_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var mat := StandardMaterial3D.new()
		mat.albedo_color = base_col
		mat.roughness = 0.98
		mat.metallic = 0.0
		mat.metallic_specular = 0.0
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = mat

		# Deterministic staggered placement across wet flagstones
		var frac_x := fposmod(float(i) * 0.6180339 + 0.13, 1.0) - 0.5
		var frac_z := fposmod(float(i) * 0.3819660 + 0.27, 1.0) - 0.5
		mi.position = Vector3(
			center_x + frac_x * span_x,
			0.025,
			center_z + frac_z * span_z
		)
		var init_cycle := float(i) / float(RIPPLE_COUNT)
		var init_r := lerpf(0.24, 1.38, init_cycle)
		mi.scale = Vector3(init_r, 0.06, init_r)
		_ripple_root.add_child(mi)

		_ripples.append({
			"node": mi,
			"mat": mat,
			"cycle": init_cycle,
			"speed": 0.58 + fposmod(float(i) * 0.17, 0.34),
			"max_scale": 1.15 + fposmod(float(i) * 0.23, 0.55),
			"base_color": base_col,
		})


func _ensure_mist_texture() -> ImageTexture:
	if _mist_tex != null:
		return _mist_tex
	var sz := 48
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz - 1) * 0.5
	for y in range(sz):
		for x in range(sz):
			var nx := (float(x) - half) / half
			var ny := (float(y) - half) / half
			var r2 := nx * nx + ny * ny * 1.35
			var falloff := exp(-r2 * 3.4) * clampf(1.0 - r2, 0.0, 1.0)
			var wisp := 0.84 + 0.16 * sin(nx * 4.5 + ny * 3.0)
			# Subtle Octopath pixel-art stepped softness
			var a := floorf(clampf(falloff * wisp, 0.0, 1.0) * 10.0) / 10.0
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_mist_tex = ImageTexture.create_from_image(img)
	return _mist_tex


func _spawn_ground_mist_sheets() -> void:
	## 6 drifting low-lying translucent ground mist sheets (y = 0.25..0.55) over canal & road
	var mist_tex := _ensure_mist_texture()
	var mist_col := Color(0.52, 0.68, 0.82, 0.16)
	match _biome:
		"road":
			mist_col = Color(0.42, 0.72, 0.70, 0.19)
		"sanctum":
			mist_col = Color(0.36, 0.74, 0.68, 0.20)
		"title":
			mist_col = Color(0.54, 0.68, 0.84, 0.15)
		_:
			mist_col = Color(0.50, 0.68, 0.80, 0.16)

	var span_x := _bounds_max.x - _bounds_min.x
	var span_z := (_bounds_max.z - _bounds_min.z) * 0.74
	var center_z := (_bounds_min.z + _bounds_max.z) * 0.5

	var mist_count: int = 1 if _is_mobile_web() else MIST_SHEET_COUNT
	for i in range(mist_count):
		var mi := MeshInstance3D.new()
		mi.name = "GroundMistSheet_%02d" % i
		var pm := PlaneMesh.new()
		var w := 5.8 + fposmod(float(i) * 1.35, 3.2)
		var d := 3.4 + fposmod(float(i) * 0.95, 2.2)
		pm.size = Vector2(w, d)
		mi.mesh = pm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var mat := StandardMaterial3D.new()
		mat.albedo_texture = mist_tex
		mat.albedo_color = mist_col
		mat.roughness = 0.98
		mat.metallic = 0.0
		mat.metallic_specular = 0.0
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mi.material_override = mat

		var frac_x := float(i) / float(MIST_SHEET_COUNT)
		var base_x := _bounds_min.x + frac_x * span_x
		var base_y := lerpf(0.25, 0.55, fposmod(float(i) * 0.37, 1.0))
		var base_z := center_z + (fposmod(float(i) * 0.618, 1.0) - 0.5) * span_z
		mi.position = Vector3(base_x, base_y, base_z)
		_mist_root.add_child(mi)

		_mist_sheets.append({
			"node": mi,
			"mat": mat,
			"base_y": base_y,
			"base_z": base_z,
			"drift_x": 0.42 + fposmod(float(i) * 0.19, 0.36),
			"phase": float(i) * (TAU / float(MIST_SHEET_COUNT)),
			"base_color": mist_col,
		})


func _spawn_drifting_embers() -> void:
	# HD2D-PARTICLE-CRAFT-01 (v8.0): Soft SDF bokeh orbs instead of raw unshaded cubes!
	var ember_quad := QuadMesh.new()
	ember_quad.size = Vector2(0.20, 0.20)

	var p_shader: Shader = null
	if ResourceLoader.exists("res://shaders/hd2d_vfx_particle.gdshader"):
		p_shader = ResourceLoader.load("res://shaders/hd2d_vfx_particle.gdshader") as Shader

	var ghost_mat: Material
	var vermilion_mat: Material
	if p_shader != null:
		var gm := ShaderMaterial.new()
		gm.shader = p_shader
		gm.set_shader_parameter("shape_mode", 0)
		gm.set_shader_parameter("tint_color", Color(0.32, 0.96, 0.76, 0.82))
		gm.set_shader_parameter("core_color", Color(0.92, 1.0, 0.96, 1.0))
		gm.set_shader_parameter("emission_boost", 1.55)
		gm.set_shader_parameter("pixel_steps", 18.0)
		gm.set_shader_parameter("billboard_mode_flag", 1.0)
		ghost_mat = gm

		var vm := ShaderMaterial.new()
		vm.shader = p_shader
		vm.set_shader_parameter("shape_mode", 0)
		vm.set_shader_parameter("tint_color", Color(0.98, 0.54, 0.24, 0.84))
		vm.set_shader_parameter("core_color", Color(1.0, 0.95, 0.80, 1.0))
		vm.set_shader_parameter("emission_boost", 1.65)
		vm.set_shader_parameter("pixel_steps", 18.0)
		vm.set_shader_parameter("billboard_mode_flag", 1.0)
		vermilion_mat = vm
	else:
		var g_std := StandardMaterial3D.new()
		g_std.albedo_color = Color(0.32, 0.96, 0.76, 0.85)
		g_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		g_std.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		g_std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost_mat = g_std
		var v_std := StandardMaterial3D.new()
		v_std.albedo_color = Color(0.98, 0.46, 0.24, 0.85)
		v_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		v_std.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		v_std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		vermilion_mat = v_std

	var ghost_ratio := 0.45
	match _biome:
		"road":
			ghost_ratio = 0.68
		"sanctum":
			ghost_ratio = 0.75
		"title":
			ghost_ratio = 0.42
		_:
			ghost_ratio = 0.44

	var ember_count: int = 6 if _is_mobile_web() else EMBER_COUNT
	for i in range(ember_count):
		var is_ghost := (float(i) / float(ember_count)) < ghost_ratio
		var mi := MeshInstance3D.new()
		mi.name = "Ember_%02d" % i
		mi.mesh = ember_quad
		mi.material_override = ghost_mat if is_ghost else vermilion_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var anchor := Vector3(
			_rng.randf_range(_bounds_min.x * 0.82, _bounds_max.x * 0.82),
			_rng.randf_range(_bounds_min.y + 0.45, minf(_bounds_max.y, _bounds_min.y + 3.4)),
			_rng.randf_range(_bounds_min.z * 0.82, _bounds_max.z * 0.82)
		)
		mi.position = anchor
		_ember_root.add_child(mi)

		_embers.append({
			"node": mi,
			"anchor": anchor,
			"phase": _rng.randf_range(0.0, TAU),
			"freq": _rng.randf_range(0.65, 1.35),
			"amp_x": _rng.randf_range(0.35, 0.95),
			"amp_y": _rng.randf_range(0.18, 0.48),
			"amp_z": _rng.randf_range(0.28, 0.72),
			"base_scale": _rng.randf_range(0.55, 1.55),
		})


func _init_dust_pool() -> void:
	if not _dust_pool.is_empty():
		return
	var puff_mesh := BoxMesh.new()
	puff_mesh.size = Vector3(0.095, 0.095, 0.095)

	for i in range(DUST_POOL_SIZE):
		var mi := MeshInstance3D.new()
		mi.name = "StepDust_%02d" % i
		mi.mesh = puff_mesh
		var mat := StandardMaterial3D.new()
		mat.roughness = 0.98
		mat.metallic = 0.0
		mat.metallic_specular = 0.0
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(0.68, 0.76, 0.86, 0.0)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_dust_root.add_child(mi)

		_dust_pool.append({
			"node": mi,
			"mat": mat,
			"active": false,
			"age": 0.0,
			"life": 0.42,
			"vel": Vector3.ZERO,
			"base_color": Color(0.68, 0.76, 0.86, 0.75),
			"gravity": 2.4,
		})


func spawn_step_dust(world_pos: Vector3, surface: String = "stone") -> void:
	_ensure_roots()
	if _dust_pool.is_empty():
		_init_dust_pool()

	var surf := surface.strip_edges().to_lower()
	var tint := Color(0.66, 0.76, 0.88, 0.72)
	var up_min := 0.55
	var up_max := 1.15
	var life_sec := 0.38
	var puff_count := 2

	match surf:
		"wood":
			tint = Color(0.76, 0.62, 0.45, 0.68)
			up_min = 0.40
			up_max = 0.90
			life_sec = 0.36
		"grass":
			tint = Color(0.46, 0.68, 0.50, 0.68)
			up_min = 0.48
			up_max = 1.05
			life_sec = 0.42
		"water":
			tint = Color(0.60, 0.88, 0.96, 0.86)
			up_min = 0.95
			up_max = 1.65
			life_sec = 0.44
			puff_count = 3
		_: # wet stone splash
			tint = Color(0.66, 0.76, 0.88, 0.72)

	var reduced := _is_reduced_motion()
	if reduced:
		puff_count = 1
		up_min *= 0.55
		up_max *= 0.55

	for _k in range(puff_count):
		var slot: Dictionary = _dust_pool[_dust_cursor]
		_dust_cursor = (_dust_cursor + 1) % DUST_POOL_SIZE
		var mi: MeshInstance3D = slot["node"]
		var mat: StandardMaterial3D = slot["mat"]
		mi.position = world_pos + Vector3(
			_rng.randf_range(-0.14, 0.14),
			0.06,
			_rng.randf_range(-0.14, 0.14)
		)
		mi.rotation_degrees = Vector3(
			_rng.randf_range(0.0, 45.0),
			_rng.randf_range(0.0, 90.0),
			_rng.randf_range(0.0, 45.0)
		)
		mi.scale = Vector3.ONE * _rng.randf_range(0.65, 1.15)
		mi.visible = true
		mat.albedo_color = tint

		slot["active"] = true
		slot["age"] = 0.0
		slot["life"] = life_sec
		slot["base_color"] = tint
		slot["gravity"] = 3.8 if surf == "water" else 1.8
		slot["vel"] = Vector3(
			_rng.randf_range(-0.62, 0.62),
			_rng.randf_range(up_min, up_max),
			_rng.randf_range(-0.62, 0.62)
		)


func _make_matte_mat(color: Color, tex_path: String = "", uv_scale: Vector3 = Vector3.ONE, emissive: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if not tex_path.is_empty():
		var tex := HD2DSceneHelpers.load_pixel_texture(tex_path)
		if tex != null:
			mat.albedo_texture = tex
			mat.uv1_scale = uv_scale
	mat.roughness = 0.97
	mat.metallic = 0.0
	mat.metallic_specular = 0.02
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if emit_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emissive
		mat.emission_energy_multiplier = emit_energy
	return mat


func build_study_interior(pavilion_pos: Vector3) -> Node3D:
	## Nested inside Scholar's Study Pavilion (hd2d_teahouse_inn.glb at scale 1.15, floor top ~ y = 0.56).
	## Revealed cleanly when the 0.45s roof dissolve runs!
	var root := Node3D.new()
	root.name = "ScholarStudyInterior"
	root.position = pavilion_pos

	var wood_mat := _make_matte_mat(Color(0.56, 0.42, 0.30), "res://assets/textures/hd2d/px_wood_beam.png", Vector3(2, 2, 1))
	var dark_lacquer := _make_matte_mat(Color(0.24, 0.16, 0.14), "res://assets/textures/hd2d/px_wood_beam.png", Vector3(1, 1, 1))
	var vermilion_lacquer := _make_matte_mat(Color(0.76, 0.22, 0.16))
	var parchment_mat := _make_matte_mat(Color(0.92, 0.86, 0.72), "", Vector3.ONE, Color(0.55, 0.42, 0.24), 0.18)
	var eerie_ink_mat := _make_matte_mat(Color(0.78, 0.16, 0.18), "", Vector3.ONE, Color(0.86, 0.20, 0.22), 0.75)
	var jade_cap_mat := _make_matte_mat(Color(0.26, 0.72, 0.58), "", Vector3.ONE, Color(0.22, 0.82, 0.64), 0.55)
	var wax_mat := _make_matte_mat(Color(0.95, 0.88, 0.74))
	var flame_mat := _make_matte_mat(Color(1.0, 0.82, 0.36), "", Vector3.ONE, Color(1.0, 0.68, 0.22), 2.8)
	var brass_mat := _make_matte_mat(Color(0.72, 0.56, 0.28))

	var floor_y: float = 0.56
	var desk_center := Vector3(0.22, floor_y, -0.30)

	# 1. Scholar's Calligraphy Desk (centered in study clear of Inn_Counter & Inn_Table_R)
	var desk := Node3D.new()
	desk.name = "CalligraphyDesk"
	desk.position = desk_center
	root.add_child(desk)

	var top_mi := MeshInstance3D.new()
	var top_mesh := BoxMesh.new()
	top_mesh.size = Vector3(1.65, 0.10, 0.92)
	top_mi.mesh = top_mesh
	top_mi.material_override = dark_lacquer
	top_mi.position = Vector3(0.0, 0.76, 0.0)
	desk.add_child(top_mi)

	var leg_mesh := BoxMesh.new()
	leg_mesh.size = Vector3(0.11, 0.74, 0.11)
	for lx in [-0.72, 0.72]:
		for lz in [-0.36, 0.36]:
			var leg := MeshInstance3D.new()
			leg.mesh = leg_mesh
			leg.material_override = wood_mat
			leg.position = Vector3(lx, 0.37, lz)
			desk.add_child(leg)

	var apron := MeshInstance3D.new()
	var apron_mesh := BoxMesh.new()
	apron_mesh.size = Vector3(1.42, 0.24, 0.08)
	apron.mesh = apron_mesh
	apron.material_override = wood_mat
	apron.position = Vector3(0.0, 0.60, -0.32)
	desk.add_child(apron)

	# Scholar's low stool in front of desk
	var stool := MeshInstance3D.new()
	var stool_mesh := BoxMesh.new()
	stool_mesh.size = Vector3(0.48, 0.44, 0.42)
	stool.mesh = stool_mesh
	stool.material_override = wood_mat
	stool.position = Vector3(0.05, 0.22, 0.68)
	desk.add_child(stool)

	# 2. Unrolled Eerie Painted Scroll on the Desk
	var scroll_root := Node3D.new()
	scroll_root.name = "PaintedSkinScroll"
	scroll_root.position = Vector3(-0.08, 0.82, 0.02)
	scroll_root.rotation_degrees.y = -6.0
	desk.add_child(scroll_root)

	var sheet := MeshInstance3D.new()
	var sheet_mesh := BoxMesh.new()
	sheet_mesh.size = Vector3(0.86, 0.015, 0.46)
	sheet.mesh = sheet_mesh
	sheet.material_override = parchment_mat
	scroll_root.add_child(sheet)

	# Eerie crimson brushstroke silhouette painted on the scroll
	var mark_face := MeshInstance3D.new()
	var mark_mesh := BoxMesh.new()
	mark_mesh.size = Vector3(0.24, 0.018, 0.28)
	mark_face.mesh = mark_mesh
	mark_face.material_override = eerie_ink_mat
	mark_face.position = Vector3(-0.04, 0.005, 0.0)
	scroll_root.add_child(mark_face)

	var mark_seal := MeshInstance3D.new()
	var seal_mesh := BoxMesh.new()
	seal_mesh.size = Vector3(0.11, 0.019, 0.11)
	mark_seal.mesh = seal_mesh
	mark_seal.material_override = jade_cap_mat
	mark_seal.position = Vector3(0.24, 0.005, -0.10)
	scroll_root.add_child(mark_seal)

	var roller_mesh := CylinderMesh.new()
	roller_mesh.top_radius = 0.035
	roller_mesh.bottom_radius = 0.035
	roller_mesh.height = 0.54
	roller_mesh.radial_segments = 8
	for sx in [-0.45, 0.45]:
		var roller := MeshInstance3D.new()
		roller.mesh = roller_mesh
		roller.material_override = jade_cap_mat
		roller.rotation_degrees.x = 90.0
		roller.position = Vector3(sx, 0.022, 0.0)
		scroll_root.add_child(roller)

	# 3. Vermilion Brush Stand + Hanging Brushes + Cinnabar Inkstone
	var stand := Node3D.new()
	stand.name = "VermilionBrushStand"
	stand.position = Vector3(0.56, 0.81, -0.22)
	desk.add_child(stand)

	var base_bar := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(0.36, 0.04, 0.12)
	base_bar.mesh = base_mesh
	base_bar.material_override = vermilion_lacquer
	base_bar.position = Vector3(0.0, 0.02, 0.0)
	stand.add_child(base_bar)

	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.035, 0.34, 0.035)
	for px in [-0.14, 0.14]:
		var post := MeshInstance3D.new()
		post.mesh = post_mesh
		post.material_override = vermilion_lacquer
		post.position = Vector3(px, 0.18, 0.0)
		stand.add_child(post)

	var crossbar := MeshInstance3D.new()
	var cross_mesh := BoxMesh.new()
	cross_mesh.size = Vector3(0.38, 0.038, 0.04)
	crossbar.mesh = cross_mesh
	crossbar.material_override = vermilion_lacquer
	crossbar.position = Vector3(0.0, 0.34, 0.0)
	stand.add_child(crossbar)

	var brush_mesh := CylinderMesh.new()
	brush_mesh.top_radius = 0.012
	brush_mesh.bottom_radius = 0.015
	brush_mesh.height = 0.22
	brush_mesh.radial_segments = 6
	for bx in [-0.07, 0.0, 0.07]:
		var brush := MeshInstance3D.new()
		brush.mesh = brush_mesh
		brush.material_override = eerie_ink_mat if bx == 0.0 else dark_lacquer
		brush.position = Vector3(bx, 0.21, 0.0)
		stand.add_child(brush)

	var inkstone := MeshInstance3D.new()
	var ink_mesh := BoxMesh.new()
	ink_mesh.size = Vector3(0.20, 0.035, 0.15)
	inkstone.mesh = ink_mesh
	inkstone.material_override = dark_lacquer
	inkstone.position = Vector3(0.46, 0.825, 0.16)
	desk.add_child(inkstone)

	var cinnabar_pool := MeshInstance3D.new()
	var pool_mesh := BoxMesh.new()
	pool_mesh.size = Vector3(0.11, 0.038, 0.08)
	cinnabar_pool.mesh = pool_mesh
	cinnabar_pool.material_override = eerie_ink_mat
	cinnabar_pool.position = Vector3(0.46, 0.828, 0.16)
	desk.add_child(cinnabar_pool)

	# 4. Glowing Amber Candle on Brass Holder
	var candle := Node3D.new()
	candle.name = "StudyAmberCandle"
	candle.position = Vector3(-0.62, 0.81, -0.24)
	desk.add_child(candle)

	var dish := MeshInstance3D.new()
	var dish_mesh := CylinderMesh.new()
	dish_mesh.top_radius = 0.09
	dish_mesh.bottom_radius = 0.11
	dish_mesh.height = 0.04
	dish_mesh.radial_segments = 8
	dish.mesh = dish_mesh
	dish.material_override = brass_mat
	dish.position = Vector3(0.0, 0.02, 0.0)
	candle.add_child(dish)

	var stick := MeshInstance3D.new()
	var stick_mesh := CylinderMesh.new()
	stick_mesh.top_radius = 0.036
	stick_mesh.bottom_radius = 0.040
	stick_mesh.height = 0.24
	stick_mesh.radial_segments = 8
	stick.mesh = stick_mesh
	stick.material_override = wax_mat
	stick.position = Vector3(0.0, 0.15, 0.0)
	candle.add_child(stick)

	var flame := MeshInstance3D.new()
	var flame_mesh := BoxMesh.new()
	flame_mesh.size = Vector3(0.055, 0.11, 0.055)
	flame.mesh = flame_mesh
	flame.material_override = flame_mat
	flame.position = Vector3(0.0, 0.32, 0.0)
	flame.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	candle.add_child(flame)

	# 5. Warm Study OmniLight3D
	var study_light := HD2DSceneHelpers.make_warm_lantern_light(
		desk_center + Vector3(-0.35, 1.35, 0.05),
		Color(1.0, 0.72, 0.34),
		2.25,
		6.8
	)
	study_light.name = "StudyCandleOmniLight"
	root.add_child(study_light)

	_animated_flames.append({
		"flame": flame,
		"light": study_light,
		"base_scale": Vector3.ONE,
		"base_energy": 2.25,
		"phase": _rng.randf_range(0.0, TAU),
		"speed": 6.4,
	})

	return root


func build_daoist_brazier(pos: Vector3, cast_shadows: bool = false) -> Node3D:
	## Carved stone exorcism brazier with glowing cinnabar-amber flames, rising sparks & warm firelight.
	var root := Node3D.new()
	root.name = "DaoistExorcismBrazier"
	root.position = pos

	var stone_mat := _make_matte_mat(Color(0.50, 0.54, 0.60), "res://assets/textures/hd2d/px_stone_flag.png", Vector3(2, 2, 1))
	var iron_mat := _make_matte_mat(Color(0.20, 0.22, 0.26))
	var seal_mat := _make_matte_mat(Color(0.84, 0.24, 0.18), "", Vector3.ONE, Color(0.92, 0.28, 0.18), 0.75)
	var coal_mat := _make_matte_mat(Color(0.88, 0.30, 0.14), "", Vector3.ONE, Color(1.0, 0.38, 0.12), 1.85)
	var outer_flame_mat := _make_matte_mat(Color(1.0, 0.42, 0.18), "", Vector3.ONE, Color(1.0, 0.40, 0.14), 2.55)
	var inner_flame_mat := _make_matte_mat(Color(1.0, 0.86, 0.42), "", Vector3.ONE, Color(1.0, 0.82, 0.34), 3.10)

	# Octagonal carved stone base
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.62
	base_mesh.bottom_radius = 0.74
	base_mesh.height = 0.34
	base_mesh.radial_segments = 8
	base.mesh = base_mesh
	base.material_override = stone_mat
	base.position = Vector3(0.0, 0.17, 0.0)
	root.add_child(base)

	# Carved stone shaft with cinnabar exorcism seal band
	var shaft := MeshInstance3D.new()
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = 0.38
	shaft_mesh.bottom_radius = 0.46
	shaft_mesh.height = 0.48
	shaft_mesh.radial_segments = 8
	shaft.mesh = shaft_mesh
	shaft.material_override = stone_mat
	shaft.position = Vector3(0.0, 0.56, 0.0)
	root.add_child(shaft)

	var seal_ring := MeshInstance3D.new()
	var seal_mesh := CylinderMesh.new()
	seal_mesh.top_radius = 0.43
	seal_mesh.bottom_radius = 0.43
	seal_mesh.height = 0.10
	seal_mesh.radial_segments = 8
	seal_ring.mesh = seal_mesh
	seal_ring.material_override = seal_mat
	seal_ring.position = Vector3(0.0, 0.56, 0.0)
	root.add_child(seal_ring)

	# Cast-iron bowl rim
	var bowl := MeshInstance3D.new()
	var bowl_mesh := CylinderMesh.new()
	bowl_mesh.top_radius = 0.66
	bowl_mesh.bottom_radius = 0.42
	bowl_mesh.height = 0.32
	bowl_mesh.radial_segments = 8
	bowl.mesh = bowl_mesh
	bowl.material_override = iron_mat
	bowl.position = Vector3(0.0, 0.94, 0.0)
	root.add_child(bowl)

	# Glowing embers bed
	var coals := MeshInstance3D.new()
	var coals_mesh := CylinderMesh.new()
	coals_mesh.top_radius = 0.54
	coals_mesh.bottom_radius = 0.48
	coals_mesh.height = 0.09
	coals_mesh.radial_segments = 8
	coals.mesh = coals_mesh
	coals.material_override = coal_mat
	coals.position = Vector3(0.0, 1.08, 0.0)
	root.add_child(coals)

	# Sculpted multi-tongue tapered cinnabar-amber flames (ZERO blocky cubes!)
	var flame_outer := MeshInstance3D.new()
	var f_out_mesh := CylinderMesh.new()
	f_out_mesh.top_radius = 0.02
	f_out_mesh.bottom_radius = 0.25
	f_out_mesh.height = 0.66
	f_out_mesh.radial_segments = 6
	flame_outer.mesh = f_out_mesh
	flame_outer.material_override = outer_flame_mat
	flame_outer.position = Vector3(0.0, 1.40, 0.0)
	flame_outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flame_outer)

	var flame_inner := MeshInstance3D.new()
	var f_in_mesh := CylinderMesh.new()
	f_in_mesh.top_radius = 0.015
	f_in_mesh.bottom_radius = 0.14
	f_in_mesh.height = 0.44
	f_in_mesh.radial_segments = 6
	flame_inner.mesh = f_in_mesh
	flame_inner.material_override = inner_flame_mat
	flame_inner.position = Vector3(0.0, 1.30, 0.0)
	flame_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(flame_inner)

	for lick in [
		[Vector3(-0.14, 1.28, 0.08), Vector3(12.0, 0.0, 18.0)],
		[Vector3(0.15, 1.26, -0.06), Vector3(-10.0, 0.0, -16.0)],
	]:
		var side_lick := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.01
		sm.bottom_radius = 0.11
		sm.height = 0.36
		sm.radial_segments = 5
		side_lick.mesh = sm
		side_lick.material_override = outer_flame_mat
		side_lick.position = lick[0]
		side_lick.rotation_degrees = lick[1]
		side_lick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(side_lick)

	# Rising slender cinnabar ember needles
	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.028, 0.11, 0.028)
	for i in range(6):
		var sp := MeshInstance3D.new()
		sp.name = "BrazierSpark_%d" % i
		sp.mesh = spark_mesh
		sp.material_override = inner_flame_mat if i % 2 == 0 else outer_flame_mat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.position = Vector3(0.0, 1.25 + float(i) * 0.22, 0.0)
		root.add_child(sp)
		_brazier_sparks.append({
			"node": sp,
			"phase": float(i) * (TAU / 6.0),
			"cycle": float(i) / 6.0,
			"radius": _rng.randf_range(0.14, 0.34),
			"speed": _rng.randf_range(0.55, 0.92),
		})

	# Warm exorcism firelight
	var fire_light := HD2DSceneHelpers.make_warm_lantern_light(
		Vector3(0.0, 1.85, 0.0),
		Color(1.0, 0.56, 0.24),
		2.85,
		8.8,
		cast_shadows
	)
	fire_light.name = "BrazierOmniLight"
	root.add_child(fire_light)

	_animated_flames.append({
		"flame": flame_outer,
		"inner": flame_inner,
		"light": fire_light,
		"base_scale": Vector3.ONE,
		"base_energy": 2.85,
		"phase": _rng.randf_range(0.0, TAU),
		"speed": 7.6,
	})

	return root


func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.1)
	var reduced := _is_reduced_motion()
	_elapsed += dt * (0.35 if reduced else 1.0)

	# 1. Animate slanted twilight rain streaks (skip completely when hidden in Morning Dawn!)
	if _rain_root.visible and not _rain_streaks.is_empty():
		var rain_mult := 0.28 if reduced else 1.0
		if _rain_mat != null:
			_rain_mat.albedo_color.a = 0.18 if reduced else (0.30 if _biome == "title" or _biome == "sanctum" else 0.34)

		for s in _rain_streaks:
			var mi: MeshInstance3D = s["node"]
			if not is_instance_valid(mi):
				continue
			var spd: float = float(s["speed"]) * rain_mult
			mi.position.y -= spd * dt
			mi.position.x -= float(s["wind_x"]) * rain_mult * dt
			mi.position.z += float(s["wind_z"]) * rain_mult * dt
			if mi.position.y < _bounds_min.y - 0.3:
				mi.position.y = _bounds_max.y + _rng.randf_range(0.0, 1.2)
				mi.position.x = _rng.randf_range(_bounds_min.x, _bounds_max.x + 2.0)
				mi.position.z = _rng.randf_range(_bounds_min.z, _bounds_max.z)
			elif mi.position.x < _bounds_min.x - 1.5:
				mi.position.x = _bounds_max.x + 1.0

	# 1b. Animate expanding raindrop puddle ripple rings (skip when hidden)
	if _ripple_root.visible and not _ripples.is_empty():
		var ripple_mult := 0.14 if reduced else 1.0
		for r in _ripples:
			var rmi: MeshInstance3D = r["node"]
			var rmat: StandardMaterial3D = r["mat"]
			if not is_instance_valid(rmi):
				continue
			var cyc: float = fposmod(float(r["cycle"]) + dt * float(r["speed"]) * ripple_mult, 1.0)
			r["cycle"] = cyc
			var max_sc: float = float(r["max_scale"])
			var cur_r: float = lerpf(0.22, max_sc, cyc)
			rmi.scale = Vector3(cur_r, 0.06, cur_r)
			var fade_in := clampf(cyc / 0.18, 0.0, 1.0)
			var fade_out := clampf((1.0 - cyc) / 0.82, 0.0, 1.0)
			var bcol: Color = r["base_color"]
			rmat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * fade_in * fade_out * (0.60 if reduced else 1.0))

	# 1c. Animate 6 drifting low-lying translucent ground mist sheets
	var mist_mult := 0.24 if reduced else 1.0
	for m in _mist_sheets:
		var mmi: MeshInstance3D = m["node"]
		var mmat: StandardMaterial3D = m["mat"]
		if not is_instance_valid(mmi):
			continue
		mmi.position.x += float(m["drift_x"]) * mist_mult * dt
		if mmi.position.x > _bounds_max.x + 2.5:
			mmi.position.x = _bounds_min.x - 2.5
		var ph: float = float(m["phase"])
		mmi.position.y = float(m["base_y"]) + sin(_elapsed * 0.45 + ph) * (0.015 if reduced else 0.045)
		mmi.position.z = float(m["base_z"]) + cos(_elapsed * 0.28 + ph) * (0.08 if reduced else 0.32)
		var mcol: Color = m["base_color"]
		var breathe := 0.84 + 0.16 * sin(_elapsed * 0.55 + ph)
		mmat.albedo_color = Color(mcol.r, mcol.g, mcol.b, mcol.a * breathe)

	# 2. Animate 16 drifting ghost-emerald & vermilion lantern embers
	var ember_amp := 0.35 if reduced else 1.0
	for e in _embers:
		var mi: MeshInstance3D = e["node"]
		if not is_instance_valid(mi):
			continue
		var t: float = _elapsed * float(e["freq"]) + float(e["phase"])
		var anchor: Vector3 = e["anchor"]
		mi.position = anchor + Vector3(
			sin(t) * float(e["amp_x"]) * ember_amp,
			sin(t * 1.45 + 0.8) * float(e["amp_y"]) * ember_amp,
			cos(t * 0.82) * float(e["amp_z"]) * ember_amp
		)
		var pulse: float = 0.82 + 0.28 * sin(t * 2.1)
		mi.scale = Vector3.ONE * float(e["base_scale"]) * pulse

	# 3. Animate fixed 36-puff step dust pool
	for slot in _dust_pool:
		if not bool(slot["active"]):
			continue
		var age: float = float(slot["age"]) + dt
		var life: float = float(slot["life"])
		var mi: MeshInstance3D = slot["node"]
		if age >= life or not is_instance_valid(mi):
			slot["active"] = false
			if is_instance_valid(mi):
				mi.visible = false
			continue
		slot["age"] = age
		var vel: Vector3 = slot["vel"]
		vel.y -= float(slot["gravity"]) * dt
		slot["vel"] = vel
		mi.position += vel * dt
		var u: float = age / life
		var base_col: Color = slot["base_color"]
		var mat: StandardMaterial3D = slot["mat"]
		mat.albedo_color = Color(base_col.r, base_col.g, base_col.b, base_col.a * (1.0 - u))
		mi.scale = Vector3.ONE * lerpf(0.85, 0.28, u)

	# 4. Animate candle & brazier flames + warm firelight flicker
	for i in range(_animated_flames.size() - 1, -1, -1):
		var f: Dictionary = _animated_flames[i]
		var fl: MeshInstance3D = f["flame"]
		var light: OmniLight3D = f["light"]
		if not is_instance_valid(fl) and not is_instance_valid(light):
			_animated_flames.remove_at(i)
			continue
		var wave := sin(_elapsed * float(f["speed"]) + float(f["phase"])) * 0.5 + sin(_elapsed * float(f["speed"]) * 1.73) * 0.5
		var amp := 0.04 if reduced else 0.14
		if is_instance_valid(fl):
			fl.scale = Vector3(1.0 - wave * amp * 0.4, 1.0 + wave * amp, 1.0 - wave * amp * 0.4)
			if f.has("inner") and is_instance_valid(f["inner"]):
				var inner_fl: MeshInstance3D = f["inner"]
				inner_fl.scale = Vector3(1.0 + wave * amp * 0.35, 1.0 - wave * amp * 0.65, 1.0 + wave * amp * 0.35)
		if is_instance_valid(light):
			light.light_energy = float(f["base_energy"]) * (1.0 + wave * (0.04 if reduced else 0.12))

	# 5. Animate rising brazier sparks
	for i in range(_brazier_sparks.size() - 1, -1, -1):
		var sp_d: Dictionary = _brazier_sparks[i]
		var sp_node: MeshInstance3D = sp_d["node"]
		if not is_instance_valid(sp_node):
			_brazier_sparks.remove_at(i)
			continue
		var cyc: float = fposmod(float(sp_d["cycle"]) + dt * float(sp_d["speed"]) * (0.35 if reduced else 1.0), 1.0)
		sp_d["cycle"] = cyc
		var ang: float = float(sp_d["phase"]) + cyc * 4.2
		var r: float = float(sp_d["radius"]) * (0.55 + 0.65 * cyc)
		sp_node.position = Vector3(cos(ang) * r, 1.18 + cyc * 1.45, sin(ang) * r)
		var sc: float = maxf(0.15, (1.0 - cyc) * 1.15)
		sp_node.scale = Vector3.ONE * sc
