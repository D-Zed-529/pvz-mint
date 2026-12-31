shader_type canvas_item;

#include "res://ui/shaders/zombie_palette.gdshaderinc"

// Existing atlas and authored contours stay in place. A one-octave look-up
// quiets colour chatter on the surfaces, but never washes out a drawn edge.
uniform float cutoff : hint_range(0.0, 0.4) = 0.11;
uniform float halo_limit : hint_range(0.0, 1.0) = 0.77;
uniform float interior_weight : hint_range(0.0, 1.0) = 0.72;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 ink = texture(TEXTURE, UV, -0.70);
	vec4 tone = texture(TEXTURE, UV, 0.44);
	vec3 gap = abs(ink.rgb - tone.rgb);
	float structure = max(gap.r, max(gap.g, gap.b));
	float inside = smoothstep(0.73, 0.98, ink.a) * smoothstep(0.70, 0.96, tone.a);
	float polish = (1.0 - smoothstep(0.038, 0.150, structure)) * inside;
	vec3 color = mix(ink.rgb, tone.rgb, polish * interior_weight);
	// Prefer the dark stroke to chromatic pixels left by the old key.
	// Unchanged coverage near the half-alpha edge keeps thin hands/props.
	float chroma = max(color.r, max(color.g, color.b)) - min(color.r, min(color.g, color.b));
	float fringe = smoothstep(0.30, 0.62, chroma) * (1.0 - smoothstep(0.34, 0.87, ink.a));
	float lum = dot(color, vec3(0.299, 0.587, 0.114));
	color = mix(color, vec3(lum) * vec3(0.85, 0.81, 0.80), halo_limit * fringe);
	float coverage = smoothstep(cutoff, 1.0 - cutoff, ink.a);
	COLOR = vec4(mix(zombie_palette(color) * tint.rgb, vec3(1.0), flash), coverage * tint.a);
}
