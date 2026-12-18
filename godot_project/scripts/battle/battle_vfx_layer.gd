class_name BattleVFXLayer
extends Node3D
## 3D Combat VFX & World-Space Floating Damage Numbers Layer for Emberbell Chronicles
## Pixel-aesthetic 3D elemental VFX meshes + temporary point lights + billboard Label3D numbers.
## All spawned nodes & lights are lifetime-tracked and auto-freed with zero memory leaks.

const _STYLE_CONFIGS: Dictionary = {
	"normal": {
		"color": Color(0.98, 0.95, 0.86, 1.0),
		"outline": Color(0.06, 0.08, 0.13, 1.0),
		"font_size": 64,
		"peak_scale": 1.32,
		"rise_speed": 2.35,
		"life": 0.92,
		"shimmer": false,
	},
	"weak": {
		"color": Color(1.0, 0.78, 0.22, 1.0),
		"outline": Color(0.18, 0.08, 0.02, 1.0),
		"font_size": 76,
		"peak_scale": 1.48,
		"rise_speed": 2.75,
		"life": 1.08,
		"shimmer": false,
	},
	"break": {
		"color": Color(0.76, 1.0, 0.68, 1.0),
		"outline": Color(0.12, 0.09, 0.02, 1.0),
		"font_size": 86,
		"peak_scale": 1.65,
		"rise_speed": 3.05,
		"life": 1.28,
		"shimmer": true,
	},
	"heal": {
		"color": Color(0.36, 0.96, 0.74, 1.0),
		"outline": Color(0.04, 0.16, 0.12, 1.0),
		"font_size": 68,
		"peak_scale": 1.34,
		"rise_speed": 2.10,
		"life": 1.05,
		"shimmer": false,
	},
	"enemy_hit": {
		"color": Color(1.0, 0.36, 0.34, 1.0),
		"outline": Color(0.18, 0.03, 0.05, 1.0),
		"font_size": 68,
		"peak_scale": 1.40,
		"rise_speed": 2.45,
		"life": 0.96,
		"shimmer": false,
	},
}

var _rng := RandomNumberGenerator.new()
var _numbers: Array[Dictionary] = []
var _fx_items: Array[Dictionary] = []
var _flash_lights: Array[Dictionary] = []


func _ready() -> void:
	_rng.randomize()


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


func spawn_damage_number(world_pos: Vector3, text: String, style: String = "normal") -> void:
	var cfg: Dictionary = _STYLE_CONFIGS.get(style.to_lower(), _STYLE_CONFIGS["normal"])
	var gs: Node = get_node_or_null("/root/GameState")
	var reduced: bool = bool(gs.get("reduced_motion")) if gs != null else false

	var lbl := Label3D.new()
	lbl.text = text
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.shaded = false
	lbl.double_sided = true
	lbl.fixed_size = false
	lbl.pixel_size = 0.0078
	lbl.font_size = int(cfg["font_size"])
	lbl.outline_size = 14
	lbl.render_priority = 12
	lbl.outline_render_priority = 11
	lbl.modulate = cfg["color"]
	lbl.outline_modulate = cfg["outline"]

	var jitter := Vector3(
		_rng.randf_range(-0.42, 0.42),
		_rng.randf_range(0.05, 0.36),
		_rng.randf_range(-0.22, 0.22)
	)
	lbl.position = world_pos + jitter
	lbl.scale = Vector3.ONE * (0.72 if reduced else 0.22)
	add_child(lbl)

	var horiz_drift := Vector3(
		_rng.randf_range(-0.75, 0.75),
		0.0,
		_rng.randf_range(-0.32, 0.32)
	) * (0.35 if reduced else 1.0)

	_numbers.append({
		"node": lbl,
		"age": 0.0,
		"life": float(cfg["life"]),
		"vel": Vector3(horiz_drift.x, float(cfg["rise_speed"]) * (0.65 if reduced else 1.0), horiz_drift.z),
		"gravity": (1.6 if reduced else 4.2),
		"peak_scale": 1.08 if reduced else float(cfg["peak_scale"]),
		"base_color": cfg["color"],
		"outline_color": cfg["outline"],
		"shimmer": bool(cfg["shimmer"]),
	})


