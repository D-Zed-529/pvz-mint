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

vec3 silhouette(vec2 uv) {
	if (shaped) {
		vec2 place = ((uv - tile.xy) / tile.zw - 0.5) * STEM_PAD + 0.5;
		uv = tile.xy + stem_source(place) * tile.zw;
	}
	vec2 inside = step(tile.xy, uv) * step(uv, tile.xy + tile.zw);
	return vec3(clamp(uv, tile.xy, tile.xy + tile.zw), inside.x * inside.y);
}

void fragment() {
	vec2 edge_width = max(fwidth(UV) * 1.85, TEXTURE_PIXEL_SIZE);
	vec3 center = silhouette(UV);
	vec3 right = silhouette(UV + vec2(edge_width.x, 0.0));
	vec3 left = silhouette(UV - vec2(edge_width.x, 0.0));
	vec3 down = silhouette(UV + vec2(0.0, edge_width.y));
	vec3 up = silhouette(UV - vec2(0.0, edge_width.y));
	float ink = texture(TEXTURE, center.xy).a * center.z;
	float neighbor = min(
		min(texture(TEXTURE, right.xy).a * right.z, texture(TEXTURE, left.xy).a * left.z),
		min(texture(TEXTURE, down.xy).a * down.z, texture(TEXTURE, up.xy).a * up.z));
	float edge = smoothstep(0.03, 0.7, ink - neighbor) * smoothstep(0.26, 0.77, ink);
	vec2 local = (UV - tile.xy) / tile.zw;
	float crest = 0.5 + 0.5 * cos(clock_ms * 0.0081 + local.x * 4.3 - local.y * 5.2);
	vec3 frost = mix(vec3(0.43, 0.94, 0.77), vec3(0.98, 1.0, 0.95), smoothstep(0.16, 0.88, crest));
	COLOR = vec4(frost, edge * mix(0.52, 0.98, crest) * strength * opacity);
	COLOR.rgb = mix(COLOR.rgb, vec3(dot(COLOR.rgb, vec3(0.299, 0.587, 0.114))), immortal_gray);
}
