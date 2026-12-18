class_name HD2DSceneHelpers
extends RefCounted
## LUDUS-HARNESS v7.0 Shared Octopath HD-2D PBR Pixel Loader, Volumetric Environment & Horizon Builder

static func load_glb_matte(res_path: String, scale_vec: Vector3 = Vector3.ONE) -> Node3D:
	# HD2D-EXPORT-IO-01: Always load via ResourceLoader so exported .pck / WebAssembly / Steam builds work 100%!
	var packed := ResourceLoader.load(res_path) as PackedScene
	if packed == null:
		push_warning("HD2DSceneHelpers: failed to ResourceLoader.load GLB %s" % res_path)
		return Node3D.new()
	var root := packed.instantiate() as Node3D
	if root == null:
		return Node3D.new()
	root.scale = scale_vec
	enforce_matte_nearest_recursive(root)
	return root


static func enforce_matte_nearest_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for s in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s)
				if mat is StandardMaterial3D:
					var sm := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					# HD2D-MAT-01 + v7.0 Selective Wetness PBR: preserve companion normal & roughness maps while keeping nearest pixel filtering!
					sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					sm.metallic = 0.0
					if sm.roughness_texture == null:
						sm.roughness = maxf(0.92, sm.roughness)
						sm.metallic_specular = 0.04
					else:
						# Selective puddle roughness map present: allow wet stone glints under warm lanterns!
						sm.roughness = 1.0
						sm.metallic_specular = 0.42
					if sm.normal_enabled:
						sm.normal_scale = maxf(1.25, sm.normal_scale)
					if sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or "Leaf" in sm.resource_name:
						sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						sm.alpha_scissor_threshold = 0.45
						sm.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(s, sm)
	for child in node.get_children():
		enforce_matte_nearest_recursive(child)


static func load_pixel_texture(res_path: String) -> Texture2D:
	var tex := ResourceLoader.load(res_path) as Texture2D
	if tex == null:
		push_warning("HD2DSceneHelpers: failed to ResourceLoader.load texture %s" % res_path)
	return tex


static func make_matte_ground_material(
	tex_res_path: String,
	uv_repeat: Vector3 = Vector3(12, 12, 1),
	normal_scale: float = 1.45,
	enable_wet_sheen: bool = true
) -> StandardMaterial3D:
	## v7.0 Octopath Pixel PBR Material Builder: wires albedo + companion `_normal.png` + `_roughness.png` + `_ao.png`!
	var mat := StandardMaterial3D.new()
	var tex := load_pixel_texture(tex_res_path)
	if tex != null:
		mat.albedo_texture = tex

	var stem := tex_res_path.get_basename()
	var norm_path := stem + "_normal.png"
	if ResourceLoader.exists(norm_path):
		var ntex := load_pixel_texture(norm_path)
		if ntex != null:
			mat.normal_enabled = true
			mat.normal_texture = ntex
			mat.normal_scale = normal_scale

	var rough_path := stem + "_roughness.png"
	if enable_wet_sheen and ResourceLoader.exists(rough_path):
		var rtex := load_pixel_texture(rough_path)
		if rtex != null:
			mat.roughness_texture = rtex
			mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			mat.roughness = 1.0
			mat.metallic = 0.0
			mat.metallic_specular = 0.48
		else:
			mat.roughness = 0.96
			mat.metallic = 0.0
			mat.metallic_specular = 0.04
	else:
		mat.roughness = 0.96
		mat.metallic = 0.0
		mat.metallic_specular = 0.04

	var ao_path := stem + "_ao.png"
	if ResourceLoader.exists(ao_path):
		var aotex := load_pixel_texture(ao_path)
		if aotex != null:
			mat.ao_enabled = true
			mat.ao_texture = aotex
			mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
			mat.ao_light_affect = 0.55

	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = uv_repeat
	return mat


