shader_type canvas_item;

// Lightweight 2D sine-wave tail-swim vertex shader + natural morphs + Mystery Underwater Silhouette reveal
uniform float swim_speed : hint_range(0.5, 22.0) = 4.2;
uniform float swim_amp : hint_range(0.0, 20.0) = 6.5;
uniform float phase_offset = 0.0;
uniform vec4 species_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform int morph_mode = 0; // 0=Natural, 1=Albino, 2=Melanistic, 3=Golden, 4=Deep-Glow
uniform float reveal_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 silhouette_color : source_color = vec4(0.04, 0.17, 0.23, 1.0);
uniform float surge_flash : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float tail_weight = pow(clamp(1.0 - UV.x, 0.0, 1.0), 1.55);
	float wave = sin(TIME * swim_speed - UV.x * 7.2 + phase_offset);
	VERTEX.y += wave * swim_amp * tail_weight;
	VERTEX.x += cos(TIME * swim_speed - UV.x * 6.0 + phase_offset) * (swim_amp * 0.18) * tail_weight;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.04) {
		discard;
	}

	vec3 col = tex.rgb * species_tint.rgb;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	if (morph_mode == 1) {
		col = mix(vec3(lum), vec3(1.0, 0.96, 0.92), 0.72) * 1.08;
	} else if (morph_mode == 2) {
		col = mix(col * 0.24, vec3(0.08, 0.11, 0.16), 0.48) + vec3(pow(lum, 2.2) * 0.18);
	} else if (morph_mode == 3) {
		float glint = 0.08 * sin(TIME * 3.2 + UV.x * 10.0);
		col = vec3(lum * 1.28 + 0.18 + glint, lum * 1.02 + 0.08 + glint * 0.6, lum * 0.34);
	} else if (morph_mode == 4) {
		float pulse = 0.5 + 0.5 * sin(TIME * 3.8 + UV.x * 8.0 + phase_offset);
		vec3 bio = vec3(0.14, 0.88, 0.96) * (0.28 + 0.25 * pulse) * smoothstep(0.25, 0.85, lum);
		col = col * vec3(0.55, 0.85, 1.05) + bio;
	}

	// Atmospheric mystery silhouette underwater (keeps size & shape readable without spoiling species!)
	float rev = clamp(reveal_amount, 0.0, 1.0);
	vec3 shadow = silhouette_color.rgb * (0.85 + 0.25 * lum);
	// Subtle mysterious shimmer for rare Golden or Deep-Glow morphs even as a shadow
	if (morph_mode == 3) {
		float sh = 0.5 + 0.5 * sin(TIME * 2.8 + phase_offset);
		shadow = mix(shadow, vec3(0.58, 0.46, 0.16), 0.24 * sh * (1.0 - rev));
	} else if (morph_mode == 4) {
		float sh = 0.5 + 0.5 * sin(TIME * 3.2 + phase_offset);
		shadow = mix(shadow, vec3(0.12, 0.62, 0.72), 0.32 * sh * (1.0 - rev));
	}

	vec3 final_rgb = mix(shadow, col, rev);
	// Brief warm coral-white highlight pulse while surging/fighting
	final_rgb = mix(final_rgb, vec3(1.0, 0.68, 0.52), surge_flash * 0.32);

	float alpha_mult = mix(0.76, 1.0, smoothstep(0.0, 0.45, rev));
	COLOR = vec4(final_rgb, tex.a * species_tint.a * alpha_mult);
}
