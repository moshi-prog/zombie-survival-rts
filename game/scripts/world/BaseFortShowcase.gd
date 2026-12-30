extends Node3D
class_name BaseFortShowcase
## Constructs the player's starting Tier 1 Wooden Palisade settlement on the exact 4.0m snap grid
## with working hinged gate doors, night lighting (burn barrels & watchtower spotlights),
## Livestock Food Farm, Scrap Foundry, and 5-Seat Army Jeep.

var gate_open: bool = false
var _door_left: Node3D = null
var _door_right: Node3D = null
var _door_angle_current: float = 0.0
var _door_angle_target: float = 0.0
var _night_lights: Array[Light3D] = []
var _flicker_lights: Array[OmniLight3D] = []
var _night_factor: float = 0.0
var _t: float = 0.0


func build_starter_base() -> void:
	# --- 1. Snapped 8x8 Tier 1 Wooden Palisade Perimeter (tile centers: -14,-10,-6,-2,2,6,10,14) ---
	# Exact orientation convention from ASSET_SYNC.md:
	# North = 0 deg, East = -90 deg, South = 180 deg, West = +90 deg
	# Corner (+X & +Z): NW = 0 deg, NE = -90 deg, SE = 180 deg, SW = +90 deg

	# North wall (Z = -14)
	_place_piece("wall_wood_corner", Vector3(-14, 0, -14), 0.0)
	for x in [-10, -6, -2, 2, 6, 10]:
		_place_piece("wall_wood_straight", Vector3(x, 0, -14), 0.0)
	_place_piece("tower_wood_watchtower", Vector3(14, 0, -14), -90.0, true)

	# East wall (X = +14)
	for z in [-10, -6, -2, 2, 6, 10]:
		_place_piece("wall_wood_straight", Vector3(14, 0, z), -90.0)
	_place_piece("wall_wood_corner", Vector3(14, 0, 14), 180.0)

	# West wall (X = -14)
	for z in [-10, -6, -2, 2, 6, 10]:
		_place_piece("wall_wood_straight", Vector3(-14, 0, z), 90.0)
	_place_piece("tower_wood_watchtower", Vector3(-14, 0, 14), 90.0, true)

	# South wall (Z = +14) with centered 8.0m Hinged Fort Gate spanning X in [-4, +4] — 100% FLUSH!
	for x in [-10, -6, 6, 10]:
		_place_piece("wall_wood_straight", Vector3(x, 0, 14), 180.0)
	_build_hinged_south_gate(Vector3(0, 0, 14))

	# Outer Wooden Spike defenses flanking the South entrance
	_place_piece("fort_wood_spikes", Vector3(-10, 0, 17.2), 180.0)
	_place_piece("fort_wood_spikes", Vector3(-6, 0, 17.2), 180.0)
	_place_piece("fort_wood_spikes", Vector3(6, 0, 17.2), 180.0)
	_place_piece("fort_wood_spikes", Vector3(10, 0, 17.2), 180.0)

	# --- 2. Starter Base Buildings Inside the Courtyard ---
	_place_building("hq_fire_station", Vector3(0.0, 0.0, -5.5), 0.0)
	_place_building("farm_chicken_coop", Vector3(-7.6, 0.0, 3.0), 90.0)
	_place_building("scrap_foundry", Vector3(7.8, 0.0, -4.0), -90.0)

	# Parked 5-Seat Army Jeep inside the yard (ready for Milestone 2 troop boarding!)
	var jeep := AssetCatalog.instantiate_model("vehicle_army_jeep", 145.0, true)
	if jeep != null:
		jeep.name = "StarterArmyJeep"
		jeep.position = Vector3(7.2, 0.0, 6.2)
		jeep.rotation_degrees.y = -24.0
		add_child(jeep)

	# --- 3. Warm Night-Lighting Burn Barrels (Courtyard & Gate) ---
	var barrel_positions: Array[Vector3] = [
		Vector3(-4.6, 0.0, -2.0),
		Vector3(4.6, 0.0, -2.0),
		Vector3(-4.2, 0.0, 10.6),
		Vector3(4.2, 0.0, 10.6),
	]
	for bp in barrel_positions:
		var barrel := AssetCatalog.instantiate_model("prop_burn_barrel", 130.0, true)
		if barrel != null:
			barrel.position = bp
			add_child(barrel)
			var fire := OmniLight3D.new()
			fire.position = Vector3(0.0, 2.35, 0.0)
			fire.light_color = Color(1.0, 0.62, 0.24)
			fire.light_energy = 0.0
			fire.omni_range = 15.0
			fire.omni_attenuation = 1.45
			fire.shadow_enabled = false
			barrel.add_child(fire)
			_flicker_lights.append(fire)
			_night_lights.append(fire)

	# Subtle HQ entrance warm porch glow at night
	var hq_light := OmniLight3D.new()
	hq_light.position = Vector3(0.0, 4.2, -1.0)
	hq_light.light_color = Color(1.0, 0.85, 0.56)
	hq_light.light_energy = 0.0
	hq_light.omni_range = 16.0
	hq_light.omni_attenuation = 1.5
	add_child(hq_light)
	_night_lights.append(hq_light)


