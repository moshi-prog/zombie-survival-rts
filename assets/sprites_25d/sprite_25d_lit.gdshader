shader_type spatial;
// Crisp 2.5D Multi-Directional Pixel-Art Billboard Shader with Dynamic 3D Normal-Map Lighting & Emission.
// Designed for Godot 4.8 (GL Compatibility / WebGL2 + Desktop) using baked sheets in `assets/sprites_25d/units/`.
//
// Features:
//   - Nearest-neighbor pixel-art filtering (zero blur!)
//   - Dynamic 3D lighting from OmniLight3D campfires/torches, SpotLight3D watchtowers & DirectionalLight3D sun
//     via OpenGL tangent-space Normal Maps (*_normal.png)
//   - Emissive glow pass (*_emission.png) for eyes, visors, Power Sword, flames, acid sacs & heal VFX
//   - Alpha scissor depth write -> casts crisp 3D shadows & works cleanly with SSAO / Tilt-Shift DoF!
//
// Usage (QuadMesh sized ~4.32m x 4.32m with center_offset = Vector3(0, 1.66, 0) matching half_h=2.16, center_y=1.66):
//   Update `frame_col` (0..19) for animation frame and `dir_row` (0..7) for camera-relative 8-way direction:
//     var rel_x := unit_fwd.dot(cam_right)
//     var rel_z := unit_fwd.dot(cam_back)
//     var dir_row := int(round(rad_to_deg(atan2(-rel_x, rel_z)) / 45.0)) & 7

render_mode depth_draw_opaque, cull_disabled, diffuse_lambert, specular_schlick_ggx;

uniform sampler2D albedo_tex   : source_color, filter_nearest, repeat_disable;
uniform sampler2D normal_tex   : hint_normal,  filter_nearest, repeat_disable;
uniform sampler2D emission_tex : source_color, filter_nearest, repeat_disable;

uniform int hframes = 20;
uniform int vframes = 8;
uniform int frame_col = 0;   // 0..3 Idle | 4..9 Walk | 10..15 Attack | 16..19 Death
uniform int dir_row   = 0;   // 0:S, 1:SW, 2:W, 3:NW, 4:N, 5:NE, 6:E, 7:SE

uniform float normal_depth : hint_range(0.0, 2.0) = 1.0;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.85;
uniform float emission_strength : hint_range(0.0, 5.0) = 1.8;
uniform vec4 modulate : source_color = vec4(1.0, 1.0, 1.0, 1.0);

void vertex() {
	// Camera-facing billboard preserving object scale so OpenGL tangent normals align with camRight/camUp/camDir
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float sz = length(MODEL_MATRIX[2].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz * sx, 0.0),
		vec4(INV_VIEW_MATRIX[1].xyz * sy, 0.0),
		vec4(INV_VIEW_MATRIX[2].xyz * sz, 0.0),
		MODEL_MATRIX[3]
	);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}

void fragment() {
	vec2 cell_size = vec2(1.0 / float(hframes), 1.0 / float(vframes));
	vec2 cell_uv = (vec2(float(frame_col), float(dir_row)) + UV) * cell_size;

	vec4 alb = texture(albedo_tex, cell_uv) * modulate;
	if (alb.a < 0.5) {
		discard;
	}

	vec3 nrm = texture(normal_tex, cell_uv).rgb;
	vec3 emi = texture(emission_tex, cell_uv).rgb;

	ALBEDO = alb.rgb;
	ALPHA = 1.0;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = roughness_val;
	SPECULAR = 0.15;
	NORMAL_MAP = nrm;
	NORMAL_MAP_DEPTH = normal_depth;
	EMISSION = emi * emission_strength;
}
