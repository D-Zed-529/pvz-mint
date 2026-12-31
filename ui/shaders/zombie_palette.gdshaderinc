// Street puppets are the reference. Grade painted RGB before a hit flash or
// status tint. Restrict the hue calculation to the yellow–green sector.
vec3 zombie_palette(vec3 paint) {
	float value = dot(paint, vec3(0.299, 0.587, 0.114));
	float high = max(paint.r, paint.g);
	float spread = max(high - paint.b, 0.001);
	float yellow_green = (paint.g - paint.r) / spread;
	float sat = spread / max(high, 0.001);
	// Leave saturated gear, warm leather, whites and silver outside the mask.
	float skin = smoothstep(-0.53, -0.38, yellow_green) * (1.0 - smoothstep(0.47, 0.77, yellow_green));
	skin *= smoothstep(0.06, 0.15, sat) * (1.0 - smoothstep(0.375, 0.49, sat));
	skin *= smoothstep(0.15, 0.38, high) * (1.0 - smoothstep(0.78, 0.92, high));
	vec3 olive = value * vec3(0.94, 1.03, 0.815);
	vec3 color = mix(paint, olive, 0.84 * skin);
	// A common dark pen, without drawing seams around moving limbs.
	float pen = 1.0 - smoothstep(0.07, 0.24, value);
	color = mix(color, color * 0.64 + vec3(0.030, 0.021, 0.018), pen);
	return clamp(color + 0.038 * (smoothstep(0.24, 0.72, value) - value), 0.0, 1.0);
}