func spawn_skill_vfx(skill_type: String, caster_pos: Vector3, target_pos: Vector3, boost_level: int = 0) -> void:
	var kind := skill_type.to_lower().strip_edges()
	var boost := clampi(boost_level, 0, 3)
	match kind:
		"sword", "spear":
			_spawn_blade_vfx(kind == "spear", caster_pos, target_pos, boost)
		"fire":
			_spawn_fire_vfx(target_pos, boost)
		"frost":
			_spawn_frost_vfx(target_pos, boost)
		"light":
			_spawn_light_vfx(target_pos, boost)
		"heal":
			_spawn_heal_vfx(target_pos, boost)
		_:
			_spawn_arcane_vfx(caster_pos, target_pos, boost)


func _make_vfx_material(color: Color, emission_mult: float = 2.0, unshaded: bool = true) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.22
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


func _make_slash_ribbon_mesh(length: float, width: float, arc_depth: float, segments: int = 10) -> ArrayMesh:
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
		var w0 := width * (0.15 + 0.85 * taper0)
		var w1 := width * (0.15 + 0.85 * taper1)

		var x0 := t0 * half_len
		var x1 := t1 * half_len
		var z0 := -arc_depth * (1.0 - t0 * t0)
		var z1 := -arc_depth * (1.0 - t1 * t1)

		var p00 := Vector3(x0, -w0 * 0.5, z0)
		var p01 := Vector3(x0, w0 * 0.5, z0)
		var p10 := Vector3(x1, -w1 * 0.5, z1)
		var p11 := Vector3(x1, w1 * 0.5, z1)

		st.add_vertex(p00)
		st.add_vertex(p10)
		st.add_vertex(p11)

		st.add_vertex(p00)
		st.add_vertex(p11)
		st.add_vertex(p01)
	st.generate_normals()
	return st.commit()


