shader_type canvas_item;
uniform float foot;
uniform float span = 111.0;
uniform float heat = 0.0;
uniform float progress = 0.0;
varying vec2 place;

float grit(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float relief = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	float rough = grit(floor(place / 2.1));
	float tear = grit(floor(place / 5.8));
	float y = (foot - place.y) / span;
	float edge = mix(1.39, -0.26, progress) - (y + 0.17 * tear + 0.07 * rough);
	vec3 coal = mix(vec3(0.062, 0.051, 0.062), vec3(0.24, 0.20, 0.20), relief * 0.82);
	float hot_lip = (1.0 - smoothstep(0.012, 0.12, abs(edge))) * rough;
	coal = mix(coal, vec3(0.64, 0.27, 0.09), hot_lip * 0.36 + heat * 0.17);
	COLOR.rgb = coal;
	COLOR.a *= smoothstep(-0.024, 0.056, edge);
}
