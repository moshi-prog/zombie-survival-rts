extends Node3D
class_name DayNightController
## Drives the 24-hour Day/Night lighting cycle with:
## - 4-Split Cascaded Shadow Maps (SHADOW_PARALLEL_4_SPLITS) with smooth split blending
## - Godot 4.8 GL Compatibility SSAO, AgX Tonemapping, Glow/Bloom & Color Grading
## - Warm golden sunlight vs. cool atmospheric shadow fill so flat-shaded low-poly facets POP!
## - Synchronized moving cloud shadow intensity across terrain, grass, trees & props.

signal night_factor_changed(factor: float)

var sun_light: DirectionalLight3D
var world_env: WorldEnvironment
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _last_night_factor: float = -1.0
var _cloud_system: CloudSystem = null


func set_cloud_system(cs: CloudSystem) -> void:
	_cloud_system = cs
	_apply_lighting_for_hour(GameState.time_of_day)


func _ready() -> void:
	# 1. Sun / Moon Directional Light with true 4-Split Cascaded Shadows (PSSM)!
	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunMoonLight"
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun_light.directional_shadow_blend_splits = true
	sun_light.directional_shadow_split_1 = 0.08
	sun_light.directional_shadow_split_2 = 0.22
	sun_light.directional_shadow_split_3 = 0.48
	sun_light.directional_shadow_max_distance = 135.0
	sun_light.directional_shadow_fade_start = 0.85
	sun_light.shadow_bias = 0.025
	sun_light.shadow_normal_bias = 1.35
	sun_light.shadow_blur = 1.15
	add_child(sun_light)

	# 2. Procedural Stylized Sky
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_curve = 0.14
	_sky_mat.sun_angle_max = 28.0
	_sky_mat.sun_curve = 0.18
	var sky := Sky.new()
	sky.sky_material = _sky_mat

	# 3. Rich Stylized Environment (AgX + SSAO + Glow + Atmospheric Fog + Color Grading)
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_sky_contribution = 0.35
	_env.tonemap_mode = Environment.TONE_MAPPER_AGX
	_env.tonemap_exposure = 1.04

	# Contact Ambient Occlusion (supported in Godot 4.8 GL Compatibility!)
	_env.ssao_enabled = true
	_env.ssao_radius = 1.25
	_env.ssao_intensity = 1.15
	_env.ssao_power = 1.35
	_env.ssao_detail = 0.40
	_env.ssao_light_affect = 0.20

	# Subtle Warm Bloom on torches, burn barrels, spotlights, Molten Anvil & sunlit rims
	_env.glow_enabled = true
	_env.glow_intensity = 0.42
	_env.glow_strength = 0.70
	_env.glow_bloom = 0.08
	_env.glow_hdr_threshold = 1.05
	_env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT

	# Punchy stylized diorama color grading (vibrant without crushing shadows!)
	_env.adjustment_enabled = true
	_env.adjustment_brightness = 1.04
	_env.adjustment_contrast = 1.04
	_env.adjustment_saturation = 1.14

	# Atmospheric depth haze
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 68.0
	_env.fog_depth_end = 185.0
	_env.fog_depth_curve = 1.2

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = _env
	add_child(world_env)

	_apply_lighting_for_hour(GameState.time_of_day)


func _process(delta: float) -> void:
	if not GameState.time_paused and GameState.day_length_seconds > 1.0:
		var hours_per_sec := 24.0 / GameState.day_length_seconds
		var next_hour := GameState.time_of_day + hours_per_sec * delta
		var next_day := GameState.day_number
		if next_hour >= 24.0:
			next_hour -= 24.0
			next_day += 1
		GameState.set_time_state(next_day, next_hour)
	_apply_lighting_for_hour(GameState.time_of_day)


func toggle_day_night_preview() -> void:
	if GameState.is_night:
		GameState.set_time_state(GameState.day_number, 10.5)
	else:
		GameState.set_time_state(GameState.day_number, 22.5)
	_apply_lighting_for_hour(GameState.time_of_day)


