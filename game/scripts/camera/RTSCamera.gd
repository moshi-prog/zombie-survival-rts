extends Node3D
class_name RTSCamera
## Smooth 3D Open-World RTS Camera (WASD/Arrows/Middle-drag pan, wheel zoom, Q/E orbit)
## enhanced with `game-feel` real-time trauma screen shake (Time.get_ticks_usec) +
## overlapping-safe hit-stop owner + reduce-shake accessibility toggle.

@export var pan_speed: float = 34.0
@export var fast_pan_multiplier: float = 2.0
@export var zoom_min: float = 16.0
@export var zoom_max: float = 68.0
@export var zoom_step: float = 4.5
@export var orbit_speed: float = 1.65
@export var pitch_deg_near: float = -42.0
@export var pitch_deg_far: float = -58.0
@export var smoothing: float = 11.0

# Trauma screen shake (runs on real-time usec so hit-stop never freezes shake off-center!)
@export_range(0.2, 5.0) var shake_decay: float = 1.8
@export var shake_max_offset: float = 0.85
@export var shake_strength: float = 0.85 # Accessibility: toggleable 0.0 / 0.85
var shake_enabled: bool = true

var target_position: Vector3 = Vector3(0.0, 0.0, 4.0)
var target_yaw: float = deg_to_rad(32.0)
var target_zoom: float = 34.0

var _current_yaw: float = deg_to_rad(32.0)
var _current_zoom: float = 34.0
var _middle_dragging: bool = false
var _last_mouse_pos: Vector2 = Vector2.ZERO
var _camera: Camera3D
var _pivot: Node3D

# Trauma & Hit-stop single owner state
var _trauma: float = 0.0
var _shake_t: float = 0.0
var _shake_last_usec: int = 0
var _hitstop_until_usec: int = 0
var _hitstop_prev_scale: float = 1.0


func _ready() -> void:
	_pivot = Node3D.new()
	_pivot.name = "PitchPivot"
	add_child(_pivot)

	_camera = Camera3D.new()
	_camera.name = "Camera3D"
	_camera.fov = 44.0
	_camera.near = 0.5
	_camera.far = 240.0
	_camera.current = true
	_pivot.add_child(_camera)

	global_position = target_position
	_apply_rig_transform()


func _exit_tree() -> void:
	_trauma = 0.0
	_restore_hitstop()


func get_camera() -> Camera3D:
	return _camera


func focus_world_point(point: Vector3) -> void:
	target_position = Vector3(point.x, 0.0, point.z)


func add_trauma(amount: float) -> void:
	if not shake_enabled or shake_strength <= 0.0:
		return
	if _trauma <= 0.0:
		_shake_last_usec = Time.get_ticks_usec()
	_trauma = minf(_trauma + maxf(0.0, amount), 1.0)


func trigger_hit_stop(duration: float = 0.055, slow_scale: float = 0.08) -> void:
	if duration <= 0.0 or not is_inside_tree():
		return
	if _hitstop_until_usec == 0:
		_hitstop_prev_scale = Engine.time_scale
	_hitstop_until_usec = maxi(_hitstop_until_usec, Time.get_ticks_usec() + ceili(duration * 1_000_000.0))
	Engine.time_scale = minf(Engine.time_scale, maxf(slow_scale, 0.02))


func _restore_hitstop() -> void:
	if _hitstop_until_usec > 0:
		Engine.time_scale = _hitstop_prev_scale
		_hitstop_until_usec = 0


func toggle_shake() -> bool:
	shake_enabled = not shake_enabled
	if not shake_enabled:
		_trauma = 0.0
	return shake_enabled


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			target_zoom = clampf(target_zoom - zoom_step, zoom_min, zoom_max)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			target_zoom = clampf(target_zoom + zoom_step, zoom_min, zoom_max)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_middle_dragging = mb.pressed
			_last_mouse_pos = mb.position
	elif event is InputEventMouseMotion and _middle_dragging:
		var mm := event as InputEventMouseMotion
		var delta_px: Vector2 = mm.position - _last_mouse_pos
		_last_mouse_pos = mm.position
		if Input.is_key_pressed(KEY_ALT):
			target_yaw -= delta_px.x * 0.006
		else:
			var scale_factor := _current_zoom * 0.0022
			var right := global_transform.basis.x
			right.y = 0.0
			right = right.normalized()
			var forward := -global_transform.basis.z
			forward.y = 0.0
			forward = forward.normalized()
			target_position += (-right * delta_px.x + forward * delta_px.y) * scale_factor


