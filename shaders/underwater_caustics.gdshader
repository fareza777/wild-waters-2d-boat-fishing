shader_type canvas_item;

// Crystal-clear layered underwater volume with swaying sunlit god rays and caustic webs
uniform vec4 water_top : source_color = vec4(0.18, 0.61, 0.55, 0.94);
uniform vec4 water_deep : source_color = vec4(0.05, 0.22, 0.26, 0.98);
uniform vec4 ray_color : source_color = vec4(0.86, 0.98, 0.94, 1.0);
uniform float world_scroll = 0.0;
uniform float ray_intensity : hint_range(0.0, 1.2) = 0.52;
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;

void fragment() {
	float depth = clamp(UV.y, 0.0, 1.0);
	vec3 base = mix(water_top.rgb, water_deep.rgb, pow(depth, 0.82));

	float x_coord = UV.x * 16.0 + world_scroll * 0.0045;
	// Slanted underwater god rays
	float slant = x_coord - depth * 2.2;
	float ray1 = pow(0.5 + 0.5 * sin(slant * 2.4 + TIME * 0.55), 3.0);
	float ray2 = pow(0.5 + 0.5 * sin(slant * 4.3 - TIME * 0.42 + 1.4), 4.0);
	float rays = (ray1 * 0.65 + ray2 * 0.35) * (1.0 - smoothstep(0.05, 0.92, depth));

	// Dancing shallow caustic light web
	float caustics = 0.0;
	if (quality_level > 0.5) {
		float c1 = sin(x_coord * 7.5 + TIME * 1.8 + sin(depth * 14.0 - TIME * 1.2));
		float c2 = cos(x_coord * 11.0 - TIME * 1.4 + depth * 18.0);
		caustics = smoothstep(0.55, 0.98, (c1 * c2) * 0.5 + 0.5) * (1.0 - smoothstep(0.0, 0.48, depth)) * 0.28;
	}

	vec3 final_col = base + ray_color.rgb * (rays * 0.26 + caustics) * ray_intensity;
	COLOR = vec4(final_col, mix(0.90, 0.99, depth));
}
