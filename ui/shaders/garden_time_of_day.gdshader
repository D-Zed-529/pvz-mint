shader_type canvas_item;

// Upper atmospheric glaze paired with ground-layer grading in street_surface.gdshader.
// Preserves actor readability while delivering distinct Dusk -> Moonlit Night -> Dawn -> Midnight cues.
uniform int act = 0; // 0 = dusk (1-10), 1 = moonlit night (11-20), 2 = dawn (21-30), 3 = endless midnight
uniform float progress = 0.0;
uniform float sunrise_flash = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float edge = length((uv - vec2(0.5, 0.52)) * vec2(1.18, 1.32));
	float vignette = smoothstep(0.30, 0.96, edge);

	vec3 col = vec3(0.0);
	float alpha = 0.0;

	if (act == 0) {
		// Act 1 (Lv 1-10): Slanted warm sunset sunbeams from top-left + subtle dusk vignette
		float dusk = clamp(progress, 0.0, 1.0);
		float ray = sin((uv.x * 6.0 - uv.y * 2.8) + t * 0.16) * 0.5 + 0.5;
		float sun_band = smoothstep(0.92, 0.02, uv.x * 0.72 + uv.y * 0.58);
		vec3 amber = mix(vec3(1.0, 0.84, 0.46), vec3(0.98, 0.54, 0.24), dusk);
		vec3 shade = mix(vec3(0.18, 0.11, 0.18), vec3(0.28, 0.11, 0.20), dusk);
		float warm_a = (0.045 + 0.11 * dusk) * sun_band * (0.55 + 0.45 * ray);
		float vig_a = vignette * (0.04 + 0.11 * dusk);
		alpha = warm_a + vig_a;
		col = mix(amber, shade, vig_a / max(alpha, 0.001));
	} else if (act == 1) {
		// Act 2 (Lv 11-20): Crisp moonbeam wash + luminous courtyard fireflies
		float depth = clamp(progress, 0.0, 1.0);
		vec3 night_wash = mix(vec3(0.06, 0.12, 0.28), vec3(0.04, 0.08, 0.24), depth);
		float moon_glow = smoothstep(0.80, 0.04, length((uv - vec2(0.78, 0.16)) * vec2(1.05, 1.35)));
		vec3 moon_tint = vec3(0.64, 0.82, 1.0);
		float base_a = mix(0.08, 0.18, vignette) + moon_glow * 0.06;

		// Luminous warm-chartreuse fireflies drifting gently around courtyard borders
		float firefly_core = 0.0;
		float firefly_halo = 0.0;
		// Even/odd lights stay in opposite bands. Bounds include vertical
		// drift (0.028) and the entire halo (0.032).
		if ((uv.y > 0.08 && uv.y < 0.34) || (uv.y > 0.70 && uv.y < 1.0)) {
			for (int i = (uv.y < 0.5 ? 0 : 1); i < 10; i += 2) {
				float fi = float(i);
				float rx = fract(0.08 + hash21(vec2(fi, 3.1)) * 0.84 + sin(t * (0.20 + fi * 0.025) + fi * 2.1) * 0.045);
				float band = (i % 2 == 0) ? (0.14 + hash21(vec2(fi, 7.7)) * 0.14) : (0.76 + hash21(vec2(fi, 9.3)) * 0.18);
				float ry = band + cos(t * (0.28 + fi * 0.035) + fi * 1.7) * 0.028;
				float d = length((uv - vec2(rx, ry)) * vec2(1.77, 1.0));
				float pulse = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(t * (1.3 + fi * 0.28) + fi * 2.3), 2.0);
				firefly_halo += smoothstep(0.032, 0.004, d) * pulse * 0.52;
				firefly_core += smoothstep(0.009, 0.001, d) * pulse * 0.95;
			}
		}
		col = mix(night_wash, moon_tint, moon_glow * 0.55);
		float glow = clamp(firefly_halo + firefly_core, 0.0, 1.0);
		vec3 ff_col = mix(vec3(0.94, 0.96, 0.45), vec3(1.0, 0.98, 0.78), clamp(firefly_core, 0.0, 1.0));
		col = mix(col, ff_col, clamp(glow * 1.25, 0.0, 1.0));
		alpha = clamp(base_a + firefly_halo * 0.55 + firefly_core * 0.85, 0.0, 0.92);
	} else if (act == 2) {
		// Act 3 (Lv 21-30): Eastern peach-rose daybreak glow sweeping across pre-dawn violet
		float dawn = clamp(progress, 0.0, 1.0);
		vec3 cool_pre = vec3(0.14, 0.10, 0.30);
		vec3 rose_horizon = mix(vec3(0.72, 0.36, 0.52), vec3(1.0, 0.74, 0.44), dawn);
		float horizon = smoothstep(0.05, 0.96, uv.x * 0.78 + (1.0 - uv.y) * 0.34);
		float dawn_ray = sin((uv.x * 5.0 + uv.y * 2.5) - t * 0.14) * 0.5 + 0.5;
		float glow_a = horizon * (0.07 + 0.12 * dawn) * (0.72 + 0.28 * dawn_ray);
		float vig_a = vignette * mix(0.12, 0.04, dawn);
		alpha = glow_a + vig_a;
		col = mix(cool_pre, rose_horizon, glow_a / max(alpha, 0.001));
	} else {
		// Endless Midnight: Deep storm vignette + faint silver stars near top edge
		vec3 midnight = vec3(0.045, 0.07, 0.19);
		float glint = 0.0;
		// Star centers lie in [0.12, 0.27], with a radius of 0.01.
		if (uv.y > 0.11 && uv.y < 0.28) {
			for (int i = 0; i < 6; i++) {
				float fi = float(i);
				vec2 sp = vec2(0.12 + hash21(vec2(fi, 5.4)) * 0.76, 0.12 + hash21(vec2(fi, 11.2)) * 0.15);
				float d = length((uv - sp) * vec2(1.77, 1.0));
				float tw = 0.4 + 0.6 * pow(0.5 + 0.5 * sin(t * (1.8 + fi * 0.4) + fi * 3.1), 3.0);
				glint += smoothstep(0.010, 0.001, d) * tw * 0.55;
			}
		}
		col = mix(midnight, vec3(0.76, 0.86, 1.0), clamp(glint, 0.0, 1.0));
		alpha = clamp(0.10 + vignette * 0.16 + glint * 0.55, 0.0, 0.52);
	}

	// Celebratory Lv 30 sunrise sweep across the courtyard
	if (sunrise_flash > 0.001) {
		float sweep = smoothstep(0.0, 1.0, uv.x * 0.6 + (1.0 - uv.y) * 0.4);
		vec3 dawn_gold = vec3(1.0, 0.88, 0.62);
		float flash_a = sunrise_flash * (0.28 + 0.24 * sweep);
		col = mix(col, dawn_gold, clamp(sunrise_flash * 0.85, 0.0, 1.0));
		alpha = clamp(max(alpha, flash_a), 0.0, 0.52);
	}

	COLOR = vec4(col, alpha);
}
