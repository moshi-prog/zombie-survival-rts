extends Node3D
## Main 3D Open-World RTS Controller (Milestone 2).
## Wires InfiniteWorldManager (frustum-culled 64m chunks), DayNightController,
## RTSCamera, BaseFortShowcase, 8 human troop classes, 6 Commanders with active
## abilities & deployables, interactive 5-Seat Army Jeep, Control Groups 1-5,
## HQ Tier 1->2->3 upgrades (unlimited Commanders after T3), and minimap-free HUD.

var rts_camera: RTSCamera
var world_manager: InfiniteWorldManager
var day_night: DayNightController
var starter_fort: BaseFortShowcase
var hud: GameHUD

var _units_root: Node3D
var _vehicles_root: Node3D
var _deployables_root: Node3D
var _vfx_root: Node3D

var _player_units: Array[UnitEntity] = []
var _zombie_units: Array[UnitEntity] = []
var _vehicles: Array[VehicleEntity] = []
var _selected_entities: Array = [] # UnitEntity or VehicleEntity

# Control Groups 1..5
var _control_groups: Dictionary = {} # int (1..5) -> Array
var _last_group_key: int = -1
var _last_group_tap_msec: int = 0

# RTS Drag-Box Selection
var _dragging_select: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _move_marker: MeshInstance3D = null
var _move_marker_timer: float = 0.0
var _debug_accum: float = 0.0
var _econ_accum: float = 0.0


func _ready() -> void:
	# 1. 3D RTS Camera
	rts_camera = RTSCamera.new()
	rts_camera.name = "RTSCamera"
	add_child(rts_camera)

	# 2. Day / Night Atmosphere & Lighting
	day_night = DayNightController.new()
	day_night.name = "DayNightController"
	add_child(day_night)

	# 3. Infinite Procedural Open World with Frustum Culling
	world_manager = InfiniteWorldManager.new()
	world_manager.name = "InfiniteWorldManager"
	add_child(world_manager)
	world_manager.initialize(rts_camera, GameState.world_seed)

	# 4. Snapped Tier 1 Wooden Palisade Starter Settlement
	starter_fort = BaseFortShowcase.new()
	starter_fort.name = "StarterFort"
	add_child(starter_fort)
	starter_fort.build_starter_base()

	# 5. Scene Containers
	_units_root = Node3D.new()
	_units_root.name = "Units"
	add_child(_units_root)

	_vehicles_root = Node3D.new()
	_vehicles_root.name = "Vehicles"
	add_child(_vehicles_root)

	_deployables_root = Node3D.new()
	_deployables_root.name = "Deployables"
	add_child(_deployables_root)

	_vfx_root = Node3D.new()
	_vfx_root.name = "VFX"
	add_child(_vfx_root)

	# 6. Starter Troops, Interactive 5-Seat Army Jeep & Ambient Zombies
	_spawn_starter_troops()
	_spawn_army_jeep(Vector3(7.2, 0.0, 6.2), -24.0)
	_spawn_ambient_roaming_zombies()
	_create_move_marker()

	# 7. Connect Night-Light Factor across World, Fort, Units & Vehicles
	day_night.night_factor_changed.connect(_on_night_factor_changed)
	_on_night_factor_changed(day_night.get_night_factor())

	# 8. Minimap-Free HUD & Starting Commander Picker
	hud = GameHUD.new()
	hud.name = "GameHUD"
	add_child(hud)
	hud.commander_chosen.connect(_on_starting_commander_chosen)
	hud.recruit_commander_requested.connect(_on_recruit_commander)
	hud.train_troop_requested.connect(_on_train_troop)
	hud.build_jeep_requested.connect(_on_build_jeep)
	hud.upgrade_hq_requested.connect(_on_upgrade_hq)
	hud.ability_triggered.connect(_on_trigger_commander_ability)
	hud.unload_jeep_requested.connect(_on_unload_selected_jeep)
	hud.toggle_gate_requested.connect(_on_toggle_gate)
	hud.toggle_day_night_requested.connect(_on_toggle_day_night)
	hud.center_hq_requested.connect(func(): rts_camera.focus_world_point(Vector3.ZERO))
	hud.stop_units_requested.connect(_on_stop_selected)

	_handle_cmdline_modes()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_debug"):
		hud.toggle_debug_overlay()
	if Input.is_action_just_pressed("toggle_gate"):
		_on_toggle_gate()
	if Input.is_action_just_pressed("toggle_time_skip"):
		_on_toggle_day_night()

	# Passive starter base economy trickle (Chicken Coop + Foundry + Workers)
	if not hud.is_picker_open():
		_econ_accum += delta
		if _econ_accum >= 3.0:
			_econ_accum = 0.0
			var workers := 0
			for u in _player_units:
				if is_instance_valid(u) and not u.is_dead and u.unit_id == "worker":
					workers += 1
			GameState.add_resources(4 + workers * 3, 5 + workers * 2, 7)

	if _move_marker != null and _move_marker.visible:
		_move_marker_timer -= delta
		if _move_marker_timer <= 0.0:
			_move_marker.visible = false
		else:
			var s := 1.0 + (0.65 - _move_marker_timer) * 1.1
			_move_marker.scale = Vector3(s, 0.3, s)

	_debug_accum += delta
	if _debug_accum >= 0.2:
		_debug_accum = 0.0
		_cleanup_dead_refs()
		var fps := Engine.get_frames_per_second()
		var cp := rts_camera.global_position
		var cc := world_manager.current_camera_chunk
		var txt := (
			"INFINITE OPEN WORLD (Frustum Culling Active)\n" +
			"FPS: %d  |  Cam Pos: (%.0f, %.0f)  |  Chunk: (%d, %d)\n" +
			"Chunks Loaded: %d  |  Visible: %d  |  Culled Behind Cam: %d\n" +
			"Forces: %d Units, %d Jeeps, %d Zombies  |  Deployables: %d"
		) % [
			fps, cp.x, cp.z, cc.x, cc.y,
			world_manager.loaded_chunk_count,
			world_manager.visible_chunk_count,
			world_manager.culled_chunk_count,
			_player_units.size(), _vehicles.size(), _zombie_units.size(),
			_deployables_root.get_child_count()
		]
		hud.update_debug_stats(txt)
		hud.refresh_live_selection_status()


