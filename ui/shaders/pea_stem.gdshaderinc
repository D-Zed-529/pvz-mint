uniform vec4 bend = vec4(0.0);
uniform bool forked = false;
// Crown bone relative to its bind pose: first column minus identity,
// width / height of this crop and pivot height. See MintPeaMotion.port.
uniform vec4 crown_pose = vec4(0.0);
// Front/back height, then the difference between the scaled axes.
uniform vec4 crown_flex = vec4(0.0);
// Optional left limb: anchor.xy, rotation in radians, and reach in normalized atlas space.
uniform vec4 stem_limb = vec4(0.0);
// Leaf fan hinge, top edge and travel. Each blade has a rotation (first
// column minus identity) relative to its own root-bound rest transform.
uniform vec4 leaf_bind = vec4(0.0);
uniform vec4 leaf_axes = vec4(0.0);
const vec2 STEM_PAD = vec2(1.40, 1.58);

vec2 stem_shift(vec2 p) {
	float root = 1.0 - smoothstep(0.53, 0.88, p.y);
	float forward = forked ? smoothstep(0.23, 0.71, p.x) : 1.0;
	vec2 local = vec2(0.0);
	vec2 aspect = vec2(crown_pose.z > 0.0 ? crown_pose.z : 1.0, 1.0);
	if (stem_limb.z != 0.0) {
		vec2 pin = stem_limb.xy;
		float w = stem_limb.w;
		float weight = (1.0 - smoothstep(pin.x - w, pin.x - w * 0.04, p.x)) * (1.0 - smoothstep(pin.y + w * 0.04, pin.y + w * 0.70, p.y));
		float angle = stem_limb.z * weight;
		float s = sin(angle), c = cos(angle);
		vec2 arm = (p - pin) * aspect;
		local = (vec2(c * arm.x - s * arm.y, s * arm.x + c * arm.y) - arm) / aspect;
	}
	if (crown_pose.z > 0.0) {
		vec2 head = (p + local - vec2(0.5, crown_pose.w)) * aspect;
		local += vec2(crown_pose.x * head.x - (crown_pose.y + crown_flex.z) * head.y,
			crown_pose.y * head.x + (crown_pose.x + crown_flex.w) * head.y) * root / aspect;
	}
	vec2 shift = vec2((mix(bend.y, bend.x, forward) + bend.w) * root, (bend.z + mix(crown_flex.y, crown_flex.x, forward)) * root) + local;
	if (leaf_bind.w > 0.0 && p.y > leaf_bind.z) {
		vec2 delta = p - leaf_bind.xy;
		float weight = smoothstep(leaf_bind.z, leaf_bind.z + 0.10, p.y) * smoothstep(0.04, 0.29, abs(delta.x));
		// Pin the grounded inner leaf edges while the outer tips flex.
		float tip = smoothstep(0.325, 0.415, abs(p.x - 0.5));
		weight *= max(tip, 1.0 - smoothstep(0.78, 0.90, p.y));
		vec2 axis = delta.x < 0.0 ? leaf_axes.xy : leaf_axes.zw;
		vec2 arm = delta * aspect;
		vec2 moved = vec2(axis.x * arm.x - axis.y * arm.y, axis.y * arm.x + axis.x * arm.y);
		shift = mix(shift, moved / aspect, weight);
	}
	return shift;
}

#include "res://ui/shaders/scaredy.gdshaderinc"

vec2 stem_source(vec2 point) {
	vec2 p = point;
	for (int i = 0; i < 3; i++) {
		p = point - stem_shift(p);
	}
	if (scaredy_joints.y > 0.0 && p.y < 0.89) { return scaredy_source(p); }
	return p;
}
