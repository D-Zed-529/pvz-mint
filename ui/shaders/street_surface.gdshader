shader_type canvas_item;

uniform sampler2D turf_paint : source_color, filter_linear, repeat_disable;
uniform float lawn_shift_x = 0.0;
uniform int act = 0; // 0 = dusk (1-10), 1 = moonlit night (11-20), 2 = dawn (21-30), 3 = endless midnight
uniform float act_progress = 0.0;
varying vec2 artwork_position;

void vertex() {
	artwork_position = VERTEX;
}

void fragment() {
	// Shift lawn-relative coordinates so expanded widescreen edges bleed left stone & right asphalt seamlessly.
	float x = artwork_position.x - lawn_shift_x;
	float raw_y = artwork_position.y;
	// Reflect vertically beyond 600 px so taller-than-16:9 viewports (e.g. 16:10 / 5:3)
	// continue the turf, curb, and asphalt smoothly instead of smearing the bottom row.
	float y = raw_y <= 600.0 ? raw_y : max(0.0, 1200.0 - raw_y);
	vec2 p = vec2(x, y);
	// Map lawn-relative coordinates into the AtlasTexture close-view sub-region
	// (Rect2(132, 162, 1487, 809) inside 1619x971 lawn_background_flat.png) so
	// the left house and top sky stay hidden and widescreen edges extend stone & asphalt.
	vec2 local_uv = vec2(clamp(x / 1000.0, 0.002, 0.998), clamp(y / 600.0, 0.002, 0.998));
	vec2 region_pos = vec2(132.0, 162.0) / vec2(1619.0, 971.0);
	vec2 region_size = vec2(1487.0, 809.0) / vec2(1619.0, 971.0);
	vec2 base_uv = region_pos + local_uv * region_size;
	vec4 base_col = texture(TEXTURE, base_uv);
	float road = smoothstep(893.0, 898.0, x);
	float grain = dot(base_col.rgb, vec3(0.299, 0.587, 0.114));
	vec3 asphalt = vec3(0.81, 0.89, 0.96) * (grain - 0.035) + vec3(0.012, 0.018, 0.025);
	// Grade only grass pigments; keep the original edge stones and their joints.
	float inside = smoothstep(27.0, 40.0, x) * (1.0 - smoothstep(859.0, 869.0, x));
	float turf = inside * smoothstep(0.02, 0.13, base_col.g - base_col.r);
	vec2 field = p / vec2(1000.0, 600.0);
	float sunlight = 1.0 - smoothstep(0.16, 0.84, distance(field * vec2(1.0, 0.85), vec2(0.29, 0.22)));
	vec3 grass = mix(vec3(0.20, 0.35, 0.11), vec3(0.70, 0.83, 0.31), smoothstep(0.25, 0.74, grain));
	grass = mix(grass, base_col.rgb * vec3(0.88, 0.95, 0.91) + vec3(0.021, 0.015, 0.133), 0.44);
	grass *= 0.96 + sunlight * 0.10;
	vec3 original_edges = mix(base_col.rgb, grass, turf * 0.86);
	// Crop one continuous painting at native aspect; only its outer strip meets the original curbs.
	vec2 paint_uv = (p + vec2(15.0, 0.0)) / vec2(900.0, 600.0);
	vec3 mown = texture(turf_paint, paint_uv).rgb * vec3(0.90, 0.93, 0.94) + vec3(0.012, 0.008, 0.024);
	float inner = smoothstep(31.0, 57.0, x) * (1.0 - smoothstep(837.0, 861.0, x));
	vec3 ground = mix(mix(original_edges, mown, inner * 0.97), asphalt, road * 0.92);

	// Ground-layer three-act color grading: strong mood shift on turf & street
	// while Actors above stay crisp and high-contrast.
	float prog = clamp(act_progress, 0.0, 1.0);
	if (act == 0) {
		// Act 1 (Lv 1-10): Sunlit late afternoon deepening into warm amber-orange dusk
		float sun_beam = smoothstep(1.05, 0.05, field.x * 0.70 + field.y * 0.55);
		vec3 warm_mul = mix(vec3(1.04, 0.99, 0.90), vec3(1.13, 0.85, 0.67), prog);
		vec3 dusk_shadow = mix(vec3(0.96, 0.92, 0.95), vec3(0.82, 0.66, 0.74), prog);
		ground *= mix(dusk_shadow, warm_mul, sun_beam * 0.78 + 0.22);
		ground += vec3(0.06, 0.024, 0.0) * prog * sun_beam;
	} else if (act == 1) {
		// Act 2 (Lv 11-20): Deep indigo-blue moonlit garden with cool silver moonlight pool
		float moon = 1.0 - smoothstep(0.10, 0.88, distance(field * vec2(1.0, 1.15), vec2(0.76, 0.22)));
		vec3 night_mul = mix(vec3(0.56, 0.66, 0.88), vec3(0.47, 0.57, 0.84), prog);
		ground *= mix(night_mul, vec3(0.72, 0.84, 1.04), moon * 0.42);
		ground += vec3(0.015, 0.038, 0.095) * (1.0 - moon * 0.35);
	} else if (act == 2) {
		// Act 3 (Lv 21-30): Pre-dawn violet warming into rosy peach-gold sunrise from the east
		float east = smoothstep(0.05, 0.95, field.x * 0.78 + (1.0 - field.y) * 0.32);
		vec3 pre_mul = mix(vec3(0.66, 0.63, 0.86), vec3(0.96, 0.88, 0.84), prog);
		vec3 dawn_mul = mix(vec3(0.92, 0.72, 0.80), vec3(1.16, 0.94, 0.76), prog);
		ground *= mix(pre_mul, dawn_mul, east * (0.45 + 0.45 * prog));
		ground += mix(vec3(0.03, 0.015, 0.06), vec3(0.10, 0.048, 0.022), prog) * east;
	} else {
		// Endless Midnight: Stormy deep nocturnal indigo with eerie slate highlights
		float storm = 1.0 - smoothstep(0.15, 0.90, distance(field, vec2(0.52, 0.42)));
		ground *= mix(vec3(0.40, 0.47, 0.70), vec3(0.54, 0.63, 0.86), storm * 0.55);
		ground += vec3(0.012, 0.022, 0.068);
	}

	COLOR.rgb = clamp(ground, vec3(0.0), vec3(1.0));
	COLOR.a = base_col.a;
}
