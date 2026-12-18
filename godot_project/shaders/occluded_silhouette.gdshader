shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled;

// LUDUS-HARNESS v6.8 (HD2D-OCCLUDE-01): True GPU Depth-Tested Behind-Wall Silhouette Outline
// Automatically renders a crisp glowing pixel outline + translucent silhouette ONLY where
// the 2D character sprite is physically occluded behind ANY 3D wall, bridge parapet, pillar,
// roof, or tree — identical on Desktop Metal 4.0 (Reverse-Z) AND WebAssembly WebGL2 (Standard-Z)!

uniform sampler2D sprite_tex : source_color, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 atlas_rect = vec4(0.0, 0.0, 1.0, 1.0); // (u0, v0, du, dv) normalized AtlasTexture rect
uniform vec4 rim_color : source_color = vec4(1.0, 0.80, 0.32, 0.92);
uniform float fill_alpha : hint_range(0.0, 0.6) = 0.24;
uniform float flip_x = 0.0;
uniform float outline_px : hint_range(1.0, 4.0) = 2.0;

void vertex() {
	// Fixed-Y billboard matching HD2DAnimatedActor (keeps upright sprite aligned with camera horizontally)
	vec3 world_pos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	vec3 to_cam = cam_pos - world_pos;
	to_cam.y = 0.0;
	if (length(to_cam) < 0.0001) {
		to_cam = vec3(0.0, 0.0, 1.0);
	} else {
		to_cam = normalize(to_cam);
	}
	vec3 up = vec3(0.0, 1.0, 0.0);
	vec3 right = normalize(cross(up, to_cam));
	vec3 scale_v = vec3(
		length(MODEL_MATRIX[0].xyz),
		length(MODEL_MATRIX[1].xyz),
		length(MODEL_MATRIX[2].xyz)
	);
	mat4 bb_model = mat4(
		vec4(right * scale_v.x, 0.0),
		vec4(up * scale_v.y, 0.0),
		vec4(to_cam * scale_v.z, 0.0),
		vec4(world_pos, 1.0)
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * bb_model;
}

float sample_cell_alpha(vec2 local_uv) {
	if (local_uv.x < 0.0 || local_uv.x > 1.0 || local_uv.y < 0.0 || local_uv.y > 1.0) {
		return 0.0;
	}
	float lx = mix(local_uv.x, 1.0 - local_uv.x, step(0.5, flip_x));
	vec2 auv = atlas_rect.xy + vec2(lx, local_uv.y) * atlas_rect.zw;
	return texture(sprite_tex, auv).a;
}

void fragment() {
	// 1. Cross-renderer (Forward+ Reverse-Z & WebGL2 Compatibility Standard-Z) linear depth test
	float raw_depth = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	float ndc_z = raw_depth * 2.0 - 1.0;
#else
	float ndc_z = raw_depth;
#endif
	vec4 scene_view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, ndc_z, 1.0);
	float scene_dist = -scene_view.z / max(0.0001, scene_view.w);
	float frag_dist = -VERTEX.z;

	// Only render silhouette pixels strictly BEHIND an opaque 3D occluder!
	if (frag_dist <= scene_dist + 0.14) {
		discard;
	}

	// 2. Sample current live 8-direction animation frame + 8-neighbor crisp pixel outline
	float a_center = sample_cell_alpha(UV);
	vec2 tex_sz = vec2(textureSize(sprite_tex, 0));
	vec2 cell_px = max(vec2(1.0), tex_sz * atlas_rect.zw);
	vec2 step_uv = vec2(outline_px) / cell_px;

	float nb_max = max(
		max(sample_cell_alpha(UV + vec2(step_uv.x, 0.0)), sample_cell_alpha(UV - vec2(step_uv.x, 0.0))),
		max(sample_cell_alpha(UV + vec2(0.0, step_uv.y)), sample_cell_alpha(UV - vec2(0.0, step_uv.y)))
	);
	float nb_min = min(
		min(sample_cell_alpha(UV + vec2(step_uv.x, 0.0)), sample_cell_alpha(UV - vec2(step_uv.x, 0.0))),
		min(sample_cell_alpha(UV + vec2(0.0, step_uv.y)), sample_cell_alpha(UV - vec2(0.0, step_uv.y)))
	);
	float diag_max = max(
		max(sample_cell_alpha(UV + vec2(step_uv.x, step_uv.y)), sample_cell_alpha(UV - vec2(step_uv.x, step_uv.y))),
		max(sample_cell_alpha(UV + vec2(step_uv.x, -step_uv.y)), sample_cell_alpha(UV + vec2(-step_uv.x, step_uv.y)))
	);
	nb_max = max(nb_max, diag_max);

	bool is_outer_outline = (a_center < 0.25 && nb_max >= 0.35);
	bool is_inner_outline = (a_center >= 0.25 && nb_min < 0.35);
	if (!is_outer_outline && !is_inner_outline && a_center < 0.25) {
		discard;
	}

	if (is_outer_outline || is_inner_outline) {
		ALBEDO = rim_color.rgb * 1.45;
		ALPHA = rim_color.a;
	} else {
		ALBEDO = rim_color.rgb * 0.72;
		ALPHA = rim_color.a * fill_alpha;
	}
}
