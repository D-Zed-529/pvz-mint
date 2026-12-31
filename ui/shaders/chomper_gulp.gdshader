shader_type canvas_item;
// Coordinates in the upright swallowing cel, relative to its atlas crop.
// Follow the painted S-curve; leave the head and the rooted leaves alone.
uniform vec4 tile;
uniform float travel;
uniform bool fork = false;
uniform float flash;
uniform float immortal_gray;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 p = (UV - tile.xy) / tile.zw;
	float spine = 0.267 + 1.85 * (p.y - 0.65) * (p.y - 0.65);
	float lump = 1.0 - smoothstep(0.0, 0.094, abs(p.y - mix(0.50, 0.79, travel)));
	lump *= sin(3.141593 * travel) * smoothstep(0.49, 0.55, p.y) * (1.0 - smoothstep(0.73, 0.8, p.y));
	if (fork) {
		// Detached stem UVs run from the cheek to the shared leaves.
		spine = 0.38 - 0.15 * cos((p.y - 0.33) * 11.0);
		lump = (1.0 - smoothstep(0.0, 0.18, abs(p.y - mix(0.16, 0.86, travel)))) * sin(3.141593 * travel);
	} else {
		lump *= 1.0 - smoothstep(0.096, 0.15, abs(p.x - spine));
	}
	p.x = spine + (p.x - spine) / (1.0 + 0.72 * lump);
	vec4 texel = texture(TEXTURE, tile.xy + p * tile.zw);
	COLOR = vec4(mix(texel.rgb * tint.rgb, vec3(1.0), flash), texel.a * tint.a);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), immortal_gray);
}
