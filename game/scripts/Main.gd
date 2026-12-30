extends Node3D
## Main 3D Open-World RTS Controller (Complete — Milestones 1 through 5).
## Wires InfiniteWorldManager (frustum-culled 64m chunks + resource harvesting),
## FortGridManager (drag-built auto-connecting T1 Wood & T2 Concrete walls, farms, watchtowers, traps),
## DayNightController, ZombieDirector (Night Hordes + Zombie Overlord Boss),
## 6 Commanders + 8 Human Troop classes + 5-Seat Army Jeep, Control Groups 1-5,
## Procedural AudioSFX, Delta Save/Load [F5]/[F9], and Minimap-Free Compass HUD.

const SAVE_PATH := "user://savegame.json"

var rts_camera: RTSCamera
var world_manager: InfiniteWorldManager
var day_night: DayNightController
var cloud_system: CloudSystem
var fort_manager: FortGridManager
var zombie_director: ZombieDirector
var hud: GameHUD

var _units_root: Node3D
var _vehicles_root: Node3D
var _deployables_root: Node3D
var _vfx_root: Node3D

var _player_units: Array[UnitEntity] = []
var _zombie_units: Array[UnitEntity] = []
var _vehicles: Array[VehicleEntity] = []
var _selected_entities: Array = [] # UnitEntity, VehicleEntity, or BuildingEntity
var _spatial_hash: SpatialHash = SpatialHash.new(3.5)
var _last_autosaved_night: int = 0

# Control Groups 1..5
var _control_groups: Dictionary = {}
var _last_group_key: int = -1
var _last_group_tap_msec: int = 0

# Build Placement Mode (4.0m snap grid + drag-paint walls/traps!)
var _build_mode_id: String = ""
var _build_yaw_deg: float = 0.0
var _build_dragging: bool = false
var _last_drag_cell: Vector2i = Vector2i(999999, 999999)
var _ghost_mesh: MeshInstance3D = null
var _ghost_mat_ok: StandardMaterial3D = null
var _ghost_mat_bad: StandardMaterial3D = null

# RTS Drag-Box Selection
var _dragging_select: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _move_marker: MeshInstance3D = null
var _move_marker_timer: float = 0.0
var _debug_accum: float = 0.0


func _ready() -> void:
	# 1. 3D RTS Camera (with Zoom-Synced Depth of Field & Trauma Shake)
	rts_camera = RTSCamera.new()
	rts_camera.name = "RTSCamera"
	add_child(rts_camera)

	# 2. Day / Night Atmosphere, 4-Split Cascaded Shadows, SSAO & Glow
	day_night = DayNightController.new()
	day_night.name = "DayNightController"
	add_child(day_night)

	# 2b. GPU-Instanced Moving Low-Poly 3D Clouds + Atmospheric Wind Leaves / Fireflies
	cloud_system = CloudSystem.new()
	cloud_system.name = "CloudSystem"
	add_child(cloud_system)
	cloud_system.initialize(rts_camera)
	day_night.set_cloud_system(cloud_system)

	# 3. Infinite Procedural Open World with Frustum Culling & Resource Nodes
	world_manager = InfiniteWorldManager.new()
	world_manager.name = "InfiniteWorldManager"
	add_child(world_manager)
	world_manager.initialize(rts_camera, GameState.world_seed)

	# 4. Scene Containers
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

	# 5. FortGridManager (Real Destructible/Repairable/Auto-Connecting Starter Settlement)
	fort_manager = FortGridManager.new()
	fort_manager.name = "FortGridManager"
	add_child(fort_manager)
	fort_manager.initialize(_vfx_root, _get_player_units, _get_zombie_units)
	fort_manager.hq_lost.connect(_on_all_hqs_lost)
	fort_manager.build_starter_settlement()

	# 6. ZombieDirector (Day Roaming vs. Night Hordes & Zombie Overlord Boss)
	zombie_director = ZombieDirector.new()
	zombie_director.name = "ZombieDirector"
	add_child(zombie_director)
	zombie_director.initialize(fort_manager, _spawn_zombie_from_config, _get_zombie_units)
	zombie_director.boss_spawned.connect(func(_b):
		rts_camera.add_trauma(0.75)
		rts_camera.trigger_hit_stop(0.06, 0.08)
	)
	zombie_director.boss_defeated.connect(func(_b):
		rts_camera.add_trauma(0.85)
		rts_camera.trigger_hit_stop(0.09, 0.06)
	)

	# 7. Starter Troops, Interactive 5-Seat Army Jeep & Ambient Roaming Zombies
	_spawn_starter_troops()
	_spawn_army_jeep(Vector3(7.2, 0.0, 6.2), -24.0)
	_spawn_ambient_roaming_zombies()
	_create_move_marker()
	_create_build_ghost()

	# 8. Connect Night-Light Factor across World, Fort, Units & Vehicles
	day_night.night_factor_changed.connect(_on_night_factor_changed)
	_on_night_factor_changed(day_night.get_night_factor())

	# 9. Minimap-Free Tactical Compass HUD
	hud = GameHUD.new()
	hud.name = "GameHUD"
	add_child(hud)
	hud.commander_chosen.connect(_on_starting_commander_chosen)
	hud.recruit_commander_requested.connect(_on_recruit_commander)
	hud.train_troop_requested.connect(_on_train_troop)
	hud.build_jeep_requested.connect(_on_build_jeep)
	hud.upgrade_hq_requested.connect(_on_upgrade_hq)
	hud.build_selected.connect(_enter_build_mode)
	hud.ability_triggered.connect(_on_trigger_commander_ability)
	hud.unload_jeep_requested.connect(_on_unload_selected_jeep)
	hud.toggle_gate_requested.connect(_on_toggle_gate)
	hud.toggle_day_night_requested.connect(_on_toggle_day_night)
	hud.center_hq_requested.connect(_focus_primary_hq)
	hud.stop_units_requested.connect(_on_stop_selected)
	hud.save_requested.connect(func(): save_game(SaveManager.MANUAL_SAVE_PATH))
	hud.load_requested.connect(func(): load_game(SaveManager.MANUAL_SAVE_PATH))
	hud.shake_toggle_requested.connect(func(): hud.set_shake_state(rts_camera.toggle_shake()))
	hud.dof_toggle_requested.connect(func(): hud.set_dof_state(rts_camera.toggle_dof()))
	hud.summon_horde_requested.connect(func(): zombie_director.spawn_night_horde_wave(maxi(GameState.day_number, 3), true))
	hud.restart_requested.connect(func(): get_tree().reload_current_scene())

	_handle_cmdline_modes()


func _exit_tree() -> void:
	UnitEntity.clear_static_caches()
	WorldChunk.clear_static_caches()
	VFXHelper.clear_static_caches()
	AssetCatalog.clear_runtime_shaders()


