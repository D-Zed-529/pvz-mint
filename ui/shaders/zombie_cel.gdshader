shader_type canvas_item;

#include "res://ui/shaders/zombie_palette.gdshaderinc"

uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform bool small_cel = false;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	// The small walk, bite and exit reels have soft ink even at native
	// resolution. Restore local contrast inside, never expand the alpha.
	if (small_cel) {
		vec2 offset = TEXTURE_PIXEL_SIZE * vec2(1.7, 1.25);
		vec4 a = texture(TEXTURE, UV + offset);
		vec4 b = texture(TEXTURE, UV - offset);
		vec3 detail = paint.rgb - 0.5 * (a.rgb + b.rgb);
		paint.rgb = clamp(paint.rgb + 0.62 * detail * a.a * b.a, 0.0, 1.0);
	}
	COLOR = vec4(mix(zombie_palette(paint.rgb) * tint.rgb, vec3(1.0), flash), paint.a * tint.a);
}
