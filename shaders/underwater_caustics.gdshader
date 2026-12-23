shader_type canvas_item;

// Rich storybook underwater depth gradient with soft wide diagonal god rays & organic caustics
uniform vec4 water_top : source_color = vec4(0.16, 0.63, 0.58, 0.96);
uniform vec4 water_deep : source_color = vec4(0.04, 0.18, 0.25, 0.99);
uniform vec4 ray_color : source_color = vec4(0.88, 0.99, 0.95, 1.0);
uniform float world_scroll = 0.0;
uniform float ray_intensity : hint_range(0.0, 1.2) = 0.45;
uniform float quality_level : hint_range(0.0, 2.0) = 2.0;

void fragment() {
	float depth = clamp(UV.y, 0.0, 1.0);
	// Warm luminous upper teal fading smoothly into tranquil deep blue-teal
	vec3 mid_col = mix(water_top.rgb, water_deep.rgb, 0.42) * vec3(0.95, 1.04, 1.06);
	vec3 base = depth < 0.45
		? mix(water_top.rgb, mid_col, depth / 0.45)
		: mix(mid_col, water_deep.rgb, pow((depth - 0.45) / 0.55, 0.9));

	// Wide, gentle diagonal sunlit shafts (world-locked smoothly)
	float x_coord = UV.x * 7.5 + world_scroll * 0.0022;
	float slant = x_coord - depth * 1.65;
	float ray1 = pow(0.5 + 0.5 * sin(slant * 2.1 + TIME * 0.35), 2.6);
	float ray2 = pow(0.5 + 0.5 * sin(slant * 3.7 - TIME * 0.28 + 1.7), 3.4);
	float depth_fade = smoothstep(0.0, 0.08, depth) * (1.0 - smoothstep(0.12, 0.88, depth));
	float rays = (ray1 * 0.65 + ray2 * 0.35) * depth_fade;

	// Soft dappled shallow caustics near surface
	float caustics = 0.0;
	if (quality_level > 0.5) {
		float cx = x_coord * 4.5;
		float c1 = sin(cx * 2.2 + TIME * 1.1 + sin(depth * 9.0 - TIME * 0.9));
		float c2 = cos(cx * 3.1 - TIME * 0.85 + depth * 12.0);
		caustics = smoothstep(0.52, 0.98, (c1 * c2) * 0.5 + 0.5) * (1.0 - smoothstep(0.0, 0.35, depth)) * 0.22;
	}

	// Subtle sunlit glow right underneath surface
	float top_glow = (1.0 - smoothstep(0.0, 0.14, depth)) * 0.14 * ray_intensity;
	vec3 final_col = base + ray_color.rgb * (rays * 0.20 + caustics + top_glow) * ray_intensity;
	COLOR = vec4(final_col, 1.0);
}