func _process(delta: float) -> void:
	# Rebuild O(1) SpatialHash once per frame for smooth squad/horde boid separation
	_spatial_hash.rebuild(_player_units, _zombie_units)

	if Input.is_action_just_pressed("toggle_debug"):
		hud.toggle_debug_overlay()
	if Input.is_action_just_pressed("toggle_gate"):
		_on_toggle_gate()
	if Input.is_action_just_pressed("toggle_time_skip"):
		_on_toggle_day_night()

	# Safe-boundary Dawn Autosave (dedicated autosave slot, never clobbers [F5] manual save!)
	if GameState.nights_survived > _last_autosaved_night and not GameState.is_night:
		_last_autosaved_night = GameState.nights_survived
		save_game(SaveManager.AUTOSAVE_PATH, true)

	# Check Dawn Victory after surviving 5 nights!
	if not GameState.victory_reached and GameState.nights_survived >= 5:
		GameState.victory_reached = true
		AudioSFX.play("level_up", 2.0)
		hud.show_victory_banner(GameState.nights_survived, GameState.zombies_slain)

	# Update 3D build placement ghost preview
	if _build_mode_id != "":
		_update_build_ghost()

	if _move_marker != null and _move_marker.visible:
		_move_marker_timer -= delta
		if _move_marker_timer <= 0.0:
			_move_marker.visible = false
		else:
			var s := 1.0 + (0.65 - _move_marker_timer) * 1.1
			_move_marker.scale = Vector3(s, 0.3, s)

	# Update Tactical Horizon Compass (minimap-free navigation!)
	_update_compass_hud()

	_debug_accum += delta
	if _debug_accum >= 0.2:
		_debug_accum = 0.0
		_cleanup_dead_refs()
		var fps := Engine.get_frames_per_second()
		var cp := rts_camera.global_position
		var cc := world_manager.current_camera_chunk
		var txt := (
			"INFINITE OPEN WORLD (Frustum Culling Active)\n" +
			"FPS: %d  |  Pos: (%.0f, %.0f)  |  Chunk: (%d, %d)\n" +
			"Chunks: %d Loaded | %d Visible | %d Culled\n" +
			"Base: %d Structures | Units: %d | Jeeps: %d | Zombies: %d | Slain: %d"
		) % [
			fps, cp.x, cp.z, cc.x, cc.y,
			world_manager.loaded_chunk_count,
			world_manager.visible_chunk_count,
			world_manager.culled_chunk_count,
			fort_manager.buildings.size(),
			_player_units.size(), _vehicles.size(), _zombie_units.size(), GameState.zombies_slain
		]
		hud.update_debug_stats(txt)
		hud.refresh_live_selection_status()
		hud.update_boss_bar(GameState.active_boss as UnitEntity)


func _unhandled_input(event: InputEvent) -> void:
	if hud != null and hud.is_picker_open():
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var ke := event as InputEventKey
		if ke.keycode == KEY_ESCAPE:
			if _build_mode_id != "":
				_exit_build_mode()
				return
			hud.close_all_drawers()
			return
		if ke.keycode == KEY_F5:
			save_game()
			return
		if ke.keycode == KEY_F9:
			load_game()
			return
		if ke.keycode == KEY_R and _build_mode_id != "":
			_build_yaw_deg = fmod(_build_yaw_deg + 90.0, 360.0)
			AudioSFX.play("ui_click", -4.0)
			return
		if ke.keycode >= KEY_1 and ke.keycode <= KEY_5:
			var grp := int(ke.keycode - KEY_0)
			if ke.ctrl_pressed:
				_assign_control_group(grp)
			else:
				_recall_control_group(grp)
			return
		match ke.keycode:
			KEY_Z:
				_on_trigger_commander_ability(0)
			KEY_C:
				_on_trigger_commander_ability(1)
			KEY_V:
				_on_trigger_commander_ability(2)
			KEY_U:
				_on_unload_selected_jeep()
			KEY_F:
				hud.toggle_build_drawer()
			KEY_B:
				hud.toggle_train_drawer()
			KEY_R:
				hud.toggle_recruit_drawer()
			KEY_H:
				zombie_director.spawn_night_horde_wave(maxi(GameState.day_number, 3), true)
			KEY_M:
				var m := AudioSFX.toggle_mute()
				hud.set_mute_state(m)
			KEY_X:
				_on_stop_selected()
		return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# Build Mode Click / Drag-Paint Placement!
		if _build_mode_id != "":
			if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				_exit_build_mode()
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_build_dragging = true
					_last_drag_cell = Vector2i(999999, 999999)
					_try_place_build_at_mouse(mb.position)
				else:
					_build_dragging = false
				return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging_select = true
				_drag_start = mb.position
				hud.set_marquee(false, Rect2())
			elif _dragging_select:
				_dragging_select = false
				hud.set_marquee(false, Rect2())
				if _drag_start.distance_to(mb.position) < 8.0:
					_select_single_at(mb.position, mb.shift_pressed)
				else:
					_select_in_rect(Rect2(_drag_start, mb.position - _drag_start).abs(), mb.shift_pressed)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_issue_right_click_order(mb.position)

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _build_mode_id != "" and _build_dragging:
			var def := GameState.get_build_def(_build_mode_id)
			if def.get("draggable", false):
				_try_place_build_at_mouse(mm.position)
			return
		if _dragging_select and _drag_start.distance_to(mm.position) >= 8.0:
			hud.set_marquee(true, Rect2(_drag_start, mm.position - _drag_start).abs())


# --- Build Mode & Auto-Connecting Wall Placement ---

func _create_build_ghost() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(3.9, 2.2, 3.9)
	_ghost_mat_ok = StandardMaterial3D.new()
	_ghost_mat_ok.albedo_color = Color(0.22, 0.92, 0.45, 0.42)
	_ghost_mat_ok.emission_enabled = true
	_ghost_mat_ok.emission = Color(0.22, 0.92, 0.45)
	_ghost_mat_ok.emission_energy_multiplier = 0.8
	_ghost_mat_ok.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat_ok.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_ghost_mat_bad = StandardMaterial3D.new()
	_ghost_mat_bad.albedo_color = Color(1.0, 0.25, 0.25, 0.45)
	_ghost_mat_bad.emission_enabled = true
	_ghost_mat_bad.emission = Color(1.0, 0.25, 0.25)
	_ghost_mat_bad.emission_energy_multiplier = 0.8
	_ghost_mat_bad.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat_bad.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_ghost_mesh = MeshInstance3D.new()
	_ghost_mesh.mesh = box
	_ghost_mesh.material_override = _ghost_mat_ok
	_ghost_mesh.visible = false
	_ghost_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ghost_mesh)


