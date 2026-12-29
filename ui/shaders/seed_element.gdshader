shader_type canvas_item;
uniform float immortal_gray = 0.0;
#include "res://ui/shaders/plant_pigment.gdshaderinc"
#include "res://ui/shaders/seed_palette.gdshaderinc"
uniform float flash = 0.0;

varying vec4 ink_tint;
void vertex() {
	ink_tint = COLOR;
}
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	vec3 surface = seed_pigment(pixel.rgb) * ink_tint.rgb;
	COLOR = vec4(mix(surface, vec3(1.0), flash), pixel.a * ink_tint.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), immortal_gray);
}
