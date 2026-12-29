shader_type canvas_item;
render_mode unshaded;

uniform vec4 lamp : source_color;
uniform vec4 rim_ink : source_color;
uniform float phase : hint_range(0.0, 1.0);
uniform float sweep_angle;

void fragment() {
	vec2 tile = (UV - 0.5) * 2.0;
	float radius = length(tile);
	float wave = mix(0.28, 0.85, smoothstep(0.0, 0.69, phase));
	float distance_to_wave = abs(radius - wave);
	float halo = 1.0 - smoothstep(0.025, 0.16, distance_to_wave);
	float rim = 1.0 - smoothstep(0.012, 0.040, distance_to_wave);
	float rays = smoothstep(0.14, 0.90, cos(atan(tile.y, tile.x) * 6.0 + sweep_angle + phase * 1.1));
	float center = exp(-4.2 * radius * radius) * (1.0 - smoothstep(0.65, 0.99, radius));
	float envelope = smoothstep(0.0, 0.13, phase) * (1.0 - smoothstep(0.40, 1.0, phase));
	float edge_ink = (1.0 - smoothstep(0.008, 0.055, abs(radius - wave - 0.055))) * 0.66;
	vec3 tone = mix(lamp.rgb, rim_ink.rgb, edge_ink);
	tone = mix(tone, vec3(1.0, 0.93, 0.78), rim * (0.15 + 0.34 * rays));
	COLOR = vec4(tone, lamp.a * envelope * (center * 0.34 + halo * 0.29 + rim * (0.15 + 0.32 * rays) + edge_ink * 0.34));
}
