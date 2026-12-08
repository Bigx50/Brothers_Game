shader_type canvas_item;
// BROTHERS comic ink outline (2.5px #1E1918), warm top rim highlight,
// enemy/boss red telegraph rim pulse, white impact hit-flash, and wakeup invuln blink.

uniform vec4 outline_color : source_color = vec4(0.118, 0.098, 0.094, 1.0);
uniform float outline_width : hint_range(0.0, 6.0) = 2.5;
uniform vec4 rim_color : source_color = vec4(1.0, 0.902, 0.6, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.24;
uniform vec4 telegraph_color : source_color = vec4(1.0, 0.302, 0.302, 1.0);
uniform float telegraph_amount : hint_range(0.0, 1.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float invuln_blink : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * outline_width;

	float neighbor_alpha = 0.0;
	neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
	neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
	neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
	neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, px.y) * 0.707).a);
	neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(-px.x, px.y) * 0.707).a);
	neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(px.x, -px.y) * 0.707).a);
	neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, UV + vec2(-px.x, -px.y) * 0.707).a);

	vec4 out_col = tex;
	if (tex.a < 0.1 && neighbor_alpha > 0.1) {
		vec3 edge_rgb = mix(outline_color.rgb, telegraph_color.rgb, telegraph_amount * 0.88);
		out_col = vec4(edge_rgb, neighbor_alpha * outline_color.a);
	} else if (tex.a >= 0.1) {
		float above_alpha = texture(TEXTURE, UV + vec2(0.0, -TEXTURE_PIXEL_SIZE.y * 2.0)).a;
		float top_rim = clamp(tex.a - above_alpha, 0.0, 1.0) * rim_strength;
		out_col.rgb = mix(out_col.rgb, rim_color.rgb, top_rim);
		out_col.rgb = mix(out_col.rgb, telegraph_color.rgb, telegraph_amount * 0.34);
		out_col.rgb = mix(out_col.rgb, vec3(1.0, 1.0, 1.0), flash_amount);
	}

	// Crisp arcade wakeup i-frame flicker (Streets of Rage 2 style)
	if (invuln_blink > 0.01 && out_col.a > 0.05) {
		float pulse = step(0.0, sin(TIME * 38.0));
		out_col.a *= mix(1.0, 0.35 + 0.65 * pulse, invuln_blink);
		out_col.rgb = mix(out_col.rgb, vec3(1.0, 0.96, 0.84), invuln_blink * (1.0 - pulse) * 0.25);
	}

	COLOR = out_col * COLOR;
}
