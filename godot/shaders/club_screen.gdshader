shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D video_tex : source_color, filter_linear;
uniform float has_video = 0.0;
uniform float crop_ui = 0.0;
uniform vec3 ink_col : source_color = vec3(0.047, 0.0, 0.094);
uniform float gentle = 1.0;
uniform float eye_size = 1.0; // 1 fills the screen height with a small margin.
uniform float eye_lift = 0.0; // Upward shift, in screen heights.
uniform float blink = 0.0; // 0 open, 1 closed: the upper lid comes down to the lower one.

// Eye of Horus proportions, in drawing units: origin at the pupil, y down, 1.25 units per screen height.
const float SCREEN_ASPECT = 16.0 / 9.0;
const float DRAWING_SCALE = 1.25;
const vec2 DRAWING_CENTRE = vec2(0.11, 0.12); // Middle of the whole symbol, placed at the screen centre.
const float LINE_HALF_WIDTH = 0.0325;
const float EYE_HALF_WIDTH = 0.56;
const float EYE_HALF_HEIGHT = 0.29;
const float IRIS_RADIUS = 0.20;
const float PUPIL_RADIUS = 0.10;
const float LASH_LENGTH = 0.09;
const float LASH_SPACING = 0.32; // Radians along the upper lid arc.
const float LASHES_PER_SIDE = 2.0; // Plus one in the middle.
const float CORNER_END = 0.80; // Kohl line extending the outer corner.

// Trapezoid falling from the lower lid.
const float MARK_X = -0.11;
const float MARK_TOP = 0.27;
const float MARK_BOTTOM = 0.56;
const float MARK_TOP_HALF_WIDTH = 0.035;
const float MARK_BOTTOM_HALF_WIDTH = 0.10;

// Tail: one long sweep from the lid, then two half turns that tighten into the spiral.
const float TAIL_X = 0.50;
const float TAIL_BOTTOM = 0.62;
const float SWEEP_RADIUS = 0.57;
const float SWEEP_HALF_ANGLE = 0.55;
const float OUTER_CURL_RADIUS = 0.15;
const float INNER_CURL_RADIUS = 0.085;

const float DRIFT_SPEED = 0.35;

float fill_shape(float dist) {
	float soft = max(fwidth(dist), 0.0001);
	return 1.0 - smoothstep(-soft, soft, dist);
}

float measure_segment(vec2 p, vec2 from, vec2 to) {
	vec2 span = to - from;
	return length(p - from - span * clamp(dot(p - from, span) / dot(span, span), 0.0, 1.0));
}

// Distance to an arc centred on the origin that opens half_angle to each side of facing.
float measure_arc(vec2 p, float radius, vec2 facing, float half_angle) {
	vec2 q = vec2(abs(p.x * facing.y - p.y * facing.x), dot(p, facing));
	vec2 tip = vec2(sin(half_angle), cos(half_angle));
	return tip.y * q.x > tip.x * q.y ? length(q - tip * radius) : abs(length(q) - radius);
}

// Lid drawn as a circular arc between both corners. height is its rise at the middle: positive arches up,
// negative sags. Returns the distance to the stroke and the signed distance to its circle, positive below the lid.
vec2 measure_lid(vec2 p, float height) {
	float bend = max(abs(height), 0.002); // A straight lid is a very large circle.
	float side = height < 0.0 ? 1.0 : -1.0; // Which way the arc faces, y down.
	float radius = (EYE_HALF_WIDTH * EYE_HALF_WIDTH + bend * bend) / (2.0 * bend);
	vec2 q = p + vec2(0.0, side * (radius - bend));
	float stroke = measure_arc(q, radius, vec2(0.0, side), asin(EYE_HALF_WIDTH / radius));
	return vec2(stroke, side * (length(q) - radius));
}

// The lashes ride on the upper lid, so they point down when the eye is closed.
float measure_lashes(vec2 p, float lid_radius, float lid_offset, float rise) {
	float dist = 1.0;
	for (float slot = -LASHES_PER_SIDE; slot <= LASHES_PER_SIDE; slot += 1.0) {
		vec2 outward = vec2(sin(slot * LASH_SPACING), -cos(slot * LASH_SPACING));
		vec2 root = vec2(outward.x * lid_radius, rise * (outward.y * lid_radius + lid_offset));
		vec2 lash = normalize(vec2(outward.x, outward.y * rise)) * LASH_LENGTH;
		dist = min(dist, measure_segment(p, root, root + lash));
	}
	return dist;
}

