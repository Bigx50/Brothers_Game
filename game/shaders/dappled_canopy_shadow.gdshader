shader_type canvas_item;
render_mode unshaded;

// Drifting, wind-swayed bamboo canopy dappled shadows projected across the dirt trail.
uniform vec4 shadow_tint : source_color = vec4(0.06, 0.14, 0.12, 0.28);
uniform float wind_speed : hint_range(0.0, 2.0) = 0.42;
uniform float pattern_scale : hint_range(1.0, 20.0) = 6.5;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// Elongated diagonal canopy frond shadows drifting softly in highland wind
	vec2 uv = UV * vec2(pattern_scale * 2.8, pattern_scale * 1.15);
	float t = TIME * wind_speed;
	vec2 sway1 = vec2(sin(t + uv.y * 0.7) * 0.28, cos(t * 0.8 + uv.x * 0.4) * 0.12);
	vec2 p1 = vec2(uv.x + uv.y * 0.55, uv.y * 1.35) + sway1;
	vec2 p2 = vec2(uv.x * 1.8 - uv.y * 0.35, uv.y * 2.1) - sway1 * 0.65;

	float n1 = value_noise(p1);
	float n2 = value_noise(p2);
	float dapple = smoothstep(0.36, 0.72, n1 * 0.65 + n2 * 0.35);

	// Softly fade near very top and bottom edges of the ground plane
	float edge_fade = smoothstep(0.02, 0.16, UV.y) * smoothstep(1.0, 0.88, UV.y);
	// Slightly denser shade near the upper tree-line edge, more open light along the center trail
	float tree_edge_bias = mix(1.15, 0.72, smoothstep(0.10, 0.62, UV.y));

	COLOR = vec4(shadow_tint.rgb, shadow_tint.a * dapple * edge_fade * tree_edge_bias);
}
