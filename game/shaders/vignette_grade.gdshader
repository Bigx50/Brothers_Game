shader_type canvas_item;
render_mode unshaded;

// Painterly golden-hour edge vignette framing the combat lane without obscuring HUD readability.
uniform vec4 vignette_color : source_color = vec4(0.04, 0.09, 0.11, 0.38);
uniform float inner_radius : hint_range(0.2, 0.9) = 0.54;
uniform float outer_radius : hint_range(0.5, 1.4) = 1.08;

void fragment() {
	vec2 centered = (UV - vec2(0.5, 0.48)) * vec2(1.25, 1.0);
	float dist = length(centered);
	float vig = smoothstep(inner_radius, outer_radius, dist);
	COLOR = vec4(vignette_color.rgb, vignette_color.a * vig);
}