func _spawn_blade_vfx(is_spear: bool, caster_pos: Vector3, target_pos: Vector3, boost_level: int) -> void:
	var center := target_pos + Vector3(0.0, 1.35, 0.0)
	var strike_dir := (target_pos - caster_pos)
	strike_dir.y = 0.0
	if strike_dir.length_squared() < 0.001:
		strike_dir = Vector3(-1.0, 0.0, 0.0)
	else:
		strike_dir = strike_dir.normalized()
	var base_yaw := atan2(strike_dir.x, strike_dir.z)

	var slash_count := 1 + mini(boost_level, 2)
	for s in range(slash_count):
		var ribbon := MeshInstance3D.new()
		var len_val := (3.4 if is_spear else 3.0) + float(boost_level) * 0.35
		var wid_val := 0.24 if is_spear else 0.42
		var depth_val := 0.32 if is_spear else 0.95
		ribbon.mesh = _make_slash_ribbon_mesh(len_val, wid_val, depth_val, 10)
		ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

		var col := Color(0.86, 0.95, 1.0, 0.96) if (is_spear and s % 2 == 0) else Color(1.0, 0.84, 0.36, 0.96)
		var mat := _make_vfx_material(col, 2.35, true)
		ribbon.material_override = mat
		ribbon.position = center + Vector3(0.0, float(s - 1) * 0.24, 0.0)
		var tilt := (18.0 if is_spear else 34.0) * (1.0 if s % 2 == 0 else -1.0)
		ribbon.rotation = Vector3(deg_to_rad(tilt), base_yaw + deg_to_rad(-55.0 if s % 2 == 0 else 55.0), deg_to_rad(14.0 if is_spear else 26.0))
		ribbon.scale = Vector3(0.25, 0.8, 0.25)
		add_child(ribbon)

		_fx_items.append({
			"kind": "slash_ribbon",
			"node": ribbon,
			"mat": mat,
			"base_color": mat.albedo_color,
			"age": -float(s) * 0.055,
			"life": 0.34,
			"sweep_speed": (6.4 if s % 2 == 0 else -6.4),
			"push_vel": strike_dir * (3.2 if is_spear else 1.2),
		})

	# Directional glowing spark cubes bursting outward from target_pos
	var spark_count := 10 + boost_level * 4
	var cube_mesh := BoxMesh.new()
	cube_mesh.size = Vector3(0.14, 0.14, 0.14)
	for i in range(spark_count):
		var sp := MeshInstance3D.new()
		sp.mesh = cube_mesh
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var scol := Color(1.0, 0.88, 0.44, 1.0) if i % 2 == 0 else Color(0.84, 0.93, 1.0, 1.0)
		var smat := _make_vfx_material(scol, 2.1, true)
		sp.material_override = smat
		sp.position = center + Vector3(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.35, 0.45), _rng.randf_range(-0.35, 0.35))
		var s_scale := _rng.randf_range(0.65, 1.35)
		sp.scale = Vector3.ONE * s_scale
		add_child(sp)

		var spread := Vector3(
			_rng.randf_range(-1.0, 1.0),
			_rng.randf_range(0.2, 1.3),
			_rng.randf_range(-1.0, 1.0)
		).normalized()
		var out_dir := (strike_dir * 0.85 + spread * 0.95).normalized()
		var spd := _rng.randf_range(4.2, 8.8) + float(boost_level) * 0.8
		_fx_items.append({
			"kind": "spark_cube",
			"node": sp,
			"mat": smat,
			"base_color": smat.albedo_color,
			"age": 0.0,
			"life": _rng.randf_range(0.38, 0.68),
			"vel": out_dir * spd,
			"gravity": 12.5,
			"rot_vel": Vector3(_rng.randf_range(-9.0, 9.0), _rng.randf_range(-9.0, 9.0), _rng.randf_range(-9.0, 9.0)),
			"init_scale": s_scale,
		})

	var light_col := Color(0.86, 0.94, 1.0) if is_spear else Color(1.0, 0.82, 0.42)
	_spawn_flash_light(center, light_col, 4.4 + float(boost_level) * 1.1, 7.5, 0.28)


func _spawn_fire_vfx(target_pos: Vector3, boost_level: int) -> void:
	var ember_count := 8 + boost_level * 4
	var cube_mesh := BoxMesh.new()
	cube_mesh.size = Vector3(0.20, 0.20, 0.20)

	var palette := [
		Color(1.0, 0.34, 0.10, 1.0),
		Color(1.0, 0.58, 0.14, 1.0),
		Color(1.0, 0.86, 0.28, 1.0),
	]
	for i in range(ember_count):
		var em := MeshInstance3D.new()
		em.mesh = cube_mesh
		em.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var col: Color = palette[i % palette.size()]
		var mat := _make_vfx_material(col, 2.4, true)
		em.material_override = mat

		var start_ang := (float(i) / float(ember_count)) * TAU + _rng.randf_range(-0.2, 0.2)
		var base_rad := _rng.randf_range(0.45, 1.15) + float(boost_level) * 0.12
		var start_y := _rng.randf_range(0.15, 0.75)
		em.position = target_pos + Vector3(cos(start_ang) * base_rad, start_y, sin(start_ang) * base_rad)
		var sc := _rng.randf_range(0.75, 1.45)
		em.scale = Vector3.ONE * sc
		add_child(em)

		_fx_items.append({
			"kind": "fire_ember",
			"node": em,
			"mat": mat,
			"base_color": mat.albedo_color,
			"age": 0.0,
			"life": _rng.randf_range(0.62, 1.02),
			"origin": target_pos,
			"angle": start_ang,
			"ang_speed": _rng.randf_range(5.2, 7.8),
			"radius": base_rad,
			"y_pos": start_y,
			"rise_speed": _rng.randf_range(3.2, 5.1) + float(boost_level) * 0.35,
			"rot_vel": Vector3(_rng.randf_range(-7.0, 7.0), _rng.randf_range(-7.0, 7.0), _rng.randf_range(-7.0, 7.0)),
			"init_scale": sc,
		})

	# Ground scorch flare ring
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.72
	tm.outer_radius = 1.05
	tm.rings = 12
	tm.ring_segments = 8
	ring.mesh = tm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rmat := _make_vfx_material(Color(1.0, 0.50, 0.14, 0.90), 2.2, true)
	ring.material_override = rmat
	ring.position = target_pos + Vector3(0.0, 0.16, 0.0)
	ring.scale = Vector3(0.35, 0.35, 0.35)
	add_child(ring)
	_fx_items.append({
		"kind": "expanding_ring",
		"node": ring,
		"mat": rmat,
		"base_color": rmat.albedo_color,
		"age": 0.0,
		"life": 0.52,
		"start_scale": 0.35,
		"end_scale": 1.85 + float(boost_level) * 0.25,
		"rise_speed": 0.65,
		"spin_speed": 3.5,
	})

	_spawn_flash_light(target_pos + Vector3(0.0, 1.4, 0.0), Color(1.0, 0.48, 0.14), 5.4 + float(boost_level) * 1.2, 9.0, 0.52)


