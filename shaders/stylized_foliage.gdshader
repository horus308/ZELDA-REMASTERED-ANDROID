shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.15, 0.48, 0.14);
uniform vec3 tip_color : source_color = vec3(0.50, 0.82, 0.22);
uniform vec3 shadow_tint : source_color = vec3(0.07, 0.22, 0.13);
uniform float wind_speed = 1.65;
uniform float wind_strength = 0.16;
uniform float wind_scale = 0.32;

varying float v_height_factor;
varying float v_ao;
varying vec3 v_world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_height_factor = clamp(COLOR.r, 0.0, 1.0);
	v_ao = mix(0.52, 1.0, clamp(COLOR.g, 0.0, 1.0));

	float phase = wp.x * wind_scale + wp.z * wind_scale * 0.8 + TIME * wind_speed;
	float sway = sin(phase) * 0.65 + sin(phase * 1.9 + 1.4) * 0.35;
	VERTEX.x += sway * wind_strength * (0.35 + v_height_factor * 0.65);
	VERTEX.z += cos(phase * 0.85) * wind_strength * 0.5 * (0.35 + v_height_factor * 0.65);
	VERTEX.y += sin(phase * 1.3) * wind_strength * 0.18 * v_height_factor;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Motif tacheté de feuilles peint pour éviter un rendu plat
	vec2 lp = floor(v_world_pos.xz * 2.2 + v_world_pos.y * 1.4);
	float dapple = hash21(lp) * 0.65 + hash21(floor(v_world_pos.xz * 4.5)) * 0.35;
	float h_mix = clamp(v_height_factor + (dapple - 0.5) * 0.24, 0.0, 1.0);

	vec3 col = mix(base_color, tip_color, h_mix);
	col = mix(shadow_tint, col, v_ao);

	// Halo doré translucide de la canopée ensoleillée
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.8);
	col += vec3(0.28, 0.34, 0.08) * fresnel * (0.35 + v_height_factor * 0.65);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.80;
	SPECULAR = 0.10;
}
