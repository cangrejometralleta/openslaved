shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_disabled, fog_disabled;

// Second pass over a projection screen: keeps its colors and clears the image's alpha there,
// so strobe_pass can tell visible screen pixels from anything standing in front of them.

void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = 0.0;
}
