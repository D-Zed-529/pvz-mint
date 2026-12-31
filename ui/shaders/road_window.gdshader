shader_type canvas_item;
render_mode unshaded;

// Composite the wooden runners, icons and lettering as one layer. Fade
// only the part between the player and an arriving enemy's head.
uniform sampler2D group_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 canvas_size;
uniform vec2 arrivals[5];
uniform float strength[5];

void fragment() {
	vec4 ink = textureLod(group_tex, SCREEN_UV, 0.0);
	if (ink.a > 0.0001) ink.rgb /= ink.a;
	vec2 at = SCREEN_UV * canvas_size;
	float reveal = 0.0;
	for (int i = 0; i < 5; i++) {
		vec2 p = (at - arrivals[i]) / vec2(42.0, 48.0);
		reveal = max(reveal, strength[i] * (1.0 - smoothstep(0.44, 1.0, length(p))));
	}
	COLOR *= vec4(ink.rgb, ink.a * (1.0 - reveal * 0.80));
}