float measure_tail(vec2 p) {
	vec2 sweep_centre = vec2(TAIL_X, TAIL_BOTTOM - SWEEP_RADIUS);
	vec2 outer_centre = vec2(TAIL_X, TAIL_BOTTOM - OUTER_CURL_RADIUS);
	vec2 inner_centre = outer_centre + vec2(0.0, INNER_CURL_RADIUS - OUTER_CURL_RADIUS);
	float sweep = measure_arc(p - sweep_centre, SWEEP_RADIUS, vec2(-sin(SWEEP_HALF_ANGLE), cos(SWEEP_HALF_ANGLE)), SWEEP_HALF_ANGLE);
	float outer_curl = measure_arc(p - outer_centre, OUTER_CURL_RADIUS, vec2(1.0, 0.0), PI * 0.5);
	float inner_curl = measure_arc(p - inner_centre, INNER_CURL_RADIUS, vec2(-1.0, 0.0), PI * 0.5);
	return min(sweep, min(outer_curl, inner_curl));
}

float measure_mark(vec2 p) {
	float slope = (MARK_BOTTOM_HALF_WIDTH - MARK_TOP_HALF_WIDTH) / (MARK_BOTTOM - MARK_TOP);
	float side = (abs(p.x - MARK_X) - MARK_TOP_HALF_WIDTH - (p.y - MARK_TOP) * slope) / sqrt(1.0 + slope * slope);
	return max(side, max(MARK_TOP - p.y, p.y - MARK_BOTTOM));
}

// Black Eye of Horus laid over the ribbons while no video is shared.
float draw_idle_eye(vec2 p) {
	float lid_radius = (EYE_HALF_WIDTH * EYE_HALF_WIDTH + EYE_HALF_HEIGHT * EYE_HALF_HEIGHT) / (2.0 * EYE_HALF_HEIGHT);
	float lid_offset = lid_radius - EYE_HALF_HEIGHT;

	float rise = 1.0 - 2.0 * blink;
	vec2 upper_lid = measure_lid(p, EYE_HALF_HEIGHT * rise);

	float line = abs(length(vec2(p.x, abs(p.y) + lid_offset)) - lid_radius); // Open eye, with pointed corners.
	if (blink > 0.0) {
		line = min(upper_lid.x, measure_lid(p, -EYE_HALF_HEIGHT).x);
	}
	line = min(line, max(abs(length(p) - IRIS_RADIUS), -upper_lid.y));
	line = min(line, measure_lashes(p, lid_radius, lid_offset, rise));
	line = min(line, measure_segment(p, vec2(EYE_HALF_WIDTH, 0.0), vec2(CORNER_END, 0.0)));
	line = min(line, measure_tail(p));

	float solid = min(max(length(p) - PUPIL_RADIUS, -upper_lid.y), measure_mark(p));
	return fill_shape(min(line - LINE_HALF_WIDTH, solid));
}

// Liquid op-art ribbons. They drift at their own slow pace: the music and the strobe never move them.
vec3 draw_ribbons(vec2 p) {
	float t = TIME * DRIFT_SPEED * (1.0 - gentle);

	vec2 warp = p;
	warp.x += sin(p.y * 2.3 + t) * 0.95;
	warp.y += cos(p.x * 1.8 - t * 0.8) * 0.8;

	float swirl = sin(warp.x * 2.4 + sin(warp.y * 2.7 + t)) * 2.5 + length(warp) * 1.8 - t * 1.2;
	float band = mod(floor(swirl * 1.6), 5.0);

	vec3 col = vec3(0.62, 1.0, 0.10);
	if (band > 0.5 && band < 1.5) {
		col = vec3(0.96, 0.14, 0.72);
	} else if (band >= 1.5 && band < 2.5) {
		col = vec3(0.16, 0.96, 0.84);
	} else if (band >= 2.5 && band < 3.5) {
		col = vec3(0.66, 0.58, 0.98);
	} else if (band >= 3.5) {
		col = vec3(0.96, 0.22, 0.16);
	}
	return mix(col, col * 0.55, gentle);
}

void fragment() {
	if (has_video > 0.5) {
		vec2 vid_uv = mix(UV, vec2(0.015 + UV.x * 0.685, 0.095 + UV.y * 0.76), crop_ui);
		ALBEDO = texture(video_tex, vid_uv).rgb;
	} else {
		vec2 p = (UV - 0.5) * vec2(SCREEN_ASPECT, 1.0);
		ALBEDO = mix(draw_ribbons(p * 2.4), ink_col, draw_idle_eye((p + vec2(0.0, eye_lift)) * DRAWING_SCALE / eye_size + DRAWING_CENTRE));
	}
}