func _enter_build_mode(build_id: String) -> void:
	var def := GameState.get_build_def(build_id)
	if GameState.hq_tier < def.get("tier_req", 1):
		GameState.notify("%s requires HQ Tier %d!" % [def["name"], def["tier_req"]], Color(1.0, 0.52, 0.38))
		return
	_build_mode_id = build_id
	_build_yaw_deg = 0.0
	hud.close_all_drawers()
	hud.set_build_mode_banner(def["name"], def.get("draggable", false))
	AudioSFX.play("ui_click")


func _exit_build_mode() -> void:
	_build_mode_id = ""
	_build_dragging = false
	if _ghost_mesh != null:
		_ghost_mesh.visible = false
	hud.set_build_mode_banner("", false)


func _update_build_ghost() -> void:
	if _ghost_mesh == null:
		return
	var mouse_pos := get_viewport().get_mouse_position()
	var hit := rts_camera.screen_to_ground(mouse_pos, 0.0)
	if not hit["hit"]:
		_ghost_mesh.visible = false
		return
	var cell := fort_manager.world_to_cell(hit["point"])
	var def := GameState.get_build_def(_build_mode_id)
	var span: Vector2i = def.get("grid_span", Vector2i(1, 1))
	var is_gate: bool = def.get("kind", "") == "gate"
	var wpos := fort_manager.gate_cell_to_world(cell, _build_yaw_deg) if is_gate else fort_manager.cell_to_world(cell)
	_ghost_mesh.position = Vector3(wpos.x, 1.1, wpos.z)
	_ghost_mesh.rotation_degrees.y = _build_yaw_deg
	_ghost_mesh.scale = Vector3(float(span.x), 1.0, float(span.y))
	var ok := fort_manager.can_place(_build_mode_id, cell, _build_yaw_deg) and GameState.can_afford(def["cost"])
	_ghost_mesh.material_override = _ghost_mat_ok if ok else _ghost_mat_bad
	_ghost_mesh.visible = true


func _try_place_build_at_mouse(screen_pos: Vector2) -> void:
	var hit := rts_camera.screen_to_ground(screen_pos, 0.0)
	if not hit["hit"]:
		return
	var cell := fort_manager.world_to_cell(hit["point"])
	if cell == _last_drag_cell:
		return
	_last_drag_cell = cell
	var placed := fort_manager.place_structure(_build_mode_id, cell, _build_yaw_deg, false)
	if placed != null:
		var def := GameState.get_build_def(_build_mode_id)
		world_manager.record_tile_modification(placed.global_position, _build_mode_id)
		if not def.get("draggable", false):
			_exit_build_mode()


# --- Tactical Horizon Compass (Minimap-Free Navigation) ---

func _update_compass_hud() -> void:
	if hud == null:
		return
	var cam_pos := rts_camera.global_position
	var cam_yaw := rts_camera.rotation.y
	var markers: Array[Dictionary] = []

	for hq_pos in fort_manager.get_hq_positions():
		markers.append({"pos": hq_pos, "label": "HQ", "color": Color(0.35, 0.80, 1.0)})
	for u in _player_units:
		if is_instance_valid(u) and not u.is_dead and u.is_commander:
			markers.append({"pos": u.global_position, "label": "CMD", "color": Color(1.0, 0.86, 0.30)})
	for v in _vehicles:
		if is_instance_valid(v):
			markers.append({"pos": v.global_position, "label": "JEEP", "color": Color(0.55, 0.96, 0.65)})
	if zombie_director.has_active_horde:
		markers.append({"pos": zombie_director.last_horde_origin, "label": "HORDE", "color": Color(1.0, 0.28, 0.28)})
	if GameState.active_boss != null and is_instance_valid(GameState.active_boss):
		markers.append({"pos": (GameState.active_boss as Node3D).global_position, "label": "BOSS", "color": Color(1.0, 0.15, 0.15)})

	hud.update_compass(cam_pos, cam_yaw, markers)


# --- Control Groups (1..5) ---

func _assign_control_group(grp: int) -> void:
	if _selected_entities.is_empty():
		return
	_control_groups[grp] = _selected_entities.duplicate()
	AudioSFX.play("ui_click")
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
		rts_camera.focus_world_point((valid[0] as Node3D).global_position)
	_last_group_key = grp
	_last_group_tap_msec = now


# --- Commander Spawning, Recruitment & HQ Progression ---

func _on_starting_commander_chosen(commander_id: String) -> void:
	GameState.starting_commander_id = commander_id
	AudioSFX.play("level_up", -2.0)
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
		GameState.notify("Need %dW, %dS, %dF, %d Sup to recruit Commander!" % [c["wood"], c["scrap"], c["food"], c["supply"]], Color(1.0, 0.48, 0.42))
		return
	var hq := fort_manager.get_nearest_hq(rts_camera.global_position)
	var base_pt := (hq.global_position + Vector3(0.0, 0.0, 5.5)) if hq != null else Vector3(0.0, 0.0, 2.5)
	var offset := Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-1.5, 2.5))
	var cmd := _spawn_commander(commander_id, base_pt + offset)
	if cmd != null:
		AudioSFX.play("level_up", -2.0)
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
	cmd.bind_combat_context(_vfx_root, _get_player_units, _get_zombie_units, fort_manager, world_manager, _spatial_hash)
	cmd.died.connect(_on_unit_died)
	cmd.set_night_light_factor(day_night.get_night_factor())
	_player_units.push_front(cmd)
	return cmd


func _on_upgrade_hq() -> void:
	if GameState.try_upgrade_hq():
		AudioSFX.play("level_up")
		var hq := fort_manager.get_nearest_hq(rts_camera.global_position)
		var pt := hq.global_position if hq != null else Vector3(0.0, 0.0, -5.5)
		VFXHelper.spawn_ring_burst(_vfx_root, pt, 11.0, Color(1.0, 0.85, 0.30, 0.95), 0.8)


func _on_train_troop(troop_id: String) -> void:
	var def := GameState.get_troop_def(troop_id)
	if GameState.hq_tier < def.get("tier_req", 1):
		GameState.notify("%s requires HQ Tier %d!" % [def["name"], def["tier_req"]], Color(1.0, 0.55, 0.38))
		return
	if not GameState.try_spend(def["cost"]):
		GameState.notify("Not enough resources or Supply for %s!" % def["name"], Color(1.0, 0.45, 0.42))
		return
	var hq := fort_manager.get_nearest_hq(rts_camera.global_position)
	var base_pt := (hq.global_position + Vector3(0.0, 0.0, 6.5)) if hq != null else Vector3(0.0, 0.0, 6.0)
	var spawn_pos := base_pt + Vector3(randf_range(-3.6, 3.6), 0.0, randf_range(-2.0, 2.5))
	var u := _spawn_player_troop(troop_id, spawn_pos)
	if u != null:
		AudioSFX.play("ui_click")
		GameState.notify("Trained %s!" % u.display_name, Color(0.65, 0.94, 0.72))


