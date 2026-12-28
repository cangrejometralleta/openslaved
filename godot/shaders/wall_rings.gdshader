shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec3 bleed_col = vec3(1.0, 0.114, 0.22);
uniform vec3 pop_col = vec3(0.30, 1.0, 0.10);
uniform vec3 paper_col = vec3(0.98, 0.945, 0.784);
uniform float phase = 0.0;
uniform float melody = 0.0;
uniform float energy = 0.0;
uniform float gentle = 1.0;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(18.0, 4.5);
	float diag = p.x * 0.65 + p.y * 1.75 - floor(phase * 2.0) * 0.45 * (1.0 - gentle);
	float scan = abs(fract(diag * 0.95 + sin(p.y * 1.8) * melody * 0.45) - 0.5);
	float line = 1.0 - smoothstep(0.03, 0.09 + energy * 0.05, scan);

	float slot = mod(floor(diag * 0.95), 3.0);
	vec3 col = bleed_col;
	if (slot > 0.5 && slot < 1.5) {
		col = pop_col;
	} else if (slot >= 1.5) {
		col = paper_col;
	}

	ALBEDO = col;
	ALPHA = line * mix(0.65, 0.14, gentle);
}
