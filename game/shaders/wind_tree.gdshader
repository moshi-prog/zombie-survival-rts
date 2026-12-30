shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Stylized flat-shaded windy trees:
// Anchored firmly at Y=0 roots, smooth trunk bend + rolling wind gusts + lively canopy flutter.
uniform vec2 wind_dir = vec2(0.84, 0.54);
uniform float wind_strength : hint_range(0.0, 2.0) = 1.0;
uniform float wind_speed : hint_range(0.2, 5.0) = 1.95;
uniform vec2 cloud_velocity = vec2(2.4, 1.35);
uniform float cloud_scale = 0.017;
uniform float cloud_shadow_strength : hint_range(0.0, 0.75) = 0.30;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.46;

varying vec3 v_world_pos;
varying float v_height_fac;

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
	vec3 world_origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_pos = wp;

	// Height weight: roots at Y=0 stay pinned, upper trunk & canopy bend smoothly
	float h = clamp(VERTEX.y / 4.2, 0.0, 1.25);
	float bend_mask = pow(h, 1.55);
	float canopy_mask = smoothstep(1.35, 3.1, VERTEX.y);
	v_height_fac = h;

	vec2 wdir = normalize(wind_dir);
	// Broad rolling wind gust wave traveling across the forest
	float phase = dot(world_origin.xz, wdir) * 0.14 - TIME * wind_speed;
	float gust = 0.55 + 0.45 * sin(phase * 0.55 + 1.1);
	float main_sway = (sin(phase) * 0.72 + sin(phase * 1.9 + 0.7) * 0.28) * gust;

	// Secondary lively leaf/branch flutter in canopy
	float leaf_phase = TIME * (wind_speed * 2.65) + wp.x * 1.35 + wp.z * 1.15 + wp.y * 0.85;
	float flutter_x = sin(leaf_phase) * 0.095 * canopy_mask;
	float flutter_z = cos(leaf_phase * 1.17 + 0.9) * 0.075 * canopy_mask;
	float flutter_y = sin(leaf_phase * 1.43) * 0.045 * canopy_mask;

	// Convert world-space wind displacement cleanly back into local mesh space
	vec3 world_disp = vec3(
		wdir.x * main_sway * 0.34 * bend_mask + flutter_x,
		-abs(main_sway) * 0.06 * bend_mask + flutter_y,
		wdir.y * main_sway * 0.34 * bend_mask + flutter_z
	) * wind_strength;

	vec3 local_disp = (inverse(MODEL_MATRIX) * vec4(world_disp, 0.0)).xyz;
	VERTEX += local_disp;
}

void fragment() {
	// Crisp true flat-shaded facet normals (updates dynamically as the tree bends!)
	vec3 face_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(face_n, NORMAL) < 0.0) {
		face_n = -face_n;
	}
	NORMAL = face_n;

	// Moving cloud shadow modulation
	vec2 cloud_uv = (v_world_pos.xz - cloud_velocity * TIME) * 0.023;
	float c = 0.65 * value_noise(cloud_uv) + 0.35 * value_noise(cloud_uv * 2.1 + vec2(4.2, 1.7));
	float c_shadow = smoothstep(1.0 - cloud_coverage - 0.10, 1.0 - cloud_coverage + 0.12, c);
	vec3 cloud_tint = mix(vec3(1.0), vec3(0.68, 0.76, 0.90), c_shadow * cloud_shadow_strength);

	// Lush vibrant evergreen crown lift (keeps shadow side rich green, sunlit crown warm emerald!)
	float crown_lift = mix(1.08, 1.48, clamp(v_height_fac, 0.0, 1.0));
	ALBEDO = clamp(COLOR.rgb * crown_lift * cloud_tint, 0.0, 1.0);
	ROUGHNESS = 0.85;
	SPECULAR = 0.16;
	METALLIC = 0.0;
}
