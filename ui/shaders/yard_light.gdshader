shader_type canvas_item;
render_mode unshaded;

// The camera moves up the lawn as it clears the gate. Keep the house, tree
// and hotspots registered, extending the painted margins on wide screens.
uniform vec2 span = vec2(1.0);
uniform float gate = 0.0;
uniform bool dawn = false;
uniform vec3 tint = vec3(1.0);

void fragment() {
	vec2 p = (UV - vec2(0.5)) * span + vec2(0.5);
	p.y += gate * (0.075 + 0.20 * p.y);
	p = 1.0 - abs(mod(p,2.0) - 1.0);
	vec3 paint = texture(TEXTURE,p).rgb;
	float light = dot(paint,vec3(0.299,0.587,0.114));
	paint = mix(vec3(light), paint, 1.15);
	float grass = smoothstep(0.67,0.76,p.y);
	paint *= mix(vec3(1.0),vec3(0.94,1.065,0.99),grass);
	// The two horizontal mowing passes give the formation a ground plane.
	float lawn = smoothstep(0.68,0.75,p.y);
	float row = 0.5 + 0.5 * sin((UV.y - 0.635) * 23.4);
	paint *= mix(vec3(1.0),mix(vec3(0.92,0.96,0.89),vec3(1.07,1.075,1.0),row),lawn*gate);
	paint *= tint;
	if (dawn) {
		float glow = 1.0 - smoothstep(0.0,0.47,length((p-vec2(0.42,0.54))*vec2(1.4,1.0)));
		paint = mix(paint,vec3(1.0,0.77,0.46),glow * 0.53);
		paint = mix(paint,vec3(0.71,0.36,0.47),0.31 * (1.0 - smoothstep(0.25,0.72,p.y)));
	}
	COLOR = vec4(paint,1.0);
}
