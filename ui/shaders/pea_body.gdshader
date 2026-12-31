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

// A face turns inside the painted outline. Only the inner pigment moves,
// so the petal silhouette and its ward continue to share stem_source().
uniform vec4 disc_turn = vec4(0.0);
vec2 disc_source(vec2 p) {
	bool right = forked && p.x > 0.5;
	vec2 center = forked ? (right ? vec2(0.707,0.39) : vec2(0.277,0.285)) : vec2(0.53,0.405);
	vec2 radii = forked ? vec2(0.17,0.18) : vec2(0.307,0.238);
	vec2 turn = right ? disc_turn.zw : disc_turn.xy;
	vec2 ink_point = p;
	for (int j = 0; j < 3; j++) {
		float weight = 1.0 - smoothstep(0.66,1.04,length((ink_point-center)/radii));
		ink_point = p - turn*weight;
	}
	return ink_point;
}

void vertex() {
	ink = COLOR;
	VERTEX *= STEM_PAD;
}

void fragment() {
	vec2 place = ((UV - tile.xy) / tile.zw - 0.5) * STEM_PAD + 0.5;
	vec2 source = stem_source(place);
	if (any(notEqual(disc_turn,vec4(0.0)))) { source = disc_source(source); }
	// Padding lets a moving limb leave the bind rectangle. Once mapped
	// back, both the paint and elemental trim are empty beyond the crop.
	if (any(lessThan(source, vec2(0.0))) || any(greaterThan(source, vec2(1.0)))) { discard; }
	vec4 paint = texture(TEXTURE, tile.xy + source * tile.zw);
	if (paint.a == 0.0 && pea_element == 0) { discard; }
	vec3 pigment = leaf_grade > 0.0 ? lower_leaf_pigment(paint.rgb, source, leaf_grade) : paint.rgb;
	pigment = plant_hardware_pigment(pigment, source, painted_details);
	pigment = pea_element_pigment_at(pigment, pea_element, source);
	if (sun_cap) { pigment = shroom_pigment(pigment); }
	if (melon) { pigment = seed_pigment(pigment); }
	vec4 rendered = vec4(pigment, paint.a);
	if (pea_element != 0) {
		vec4 trim = pea_element_trim(source, pea_element, clock_s, paint.a);
		rendered = pea_element == 3 ? pea_composite(trim, rendered) : pea_composite(rendered, trim);
	}
	COLOR = vec4(mix(rendered.rgb * ink.rgb, vec3(1.0), flash), rendered.a * ink.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), immortal_gray);
}
