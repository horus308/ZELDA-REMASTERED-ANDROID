shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_color : source_color = vec3(0.22, 0.55, 0.17);
uniform vec3 grass_sun_color : source_color = vec3(0.45, 0.75, 0.23);
uniform vec3 grass_deep_color : source_color = vec3(0.14, 0.40, 0.14);
uniform vec3 dirt_color : source_color = vec3(0.60, 0.43, 0.24);
uniform vec3 dirt_edge_color : source_color = vec3(0.40, 0.30, 0.15);
uniform vec3 rock_color : source_color = vec3(0.44, 0.45, 0.39);
uniform float grain_scale = 0.52;
uniform float grain_strength = 0.16;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec4 v_color;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_color = COLOR;
}

void fragment() {
	vec2 uv_p = v_world_pos.xz * grain_scale;
	float n_macro = value_noise(uv_p * 0.45);
	float n_mid = value_noise(uv_p * 1.9 + vec2(11.3, 4.7));
	float n_fine = value_noise(uv_p * 6.2 + vec2(27.1, 13.5));
	float detail = (n_macro * 0.45 + n_mid * 0.35 + n_fine * 0.20) - 0.5;

	float dirt_w = clamp(v_color.r, 0.0, 1.0);
	float sun_w = clamp(v_color.g, 0.0, 1.0);
	float slope = clamp(1.0 - max(v_world_normal.y, 0.0), 0.0, 1.0);
	float rock_w = clamp(max(v_color.b, smoothstep(0.26, 0.56, slope)), 0.0, 1.0);

	// Herbe riche peinte avec taches de trèfle et touffes d'ombre
	vec3 base_grass = mix(grass_deep_color, grass_color, smoothstep(0.22, 0.72, n_macro * 0.7 + n_mid * 0.3));
	base_grass = mix(base_grass, grass_sun_color, clamp(sun_w * 0.65 + n_fine * 0.32, 0.0, 1.0) * 0.78);

	// Chemins en terre battue avec petits cailloux clairs/sombres
	float pebbles = smoothstep(0.76, 0.90, n_fine);
	vec3 base_dirt = mix(dirt_edge_color, dirt_color, smoothstep(0.14, 0.72, dirt_w));
	base_dirt = mix(base_dirt, vec3(0.74, 0.65, 0.50), pebbles * 0.35 * dirt_w);

	// Transition douce herbe -> bordure terre -> chemin
	float dirt_mask = smoothstep(0.12 + (n_mid - 0.5) * 0.14, 0.66, dirt_w);
	vec3 col = mix(base_grass, base_dirt, dirt_mask);

	// Strates rocheuses sur les pentes et falaises périphériques
	float strata = 0.5 + 0.5 * sin(v_world_pos.y * 2.6 + n_mid * 2.2);
	vec3 rock_col = rock_color * (0.82 + strata * 0.24 + n_fine * 0.14);
	col = mix(col, rock_col, rock_w);

	col *= 1.0 + detail * grain_strength * 2.0;

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = mix(0.86, 0.96, rock_w);
	SPECULAR = 0.08;
}