func toggle_gate() -> bool:
	gate_open = not gate_open
	_door_angle_target = deg_to_rad(-95.0) if gate_open else 0.0
	return gate_open


func set_night_light_factor(factor: float) -> void:
	_night_factor = factor
	for l in _night_lights:
		if not is_instance_valid(l):
			continue
		if l is SpotLight3D:
			l.light_energy = factor * 7.5
		else:
			l.light_energy = factor * 2.8
		l.visible = factor > 0.04


func _process(delta: float) -> void:
	_t += delta
	# Smooth hinged wooden gate swing
	if _door_left != null and _door_right != null:
		_door_angle_current = lerpf(_door_angle_current, _door_angle_target, minf(1.0, delta * 6.5))
		_door_left.rotation.y = _door_angle_current
		_door_right.rotation.y = -_door_angle_current

	# Subtle campfire/burn-barrel flicker during night
	if _night_factor > 0.05:
		for i in range(_flicker_lights.size()):
			var fl := _flicker_lights[i]
			if is_instance_valid(fl):
				var wave := 1.0 + sin(_t * 7.2 + float(i) * 1.9) * 0.10 + cos(_t * 13.0 + float(i)) * 0.06
				fl.light_energy = _night_factor * 3.1 * wave


func _build_hinged_south_gate(pos: Vector3) -> void:
	var frame := AssetCatalog.instantiate_model("wall_wood_gate_frame", 160.0, true)
	if frame == null:
		return
	frame.name = "SouthFortGate"
	frame.position = pos
	frame.rotation_degrees.y = 180.0
	add_child(frame)

	# Exact hinge mounts from ASSET_SYNC.md Section 3: (-1.4, 0, -0.4) & (+1.4, 0, -0.4)
	_door_left = AssetCatalog.instantiate_model("wall_wood_gate_door_left", 160.0, true)
	if _door_left != null:
		_door_left.position = Vector3(-1.4, 0.0, -0.4)
		frame.add_child(_door_left)

	_door_right = AssetCatalog.instantiate_model("wall_wood_gate_door_right", 160.0, true)
	if _door_right != null:
		_door_right.position = Vector3(1.4, 0.0, -0.4)
		frame.add_child(_door_right)


func _place_piece(model_id: String, pos: Vector3, yaw_deg: float, add_spotlight: bool = false) -> void:
	var inst := AssetCatalog.instantiate_model(model_id, 160.0, true)
	if inst == null:
		return
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	add_child(inst)

	if add_spotlight:
		var spot := SpotLight3D.new()
		spot.position = Vector3(0.0, 5.4, 0.0)
		spot.rotation_degrees = Vector3(-34.0, 145.0 if pos.x < 0.0 else -35.0, 0.0)
		spot.light_color = Color(1.0, 0.93, 0.72)
		spot.light_energy = 0.0
		spot.spot_range = 32.0
		spot.spot_angle = 36.0
		spot.shadow_enabled = false
		inst.add_child(spot)
		_night_lights.append(spot)


func _place_building(model_id: String, pos: Vector3, yaw_deg: float) -> void:
	var inst := AssetCatalog.instantiate_model(model_id, 175.0, true)
	if inst == null:
		return
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	add_child(inst)