func get_night_factor() -> float:
	return _compute_night_factor(GameState.time_of_day)


func _compute_night_factor(hour: float) -> float:
	# 0.0 during bright day (07:30..17:00), 1.0 during deep night (20:00..04:30)
	if hour >= 7.5 and hour <= 17.0:
		return 0.0
	if hour >= 20.0 or hour <= 4.5:
		return 1.0
	if hour > 17.0 and hour < 20.0:
		return smoothstep(17.0, 20.0, hour)
	return 1.0 - smoothstep(4.5, 7.5, hour)


func _apply_lighting_for_hour(hour: float) -> void:
	var night := _compute_night_factor(hour)
	var dusk_dawn := 0.0
	if hour >= 16.5 and hour <= 20.0:
		dusk_dawn = sin(clampf((hour - 16.5) / 3.5, 0.0, 1.0) * PI)
	elif hour >= 4.5 and hour <= 8.0:
		dusk_dawn = sin(clampf((hour - 4.5) / 3.5, 0.0, 1.0) * PI)

	# Angled golden sun casts rich, readable low-poly shadows across walls & trees!
	var sun_pitch := lerpf(-44.0, -28.0, dusk_dawn)
	var sun_yaw := lerpf(-44.0, 44.0, clampf((hour - 6.0) / 14.0, 0.0, 1.0))
	if night > 0.7:
		sun_pitch = -44.0
		sun_yaw = 32.0
	sun_light.rotation_degrees = Vector3(sun_pitch, sun_yaw, 0.0)

	# High-contrast warm golden sun vs. cool slate-blue moon
	var day_sun := Color(1.0, 0.94, 0.80)
	var dusk_sun := Color(1.0, 0.56, 0.28)
	var night_moon := Color(0.34, 0.46, 0.76)
	var base_sun := day_sun.lerp(dusk_sun, dusk_dawn * 0.88)
	sun_light.light_color = base_sun.lerp(night_moon, night)
	sun_light.light_energy = lerpf(1.42, 0.22, night)

	# Airy sky-blue shadow fill so shadowed faces stay rich & readable (never crushed pitch-black!)
	var day_amb := Color(0.54, 0.68, 0.88)
	var dusk_amb := Color(0.52, 0.36, 0.46)
	var night_amb := Color(0.06, 0.09, 0.16)
	_env.ambient_light_color = day_amb.lerp(dusk_amb, dusk_dawn * 0.7).lerp(night_amb, night)
	_env.ambient_light_energy = lerpf(0.62, 0.18, night)

	# Vibrant stylized sky & atmospheric depth fog
	var day_sky := Color(0.30, 0.58, 0.88)
	var dusk_sky := Color(0.72, 0.34, 0.24)
	var night_sky := Color(0.02, 0.03, 0.07)
	_sky_mat.sky_top_color = day_sky.lerp(dusk_sky, dusk_dawn * 0.75).lerp(night_sky, night)
	_sky_mat.sky_horizon_color = Color(0.74, 0.85, 0.92).lerp(Color(0.95, 0.54, 0.30), dusk_dawn * 0.85).lerp(Color(0.05, 0.08, 0.14), night)
	_sky_mat.ground_bottom_color = Color(0.22, 0.28, 0.18).lerp(Color(0.02, 0.02, 0.04), night)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color

	_env.fog_light_color = _sky_mat.sky_horizon_color
	_env.fog_depth_begin = lerpf(70.0, 40.0, night)
	_env.fog_depth_end = lerpf(185.0, 118.0, night)

	# Synchronize moving cloud shadow intensity (strong dappled sunshine by day, soft moonlight at night)
	var cloud_shadow := lerpf(0.38, 0.06, night)
	WorldChunk.set_cloud_shadow_strength(cloud_shadow)
	AssetCatalog.update_cloud_shadow_strength(cloud_shadow)
	if _cloud_system != null and is_instance_valid(_cloud_system):
		_cloud_system.set_lighting_state(night, dusk_dawn)

	if absf(night - _last_night_factor) > 0.008:
		_last_night_factor = night
		night_factor_changed.emit(night)
