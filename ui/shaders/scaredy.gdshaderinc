// The upright mushroom is skinned in three connected bands. Invert the
// affine cap first, then the folding cheek and stalk, leaving the foot fixed.
// See ScaredyRig.skin for the matching forward map used by eyes and spores.
uniform vec4 scaredy_joints = vec4(0.0); // cap x/y, cheek y, tube extension
uniform vec4 scaredy_axes = vec4(0.0); // normalized cap basis (w, x), (y, z)

vec2 scaredy_source(vec2 p) {
	vec4 j = scaredy_joints;
	vec4 axes = scaredy_axes;
	float dx = (p.x - j.x) / axes.w;
	float edge = j.y + axes.x * dx;
	vec2 uv;
	if (p.y < edge) {
		float dy = (p.y-edge) / (axes.z-axes.y*axes.x/axes.w);
		uv = vec2(0.62 + dx - axes.y*dy/axes.w, 0.49 + dy);
	} else if (p.y < j.z) {
		uv = vec2(0.62 + dx, mix(0.49, 0.69, (p.y-edge)/(j.z-edge)));
	} else {
		float t = (p.y-j.z)/(0.89-j.z);
		uv = vec2(0.62 + (p.x-mix(j.x,0.62,t))/mix(axes.w,1.0,t), mix(0.69, 0.89, t));
	}
	if (uv.x > 0.807) {
		uv.x = 0.807 + (uv.x-0.807)/mix(1.0, j.w, smoothstep(0.415, 0.443, uv.y));
	}
	return uv;
}