func _unhandled_input(event: InputEvent) -> void:
	if hud != null and hud.is_picker_open():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		# Control Groups 1..5 (Ctrl+1..5 assign, 1..5 recall, double-tap focus)
		if ke.keycode >= KEY_1 and ke.keycode <= KEY_5:
			var grp := int(ke.keycode - KEY_0)
			if ke.ctrl_pressed:
				_assign_control_group(grp)
			else:
				_recall_control_group(grp)
			return
		# Commander Abilities hotkeys: Z (1), C (2), V (3)
		match ke.keycode:
			KEY_Z:
				_on_trigger_commander_ability(0)
			KEY_C:
				_on_trigger_commander_ability(1)
			KEY_V:
				_on_trigger_commander_ability(2)
			KEY_U:
				_on_unload_selected_jeep()
			KEY_B:
				hud.toggle_train_drawer()
			KEY_R:
				hud.toggle_recruit_drawer()
			KEY_X:
				_on_stop_selected()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging_select = true
				_drag_start = mb.position
				hud.set_marquee(false, Rect2())
			elif _dragging_select:
				_dragging_select = false
				hud.set_marquee(false, Rect2())
				var drag_dist := _drag_start.distance_to(mb.position)
				if drag_dist < 8.0:
					_select_single_at(mb.position, mb.shift_pressed)
				else:
					var rect := Rect2(_drag_start, mb.position - _drag_start).abs()
					_select_in_rect(rect, mb.shift_pressed)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_issue_right_click_order(mb.position)

	elif event is InputEventMouseMotion and _dragging_select:
		var mm := event as InputEventMouseMotion
		if _drag_start.distance_to(mm.position) >= 8.0:
			var rect := Rect2(_drag_start, mm.position - _drag_start).abs()
			hud.set_marquee(true, rect)


# --- Control Groups (1..5) ---

func _assign_control_group(grp: int) -> void:
	if _selected_entities.is_empty():
		return
	_control_groups[grp] = _selected_entities.duplicate()
	GameState.notify("Assigned %d unit(s) to Control Group [%d]" % [_selected_entities.size(), grp], Color(0.55, 0.88, 1.0))


func _recall_control_group(grp: int) -> void:
	if not _control_groups.has(grp):
		return
	var valid: Array = []
	for e in _control_groups[grp]:
		if is_instance_valid(e):
			if e is UnitEntity and ((e as UnitEntity).is_dead or (e as UnitEntity).is_seated):
				continue
			valid.append(e)
	_control_groups[grp] = valid
	if valid.is_empty():
		return
	_set_selected_entities(valid)

	var now := Time.get_ticks_msec()
	if _last_group_key == grp and (now - _last_group_tap_msec) <= 380:
		var lead := valid[0] as Node3D
		rts_camera.focus_world_point(lead.global_position)
	_last_group_key = grp
	_last_group_tap_msec = now


# --- Commander Spawning, Recruitment & HQ Progression ---

func _on_starting_commander_chosen(commander_id: String) -> void:
	GameState.starting_commander_id = commander_id
	var cmd := _spawn_commander(commander_id, Vector3(0.0, 0.0, 2.2))
	if cmd != null:
		_set_selected_entities([cmd])
		rts_camera.focus_world_point(Vector3(0.0, 0.0, 2.0))


func _on_recruit_commander(commander_id: String) -> void:
	if not GameState.can_recruit_commander():
		GameState.notify("Commander cap reached (%s)! Upgrade HQ to Tier %d." % [GameState.get_commander_limit_label(), GameState.hq_tier + 1], Color(1.0, 0.48, 0.42))
		return
	if not GameState.try_spend(GameState.COMMANDER_RECRUIT_COST):
		var c := GameState.COMMANDER_RECRUIT_COST
		GameState.notify("Need %d Wood, %d Scrap, %d Food, %d Supply to recruit Commander!" % [c["wood"], c["scrap"], c["food"], c["supply"]], Color(1.0, 0.48, 0.42))
		return
	var offset := Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(1.5, 4.5))
	var cmd := _spawn_commander(commander_id, offset)
	if cmd != null:
		GameState.notify("Commander %s deployed! (%s)" % [cmd.display_name, GameState.get_commander_limit_label()], Color(1.0, 0.88, 0.40))
		_set_selected_entities([cmd])


