shader_type canvas_item;

// Animated 2D water surface ribbon with ripples, sunlit reflection glints, and foam shimmer
uniform vec4 surface_tint : source_color = vec4(0.22, 0.66, 0.62, 0.88);
uniform vec4 sky_reflect : source_color = vec4(0.86, 0.96, 0.94, 0.75);
uniform vec4 foam_color : source_color = vec4(0.95, 0.99, 0.98, 0.85);
uniform float world_scroll = 0.0;
uniform float wave_amp : hint_range(0.0, 12.0) = 4.2;
uniform float light_strength : hint_range(0.1, 1.5) = 1.0;

void vertex() {
	float x_pos = VERTEX.x + world_scroll;
	float w = sin(x_pos * 0.022 + TIME * 2.1) * wave_amp + cos(x_pos * 0.048 - TIME * 1.6) * (wave_amp * 0.45);
	// Only displace the top edge of the surface ribbon
	VERTEX.y += w * (1.0 - UV.y);
}

void fragment() {
	float u_world = UV.x * 24.0 + world_scroll * 0.008;
	float r1 = sin(u_world * 3.1 + TIME * 2.4 + UV.y * 6.0);
	float r2 = cos(u_world * 5.7 - TIME * 1.9 + UV.y * 10.0);
	float ripple = (r1 + r2) * 0.5;

	// Specular sunlit highlights near top surface
	float shimmer = smoothstep(0.55, 0.96, ripple) * (1.0 - UV.y) * 0.48 * light_strength;
	// Crisp watercolor foam line along the top lip
	float foam = smoothstep(0.18, 0.0, UV.y + ripple * 0.04) * 0.72;

	vec3 col = mix(sky_reflect.rgb, surface_tint.rgb, smoothstep(0.0, 0.85, UV.y));
	col = mix(col, foam_color.rgb, foam);
	col += vec3(0.98, 0.99, 0.94) * shimmer;

	float alpha = mix(0.92, 0.25, smoothstep(0.25, 1.0, UV.y));
	COLOR = vec4(col, alpha);
}
