shader_type canvas_item;

// Atmospheric overcast weather: cool dusk tint, drifting cloud shadows, and delicate rain streaks.
void fragment() {
	vec2 uv = UV;
	float t = TIME;

	// Soft layered cloud shadows drifting gently across the lawn
	float c1 = sin(uv.x * 5.2 + t * 0.22 + sin(uv.y * 3.1 - t * 0.14) * 0.65);
	float c2 = cos(uv.x * 8.4 - uv.y * 4.5 + t * 0.16);
	float cloud = smoothstep(-0.35, 0.95, c1 * 0.58 + c2 * 0.42);
	float shadow_alpha = mix(0.24, 0.36, cloud);

	// Fine diagonal rain streaks (2 subtle parallax layers)
	vec2 r1 = vec2(uv.x * 95.0 + uv.y * 18.0, uv.y * 14.0 - t * 9.5);
	float col1 = fract(sin(floor(r1.x) * 127.1) * 43758.5453);
	float drop1 = smoothstep(0.92, 0.99, fract(r1.y + col1 * 7.3)) * step(0.76, fract(r1.x)) * step(0.55, col1);

	vec2 r2 = vec2(uv.x * 64.0 + uv.y * 12.0 + 13.7, uv.y * 10.0 - t * 6.8);
	float col2 = fract(sin(floor(r2.x) * 269.5) * 21345.1234);
	float drop2 = smoothstep(0.93, 0.99, fract(r2.y + col2 * 5.1)) * step(0.80, fract(r2.x)) * step(0.62, col2);

	float rain = clamp(drop1 * 0.20 + drop2 * 0.14, 0.0, 0.28);

	vec3 base_tint = vec3(0.068, 0.105, 0.168);
	vec3 rain_tint = vec3(0.72, 0.84, 0.94);
	vec3 col = mix(base_tint, rain_tint, rain / max(shadow_alpha + rain, 0.001));
	COLOR = vec4(col, shadow_alpha + rain * 0.45);
}