func _spawn_frost_vfx(target_pos: Vector3, boost_level: int) -> void:
	var prism_count := 8
	var prism_mesh := PrismMesh.new()
	prism_mesh.size = Vector3(0.34, 0.88, 0.34)

	var rings_to_spawn := 1 if boost_level < 2 else 2
	for r_idx in range(rings_to_spawn):
		var radius_mul := 1.0 + float(r_idx) * 0.45
		for i in range(prism_count):
			var ang := (float(i) / float(prism_count)) * TAU + float(r_idx) * (PI / float(prism_count))
			var cr := MeshInstance3D.new()
			cr.mesh = prism_mesh
			cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var col := Color(0.42, 0.94, 1.0, 0.95) if (i + r_idx) % 2 == 0 else Color(0.76, 0.97, 1.0, 0.95)
			var mat := _make_vfx_material(col, 2.2, true)
			cr.material_override = mat
			var dir := Vector3(cos(ang), 0.0, sin(ang))
			cr.position = target_pos + dir * (0.45 * radius_mul) + Vector3(0.0, 0.55, 0.0)
			cr.rotation = Vector3(deg_to_rad(18.0), -ang + PI * 0.5, 0.0)
			cr.scale = Vector3(0.3, 0.15, 0.3)
			add_child(cr)

			_fx_items.append({
				"kind": "frost_prism",
				"node": cr,
				"mat": mat,
				"base_color": mat.albedo_color,
				"age": -float(r_idx) * 0.08,
				"life": 0.72,
				"origin": target_pos,
				"dir": dir,
				"start_rad": 0.45 * radius_mul,
				"end_rad": (1.85 + float(boost_level) * 0.22) * radius_mul,
				"target_scale": Vector3(0.95, 1.15 + float(boost_level) * 0.15, 0.95),
			})

	# Expanding icy mist halo ring
	var mist_ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.78
	tm.outer_radius = 1.16
	tm.rings = 8 # crisp octagonal pixel crystal silhouette
	tm.ring_segments = 6
	mist_ring.mesh = tm
	mist_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mmat := _make_vfx_material(Color(0.55, 0.96, 1.0, 0.84), 1.9, true)
	mist_ring.material_override = mmat
	mist_ring.position = target_pos + Vector3(0.0, 0.22, 0.0)
	mist_ring.scale = Vector3(0.4, 0.4, 0.4)
	add_child(mist_ring)
	_fx_items.append({
		"kind": "expanding_ring",
		"node": mist_ring,
		"mat": mmat,
		"base_color": mmat.albedo_color,
		"age": 0.0,
		"life": 0.62,
		"start_scale": 0.4,
		"end_scale": 2.15 + float(boost_level) * 0.28,
		"rise_speed": 0.35,
		"spin_speed": 2.2,
	})

	# Rising ice crystal motes
	var mote_mesh := BoxMesh.new()
	mote_mesh.size = Vector3(0.11, 0.11, 0.11)
	for m in range(6 + boost_level * 3):
		var mt := MeshInstance3D.new()
		mt.mesh = mote_mesh
		mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cmat := _make_vfx_material(Color(0.74, 0.98, 1.0, 0.92), 2.0, true)
		mt.material_override = cmat
		var a := _rng.randf_range(0.0, TAU)
		var rd := _rng.randf_range(0.5, 1.65)
		mt.position = target_pos + Vector3(cos(a) * rd, _rng.randf_range(0.2, 1.2), sin(a) * rd)
		add_child(mt)
		_fx_items.append({
			"kind": "spark_cube",
			"node": mt,
			"mat": cmat,
			"base_color": cmat.albedo_color,
			"age": 0.0,
			"life": _rng.randf_range(0.55, 0.85),
			"vel": Vector3(cos(a) * 1.1, _rng.randf_range(1.6, 3.0), sin(a) * 1.1),
			"gravity": 1.2,
			"rot_vel": Vector3(4.0, 6.0, 3.0),
			"init_scale": 1.0,
		})

	_spawn_flash_light(target_pos + Vector3(0.0, 1.5, 0.0), Color(0.35, 0.92, 1.0), 5.0 + float(boost_level) * 1.1, 8.8, 0.56)


