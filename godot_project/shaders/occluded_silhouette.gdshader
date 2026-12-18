shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled;

// HD2D-CAM-01: Warm Golden Silhouette Rim when 2D pixel traveler passes behind a solid 3D wall!
uniform sampler2D sprite_tex : source_color, filter_nearest;
uniform vec4 rim_color : source_color = vec4(0.96, 0.74, 0.28, 0.72);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(sprite_tex, UV);
	if (tex.a < 0.25 || rim_strength < 0.02) {
		discard;
	}
	vec2 px = vec2(1.0) / vec2(textureSize(sprite_tex, 0));
	float nb = texture(sprite_tex, UV + vec2(px.x, 0.0)).a
		+ texture(sprite_tex, UV - vec2(px.x, 0.0)).a
		+ texture(sprite_tex, UV + vec2(0.0, px.y)).a
		+ texture(sprite_tex, UV - vec2(0.0, px.y)).a;
	float is_edge = step(nb, 3.6);
	ALBEDO = rim_color.rgb;
	ALPHA = rim_color.a * rim_strength * (0.28 + 0.72 * is_edge);
}
