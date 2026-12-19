class_name BattleVFXLayer
extends Node3D
## 3D Combat VFX & World-Space Floating Damage Numbers Layer for Painted Skin: Taiyuan Nocturne
## 100% Shader-Driven Octopath HD-2D Craft:
## - Calligraphic sweeping blade crescents (vfx_slash_arc.gdshader) with full UVs
## - Expanding radial shockwave & Daoist Bagua seal rings (vfx_impact_ring.gdshader)
## - Crisp 4-point starburst impact crosses & sleek velocity-aligned needle streaks (ZERO chunky cubes)
## - Spinning Daoist cinnabar paper talismans, 3D jagged branching celestial lightning bolts,
##   spectral Yaksha claw crescents, ascending jade-gold heal halos, and annular Break diamond shards.
## All spawned nodes & lights are lifetime-tracked and auto-freed with zero memory leaks.

const SLASH_ARC_SHADER_PATH := "res://shaders/vfx_slash_arc.gdshader"
const IMPACT_RING_SHADER_PATH := "res://shaders/vfx_impact_ring.gdshader"

const _STYLE_CONFIGS: Dictionary = {
	"normal": {
		"color": Color(0.98, 0.95, 0.86, 1.0),
		"outline": Color(0.06, 0.08, 0.13, 1.0),
		"font_size": 52,
		"peak_scale": 1.24,
		"rise_speed": 2.15,
		"life": 0.92,
		"shimmer": false,
	},
	"weak": {
		"color": Color(1.0, 0.80, 0.24, 1.0),
		"outline": Color(0.18, 0.08, 0.02, 1.0),
		"font_size": 60,
		"peak_scale": 1.36,
		"rise_speed": 2.50,
		"life": 1.08,
		"shimmer": false,
	},
	"break": {
		"color": Color(0.76, 1.0, 0.68, 1.0),
		"outline": Color(0.12, 0.09, 0.02, 1.0),
		"font_size": 68,
		"peak_scale": 1.48,
		"rise_speed": 2.75,
		"life": 1.28,
		"shimmer": true,
	},
	"heal": {
		"color": Color(0.36, 0.96, 0.74, 1.0),
		"outline": Color(0.04, 0.16, 0.12, 1.0),
		"font_size": 54,
		"peak_scale": 1.26,
		"rise_speed": 1.95,
		"life": 1.05,
		"shimmer": false,
	},
	"enemy_hit": {
		"color": Color(1.0, 0.36, 0.34, 1.0),
		"outline": Color(0.18, 0.03, 0.05, 1.0),
		"font_size": 56,
		"peak_scale": 1.30,
		"rise_speed": 2.25,
		"life": 0.96,
		"shimmer": false,
	},
}

var _rng := RandomNumberGenerator.new()
var _numbers: Array[Dictionary] = []
var _fx_items: Array[Dictionary] = []
var _flash_lights: Array[Dictionary] = []

var _slash_shader: Shader = null
var _ring_shader: Shader = null
var _needle_mesh: BoxMesh = null
var _talisman_mesh: BoxMesh = null
var _diamond_shard_mesh: ArrayMesh = null
var _particle_kit: HD2DParticleVFXKit = null


func _ready() -> void:
	_rng.randomize()
	_ensure_cached_resources()


func _ensure_cached_resources() -> void:
	if _particle_kit == null:
		_particle_kit = HD2DParticleVFXKit.new()
		_particle_kit.name = "HD2DParticleVFXKit"
		add_child(_particle_kit)
	if _slash_shader == null and ResourceLoader.exists(SLASH_ARC_SHADER_PATH):
		_slash_shader = ResourceLoader.load(SLASH_ARC_SHADER_PATH) as Shader
	if _ring_shader == null and ResourceLoader.exists(IMPACT_RING_SHADER_PATH):
		_ring_shader = ResourceLoader.load(IMPACT_RING_SHADER_PATH) as Shader
	if _needle_mesh == null:
		_needle_mesh = BoxMesh.new()
		_needle_mesh.size = Vector3(0.035, 0.035, 0.44)
	if _talisman_mesh == null:
		_talisman_mesh = BoxMesh.new()
		_talisman_mesh.size = Vector3(0.18, 0.44, 0.018)
	if _diamond_shard_mesh == null:
		_diamond_shard_mesh = _make_diamond_shard_mesh(0.055, 0.025, 0.24)


func clear_all() -> void:
	for entry in _numbers:
		var lbl: Node = entry.get("node", null)
		if is_instance_valid(lbl):
			lbl.queue_free()
	_numbers.clear()

	for entry in _fx_items:
		var nd: Node = entry.get("node", null)
		if is_instance_valid(nd):
			nd.queue_free()
	_fx_items.clear()

	for entry in _flash_lights:
		var lt: Node = entry.get("node", null)
		if is_instance_valid(lt):
			lt.queue_free()
	_flash_lights.clear()
	if _particle_kit != null:
		_particle_kit.clear_all()


func spawn_hurt_impact(
	world_pos: Vector3,
	hit_dir: Vector3 = Vector3(-1.0, 0.25, 0.15),
	style: String = "blade",
	intensity: float = 1.0
) -> void:
	_ensure_cached_resources()
	_particle_kit.spawn_hurt_impact(world_pos, hit_dir, style, intensity)


func spawn_damage_number(world_pos: Vector3, text: String, style: String = "normal") -> void:
	var cfg: Dictionary = _STYLE_CONFIGS.get(style.to_lower(), _STYLE_CONFIGS["normal"])
	var gs: Node = get_node_or_null("/root/GameState") if is_inside_tree() else null
	var reduced: bool = bool(gs.get("reduced_motion")) if gs != null else false

	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.shaded = false
	lbl.double_sided = true
	lbl.fixed_size = false
	lbl.pixel_size = 0.0072
	lbl.font_size = int(cfg["font_size"])
	lbl.outline_size = 11
	lbl.render_priority = 12
	lbl.outline_render_priority = 11
	lbl.modulate = cfg["color"]
	lbl.outline_modulate = cfg["outline"]

	var jitter := Vector3(
		_rng.randf_range(-0.20, 0.20),
		_rng.randf_range(0.04, 0.18),
		_rng.randf_range(-0.10, 0.10)
	)
	lbl.position = world_pos + jitter
	lbl.scale = Vector3.ONE * (0.76 if reduced else 0.26)
	add_child(lbl)

	var horiz_drift := Vector3(
		_rng.randf_range(-0.48, 0.48),
		0.0,
		_rng.randf_range(-0.20, 0.20)
	) * (0.35 if reduced else 1.0)

	_numbers.append({
		"node": lbl,
		"age": 0.0,
		"life": float(cfg["life"]),
		"vel": Vector3(horiz_drift.x, float(cfg["rise_speed"]) * (0.65 if reduced else 1.0), horiz_drift.z),
		"gravity": (1.6 if reduced else 4.0),
		"peak_scale": 1.08 if reduced else float(cfg["peak_scale"]),
		"base_color": cfg["color"],
		"outline_color": cfg["outline"],
		"shimmer": bool(cfg["shimmer"]),
	})


