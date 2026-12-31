shader_type canvas_item;
#include "res://ui/shaders/plant_pigment.gdshaderinc"
uniform vec4 tile = vec4(0.0, 0.0, 1.0, 1.0);
uniform float leaf_grade = 0.0;
uniform vec3 painted_details = vec3(0.0);
uniform int pea_element = 0;
uniform float badge_leaf_lift = 0.0;
uniform float badge_side_glint = 0.0;
varying vec4 ink;
void vertex() { ink = COLOR; }
void fragment() {
	vec4 pixel = texture(TEXTURE, UV);
	vec2 local = (UV - tile.xy) / tile.zw;
	vec3 pigment = lower_leaf_pigment(pixel.rgb, local, leaf_grade);
	vec3 painted = plant_hardware_pigment(pigment, local, painted_details);
	painted = pea_element_pigment_at(painted, pea_element, local);
	if (sun_cap) painted = shroom_pigment(painted);
	if (badge_leaf_lift > 0.0) {
		float foliage = smoothstep(0.58, 0.82, local.y) * smoothstep(0.06, 0.24, painted.g - painted.b) * smoothstep(-0.03, 0.14, painted.g - painted.r);
		float shade = 1.0 - smoothstep(0.46, 0.78, dot(painted, vec3(0.3, 0.59, 0.11)));
		painted += vec3(0.085, 0.178, 0.074) * shade * foliage * badge_leaf_lift;
	}
	if (abs(badge_side_glint) > 0.0) {
		float brass = smoothstep(0.04, 0.21, painted.r - painted.b) * smoothstep(0.19, 0.63, painted.g);
		float accent_side = badge_side_glint > 0.0 ? local.x : 1.0 - local.x;
		float subordinate = smoothstep(0.63, 0.87, accent_side) * brass * abs(badge_side_glint);
		painted *= 1.0 - 0.32 * subordinate;
	}
	vec4 body = vec4(painted, pixel.a);
	vec4 trim = pea_element_trim(local, pea_element, 0.0, pixel.a);
	// Fusion effects pass behind the portrait: keep eyes, nozzle and stem readable.
	COLOR = (pea_element == 3 ? pea_composite(trim, body) : pea_composite(body, trim)) * ink;
}
