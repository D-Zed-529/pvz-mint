shader_type canvas_item;

void fragment() {
	// Falloff under the arched lintel, keeping the sunlit outer trim.
	float side = abs(UV.x - 0.5);
	float eave = 0.047 + 0.39 * side * side;
	float canopy = smoothstep(eave, eave + 0.062, UV.y) * (1.0 - smoothstep(0.2, 0.325, UV.y));
	float interior = smoothstep(0.027, 0.066, UV.x) * (1.0 - smoothstep(0.60, 0.80, UV.x));
	float shelf = smoothstep(0.405, 0.449, UV.y) * (1.0 - smoothstep(0.48, 0.59, UV.y));
	float skylight = smoothstep(0.14, 0.28, UV.x) * (1.0 - smoothstep(0.32, 0.46, UV.x));
	float shade = interior * (canopy * (0.56 - 0.25 * skylight) + shelf * 0.27);
	float light = dot(COLOR.rgb, vec3(0.27, 0.62, 0.11));
	COLOR.rgb = mix(COLOR.rgb, vec3(0.13, 0.12, 0.065), shade * (0.53 + light * 0.52));
}