func _on_build_jeep() -> void:
	if not GameState.try_spend(GameState.JEEP_BUILD_COST):
		GameState.notify("Need 70W, 110S, 2 Sup to build Army Jeep!", Color(1.0, 0.45, 0.42))
		return
	var hq := fort_manager.get_nearest_hq(rts_camera.global_position)
	var base_pt := (hq.global_position + Vector3(6.5, 0.0, 9.5)) if hq != null else Vector3(6.5, 0.0, 7.0)
	var jeep := _spawn_army_jeep(base_pt, 0.0)
	if jeep != null:
		AudioSFX.play("build_snap")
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
	u.bind_combat_context(_vfx_root, _get_player_units, _get_zombie_units, fort_manager, world_manager, _spatial_hash)
	u.died.connect(_on_unit_died)
	_player_units.append(u)
	return u


func _spawn_zombie_from_config(cfg: Dictionary, pos: Vector3) -> UnitEntity:
	var z := UnitEntity.new()
	z.position = Vector3(pos.x, 0.0, pos.z)
	_units_root.add_child(z)
	z.setup(cfg)
	z.bind_combat_context(_vfx_root, _get_zombie_units, _get_player_units, fort_manager, world_manager, _spatial_hash)
	z.died.connect(_on_unit_died)
	_zombie_units.append(z)
	return z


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
		{"id": "zombie_shambler", "name": "Shambler", "model_id": "zombie_shambler", "pos": Vector3(-5.0, 0.0, 29.0), "hp": 115, "dmg": 12, "spd": 2.4, "rng": 2.1, "xp": 35},
		{"id": "zombie_shambler", "name": "Shambler", "model_id": "zombie_shambler", "pos": Vector3(2.0, 0.0, 32.0), "hp": 115, "dmg": 12, "spd": 2.3, "rng": 2.1, "xp": 35},
		{"id": "zombie_runner", "name": "Fast Runner", "model_id": "zombie_runner", "pos": Vector3(8.0, 0.0, 28.0), "hp": 85, "dmg": 16, "spd": 4.5, "rng": 2.1, "xp": 45},
		{"id": "zombie_spitter", "name": "Acid Spitter", "model_id": "zombie_spitter", "pos": Vector3(-11.0, 0.0, 33.0), "hp": 95, "dmg": 18, "spd": 2.8, "rng": 10.5, "xp": 55},
		{"id": "zombie_claw_mutant", "name": "Claw Mutant", "model_id": "zombie_claw_mutant", "pos": Vector3(31.0, 0.0, 8.0), "hp": 260, "dmg": 28, "spd": 3.5, "rng": 2.6, "xp": 95},
		{"id": "zombie_stitched_hulk", "name": "Stitched Hulk", "model_id": "zombie_stitched_hulk", "pos": Vector3(35.0, 0.0, 14.0), "hp": 340, "dmg": 34, "spd": 2.5, "rng": 2.6, "xp": 110},
	]
	for p in packs:
		_spawn_zombie_from_config({
			"id": p["id"], "name": p["name"], "role": "Roaming Infected",
			"model_id": p["model_id"], "team": UnitEntity.Team.ZOMBIE,
			"max_hp": p["hp"], "damage": p["dmg"], "move_speed": p["spd"],
			"attack_range": p["rng"], "xp_reward": p["xp"], "is_wandering": true,
		}, p["pos"])


func _on_unit_died(unit: UnitEntity, killer: UnitEntity) -> void:
	if unit.team == UnitEntity.Team.ZOMBIE:
		_zombie_units.erase(unit)
		GameState.zombies_slain += 1
		for u in _player_units:
			if is_instance_valid(u) and not u.is_dead and u.is_commander:
				if u == killer or u.global_position.distance_to(unit.global_position) <= 28.0:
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


func _on_all_hqs_lost() -> void:
	GameState.is_game_over = true
	AudioSFX.play("boss_roar")
	hud.show_game_over_overlay(GameState.nights_survived, GameState.zombies_slain)


# --- Commander Active Abilities ---

func _get_selected_commander() -> UnitEntity:
	for e in _selected_entities:
		if is_instance_valid(e) and e is UnitEntity and (e as UnitEntity).is_commander and not (e as UnitEntity).is_seated:
			return e as UnitEntity
	return null