static func build_hd2d_environment(is_boss_sanctum: bool = false) -> WorldEnvironment:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.075, 0.105) if not is_boss_sanctum else Color(0.04, 0.065, 0.085)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.27, 0.33) if not is_boss_sanctum else Color(0.19, 0.26, 0.30)
	env.ambient_light_energy = 0.44 if not is_boss_sanctum else 0.46
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.98 if not is_boss_sanctum else 1.00

	# Gurney Gamut Mask + Crisp Octopath Contrast
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.04
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.72 if not is_boss_sanctum else 0.80

	# Octopath Screen-Space Ambient Occlusion (rich dark crevices under eaves, steps, crates & pillars!)
	if not OS.has_feature("web"):
		env.ssao_enabled = true
		env.ssao_radius = 1.35
		env.ssao_intensity = 1.85
		env.ssao_power = 1.4
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.022 if not is_boss_sanctum else 0.026
		env.volumetric_fog_albedo = Color(0.26, 0.32, 0.40) if not is_boss_sanctum else Color(0.18, 0.34, 0.30)
		env.volumetric_fog_emission = Color(0.04, 0.05, 0.07)
		env.volumetric_fog_anisotropy = 0.55

	# Soft atmospheric depth haze + golden lantern bloom with pale-sprite headroom
	env.fog_enabled = true
	env.fog_light_color = Color(0.14, 0.17, 0.22) if not is_boss_sanctum else Color(0.09, 0.18, 0.20)
	env.fog_density = 0.014 if not is_boss_sanctum else 0.017
	env.glow_enabled = true
	env.glow_intensity = 0.62
	env.glow_bloom = 0.20
	env.glow_hdr_threshold = 1.05
	we.environment = env
	return we


static func spawn_volumetric_beam(
	pos: Vector3,
	beam_color: Color = Color(1.0, 0.72, 0.36, 0.14),
	top_radius: float = 0.35,
	bottom_radius: float = 2.6,
	height_m: float = 6.2,
	tilt_deg: Vector3 = Vector3(12.0, 0.0, -18.0)
) -> MeshInstance3D:
	## Spawns an Octopath-style additive volumetric light shaft (works on both Metal 4.0 and WebGL2!).
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_radius
	cm.bottom_radius = bottom_radius
	cm.height = height_m
	cm.radial_segments = 12
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	mi.position = pos
	mi.rotation_degrees = tilt_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh := ResourceLoader.load("res://shaders/volumetric_light_beam.gdshader") as Shader
	if sh != null:
		var sm := ShaderMaterial.new()
		sm.shader = sh
		sm.set_shader_parameter("beam_color", beam_color)
		mi.material_override = sm
	return mi


static func spawn_horizon_backdrop(
	tex_res_path: String = "res://assets/textures/hd2d/bg_night_horizon.png",
	pos: Vector3 = Vector3(0.0, 7.6, -24.5),
	size_m: Vector2 = Vector2(46.0, 26.0)
) -> MeshInstance3D:
	## Distant misty mountain & moonlit pagoda panorama anchoring the upper diorama horizon.
	var mi := MeshInstance3D.new()
	mi.name = "OctopathHorizonPanorama"
	var qm := QuadMesh.new()
	qm.size = size_m
	mi.mesh = qm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	var tex := load_pixel_texture(tex_res_path)
	if tex != null:
		mat.albedo_texture = tex
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.disable_fog = true
	mi.material_override = mat
	return mi


static func make_pixel_sprite3d(tex_res_path: String, pixel_size: float = 0.0155) -> Sprite3D:
	var sp := Sprite3D.new()
	var tex := load_pixel_texture(tex_res_path)
	if tex != null:
		sp.texture = tex
	sp.pixel_size = pixel_size
	sp.centered = false
	sp.offset = Vector2(-64, 0)
	if tex != null:
		sp.offset = Vector2(-tex.get_width() * 0.5, 0)
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sp.shaded = true
	sp.double_sided = true
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return sp


static func make_warm_lantern_light(
	pos: Vector3,
	color: Color = Color(1.0, 0.72, 0.34),
	energy: float = 3.0,
	range_m: float = 8.4,
	cast_shadows: bool = false
) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.45
	l.shadow_enabled = cast_shadows and (not OS.has_feature("web"))
	if l.shadow_enabled:
		l.shadow_blur = 2.0
	l.light_volumetric_fog_energy = 1.65
	return l
