shader_type canvas_item;

// The card clips the rectangle geometrically to the remaining share. Keep the
// same opacity across its whole surface: it is tint, never grayscale or light.
uniform float elapsed_fraction = 0.0;

void fragment() {
	COLOR.a *= step(0.00001, elapsed_fraction);
}
