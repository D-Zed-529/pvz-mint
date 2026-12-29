shader_type canvas_item;
uniform float foot;
uniform float span;
uniform float progress;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 cell = floor(world / 3.0);
	float grain = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	float edge = (foot - world.y) / span + grain * 0.18 - mix(1.6, -0.25, progress);
	vec3 soot = vec3(0.063, 0.051, 0.069) + grain * 0.045;
	COLOR.rgb = mix(soot, vec3(0.91, 0.37, 0.075), smoothstep(-0.08, 0.0, edge) * grain);
	COLOR.a *= 1.0 - smoothstep(-0.015, 0.01, edge);
}
