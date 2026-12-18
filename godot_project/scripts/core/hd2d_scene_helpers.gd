class_name HD2DSceneHelpers
extends RefCounted
## Shared Blender GLB Loader + HD2D-MAT-01 Matte Pixel Enforcer + Pixel Sprite3D Builder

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
					# HD2D-MAT-01: Strictly matte >= 0.96 roughness, near-zero specular, nearest pixel filtering!
					sm.roughness = maxf(0.96, sm.roughness)
					sm.metallic = 0.0
					sm.metallic_specular = 0.02
					sm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
					if sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA or "Leaf" in sm.resource_name:
						sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
						sm.alpha_scissor_threshold = 0.45
						sm.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.set_surface_override_material(s, sm)
	for child in node.get_children():
		enforce_matte_nearest_recursive(child)


static func load_pixel_texture(res_path: String) -> Texture2D:
	# HD2D-EXPORT-IO-01: Load imported Texture2D from res:// .pck (never Image.load_from_file on globalize_path!)
	var tex := ResourceLoader.load(res_path) as Texture2D
	if tex == null:
		push_warning("HD2DSceneHelpers: failed to ResourceLoader.load texture %s" % res_path)
	return tex


static func make_matte_ground_material(tex_res_path: String, uv_repeat: Vector3 = Vector3(12, 12, 1)) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var tex := load_pixel_texture(tex_res_path)
	if tex != null:
		mat.albedo_texture = tex
	mat.roughness = 0.98
	mat.metallic = 0.0
	mat.metallic_specular = 0.02
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.uv1_scale = uv_repeat
	return mat


static func build_hd2d_environment(is_boss_sanctum: bool = false) -> WorldEnvironment:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.08, 0.09, 0.11) if not is_boss_sanctum else Color(0.05, 0.08, 0.10)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.30, 0.32, 0.36) if not is_boss_sanctum else Color(0.22, 0.28, 0.32)
	env.ambient_light_energy = 0.48 if not is_boss_sanctum else 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.94 if not is_boss_sanctum else 0.96

	# Gurney Gamut Mask: restrain cold blue oversaturation so vermilion lanterns & crimson robes pop as 10% accents!
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.04
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 0.68 if not is_boss_sanctum else 0.78

	# Soft atmospheric depth haze + restrained bloom headroom (prevents pale sprite washout)
	env.fog_enabled = true
	env.fog_light_color = Color(0.18, 0.20, 0.24) if not is_boss_sanctum else Color(0.12, 0.20, 0.22)
	env.fog_density = 0.015 if not is_boss_sanctum else 0.018
	env.glow_enabled = true
	env.glow_intensity = 0.56
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 1.08
	we.environment = env
	return we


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


static func make_warm_lantern_light(pos: Vector3, color: Color = Color(1.0, 0.76, 0.38), energy: float = 2.6, range_m: float = 7.5) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	return l
