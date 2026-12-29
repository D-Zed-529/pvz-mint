shader_type canvas_item;
render_mode unshaded;

// One position per leaf; all bursts on this batch share the (pausable) battle clock.
uniform float now_s = 0.0;
uniform float life_s = 0.48;
void vertex() {
	float age = now_s - INSTANCE_CUSTOM.x;
	if (age < 0.0 || age >= life_s) {
		VERTEX = vec2(0.0);
	} else {
		float direction = radians(mix(-73.0, 73.0, INSTANCE_CUSTOM.y));
		float v = mix(42.0, 125.0, INSTANCE_CUSTOM.z);
		float spin = radians(mix(-220.0, 202.0, INSTANCE_CUSTOM.w)) * age;
		float c = cos(spin), s = sin(spin);
		float size = mix(0.18, 0.33, fract(INSTANCE_CUSTOM.y * 3.1 + INSTANCE_CUSTOM.w));
		VERTEX = mat2(vec2(c,s),vec2(-s,c)) * VERTEX * size;
		VERTEX += vec2(sin(direction), -cos(direction)) * v * age;
		VERTEX.y += 137.5 * age * age;
	}
}
