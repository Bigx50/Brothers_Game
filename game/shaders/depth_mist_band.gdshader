shader_type canvas_item;
render_mode unshaded;

// Soft atmospheric aerial-perspective mist band drifting between parallax layers.
uniform vec4 mist_color : source_color = vec4(0.76, 0.86, 0.82, 0.34);
uniform float drift_speed : hint_range(-0.5, 0.5) = 0.035;
uniform float density : hint_range(0.0, 1.0) = 0.85;

void fragment() {
	float t = TIME * drift_speed;
	float w1 = 0.5 + 0.5 * sin((UV.x + t) * 12.566 + sin(UV.y * 4.0) * 0.8);
	float w2 = 0.5 + 0.5 * sin((UV.x * 2.0 - t * 1.4) * 12.566 + 1.9);
	float cloud = mix(0.68, 1.0, w1 * 0.6 + w2 * 0.4);

	// Soft bell curve peaking slightly below center, fading cleanly at top and bottom
	float v_env = smoothstep(0.0, 0.48, UV.y) * smoothstep(1.0, 0.62, UV.y);
	float alpha = mist_color.a * density * v_env * cloud;
	COLOR = vec4(mist_color.rgb, alpha);
}