func _spawn_commander(commander_id: String, pos: Vector3) -> UnitEntity:
	var def := GameState.get_commander_def(commander_id)
	GameState.recruited_commanders += 1
	GameState.resources_changed.emit()

	var cmd := UnitEntity.new()
	cmd.position = pos
	_units_root.add_child(cmd)
	var cfg := def.duplicate(true)
	cfg["team"] = UnitEntity.Team.PLAYER
	cfg["is_commander"] = true
	cmd.setup(cfg)
	cmd.bind_combat_context(_vfx_root, _get_player_units, _get_zombie_units)
	cmd.died.connect(_on_unit_died)
	cmd.set_night_light_factor(day_night.get_night_factor())
	_player_units.push_front(cmd)
	return cmd


func _on_upgrade_hq() -> void:
	if GameState.try_upgrade_hq():
		VFXHelper.spawn_ring_burst(_vfx_root, Vector3(0.0, 0.0, -5.5), 11.0, Color(1.0, 0.85, 0.30, 0.95), 0.8)


func _on_train_troop(troop_id: String) -> void:
	var def := GameState.get_troop_def(troop_id)
	if GameState.hq_tier < def.get("tier_req", 1):
		GameState.notify("%s requires HQ Tier %d!" % [def["name"], def["tier_req"]], Color(1.0, 0.55, 0.38))
		return
	var cost: Dictionary = def["cost"]
	if not GameState.try_spend(cost):
		GameState.notify("Not enough resources or Supply for %s!" % def["name"], Color(1.0, 0.45, 0.42))
		return
	var spawn_pos := Vector3(randf_range(-3.6, 3.6), 0.0, randf_range(4.5, 8.8))
	var u := _spawn_player_troop(troop_id, spawn_pos)
	if u != null:
		GameState.notify("Trained %s!" % u.display_name, Color(0.65, 0.94, 0.72))


func _on_build_jeep() -> void:
	if not GameState.try_spend(GameState.JEEP_BUILD_COST):
		GameState.notify("Need 70 Wood, 110 Scrap, 2 Supply to build Army Jeep!", Color(1.0, 0.45, 0.42))
		return
	var spawn_pos := Vector3(randf_range(4.5, 9.0), 0.0, randf_range(5.0, 9.5))
	var jeep := _spawn_army_jeep(spawn_pos, 0.0)
	if jeep != null:
		GameState.notify("5-Seat Army Jeep ready! Right-click it with troops to board.", Color(0.45, 0.92, 1.0))
		_set_selected_entities([jeep])


func _spawn_player_troop(troop_id: String, pos: Vector3) -> UnitEntity:
	var def := GameState.get_troop_def(troop_id)
	var u := UnitEntity.new()
	u.position = pos
	_units_root.add_child(u)
	var cfg := def.duplicate(true)
	cfg["team"] = UnitEntity.Team.PLAYER
	u.setup(cfg)
	u.bind_combat_context(_vfx_root, _get_player_units, _get_zombie_units)
	u.died.connect(_on_unit_died)
	_player_units.append(u)
	return u


func _spawn_army_jeep(pos: Vector3, yaw_deg: float) -> VehicleEntity:
	var jeep := VehicleEntity.new()
	jeep.position = pos
	jeep.rotation_degrees.y = yaw_deg
	_vehicles_root.add_child(jeep)
	jeep.setup()
	jeep.set_night_light_factor(day_night.get_night_factor())
	jeep.passengers_changed.connect(func(): hud.refresh_live_selection_status())
	_vehicles.append(jeep)
	return jeep


func _spawn_starter_troops() -> void:
	_spawn_player_troop("worker", Vector3(-3.4, 0.0, 4.0))
	_spawn_player_troop("worker", Vector3(-1.8, 0.0, 5.4))
	_spawn_player_troop("wall_guard", Vector3(-2.6, 0.0, 8.6))
	_spawn_player_troop("melee_machete", Vector3(2.4, 0.0, 8.6))
	_spawn_player_troop("field_medic", Vector3(2.8, 0.0, 4.4))


