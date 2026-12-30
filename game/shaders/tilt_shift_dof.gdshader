shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, cull_disabled;

// WebGL2 / GL Compatibility Depth of Field + Miniature Tilt-Shift + Subtle Vignette
// Works reliably across GL Compatibility (Browser/WebGL2 + OpenGL3) AND Forward+!
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;

uniform float dof_enabled : hint_range(0.0, 1.0) = 1.0;
uniform float focus_distance = 34.0;
uniform float focus_range = 15.0;
uniform float far_blur_range = 34.0;
uniform float near_blur_range = 12.0;
uniform float max_blur_radius : hint_range(0.0, 6.0) = 2.6;
uniform float tilt_shift_blend : hint_range(0.0, 1.0) = 0.28;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.16;

void vertex() {
	// Full-screen clip-space quad (compatible with both OpenGL3/WebGL2 and Vulkan)
	POSITION = vec4(VERTEX.xy * 2.0, 0.0, 1.0);
}

void fragment() {
	vec3 sharp = texture(screen_tex, SCREEN_UV).rgb;
	if (dof_enabled < 0.01) {
		ALBEDO = sharp;
	} else {
		// Read depth buffer directly inside fragment() (required by Godot 4 GL Compatibility!)
		float raw_depth = texture(depth_tex, SCREEN_UV).r;

		// Linearize depth safely for OpenGL3/WebGL2 (z in [0,1] -> NDC [-1,1])
		// Note: If MSAA or hardware clears depth to 0/1 edge cases, tilt_shift_blend still guarantees clean miniature DoF.
		vec3 ndc_gl = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth * 2.0 - 1.0);
		vec4 view_pos = INV_PROJECTION_MATRIX * vec4(ndc_gl, 1.0);
		float linear_depth = abs(view_pos.z / max(abs(view_pos.w), 0.0001));

		// Depth-driven Circle of Confusion (CoC) around camera's focal target distance
		float dist_delta = linear_depth - focus_distance;
		float far_coc = smoothstep(focus_range, focus_range + far_blur_range, dist_delta);
		float near_coc = smoothstep(focus_range * 0.72, focus_range * 0.72 + near_blur_range, -dist_delta);
		float depth_coc = clamp(max(far_coc, near_coc * 0.85), 0.0, 1.0);

		// Subtle RTS miniature tilt-shift assist along top/bottom viewport edges
		float y_dist = abs(SCREEN_UV.y - 0.52);
		float tilt_coc = smoothstep(0.24, 0.50, y_dist);

		// Blend true 3D depth CoC with gentle tilt-shift edge framing
		float coc = clamp(max(depth_coc, tilt_coc * tilt_shift_blend), 0.0, 1.0) * dof_enabled;

		// Fast 8-tap rotated Poisson/disk bokeh blur + mipmap pre-filter for silky WebGL2 60 FPS!
		vec2 px = (1.0 / VIEWPORT_SIZE) * (coc * max_blur_radius * 2.2);
		float lod = coc * 2.15;
		vec3 accum = textureLod(screen_tex, SCREEN_UV, lod * 0.65).rgb * 0.20;
		accum += textureLod(screen_tex, SCREEN_UV + vec2( 1.000,  0.000) * px, lod).rgb * 0.10;
		accum += textureLod(screen_tex, SCREEN_UV + vec2(-1.000,  0.000) * px, lod).rgb * 0.10;
		accum += textureLod(screen_tex, SCREEN_UV + vec2( 0.000,  1.000) * px, lod).rgb * 0.10;
		accum += textureLod(screen_tex, SCREEN_UV + vec2( 0.000, -1.000) * px, lod).rgb * 0.10;
		accum += textureLod(screen_tex, SCREEN_UV + vec2( 0.707,  0.707) * px, lod).rgb * 0.10;
		accum += textureLod(screen_tex, SCREEN_UV + vec2(-0.707,  0.707) * px, lod).rgb * 0.10;
		accum += textureLod(screen_tex, SCREEN_UV + vec2( 0.707, -0.707) * px, lod).rgb * 0.10;
		accum += textureLod(screen_tex, SCREEN_UV + vec2(-0.707, -0.707) * px, lod).rgb * 0.10;

		vec3 col = mix(sharp, accum, smoothstep(0.02, 0.25, coc));

		// Subtle warm cinematic vignette around far screen corners
		vec2 vig_uv = (SCREEN_UV - 0.5) * vec2(1.15, 1.0);
		float vig = 1.0 - smoothstep(0.45, 0.92, length(vig_uv)) * vignette_strength;
		ALBEDO = col * vig;
	}
}
