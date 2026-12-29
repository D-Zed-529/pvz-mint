shader_type canvas_item;
render_mode unshaded;

uniform float reveal : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float page = UV.x + 0.055 * (UV.y - 0.5);
	float edge = mix(-0.075, 1.075, reveal);
	COLOR.a *= smoothstep(edge - 0.027, edge + 0.027, page);
}
