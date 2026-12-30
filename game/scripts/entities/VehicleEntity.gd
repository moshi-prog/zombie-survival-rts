extends Node3D
class_name VehicleEntity
## Interactive 5-Seat Army Jeep (vehicle_army_jeep.glb) with real Seat_0..Seat_4
## troop boarding slots, fast open-world driving, and automatic night headlights.

signal passengers_changed()

const MAX_SEATS: int = 5
const FALLBACK_SEAT_OFFSETS: Array[Vector3] = [
	Vector3(-0.46, 0.88, -0.26),
	Vector3(0.46, 0.88, -0.26),
	Vector3(-0.58, 0.90, 0.86),
	Vector3(0.0, 0.96, 1.02),
	Vector3(0.58, 0.90, 0.86),
]

var display_name: String = "5-Seat Army Jeep"
var role_label: String = "Fast Open-World Troop Transport"
var portrait_id: String = "portrait_vehicle_army_jeep"

var max_hp: int = 620
var hp: int = 620
var move_speed: float = 13.5
var is_selected: bool = false
var has_move_target: bool = false
var move_target: Vector3 = Vector3.ZERO

var passengers: Array = [] # Array[UnitEntity]
var _seat_nodes: Array[Node3D] = []
var _model_root: Node3D = null
var _selection_ring: MeshInstance3D = null
var _headlights: Array[SpotLight3D] = []
var _night_factor: float = 0.0


func setup() -> void:
	name = "ArmyJeep_%s" % str(get_instance_id()).right(4)
	_model_root = AssetCatalog.instantiate_model("vehicle_army_jeep", 160.0, true)
	if _model_root != null:
		add_child(_model_root)

	# Locate the 5 real glTF Seat_0..Seat_4 nodes exported in vehicle_army_jeep.glb
	_seat_nodes.clear()
	for i in range(MAX_SEATS):
		var seat: Node3D = null
		if _model_root != null:
			seat = _model_root.find_child("Seat_%d" % i, true, false) as Node3D
		if seat == null:
			seat = Node3D.new()
			seat.name = "Seat_%d" % i
			seat.position = FALLBACK_SEAT_OFFSETS[i]
			add_child(seat)
		_seat_nodes.append(seat)

	# Selection ring around the 4x4 chassis
	var torus := TorusMesh.new()
	torus.inner_radius = 2.15
	torus.outer_radius = 2.42
	torus.rings = 24
	torus.ring_segments = 8
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.26, 0.84, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.26, 0.84, 1.0)
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_selection_ring = MeshInstance3D.new()
	_selection_ring.mesh = torus
	_selection_ring.material_override = mat
	_selection_ring.position = Vector3(0.0, 0.08, 0.0)
	_selection_ring.scale = Vector3(1.0, 0.3, 1.0)
	_selection_ring.visible = false
	_selection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_selection_ring)

	# Twin front headlights facing -Z forward for night open-world driving!
	for x_off in [-0.72, 0.72]:
		var hl := SpotLight3D.new()
		hl.position = Vector3(x_off, 1.05, -2.25)
		hl.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
		hl.light_color = Color(1.0, 0.95, 0.78)
		hl.light_energy = 0.0
		hl.spot_range = 34.0
		hl.spot_angle = 38.0
		hl.shadow_enabled = false
		add_child(hl)
		_headlights.append(hl)


func set_selected(sel: bool) -> void:
	is_selected = sel
	if _selection_ring != null:
		_selection_ring.visible = sel


func set_night_light_factor(factor: float) -> void:
	_night_factor = factor
	for hl in _headlights:
		if is_instance_valid(hl):
			hl.light_energy = factor * 8.0
			hl.visible = factor > 0.05


func command_move_to(target: Vector3) -> void:
	move_target = Vector3(target.x, 0.0, target.z)
	has_move_target = true


func command_stop() -> void:
	has_move_target = false


func has_free_seat() -> bool:
	return passengers.size() < MAX_SEATS


func get_seat_count() -> int:
	return _seat_nodes.size()


func board_unit(unit: UnitEntity) -> bool:
	if unit == null or not has_free_seat() or passengers.has(unit):
		return false
	var seat_idx := passengers.size()
	var seat_node := _seat_nodes[seat_idx]
	unit.enter_vehicle(self, seat_node)
	passengers.append(unit)
	passengers_changed.emit()
	return true


func unload_all(world_units_root: Node3D) -> Array[UnitEntity]:
	var unloaded: Array[UnitEntity] = []
	var count := passengers.size()
	for i in range(count):
		var u := passengers[i] as UnitEntity
		if not is_instance_valid(u):
			continue
		var angle := (float(i) / maxf(1.0, float(count))) * TAU + rotation.y
		var drop_pos := global_position + Vector3(cos(angle) * 3.1, 0.0, sin(angle) * 3.1)
		drop_pos.y = 0.0
		u.exit_vehicle(world_units_root, drop_pos)
		unloaded.append(u)
	passengers.clear()
	passengers_changed.emit()
	return unloaded


func repair(amount: int) -> void:
	hp = mini(max_hp, hp + amount)


func _process(delta: float) -> void:
	if not has_move_target:
		return
	var to_target := move_target - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	if dist <= 0.65:
		has_move_target = false
		return
	var dir := to_target / dist
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 5.8))
	# Drive along forward heading smoothly
	var step := minf(dist, move_speed * delta)
	global_position += dir * step
