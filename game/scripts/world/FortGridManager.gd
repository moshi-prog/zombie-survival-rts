extends Node3D
class_name FortGridManager
## Manages ALL player buildings, livestock farms, traps, watchtowers, and
## auto-connecting 4.0m modular Tier 1 Wood & Tier 2 Concrete fortifications.
## Handles exact 4-neighbor bitmask wall resolution, drag-to-build placement,
## economy ticks, night light propagation, and Save/Load serialization.

signal structure_changed()
signal hq_lost()

const TILE_SIZE: float = 4.0

var buildings: Array[BuildingEntity] = []
var _grid_map: Dictionary = {} # Vector2i -> BuildingEntity
var _wall_cells: Dictionary = {} # Vector2i -> BuildingEntity (auto-tiling walls only)
var _vfx_root: Node3D = null
var _get_allies_cb: Callable
var _get_zombies_cb: Callable
var _night_factor: float = 0.0
var _econ_timer: float = 0.0
var all_gates_open: bool = false


func initialize(vfx_root: Node3D, get_allies: Callable, get_zombies: Callable) -> void:
	_vfx_root = vfx_root
	_get_allies_cb = get_allies
	_get_zombies_cb = get_zombies


func world_to_cell(pos: Vector3) -> Vector2i:
	return Vector2i(int(floor(pos.x / TILE_SIZE)), int(floor(pos.z / TILE_SIZE)))


func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3((float(cell.x) + 0.5) * TILE_SIZE, 0.0, (float(cell.y) + 0.5) * TILE_SIZE)


func gate_cell_to_world(cell: Vector2i, yaw_deg: float) -> Vector3:
	# 8.0m gate spans 2 cells along its local X axis (0/180 -> cell & cell+(1,0); 90/-90 -> cell & cell+(0,1))
	var base := cell_to_world(cell)
	var rot_mod := posmod(int(round(yaw_deg)), 180)
	if rot_mod == 0:
		return base + Vector3(TILE_SIZE * 0.5, 0.0, 0.0)
	return base + Vector3(0.0, 0.0, TILE_SIZE * 0.5)


func is_cell_occupied(cell: Vector2i) -> bool:
	return _grid_map.has(cell)


func can_place(build_id: String, cell: Vector2i, yaw_deg: float) -> bool:
	var def := GameState.get_build_def(build_id)
	var span: Vector2i = def.get("grid_span", Vector2i(1, 1))
	var cells := _get_occupied_cells(cell, span, yaw_deg, def.get("kind", "") == "gate")
	for c in cells:
		if _grid_map.has(c):
			return false
	return true


func place_structure(build_id: String, cell: Vector2i, yaw_deg: float, free_cost: bool = false, world_pos_override: Variant = null) -> BuildingEntity:
	var def := GameState.get_build_def(build_id)
	if not free_cost:
		if GameState.hq_tier < def.get("tier_req", 1):
			GameState.notify("%s requires HQ Tier %d!" % [def["name"], def["tier_req"]], Color(1.0, 0.52, 0.38))
			return null
		if not can_place(build_id, cell, yaw_deg):
			return null
		if not GameState.try_spend(def["cost"]):
			GameState.notify("Not enough resources for %s!" % def["name"], Color(1.0, 0.45, 0.42))
			return null

	var b := BuildingEntity.new()
	var is_gate: bool = def.get("kind", "") == "gate"
	if world_pos_override != null:
		b.position = world_pos_override
	elif is_gate:
		b.position = gate_cell_to_world(cell, yaw_deg)
	else:
		b.position = cell_to_world(cell)

	add_child(b)
	b.setup(def, cell, yaw_deg, _vfx_root, _get_allies_cb, _get_zombies_cb)
	b.set_night_light_factor(_night_factor)
	b.destroyed.connect(_on_building_destroyed)
	buildings.append(b)

	var span: Vector2i = def.get("grid_span", Vector2i(1, 1))
	for c in _get_occupied_cells(cell, span, yaw_deg, is_gate):
		_grid_map[c] = b

	if b.kind == "wall":
		_wall_cells[cell] = b
		_refresh_wall_and_neighbors(cell)
	elif b.kind == "gate" or b.kind == "tower":
		# Refresh neighboring walls so they cleanly snap to newly placed gates/towers!
		for c in _get_occupied_cells(cell, span, yaw_deg, is_gate):
			_refresh_neighbors_only(c)

	if b.supply_bonus > 0 and not free_cost:
		GameState.supply_max += b.supply_bonus
		GameState.resources_changed.emit()

	if not free_cost:
		b.play_placement_pop()
		AudioSFX.play("build_snap")
		if _vfx_root != null:
			VFXHelper.spawn_ring_burst(_vfx_root, b.global_position, 2.8, Color(0.45, 0.90, 1.0, 0.7), 0.32)

	structure_changed.emit()
	return b