func _spawn_ambient_roaming_zombies() -> void:
	var packs: Array[Dictionary] = [
		{"id": "zombie_shambler", "name": "Shambler", "model_id": "zombie_shambler", "pos": Vector3(-5.0, 0.0, 29.0), "hp": 110, "dmg": 12, "spd": 2.4, "rng": 2.1, "xp": 35},
		{"id": "zombie_shambler", "name": "Shambler", "model_id": "zombie_shambler", "pos": Vector3(2.0, 0.0, 32.0), "hp": 110, "dmg": 12, "spd": 2.3, "rng": 2.1, "xp": 35},
		{"id": "zombie_runner", "name": "Runner", "model_id": "zombie_runner", "pos": Vector3(8.0, 0.0, 28.0), "hp": 85, "dmg": 16, "spd": 4.4, "rng": 2.1, "xp": 45},
		{"id": "zombie_spitter", "name": "Acid Spitter", "model_id": "zombie_spitter", "pos": Vector3(-11.0, 0.0, 33.0), "hp": 95, "dmg": 18, "spd": 2.8, "rng": 10.5, "xp": 55},
		{"id": "zombie_claw_mutant", "name": "Claw Mutant", "model_id": "zombie_claw_mutant", "pos": Vector3(31.0, 0.0, 8.0), "hp": 260, "dmg": 28, "spd": 3.5, "rng": 2.6, "xp": 95},
		{"id": "zombie_stitched_hulk", "name": "Stitched Hulk", "model_id": "zombie_stitched_hulk", "pos": Vector3(35.0, 0.0, 14.0), "hp": 340, "dmg": 34, "spd": 2.5, "rng": 2.6, "xp": 110},
	]
	for p in packs:
		var z := UnitEntity.new()
		z.position = p["pos"]
		_units_root.add_child(z)
		z.setup({
			"id": p["id"],
			"name": p["name"],
			"role": "Roaming Infected",
			"model_id": p["model_id"],
			"team": UnitEntity.Team.ZOMBIE,
			"max_hp": p["hp"],
			"damage": p["dmg"],
			"move_speed": p["spd"],
			"attack_range": p["rng"],
			"xp_reward": p["xp"],
			"is_wandering": true,
		})
		z.bind_combat_context(_vfx_root, _get_zombie_units, _get_player_units)
		z.died.connect(_on_unit_died)
		_zombie_units.append(z)


func _on_unit_died(unit: UnitEntity, killer: UnitEntity) -> void:
	if unit.team == UnitEntity.Team.ZOMBIE:
		_zombie_units.erase(unit)
		# Grant XP to nearby Commanders (Warcraft III style!)
		for u in _player_units:
			if is_instance_valid(u) and not u.is_dead and u.is_commander:
				if u == killer or u.global_position.distance_to(unit.global_position) <= 26.0:
					u.gain_xp(unit.xp_reward)
	else:
		_player_units.erase(unit)
		if unit.is_commander:
			GameState.recruited_commanders = maxi(0, GameState.recruited_commanders - 1)
		GameState.supply_used = maxi(0, GameState.supply_used - 1)
		GameState.resources_changed.emit()
		if _selected_entities.has(unit):
			_selected_entities.erase(unit)
			GameState.set_selection(_selected_entities)


# --- Commander Active Abilities ---

func _get_selected_commander() -> UnitEntity:
	for e in _selected_entities:
		if is_instance_valid(e) and e is UnitEntity and (e as UnitEntity).is_commander and not (e as UnitEntity).is_seated:
			return e as UnitEntity
	return null