func spawn_skill_vfx(skill_type: String, caster_pos: Vector3, target_pos: Vector3, boost_level: int = 0) -> void:
	_ensure_cached_resources()
	var kind := skill_type.to_lower().strip_edges()
	var boost := clampi(boost_level, 0, 3)
	var hit_dir := (target_pos - caster_pos)
	hit_dir.y = 0.25
	if hit_dir.length_squared() < 0.01:
		hit_dir = Vector3(-1.0, 0.25, 0.15)
	var inten := 1.0 + float(boost) * 0.18
	match kind:
		"sword", "spear":
			_spawn_blade_vfx(kind == "spear", caster_pos, target_pos, boost)
			spawn_hurt_impact(target_pos, hit_dir, "blade", inten)
		"fire":
			_spawn_fire_vfx(target_pos, boost)
			spawn_hurt_impact(target_pos, hit_dir, "fire", inten)
		"frost":
			_spawn_frost_vfx(target_pos, boost)
			spawn_hurt_impact(target_pos, hit_dir, "thunder", inten)
		"light":
			_spawn_light_vfx(target_pos, boost)
			spawn_hurt_impact(target_pos, hit_dir, "thunder", inten)
		"heal":
			_spawn_heal_vfx(target_pos, boost)
			spawn_hurt_impact(target_pos, Vector3(0.0, 1.0, 0.1), "heal", 0.85)
		_:
			_spawn_arcane_vfx(caster_pos, target_pos, boost)
			spawn_hurt_impact(target_pos, hit_dir, "blade", inten)


func spawn_break_impact(origin: Vector3, is_yaksha_phase2: bool = false) -> void:
	_ensure_cached_resources()
	spawn_hurt_impact(origin, Vector3(-0.7, 0.45, 0.22), "break", 1.48)
	var center := Vector3(origin.x, maxf(1.65, origin.y), origin.z)
	var ground := Vector3(origin.x, 0.08, origin.z)

	var floor_ring_col := Color(0.24, 0.98, 0.72, 1.0) if is_yaksha_phase2 else Color(1.0, 0.78, 0.28, 1.0)
	var vert_ring_col := Color(1.0, 0.68, 0.24, 1.0) if is_yaksha_phase2 else Color(1.0, 0.44, 0.20, 1.0)
	var core_col := Color(1.0, 0.99, 0.90, 1.0)

	# 1. Orthogonal radial shockwaves: Courtyard floor (6.8m) + Camera-facing tilted vertical halo (5.4m)
	_spawn_shader_ring(ground, 6.8, floor_ring_col, core_col, 8.0, 0.11, 0.56, 0.0, Vector3.ZERO, 0.0, 0.6)
	_spawn_shader_ring(
		center + Vector3(0.0, 0.0, 0.28),
		5.4,
		vert_ring_col,
		core_col,
		8.0,
		0.10,
		0.48,
		0.0,
		Vector3(62.0, 0.0, 0.0),
		0.0,
		-0.9
	)

	# 2. Crisp 4-point starburst flash cross framing the Break impact
	_spawn_starburst_cross(center + Vector3(0.0, 0.08, 0.52), core_col, vert_ring_col, 3.8, 0.20, 0.24)

	# 3. 26 sleek thin velocity-aligned diamond-glass shield shards in a clean annular ring (r = 1.6..2.2m)
	#    Keeps the Boss's face & painted-skin mask 100% readable and dramatic!
	var shard_count := 26
	for i in range(shard_count):
		var sh := MeshInstance3D.new()
		sh.mesh = _diamond_shard_mesh
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var scol: Color
		if is_yaksha_phase2:
			if i % 3 == 0:
				scol = Color(0.36, 1.0, 0.78, 0.96)
			elif i % 3 == 1:
				scol = Color(1.0, 0.86, 0.42, 0.96)
			else:
				scol = Color(0.90, 0.99, 1.0, 0.96)
		else:
			if i % 3 == 0:
				scol = Color(1.0, 0.86, 0.40, 0.96)
			elif i % 3 == 1:
				scol = Color(1.0, 0.56, 0.26, 0.96)
			else:
				scol = Color(1.0, 0.97, 0.88, 0.96)

		var mat := _make_vfx_material(scol, 2.15, true, true)
		sh.material_override = mat

		var ang := (float(i) / float(shard_count)) * TAU + _rng.randf_range(-0.08, 0.08)
		var ring_r := _rng.randf_range(1.6, 2.2)
		# Annular halo tilted gently toward camera so center torso/face remains clear
		var local_x := cos(ang) * ring_r
		var local_y := sin(ang) * ring_r * 0.72
		var local_z := sin(ang) * 0.36 + _rng.randf_range(-0.18, 0.22)
		sh.position = center + Vector3(local_x, local_y, local_z)

		var radial := Vector3(local_x, local_y * 0.85, local_z).normalized()
		var spd := _rng.randf_range(5.2, 9.2)
		var vel := radial * spd + Vector3(0.0, _rng.randf_range(0.6, 2.4), 0.0)
		var sc := _rng.randf_range(0.85, 1.32)
		sh.scale = Vector3(sc, sc, sc)
		_orient_node_along_velocity(sh, vel)
		add_child(sh)

		_fx_items.append({
			"kind": "spark_needle",
			"node": sh,
			"mat": mat,
			"base_color": mat.albedo_color,
			"age": 0.0,
			"life": _rng.randf_range(0.58, 0.96),
			"vel": vel,
			"gravity": 9.5,
			"init_scale": sc,
			"stretch": 1.15,
		})

	_spawn_flash_light(center + Vector3(0.0, 0.3, 0.6), floor_ring_col.lerp(core_col, 0.45), 6.8, 12.0, 0.42)


