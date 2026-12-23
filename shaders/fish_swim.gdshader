shader_type canvas_item;

// Lightweight 2D sine-wave tail-swim vertex shader + species tint + natural morphs + underwater depth silhouette
uniform float swim_speed : hint_range(0.5, 20.0) = 4.2;
uniform float swim_amp : hint_range(0.0, 18.0) = 6.5;
uniform float phase_offset = 0.0;
uniform vec4 species_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform int morph_mode = 0; // 0=Natural, 1=Albino, 2=Melanistic, 3=Golden, 4=Deep-Glow
uniform float reveal_amount : hint_range(0.0, 1.0) = 1.0;
uniform vec4 silhouette_color : source_color = vec4(0.04, 0.14, 0.19, 1.0);

void vertex() {
	// Fish sprites face RIGHT (UV.x = 1.0 is nose, UV.x = 0.0 is tail)
	float tail_weight = pow(clamp(1.0 - UV.x, 0.0, 1.0), 1.55);
	float wave = sin(TIME * swim_speed - UV.x * 7.2 + phase_offset);
	VERTEX.y += wave * swim_amp * tail_weight;
	// Subtle body flex compression along X near tail
	VERTEX.x += cos(TIME * swim_speed - UV.x * 6.0 + phase_offset) * (swim_amp * 0.18) * tail_weight;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.03) {
		discard;
	}

	vec3 col = tex.rgb * species_tint.rgb;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));

	if (morph_mode == 1) {
		// Albino: pale ivory-pearlescent scales with warm blush undertones
		col = mix(vec3(lum), vec3(1.0, 0.96, 0.92), 0.72) * 1.08;
	} else if (morph_mode == 2) {
		// Melanistic: sleek deep obsidian-slate sheen with subtle specular rim
		col = mix(col * 0.24, vec3(0.08, 0.11, 0.16), 0.48) + vec3(pow(lum, 2.2) * 0.18);
	} else if (morph_mode == 3) {
		// Golden Morph: luminous sunlit gold & warm amber scales
		float glint = 0.08 * sin(TIME * 3.2 + UV.x * 10.0);
		col = vec3(lum * 1.28 + 0.18 + glint, lum * 1.02 + 0.08 + glint * 0.6, lum * 0.34);
	} else if (morph_mode == 4) {
		// Deep-Glow: natural marine cyan-emerald bioluminescent shimmer
		float pulse = 0.5 + 0.5 * sin(TIME * 3.8 + UV.x * 8.0 + phase_offset);
		vec3 bio = vec3(0.14, 0.88, 0.96) * (0.28 + 0.25 * pulse) * smoothstep(0.25, 0.85, lum);
		col = col * vec3(0.55, 0.85, 1.05) + bio;
	}

	// Blend between underwater silhouette and full painted gouache detail
	vec3 final_rgb = mix(silhouette_color.rgb, col, clamp(reveal_amount, 0.0, 1.0));
	COLOR = vec4(final_rgb, tex.a * species_tint.a);
}