func _on_trigger_commander_ability(idx: int) -> void:
	var cmd := _get_selected_commander()
	if cmd == null:
		return
	if idx < 0 or idx >= cmd.ability_specs.size():
		return
	if not cmd.is_ability_ready(idx):
		GameState.notify("%s cooling down (%.1fs)..." % [cmd.ability_specs[idx]["name"], cmd.ability_cooldowns[idx]], Color(1.0, 0.78, 0.45))
		return

	var spec: Dictionary = cmd.ability_specs[idx]
	var ab_id: String = spec["id"]
	cmd.start_ability_cooldown(idx)
	var origin := cmd.global_position
	var fwd := -cmd.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.01:
		fwd = Vector3(0.0, 0.0, 1.0)
	fwd = fwd.normalized()

	match ab_id:
		"rally_aura":
			_buff_allies_in_radius(origin, 12.0, 10.0, 1.35, 1.25)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 12.0, Color(1.0, 0.85, 0.25, 0.9), 0.6)
			GameState.notify("%s: Rally Aura! Nearby squad empowered!" % cmd.display_name, Color(1.0, 0.90, 0.42))
		"shockwave_slam", "rending_cleave", "hammer_slam":
			var rad := 6.5 if ab_id != "rending_cleave" else 5.8
			var dmg := 100 if ab_id == "hammer_slam" else (110 if ab_id == "rending_cleave" else 85)
			var col := Color(1.0, 0.48, 0.14, 0.95) if ab_id == "hammer_slam" else Color(0.45, 0.80, 1.0, 0.95)
			var hits := _damage_zombies_in_radius(origin, rad, dmg, cmd, 3.2)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, rad, col, 0.5)
			GameState.notify("%s used %s (%d hit)!" % [cmd.display_name, spec["name"], hits], col)
		"hold_the_line":
			cmd.heal(180)
			cmd.apply_buff(8.0, 1.15, 1.0, 0.55)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 4.5, Color(0.32, 0.72, 1.0, 0.95), 0.55)
			GameState.notify("%s: Hold the Line! (+180 HP & Fortified Armor)" % cmd.display_name, Color(0.48, 0.82, 1.0))
		"deploy_turret":
			_spawn_deployable(DeployableEntity.Kind.AUTO_TURRET, cmd, origin + fwd * 2.8)
			GameState.notify("%s deployed Twin-Barrel Auto-Turret!" % cmd.display_name, Color(0.45, 0.92, 1.0))
		"field_repair":
			for v in _vehicles:
				if is_instance_valid(v) and v.global_position.distance_to(origin) <= 12.0:
					v.repair(180)
			for d in _deployables_root.get_children():
				if d is DeployableEntity and (d as DeployableEntity).global_position.distance_to(origin) <= 12.0:
					(d as DeployableEntity).repair(160)
			for u in _player_units:
				if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(origin) <= 10.0:
					u.heal(90)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 11.0, Color(1.0, 0.82, 0.32, 0.9), 0.55)
			GameState.notify("%s: Rapid Field Repair!" % cmd.display_name, Color(1.0, 0.86, 0.42))
		"shock_trap":
			var hits := _damage_zombies_in_radius(origin, 7.0, 75, cmd, 1.5)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 7.0, Color(0.38, 0.92, 1.0, 0.95), 0.45)
			GameState.notify("%s: Shock Pulse (%d zombies zapped)!" % [cmd.display_name, hits], Color(0.45, 0.92, 1.0))
		"healing_pulse":
			var healed := 0
			for u in _player_units:
				if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(origin) <= 11.0:
					u.heal(140)
					healed += 1
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 11.0, Color(0.32, 1.0, 0.56, 0.95), 0.6)
			GameState.notify("%s: Healing Pulse restored %d allies!" % [cmd.display_name, healed], Color(0.40, 1.0, 0.62))
		"deploy_drone":
			_spawn_deployable(DeployableEntity.Kind.MEDIC_DRONE, cmd, origin + Vector3(2.0, 0.0, 0.0))
			GameState.notify("%s deployed Hovering Medic Orb Drone!" % cmd.display_name, Color(0.40, 1.0, 0.65))
		"adrenaline_stim":
			_buff_allies_in_radius(origin, 11.0, 10.0, 1.25, 1.40)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 11.0, Color(0.40, 1.0, 0.82, 0.9), 0.55)
			GameState.notify("%s: Adrenaline Stim active (+40% Speed & Fire Rate)!" % cmd.display_name, Color(0.45, 1.0, 0.85))
		"piercing_shot":
			var target := _find_nearest_zombie(origin, 28.0)
			if target != null:
				VFXHelper.spawn_tracer(_vfx_root, origin + Vector3(0, 1.4, 0), target.global_position + Vector3(0, 1.1, 0), Color(1.0, 0.28, 0.28), 0.14, 0.24)
				target.take_damage(150, cmd)
				GameState.notify("%s: Piercing Shot dealt 150 DMG!" % cmd.display_name, Color(1.0, 0.45, 0.42))
			else:
				VFXHelper.spawn_tracer(_vfx_root, origin + Vector3(0, 1.4, 0), origin + fwd * 18.0 + Vector3(0, 1.4, 0), Color(1.0, 0.28, 0.28), 0.14, 0.22)
				GameState.notify("%s fired Piercing Shot!" % cmd.display_name, Color(1.0, 0.55, 0.48))
		"signal_flare":
			_spawn_deployable(DeployableEntity.Kind.SIGNAL_FLARE, cmd, origin + fwd * 5.0)
			VFXHelper.spawn_ring_burst(_vfx_root, origin + fwd * 5.0, 16.0, Color(1.0, 0.65, 0.30, 0.9), 0.7)
			GameState.notify("%s launched Signal Flare — illuminating night sector!" % cmd.display_name, Color(1.0, 0.76, 0.36))
		"rapid_volley":
			var shots := 0
			for z in _zombie_units.duplicate():
				if shots >= 5:
					break
				if is_instance_valid(z) and not z.is_dead and z.global_position.distance_to(origin) <= 18.0:
					VFXHelper.spawn_tracer(_vfx_root, origin + Vector3(0, 1.35, 0), z.global_position + Vector3(0, 1.1, 0), Color(1.0, 0.85, 0.35), 0.09, 0.18)
					z.take_damage(52, cmd)
					shots += 1
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 8.0, Color(1.0, 0.82, 0.32, 0.85), 0.4)
			GameState.notify("%s: Rapid Volley (%d targets hit)!" % [cmd.display_name, shots], Color(1.0, 0.85, 0.40))
		"masterwork_temper":
			_buff_allies_in_radius(origin, 12.0, 12.0, 1.45, 1.15)
			for u in _player_units:
				if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(origin) <= 12.0:
					u.heal(80)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 12.0, Color(1.0, 0.62, 0.20, 0.95), 0.6)
			GameState.notify("%s: Masterwork Temper (+45% DMG & +80 HP)!" % cmd.display_name, Color(1.0, 0.72, 0.30))
		"deploy_anvil":
			_spawn_deployable(DeployableEntity.Kind.MOLTEN_ANVIL, cmd, origin + fwd * 2.8)
			VFXHelper.spawn_ring_burst(_vfx_root, origin + fwd * 2.8, 7.5, Color(1.0, 0.50, 0.12, 0.95), 0.6)
			GameState.notify("%s dropped Blazing Molten Anvil (Night Light + Damage Aura)!" % cmd.display_name, Color(1.0, 0.64, 0.22))

	hud.refresh_live_selection_status()


