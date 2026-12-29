shader_type canvas_item;
render_mode unshaded;

uniform float left_extent = 47.0;
uniform float right_extent = 103.0;

void fragment() {
	vec4 plate = COLOR;
	float front = UV.x < 0.5 ? left_extent : right_extent;
	// The advancing edge is uneven across the width, rather than a crop wipe.
	front += 2.2 * sin(UV.x * 177.0 + 0.6) + 1.9 * sin(UV.x * 96.0);
	float coverage = 1.0 - smoothstep(front - 2.9, front + 1.6, UV.y * 286.0);
	COLOR = vec4(plate.rgb, plate.a * coverage);
}
