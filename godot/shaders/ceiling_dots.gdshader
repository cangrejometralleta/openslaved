shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform float phase = 0.0;
uniform float melody = 0.0;
uniform float gentle = 1.0;

void fragment() {
	vec2 grid = UV * vec2(36.0, 44.0);
	vec2 cell = fract(grid) - 0.5;
	vec2 id = floor(grid);

	vec2 bank = floor(id / 6.0);
	float bank_mask = step(0.35, fract(sin(dot(bank, vec2(12.9898, 78.233))) * 43758.5453));

	float radius = 0.26 + 0.10 * sin(phase * 3.14159 + id.x * 0.4 + id.y * 0.3) * (1.0 - gentle);
	float dot_shape = 1.0 - smoothstep(radius - 0.05, radius, length(cell));

	vec3 cream = vec3(0.99, 0.96, 0.82);
	vec3 lime = vec3(0.75, 1.0, 0.15);
	vec3 tint = mix(cream, lime, clamp(melody, 0.0, 1.0));

	ALBEDO = tint;
	ALPHA = dot_shape * bank_mask * mix(0.92, 0.22, gentle);
}