func _spawn_deployable(kind: DeployableEntity.Kind, owner_cmd: UnitEntity, pos: Vector3) -> DeployableEntity:
	var dep := DeployableEntity.new()
	dep.position = Vector3(pos.x, 0.0, pos.z)
	_deployables_root.add_child(dep)
	dep.setup(kind, owner_cmd, _vfx_root, _get_player_units, _get_zombie_units)
	return dep


func _buff_allies_in_radius(center: Vector3, radius: float, duration: float, dmg_mult: float, spd_mult: float) -> void:
	for u in _player_units:
		if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(center) <= radius:
			u.apply_buff(duration, dmg_mult, spd_mult)


func _damage_zombies_in_radius(center: Vector3, radius: float, dmg: int, attacker: UnitEntity, knockback: float = 0.0) -> int:
	var hits := 0
	for z_any in _zombie_units.duplicate():
		var z := z_any as UnitEntity
		if not is_instance_valid(z) or z.is_dead:
			continue
		var diff: Vector3 = z.global_position - center
		diff.y = 0.0
		var d: float = diff.length()
		if d <= radius:
			if knockback > 0.0 and d > 0.05:
				z.global_position += (diff / d) * knockback
			z.take_damage(dmg, attacker)
			hits += 1
	return hits


func _find_nearest_zombie(origin: Vector3, max_dist: float) -> UnitEntity:
	var best: UnitEntity = null
	var best_d := max_dist
	for z in _zombie_units:
		if is_instance_valid(z) and not z.is_dead:
			var d := origin.distance_to(z.global_position)
			if d < best_d:
				best_d = d
				best = z
	return best


# --- Selection, Right-Click Orders & Army Jeep Boarding/Unloading ---

func _create_move_marker() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.65
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.92, 0.56)
	mat.emission_enabled = true
	mat.emission = Color(0.32, 0.92, 0.56)
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_move_marker = MeshInstance3D.new()
	_move_marker.mesh = torus
	_move_marker.material_override = mat
	_move_marker.visible = false
	_move_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_move_marker)


func _select_single_at(screen_pos: Vector2, additive: bool) -> void:
	var hit := rts_camera.screen_to_ground(screen_pos, 0.0)
	if not hit["hit"]:
		return
	var click_pos: Vector3 = hit["point"]
	var best: Node3D = null
	var best_dist := 2.8

	for v in _vehicles:
		if is_instance_valid(v):
			var dv := Vector2(v.global_position.x - click_pos.x, v.global_position.z - click_pos.z).length()
			if dv < best_dist:
				best_dist = dv
				best = v
	for u in _player_units:
		if is_instance_valid(u) and not u.is_dead and not u.is_seated:
			var du := Vector2(u.global_position.x - click_pos.x, u.global_position.z - click_pos.z).length()
			if du < best_dist:
				best_dist = du
				best = u

	if additive:
		var next := _selected_entities.duplicate()
		if best != null:
			if next.has(best):
				next.erase(best)
			else:
				next.append(best)
		_set_selected_entities(next)
	else:
		_set_selected_entities([best] if best != null else [])


func _select_in_rect(rect: Rect2, additive: bool) -> void:
	var cam := rts_camera.get_camera()
	var picked: Array = _selected_entities.duplicate() if additive else []
	for u in _player_units:
		if not is_instance_valid(u) or u.is_dead or u.is_seated:
			continue
		var p3 := u.global_position + Vector3(0.0, 1.0, 0.0)
		if not cam.is_position_behind(p3) and rect.has_point(cam.unproject_position(p3)):
			if not picked.has(u):
				picked.append(u)
	for v in _vehicles:
		if not is_instance_valid(v):
			continue
		var p3 := v.global_position + Vector3(0.0, 1.2, 0.0)
		if not cam.is_position_behind(p3) and rect.has_point(cam.unproject_position(p3)):
			if not picked.has(v):
				picked.append(v)
	_set_selected_entities(picked)


func _set_selected_entities(entities: Array) -> void:
	for e in _selected_entities:
		if is_instance_valid(e):
			e.set_selected(false)
	_selected_entities = entities
	for e in _selected_entities:
		if is_instance_valid(e):
			e.set_selected(true)
	GameState.set_selection(_selected_entities)


