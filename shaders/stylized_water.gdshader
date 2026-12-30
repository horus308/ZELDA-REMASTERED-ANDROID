shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_opaque;

uniform vec3 shallow_color : source_color = vec3(0.24, 0.80, 0.76);
uniform vec3 deep_color : source_color = vec3(0.06, 0.38, 0.50);
uniform vec3 foam_color : source_color = vec3(0.90, 0.99, 0.97);
uniform float flow_speed = 0.36;
uniform float wave_scale = 0.92;
uniform float alpha_amount = 0.84;

varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.12);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ripple = sin(v_world_pos.x * 1.8 + TIME * 2.4) * cos(v_world_pos.z * 1.5 + TIME * 1.9);
	VERTEX.y += ripple * 0.03;
}

void fragment() {
	vec2 uv1 = v_world_pos.xz * wave_scale + vec2(TIME * flow_speed, TIME * flow_speed * 0.40);
	vec2 uv2 = v_world_pos.xz * (wave_scale * 1.55) - vec2(TIME * flow_speed * 0.65, -TIME * flow_speed * 0.48);
	float n1 = noise(uv1);
	float n2 = noise(uv2);
	float n = n1 * 0.55 + n2 * 0.45;

	// Caustiques stylisées cartoon (façon Ocarina of Time remaster)
	float caustic = smoothstep(0.60, 0.82, n) * (1.0 - smoothstep(0.84, 0.96, n) * 0.35);
	float sparkle = smoothstep(0.86, 0.95, n1 * n2 * 1.5);
	float shallow = clamp(COLOR.r, 0.0, 1.0);

	vec3 col = mix(deep_color, shallow_color, shallow * 0.85 + n * 0.24);
	float rim = smoothstep(0.64, 0.96, shallow) * smoothstep(0.38, 0.68, n);
	col = mix(col, foam_color, clamp(caustic * 0.42 + rim * 0.82 + sparkle * 0.65, 0.0, 1.0));

	ALBEDO = col;
	ALPHA = clamp(mix(alpha_amount, 0.95, rim * 0.55), 0.0, 1.0);
	ROUGHNESS = 0.14;
	SPECULAR = 0.72;
}