func _on_trigger_commander_ability(idx: int) -> void:
	var cmd := _get_selected_commander()
	if cmd == null or idx < 0 or idx >= cmd.ability_specs.size():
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
			AudioSFX.play("level_up", -3.0)
			GameState.notify("%s: Rally Aura! Nearby squad empowered!" % cmd.display_name, Color(1.0, 0.90, 0.42))
		"shockwave_slam", "rending_cleave", "hammer_slam":
			var rad := 6.5 if ab_id != "rending_cleave" else 5.8
			var dmg := 100 if ab_id == "hammer_slam" else (110 if ab_id == "rending_cleave" else 85)
			var col := Color(1.0, 0.48, 0.14, 0.95) if ab_id == "hammer_slam" else Color(0.45, 0.80, 1.0, 0.95)
			var hits := _damage_zombies_in_radius(origin, rad, dmg, cmd, 3.2)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, rad, col, 0.5)
			rts_camera.add_trauma(0.48)
			if hits > 0:
				rts_camera.trigger_hit_stop(0.045, 0.08)
			AudioSFX.play("explosion")
			GameState.notify("%s used %s (%d hit)!" % [cmd.display_name, spec["name"], hits], col)
		"hold_the_line":
			cmd.heal(180)
			cmd.apply_buff(8.0, 1.15, 1.0, 0.55)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 4.5, Color(0.32, 0.72, 1.0, 0.95), 0.55)
			AudioSFX.play("heal")
			GameState.notify("%s: Hold the Line! (+180 HP & Fortified Armor)" % cmd.display_name, Color(0.48, 0.82, 1.0))
		"deploy_turret":
			_spawn_deployable(DeployableEntity.Kind.AUTO_TURRET, cmd, origin + fwd * 2.8)
			AudioSFX.play("build_snap")
			GameState.notify("%s deployed Twin-Barrel Auto-Turret!" % cmd.display_name, Color(0.45, 0.92, 1.0))
		"field_repair":
			for v in _vehicles:
				if is_instance_valid(v) and v.global_position.distance_to(origin) <= 13.0:
					v.repair(180)
			for b in fort_manager.buildings:
				if is_instance_valid(b) and not b.is_destroyed and b.global_position.distance_to(origin) <= 14.0:
					fort_manager.repair_building(b, 180)
			for d in _deployables_root.get_children():
				if d is DeployableEntity and (d as DeployableEntity).global_position.distance_to(origin) <= 13.0:
					(d as DeployableEntity).repair(160)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 13.0, Color(1.0, 0.82, 0.32, 0.9), 0.55)
			AudioSFX.play("heal")
			GameState.notify("%s: Rapid Field Repair restored nearby walls, Jeeps & turrets!" % cmd.display_name, Color(1.0, 0.86, 0.42))
		"shock_trap":
			var hits := _damage_zombies_in_radius(origin, 7.2, 75, cmd, 1.5)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 7.2, Color(0.38, 0.92, 1.0, 0.95), 0.45)
			AudioSFX.play("sniper")
			GameState.notify("%s: Shock Pulse (%d zombies zapped)!" % [cmd.display_name, hits], Color(0.45, 0.92, 1.0))
		"healing_pulse":
			var healed := 0
			for u in _player_units:
				if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(origin) <= 11.0:
					u.heal(140)
					healed += 1
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 11.0, Color(0.32, 1.0, 0.56, 0.95), 0.6)
			AudioSFX.play("heal")
			GameState.notify("%s: Healing Pulse restored %d allies!" % [cmd.display_name, healed], Color(0.40, 1.0, 0.62))
		"deploy_drone":
			_spawn_deployable(DeployableEntity.Kind.MEDIC_DRONE, cmd, origin + Vector3(2.0, 0.0, 0.0))
			AudioSFX.play("heal")
			GameState.notify("%s deployed Hovering Medic Orb Drone!" % cmd.display_name, Color(0.40, 1.0, 0.65))
		"adrenaline_stim":
			_buff_allies_in_radius(origin, 11.0, 10.0, 1.25, 1.40)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 11.0, Color(0.40, 1.0, 0.82, 0.9), 0.55)
			AudioSFX.play("level_up", -4.0)
			GameState.notify("%s: Adrenaline Stim active (+40% Speed & Fire Rate)!" % cmd.display_name, Color(0.45, 1.0, 0.85))
		"piercing_shot":
			var target := _find_nearest_zombie(origin, 28.0)
			AudioSFX.play("sniper")
			if target != null:
				VFXHelper.spawn_tracer(_vfx_root, origin + Vector3(0, 1.4, 0), target.global_position + Vector3(0, 1.1, 0), Color(1.0, 0.28, 0.28), 0.14, 0.24)
				target.take_damage(150, cmd)
				GameState.notify("%s: Piercing Shot dealt 150 DMG!" % cmd.display_name, Color(1.0, 0.45, 0.42))
			else:
				VFXHelper.spawn_tracer(_vfx_root, origin + Vector3(0, 1.4, 0), origin + fwd * 18.0 + Vector3(0, 1.4, 0), Color(1.0, 0.28, 0.28), 0.14, 0.22)
		"signal_flare":
			_spawn_deployable(DeployableEntity.Kind.SIGNAL_FLARE, cmd, origin + fwd * 5.0)
			VFXHelper.spawn_ring_burst(_vfx_root, origin + fwd * 5.0, 16.0, Color(1.0, 0.65, 0.30, 0.9), 0.7)
			AudioSFX.play("flame")
			GameState.notify("%s launched Signal Flare — illuminating night sector!" % cmd.display_name, Color(1.0, 0.76, 0.36))
		"rapid_volley":
			var shots := 0
			for z_any in _zombie_units.duplicate():
				var z := z_any as UnitEntity
				if shots >= 5:
					break
				if is_instance_valid(z) and not z.is_dead and z.global_position.distance_to(origin) <= 18.0:
					VFXHelper.spawn_tracer(_vfx_root, origin + Vector3(0, 1.35, 0), z.global_position + Vector3(0, 1.1, 0), Color(1.0, 0.85, 0.35), 0.09, 0.18)
					z.take_damage(52, cmd)
					shots += 1
			AudioSFX.play("gunshot")
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 8.0, Color(1.0, 0.82, 0.32, 0.85), 0.4)
		"masterwork_temper":
			_buff_allies_in_radius(origin, 12.0, 12.0, 1.45, 1.15)
			for u in _player_units:
				if is_instance_valid(u) and not u.is_dead and u.global_position.distance_to(origin) <= 12.0:
					u.heal(80)
			VFXHelper.spawn_ring_burst(_vfx_root, origin, 12.0, Color(1.0, 0.62, 0.20, 0.95), 0.6)
			AudioSFX.play("level_up", -2.0)
			GameState.notify("%s: Masterwork Temper (+45% DMG & +80 HP)!" % cmd.display_name, Color(1.0, 0.72, 0.30))
		"deploy_anvil":
			_spawn_deployable(DeployableEntity.Kind.MOLTEN_ANVIL, cmd, origin + fwd * 2.8)
			VFXHelper.spawn_ring_burst(_vfx_root, origin + fwd * 2.8, 7.5, Color(1.0, 0.50, 0.12, 0.95), 0.6)
			AudioSFX.play("build_snap")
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


