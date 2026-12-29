shader_type canvas_item;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float low = min(art.r, min(art.g, art.b));
	float high = max(art.r, max(art.g, art.b));
	float wash = smoothstep(0.72, 0.88, low) * (1.0 - smoothstep(0.09, 0.20, high - low));
	COLOR = vec4(art.rgb * tint.rgb, art.a * tint.a * (1.0 - wash));
}
