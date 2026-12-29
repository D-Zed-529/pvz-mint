shader_type canvas_item;

uniform vec2 crown;
uniform vec2 radius;
uniform vec3 glint : source_color;
uniform float pulse;
varying vec2 local;

void vertex() {
	local = (VERTEX - crown) / radius;
}

void fragment() {
	float mask = 1.0 - smoothstep(0.65, 1.06, length(local));
	float shine = 1.0 - smoothstep(0.0, 0.38, abs(local.x + local.y * 0.38 - 0.32 + pulse * 0.90));
	float light = 0.08 + mask * (0.19 + 0.45 * shine);
	COLOR.rgb = mix(COLOR.rgb, glint, light * pulse);
}