# --- Selection & Smart Right-Click Orders (Board Jeep / Harvest / Repair / Attack / Move) ---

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
	var best_dist := 2.9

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
	if best == null:
		var b_hit := fort_manager.get_nearest_building(click_pos, 3.2)
		if b_hit != null:
			best = b_hit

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

	# 1. Board friendly 5-Seat Army Jeep
	var clicked_jeep: VehicleEntity = null
	for v in _vehicles:
		if is_instance_valid(v) and Vector2(v.global_position.x - click_pos.x, v.global_position.z - click_pos.z).length() <= 3.2:
			clicked_jeep = v
			break
	if clicked_jeep != null:
		var sent := 0
		for e in _selected_entities:
			if e is UnitEntity and is_instance_valid(e) and not (e as UnitEntity).is_seated:
				(e as UnitEntity).command_board_vehicle(clicked_jeep)
				sent += 1
		if sent > 0:
			GameState.notify("Boarding %d unit(s) into Army Jeep (%d/5 seated)..." % [sent, clicked_jeep.passengers.size()], Color(0.45, 0.92, 1.0))
			return

	# 2. Focus-Attack Zombie / Boss
	var clicked_zombie: UnitEntity = null
	for z in _zombie_units:
		if is_instance_valid(z) and not z.is_dead and Vector2(z.global_position.x - click_pos.x, z.global_position.z - click_pos.z).length() <= 2.6:
			clicked_zombie = z
			break
	if clicked_zombie != null:
		for e in _selected_entities:
			if e is UnitEntity and is_instance_valid(e):
				(e as UnitEntity).command_attack_target(clicked_zombie)
		VFXHelper.spawn_ring_burst(_vfx_root, clicked_zombie.global_position, 1.8, Color(1.0, 0.28, 0.28, 0.9), 0.35)
		return

	# 3. Worker Repair damaged structure or wall
	var clicked_b := fort_manager.get_nearest_building(click_pos, 3.0)
	if clicked_b != null and clicked_b.hp < clicked_b.max_hp:
		var repairers := 0
		for e in _selected_entities:
			if e is UnitEntity and is_instance_valid(e) and (e as UnitEntity).unit_id == "worker":
				(e as UnitEntity).command_repair_building(clicked_b)
				repairers += 1
		if repairers > 0:
			GameState.notify("Sent %d worker(s) to repair %s!" % [repairers, clicked_b.display_name], Color(0.95, 0.85, 0.45))
			return

	# 4. Worker Harvest Wood / Scrap Resource Node
	var clicked_res := world_manager.find_resource_near(click_pos, 3.4)
	if clicked_res != null:
		var harvesters := 0
		for e in _selected_entities:
			if e is UnitEntity and is_instance_valid(e) and (e as UnitEntity).unit_id == "worker":
				(e as UnitEntity).command_gather_resource(clicked_res)
				harvesters += 1
		if harvesters > 0:
			var rlabel := "Wood" if clicked_res.kind == ResourceNode.Kind.WOOD else "Scrap"
			GameState.notify("Sent %d worker(s) to harvest %s!" % [harvesters, rlabel], Color(0.75, 0.95, 0.65))
			VFXHelper.spawn_ring_burst(_vfx_root, clicked_res.global_position, 2.2, Color(0.85, 0.95, 0.40, 0.85), 0.4)
			return

	# 5. Ground Formation Move (Units + Army Jeeps)
	var movable: Array = []
	for e in _selected_entities:
		if is_instance_valid(e) and (e is UnitEntity or e is VehicleEntity):
			if e is UnitEntity and (e as UnitEntity).is_seated:
				continue
			movable.append(e)
	if movable.is_empty():
		return
	var cols := ceili(sqrt(float(movable.size())))
	var spacing := 2.4
	for i in range(movable.size()):
		var row := i / cols
		var col := i % cols
		var offset := Vector3((float(col) - float(cols - 1) * 0.5) * spacing, 0.0, float(row) * spacing)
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
	if target_jeep == null:
		for v in _vehicles:
			if is_instance_valid(v) and v.passengers.size() > 0:
				target_jeep = v
				break
	if target_jeep == null or target_jeep.passengers.is_empty():
		return
	var unloaded := target_jeep.unload_all(_units_root)
	AudioSFX.play("ui_click")
	GameState.notify("Unloaded %d unit(s) from Army Jeep!" % unloaded.size(), Color(0.55, 0.95, 0.72))
	if not unloaded.is_empty():
		_set_selected_entities(unloaded)


func _on_toggle_gate() -> void:
	var is_open := fort_manager.toggle_all_gates()
	hud.set_gate_state(is_open)


func _on_toggle_day_night() -> void:
	day_night.toggle_day_night_preview()


func _focus_primary_hq() -> void:
	var hqs := fort_manager.get_hq_positions()
	rts_camera.focus_world_point(hqs[0] if not hqs.is_empty() else Vector3.ZERO)


func _on_stop_selected() -> void:
	for e in _selected_entities:
		if is_instance_valid(e) and (e is UnitEntity or e is VehicleEntity):
			e.command_stop()


func _on_night_factor_changed(factor: float) -> void:
	world_manager.set_night_light_factor(factor)
	fort_manager.set_night_light_factor(factor)
	for u in _player_units:
		if is_instance_valid(u):
			u.set_night_light_factor(factor)
	for v in _vehicles:
		if is_instance_valid(v):
			v.set_night_light_factor(factor)


# --- Atomic Crash-Safe Delta Save / Load System ([F5] Save, [F9] Load, Dawn Autosave) ---

func save_game(path: String = SaveManager.MANUAL_SAVE_PATH, silent: bool = false) -> bool:
	var units_data: Array = []
	for u in _player_units:
		if is_instance_valid(u) and not u.is_dead and not u.is_seated:
			units_data.append({
				"id": u.unit_id, "is_cmd": u.is_commander,
				"px": u.global_position.x, "pz": u.global_position.z,
				"hp": u.hp, "lvl": u.level, "xp": u.xp,
			})
	var jeeps_data: Array = []
	for v in _vehicles:
		if is_instance_valid(v):
			jeeps_data.append({"px": v.global_position.x, "pz": v.global_position.z, "yaw": v.rotation_degrees.y, "hp": v.hp})

	var payload := {
		"seed": str(GameState.world_seed), # Stored as String per save-systems skill (prevents JSON 53-bit float loss)
		"wood": GameState.wood, "scrap": GameState.scrap, "food": GameState.food,
		"supply_max": GameState.supply_max, "hq_tier": GameState.hq_tier,
		"day": GameState.day_number, "hour": GameState.time_of_day,
		"nights_survived": GameState.nights_survived, "zombies_slain": GameState.zombies_slain,
		"chunk_deltas": world_manager.serialize_deltas(),
		"buildings": fort_manager.serialize_all(),
		"units": units_data,
		"jeeps": jeeps_data,
	}
	var err := SaveManager.save_atomic(path, payload)
	if err != OK:
		GameState.notify("Failed to write save file (err %d)!" % err, Color(1.0, 0.4, 0.4))
		return false
	if not silent:
		AudioSFX.play("ui_click")
		GameState.notify("World Saved [F5]! (%d structures, %d units • atomic .bak protected)" % [payload["buildings"].size(), units_data.size()], Color(0.55, 0.96, 0.72))
	else:
		GameState.notify("Dawn Autosave complete (%d structures)" % payload["buildings"].size(), Color(0.65, 0.90, 0.80))
	return true