func _make_vfx_material(color: Color, emission_mult: float = 2.0, unshaded: bool = true, additive: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.22
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if unshaded:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(
			color.r * emission_mult,
			color.g * emission_mult,
			color.b * emission_mult,
			color.a
		)
	else:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission_mult
	return mat


func _make_slash_shader_material(core_color: Color, edge_color: Color, alpha_mult: float = 1.2) -> ShaderMaterial:
	var smat := ShaderMaterial.new()
	smat.shader = _slash_shader
	smat.set_shader_parameter("core_color", core_color)
	smat.set_shader_parameter("edge_color", edge_color)
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("alpha_mult", alpha_mult)
	return smat


func _make_ring_shader_material(ring_color: Color, core_color: Color, rune_segments: float = 8.0, ring_thickness: float = 0.10) -> ShaderMaterial:
	var smat := ShaderMaterial.new()
	smat.shader = _ring_shader
	smat.set_shader_parameter("ring_color", ring_color)
	smat.set_shader_parameter("core_color", core_color)
	smat.set_shader_parameter("progress", 0.0)
	smat.set_shader_parameter("ring_thickness", ring_thickness)
	smat.set_shader_parameter("rune_segments", rune_segments)
	return smat


func _spawn_flash_light(pos: Vector3, color: Color, peak_energy: float, radius: float, life: float) -> void:
	var lt := OmniLight3D.new()
	lt.position = pos
	lt.light_color = color
	lt.light_energy = peak_energy
	lt.omni_range = radius
	lt.omni_attenuation = 1.4
	lt.shadow_enabled = false
	add_child(lt)
	_flash_lights.append({
		"node": lt,
		"age": 0.0,
		"life": life,
		"peak_energy": peak_energy,
	})


func _make_slash_ribbon_mesh(length: float, width: float, arc_depth: float, segments: int = 20) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_len := length * 0.5
	for i in range(segments):
		var u0 := float(i) / float(segments)
		var u1 := float(i + 1) / float(segments)
		var t0 := u0 * 2.0 - 1.0
		var t1 := u1 * 2.0 - 1.0

		var taper0 := sin(u0 * PI)
		var taper1 := sin(u1 * PI)
		var w0 := width * (0.45 + 0.55 * taper0)
		var w1 := width * (0.45 + 0.55 * taper1)

		var x0 := t0 * half_len
		var x1 := t1 * half_len
		# Bow forward toward +Z so crescent wraps cleanly in front of target silhouette
		var z0 := arc_depth * (1.0 - t0 * t0)
		var z1 := arc_depth * (1.0 - t1 * t1)

		var p00 := Vector3(x0, -w0 * 0.5, z0)
		var p01 := Vector3(x0, w0 * 0.5, z0)
		var p10 := Vector3(x1, -w1 * 0.5, z1)
		var p11 := Vector3(x1, w1 * 0.5, z1)

		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(p00)
		st.set_uv(Vector2(u1, 0.0))
		st.add_vertex(p10)
		st.set_uv(Vector2(u1, 1.0))
		st.add_vertex(p11)

		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(p00)
		st.set_uv(Vector2(u1, 1.0))
		st.add_vertex(p11)
		st.set_uv(Vector2(u0, 1.0))
		st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


func _make_diamond_shard_mesh(width: float, thickness: float, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	var ht := thickness * 0.5
	var hl := length * 0.5

	var tip_f := Vector3(0.0, 0.0, hl)
	var tip_b := Vector3(0.0, 0.0, -hl)
	var r := Vector3(hw, 0.0, 0.0)
	var l := Vector3(-hw, 0.0, 0.0)
	var u := Vector3(0.0, ht, 0.0)
	var d := Vector3(0.0, -ht, 0.0)

	var tris := [
		tip_f, r, u,
		tip_f, u, l,
		tip_f, l, d,
		tip_f, d, r,
		tip_b, u, r,
		tip_b, l, u,
		tip_b, d, l,
		tip_b, r, d,
	]
	for v in tris:
		st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _make_starburst_cross_mesh(ray_len: float, ray_thick: float) -> ArrayMesh:
	# 2 crossed slender tapered diamond quads forming a razor-sharp 4-point impact starburst
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hl := ray_len * 0.5
	var ht := ray_thick * 0.5

	# Horizontal tapered diamond blade
	var h_l := Vector3(-hl, 0.0, 0.0)
	var h_r := Vector3(hl, 0.0, 0.0)
	var h_u := Vector3(0.0, ht, 0.0)
	var h_d := Vector3(0.0, -ht, 0.0)

	st.add_vertex(h_l); st.add_vertex(h_d); st.add_vertex(h_u)
	st.add_vertex(h_r); st.add_vertex(h_u); st.add_vertex(h_d)

	# Vertical tapered diamond blade (slightly taller for heroic editorial proportion)
	var vl := hl * 1.12
	var v_t := Vector3(0.0, vl, 0.01)
	var v_b := Vector3(0.0, -vl, 0.01)
	var v_r := Vector3(ht, 0.0, 0.01)
	var v_l := Vector3(-ht, 0.0, 0.01)

	st.add_vertex(v_b); st.add_vertex(v_r); st.add_vertex(v_l)
	st.add_vertex(v_t); st.add_vertex(v_l); st.add_vertex(v_r)

	st.generate_normals()
	return st.commit()


func _spawn_starburst_cross(center: Vector3, core_color: Color, ray_color: Color, length: float = 2.6, thickness: float = 0.16, life: float = 0.18) -> void:
	var outer := MeshInstance3D.new()
	outer.mesh = _make_starburst_cross_mesh(length, thickness)
	outer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var omat := _make_vfx_material(ray_color, 2.2, true, true)
	outer.material_override = omat
	outer.position = center
	outer.rotation_degrees = Vector3(-28.0, 0.0, _rng.randf_range(-16.0, 16.0))
	outer.scale = Vector3.ONE * 0.35
	add_child(outer)
	_fx_items.append({
		"kind": "starburst",
		"node": outer,
		"mat": omat,
		"base_color": omat.albedo_color,
		"age": 0.0,
		"life": life,
		"peak_scale": 1.18,
		"spin_z": 1.4,
	})

	var inner := MeshInstance3D.new()
	inner.mesh = _make_starburst_cross_mesh(length * 0.68, thickness * 0.55)
	inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var imat := _make_vfx_material(core_color, 2.8, true, true)
	inner.material_override = imat
	inner.position = center + Vector3(0.0, 0.0, 0.04)
	inner.rotation_degrees = outer.rotation_degrees + Vector3(0.0, 0.0, 45.0)
	inner.scale = Vector3.ONE * 0.30
	add_child(inner)
	_fx_items.append({
		"kind": "starburst",
		"node": inner,
		"mat": imat,
		"base_color": imat.albedo_color,
		"age": 0.0,
		"life": life * 0.88,
		"peak_scale": 1.05,
		"spin_z": -1.8,
	})


func _spawn_shader_ring(
	pos: Vector3,
	size: float,
	ring_color: Color,
	core_color: Color,
	rune_segments: float,
	thickness: float,
	life: float,
	delay: float = 0.0,
	rot_deg: Vector3 = Vector3.ZERO,
	rise_speed: float = 0.0,
	spin_speed: float = 0.7
) -> void:
	if _ring_shader == null:
		return
	var ring := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	ring.mesh = pm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var smat := _make_ring_shader_material(ring_color, core_color, rune_segments, thickness)
	ring.material_override = smat
	ring.position = pos
	ring.rotation_degrees = rot_deg
	add_child(ring)

	_fx_items.append({
		"kind": "shader_ring",
		"node": ring,
		"smat": smat,
		"age": -delay,
		"life": life,
		"rise_speed": rise_speed,
		"spin_speed": spin_speed,
	})


func _orient_node_along_velocity(nd: Node3D, vel: Vector3) -> void:
	if vel.length_squared() < 0.0001:
		return
	var fwd := vel.normalized()
	var up_ref := Vector3.UP if absf(fwd.y) < 0.97 else Vector3.RIGHT
	var right := up_ref.cross(fwd).normalized()
	var up := fwd.cross(right).normalized()
	var cur_scale := nd.scale
	nd.basis = Basis(right, up, fwd).scaled(cur_scale)


func _spawn_spark_needles(
	origin: Vector3,
	count: int,
	colors: Array[Color],
	base_dir: Vector3,
	min_speed: float,
	max_speed: float,
	gravity: float,
	life_min: float,
	life_max: float,
	up_bias: float = 0.55,
	scale_mult: float = 1.0
) -> void:
	for i in range(count):
		var sp := MeshInstance3D.new()
		sp.mesh = _needle_mesh
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var scol: Color = colors[i % colors.size()]
		var smat := _make_vfx_material(scol, 2.35, true, true)
		sp.material_override = smat
		sp.position = origin + Vector3(
			_rng.randf_range(-0.32, 0.32),
			_rng.randf_range(-0.28, 0.36),
			_rng.randf_range(-0.22, 0.34)
		)

		var spread := Vector3(
			_rng.randf_range(-1.0, 1.0),
			_rng.randf_range(-0.15 + up_bias, 1.1 + up_bias),
			_rng.randf_range(-0.85, 0.85)
		).normalized()
		var out_dir := (base_dir * 0.55 + spread * 0.95).normalized()
		var spd := _rng.randf_range(min_speed, max_speed)
		var vel := out_dir * spd
		var init_sc := _rng.randf_range(0.75, 1.28) * scale_mult
		sp.scale = Vector3(init_sc, init_sc, init_sc)
		_orient_node_along_velocity(sp, vel)
		add_child(sp)

		_fx_items.append({
			"kind": "spark_needle",
			"node": sp,
			"mat": smat,
			"base_color": smat.albedo_color,
			"age": 0.0,
			"life": _rng.randf_range(life_min, life_max),
			"vel": vel,
			"gravity": gravity,
			"init_scale": init_sc,
			"stretch": 1.25,
		})


func _spawn_blade_vfx(is_spear: bool, caster_pos: Vector3, target_pos: Vector3, boost_level: int) -> void:
	var center := Vector3(target_pos.x, maxf(1.55, target_pos.y), target_pos.z)
	var ground := Vector3(target_pos.x, 0.08, target_pos.z)
	var strike_dir := target_pos - caster_pos
	strike_dir.y = 0.0
	strike_dir = strike_dir.normalized() if strike_dir.length_squared() > 0.001 else Vector3(-1.0, 0.0, 0.0)

	var core_col := Color(1.0, 0.99, 0.90, 1.0)
	var edge_col := Color(0.55, 0.88, 1.0, 1.0) if is_spear else Color(1.0, 0.62, 0.16, 1.0)

	# 1. Calligraphic sweeping blade crescents using vfx_slash_arc.gdshader
	var slash_count := 1 + mini(boost_level, 2)
	var roll_angles: Array[float] = [28.0, -30.0, 8.0]
	var y_offsets: Array[float] = [0.10, -0.18, 0.34]
	for s in range(slash_count):
		var ribbon := MeshInstance3D.new()
		var len_val := (4.1 if is_spear else 3.8) + float(boost_level) * 0.34
		var wid_val := 0.56 if is_spear else 0.84
		var depth_val := 0.55 if is_spear else 1.15
		ribbon.mesh = _make_slash_ribbon_mesh(len_val, wid_val, depth_val, 22)
		ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var smat := _make_slash_shader_material(core_col, edge_col, 1.28)
		ribbon.material_override = smat
		ribbon.position = center + Vector3(0.08, y_offsets[s % y_offsets.size()], 0.42 + float(s) * 0.08)
		var roll_deg: float = roll_angles[s % roll_angles.size()] * (0.55 if is_spear else 1.0)
		var yaw_deg: float = -12.0 if s % 2 == 0 else 14.0
		ribbon.rotation_degrees = Vector3(-18.0, yaw_deg, roll_deg)
		add_child(ribbon)

		_fx_items.append({
			"kind": "shader_slash",
			"node": ribbon,
			"smat": smat,
			"age": -float(s) * 0.032,
			"life": 0.34,
			"sweep_z": (0.55 if s % 2 == 0 else -0.55),
			"push_vel": strike_dir * (1.8 if is_spear else 0.65),
		})

	# 2. 4-point crisp starburst impact cross at impact center
	_spawn_starburst_cross(center + Vector3(0.05, 0.06, 0.58), core_col, edge_col, 2.8 + float(boost_level) * 0.25, 0.16, 0.20)

	# 3. Expanding ground shockwave ring (vfx_impact_ring.gdshader, rune_segments = 8.0, 0.42s)
	_spawn_shader_ring(ground, 4.6 + float(boost_level) * 0.45, edge_col, core_col, 8.0, 0.11, 0.42, 0.0, Vector3.ZERO, 0.0, 0.85)

	# 4. Sleek velocity-aligned luminous needle streaks (ZERO chunky spark cubes!)
	var spark_palette: Array[Color] = [Color(1.0, 0.98, 0.86, 1.0), Color(1.0, 0.72, 0.24, 1.0), Color(1.0, 0.48, 0.14, 1.0)]
	if is_spear:
		spark_palette = [Color(0.86, 0.96, 1.0, 1.0), Color(0.55, 0.88, 1.0, 1.0), Color(1.0, 0.99, 0.90, 1.0)]
	_spawn_spark_needles(
		center + Vector3(0.0, 0.0, 0.35),
		14 + boost_level * 4,
		spark_palette,
		strike_dir,
		5.4,
		10.2 + float(boost_level) * 0.9,
		12.0,
		0.36,
		0.64,
		0.45,
		1.0
	)

	var light_col := Color(0.72, 0.92, 1.0) if is_spear else Color(1.0, 0.78, 0.36)
	_spawn_flash_light(center + Vector3(0.0, 0.2, 0.5), light_col, 4.8 + float(boost_level) * 1.1, 8.5, 0.30)


func _spawn_fire_vfx(target_pos: Vector3, boost_level: int) -> void:
	var center := Vector3(target_pos.x, maxf(1.5, target_pos.y), target_pos.z)
	var ground := Vector3(target_pos.x, 0.08, target_pos.z)

	# 1. 8-14 spinning golden-vermilion Daoist Paper Talisman Cards (符箓) spiraling inward & upward!
	var card_count := clampi(8 + boost_level * 2, 8, 14)
	var card_palette: Array[Color] = [
		Color(1.0, 0.80, 0.28, 0.96), # Imperial saffron talisman paper
		Color(1.0, 0.42, 0.14, 0.96), # Cinnabar ink seal glow
		Color(1.0, 0.62, 0.18, 0.96), # Blazing amber-vermilion
	]
	for i in range(card_count):
		var card := MeshInstance3D.new()
		card.mesh = _talisman_mesh
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var col: Color = card_palette[i % card_palette.size()]
		var mat := _make_vfx_material(col, 1.95, true, false)
		card.material_override = mat

		var start_ang := (float(i) / float(card_count)) * TAU + _rng.randf_range(-0.14, 0.14)
		var start_rad := _rng.randf_range(1.65, 2.25) + float(boost_level) * 0.12
		var end_rad := _rng.randf_range(0.55, 0.95)
		var start_y := _rng.randf_range(0.22, 0.72)
		card.position = Vector3(target_pos.x + cos(start_ang) * start_rad, start_y, target_pos.z + sin(start_ang) * start_rad)
		card.rotation = Vector3(_rng.randf_range(-0.25, 0.25), -start_ang, _rng.randf_range(-0.22, 0.22))
		add_child(card)

		_fx_items.append({
			"kind": "talisman_card",
			"node": card,
			"mat": mat,
			"base_color": mat.albedo_color,
			"age": -float(i % 3) * 0.025,
			"life": _rng.randf_range(0.68, 0.98),
			"origin": Vector3(target_pos.x, 0.0, target_pos.z),
			"angle": start_ang,
			"ang_speed": _rng.randf_range(5.4, 7.6),
			"start_rad": start_rad,
			"end_rad": end_rad,
			"start_y": start_y,
			"rise_height": _rng.randf_range(2.4, 3.2) + float(boost_level) * 0.25,
			"spin_y": _rng.randf_range(8.5, 13.5),
		})

	# 2. Ground cinnabar exorcism seal ring (vfx_impact_ring.gdshader, rune_segments = 12.0)
	_spawn_shader_ring(
		ground,
		5.0 + float(boost_level) * 0.45,
		Color(1.0, 0.34, 0.14, 1.0),
		Color(1.0, 0.92, 0.56, 1.0),
		12.0,
		0.11,
		0.56,
		0.0,
		Vector3.ZERO,
		0.0,
		1.1
	)

	# 3. Sleek rising flame needles (ZERO chunky cubes!)
	var flame_palette: Array[Color] = [
		Color(1.0, 0.36, 0.10, 1.0),
		Color(1.0, 0.64, 0.16, 1.0),
		Color(1.0, 0.92, 0.42, 1.0),
	]
	_spawn_spark_needles(
		Vector3(target_pos.x, 0.65, target_pos.z),
		14 + boost_level * 4,
		flame_palette,
		Vector3(0.0, 1.0, 0.0),
		4.2,
		7.8 + float(boost_level) * 0.6,
		2.2,
		0.42,
		0.76,
		1.2,
		0.92
	)

	_spawn_starburst_cross(center + Vector3(0.0, 0.0, 0.42), Color(1.0, 0.96, 0.72), Color(1.0, 0.38, 0.14), 2.3, 0.15, 0.20)
	_spawn_flash_light(center + Vector3(0.0, 0.2, 0.4), Color(1.0, 0.46, 0.14), 5.6 + float(boost_level) * 1.2, 9.5, 0.54)


func _build_jagged_bolt_node(
	start_pt: Vector3,
	end_pt: Vector3,
	segments: int,
	jitter_radius: float,
	core_width: float,
	glow_width: float,
	core_col: Color,
	glow_col: Color,
	out_mats: Array,
	out_base_colors: Array,
	out_points: Array[Vector3]
) -> Node3D:
	var holder := Node3D.new()
	out_points.clear()
	for i in range(segments + 1):
		var t := float(i) / float(segments)
		var pt := start_pt.lerp(end_pt, t)
		if i > 0 and i < segments:
			var env := sin(t * PI)
			pt.x += _rng.randf_range(-jitter_radius, jitter_radius) * (0.55 + 0.45 * env)
			pt.z += _rng.randf_range(-jitter_radius * 0.55, jitter_radius * 0.55) * (0.55 + 0.45 * env)
		out_points.append(pt)

	var core_mat := _make_vfx_material(core_col, 2.85, true, true)
	var glow_mat := _make_vfx_material(glow_col, 1.95, true, true)
	out_mats.append(core_mat)
	out_base_colors.append(core_mat.albedo_color)
	out_mats.append(glow_mat)
	out_base_colors.append(glow_mat.albedo_color)

	for i in range(segments):
		var a := out_points[i]
		var b := out_points[i + 1]
		var delta := b - a
		var seg_len := delta.length()
		if seg_len < 0.01:
			continue
		var mid := (a + b) * 0.5

		# Inner blinding white-gold core segment
		var core_seg := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(core_width, core_width, seg_len + core_width * 0.65)
		core_seg.mesh = cm
		core_seg.material_override = core_mat
		core_seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		core_seg.position = mid
		_orient_node_along_velocity(core_seg, delta)
		holder.add_child(core_seg)

		# Outer electric cyan-gold glow sheath
		var glow_seg := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(glow_width, glow_width, seg_len + glow_width * 0.45)
		glow_seg.mesh = gm
		glow_seg.material_override = glow_mat
		glow_seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow_seg.position = mid
		_orient_node_along_velocity(glow_seg, delta)
		holder.add_child(glow_seg)

	return holder


func _spawn_light_vfx(target_pos: Vector3, boost_level: int) -> void:
	var center := Vector3(target_pos.x, maxf(1.65, target_pos.y), target_pos.z)
	var ground := Vector3(target_pos.x, 0.08, target_pos.z)

	# 1. True 3D jagged branching celestial lightning bolt (7-segment main core + 2 jagged side forks)
	var bolt_root := Node3D.new()
	var bolt_mats: Array = []
	var bolt_base_cols: Array = []
	var main_pts: Array[Vector3] = []

	var core_col := Color(1.0, 0.99, 0.90, 1.0)
	var glow_col := Color(0.62, 0.92, 1.0, 0.68)
	var gold_glow := Color(1.0, 0.86, 0.36, 0.72)

	var main_top := Vector3(target_pos.x + _rng.randf_range(-0.35, 0.35), 8.5, target_pos.z + 0.15)
	var main_bot := Vector3(target_pos.x, 0.12, target_pos.z + 0.22)
	var main_bolt := _build_jagged_bolt_node(
		main_top,
		main_bot,
		8,
		0.72,
		0.062 + float(boost_level) * 0.008,
		0.155 + float(boost_level) * 0.02,
		core_col,
		glow_col,
		bolt_mats,
		bolt_base_cols,
		main_pts
	)
	bolt_root.add_child(main_bolt)

	# 2 jagged branching side forks splitting off segments 2 and 4
	var fork_specs := [
		{"idx": 2, "offset": Vector3(-1.85, -3.4, 0.35)},
		{"idx": 4, "offset": Vector3(1.75, -2.8, 0.45)},
	]
	for fspec in fork_specs:
		var idx := clampi(int(fspec["idx"]), 1, maxi(1, main_pts.size() - 2))
		var f_start := main_pts[idx]
		var f_end := f_start + (fspec["offset"] as Vector3)
		f_end.y = maxf(0.25, f_end.y)
		var fork_pts: Array[Vector3] = []
		var fork_node := _build_jagged_bolt_node(
			f_start,
			f_end,
			5,
			0.42,
			0.038,
			0.095,
			core_col,
			gold_glow,
			bolt_mats,
			bolt_base_cols,
			fork_pts
		)
		bolt_root.add_child(fork_node)

	add_child(bolt_root)
	_fx_items.append({
		"kind": "lightning_bolt",
		"node": bolt_root,
		"mats": bolt_mats,
		"base_colors": bolt_base_cols,
		"age": 0.0,
		"life": 0.36,
	})

	# Crisp 4-point celestial starburst at impact point
	_spawn_starburst_cross(center + Vector3(0.0, 0.15, 0.45), core_col, gold_glow, 3.2 + float(boost_level) * 0.25, 0.18, 0.24)

	# 2. Two expanding golden Bagua seal rings on the ground (vfx_impact_ring.gdshader, rune_segments = 8.0)
	var bagua_gold := Color(1.0, 0.86, 0.36, 1.0)
	_spawn_shader_ring(ground, 5.8 + float(boost_level) * 0.45, bagua_gold, core_col, 8.0, 0.12, 0.56, 0.0, Vector3.ZERO, 0.0, 1.1)
	_spawn_shader_ring(ground + Vector3(0.0, 0.06, 0.0), 4.4 + float(boost_level) * 0.35, Color(0.68, 0.94, 1.0, 1.0), core_col, 8.0, 0.09, 0.50, 0.04, Vector3.ZERO, 0.0, -1.35)

	# 3. Rising golden-cyan lightning spark needles
	var thunder_palette: Array[Color] = [
		Color(1.0, 0.98, 0.86, 1.0),
		Color(1.0, 0.86, 0.36, 1.0),
		Color(0.58, 0.92, 1.0, 1.0),
	]
	_spawn_spark_needles(
		Vector3(target_pos.x, 0.45, target_pos.z + 0.2),
		16 + boost_level * 4,
		thunder_palette,
		Vector3(0.0, 1.0, 0.0),
		5.0,
		9.6 + float(boost_level) * 0.8,
		6.5,
		0.36,
		0.66,
		1.15,
		1.0
	)

	_spawn_flash_light(center + Vector3(0.0, 0.8, 0.5), Color(1.0, 0.92, 0.58), 6.8 + float(boost_level) * 1.4, 11.5, 0.44)


func _spawn_frost_vfx(target_pos: Vector3, boost_level: int) -> void:
	# Spectral Yaksha Claw / Frost: 3 parallel curved vfx_slash_arc.gdshader crescents + jade shockwave + jade needles!
	var center := Vector3(target_pos.x, maxf(1.45, target_pos.y), target_pos.z)
	var ground := Vector3(target_pos.x, 0.08, target_pos.z)

	var core_col := Color(0.75, 1.0, 0.90, 1.0)
	var edge_col := Color(0.18, 0.96, 0.66, 1.0)

	var claw_offsets: Array[float] = [-0.36, 0.0, 0.36]
	for c in range(3):
		var claw := MeshInstance3D.new()
		var len_val := 3.5 + float(boost_level) * 0.32
		var wid_val := 0.52
		var depth_val := 0.95
		claw.mesh = _make_slash_ribbon_mesh(len_val, wid_val, depth_val, 20)
		claw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var smat := _make_slash_shader_material(core_col, edge_col, 1.25)
		claw.material_override = smat
		var perp := Vector3(0.55, 0.83, 0.0) * claw_offsets[c]
		claw.position = center + perp + Vector3(0.0, 0.0, 0.45 + float(c) * 0.04)
		claw.rotation_degrees = Vector3(-18.0, 8.0, -34.0)
		add_child(claw)

		_fx_items.append({
			"kind": "shader_slash",
			"node": claw,
			"smat": smat,
			"age": -float(c) * 0.028,
			"life": 0.38,
			"sweep_z": -0.42,
			"push_vel": Vector3(0.6, -0.4, 0.0),
		})

	# Expanding jade shockwave ring
	_spawn_shader_ring(ground, 4.6 + float(boost_level) * 0.42, edge_col, core_col, 8.0, 0.11, 0.48, 0.0, Vector3.ZERO, 0.0, -0.9)

	# Sleek jade spark needles
	var jade_palette: Array[Color] = [
		Color(0.75, 1.0, 0.90, 1.0),
		Color(0.18, 0.96, 0.66, 1.0),
		Color(0.42, 0.96, 0.98, 1.0),
	]
	_spawn_spark_needles(
		center + Vector3(0.0, 0.0, 0.35),
		14 + boost_level * 4,
		jade_palette,
		Vector3(0.3, 0.2, 0.0),
		4.8,
		8.8,
		9.5,
		0.36,
		0.66,
		0.5,
		0.95
	)

	_spawn_starburst_cross(center + Vector3(0.0, 0.0, 0.52), core_col, edge_col, 2.4, 0.14, 0.20)
	_spawn_flash_light(center + Vector3(0.0, 0.2, 0.4), edge_col, 5.2 + float(boost_level) * 1.1, 9.0, 0.46)


func _spawn_heal_vfx(target_pos: Vector3, boost_level: int) -> void:
	# 2 ascending translucent jade-gold vfx_impact_ring.gdshader halos rising gently from feet to crown
	var feet := Vector3(target_pos.x, 0.12, target_pos.z)
	var core_col := Color(0.92, 1.0, 0.94, 1.0)
	var halo_size := 2.7 + float(boost_level) * 0.25

	_spawn_shader_ring(feet, halo_size, Color(0.32, 0.96, 0.72, 1.0), core_col, 8.0, 0.09, 0.82, 0.0, Vector3.ZERO, 2.55, 1.35)
	_spawn_shader_ring(feet, halo_size * 0.92, Color(1.0, 0.86, 0.40, 1.0), core_col, 8.0, 0.08, 0.78, 0.15, Vector3.ZERO, 2.75, -1.2)

	# Delicate rising luminous filament motes (ZERO chunky cubes!)
	var mote_palette: Array[Color] = [
		Color(0.42, 1.0, 0.78, 1.0),
		Color(1.0, 0.90, 0.48, 1.0),
	]
	var mote_count := 12 + boost_level * 3
	for m in range(mote_count):
		var mt := MeshInstance3D.new()
		mt.mesh = _needle_mesh
		mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mmat := _make_vfx_material(mote_palette[m % mote_palette.size()], 2.15, true, true)
		mt.material_override = mmat
		var ang := (float(m) / float(mote_count)) * TAU
		var rad := _rng.randf_range(0.48, 1.05)
		mt.position = Vector3(target_pos.x + cos(ang) * rad, _rng.randf_range(0.15, 0.65), target_pos.z + sin(ang) * rad)
		var vel := Vector3(cos(ang) * 0.22, _rng.randf_range(2.2, 3.6), sin(ang) * 0.22)
		var sc := _rng.randf_range(0.45, 0.72)
		mt.scale = Vector3(sc, sc, sc * 0.65)
		_orient_node_along_velocity(mt, vel)
		add_child(mt)

		_fx_items.append({
			"kind": "spark_needle",
			"node": mt,
			"mat": mmat,
			"base_color": mmat.albedo_color,
			"age": -_rng.randf_range(0.0, 0.16),
			"life": _rng.randf_range(0.62, 0.92),
			"vel": vel,
			"gravity": -0.5,
			"init_scale": sc,
			"stretch": 0.75,
		})

	_spawn_flash_light(Vector3(target_pos.x, 1.35, target_pos.z + 0.3), Color(0.38, 0.96, 0.76), 4.2 + float(boost_level) * 0.9, 8.0, 0.66)


func _spawn_arcane_vfx(caster_pos: Vector3, target_pos: Vector3, boost_level: int) -> void:
	# Clean lantern-amber shader seal burst for staff / cinnabar brush neutral skills
	var center := Vector3(target_pos.x, maxf(1.45, target_pos.y), target_pos.z)
	var dir := target_pos - caster_pos
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3(-1.0, 0.0, 0.0)

	var amber := Color(1.0, 0.78, 0.36, 1.0)
	var core := Color(1.0, 0.98, 0.88, 1.0)
	_spawn_shader_ring(center + Vector3(0.0, 0.0, 0.32), 3.6 + float(boost_level) * 0.35, amber, core, 8.0, 0.10, 0.44, 0.0, Vector3(62.0, 0.0, 0.0), 0.0, 1.2)
	_spawn_starburst_cross(center + Vector3(0.0, 0.0, 0.45), core, amber, 2.2, 0.14, 0.18)

	var palette: Array[Color] = [
		Color(1.0, 0.96, 0.82, 1.0),
		Color(1.0, 0.76, 0.34, 1.0),
	]
	_spawn_spark_needles(center + Vector3(0.0, 0.0, 0.3), 10 + boost_level * 3, palette, dir, 4.2, 7.6, 9.0, 0.34, 0.56, 0.45, 0.9)
	_spawn_flash_light(center + Vector3(0.0, 0.1, 0.4), amber, 3.8 + float(boost_level) * 0.8, 7.2, 0.30)


func _process(delta: float) -> void:
	_process_damage_numbers(delta)
	_process_fx_items(delta)
	_process_flash_lights(delta)


func _process_damage_numbers(delta: float) -> void:
	for i in range(_numbers.size() - 1, -1, -1):
		var entry := _numbers[i]
		var lbl: Label3D = entry["node"]
		if not is_instance_valid(lbl):
			_numbers.remove_at(i)
			continue

		entry["age"] = float(entry["age"]) + delta
		var age: float = entry["age"]
		var life: float = entry["life"]
		if age >= life:
			lbl.queue_free()
			_numbers.remove_at(i)
			continue

		var u := clampf(age / life, 0.0, 1.0)
		var vel: Vector3 = entry["vel"]
		vel.y -= float(entry["gravity"]) * delta
		entry["vel"] = vel
		lbl.position += vel * delta

		# Overshoot scale-pop -> settle -> gentle shrink on exit
		var peak: float = entry["peak_scale"]
		var sc := 1.0
		if u < 0.13:
			var t_pop := u / 0.13
			sc = lerpf(0.28, peak, 1.0 - pow(1.0 - t_pop, 3.0))
		elif u < 0.28:
			var t_settle := (u - 0.13) / 0.15
			sc = lerpf(peak, 1.0, t_settle * t_settle * (3.0 - 2.0 * t_settle))
		else:
			sc = lerpf(1.0, 0.92, (u - 0.28) / 0.72)
		lbl.scale = Vector3.ONE * sc

		# Graceful fade-out over the last 35% of lifetime
		var alpha := 1.0
		if u > 0.65:
			var fade_u := (u - 0.65) / 0.35
			alpha = clampf(1.0 - fade_u * fade_u, 0.0, 1.0)

		var col: Color = entry["base_color"]
		if bool(entry["shimmer"]):
			var mix_w := 0.5 + 0.5 * sin(age * 24.0)
			col = Color(1.0, 0.88, 0.36, 1.0).lerp(Color(0.36, 1.0, 0.82, 1.0), mix_w)
		col.a = alpha
		lbl.modulate = col

		var ocol: Color = entry["outline_color"]
		ocol.a = alpha
		lbl.outline_modulate = ocol


func _process_fx_items(delta: float) -> void:
	for i in range(_fx_items.size() - 1, -1, -1):
		var entry := _fx_items[i]
		var nd: Node3D = entry["node"]
		if not is_instance_valid(nd):
			_fx_items.remove_at(i)
			continue

		entry["age"] = float(entry["age"]) + delta
		var age: float = entry["age"]
		if age < 0.0:
			nd.visible = false
			continue
		nd.visible = true

		var life: float = entry["life"]
		if age >= life:
			nd.queue_free()
			_fx_items.remove_at(i)
			continue

		var u := clampf(age / life, 0.0, 1.0)
		var kind: String = entry["kind"]

		match kind:
			"shader_slash":
				var smat: ShaderMaterial = entry["smat"]
				# Smooth calligraphic sweep ease-out so peak crescent gleams cleanly mid-impact
				var prog := clampf(pow(u, 0.68), 0.0, 1.0)
				smat.set_shader_parameter("progress", prog)
				nd.rotate_z(float(entry["sweep_z"]) * delta)
				nd.position += (entry["push_vel"] as Vector3) * delta
				var sc_curve := lerpf(0.88, 1.14, prog)
				nd.scale = Vector3(sc_curve, sc_curve, sc_curve)

			"shader_ring":
				var smat: ShaderMaterial = entry["smat"]
				smat.set_shader_parameter("progress", u)
				nd.position.y += float(entry["rise_speed"]) * delta
				nd.rotate_object_local(Vector3.UP, float(entry["spin_speed"]) * delta)

			"starburst":
				var mat: StandardMaterial3D = entry["mat"]
				var bcol: Color = entry["base_color"]
				var peak: float = entry["peak_scale"]
				var sc: float
				if u < 0.28:
					sc = lerpf(0.35, peak, 1.0 - pow(1.0 - u / 0.28, 3.0))
				else:
					sc = lerpf(peak, 0.25, (u - 0.28) / 0.72)
				nd.scale = Vector3(sc, sc, sc)
				nd.rotate_z(float(entry["spin_z"]) * delta)
				var alpha := 1.0 if u < 0.35 else clampf(1.0 - (u - 0.35) / 0.65, 0.0, 1.0)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * alpha)

			"spark_needle":
				var mat: StandardMaterial3D = entry["mat"]
				var bcol: Color = entry["base_color"]
				var vel: Vector3 = entry["vel"]
				vel.y -= float(entry["gravity"]) * delta
				entry["vel"] = vel
				nd.position += vel * delta
				var init_sc: float = entry["init_scale"]
				var fade_sc := maxf(0.10, 1.0 - u * 0.82)
				var speed_stretch := clampf(vel.length() * 0.12, 0.65, 1.75) * float(entry["stretch"])
				nd.scale = Vector3(init_sc * fade_sc, init_sc * fade_sc, init_sc * fade_sc * speed_stretch)
				_orient_node_along_velocity(nd, vel)
				var alpha := 1.0 if u < 0.45 else clampf(1.0 - (u - 0.45) / 0.55, 0.0, 1.0)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * alpha)

			"talisman_card":
				var mat: StandardMaterial3D = entry["mat"]
				var bcol: Color = entry["base_color"]
				entry["angle"] = float(entry["angle"]) + float(entry["ang_speed"]) * delta
				var ang: float = entry["angle"]
				var ease_u := 1.0 - pow(1.0 - u, 2.2)
				var rad := lerpf(float(entry["start_rad"]), float(entry["end_rad"]), ease_u)
				var y_cur := float(entry["start_y"]) + float(entry["rise_height"]) * ease_u
				var orig: Vector3 = entry["origin"]
				nd.position = Vector3(orig.x + cos(ang) * rad, y_cur, orig.z + sin(ang) * rad)
				nd.rotate_y(float(entry["spin_y"]) * delta)
				nd.rotate_x(1.6 * delta)
				var card_sc := 1.0 if u < 0.70 else maxf(0.15, 1.0 - (u - 0.70) / 0.30)
				nd.scale = Vector3.ONE * card_sc
				var alpha := 1.0 if u < 0.62 else clampf(1.0 - (u - 0.62) / 0.38, 0.0, 1.0)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * alpha)

			"lightning_bolt":
				var mats: Array = entry["mats"]
				var bcols: Array = entry["base_colors"]
				# Crisp electric flicker at impact -> dramatic collapse & fade
				var flicker := 0.86 + 0.14 * sin(age * 82.0)
				var env := 1.0 if u < 0.42 else clampf(1.0 - (u - 0.42) / 0.58, 0.0, 1.0)
				var width_sc := lerpf(1.15, 0.22, u * u)
				nd.scale = Vector3(width_sc, 1.0, width_sc)
				for m_idx in range(mats.size()):
					var m: StandardMaterial3D = mats[m_idx]
					var bc: Color = bcols[m_idx]
					m.albedo_color = Color(bc.r * flicker, bc.g * flicker, bc.b * flicker, bc.a * env)


func _process_flash_lights(delta: float) -> void:
	for i in range(_flash_lights.size() - 1, -1, -1):
		var entry := _flash_lights[i]
		var lt: OmniLight3D = entry["node"]
		if not is_instance_valid(lt):
			_flash_lights.remove_at(i)
			continue
		entry["age"] = float(entry["age"]) + delta
		var age: float = entry["age"]
		var life: float = entry["life"]
		if age >= life:
			lt.queue_free()
			_flash_lights.remove_at(i)
			continue
		var u := clampf(age / life, 0.0, 1.0)
		lt.light_energy = float(entry["peak_energy"]) * pow(1.0 - u, 1.8)
