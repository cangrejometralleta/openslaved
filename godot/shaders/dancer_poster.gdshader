shader_type spatial;
render_mode unshaded;

uniform vec3 primary_col = vec3(0.125, 0.973, 0.769);
uniform vec3 highlight_col = vec3(0.98, 0.945, 0.784);
uniform vec3 shadow_col = vec3(1.0, 0.114, 0.22);
uniform float pulse = 0.0;

void fragment() {
	vec3 face_normal = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	float key_light = dot(face_normal, normalize(vec3(0.45, 0.72, 0.52)));
	float rim_light = 1.0 - abs(face_normal.z);

	vec3 col = primary_col;
	col = mix(col, highlight_col, step(0.38 - pulse * 0.18, key_light));
	col = mix(col, shadow_col, step(0.82, rim_light) * 0.45);

	ALBEDO = col;
}
