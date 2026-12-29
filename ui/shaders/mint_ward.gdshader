shader_type canvas_item;
uniform float immortal_gray = 0.0;
#include "res://ui/shaders/pea_stem.gdshaderinc"

uniform vec4 tile = vec4(0.0, 0.0, 1.0, 1.0);
uniform float clock_ms = 0.0;
uniform float strength = 1.0;
uniform bool shaped = false;

varying float opacity;

void vertex() {
	opacity = COLOR.a;
	if (shaped) { VERTEX *= STEM_PAD; }
}

float silhouette(sampler2D atlas, vec2 uv) {
	if (shaped) {
		vec2 place = ((uv - tile.xy) / tile.zw - 0.5) * STEM_PAD + 0.5;
		uv = tile.xy + stem_source(place) * tile.zw;
	}
	vec2 inside = step(tile.xy, uv) * step(uv, tile.xy + tile.zw);
	return texture(atlas, clamp(uv, tile.xy, tile.xy + tile.zw)).a * inside.x * inside.y;
}

void fragment() {
	float ink = silhouette(TEXTURE, UV);
	vec2 edge_width = max(fwidth(UV) * 1.85, TEXTURE_PIXEL_SIZE);
	float neighbor = min(min(silhouette(TEXTURE, UV + vec2(edge_width.x, 0.0)), silhouette(TEXTURE, UV - vec2(edge_width.x, 0.0))),
		min(silhouette(TEXTURE, UV + vec2(0.0, edge_width.y)), silhouette(TEXTURE, UV - vec2(0.0, edge_width.y))));
	float edge = smoothstep(0.03, 0.7, ink - neighbor) * smoothstep(0.26, 0.77, ink);
	vec2 local = (UV - tile.xy) / tile.zw;
	float crest = 0.5 + 0.5 * cos(clock_ms * 0.0081 + local.x * 4.3 - local.y * 5.2);
	vec3 frost = mix(vec3(0.43, 0.94, 0.77), vec3(0.98, 1.0, 0.95), smoothstep(0.16, 0.88, crest));
	COLOR = vec4(frost, edge * mix(0.52, 0.98, crest) * strength * opacity);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), immortal_gray);
}
