shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D video_tex : source_color, filter_linear;
uniform float has_video = 0.0;
uniform float crop_ui = 0.0;
uniform float phase = 0.0;
uniform float melody = 0.0;
uniform float gentle = 1.0;

void fragment() {
	if (has_video > 0.5) {
		vec2 vid_uv = mix(UV, vec2(0.015 + UV.x * 0.685, 0.095 + UV.y * 0.76), crop_ui);
		vec3 vid = texture(video_tex, vid_uv).rgb;
		ALBEDO = vid * mix(1.12, 1.0, gentle);
	} else {
		vec2 p = (UV - 0.5) * vec2(1.78, 1.0) * 2.4;
		float t = phase * 0.55 * (1.0 - gentle);

		vec2 warp = p;
		warp.x += sin(p.y * 2.3 + t) * (0.75 + melody * 0.55);
		warp.y += cos(p.x * 1.8 - t * 0.8) * (0.65 + melody * 0.45);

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

		ALBEDO = mix(col, col * 0.55, gentle);
	}
}
