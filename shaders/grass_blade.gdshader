shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 bottom_color : source_color = vec3(0.16, 0.42, 0.12);
uniform vec3 top_color : source_color = vec3(0.48, 0.80, 0.24);
uniform float wind_speed = 2.1;
uniform float wind_strength = 0.16;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tip = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway = sin(TIME * wind_speed + world_pos.x * 0.7 + world_pos.z * 0.5);
	VERTEX.x += sway * wind_strength * tip * tip;
	VERTEX.z += cos(TIME * wind_speed * 0.8 + world_pos.z * 0.6) * wind_strength * 0.45 * tip * tip;
}

void fragment() {
	float tip = clamp(1.0 - UV.y, 0.0, 1.0);
	vec3 col = mix(bottom_color, top_color, tip);
	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = 0.78;
	SPECULAR = 0.08;
}
