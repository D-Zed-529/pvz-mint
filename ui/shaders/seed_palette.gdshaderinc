// One palette for cards, placement previews and independently posed plants.
uniform vec4 dark_tone : source_color;
uniform vec4 light_tone : source_color;
uniform bool melon = false;
uniform bool alloy = false;
uniform int shared_palette = 0;

vec3 seed_pigment(vec3 pixel) {
	float mineral = smoothstep(0.025, 0.25, pixel.r - pixel.b);
	float value = clamp(dot(pixel.rgb, vec3(0.31, 0.58, 0.11)) * 1.23, 0.0, 1.0);
	if (melon) {
		float saturation = max(pixel.r, max(pixel.g, pixel.b)) - min(pixel.r, min(pixel.g, pixel.b));
		mineral = smoothstep(0.035, 0.22, saturation);
	}
	vec3 palette = mix(dark_tone.rgb, light_tone.rgb, value);
	float painted_value = dot(pixel.rgb, vec3(0.30, 0.58, 0.12));
	if (shared_palette == 1) { palette = plant_ice_palette(painted_value); }
	else if (shared_palette == 2) { palette = plant_ember_palette(painted_value); }
	if (alloy) {
		// Graphite mids, bronze trim, a narrow pale metal glint on the painted high points.
		vec3 steel = mix(dark_tone.rgb, vec3(0.48, 0.50, 0.52), smoothstep(0.04, 0.59, value));
		steel = mix(steel, light_tone.rgb, smoothstep(0.52, 0.88, value) * 0.86);
		steel = mix(steel, vec3(1.0, 0.945, 0.77), smoothstep(0.81, 0.99, value) * 0.80);
		palette = steel;
	}
	return mix(pixel, palette, mineral);
}
