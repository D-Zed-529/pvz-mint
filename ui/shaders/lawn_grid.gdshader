shader_type canvas_item;

uniform vec2 board = vec2(9.0, 5.0);
uniform vec4 terrain_uv = vec4(0.175, 0.225, 0.655, 0.735);
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 field_uv = (UV - terrain_uv.xy) / terrain_uv.zw;
	vec2 field = field_uv * board;
	vec2 cell = fract(field);
	float alternate = mod(floor(field.x) + floor(field.y), 2.0);
	float seam = min(cell.y, 1.0 - cell.y);
	vec4 terrain = texture(TEXTURE, UV);
	// Keep lanes obvious and columns gently suggested, without a table of dark outlines.
	vec3 shade = mix(vec3(1.01, 1.014, 0.99), vec3(0.948, 0.966, 0.91), alternate);
	float tufts = sin(field.x * 53.0 + sin(field.y * 6.0) * 3.0) * 0.003;
	terrain.rgb *= shade * (0.988 + tufts + 0.012 * smoothstep(0.0, 0.05, seam));
	vec2 border = min(field_uv, 1.0 - field_uv) * vec2(855.0, 450.0);
	float edge = smoothstep(0.0, 18.0, min(border.x, border.y));
	COLOR = vec4(terrain.rgb * tint.rgb, terrain.a * edge * tint.a);
}
