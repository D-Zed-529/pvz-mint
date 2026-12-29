shader_type canvas_item;
uniform float immortal_gray = 0.0;

// Amplify the painted notch locally; never rescale the full body or cut the eye.
uniform vec2 notch_px;
uniform float flash = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 delta = UV / TEXTURE_PIXEL_SIZE - notch_px;
	float rim = 1.0 - smoothstep(0.68, 1.0, length(delta / vec2(76.0, 65.0)));
	vec4 chip = texture(TEXTURE, UV - delta * TEXTURE_PIXEL_SIZE * (0.53 * rim));
	COLOR = vec4(mix(chip.rgb * tint.rgb, vec3(1.0), flash), chip.a * tint.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), immortal_gray);
}
