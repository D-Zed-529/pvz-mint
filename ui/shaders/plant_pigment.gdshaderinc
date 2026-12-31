// Only the violet paint belongs to the cap. Keep the original eye whites,
// dark ink, pale stalk and highlights through every pose and animation.
uniform bool sun_cap = false;
vec3 shroom_pigment(vec3 paint) {
	float violet = min(paint.r, paint.b) - paint.g;
	float mask = smoothstep(0.013, 0.082, violet);
	float light = dot(paint, vec3(0.44, 0.31, 0.25));
	vec3 amber = mix(vec3(0.25, 0.085, 0.019), vec3(0.80, 0.315, 0.022), smoothstep(0.075, 0.285, light));
	vec3 honey = mix(vec3(1.0, 0.645, 0.028), vec3(1.0, 0.91, 0.22), smoothstep(0.37, 0.72, light));
	vec3 cap = mix(amber, honey, smoothstep(0.25, 0.49, light));
	cap = mix(cap, vec3(1.0, 0.994, 0.80), smoothstep(0.70, 0.94, light));
	return mix(paint, cap, mask);
}

/* Darker, cooler ground foliage separates green plants from the warm lawn.
 * The authored values, muzzle, and alpha remain in place. */
vec3 lower_leaf_pigment(vec3 color, vec2 spot, float amount) {
	float foliage = smoothstep(0.69, 0.91, spot.y) * smoothstep(0.07, 0.27, color.g - color.b);
	vec3 glaze = color * vec3(0.66, 0.76, 0.94) + vec3(0.0, 0.016, 0.044);
	return mix(color, glaze, foliage * amount);
}

/* Shared material palette for Ice Pea and Cold Star. Texture values still
 * control each species' brushwork and silhouette. */
vec3 plant_ice_palette(float value) {
	vec3 shade = mix(vec3(0.113, 0.281, 0.403), vec3(0.475, 0.795, 0.902), smoothstep(0.045, 0.83, value));
	return mix(shade, vec3(0.744, 0.89, 0.96), smoothstep(0.77, 1.0, value) * 0.48);
}

/* Warm red for Fire Pea and Fire Star. Highlights stay warm without
 * flattening the red mids into an orange wash. */
vec3 plant_ember_palette(float value) {
	// Lower-value painted edges stay red. Only the raised, lit interior
	// passes through warm amber into a restrained yellow-gold core.
	vec3 rim = mix(vec3(0.245, 0.044, 0.052), vec3(0.86, 0.181, 0.14), smoothstep(0.045, 0.81, value));
	vec3 core = mix(vec3(0.94, 0.37, 0.08), vec3(1.0, 0.78, 0.30), smoothstep(0.57, 0.92, value));
	return mix(rim, core, smoothstep(0.60, 0.84, value));
}

/* Fire Pea carries a softer red skin and broad yellow inner light. The
 * separate fire-star path keeps the approved red rim and gold facets. */
vec3 pea_ember_palette(float value) {
	vec3 rim = mix(vec3(0.292, 0.078, 0.070), vec3(0.90, 0.258, 0.185), smoothstep(0.045, 0.81, value));
	vec3 core = mix(vec3(0.965, 0.48, 0.10), vec3(1.0, 0.82, 0.33), smoothstep(0.49, 0.89, value));
	return mix(rim, core, smoothstep(0.53, 0.79, value));
}

/* Preserve pupils, whites, outline and the metallic passages of
 * multi-barrel portraits. */
vec3 pea_element_pigment_at(vec3 paint, int element, vec2 spot) {
	if (element == 0) { return paint; }
	float yellow_green = smoothstep(0.028, 0.23, paint.g - paint.b)
		* smoothstep(-0.29, -0.025, paint.g - paint.r);
	float value = dot(paint, vec3(0.30, 0.58, 0.12));
	// Navy-blue Pea base, keeping cold-star's separate palette untouched.
	vec3 shade = mix(vec3(0.075,0.176,0.346),vec3(0.29,0.55,0.79),smoothstep(0.055,0.81,value));
	shade = mix(shade,vec3(0.72,0.89,0.98),smoothstep(0.72,1.0,value)*0.56);
	if (element == 2) {
		shade = pea_ember_palette(value);
	} else if (element == 3) {
		// Luminous split Ice-Cyan (back/left) -> Violet fusion seam -> Flame-Orange-Gold (front/muzzle)
		// Keeps eyes, helmet, and triple barrels bright and readable even on dark seed cards.
		float lift = clamp(value * 1.16 + 0.06, 0.0, 1.0);
		vec3 frost = mix(vec3(0.14, 0.52, 0.82), vec3(0.46, 0.86, 1.0), smoothstep(0.06, 0.78, lift));
		frost = mix(frost, vec3(0.86, 0.98, 1.0), smoothstep(0.68, 1.0, lift) * 0.62);
		vec3 blaze = pea_ember_palette(lift);
		float split = smoothstep(0.24, 0.76, spot.x * 0.78 + (1.0 - spot.y) * 0.22);
		float seam = 4.0 * split * (1.0 - split);
		vec3 fusion = mix(frost, blaze, split);
		vec3 plasma = mix(vec3(0.58, 0.30, 0.88), vec3(0.96, 0.72, 1.0), smoothstep(0.35, 0.92, lift));
		shade = mix(fusion, plasma, seam * 0.34);
	}
	return mix(paint, shade, yellow_green);
}

