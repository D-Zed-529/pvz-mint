shader_type canvas_item;
uniform float immortal_gray = 0.0;
#include "res://ui/shaders/pea_stem.gdshaderinc"
#include "res://ui/shaders/plant_pigment.gdshaderinc"

#include "res://ui/shaders/seed_palette.gdshaderinc"

uniform vec4 tile = vec4(0.0, 0.0, 1.0, 1.0);
uniform float flash = 0.0;
uniform float leaf_grade = 0.0;
uniform vec3 painted_details = vec3(0.0);
uniform int pea_element = 0;
uniform float clock_s = 0.0;
varying vec4 ink;

void vertex() {
	ink = COLOR;
	VERTEX *= STEM_PAD;
}

void fragment() {
	vec2 place = ((UV - tile.xy) / tile.zw - 0.5) * STEM_PAD + 0.5;
	vec2 source = stem_source(place);
	vec2 inside = step(vec2(0.0), source) * step(source, vec2(1.0));
	vec4 paint = texture(TEXTURE, tile.xy + clamp(source, vec2(0.0), vec2(1.0)) * tile.zw);
	vec3 pigment = leaf_grade > 0.0 ? lower_leaf_pigment(paint.rgb, source, leaf_grade) : paint.rgb;
	pigment = plant_hardware_pigment(pigment, source, painted_details);
	pigment = pea_element_pigment_at(pigment, pea_element, source);
	if (melon) { pigment = seed_pigment(pigment); }
	float opacity = paint.a * inside.x * inside.y;
	vec4 body = vec4(pigment, opacity);
	vec4 trim = pea_element_trim(source, pea_element, clock_s, opacity);
	// Use the same occlusion as the seed portrait, even while the stem bends.
	vec4 rendered = pea_element == 3 ? pea_composite(trim, body) : pea_composite(body, trim);
	COLOR = vec4(mix(rendered.rgb * ink.rgb, vec3(1.0), flash), rendered.a * ink.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), immortal_gray);
}