func build_starter_settlement() -> void:
	# Flush 8x8 Tier 1 Wooden Palisade Fort on exact cells X,Z in [-4..+3] (centers -14..+14m!)
	# South Gate occupies cells (-1, 3) and (0, 3) -> world center (0, 0, +14) — 100% FLUSH!
	# North wall (z = -4)
	for x in range(-4, 3):
		place_structure("wall_wood", Vector2i(x, -4), 0.0, true)
	place_structure("tower_wood", Vector2i(3, -4), -90.0, true)

	# East wall (x = 3)
	for z in range(-3, 4):
		place_structure("wall_wood", Vector2i(3, z), -90.0, true)

	# West wall (x = -4)
	for z in range(-3, 3):
		place_structure("wall_wood", Vector2i(-4, z), 90.0, true)
	place_structure("tower_wood", Vector2i(-4, 3), 90.0, true)

	# South wall (z = 3) with centered 8.0m Hinged Fort Gate spanning cells (-1, 3) & (0, 3)!
	place_structure("wall_wood", Vector2i(-3, 3), 180.0, true)
	place_structure("wall_wood", Vector2i(-2, 3), 180.0, true)
	place_structure("gate_wood", Vector2i(-1, 3), 180.0, true)
	place_structure("wall_wood", Vector2i(1, 3), 180.0, true)
	place_structure("wall_wood", Vector2i(2, 3), 180.0, true)

	# Outer Sharp Wooden Spikes flanking the South approach (z = 4)
	for sx in [-3, -2, 1, 2]:
		place_structure("spikes_wood", Vector2i(sx, 4), 180.0, true)

	# Starter Courtyard Buildings
	place_structure("hq_outpost", Vector2i(0, -2), 0.0, true, Vector3(0.0, 0.0, -5.5))
	place_structure("farm_chicken", Vector2i(-2, 0), 90.0, true, Vector3(-7.6, 0.0, 3.0))
	place_structure("scrap_foundry", Vector2i(2, -1), -90.0, true, Vector3(7.8, 0.0, -4.0))

	# Warm Night-Lighting Burn Barrels inside the courtyard
	place_structure("burn_barrel", Vector2i(-2, -1), 0.0, true, Vector3(-4.6, 0.0, -2.0))
	place_structure("burn_barrel", Vector2i(1, -1), 0.0, true, Vector3(4.6, 0.0, -2.0))
	place_structure("burn_barrel", Vector2i(-2, 2), 0.0, true, Vector3(-4.2, 0.0, 10.6))
	place_structure("burn_barrel", Vector2i(1, 2), 0.0, true, Vector3(4.2, 0.0, 10.6))


func toggle_all_gates() -> bool:
	all_gates_open = not all_gates_open
	for b in buildings:
		if is_instance_valid(b) and not b.is_destroyed and b.kind == "gate":
			b.set_gate_open(all_gates_open)
	AudioSFX.play("gate_toggle")
	return all_gates_open


func set_night_light_factor(factor: float) -> void:
	_night_factor = factor
	for b in buildings:
		if is_instance_valid(b) and not b.is_destroyed:
			b.set_night_light_factor(factor)


func get_nearest_hq(from_pos: Vector3) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := 1e9
	for b in buildings:
		if is_instance_valid(b) and not b.is_destroyed and b.is_hq:
			var d := from_pos.distance_to(b.global_position)
			if d < best_d:
				best_d = d
				best = b
	return best


func get_nearest_building(from_pos: Vector3, max_dist: float = 1e9) -> BuildingEntity:
	var best: BuildingEntity = null
	var best_d := max_dist
	for b in buildings:
		if is_instance_valid(b) and not b.is_destroyed and b.kind != "trap":
			var d := from_pos.distance_to(b.global_position)
			if d < best_d:
				best_d = d
				best = b
	return best


func get_hq_positions() -> Array[Vector3]:
	var pts: Array[Vector3] = []
	for b in buildings:
		if is_instance_valid(b) and not b.is_destroyed and b.is_hq:
			pts.append(b.global_position)
	return pts


func get_intact_wall_model(cell: Vector2i) -> String:
	if not _wall_cells.has(cell):
		return "wall_wood_straight"
	var b: BuildingEntity = _wall_cells[cell]
	var res := _resolve_wall_piece(cell, b.wall_tier)
	return res["model_id"]


func repair_building(b: BuildingEntity, amount: int) -> void:
	if not is_instance_valid(b) or b.is_destroyed:
		return
	var intact_id := get_intact_wall_model(b.grid_cell) if b.kind == "wall" else ""
	b.repair(amount, intact_id)


func serialize_all() -> Array:
	var out: Array = []
	for b in buildings:
		if is_instance_valid(b) and not b.is_destroyed:
			out.append({
				"id": b.build_id,
				"cx": b.grid_cell.x, "cz": b.grid_cell.y,
				"px": b.position.x, "pz": b.position.z,
				"yaw": b.yaw_deg,
				"hp": b.hp,
			})
	return out


func clear_all() -> void:
	for b in buildings:
		if is_instance_valid(b):
			b.queue_free()
	buildings.clear()
	_grid_map.clear()
	_wall_cells.clear()


