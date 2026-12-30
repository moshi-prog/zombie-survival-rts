extends Node3D
class_name BuildingEntity
## Real interactive player building, modular wall, hinged/sliding gate, watchtower,
## trap (wood spikes / barbed wire), livestock food farm, or night burn barrel.

signal destroyed(building: BuildingEntity)

var build_id: String = ""
var display_name: String = "Structure"
var portrait_id: String = "portrait_hq"
var kind: String = "building" # building | wall | gate | tower | trap
var wall_tier: int = 0
var grid_cell: Vector2i = Vector2i.ZERO
var grid_span: Vector2i = Vector2i(1, 1)
var yaw_deg: float = 0.0

var max_hp: int = 400
var hp: int = 400
var is_destroyed: bool = false
var is_hq: bool = false
var supply_bonus: int = 0
var food_rate: int = 0
var scrap_rate: int = 0
var heal_aura: int = 0
var tower_dmg: int = 0
var tower_range: float = 0.0
var tower_cd: float = 1.0
var trap_dmg: int = 0
var trap_slow: float = 1.0
var is_light_source: bool = false

# Gate state
var gate_open: bool = false
var _door_left: Node3D = null
var _door_right: Node3D = null
var _door_angle_cur: float = 0.0
var _door_angle_tgt: float = 0.0

# Visuals & runtime
var _visual_root: Node3D = null
var _current_model_id: String = ""
var _night_lights: Array[Light3D] = []
var _flicker_light: OmniLight3D = null
var _night_factor: float = 0.0
var _is_damaged_mesh: bool = false
var _action_timer: float = 0.0
var _t: float = 0.0
var _selection_ring: MeshInstance3D = null
var is_selected: bool = false

var _vfx_root: Node3D = null
var _get_allies_cb: Callable
var _get_zombies_cb: Callable


func setup(def: Dictionary, p_cell: Vector2i, p_yaw_deg: float, vfx_root: Node3D, get_allies: Callable, get_zombies: Callable) -> void:
	build_id = def["id"]
	display_name = def["name"]
	portrait_id = def.get("portrait_id", "portrait_hq")
	kind = def.get("kind", "building")
	wall_tier = def.get("wall_tier", 0)
	grid_cell = p_cell
	grid_span = def.get("grid_span", Vector2i(1, 1))
	yaw_deg = p_yaw_deg
	max_hp = def.get("max_hp", 400)
	hp = max_hp
	is_hq = def.get("is_hq", false)
	supply_bonus = def.get("supply_bonus", 0)
	food_rate = def.get("food_rate", 0)
	scrap_rate = def.get("scrap_rate", 0)
	heal_aura = def.get("heal_aura", 0)
	tower_dmg = def.get("tower_dmg", 0)
	tower_range = def.get("tower_range", 0.0)
	tower_cd = def.get("tower_cd", 1.0)
	trap_dmg = def.get("trap_dmg", 0)
	trap_slow = def.get("trap_slow", 1.0)
	is_light_source = def.get("is_light", false)

	_vfx_root = vfx_root
	_get_allies_cb = get_allies
	_get_zombies_cb = get_zombies
	name = "%s_%d_%d" % [build_id, grid_cell.x, grid_cell.y]

	rotation_degrees.y = yaw_deg
	_build_selection_ring()
	_swap_visual_model(def["model_id"])
	_setup_special_lights()


func _build_selection_ring() -> void:
	var rad := 2.4 if grid_span.x == 1 else 3.8
	var torus := TorusMesh.new()
	torus.inner_radius = rad - 0.16
	torus.outer_radius = rad
	torus.rings = 20
	torus.ring_segments = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.82, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.82, 1.0)
	mat.emission_energy_multiplier = 1.5
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_selection_ring = MeshInstance3D.new()
	_selection_ring.mesh = torus
	_selection_ring.material_override = mat
	_selection_ring.position.y = 0.08
	_selection_ring.scale = Vector3(1.0, 0.3, 1.0)
	_selection_ring.visible = false
	_selection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_selection_ring)


func set_selected(sel: bool) -> void:
	is_selected = sel
	if _selection_ring != null:
		_selection_ring.visible = sel


