shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Stylized crisp flat-shaded shader for low-poly props, fortifications, vehicles, buildings & units
// Preserves exact vertex colors, roughness, metallic, and adds drifting world-space cloud shadows!
uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.86;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float specular_val : hint_range(0.0, 1.0) = 0.22;
uniform bool use_vertex_color = true;
uniform vec2 cloud_velocity = vec2(2.4, 1.35);
uniform float cloud_scale = 0.017;
uniform float cloud_shadow_strength : hint_range(0.0, 0.75) = 0.24;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.46;

varying vec3 v_world_pos;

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
}

void fragment() {
	// Crisp true flat-shaded triangle normals in view space
	vec3 face_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(face_n, NORMAL) < 0.0) {
		face_n = -face_n;
	}
	NORMAL = face_n;

	vec3 base = albedo_tint.rgb;
	if (use_vertex_color) {
		base *= COLOR.rgb;
	}

	// Moving cloud shadow modulation (kept gentle on units/buildings for crisp RTS readability)
	vec2 cloud_uv = (v_world_pos.xz - cloud_velocity * TIME) * 0.023;
	float c = 0.65 * value_noise(cloud_uv) + 0.35 * value_noise(cloud_uv * 2.1 + vec2(4.2, 1.7));
	float c_shadow = smoothstep(1.0 - cloud_coverage - 0.09, 1.0 - cloud_coverage + 0.11, c);
	vec3 cloud_tint = mix(vec3(1.0), vec3(0.72, 0.78, 0.90), c_shadow * cloud_shadow_strength);

	ALBEDO = base * cloud_tint;
	ROUGHNESS = roughness_val;
	METALLIC = metallic_val * 0.65;
	SPECULAR = specular_val;
}
