shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec4 paint = COLOR;
	float luma = dot(paint.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec2 place = UV;
	float plaster = smoothstep(0.37, 0.52, place.x) * (1.0 - smoothstep(0.74, 0.84, place.x));
	plaster *= smoothstep(0.01, 0.12, place.y) * (1.0 - smoothstep(0.51, 0.71, place.y));
	plaster *= smoothstep(0.10, 0.34, paint.r - paint.b) * smoothstep(0.35, 0.68, luma);
	// The lantern stays warm against the softer wall and the still-dark entry.
	float lamp = 1.0 - smoothstep(0.025, 0.103, length((place - vec2(0.518, 0.285)) * vec2(1.25, 1.0)));
	float glare = plaster * (1.0 - 0.92 * lamp);
	vec3 surface = mix(paint.rgb, vec3(luma) * vec3(1.09, 1.02, 0.95), glare * 0.23);
	surface *= 1.0 - glare * 0.12;
	float lawn = smoothstep(0.78, 0.845, place.x) * smoothstep(0.015, 0.16, paint.g - paint.r);
	float paving = 0.50 + (place.x - 0.805) * 0.48;
	float verge = smoothstep(paving - 0.15, paving - 0.015, place.y);
	vec3 moss = mix(surface * vec3(0.84, 0.91, 0.96), vec3(luma * 0.82, luma * 0.94, luma * 0.65), 0.18);
	COLOR = vec4(mix(surface, moss, lawn * (0.34 + 0.62 * verge)), paint.a);
}
