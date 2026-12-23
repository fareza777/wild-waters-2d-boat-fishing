shader_type canvas_item;

// Crisp glassy water surface meniscus (sits BEHIND boat hull so boat is never covered!)
uniform vec4 surface_tint : source_color = vec4(0.18, 0.64, 0.60, 0.72);
uniform vec4 sky_reflect : source_color = vec4(0.88, 0.97, 0.95, 0.65);
uniform vec4 foam_color : source_color = vec4(0.98, 1.0, 0.99, 0.85);
uniform float world_scroll = 0.0;
uniform float wave_amp : hint_range(0.0, 10.0) = 3.2;
uniform float light_strength : hint_range(0.1, 1.5) = 1.0;

void vertex() {
	float x_pos = VERTEX.x + world_scroll;
	float w = sin(x_pos * 0.018 + TIME * 1.9) * wave_amp + cos(x_pos * 0.042 - TIME * 1.4) * (wave_amp * 0.4);
	VERTEX.y += w * (1.0 - UV.y);
}

void fragment() {
	float u_world = UV.x * 20.0 + world_scroll * 0.006;
	float r1 = sin(u_world * 3.4 + TIME * 2.1 + UV.y * 5.0);
	float r2 = cos(u_world * 6.2 - TIME * 1.7 + UV.y * 8.0);
	float ripple = (r1 + r2) * 0.5;

	// Crisp thin watercolor meniscus right at the very top edge (UV.y < 0.14)
	float lip = smoothstep(0.16, 0.0, UV.y + ripple * 0.03) * 0.62;
	float shimmer = smoothstep(0.55, 0.95, ripple) * (1.0 - UV.y) * 0.34 * light_strength;

	vec3 col = mix(sky_reflect.rgb, surface_tint.rgb, smoothstep(0.0, 0.65, UV.y));
	col = mix(col, foam_color.rgb, lip);
	col += vec3(1.0, 0.99, 0.92) * shimmer;

	// Cleanly fades into transparent underwater below so it never looks like a thick solid bar
	float alpha = mix(0.72, 0.0, smoothstep(0.12, 1.0, UV.y));
	COLOR = vec4(col, alpha);
}
