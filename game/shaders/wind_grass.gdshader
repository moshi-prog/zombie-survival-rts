shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

// Stylized flat-shaded swaying grass clusters (MultiMeshInstance3D GPU instanced)
uniform vec2 wind_dir = vec2(0.84, 0.54);
uniform float wind_strength : hint_range(0.0, 2.0) = 1.0;
uniform float wind_speed : hint_range(0.2, 5.0) = 2.25;
uniform vec2 cloud_velocity = vec2(2.4, 1.35);
uniform float cloud_scale = 0.017;
uniform float cloud_shadow_strength : hint_range(0.0, 0.75) = 0.34;
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.46;

varying vec3 v_world_pos;
varying float v_tip;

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
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_pos = wp;
	// Base of tuft sits at Y=0, tips rise to ~0.58m
	float tip = clamp(VERTEX.y / 0.55, 0.0, 1.0);
	v_tip = tip;

	vec2 wdir = normalize(wind_dir);
	// Rolling wind wave rippling visibly across the meadow
	float wave_coord = dot(wp.xz, wdir) * 0.24 - TIME * wind_speed;
	float gust = 0.5 + 0.5 * sin(dot(wp.xz, wdir) * 0.065 - TIME * 0.95);
	float sway = (sin(wave_coord) * 0.65 + cos(wave_coord * 1.7 + wp.x * 0.4) * 0.35) * (0.55 + 0.75 * gust);

	float bend = tip * tip * 0.26 * wind_strength;
	vec3 world_disp = vec3(wdir.x * sway * bend, -abs(sway) * 0.05 * tip, wdir.y * sway * bend);
	VERTEX += (inverse(MODEL_MATRIX) * vec4(world_disp, 0.0)).xyz;
}

void fragment() {
	vec3 face_n = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	if (dot(face_n, NORMAL) < 0.0) {
		face_n = -face_n;
	}
	NORMAL = face_n;

	vec2 cloud_uv = (v_world_pos.xz - cloud_velocity * TIME) * 0.023;
	float c = 0.65 * value_noise(cloud_uv) + 0.35 * value_noise(cloud_uv * 2.1 + vec2(4.2, 1.7));
	float c_shadow = smoothstep(1.0 - cloud_coverage - 0.09, 1.0 - cloud_coverage + 0.11, c);
	vec3 cloud_tint = mix(vec3(1.0), vec3(0.58, 0.68, 0.86), c_shadow * cloud_shadow_strength);

	// Darker grounded roots -> bright sun-kissed blade tips
	vec3 col = COLOR.rgb * mix(0.68, 1.24, v_tip) * cloud_tint;
	ALBEDO = clamp(col, 0.0, 1.0);
	ROUGHNESS = 0.86;
	SPECULAR = 0.12;
	METALLIC = 0.0;
}