vec3 pea_element_pigment(vec3 paint, int element) {
	return pea_element_pigment_at(paint, element, vec2(0.5, 0.5));
}

float plant_painted_mask(vec2 point, vec4 oval) {
	return 1.0 - smoothstep(0.53, 1.0, length((point - oval.xy) / oval.zw));
}

vec3 plant_hardware_pigment(vec3 ink, vec2 at, vec3 detail) {
	if (detail.z < 0.5) { return ink; }
	if (detail.z > 2.5) {
		float leaf = plant_painted_mask(at, vec4(0.640, 0.608, 0.145, 0.105));
		float green = smoothstep(-0.065, 0.14, ink.g - ink.r) * smoothstep(0.09, 0.30, ink.g - ink.b);
		return mix(ink, ink * vec3(0.68, 0.85, 0.93), leaf * green * detail.x);
	}
	float cap;
	float barrel;
	if (detail.z < 1.5) {
		cap = max(plant_painted_mask(at, vec4(0.575, 0.091, 0.153, 0.106)),
			max(plant_painted_mask(at, vec4(0.757, 0.354, 0.152, 0.104)), plant_painted_mask(at, vec4(0.682, 0.610, 0.148, 0.105))));
		barrel = max(plant_painted_mask(at, vec4(0.739, 0.204, 0.073, 0.072)),
			max(plant_painted_mask(at, vec4(0.935, 0.465, 0.074, 0.070)), plant_painted_mask(at, vec4(0.847, 0.705, 0.068, 0.071))));
	} else {
		cap = max(plant_painted_mask(at, vec4(0.398, 0.147, 0.256, 0.145)),
			max(plant_painted_mask(at, vec4(0.197, 0.503, 0.210, 0.139)), plant_painted_mask(at, vec4(0.733, 0.526, 0.199, 0.135))));
		barrel = max(plant_painted_mask(at, vec4(0.723, 0.275, 0.110, 0.108)),
			max(plant_painted_mask(at, vec4(0.399, 0.583, 0.098, 0.107)), plant_painted_mask(at, vec4(0.905, 0.592, 0.090, 0.102))));
	}
	float value = dot(ink, vec3(0.30, 0.58, 0.12));
	float leather = (1.0 - smoothstep(0.62, 0.91, value)) * smoothstep(0.055, 0.28, ink.r - ink.b);
	vec3 brim = ink * vec3(0.77, 0.80, 0.96) + vec3(0.016, 0.024, 0.055);
	vec3 color = mix(ink, brim, cap * leather * detail.x);
	float light = smoothstep(0.35, 0.68, value);
	vec3 metal = mix(ink * vec3(0.61, 0.68, 0.77), min(ink * vec3(1.13, 1.06, 0.91) + vec3(0.042, 0.016, 0.020), vec3(1.0)), light);
	return mix(color, metal, barrel * detail.y * smoothstep(0.019, 0.14, max(ink.r, ink.g) - ink.b));
}


