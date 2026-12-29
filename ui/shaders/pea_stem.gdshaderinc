uniform vec4 bend = vec4(0.0);
uniform bool forked = false;
// Optional left limb: anchor.xy, rotation in radians, and reach in normalized atlas space.
uniform vec4 stem_limb = vec4(0.0);
const vec2 STEM_PAD = vec2(1.40, 1.58);

vec2 stem_shift(vec2 p) {
	float root = 1.0 - smoothstep(0.53, 0.88, p.y);
	float forward = forked ? smoothstep(0.30, 0.62, p.x) : 1.0;
	vec2 local = vec2(0.0);
	if (stem_limb.z != 0.0) {
		vec2 pin = stem_limb.xy;
		float w = stem_limb.w;
		float weight = (1.0 - smoothstep(pin.x - w, pin.x - w * 0.04, p.x)) * (1.0 - smoothstep(pin.y + w * 0.04, pin.y + w * 0.70, p.y));
		float angle = stem_limb.z * weight;
		float s = sin(angle), c = cos(angle);
		vec2 arm = p - pin;
		local = vec2(c * arm.x - s * arm.y, s * arm.x + c * arm.y) - arm;
	}
	return vec2((mix(bend.y, bend.x, forward) + bend.w) * root, bend.z * root) + local;
}

vec2 stem_source(vec2 point) {
	vec2 p = point;
	for (int i = 0; i < 3; i++) {
		p = point - stem_shift(p);
	}
	return p;
}
