shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_color : source_color = vec3(0.24, 0.56, 0.19);
uniform vec3 grass_sun_color : source_color = vec3(0.42, 0.70, 0.24);
uniform vec3 dirt_color : source_color = vec3(0.56, 0.40, 0.23);
uniform vec3 dirt_edge_color : source_color = vec3(0.42, 0.34, 0.18);
uniform vec3 rock_color : source_color = vec3(0.40, 0.41, 0.36);
uniform float grain_scale = 0.45;
uniform float grain_strength = 0.11;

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
	float n1 = value_noise(uv_p);
	float n2 = value_noise(uv_p * 2.7 + vec2(17.3, 9.1));
	float detail = (n1 * 0.65 + n2 * 0.35) - 0.5;

	// Vertex color channels: R = dirt path weight, G = sunny clover tint, B = rock cliff weight
	float dirt_w = clamp(v_color.r, 0.0, 1.0);
	float sun_w = clamp(v_color.g, 0.0, 1.0);
	float slope = clamp(1.0 - max(v_world_normal.y, 0.0), 0.0, 1.0);
	float rock_w = clamp(max(v_color.b, smoothstep(0.28, 0.58, slope)), 0.0, 1.0);

	vec3 base_grass = mix(grass_color, grass_sun_color, clamp(sun_w * 0.75 + n1 * 0.4, 0.0, 1.0));
	vec3 base_dirt = mix(dirt_edge_color, dirt_color, smoothstep(0.15, 0.75, dirt_w));
	vec3 col = mix(base_grass, base_dirt, smoothstep(0.12, 0.70, dirt_w));
	col = mix(col, rock_color * (0.9 + n2 * 0.22), rock_w);

	// Painted painterly variation
	col *= 1.0 + detail * grain_strength * 2.0;

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ROUGHNESS = mix(0.88, 0.96, rock_w);
	SPECULAR = 0.08;
}
