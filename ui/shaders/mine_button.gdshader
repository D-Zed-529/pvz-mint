shader_type canvas_item;
uniform float immortal_gray = 0.0;

uniform float charge;
uniform float flash;
varying vec2 button;

void vertex() {
	// Buried pose: lamp centre relative to the cropped, centred sprite.
	button = (VERTEX - vec2(14.0, -138.0)) / vec2(118.0, 101.0);
}

void fragment() {
	float light = (1.0 - smoothstep(0.47, 1.0, length(button))) * charge;
	float core = 1.0 - smoothstep(0.06, 0.64, length(button + vec2(0.16, 0.24)));
	COLOR.rgb += light * vec3(0.83, 0.18 + core * 0.55, 0.05 + core * 0.24);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), flash);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), immortal_gray);
}
