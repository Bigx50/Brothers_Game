shader_type canvas_item;
render_mode blend_add, unshaded;

// Volumetric additive golden-hour god-rays streaming diagonally through the bamboo canopy.
uniform vec4 ray_color : source_color = vec4(1.0, 0.86, 0.52, 0.22);
uniform float ray_angle : hint_range(-1.2, 1.2) = -0.38;
uniform float ray_speed : hint_range(0.0, 2.0) = 0.26;

void fragment() {
	float t = TIME * ray_speed;
	float diag = UV.x + UV.y * ray_angle;

	// Layered soft volumetric shafts with organic width variation
	float s1 = pow(0.5 + 0.5 * sin(diag * 19.0 + sin(t * 0.9) * 0.6), 4.0);
	float s2 = pow(0.5 + 0.5 * sin(diag * 31.0 - t * 0.55 + 1.4), 5.0);
	float s3 = pow(0.5 + 0.5 * sin(diag * 11.5 + t * 0.35 + 2.8), 3.0);

	float shimmer = 0.82 + 0.18 * sin(UV.y * 9.0 - t * 2.1 + UV.x * 5.0);
	float rays = (s1 * 0.52 + s2 * 0.30 + s3 * 0.36) * shimmer;

	// Strongest near upper-right canopy, fading gently toward lower foreground
	float vertical_fade = smoothstep(0.0, 0.14, UV.y) * pow(clamp(1.0 - UV.y * 0.88, 0.0, 1.0), 1.35);
	float horiz_bias = smoothstep(0.02, 0.24, UV.x) * smoothstep(1.0, 0.84, UV.x);

	float intensity = rays * vertical_fade * (0.45 + 0.55 * horiz_bias);
	COLOR = vec4(ray_color.rgb * intensity, ray_color.a * intensity);
}
