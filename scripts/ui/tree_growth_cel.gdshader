shader_type canvas_item;
render_mode unshaded;
uniform sampler2D previous_cel : source_color, filter_linear, repeat_disable;
uniform float blend : hint_range(0.0,1.0) = 0.0;
uniform float stem_scale : hint_range(0.6,1.0) = 1.0;
const float SOIL_REGISTER=0.752;

void fragment() {
	vec2 p=UV;
	// Freeze the whole vessel and lower root. Only the silhouette above this plane grows.
	p.y=UV.y<SOIL_REGISTER ? SOIL_REGISTER+(UV.y-SOIL_REGISTER)/stem_scale : UV.y;
	vec4 a=texture(previous_cel,UV);
	vec4 b=texture(TEXTURE,p);
	if (p.y<0.0) {
		b=vec4(0.0);
	}
	float alpha=mix(a.a,b.a,blend);
	vec3 premul=mix(a.rgb*a.a,b.rgb*b.a,blend);
	COLOR=vec4(premul/max(alpha,0.0001),alpha);
}
