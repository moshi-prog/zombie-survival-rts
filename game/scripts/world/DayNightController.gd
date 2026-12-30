extends Node3D
class_name DayNightController
## Drives the 24-hour Day/Night lighting cycle:
## Warm golden daytime for exploring/building -> very dark atmospheric night
## where torches, burn barrels, streetlamps, and watchtower spotlights illuminate the world.

signal night_factor_changed(factor: float)

var sun_light: DirectionalLight3D
var world_env: WorldEnvironment
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _last_night_factor: float = -1.0


func _ready() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.name = "SunMoonLight"
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun_light.directional_shadow_max_distance = 105.0 # Shadow culling for crisp 60 FPS
	sun_light.shadow_bias = 0.04
	add_child(sun_light)

	_sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = _sky_mat

	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.fog_enabled = true
	_env.fog_mode = Environment.FOG_MODE_DEPTH
	_env.fog_depth_begin = 72.0
	_env.fog_depth_end = 185.0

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

	# Sun angle sweeps cleanly overhead during day; subtle cool moon angle at night
	var sun_pitch := lerpf(-54.0, -34.0, dusk_dawn)
	var sun_yaw := lerpf(-38.0, 42.0, clampf((hour - 6.0) / 14.0, 0.0, 1.0))
	if night > 0.7:
		sun_pitch = -48.0
		sun_yaw = 28.0
	sun_light.rotation_degrees = Vector3(sun_pitch, sun_yaw, 0.0)

	# Light color & energy (very dark at night so torches & spotlights dramatically stand out)
	var day_sun := Color(1.0, 0.95, 0.85)
	var dusk_sun := Color(1.0, 0.58, 0.32)
	var night_moon := Color(0.28, 0.38, 0.62)
	var base_sun := day_sun.lerp(dusk_sun, dusk_dawn * 0.85)
	sun_light.light_color = base_sun.lerp(night_moon, night)
	sun_light.light_energy = lerpf(1.12, 0.14, night)

	# Ambient + Sky + Distance Fog
	var day_amb := Color(0.52, 0.58, 0.66)
	var night_amb := Color(0.04, 0.06, 0.10)
	_env.ambient_light_color = day_amb.lerp(night_amb, night)
	_env.ambient_light_energy = lerpf(0.44, 0.18, night)

	var day_sky := Color(0.42, 0.64, 0.84)
	var dusk_sky := Color(0.66, 0.36, 0.28)
	var night_sky := Color(0.02, 0.03, 0.06)
	_sky_mat.sky_top_color = day_sky.lerp(dusk_sky, dusk_dawn * 0.7).lerp(night_sky, night)
	_sky_mat.sky_horizon_color = Color(0.76, 0.83, 0.86).lerp(dusk_sky, dusk_dawn * 0.85).lerp(Color(0.04, 0.06, 0.11), night)
	_sky_mat.ground_bottom_color = Color(0.24, 0.28, 0.20).lerp(Color(0.02, 0.02, 0.04), night)
	_sky_mat.ground_horizon_color = _sky_mat.sky_horizon_color

	_env.fog_light_color = _sky_mat.sky_horizon_color
	_env.fog_depth_begin = lerpf(82.0, 42.0, night)
	_env.fog_depth_end = lerpf(195.0, 118.0, night)

	if absf(night - _last_night_factor) > 0.008:
		_last_night_factor = night
		night_factor_changed.emit(night)
