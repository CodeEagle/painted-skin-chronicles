shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

// Octopath-style Glowing Boost & Active Turn Rune Circle
uniform vec4 ring_color : source_color = vec4(0.96, 0.72, 0.26, 0.9);
uniform float boost_level : hint_range(0.0, 3.0) = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float outer = smoothstep(0.96, 0.88, r) * smoothstep(0.76, 0.84, r);
	float inner = smoothstep(0.64, 0.58, r) * smoothstep(0.50, 0.55, r);
	float runes = 0.55 + 0.45 * sin(ang * 12.0 + TIME * (2.5 + boost_level * 2.0));
	float core_glow = smoothstep(0.85, 0.0, r) * (0.14 + boost_level * 0.16);
	float mask = clamp((outer + inner * runes) * (0.75 + boost_level * 0.22) + core_glow, 0.0, 1.0);
	ALBEDO = ring_color.rgb * (1.2 + boost_level * 0.45);
	ALPHA = mask * ring_color.a;
}
