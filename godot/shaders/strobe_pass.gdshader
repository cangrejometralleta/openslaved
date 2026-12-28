shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec3 ink = vec3(0.086, 0.071, 0.043);
uniform vec3 bleed = vec3(1.0, 0.114, 0.22);
uniform vec3 pop = vec3(0.30, 1.0, 0.10);
uniform vec3 paper = vec3(0.98, 0.945, 0.784);
uniform vec3 screen_ink = vec3(0.024, 0.0, 0.082); // Idle eye black, as it reaches this pass.
uniform float strength = 0.0;
uniform float pulse = 0.0;
uniform float phase = 0.0;
uniform float blur_amount = 0.0;

float hash_row(float y, float seed) {
	return fract(sin(y * 127.1 + seed * 311.7) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;

	if (strength > 0.01 && pulse > 0.28) {
		float row = floor(uv.y * 42.0);
		float jitter = hash_row(row, floor(phase * 3.0)) - 0.5;
		float gate = step(0.80, abs(jitter) * 2.0) * (pulse - 0.28) * 1.4;
		uv.x = clamp(uv.x + jitter * 0.032 * gate * strength, 0.001, 0.999);
	}

	vec3 center = texture(screen_tex, uv).rgb;
	vec2 bleed_shift = px * vec2(10.0 + pulse * 16.0, 1.5) * strength;
	vec3 left_sample = texture(screen_tex, clamp(uv - bleed_shift, vec2(0.001), vec2(0.999))).rgb;
	vec3 right_sample = texture(screen_tex, clamp(uv + bleed_shift, vec2(0.001), vec2(0.999))).rgb;

	vec3 color = center;
	if (blur_amount > 0.01) {
		vec2 b = px * blur_amount * 3.5;
		vec3 blurred = (
			texture(screen_tex, uv + vec2(b.x, 0.0)).rgb
			+ texture(screen_tex, uv - vec2(b.x, 0.0)).rgb
			+ texture(screen_tex, uv + vec2(0.0, b.y)).rgb
			+ texture(screen_tex, uv - vec2(0.0, b.y)).rgb
		) * 0.25;
		color = mix(color, blurred, clamp(blur_amount, 0.0, 0.75));
	}

	if (strength > 0.01) {
		// Print-misregistration bleed: high-contrast silhouette edges smear crimson/magenta and lime sideways.
		// The idle eye is exempt so its lines stay black.
		float bleed_amount = smoothstep(0.010, 0.020, length(center - screen_ink)) * strength;
		float edge_l = length(center - left_sample);
		float edge_r = length(center - right_sample);
		color = mix(color, bleed, smoothstep(0.18, 0.55, edge_l) * (0.62 + pulse * 0.28) * bleed_amount);
		color = mix(color, pop, smoothstep(0.22, 0.62, edge_r) * (0.52 + pulse * 0.25) * bleed_amount);

		// Crisp screen-print contrast punch toward warm paper highlights and espresso ink shadows.
		float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
		color = mix(color, ink, (1.0 - smoothstep(0.04, 0.16, luma)) * 0.65 * strength);
		color = mix(color, paper, smoothstep(0.78, 0.94, luma) * 0.55 * strength);

		// Converging espresso-black radial sunburst wedges cutting across the room on beat pulses.
		vec2 radial_uv = (uv - vec2(0.5, 0.48)) * vec2(1.78, 1.0);
		float angle = atan(radial_uv.y, radial_uv.x);
		float burst = sin(angle * 6.0 + floor(phase) * 1.05);
		float ray_mask = step(0.64 - pulse * 0.14, burst) * step(0.13, length(radial_uv));
		float ray_active = step(0.38, pulse);
		color = mix(color, ink, ray_mask * ray_active * 0.88 * strength);
	}

	COLOR = vec4(color, 1.0);
}
