shader_type spatial;
render_mode unshaded;

uniform vec3 paper_col = vec3(0.98, 0.945, 0.784);
uniform vec3 ink_col = vec3(0.086, 0.071, 0.043);
uniform vec3 bleed_col = vec3(1.0, 0.114, 0.22);
uniform vec3 pop_col = vec3(0.96, 0.933, 0.086);
uniform vec3 base_tint = vec3(0.11, 0.06, 0.18);
uniform float phase = 0.0;
uniform float melody = 0.0;
uniform float pulse = 0.0;
uniform float gentle = 1.0;

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float in_hall = smoothstep(-24.8, -23.4, world_pos.z) * (1.0 - smoothstep(9.6, 10.4, world_pos.x));

	float bend = sin(world_pos.y * 1.4 + world_pos.z * 0.28) * melody * 1.6;
	float slab = sin(world_pos.x * 0.55 + world_pos.y * 0.95 + world_pos.z * 0.42 - floor(phase) * 1.2 + bend);
	float stripe = sin(world_pos.x * 2.1 - world_pos.y * 2.8 + world_pos.z * 0.9 + phase * 0.5);

	vec3 graphic = ink_col;
	graphic = mix(graphic, paper_col, step(0.12, slab));
	graphic = mix(graphic, pop_col, step(0.58, slab) * step(0.1, stripe));
	graphic = mix(graphic, bleed_col, step(0.72, stripe) * (0.65 + pulse * 0.35));

	vec3 calm = mix(base_tint, mix(ink_col, paper_col, 0.12), 0.35);
	ALBEDO = mix(mix(base_tint, graphic, in_hall), calm, gentle);
}