func _process(delta: float) -> void:
	# 1. Real-time Hit-Stop expiry (independent of Engine.time_scale!)
	if _hitstop_until_usec > 0 and Time.get_ticks_usec() >= _hitstop_until_usec:
		_restore_hitstop()

	var move_input := Vector2.ZERO
	if Input.is_action_pressed("cam_right"):
		move_input.x += 1.0
	if Input.is_action_pressed("cam_left"):
		move_input.x -= 1.0
	if Input.is_action_pressed("cam_forward"):
		move_input.y += 1.0
	if Input.is_action_pressed("cam_back"):
		move_input.y -= 1.0

	if move_input.length_squared() > 0.001:
		move_input = move_input.normalized()
		var speed := pan_speed * (_current_zoom / 34.0)
		if Input.is_key_pressed(KEY_SHIFT):
			speed *= fast_pan_multiplier
		var right := Vector3(cos(_current_yaw), 0.0, -sin(_current_yaw))
		var forward := Vector3(-sin(_current_yaw), 0.0, -cos(_current_yaw))
		target_position += (right * move_input.x + forward * move_input.y) * speed * delta

	if Input.is_action_pressed("cam_rotate_left"):
		target_yaw += orbit_speed * delta
	if Input.is_action_pressed("cam_rotate_right"):
		target_yaw -= orbit_speed * delta
	if Input.is_action_just_pressed("cam_center_hq"):
		focus_world_point(Vector3.ZERO)

	var t := 1.0 - exp(-smoothing * delta)
	global_position = global_position.lerp(target_position, t)
	_current_yaw = lerp_angle(_current_yaw, target_yaw, t)
	_current_zoom = lerpf(_current_zoom, target_zoom, t)
	_apply_rig_transform()


func _apply_rig_transform() -> void:
	rotation = Vector3(0.0, _current_yaw, 0.0)
	var zoom_ratio := inverse_lerp(zoom_min, zoom_max, _current_zoom)
	var pitch_deg := lerpf(pitch_deg_near, pitch_deg_far, zoom_ratio)
	_pivot.rotation = Vector3(deg_to_rad(pitch_deg), 0.0, 0.0)

	var shake_offset := Vector3.ZERO
	if _trauma > 0.0:
		var now := Time.get_ticks_usec()
		var real_dt := clampf((now - _shake_last_usec) / 1_000_000.0, 0.0, 0.1)
		_shake_last_usec = now
		_trauma = maxf(_trauma - shake_decay * real_dt, 0.0)
		var mag := _trauma * _trauma * shake_strength * shake_max_offset
		_shake_t += real_dt * 34.0
		shake_offset = Vector3(sin(_shake_t * 1.7) * mag, sin(_shake_t * 2.3) * mag * 0.7, 0.0)

	_camera.position = Vector3(0.0, 0.0, _current_zoom) + shake_offset


func screen_to_ground(screen_pos: Vector2, ground_y: float = 0.0) -> Dictionary:
	if _camera == null:
		return {"hit": false, "point": Vector3.ZERO}
	var origin := _camera.project_ray_origin(screen_pos)
	var dir := _camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return {"hit": false, "point": Vector3.ZERO}
	var dist := (ground_y - origin.y) / dir.y
	if dist < 0.0:
		return {"hit": false, "point": Vector3.ZERO}
	return {"hit": true, "point": origin + dir * dist}


func is_aabb_in_frustum(aabb: AABB) -> bool:
	if _camera == null:
		return true
	var planes: Array[Plane] = _camera.get_frustum()
	for p in planes:
		var pv := Vector3(
			aabb.position.x if p.normal.x >= 0.0 else aabb.end.x,
			aabb.position.y if p.normal.y >= 0.0 else aabb.end.y,
			aabb.position.z if p.normal.z >= 0.0 else aabb.end.z
		)
		if p.is_point_over(pv):
			return false
	return true