// Compact art trims live in local painted-tile coordinates so the same
// material works on the battle sprite and each UI portrait of a Peashooter.
float pea_facet(vec2 at, vec2 pin, vec2 size, float tilt) {
	vec2 p = at - pin;
	vec2 axis = vec2(cos(tilt), sin(tilt));
	vec2 u = vec2(dot(p,axis), dot(p,vec2(-axis.y,axis.x))) / size;
	return 1.0 - smoothstep(0.69, 1.16, abs(u.x) + abs(u.y));
}
float pea_little_flame(vec2 at, vec2 pin, vec2 size, float flicker) {
	vec2 p = (at-pin)/size;
	float curvy = p.x - (0.14+flicker*0.15)*clamp(-p.y, 0.0, 1.0);
	float base = length(vec2(curvy, (p.y+0.18)*0.87));
	float tip = max(abs(curvy)*1.22+(p.y+0.73)*0.33, -p.y*0.74);
	return 1.0-smoothstep(0.57,0.98,min(base,tip + max(0.23, p.y*1.9)));
}
vec4 pea_composite(vec4 under, vec4 above) {
	float a = above.a + under.a * (1.0 - above.a);
	vec3 rgb = (above.rgb * above.a + under.rgb * under.a * (1.0 - above.a)) / max(a,0.00001);
	return vec4(rgb,a);
}
vec4 pea_element_trim(vec2 at, int element, float tick, float body_alpha) {
	if (element == 0) { return vec4(0.0); }
	float safe = step(0.0,at.x)*step(at.x,1.0)*step(0.0,at.y)*step(at.y,1.0);
	if (safe < 0.5) { return vec4(0.0); }
	float pulse = sin(tick * 2.1);
	float edge = 1.0 - 0.44 * body_alpha;
	if (element == 1) {
		float shard = max(pea_facet(at,vec2(0.184,0.23),vec2(0.019,0.065),0.55),
			max(pea_facet(at,vec2(0.885,0.202),vec2(0.023,0.046),-0.48),
			pea_facet(at,vec2(0.818,0.633),vec2(0.014,0.039),0.44)));
		float rim = max(pea_facet(at,vec2(0.124,0.465),vec2(0.012,0.025),1.0),
			max(pea_facet(at,vec2(0.93,0.594),vec2(0.009,0.022),-0.12),
			pea_facet(at,vec2(0.208,0.759),vec2(0.012,0.028),0.67)));
		float gleam = max(pea_facet(at,vec2(0.178,0.215),vec2(0.006,0.038),0.55),
			pea_facet(at,vec2(0.882,0.194),vec2(0.009,0.03),-0.48));
		vec3 frost = mix(vec3(0.14,0.56,0.83),vec3(0.79,0.97,1.0),max(gleam,rim*0.62));
		return vec4(frost,max(shard*0.91,rim*0.73)*edge);
	}
	if (element == 2) {
		float flame = max(pea_little_flame(at,vec2(0.163,0.407),vec2(0.057,0.092),pulse),
			max(pea_little_flame(at,vec2(0.845,0.575),vec2(0.045,0.092),-pulse),
			pea_little_flame(at,vec2(0.882,0.218),vec2(0.027,0.068),-pulse)*0.75));
		float core = max(pea_little_flame(at,vec2(0.166,0.42),vec2(0.030,0.047),pulse),
			pea_little_flame(at,vec2(0.847,0.592),vec2(0.020,0.049),-pulse));
		float spark = max(pea_facet(at,vec2(0.126,0.315),vec2(0.008,0.022),0.32),
			max(pea_facet(at,vec2(0.914,0.484),vec2(0.01,0.024),0.72),
			pea_facet(at,vec2(0.217,0.607),vec2(0.015,0.031),0.78)));
		vec3 fire = mix(vec3(0.83,0.245,0.07),vec3(1.0,0.87,0.42),max(core,spark*0.8));
		return vec4(fire,max(flame*0.91,spark*0.76)*edge);
	}
	vec2 p = (at - vec2(0.50,0.441))/vec2(0.487,0.377);
	// Two short opposite parts of a slightly tilted orbit, leaving the
	// middle of the face clear even in the 32 px seed label.
	p = vec2(p.x*0.923-p.y*0.386,p.x*0.386+p.y*0.923);
	float angle = atan(p.y,p.x);
	float wave = sin(angle*3.0+0.66+tick*0.9);
	float dist = abs(length(p)-(1.0+0.024*wave));
	float side = cos(angle + 0.57 + 0.17*sin(tick*0.72));
	float on_arc = smoothstep(0.38,0.94,abs(side));
	float sweep = (1.0-smoothstep(0.013,0.070,dist))*on_arc;
	float core = (1.0-smoothstep(0.004,0.036,dist))*on_arc;
	float ice = max(pea_facet(at,vec2(0.878,0.226),vec2(0.019,0.062),-0.56),pea_facet(at,vec2(0.938,0.376),vec2(0.010,0.027),-0.24));
	float fire = max(pea_little_flame(at,vec2(0.111,0.578),vec2(0.052,0.094),pulse),pea_facet(at,vec2(0.184,0.708),vec2(0.012,0.024),0.6));
	vec3 orbit = mix(vec3(0.95,0.48,0.19),vec3(0.39,0.79,1.0),smoothstep(-0.30,0.30,side));
	orbit = mix(orbit,vec3(0.98,0.90,1.0),core*0.88);
	vec4 ring = vec4(orbit, max(sweep*0.86, core*0.94) * (1.0-0.53*body_alpha));
	vec4 shards = vec4(mix(vec3(1.0,0.59,0.23),vec3(0.50,0.87,1.0),step(fire,ice)), max(ice,fire)*0.76*edge);
	return pea_composite(ring,shards);
}