func _spawn_light_vfx(target_pos: Vector3, boost_level: int) -> void:
	# Descending vertical sacred golden bell pillar beam from y = 8.5 down onto target_pos
	var pillar_height := 8.5
	var outer_beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.62 + float(boost_level) * 0.12
	cyl.bottom_radius = 0.86 + float(boost_level) * 0.14
	cyl.height = pillar_height
	cyl.radial_segments = 12
	outer_beam.mesh = cyl
	outer_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bmat := _make_vfx_material(Color(1.0, 0.86, 0.36, 0.72), 2.1, true)
	outer_beam.material_override = bmat
	outer_beam.position = Vector3(target_pos.x, target_pos.y + 8.5, target_pos.z)
	outer_beam.scale = Vector3(0.25, 1.0, 0.25)
	add_child(outer_beam)

	_fx_items.append({
		"kind": "light_pillar",
		"node": outer_beam,
		"mat": bmat,
		"base_color": bmat.albedo_color,
		"age": 0.0,
		"life": 0.78,
		"start_y": target_pos.y + 8.5,
		"end_y": target_pos.y + pillar_height * 0.5,
		"peak_width": 1.15,
	})

	# Inner bright sacred core beam
	var core_beam := MeshInstance3D.new()
	var core_cyl := CylinderMesh.new()
	core_cyl.top_radius = 0.24 + float(boost_level) * 0.05
	core_cyl.bottom_radius = 0.34 + float(boost_level) * 0.06
	core_cyl.height = pillar_height
	core_cyl.radial_segments = 10
	core_beam.mesh = core_cyl
	core_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cmat := _make_vfx_material(Color(1.0, 0.98, 0.82, 0.95), 2.6, true)
	core_beam.material_override = cmat
	core_beam.position = Vector3(target_pos.x, target_pos.y + 8.5, target_pos.z)
	core_beam.scale = Vector3(0.2, 1.0, 0.2)
	add_child(core_beam)

	_fx_items.append({
		"kind": "light_pillar",
		"node": core_beam,
		"mat": cmat,
		"base_color": cmat.albedo_color,
		"age": 0.0,
		"life": 0.68,
		"start_y": target_pos.y + 8.5,
		"end_y": target_pos.y + pillar_height * 0.5,
		"peak_width": 1.05,
	})

	# Expanding ground halo ring(s)
	var halo_count := 1 + mini(boost_level, 2)
	for h in range(halo_count):
		var halo := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.86
		tm.outer_radius = 1.08
		tm.rings = 16
		tm.ring_segments = 8
		halo.mesh = tm
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hcol := Color(1.0, 0.88, 0.40, 0.94) if h % 2 == 0 else Color(0.98, 0.96, 0.78, 0.90)
		var hmat := _make_vfx_material(hcol, 2.3, true)
		halo.material_override = hmat
		halo.position = target_pos + Vector3(0.0, 0.14 + float(h) * 0.06, 0.0)
		halo.scale = Vector3(0.25, 0.25, 0.25)
		add_child(halo)
		_fx_items.append({
			"kind": "expanding_ring",
			"node": halo,
			"mat": hmat,
			"base_color": hmat.albedo_color,
			"age": -float(h) * 0.09,
			"life": 0.68,
			"start_scale": 0.25,
			"end_scale": 2.4 + float(boost_level) * 0.35 + float(h) * 0.25,
			"rise_speed": 0.22,
			"spin_speed": 2.6 * (1.0 if h % 2 == 0 else -1.0),
		})

	_spawn_flash_light(target_pos + Vector3(0.0, 2.2, 0.0), Color(1.0, 0.90, 0.45), 6.2 + float(boost_level) * 1.4, 10.5, 0.64)