func play_placement_pop() -> void:
	if _visual_root == null or not is_instance_valid(_visual_root):
		return
	_visual_root.scale = Vector3(1.18, 0.72, 1.18)
	var tw := _visual_root.create_tween()
	tw.set_ignore_time_scale(true)
	tw.tween_property(_visual_root, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func set_wall_variant(model_id: String, rot_y_deg: float) -> void:
	yaw_deg = rot_y_deg
	rotation_degrees.y = rot_y_deg
	var target_model := model_id
	if is_damaged_visual():
		target_model = "wall_wood_damaged" if wall_tier == 1 else "barricade_wall_damaged"
	_swap_visual_model(target_model)


func is_damaged_visual() -> bool:
	return kind == "wall" and float(hp) < float(max_hp) * 0.45


func _swap_visual_model(model_id: String) -> void:
	if model_id == _current_model_id and _visual_root != null:
		return
	_current_model_id = model_id
	if _visual_root != null and is_instance_valid(_visual_root):
		_visual_root.queue_free()
	_door_left = null
	_door_right = null

	_visual_root = AssetCatalog.instantiate_model(model_id, 170.0, true)
	if _visual_root != null:
		add_child(_visual_root)

	# Attach animated hinged oak doors onto Tier 1 Wooden Fort Gate
	if build_id == "gate_wood" and _visual_root != null:
		_door_left = AssetCatalog.instantiate_model("wall_wood_gate_door_left", 160.0, true)
		if _door_left != null:
			_door_left.position = Vector3(-1.4, 0.0, -0.4)
			_door_left.rotation.y = _door_angle_cur
			_visual_root.add_child(_door_left)
		_door_right = AssetCatalog.instantiate_model("wall_wood_gate_door_right", 160.0, true)
		if _door_right != null:
			_door_right.position = Vector3(1.4, 0.0, -0.4)
			_door_right.rotation.y = -_door_angle_cur
			_visual_root.add_child(_door_right)


func _setup_special_lights() -> void:
	if kind == "tower":
		var spot := SpotLight3D.new()
		spot.position = Vector3(0.0, 5.6, 0.0)
		spot.rotation_degrees = Vector3(-34.0, 180.0, 0.0)
		spot.light_color = Color(1.0, 0.94, 0.74)
		spot.light_energy = 0.0
		spot.spot_range = 34.0 if wall_tier == 1 else 42.0
		spot.spot_angle = 38.0
		spot.shadow_enabled = false
		add_child(spot)
		_night_lights.append(spot)
	elif is_light_source:
		var fire := OmniLight3D.new()
		fire.position = Vector3(0.0, 2.35, 0.0)
		fire.light_color = Color(1.0, 0.62, 0.24)
		fire.light_energy = 0.0
		fire.omni_range = 16.5
		fire.omni_attenuation = 1.4
		fire.shadow_enabled = false
		add_child(fire)
		_flicker_light = fire
		_night_lights.append(fire)
	elif is_hq:
		var hq_l := OmniLight3D.new()
		hq_l.position = Vector3(0.0, 4.4, 2.6)
		hq_l.light_color = Color(1.0, 0.86, 0.56)
		hq_l.light_energy = 0.0
		hq_l.omni_range = 18.0
		hq_l.omni_attenuation = 1.45
		hq_l.shadow_enabled = false
		add_child(hq_l)
		_night_lights.append(hq_l)


func set_night_light_factor(factor: float) -> void:
	_night_factor = factor
	for l in _night_lights:
		if not is_instance_valid(l):
			continue
		if l is SpotLight3D:
			l.light_energy = factor * (7.5 if wall_tier == 1 else 10.0)
		else:
			l.light_energy = factor * 3.0
		l.visible = factor > 0.04


func set_gate_open(open_state: bool) -> void:
	if kind != "gate":
		return
	gate_open = open_state
	if build_id == "gate_wood":
		_door_angle_tgt = deg_to_rad(-95.0) if gate_open else 0.0
	elif build_id == "gate_concrete":
		_swap_visual_model("barricade_gate_open" if gate_open else "barricade_gate_closed")


func take_damage(amount: int) -> void:
	if is_destroyed:
		return
	hp -= amount
	if kind == "wall" and not _is_damaged_mesh and is_damaged_visual():
		_is_damaged_mesh = true
		_swap_visual_model("wall_wood_damaged" if wall_tier == 1 else "barricade_wall_damaged")
	if hp <= 0:
		hp = 0
		is_destroyed = true
		if _vfx_root != null:
			VFXHelper.spawn_ring_burst(_vfx_root, global_position, 4.5, Color(1.0, 0.45, 0.16, 0.9), 0.5)
		AudioSFX.play("explosion", -2.0)
		destroyed.emit(self)
		queue_free()


func repair(amount: int, intact_wall_model: String = "") -> void:
	if is_destroyed:
		return
	hp = mini(max_hp, hp + amount)
	if _is_damaged_mesh and not is_damaged_visual():
		_is_damaged_mesh = false
		if intact_wall_model != "":
			_swap_visual_model(intact_wall_model)


func _process(delta: float) -> void:
	if is_destroyed:
		return
	_t += delta

	# Smooth wooden gate doors
	if _door_left != null and _door_right != null:
		_door_angle_cur = lerpf(_door_angle_cur, _door_angle_tgt, minf(1.0, delta * 6.5))
		_door_left.rotation.y = _door_angle_cur
		_door_right.rotation.y = -_door_angle_cur

	# Flickering burn barrel fire at night
	if _flicker_light != null and _night_factor > 0.05:
		var wave := 1.0 + sin(_t * 7.4 + float(grid_cell.x) * 1.7) * 0.11 + cos(_t * 12.6) * 0.06
		_flicker_light.light_energy = _night_factor * 3.2 * wave

	# Watchtower Auto-Fire Defense!
	if kind == "tower" and tower_dmg > 0 and _get_zombies_cb.is_valid():
		_action_timer -= delta
		if _action_timer <= 0.0:
			var target := _find_nearest_zombie(tower_range)
			if target != null:
				_action_timer = tower_cd
				if _vfx_root != null:
					var col := Color(1.0, 0.85, 0.35) if wall_tier == 1 else Color(0.50, 0.92, 1.0)
					VFXHelper.spawn_tracer(_vfx_root, global_position + Vector3(0.0, 5.2, 0.0), target.global_position + Vector3(0.0, 1.1, 0.0), col, 0.10, 0.14)
				AudioSFX.play("gunshot", -5.0, 110)
				target.take_damage(tower_dmg, null)

	# Outer Spike & Barbed Wire Traps!
	elif kind == "trap" and _get_zombies_cb.is_valid():
		_action_timer -= delta
		if _action_timer <= 0.0:
			_action_timer = 0.85
			var zombies: Array = _get_zombies_cb.call()
			for z_any in zombies:
				var z := z_any as UnitEntity
				if is_instance_valid(z) and not z.is_dead:
					if global_position.distance_to(z.global_position) <= 2.6:
						z.take_damage(trap_dmg, null)
						z.apply_slow(1.1, trap_slow)
						take_damage(4) # Traps slowly wear down when impaling zombies

	# Med Clinic Passive Healing Aura!
	elif heal_aura > 0 and _get_allies_cb.is_valid():
		_action_timer -= delta
		if _action_timer <= 0.0:
			_action_timer = 2.5
			var healed := false
			for a_any in _get_allies_cb.call():
				var u := a_any as UnitEntity
				if is_instance_valid(u) and not u.is_dead and u.hp < u.max_hp:
					if global_position.distance_to(u.global_position) <= 13.0:
						u.heal(heal_aura)
						healed = true
			if healed and _vfx_root != null:
				VFXHelper.spawn_ring_burst(_vfx_root, global_position, 8.0, Color(0.32, 1.0, 0.56, 0.75), 0.5)


func _find_nearest_zombie(max_dist: float) -> UnitEntity:
	var best: UnitEntity = null
	var best_d := max_dist
	for z_any in _get_zombies_cb.call():
		var z := z_any as UnitEntity
		if is_instance_valid(z) and not z.is_dead:
			var d := global_position.distance_to(z.global_position)
			if d < best_d:
				best_d = d
				best = z
	return best
