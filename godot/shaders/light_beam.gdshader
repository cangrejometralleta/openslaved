shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;

// Translucent club spotlight: brightest at the lamp, gone before the tip, soft along the edges.
uniform vec3 beam_col : source_color = vec3(1.0, 0.114, 0.22);
uniform float strength = 0.4;
uniform float beam_length = 8.5;
uniform vec3 screen_centre = vec3(3.2, 2.38, -23.77);
uniform vec2 screen_size = vec2(7.68, 4.32);

varying float along;
varying vec3 world_pos;

void vertex() {
	// CylinderMesh runs from +Y (lamp) to -Y (tip).
	along = 0.5 - VERTEX.y / beam_length;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// 0 where this pixel would light up the projection screen behind it, 1 elsewhere.
float spare_screen(vec3 eye) {
	vec3 ray = world_pos - eye;
	if (ray.z > -0.001) {
		return 1.0;
	}
	vec3 hit = eye + ray * (screen_centre.z - eye.z) / ray.z;
	vec2 outside = abs(hit.xy - screen_centre.xy) - screen_size * 0.5;
	return smoothstep(0.0, 0.25, max(outside.x, outside.y));
}

void fragment() {
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float edge = smoothstep(0.0, 0.8, facing);
	float fade = 1.0 - smoothstep(0.1, 1.0, along);
	ALBEDO = beam_col;
	ALPHA = edge * fade * strength * spare_screen(CAMERA_POSITION_WORLD);
}
