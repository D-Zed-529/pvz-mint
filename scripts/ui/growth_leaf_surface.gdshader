shader_type canvas_item;
render_mode unshaded;

uniform float gray_amount : hint_range(0.0, 1.0) = 1.0;

uniform vec3 leaf_light = vec3(1.0);

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	float lightness = dot(source.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 gray = vec3(lightness * 0.56 + 0.055) * vec3(0.92, 0.95, 1.04);
	COLOR = vec4(mix(source.rgb, gray, gray_amount) * mix(leaf_light, vec3(1.0), gray_amount), source.a);
}