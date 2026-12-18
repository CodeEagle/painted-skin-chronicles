shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Crisp pixel-stepped HD-2D misty stream shader with warm lantern reflection shimmer
uniform vec4 deep_color : source_color = vec4(0.11, 0.19, 0.25, 0.92);
uniform vec4 foam_color : source_color = vec4(0.46, 0.68, 0.72, 0.95);
uniform float pixel_steps = 48.0;

void fragment() {
	vec2 puv = floor(UV * pixel_steps) / pixel_steps;
	float wave = sin(puv.x * 26.0 + TIME * 2.2) * cos(puv.y * 18.0 - TIME * 1.5);
	float crest = smoothstep(0.55, 0.85, wave);
	ALBEDO = mix(deep_color.rgb, foam_color.rgb, crest * 0.48);
	ROUGHNESS = 0.92;
	SPECULAR = 0.08;
	ALPHA = deep_color.a;
}
