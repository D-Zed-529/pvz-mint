shader_type canvas_item;
void fragment() {
	vec4 wood = COLOR;
	float grain = dot(wood.rgb, vec3(0.299, 0.587, 0.114));
	float core = smoothstep(0.075, 0.24, grain) * (1.0 - smoothstep(0.46, 0.67, grain));
	vec3 pale = wood.rgb * 0.65 + vec3(0.48, 0.38, 0.25);
	COLOR = vec4(mix(wood.rgb, pale, core * 0.88), wood.a);
}
