shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.18, 0.52, 0.16);
uniform vec3 tip_color : source_color = vec3(0.46, 0.78, 0.22);
uniform vec3 shadow_tint : source_color = vec3(0.08, 0.25, 0.13);
uniform float wind_speed = 1.65;
uniform float wind_strength = 0.14;
uniform float wind_scale = 0.35;

varying float v_height_factor;
varying float v_ao;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// COLOR.r carries crown height / leaf tip flexibility; COLOR.g carries baked AO
	v_height_factor = clamp(COLOR.r, 0.0, 1.0);
	v_ao = mix(0.55, 1.0, clamp(COLOR.g, 0.0, 1.0));

	float phase = world_pos.x * wind_scale + world_pos.z * wind_scale * 0.8 + TIME * wind_speed;
	float sway = sin(phase) * 0.65 + sin(phase * 1.9 + 1.4) * 0.35;
	VERTEX.x += sway * wind_strength * (0.35 + v_height_factor * 0.65);
	VERTEX.z += cos(phase * 0.85) * wind_strength * 0.5 * (0.35 + v_height_factor * 0.65);
}

void fragment() {
	vec3 col = mix(base_color, tip_color, v_height_factor);
	col = mix(shadow_tint, col, v_ao);
	// Soft warm rim highlight inspired by sunlit Kokiri forest canopies
	float fresnel = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0);
	col += vec3(0.22, 0.30, 0.08) * fresnel * (0.35 + v_height_factor * 0.65);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.82;
	SPECULAR = 0.1;
}
