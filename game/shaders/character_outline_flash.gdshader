shader_type canvas_item;
// BROTHERS comic ink outline (2.5px #1E1918), warm top rim highlight,
// enemy/boss red telegraph rim pulse, and 0.08s crisp white impact hit-flash.

uniform vec4 outline_color : source_color = vec4(0.118, 0.098, 0.094, 1.0);
uniform float outline_width : hint_range(0.0, 6.0) = 2.5;
uniform vec4 rim_color : source_color = vec4(1.0, 0.902, 0.6, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.22;
uniform vec4 telegraph_color : source_color = vec4(1.0, 0.302, 0.302, 1.0);
uniform float telegraph_amount : hint_range(0.0, 1.0) = 0.0;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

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
		// Crisp comic ink outline; pulses bright red when enemy/boss telegraph is active
		vec3 edge_rgb = mix(outline_color.rgb, telegraph_color.rgb, telegraph_amount * 0.85);
		out_col = vec4(edge_rgb, neighbor_alpha * outline_color.a);
	} else if (tex.a >= 0.1) {
		// Subtle warm golden top-edge rim highlight for separation against dark bamboo
		float above_alpha = texture(TEXTURE, UV + vec2(0.0, -TEXTURE_PIXEL_SIZE.y * 2.0)).a;
		float top_rim = clamp(tex.a - above_alpha, 0.0, 1.0) * rim_strength;
		out_col.rgb = mix(out_col.rgb, rim_color.rgb, top_rim);
		// Telegraph tint on body during heavy attack windup
		out_col.rgb = mix(out_col.rgb, telegraph_color.rgb, telegraph_amount * 0.32);
		// Impact white flash override
		out_col.rgb = mix(out_col.rgb, vec3(1.0, 1.0, 1.0), flash_amount);
	}

	COLOR = out_col * COLOR;
}