func load_game(path: String = SaveManager.MANUAL_SAVE_PATH) -> bool:
	var data := SaveManager.load_safe(path)
	if data.is_empty() and path == SaveManager.MANUAL_SAVE_PATH:
		data = SaveManager.load_safe(SaveManager.AUTOSAVE_PATH)
	if data.is_empty():
		GameState.notify("No saved world found yet — press [F5] to save first!", Color(1.0, 0.78, 0.42))
		return false

	GameState.world_seed = int(str(data.get("seed", str(GameState.world_seed))))
	GameState.wood = int(data.get("wood", 400))
	GameState.scrap = int(data.get("scrap", 300))
	GameState.food = int(data.get("food", 240))
	GameState.supply_max = int(data.get("supply_max", 20))
	GameState.hq_tier = int(data.get("hq_tier", 1))
	GameState.nights_survived = int(data.get("nights_survived", 0))
	GameState.zombies_slain = int(data.get("zombies_slain", 0))
	GameState.is_game_over = false
	GameState.set_time_state(int(data.get("day", 1)), float(data.get("hour", 9.0)))

	world_manager.load_deltas(data.get("chunk_deltas", {}))
	fort_manager.clear_all()
	for bd in data.get("buildings", []):
		var b := fort_manager.place_structure(
			String(bd["id"]),
			Vector2i(int(bd["cx"]), int(bd["cz"])),
			float(bd["yaw"]),
			true,
			Vector3(float(bd["px"]), 0.0, float(bd["pz"]))
		)
		if b != null:
			b.hp = int(bd.get("hp", b.max_hp))

	for u in _player_units:
		if is_instance_valid(u):
			u.queue_free()
	_player_units.clear()
	for v in _vehicles:
		if is_instance_valid(v):
			v.queue_free()
	_vehicles.clear()
	GameState.recruited_commanders = 0
	GameState.supply_used = 0

	for ud in data.get("units", []):
		var pos := Vector3(float(ud["px"]), 0.0, float(ud["pz"]))
		var u: UnitEntity
		if bool(ud.get("is_cmd", false)):
			u = _spawn_commander(String(ud["id"]), pos)
		else:
			u = _spawn_player_troop(String(ud["id"]), pos)
		if u != null:
			u.hp = int(ud.get("hp", u.max_hp))
			u.level = int(ud.get("lvl", 1))
			u.xp = int(ud.get("xp", 0))
			GameState.supply_used += 1
	for jd in data.get("jeeps", []):
		var j := _spawn_army_jeep(Vector3(float(jd["px"]), 0.0, float(jd["pz"])), float(jd.get("yaw", 0.0)))
		if j != null:
			j.hp = int(jd.get("hp", j.max_hp))

	_set_selected_entities([])
	GameState.resources_changed.emit()
	hud.hide_picker()
	hud.hide_end_overlays()
	AudioSFX.play("level_up", -4.0)
	GameState.notify("World Loaded [F9]! (%d structures restored)" % fort_manager.buildings.size(), Color(0.55, 0.92, 1.0))
	return true


func _get_player_units() -> Array:
	return _player_units


func _get_zombie_units() -> Array:
	return _zombie_units


func _cleanup_dead_refs() -> void:
	_player_units = _player_units.filter(func(u): return is_instance_valid(u) and not u.is_dead)
	_zombie_units = _zombie_units.filter(func(z): return is_instance_valid(z) and not z.is_dead)
	_vehicles = _vehicles.filter(func(v): return is_instance_valid(v))


# --- Automated Complete End-to-End Verification & Final 3D Visual Captures ---

func _handle_cmdline_modes() -> void:
	var args := OS.get_cmdline_user_args()
	if "--verify-all" in args:
		var report := AssetCatalog.verify_all_registered_assets()
		_on_starting_commander_chosen("forger")
		hud.hide_picker()
		GameState.add_resources(2500, 2500, 2500)
		assert(GameState.try_upgrade_hq()) # T2
		assert(GameState.try_upgrade_hq()) # T3 Unlimited Commanders!
		assert(GameState.get_commander_limit() == -1)

		# Verify M3: Auto-connecting Tier 2 Concrete Annex + Livestock Farms + Damaged Wall Swap
		var c1 := fort_manager.place_structure("wall_concrete", Vector2i(5, -2), 0.0)
		var c2 := fort_manager.place_structure("wall_concrete", Vector2i(6, -2), 0.0)
		var c3 := fort_manager.place_structure("wall_concrete", Vector2i(6, -1), 0.0)
		assert(c1 != null and c2 != null and c3 != null)
		c1.take_damage(500) # Triggers barricade_wall_damaged.glb!
		assert(c1.is_damaged_visual())
		fort_manager.repair_building(c1, 500)
		assert(not c1.is_damaged_visual())

		var ranch := fort_manager.place_structure("farm_cattle", Vector2i(-7, -2), 0.0)
		var pig := fort_manager.place_structure("farm_pig", Vector2i(-7, 1), 0.0)
		assert(ranch != null and pig != null)

		# Verify game-ai skill: SpatialHash O(1) boid separation on overlapping units
		_spatial_hash.rebuild(_player_units, _zombie_units)
		var sep_test := _spatial_hash.compute_separation(_player_units[0], 5.0)
		assert(sep_test.length_squared() > 0.0)

		# Verify game-feel skill: trauma shake + hit-stop clean restore
		rts_camera.add_trauma(0.6)
		rts_camera.trigger_hit_stop(0.05, 0.1)
		rts_camera._restore_hitstop()
		assert(is_equal_approx(Engine.time_scale, 1.0))

		# Verify M2: 5-Seat Army Jeep boarding
		var jeep := _vehicles[0]
		var boarded := 0
		for u in _player_units:
			if not u.is_commander and boarded < 5:
				if jeep.board_unit(u):
					boarded += 1
		assert(jeep.passengers.size() == 5)

		# Verify M4: Night Horde + Zombie Overlord Boss spawn
		zombie_director.spawn_night_horde_wave(3, true, PI * 0.5)
		assert(GameState.active_boss != null)

		# Verify save-systems skill: Atomic Save -> Second Save (.bak created) -> Corrupt Primary -> Fallback to .bak!
		var test_path := "user://verify_atomic_save.json"
		assert(save_game(test_path, true))
		var saved_count := fort_manager.buildings.size()
		assert(save_game(test_path, true)) # First save is now safely rotated into .bak!
		var corrupt := FileAccess.open(test_path, FileAccess.WRITE)
		corrupt.store_string("{\"version\": 1, \"corrupt")
		corrupt.close()
		assert(load_game(test_path)) # Must recover seamlessly from .bak!
		assert(fort_manager.buildings.size() == saved_count)
		for p in [test_path, test_path + ".bak", test_path + ".tmp"]:
			var ap := ProjectSettings.globalize_path(p)
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(ap)

		assert(day_night.sun_light.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "Cascaded 4-split shadows required")
		assert(day_night._env.ssao_enabled == true, "SSAO must be enabled")
		assert(cloud_system != null and cloud_system._cloud_mm != null, "CloudSystem MultiMesh must be initialized")
		assert(rts_camera.dof_enabled == true, "Depth of Field must default ON")

		print("VERIFY_ALL_OK MODELS=%d UI=%d BUILDINGS=%d COMMANDERS=%s OVERLORD=true ATOMIC_BAK_RECOVERY=true SPATIAL_HASH=true CSM=4SPLITS SSAO=true CLOUDS=true DOF=true" % [
			report["model_count"], report["texture_count"],
			fort_manager.buildings.size(), GameState.get_commander_limit_label()
		])
		get_tree().quit(0)
	elif "--capture-final" in args:
		_run_final_visual_captures()


