shader_type canvas_item;

// Keep the painted shadow, transparent silhouette and HUD layering. Only the
// bright portions of an existing status atlas receive the family highlight.
uniform vec3 edge;
void fragment() {
	float light = max(COLOR.r, max(COLOR.g, COLOR.b));
	float glint = smoothstep(0.52, 0.97, light) * 0.21;
	COLOR.rgb += (1.0 - COLOR.rgb) * edge * glint;
}
