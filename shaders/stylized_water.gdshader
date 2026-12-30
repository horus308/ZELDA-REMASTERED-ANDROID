shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_opaque;

uniform vec3 shallow_color : source_color = vec3(0.24, 0.78, 0.74);
uniform vec3 deep_color : source_color = vec3(0.07, 0.42, 0.52);
uniform vec3 foam_color : source_color = vec3(0.86, 0.98, 0.96);
uniform float flow_speed = 0.35;
uniform float wave_scale = 0.85;
uniform float alpha_amount = 0.82;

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
	float ripple = sin(v_world_pos.x * 1.6 + TIME * 2.2) * cos(v_world_pos.z * 1.4 + TIME * 1.7);
	VERTEX.y += ripple * 0.025;
}

void fragment() {
	vec2 uv1 = v_world_pos.xz * wave_scale + vec2(TIME * flow_speed, TIME * flow_speed * 0.35);
	vec2 uv2 = v_world_pos.xz * (wave_scale * 1.45) - vec2(TIME * flow_speed * 0.65, -TIME * flow_speed * 0.45);
	float n = noise(uv1) * 0.55 + noise(uv2) * 0.45;
	float caustic = smoothstep(0.62, 0.88, n);
	// COLOR.r stores shoreline shallow mask written by brook mesh builder
	float shallow = clamp(COLOR.r, 0.0, 1.0);
	vec3 col = mix(deep_color, shallow_color, shallow * 0.85 + n * 0.25);
	float rim = smoothstep(0.62, 0.96, shallow) * smoothstep(0.42, 0.72, n);
	col = mix(col, foam_color, clamp(caustic * 0.45 + rim * 0.75, 0.0, 1.0));

	ALBEDO = col;
	ALPHA = clamp(mix(alpha_amount, 0.94, rim * 0.5), 0.0, 1.0);
	ROUGHNESS = 0.12;
	SPECULAR = 0.65;
}
