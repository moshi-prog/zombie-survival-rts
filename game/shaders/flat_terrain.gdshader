shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Stylized faceted flat-shaded terrain with animated moving cloud shadows
uniform float roughness_val : hint_range(0.0, 1.0) = 0.90;
uniform float specular_val : hint_range(0.0, 1.0) = 0.12;
uniform vec2 cloud_velocity = vec2(2.4, 1.35);
uniform float cloud_scale = 0.017;
uniform float cloud_shadow_strength : hint_range(0.0, 0.75) = 0.34;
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

float cloud_fbm(vec2 p) {
	float v = 0.0;
	v += 0.62 * value_noise(p);
	v += 0.28 * value_noise(p * 2.07 + vec2(7.3, 2.9));
	v += 0.10 * value_noise(p * 4.19 - vec2(3.1, 5.4));
	return v;
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Crisp true flat-shaded facet normal in view space (sign-guarded against winding flips)
	vec3 face_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(face_n, NORMAL) < 0.0) {
		face_n = -face_n;
	}
	NORMAL = face_n;

	// Subtle stylized surface grain so courtyard & grass facets feel tactile, never plastic
	float micro = value_noise(v_world_pos.xz * 0.55) * 0.075 - 0.0375;
	vec3 base_col = clamp(COLOR.rgb + vec3(micro, micro * 0.9, micro * 0.6), 0.0, 1.0);

	// Sweeping stylized moving cloud shadows across the open world
	vec2 cloud_uv = (v_world_pos.xz - cloud_velocity * TIME) * 0.023;
	float c = cloud_fbm(cloud_uv);
	float c_shadow = smoothstep(1.0 - cloud_coverage - 0.09, 1.0 - cloud_coverage + 0.11, c);
	// Tint shadowed areas crisp cool sky-blue for unmistakable moving cloud shadows!
	vec3 cloud_tint = mix(vec3(1.0), vec3(0.56, 0.66, 0.84), c_shadow * cloud_shadow_strength);

	ALBEDO = base_col * cloud_tint;
	ROUGHNESS = roughness_val;
	SPECULAR = specular_val;
	METALLIC = 0.0;
}
