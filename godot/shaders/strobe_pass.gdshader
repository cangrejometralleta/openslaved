shader_type canvas_item;

// Leaves the projection screens alone: screen_mask.gdshader clears the image's alpha wherever one is visible.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 ink = vec3(0.086, 0.071, 0.043);
uniform vec3 bleed = vec3(1.0, 0.114, 0.22);
uniform vec3 pop = vec3(0.30, 1.0, 0.10);
uniform vec3 paper = vec3(0.98, 0.945, 0.784);
uniform float strength = 0.0;
uniform float pulse = 0.0;
uniform float phase = 0.0;
uniform float blur_amount = 0.0;

float hash_row(float y, float seed) {
	return fract(sin(y * 127.1 + seed * 311.7) * 43758.5453);
}

// Screen pixels do not spill onto the room either: they read as the pixel that asks.
vec3 read_room(vec2 uv, vec3 own) {
	vec4 found = texture(screen_tex, clamp(uv, vec2(0.001), vec2(0.999)));
	return mix(own, found.rgb, found.a);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 untouched = texture(screen_tex, uv);

	if (strength > 0.01 && pulse > 0.28) {
		float row = floor(uv.y * 42.0);
		float jitter = hash_row(row, floor(phase * 3.0)) - 0.5;
		float gate = step(0.80, abs(jitter) * 2.0) * (pulse - 0.28) * 1.4;
		vec2 torn = vec2(clamp(uv.x + jitter * 0.032 * gate * strength, 0.001, 0.999), uv.y);
		uv = mix(uv, torn, step(0.5, texture(screen_tex, torn).a));
	}

	vec3 center = texture(screen_tex, uv).rgb;
	vec2 bleed_shift = px * vec2(10.0 + pulse * 16.0, 1.5) * strength;
	vec3 left_sample = read_room(uv - bleed_shift, center);
	vec3 right_sample = read_room(uv + bleed_shift, center);

	vec3 color = center;
	if (blur_amount > 0.01) {
		vec2 b = px * blur_amount * 3.5;
		vec3 blurred = (
			read_room(uv + vec2(b.x, 0.0), center)
			+ read_room(uv - vec2(b.x, 0.0), center)
			+ read_room(uv + vec2(0.0, b.y), center)
			+ read_room(uv - vec2(0.0, b.y), center)
		) * 0.25;
		color = mix(color, blurred, clamp(blur_amount, 0.0, 0.75));
	}

	if (strength > 0.01) {
		// Print-misregistration bleed: high-contrast silhouette edges smear crimson/magenta and lime sideways.
		float edge_l = length(center - left_sample);
		float edge_r = length(center - right_sample);
		color = mix(color, bleed, smoothstep(0.18, 0.55, edge_l) * (0.62 + pulse * 0.28) * strength);
		color = mix(color, pop, smoothstep(0.22, 0.62, edge_r) * (0.52 + pulse * 0.25) * strength);

		// Crisp screen-print contrast punch toward warm paper highlights and espresso ink shadows.
		float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
		color = mix(color, ink, (1.0 - smoothstep(0.04, 0.16, luma)) * 0.65 * strength);
		color = mix(color, paper, smoothstep(0.78, 0.94, luma) * 0.55 * strength);
	}

	COLOR = vec4(mix(untouched.rgb, color, untouched.a), 1.0);
}
