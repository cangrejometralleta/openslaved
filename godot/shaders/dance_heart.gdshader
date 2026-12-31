shader_type spatial;
render_mode unshaded, cull_back;

// Solid N64-style flat-faceted white-grey polyhedron that lights up with diagonal risograph chord slabs on beat hits.

uniform float pulse = 0.0;
uniform float hit_glow = 0.0;
uniform float phase = 0.0;
uniform vec3 paper_col : source_color = vec3(0.98, 0.945, 0.784);
uniform vec3 dancer_col : source_color = vec3(0.125, 0.973, 0.769);
uniform vec3 bleed_col : source_color = vec3(1.0, 0.114, 0.22);
uniform vec3 pop_col : source_color = vec3(0.96, 0.933, 0.086);

const vec3 SHADOW_COL = vec3(0.20, 0.22, 0.27);
const vec3 MID_COL = vec3(0.56, 0.60, 0.67);
const vec3 BRIGHT_COL = vec3(0.90, 0.92, 0.96);
const vec3 PURE_WHITE = vec3(1.0, 1.0, 1.0);

varying vec3 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec3 n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (n.z < 0.0) {
		n = -n;
	}

	vec3 key_dir = normalize(vec3(-0.46, 0.62, 0.63));
	vec3 side_dir = normalize(vec3(0.76, -0.18, 0.62));
	vec3 spec_dir = normalize(vec3(-0.28, 0.52, 0.81));

	float key = max(dot(n, key_dir), 0.0);
	float side = max(dot(n, side_dir), 0.0) * 0.24;
	float spec = pow(max(dot(n, spec_dir), 0.0), 7.0) * (0.34 + pulse * 0.30);
	float v = clamp(0.16 + key * 0.66 + side + spec, 0.0, 1.0);

	vec3 mineral = mix(SHADOW_COL, MID_COL, clamp(v / 0.50, 0.0, 1.0));
	mineral = mix(mineral, BRIGHT_COL, clamp((v - 0.50) / 0.34, 0.0, 1.0));
	mineral = mix(mineral, PURE_WHITE, clamp((v - 0.84) / 0.16, 0.0, 1.0));

	if (hit_glow > 0.01) {
		float slab = sin(local_pos.x * 3.6 + local_pos.y * 4.4 + local_pos.z * 2.2 - floor(phase * 2.0) * 1.15);
		float stripe = sin(local_pos.x * 6.4 - local_pos.y * 7.2 + phase * 2.6);
		vec3 ink = dancer_col;
		ink = mix(ink, paper_col, step(0.04, slab));
		ink = mix(ink, pop_col, step(0.42, slab) * step(-0.12, stripe));
		ink = mix(ink, bleed_col, step(0.48, stripe));

		vec3 club_lit = ink * (0.42 + v * 0.64);
		club_lit = mix(club_lit, PURE_WHITE, clamp((v - 0.84) / 0.16, 0.0, 1.0) * 0.65);
		mineral = mix(mineral, club_lit, smoothstep(0.0, 1.0, hit_glow) * 0.90);
	}

	ALBEDO = mineral;
}