func _process(delta: float) -> void:
	# Economy production tick every 4 seconds from all active Livestock Farms & Scrap Foundries!
	_econ_timer += delta
	if _econ_timer >= 4.0:
		_econ_timer = 0.0
		var add_food := 0
		var add_scrap := 0
		for b in buildings:
			if is_instance_valid(b) and not b.is_destroyed:
				add_food += b.food_rate
				add_scrap += b.scrap_rate
		if add_food > 0 or add_scrap > 0:
			GameState.add_resources(0, add_scrap, add_food)


func _on_building_destroyed(b: BuildingEntity) -> void:
	buildings.erase(b)
	for k in _grid_map.keys().duplicate():
		if _grid_map[k] == b:
			_grid_map.erase(k)
	if _wall_cells.has(b.grid_cell) and _wall_cells[b.grid_cell] == b:
		_wall_cells.erase(b.grid_cell)
		_refresh_neighbors_only(b.grid_cell)
	if b.supply_bonus > 0:
		GameState.supply_max = maxi(10, GameState.supply_max - b.supply_bonus)
		GameState.resources_changed.emit()
	structure_changed.emit()
	if b.is_hq and get_hq_positions().is_empty():
		hq_lost.emit()


func _get_occupied_cells(cell: Vector2i, span: Vector2i, yaw_deg: float, is_gate: bool) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if is_gate:
		out.append(cell)
		var rot_mod := posmod(int(round(yaw_deg)), 180)
		out.append(cell + (Vector2i(1, 0) if rot_mod == 0 else Vector2i(0, 1)))
		return out
	for dz in range(span.y):
		for dx in range(span.x):
			out.append(cell + Vector2i(dx, dz))
	return out


func _has_wall_connection(cell: Vector2i, tier: int) -> bool:
	if not _grid_map.has(cell):
		return false
	var nb: BuildingEntity = _grid_map[cell]
	if not is_instance_valid(nb) or nb.is_destroyed:
		return false
	# Auto-connect walls to same-tier walls, gates, towers, and ramparts!
	if nb.kind == "wall" and nb.wall_tier == tier:
		return true
	if (nb.kind == "gate" or nb.kind == "tower" or nb.build_id == "wall_rampart") and (nb.wall_tier == tier or nb.wall_tier == 0):
		return true
	return false


func _refresh_wall_and_neighbors(cell: Vector2i) -> void:
	_refresh_single_wall(cell)
	_refresh_neighbors_only(cell)


func _refresh_neighbors_only(cell: Vector2i) -> void:
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		_refresh_single_wall(cell + d)


func _refresh_single_wall(cell: Vector2i) -> void:
	if not _wall_cells.has(cell):
		return
	var b: BuildingEntity = _wall_cells[cell]
	if not is_instance_valid(b) or b.is_destroyed:
		return
	var res := _resolve_wall_piece(cell, b.wall_tier)
	b.set_wall_variant(res["model_id"], res["yaw_deg"])


func _resolve_wall_piece(cell: Vector2i, tier: int) -> Dictionary:
	var n := 1 if _has_wall_connection(cell + Vector2i(0, -1), tier) else 0
	var e := 2 if _has_wall_connection(cell + Vector2i(1, 0), tier) else 0
	var s := 4 if _has_wall_connection(cell + Vector2i(0, 1), tier) else 0
	var w := 8 if _has_wall_connection(cell + Vector2i(-1, 0), tier) else 0
	var mask := n | e | s | w

	var p_straight := "wall_wood_straight" if tier == 1 else "barricade_wall_straight"
	var p_corner := "wall_wood_corner" if tier == 1 else "barricade_wall_corner_snap"
	var p_t := "wall_wood_t_junction" if tier == 1 else "barricade_wall_t_junction"
	var p_cross := "wall_wood_cross" if tier == 1 else "barricade_wall_cross"
	var p_end := "wall_wood_endcap" if tier == 1 else "barricade_wall_endcap"

	match mask:
		15: return {"model_id": p_cross, "yaw_deg": 0.0}
		14: return {"model_id": p_t, "yaw_deg": 0.0}      # E + S + W
		13: return {"model_id": p_t, "yaw_deg": -90.0}    # N + S + W
		11: return {"model_id": p_t, "yaw_deg": 180.0}    # N + E + W
		7:  return {"model_id": p_t, "yaw_deg": 90.0}     # N + E + S
		6:  return {"model_id": p_corner, "yaw_deg": 0.0}   # E + S (NW corner)
		12: return {"model_id": p_corner, "yaw_deg": -90.0} # S + W (NE corner)
		9:  return {"model_id": p_corner, "yaw_deg": 180.0} # N + W (SE corner)
		3:  return {"model_id": p_corner, "yaw_deg": 90.0}  # N + E (SW corner)
		10: return {"model_id": p_straight, "yaw_deg": 0.0} # E + W
		5:  return {"model_id": p_straight, "yaw_deg": 90.0}# N + S
		8:  return {"model_id": p_end, "yaw_deg": 0.0}      # W only
		1:  return {"model_id": p_end, "yaw_deg": -90.0}    # N only
		2:  return {"model_id": p_end, "yaw_deg": 180.0}    # E only
		4:  return {"model_id": p_end, "yaw_deg": 90.0}     # S only
		_:  return {"model_id": p_straight, "yaw_deg": 0.0}
