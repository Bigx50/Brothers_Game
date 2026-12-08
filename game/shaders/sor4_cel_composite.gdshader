shader_type canvas_item;
render_mode unshaded;

// Unified Streets of Rage 4 Comic Cel shader for CanvasGroup cutout rigs.
// Composites all articulated body parts & equipped weapons into one seamless silhouette:
//   - Bold #1E1918 outer comic ink outline (zero internal limb seams)
//   - Hard 2-tone cel shadow ramp + subtle comic halftone dots
//   - Stage-tinted golden-hour top-right rim light
//   - Crisp white impact flash, pulsing #FF4D4D telegraph rim, and wakeup invuln blink

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform vec4 outline_color : source_color = vec4(0.118, 0.098, 0.094, 1.0);
uniform float outline_width : hint_range(0.0, 6.0) = 2.6;
uniform vec4 rim_color : source_color = vec4(1.0, 0.902, 0.60, 0.72);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.45;
uniform float cel_shadow_strength : hint_range(0.0, 0.45) = 0.14;
uniform float halftone_strength : hint_range(0.0, 0.25) = 0.07;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform float telegraph_amount : hint_range(0.0, 1.0) = 0.0;
uniform float invuln_blink : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = textureLod(screen_texture, SCREEN_UV, 0.0);
	if (c.a > 0.0001) {
		c.rgb /= c.a;
	}

	vec2 px = SCREEN_PIXEL_SIZE * outline_width;
	float n_a = 0.0;
	n_a = max(n_a, textureLod(screen_texture, SCREEN_UV + vec2(px.x, 0.0), 0.0).a);
	n_a = max(n_a, textureLod(screen_texture, SCREEN_UV + vec2(-px.x, 0.0), 0.0).a);
	n_a = max(n_a, textureLod(screen_texture, SCREEN_UV + vec2(0.0, px.y), 0.0).a);
	n_a = max(n_a, textureLod(screen_texture, SCREEN_UV + vec2(0.0, -px.y), 0.0).a);
	n_a = max(n_a, textureLod(screen_texture, SCREEN_UV + vec2(px.x * 0.72, px.y * 0.72), 0.0).a);
	n_a = max(n_a, textureLod(screen_texture, SCREEN_UV + vec2(-px.x * 0.72, px.y * 0.72), 0.0).a);
	n_a = max(n_a, textureLod(screen_texture, SCREEN_UV + vec2(px.x * 0.72, -px.y * 0.72), 0.0).a);
	n_a = max(n_a, textureLod(screen_texture, SCREEN_UV + vec2(-px.x * 0.72, -px.y * 0.72), 0.0).a);

	vec4 out_col = c;
	if (c.a < 0.12 && n_a > 0.22) {
		out_col = vec4(outline_color.rgb, outline_color.a * smoothstep(0.18, 0.55, n_a));
	} else if (c.a >= 0.12) {
		// Top-right warm golden-hour rim light on silhouette edges facing the sun
		float top_right_empty = 1.0 - textureLod(screen_texture, SCREEN_UV + vec2(px.x * 1.1, -px.y * 1.4), 0.0).a;
		float rim_mask = smoothstep(0.35, 0.85, top_right_empty) * rim_strength;
		out_col.rgb = mix(out_col.rgb, rim_color.rgb, rim_mask * rim_color.a);

		// Lower-left hard 2-tone cel shadow + subtle comic halftone screen dots
		float bot_left_empty = 1.0 - textureLod(screen_texture, SCREEN_UV + vec2(-px.x * 1.6, px.y * 1.8), 0.0).a;
		float lum = dot(out_col.rgb, vec3(0.299, 0.587, 0.114));
		float shade_band = smoothstep(0.25, 0.85, bot_left_empty) * step(0.16, lum);
		vec2 cell_uv = fract(FRAGCOORD.xy * 0.24) - 0.5;
		float dot_mask = step(length(cell_uv), 0.30) * halftone_strength;
		out_col.rgb *= (1.0 - shade_band * (cel_shadow_strength + dot_mask));

		// Red enemy/boss telegraph rim pulse (#FF4D4D)
		if (telegraph_amount > 0.01) {
			float pulse = 0.55 + 0.45 * sin(TIME * 26.0);
			float edge_ring = smoothstep(0.15, 0.85, 1.0 - textureLod(screen_texture, SCREEN_UV + vec2(0.0, -px.y * 1.5), 0.0).a);
			out_col.rgb = mix(out_col.rgb, vec3(1.0, 0.30, 0.30), telegraph_amount * (0.34 + 0.42 * edge_ring) * pulse);
		}

		// Crisp 0.08s pure white hit-impact flash
		if (flash_amount > 0.01) {
			out_col.rgb = mix(out_col.rgb, vec3(1.0, 0.99, 0.96), flash_amount);
		}

		// Wakeup i-frame visibility blink
		if (invuln_blink > 0.5) {
			float blink = step(0.0, sin(TIME * 38.0));
			out_col.a *= mix(0.34, 1.0, blink);
		}
	}

	COLOR = out_col;
}
