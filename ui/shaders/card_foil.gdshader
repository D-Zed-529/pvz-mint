shader_type canvas_item;

uniform vec4 atlas_region;
uniform vec3 light_tone;
uniform float frequency = 0.14;
uniform float intensity = 0.1;
uniform bool fine_trim = false;
uniform bool shelf_label = false;
uniform float corner_quiet = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 local = (UV - atlas_region.xy) / atlas_region.zw;
	vec2 rim_distance = min(local, 1.0 - local);
	vec2 sample_uv = UV;
	if (shelf_label) {
		// Open up the name and coin band without moving the outside corners.
		float upper = smoothstep(0.44, 0.61, local.y) * (1.0 - smoothstep(0.62, 0.75, local.y));
		float lower = smoothstep(0.75, 0.89, local.y) * (1.0 - smoothstep(0.89, 1.0, local.y));
		sample_uv.y += (0.033 * upper - 0.037 * lower) * atlas_region.w;
	}
	float corner = 0.0;
	if (fine_trim) {
		// Keep the outside bevel and draw the leaf and metal inlays nearer it.
		vec2 offset = max(vec2(0.0), rim_distance - 0.025);
		vec2 warp = offset * (1.0 - smoothstep(vec2(0.09), vec2(0.44), rim_distance));
		sample_uv += sign(0.5 - local) * warp * 0.46 * atlas_region.zw;
		corner = 1.0 - smoothstep(0.08, 0.28, length(rim_distance));
	}
	vec4 art = texture(TEXTURE, sample_uv);
	art.rgb *= 1.0 - corner * 0.21;
	float edged = (1.0 - smoothstep(0.026, 0.16, rim_distance.x)) * (1.0 - smoothstep(0.08, 0.26, rim_distance.y));
	art.rgb *= 1.0 - corner_quiet * edged * 0.64;
	if (shelf_label) {
		// A 121-unit shelf card is only ~97 pixels wide in the compact view.
		// Attenuate the bright inlays, not the portrait, type or coin on top.
		float compact = smoothstep(1.0 / 147.0, 1.0 / 97.0, fwidth(local.x));
		float gilding = 1.0 - smoothstep(0.06, 0.27, length(rim_distance));
		float label = smoothstep(0.57, 0.66, local.y) * (1.0 - smoothstep(0.85, 0.92, local.y));
		art.rgb *= 1.0 - compact * (0.13 * gilding + 0.11 * label);
	}
	float rim = 1.0 - smoothstep(0.045, 0.17, min(rim_distance.x, rim_distance.y));
	float center = fract(TIME * frequency) * 1.8 - 0.4;
	float gleam = (1.0 - smoothstep(0.01, 0.12, abs(local.x + 0.35 * local.y - center))) * rim * (1.0 - corner_quiet * edged);
	COLOR = vec4((art.rgb + light_tone * gleam * intensity) * tint.rgb, art.a * tint.a);
}

