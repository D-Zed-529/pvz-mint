shader_type canvas_item;

#include "res://ui/shaders/zombie_palette.gdshaderinc"

uniform bool painted = false;
varying vec4 tint;
uniform vec2 basis_x;
uniform vec2 basis_y;
uniform vec2 sprite_origin;
uniform vec2 crown_limit;
uniform vec2 neck_origin;
uniform float neck_slope;
uniform float taper;
uniform vec2 oval;
uniform bool distal;
uniform bool head_fragment;
varying vec2 portrait_point;

void vertex() {
	tint = COLOR;
	portrait_point = sprite_origin + VERTEX.x * basis_x + VERTEX.y * basis_y;
}

void fragment() {
	float side = portrait_point.x - neck_origin.x;
	float neck = neck_origin.y + neck_slope * side - taper * abs(side);
	bool belongs_to_head = portrait_point.x >= crown_limit.x && portrait_point.x <= crown_limit.y && portrait_point.y <= neck;
	if (oval.x > 0.0) {
		vec2 normalized = (portrait_point - neck_origin + vec2(0.0, oval.y * 0.57)) / oval;
		belongs_to_head = belongs_to_head && dot(normalized, normalized) <= 1.0;
	}
	if (distal) {
		belongs_to_head = portrait_point.x <= neck_origin.x - 0.58 * (portrait_point.y - neck_origin.y) && portrait_point.y < neck_origin.y + 0.08 * (neck_origin.x - portrait_point.x);
	}
	if (belongs_to_head != head_fragment) {
		discard;
	}
	if (painted) {
		COLOR.rgb = zombie_palette(texture(TEXTURE, UV).rgb) * tint.rgb;
	}
}