func _issue_right_click_order(screen_pos: Vector2) -> void:
	if _selected_entities.is_empty():
		return
	var hit := rts_camera.screen_to_ground(screen_pos, 0.0)
	if not hit["hit"]:
		return
	var click_pos: Vector3 = hit["point"]

	# 1. Check if Right-Clicked a friendly 5-Seat Army Jeep to board!
	var clicked_jeep: VehicleEntity = null
	for v in _vehicles:
		if is_instance_valid(v) and Vector2(v.global_position.x - click_pos.x, v.global_position.z - click_pos.z).length() <= 3.2:
			clicked_jeep = v
			break
	if clicked_jeep != null:
		var sent_to_board := 0
		for e in _selected_entities:
			if e is UnitEntity and is_instance_valid(e) and not (e as UnitEntity).is_seated:
				(e as UnitEntity).command_board_vehicle(clicked_jeep)
				sent_to_board += 1
		if sent_to_board > 0:
			GameState.notify("Boarding %d unit(s) into Army Jeep (%d/5 seated)..." % [sent_to_board, clicked_jeep.passengers.size()], Color(0.45, 0.92, 1.0))
			return

	# 2. Check if Right-Clicked a Zombie to Focus-Attack!
	var clicked_zombie: UnitEntity = null
	for z in _zombie_units:
		if is_instance_valid(z) and not z.is_dead and Vector2(z.global_position.x - click_pos.x, z.global_position.z - click_pos.z).length() <= 2.4:
			clicked_zombie = z
			break
	if clicked_zombie != null:
		for e in _selected_entities:
			if e is UnitEntity and is_instance_valid(e):
				(e as UnitEntity).command_attack_target(clicked_zombie)
		VFXHelper.spawn_ring_burst(_vfx_root, clicked_zombie.global_position, 1.8, Color(1.0, 0.28, 0.28, 0.9), 0.35)
		return

	# 3. Ground Formation Move for both Units and Army Jeeps
	var movable: Array = []
	for e in _selected_entities:
		if is_instance_valid(e):
			if e is UnitEntity and (e as UnitEntity).is_seated:
				continue
			movable.append(e)
	var cols := ceili(sqrt(float(maxi(1, movable.size()))))
	var spacing := 2.4
	for i in range(movable.size()):
		var row := i / cols
		var col := i % cols
		var offset := Vector3(
			(float(col) - float(cols - 1) * 0.5) * spacing,
			0.0,
			float(row) * spacing
		)
		movable[i].command_move_to(click_pos + offset)

	if _move_marker != null:
		_move_marker.position = Vector3(click_pos.x, 0.08, click_pos.z)
		_move_marker.scale = Vector3(1.0, 0.3, 1.0)
		_move_marker.visible = true
		_move_marker_timer = 0.65


func _on_unload_selected_jeep() -> void:
	var target_jeep: VehicleEntity = null
	for e in _selected_entities:
		if e is VehicleEntity and is_instance_valid(e):
			target_jeep = e as VehicleEntity
			break
	if target_jeep == null and _vehicles.size() > 0:
		for v in _vehicles:
			if is_instance_valid(v) and v.passengers.size() > 0:
				target_jeep = v
				break
	if target_jeep == null or target_jeep.passengers.is_empty():
		return
	var unloaded := target_jeep.unload_all(_units_root)
	GameState.notify("Unloaded %d unit(s) from Army Jeep!" % unloaded.size(), Color(0.55, 0.95, 0.72))
	if not unloaded.is_empty():
		_set_selected_entities(unloaded)


func _on_toggle_gate() -> void:
	var is_open := starter_fort.toggle_gate()
	hud.set_gate_state(is_open)


func _on_toggle_day_night() -> void:
	day_night.toggle_day_night_preview()


func _on_stop_selected() -> void:
	for e in _selected_entities:
		if is_instance_valid(e):
			e.command_stop()


func _on_night_factor_changed(factor: float) -> void:
	world_manager.set_night_light_factor(factor)
	starter_fort.set_night_light_factor(factor)
	for u in _player_units:
		if is_instance_valid(u):
			u.set_night_light_factor(factor)
	for v in _vehicles:
		if is_instance_valid(v):
			v.set_night_light_factor(factor)


func _get_player_units() -> Array:
	return _player_units


func _get_zombie_units() -> Array:
	return _zombie_units


func _cleanup_dead_refs() -> void:
	_player_units = _player_units.filter(func(u): return is_instance_valid(u) and not u.is_dead)
	_zombie_units = _zombie_units.filter(func(z): return is_instance_valid(z) and not z.is_dead)
	_vehicles = _vehicles.filter(func(v): return is_instance_valid(v))


# --- Automated Headless & Visual Milestone 2 Verification ---

