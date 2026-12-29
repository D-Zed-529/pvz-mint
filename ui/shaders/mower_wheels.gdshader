shader_type canvas_item;

uniform float wheel_angle;

vec3 hub_sample(vec2 pixel, vec2 center, vec2 radius, float angle) {
	vec2 local = (pixel - center) / radius;
	float circular_edge = length(local);
	if (circular_edge >= 1.0) return vec3(pixel, 0.0);
	float c = cos(angle);
	float s = sin(angle);
	vec2 rolled = vec2(c * local.x + s * local.y, -s * local.x + c * local.y);
	return vec3(center + rolled * radius, 1.0 - smoothstep(0.78, 1.0, circular_edge));
}

void fragment() {
	vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
	vec3 rear = hub_sample(pixel, vec2(107.0, 194.0), vec2(14.0, 13.0), wheel_angle);
	vec3 front = hub_sample(pixel, vec2(230.0, 194.0), vec2(14.0, 13.0), wheel_angle * 1.27);
	COLOR = mix(COLOR, texture(TEXTURE, rear.xy * TEXTURE_PIXEL_SIZE), rear.z);
	COLOR = mix(COLOR, texture(TEXTURE, front.xy * TEXTURE_PIXEL_SIZE), front.z);
}