func _run_final_visual_captures() -> void:
	var out_dir := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/4a9fed33-0858-4459-84cb-cd77a0089b1d/scratch"
	DirAccess.make_dir_recursive_absolute(out_dir)

	# 1. Expanded Tier 3 Empire Day Showcase: Flat-Shaded Faceted Terrain, Moving Cloud Shadows, Windy Trees, Cascaded Shadows, SSAO & DoF!
	_on_starting_commander_chosen("forger")
	hud.hide_picker()
	GameState.add_resources(3000, 3000, 3000)
	GameState.try_upgrade_hq() # T2
	GameState.try_upgrade_hq() # T3

	# Build a flush Tier 2 Concrete Annex on the East flank!
	for x in range(4, 8):
		fort_manager.place_structure("wall_concrete", Vector2i(x, -4), 0.0)
	for z in range(-3, 4):
		fort_manager.place_structure("wall_concrete", Vector2i(7, z), 0.0)
	fort_manager.place_structure("wall_concrete", Vector2i(4, 3), 0.0)
	fort_manager.place_structure("gate_concrete", Vector2i(5, 3), 180.0)
	fort_manager.place_structure("tower_spotlight", Vector2i(7, 3), 0.0)
	fort_manager.place_structure("barbed_wire", Vector2i(4, 4), 180.0)
	fort_manager.place_structure("barbed_wire", Vector2i(7, 4), 180.0)
	# Place Cattle Ranch, Pig Pen, Med Clinic & Apartment Shelter inside the East Concrete Annex!
	fort_manager.place_structure("farm_cattle", Vector2i(4, -2), 0.0, false, Vector3(21.0, 0.0, -7.0))
	fort_manager.place_structure("farm_pig", Vector2i(4, 0), 0.0, false, Vector3(21.0, 0.0, 1.5))
	fort_manager.place_structure("med_clinic", Vector2i(5, -2), 0.0, true, Vector3(21.0, 0.0, 8.2))
	fort_manager.place_structure("shelter", Vector2i(-2, -3), 0.0, true, Vector3(-7.6, 0.0, -5.5))

	var eng := _spawn_commander("engineer", Vector3(14.5, 0.0, 6.0))
	var van := _spawn_commander("vanguard_chainsword", Vector3(0.0, 0.0, 11.5))
	var shp := _spawn_commander("sharpshooter", Vector3(-3.5, 0.0, 11.2))
	_spawn_deployable(DeployableEntity.Kind.MOLTEN_ANVIL, _player_units[0], Vector3(0.0, 0.0, 4.5))
	_spawn_deployable(DeployableEntity.Kind.AUTO_TURRET, eng, Vector3(16.5, 0.0, 9.0))

	rts_camera.target_position = Vector3(6.0, 0.0, 2.0)
	rts_camera.global_position = Vector3(6.0, 0.0, 2.0)
	rts_camera.target_zoom = 44.0
	_set_selected_entities([van])
	for _i in range(10):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/visual_overhaul_day.png")

	# 1b. Low-angle scenic view showing moving 3D low-poly clouds, horizon DoF, windy forest trees & faceted hills!
	var prev_pitch_near := rts_camera.pitch_deg_near
	var prev_pitch_far := rts_camera.pitch_deg_far
	rts_camera.pitch_deg_near = -12.0
	rts_camera.pitch_deg_far = -13.0
	rts_camera.target_position = Vector3(20.0, 2.5, -6.0)
	rts_camera.global_position = Vector3(20.0, 2.5, -6.0)
	rts_camera.target_zoom = 32.0
	for _i in range(10):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/visual_overhaul_clouds_horizon.png")
	rts_camera.pitch_deg_near = prev_pitch_near
	rts_camera.pitch_deg_far = prev_pitch_far

	# 2. Dramatic Dark Night Siege with ZOMBIE OVERLORD COMMANDER, Breached Wall, Signal Flare, Watchtower Spotlights & Jeep Headlights!
	GameState.set_time_state(3, 22.5)
	day_night._apply_lighting_for_hour(22.5)
	_spawn_deployable(DeployableEntity.Kind.SIGNAL_FLARE, shp, Vector3(1.0, 0.0, 20.5))

	var boss := _spawn_zombie_from_config({
		"id": "cmd_zombie_overlord", "name": "Zombie Overlord", "role": "Undead Commander Boss",
		"model_id": "cmd_zombie_overlord", "portrait_id": "portrait_cmd_zombie_overlord",
		"team": UnitEntity.Team.ZOMBIE, "max_hp": 1850, "damage": 65, "siege_damage": 95,
		"move_speed": 3.1, "attack_range": 3.4, "is_boss": true, "assault_target_pos": Vector3(0, 0, -5.5),
	}, Vector3(0.5, 0.0, 22.0))
	GameState.active_boss = boss
	zombie_director.has_active_horde = true
	zombie_director.last_horde_origin = Vector3(0.5, 0.0, 22.0)

	for pair in [
		["zombie_bone_brute", Vector3(-4.5, 0.0, 21.0)],
		["zombie_stitched_hulk", Vector3(5.0, 0.0, 20.5)],
		["zombie_claw_mutant", Vector3(-2.5, 0.0, 19.0)],
		["zombie_spitter", Vector3(7.5, 0.0, 22.5)],
		["zombie_runner", Vector3(2.8, 0.0, 18.8)],
	]:
		_spawn_zombie_from_config({
			"id": pair[0], "name": "Night Horde", "model_id": pair[0],
			"team": UnitEntity.Team.ZOMBIE, "max_hp": 320, "damage": 26,
			"move_speed": 3.2, "attack_range": 2.4, "assault_target_pos": Vector3(0, 0, -5.5),
		}, pair[1])

	var breach_wall := fort_manager.get_nearest_building(Vector3(-6.0, 0.0, 14.0), 3.0)
	if breach_wall != null:
		breach_wall.take_damage(230)

	_vehicles[0].global_position = Vector3(4.5, 0.0, 8.8)
	_vehicles[0].rotation_degrees.y = 195.0

	rts_camera.target_position = Vector3(1.0, 0.0, 12.5)
	rts_camera.global_position = Vector3(1.0, 0.0, 12.5)
	rts_camera.target_zoom = 38.0
	for _i in range(10):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/visual_overhaul_night.png")

	print("FINAL_VISUAL_CAPTURES_SAVED_OK")
	get_tree().quit(0)