func _spawn_heal_vfx(target_pos: Vector3, boost_level: int) -> void:
	# Rising jade-gold luminous rings around target_pos
	var ring_count := 3 + mini(boost_level, 2)
	for i in range(ring_count):
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.78
		tm.outer_radius = 0.96
		tm.rings = 16
		tm.ring_segments = 8
		ring.mesh = tm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var col := Color(0.34, 0.96, 0.74, 0.92) if i % 2 == 0 else Color(0.98, 0.86, 0.40, 0.92)
		var mat := _make_vfx_material(col, 2.15, true)
		ring.material_override = mat
		ring.position = target_pos + Vector3(0.0, 0.14, 0.0)
		ring.scale = Vector3(0.65, 0.65, 0.65)
		add_child(ring)

		_fx_items.append({
			"kind": "heal_ring",
			"node": ring,
			"mat": mat,
			"base_color": mat.albedo_color,
			"age": -float(i) * 0.11,
			"life": 0.82,
			"start_y": target_pos.y + 0.14,
			"rise_height": 2.45 + float(boost_level) * 0.22,
			"base_scale": 0.82 + float(i % 2) * 0.18,
			"spin_speed": 2.8 * (1.0 if i % 2 == 0 else -1.0),
		})

	# Gentle rising jade/gold pixel motes
	var mote_mesh := BoxMesh.new()
	mote_mesh.size = Vector3(0.11, 0.11, 0.11)
	for m in range(8 + boost_level * 3):
		var mt := MeshInstance3D.new()
		mt.mesh = mote_mesh
		mt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mcol := Color(0.42, 1.0, 0.78, 0.95) if m % 2 == 0 else Color(1.0, 0.88, 0.44, 0.95)
		var mmat := _make_vfx_material(mcol, 2.1, true)
		mt.material_override = mmat
		var ang := (float(m) / float(8 + boost_level * 3)) * TAU
		var rad := _rng.randf_range(0.55, 1.15)
		mt.position = target_pos + Vector3(cos(ang) * rad, _rng.randf_range(0.1, 0.6), sin(ang) * rad)
		add_child(mt)
		_fx_items.append({
			"kind": "spark_cube",
			"node": mt,
			"mat": mmat,
			"base_color": mmat.albedo_color,
			"age": -_rng.randf_range(0.0, 0.18),
			"life": _rng.randf_range(0.65, 0.95),
			"vel": Vector3(cos(ang) * 0.35, _rng.randf_range(2.2, 3.6), sin(ang) * 0.35),
			"gravity": -0.4,
			"rot_vel": Vector3(2.5, 4.5, 2.5),
			"init_scale": _rng.randf_range(0.75, 1.15),
		})

	_spawn_flash_light(target_pos + Vector3(0.0, 1.3, 0.0), Color(0.38, 0.96, 0.76), 4.2 + float(boost_level) * 0.9, 8.0, 0.68)


