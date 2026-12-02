shader_type canvas_item;
// Subtle top-weighted highland breeze vertex sway for Stage 1 bamboo, ferns, and cloth banners.

uniform float sway_speed : hint_range(0.1, 8.0) = 1.6;
uniform float sway_strength : hint_range(0.0, 48.0) = 10.0;
uniform float phase_scale : hint_range(0.001, 0.05) = 0.006;

void vertex() {
	float height_weight = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = sin(TIME * sway_speed + VERTEX.x * phase_scale) * sway_strength * height_weight * height_weight;
	VERTEX.x += sway;
}