func _handle_cmdline_modes() -> void:
	var args := OS.get_cmdline_user_args()
	if "--verify-headless" in args:
		var report := AssetCatalog.verify_all_registered_assets()
		# Test Milestone 2 systems end-to-end:
		# 1) Spawn starting Forger Commander
		_on_starting_commander_chosen("forger")
		hud.hide_picker()
		# 2) Give resources & test HQ Tier 1 -> 2 -> 3 (verify unlimited Commanders after T3!)
		GameState.add_resources(1000, 1000, 1000)
		assert(GameState.get_commander_limit() == 1)
		assert(GameState.try_upgrade_hq()) # Tier 2
		assert(GameState.get_commander_limit() == 2)
		_on_recruit_commander("engineer")
		assert(not GameState.can_recruit_commander()) # 2/2 capped at Tier 2!
		assert(GameState.try_upgrade_hq()) # Tier 3 -> UNLIMITED!
		assert(GameState.get_commander_limit() == -1)
		_on_recruit_commander("medic")
		_on_recruit_commander("sharpshooter")
		_on_recruit_commander("vanguard_chainsword")
		assert(GameState.can_recruit_commander()) # Still unlimited at 5 Commanders!
		# 3) Train advanced troops (Grenadier, Sniper, Flamethrower)
		_on_train_troop("grenadier")
		_on_train_troop("sniper")
		_on_train_troop("flamethrower")
		# 4) Board 5 troops into the 5-Seat Army Jeep (Seat_0..Seat_4) & verify
		var jeep := _vehicles[0]
		var boarded := 0
		for u in _player_units:
			if not u.is_commander and boarded < 5:
				if jeep.board_unit(u):
					boarded += 1
		assert(jeep.passengers.size() == 5)
		# 5) Trigger Commander deployables (Molten Anvil, Auto-Turret, Medic Orb Drone, Signal Flare)
		for u in _player_units:
			if u.is_commander:
				_set_selected_entities([u])
				if u.unit_id == "forger":
					_on_trigger_commander_ability(2) # Molten Anvil
				elif u.unit_id == "engineer":
					_on_trigger_commander_ability(0) # Auto-Turret
				elif u.unit_id == "medic":
					_on_trigger_commander_ability(1) # Medic Orb Drone
				elif u.unit_id == "sharpshooter":
					_on_trigger_commander_ability(1) # Signal Flare
		print("VERIFY_M2_OK MODELS=%d UI=%d HQ_TIER=%d COMMANDERS=%d LIMIT=%s JEEP_SEATS=%d/%d DEPLOYABLES=%d" % [
			report["model_count"], report["texture_count"],
			GameState.hq_tier, GameState.recruited_commanders, GameState.get_commander_limit_label(),
			jeep.passengers.size(), jeep.get_seat_count(), _deployables_root.get_child_count()
		])
		get_tree().quit(0)
	elif "--capture-m2" in args:
		_run_m2_visual_capture()


func _run_m2_visual_capture() -> void:
	var out_dir := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/4a9fed33-0858-4459-84cb-cd77a0089b1d/scratch"
	DirAccess.make_dir_recursive_absolute(out_dir)

	# Setup rich Milestone 2 showcase: Tier 3 HQ (Unlimited Commanders!), 4 Commanders, 5-seat Jeep loaded, deployables active!
	_on_starting_commander_chosen("forger")
	hud.hide_picker()
	GameState.add_resources(1200, 1200, 1200)
	GameState.try_upgrade_hq() # T2
	GameState.try_upgrade_hq() # T3 (Unlimited!)

	var eng := _spawn_commander("engineer", Vector3(-3.8, 0.0, 6.2))
	var med := _spawn_commander("medic", Vector3(3.4, 0.0, 2.0))
	var shp := _spawn_commander("sharpshooter", Vector3(-0.6, 0.0, 7.6))
	_spawn_player_troop("grenadier", Vector3(-1.0, 0.0, 5.2))
	_spawn_player_troop("sniper", Vector3(1.2, 0.0, 5.4))
	_spawn_player_troop("flamethrower", Vector3(2.4, 0.0, 6.6))

	# Load 5 human troops into the 5-Seat Army Jeep!
	var jeep := _vehicles[0]
	var loaded := 0
	for u in _player_units:
		if not u.is_commander and loaded < 5:
			if jeep.board_unit(u):
				loaded += 1

	# Deploy Forger's Molten Anvil, Engineer's Auto-Turret, Medic's Orb Drone & Sharpshooter's Signal Flare!
	_spawn_deployable(DeployableEntity.Kind.MOLTEN_ANVIL, _player_units[0], Vector3(0.0, 0.0, 4.6))
	_spawn_deployable(DeployableEntity.Kind.AUTO_TURRET, eng, Vector3(-5.2, 0.0, 8.8))
	_spawn_deployable(DeployableEntity.Kind.MEDIC_DRONE, med, Vector3(4.5, 0.0, 3.2))
	_spawn_deployable(DeployableEntity.Kind.SIGNAL_FLARE, shp, Vector3(-1.5, 0.0, 17.5))

	starter_fort.toggle_gate()
	hud.set_gate_state(true)
	_set_selected_entities([_player_units[0]]) # Select Forger so Commander Ability buttons show!
	rts_camera.target_position = Vector3(0.0, 0.0, 5.5)
	rts_camera.global_position = Vector3(0.0, 0.0, 5.5)
	rts_camera.target_zoom = 34.0
	for _i in range(8):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/m2_commanders_jeep_day.png")

	# Night render showcasing Molten Anvil firelight, Signal Flare, Jeep Headlights & Watchtower Spotlights!
	GameState.set_time_state(1, 22.5)
	day_night._apply_lighting_for_hour(22.5)
	_set_selected_entities([jeep]) # Show Army Jeep selection & Unload All [U] button!
	for _i in range(8):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/m2_night_flares_jeep.png")

	# Also capture Troop Training Drawer open
	GameState.set_time_state(1, 10.5)
	day_night._apply_lighting_for_hour(10.5)
	hud.toggle_train_drawer()
	for _i in range(5):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/m2_troop_training_drawer.png")

	print("M2_VISUAL_CAPTURES_SAVED_OK")
	get_tree().quit(0)