func _spawn_arcane_vfx(caster_pos: Vector3, target_pos: Vector3, boost_level: int) -> void:
	# Clean lantern-amber fallback burst for staff / neutral skills
	var center := target_pos + Vector3(0.0, 1.3, 0.0)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 0.78
	tm.rings = 12
	tm.ring_segments = 8
	ring.mesh = tm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rmat := _make_vfx_material(Color(0.98, 0.80, 0.42, 0.90), 2.1, true)
	ring.material_override = rmat
	ring.position = center
	ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	ring.scale = Vector3(0.25, 0.25, 0.25)
	add_child(ring)
	_fx_items.append({
		"kind": "expanding_ring",
		"node": ring,
		"mat": rmat,
		"base_color": rmat.albedo_color,
		"age": 0.0,
		"life": 0.42,
		"start_scale": 0.25,
		"end_scale": 1.65 + float(boost_level) * 0.25,
		"rise_speed": 0.1,
		"spin_speed": 4.0,
	})

	var dir := (target_pos - caster_pos)
	dir.y = 0.0
	dir = dir.normalized() if dir.length_squared() > 0.001 else Vector3(-1.0, 0.0, 0.0)
	var cube_mesh := BoxMesh.new()
	cube_mesh.size = Vector3(0.13, 0.13, 0.13)
	for i in range(8 + boost_level * 3):
		var sp := MeshInstance3D.new()
		sp.mesh = cube_mesh
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var smat := _make_vfx_material(Color(1.0, 0.84, 0.46, 0.95), 2.0, true)
		sp.material_override = smat
		sp.position = center
		add_child(sp)
		var out_v := (dir * 0.4 + Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(0.1, 1.1), _rng.randf_range(-1.0, 1.0))).normalized()
		_fx_items.append({
			"kind": "spark_cube",
			"node": sp,
			"mat": smat,
			"base_color": smat.albedo_color,
			"age": 0.0,
			"life": _rng.randf_range(0.36, 0.56),
			"vel": out_v * _rng.randf_range(3.2, 6.0),
			"gravity": 9.5,
			"rot_vel": Vector3(6.0, 8.0, 5.0),
			"init_scale": 0.95,
		})

	_spawn_flash_light(center, Color(1.0, 0.82, 0.44), 3.8 + float(boost_level) * 0.8, 7.0, 0.30)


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

		# Overshoot scale-pop -> settle -> slight gentle shrink on exit
		var peak: float = entry["peak_scale"]
		var sc := 1.0
		if u < 0.13:
			var t_pop := u / 0.13
			sc = lerpf(0.24, peak, 1.0 - pow(1.0 - t_pop, 3.0))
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
		var mat: StandardMaterial3D = entry["mat"]
		var bcol: Color = entry["base_color"]
		var kind: String = entry["kind"]

		match kind:
			"slash_ribbon":
				nd.rotate_y(float(entry["sweep_speed"]) * delta)
				nd.position += (entry["push_vel"] as Vector3) * delta
				var width_curve := sin(u * PI)
				var len_curve := lerpf(0.35, 1.32, 1.0 - pow(1.0 - u, 2.0))
				nd.scale = Vector3(len_curve, maxf(0.12, width_curve * 1.25), len_curve)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * (1.0 - u * u))

			"spark_cube":
				var vel: Vector3 = entry["vel"]
				vel.y -= float(entry["gravity"]) * delta
				entry["vel"] = vel
				nd.position += vel * delta
				nd.rotation += (entry["rot_vel"] as Vector3) * delta
				var s_cur: float = float(entry["init_scale"]) * maxf(0.05, 1.0 - u * 0.9)
				nd.scale = Vector3.ONE * s_cur
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * (1.0 - u))

			"fire_ember":
				entry["angle"] = float(entry["angle"]) + float(entry["ang_speed"]) * delta
				entry["y_pos"] = float(entry["y_pos"]) + float(entry["rise_speed"]) * delta
				var ang: float = entry["angle"]
				var rad: float = float(entry["radius"]) * (1.0 + sin(u * PI) * 0.35 - u * 0.45)
				var orig: Vector3 = entry["origin"]
				nd.position = Vector3(orig.x + cos(ang) * rad, orig.y + float(entry["y_pos"]), orig.z + sin(ang) * rad)
				nd.rotation += (entry["rot_vel"] as Vector3) * delta
				var em_sc: float = float(entry["init_scale"]) * (1.0 - u * 0.72)
				nd.scale = Vector3.ONE * maxf(0.08, em_sc)
				var alpha := 1.0 if u < 0.55 else clampf(1.0 - (u - 0.55) / 0.45, 0.0, 1.0)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * alpha)

			"frost_prism":
				var ease_out := 1.0 - pow(1.0 - u, 3.0)
				var rad := lerpf(float(entry["start_rad"]), float(entry["end_rad"]), ease_out)
				var orig: Vector3 = entry["origin"]
				var dir: Vector3 = entry["dir"]
				nd.position = orig + dir * rad + Vector3(0.0, 0.42 + sin(u * PI) * 0.38, 0.0)
				var tsc: Vector3 = entry["target_scale"]
				var pop := minf(1.0, u * 4.5)
				var shrink := 1.0 if u < 0.65 else maxf(0.1, 1.0 - (u - 0.65) / 0.35)
				nd.scale = tsc * (pop * shrink)
				var alpha := 1.0 if u < 0.6 else clampf(1.0 - (u - 0.6) / 0.4, 0.0, 1.0)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * alpha)

			"light_pillar":
				var drop_u := clampf(u / 0.22, 0.0, 1.0)
				var drop_ease := 1.0 - pow(1.0 - drop_u, 3.0)
				nd.position.y = lerpf(float(entry["start_y"]), float(entry["end_y"]), drop_ease)
				var pw: float = entry["peak_width"]
				var w_sc: float
				if u < 0.28:
					w_sc = lerpf(0.22, pw, u / 0.28)
				else:
					w_sc = lerpf(pw, 0.06, (u - 0.28) / 0.72)
				nd.scale = Vector3(w_sc, 1.0, w_sc)
				nd.rotate_y(2.4 * delta)
				var alpha := 1.0 if u < 0.5 else clampf(1.0 - (u - 0.5) / 0.5, 0.0, 1.0)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * alpha)

			"expanding_ring":
				var ease_r := 1.0 - pow(1.0 - u, 2.4)
				var sc_val := lerpf(float(entry["start_scale"]), float(entry["end_scale"]), ease_r)
				nd.scale = Vector3(sc_val, sc_val, sc_val)
				nd.position.y += float(entry["rise_speed"]) * delta
				nd.rotate_y(float(entry["spin_speed"]) * delta)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * (1.0 - u))

			"heal_ring":
				var ease_h := 1.0 - pow(1.0 - u, 2.0)
				nd.position.y = float(entry["start_y"]) + float(entry["rise_height"]) * ease_h
				var pulse: float = float(entry["base_scale"]) * (0.88 + 0.28 * sin(u * PI))
				nd.scale = Vector3(pulse, pulse, pulse)
				nd.rotate_y(float(entry["spin_speed"]) * delta)
				var alpha := sin(u * PI)
				mat.albedo_color = Color(bcol.r, bcol.g, bcol.b, bcol.a * clampf(alpha * 1.25, 0.0, 1.0))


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
