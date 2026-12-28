shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec3 paper_col = vec3(0.98, 0.945, 0.784);
uniform vec3 grid_col = vec3(0.086, 0.071, 0.043);
uniform vec3 pop_col = vec3(0.96, 0.933, 0.086);
uniform vec3 bleed_col = vec3(1.0, 0.114, 0.22);
uniform float phase = 0.0;
uniform float pulse = 0.0;
uniform float energy = 0.0;
uniform float gentle = 1.0;

void fragment() {
	vec2 world_uv = (UV - 0.5) * vec2(15.0, 18.0);
	vec2 cell = fract(world_uv);
	vec2 tile_id = floor(world_uv);

	float line_w = mix(0.095, 0.045, gentle);
	float grid_x = step(line_w, cell.x) * step(cell.x, 1.0 - line_w);
	float grid_y = step(line_w, cell.y) * step(cell.y, 1.0 - line_w);
	float inside_tile = grid_x * grid_y;

	float wave = sin(tile_id.x * 0.55 + tile_id.y * 0.45 - floor(phase) * 1.35);
	float pop_tile = step(0.32, wave);
	float bleed_edge = step(0.76, sin(tile_id.x * 1.1 - tile_id.y * 0.8 + floor(phase * 0.5)));

	vec3 tile_fill = mix(paper_col, pop_col, pop_tile * (0.55 + pulse * 0.45));
	tile_fill = mix(tile_fill, bleed_col, bleed_edge * (0.30 + energy * 0.35));
	vec3 strobe_floor = mix(grid_col, tile_fill, inside_tile);

	// In gentle mode paper_col is the dark violet of Palette.GENTLE_CHORD.
	vec3 gentle_fill = paper_col * (1.0 + pop_tile * 0.35);
	vec3 gentle_floor = mix(vec3(0.36, 0.42, 0.36), gentle_fill, inside_tile);

	ALBEDO = mix(strobe_floor, gentle_floor, gentle);
}
