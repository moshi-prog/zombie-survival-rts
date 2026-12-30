extends Node3D
## Main 3D Open-World RTS Controller (Milestone 1).
## Wires InfiniteWorldManager (frustum-culled 64m chunks), DayNightController,
## RTSCamera, BaseFortShowcase, Commander + starter troops, ambient zombies, and GameHUD.

var rts_camera: RTSCamera
var world_manager: InfiniteWorldManager
var day_night: DayNightController
var starter_fort: BaseFortShowcase
var hud: GameHUD

var _units_root: Node3D
var _player_units: Array[UnitEntity] = []
var _zombie_units: Array[UnitEntity] = []
var _selected_units: Array[UnitEntity] = []

# RTS Drag-Box Selection
var _dragging_select: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _move_marker: MeshInstance3D = null
var _move_marker_timer: float = 0.0
var _debug_accum: float = 0.0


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

	# 5. Units Root & Starter Squad + Ambient Roaming Zombies
	_units_root = Node3D.new()
	_units_root.name = "Units"
	add_child(_units_root)
	_spawn_starter_troops()
	_spawn_ambient_roaming_zombies()
	_create_move_marker()

	# 6. Connect Night-Light Factor across World, Fort & Units
	day_night.night_factor_changed.connect(_on_night_factor_changed)
	_on_night_factor_changed(day_night.get_night_factor())

	# 7. Minimap-Free HUD & Starting Commander Picker
	hud = GameHUD.new()
	hud.name = "GameHUD"
	add_child(hud)
	hud.commander_chosen.connect(_on_commander_chosen)
	hud.toggle_gate_requested.connect(_on_toggle_gate)
	hud.toggle_day_night_requested.connect(_on_toggle_day_night)
	hud.center_hq_requested.connect(func(): rts_camera.focus_world_point(Vector3.ZERO))
	hud.stop_units_requested.connect(_on_stop_selected)

	# Support automated headless verification/screenshot flags via OS cmdline
	_handle_cmdline_modes()


func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_debug"):
		hud.toggle_debug_overlay()
	if Input.is_action_just_pressed("toggle_gate"):
		_on_toggle_gate()
	if Input.is_action_just_pressed("toggle_time_skip"):
		_on_toggle_day_night()
	if Input.is_key_pressed(KEY_X):
		_on_stop_selected()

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
		var fps := Engine.get_frames_per_second()
		var cp := rts_camera.global_position
		var cc := world_manager.current_camera_chunk
		var txt := (
			"INFINITE OPEN WORLD (Frustum Culling Active)\n" +
			"FPS: %d  |  Cam Pos: (%.0f, %.0f)  |  Chunk: (%d, %d)\n" +
			"Chunks Loaded: %d  |  Visible: %d  |  Culled Behind Cam: %d\n" +
			"Units Active: %d Player, %d Zombies  |  Seed: %d"
		) % [
			fps, cp.x, cp.z, cc.x, cc.y,
			world_manager.loaded_chunk_count,
			world_manager.visible_chunk_count,
			world_manager.culled_chunk_count,
			_player_units.size(), _zombie_units.size(),
			GameState.world_seed
		]
		hud.update_debug_stats(txt)


func _unhandled_input(event: InputEvent) -> void:
	if hud != null and hud.is_picker_open():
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
					_select_single_at(mb.position)
				else:
					var rect := Rect2(_drag_start, mb.position - _drag_start).abs()
					_select_in_rect(rect)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			_issue_move_order(mb.position)

	elif event is InputEventMouseMotion and _dragging_select:
		var mm := event as InputEventMouseMotion
		if _drag_start.distance_to(mm.position) >= 8.0:
			var rect := Rect2(_drag_start, mm.position - _drag_start).abs()
			hud.set_marquee(true, rect)


func _on_commander_chosen(commander_id: String) -> void:
	var def := GameState.get_commander_def(commander_id)
	GameState.starting_commander_id = commander_id
	GameState.recruited_commanders = 1
	GameState.resources_changed.emit()

	var cmd := UnitEntity.new()
	cmd.position = Vector3(0.0, 0.0, 2.2)
	_units_root.add_child(cmd)
	var cfg := def.duplicate()
	cfg["team"] = UnitEntity.Team.PLAYER
	cfg["is_commander"] = true
	cmd.setup(cfg)
	cmd.set_night_light_factor(day_night.get_night_factor())
	_player_units.push_front(cmd)

	_set_selected_units([cmd])
	rts_camera.focus_world_point(Vector3(0.0, 0.0, 2.0))


func _spawn_starter_troops() -> void:
	var starter_specs: Array[Dictionary] = [
		{
			"id": "worker", "name": "Scavenger Worker", "role": "Harvester & Builder",
			"model_id": "char_scavenger_worker", "portrait_id": "portrait_worker",
			"max_hp": 110, "damage": 8, "move_speed": 5.4, "attack_range": 1.8,
			"pos": Vector3(-3.2, 0.0, 3.8)
		},
		{
			"id": "worker", "name": "Scavenger Worker", "role": "Harvester & Builder",
			"model_id": "char_scavenger_worker", "portrait_id": "portrait_worker",
			"max_hp": 110, "damage": 8, "move_speed": 5.4, "attack_range": 1.8,
			"pos": Vector3(-1.8, 0.0, 5.2)
		},
		{
			"id": "wall_guard", "name": "Wall Guard", "role": "Rifle Defender",
			"model_id": "char_wall_guard", "portrait_id": "portrait_ranged",
			"max_hp": 165, "damage": 18, "move_speed": 5.6, "attack_range": 10.5,
			"pos": Vector3(-2.6, 0.0, 8.2)
		},
		{
			"id": "melee_machete", "name": "Machete Brawler", "role": "Frontline Melee",
			"model_id": "char_melee_machete", "portrait_id": "portrait_char_melee_machete",
			"max_hp": 195, "damage": 24, "move_speed": 6.0, "attack_range": 2.2,
			"pos": Vector3(2.4, 0.0, 8.2)
		},
		{
			"id": "field_medic", "name": "Field Medic", "role": "Squad Healer",
			"model_id": "char_field_medic", "portrait_id": "portrait_char_field_medic",
			"max_hp": 140, "damage": 10, "move_speed": 5.8, "attack_range": 7.5,
			"pos": Vector3(2.8, 0.0, 4.2)
		},
	]
	for spec in starter_specs:
		var u := UnitEntity.new()
		u.position = spec["pos"]
		_units_root.add_child(u)
		spec["team"] = UnitEntity.Team.PLAYER
		u.setup(spec)
		_player_units.append(u)


func _spawn_ambient_roaming_zombies() -> void:
	# Roaming daytime danger pockets outside the southern & eastern perimeter
	var packs: Array[Dictionary] = [
		{"id": "zombie_shambler", "name": "Shambler", "model_id": "zombie_shambler", "pos": Vector3(-5.0, 0.0, 29.0), "spd": 2.4},
		{"id": "zombie_shambler", "name": "Shambler", "model_id": "zombie_shambler", "pos": Vector3(2.0, 0.0, 32.0), "spd": 2.3},
		{"id": "zombie_runner", "name": "Runner", "model_id": "zombie_runner", "pos": Vector3(8.0, 0.0, 28.0), "spd": 4.4},
		{"id": "zombie_spitter", "name": "Acid Spitter", "model_id": "zombie_spitter", "pos": Vector3(-11.0, 0.0, 33.0), "spd": 2.8},
		{"id": "zombie_claw_mutant", "name": "Claw Mutant", "model_id": "zombie_claw_mutant", "pos": Vector3(31.0, 0.0, 8.0), "spd": 3.5},
		{"id": "zombie_stitched_hulk", "name": "Stitched Hulk", "model_id": "zombie_stitched_hulk", "pos": Vector3(35.0, 0.0, 14.0), "spd": 2.5},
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
			"move_speed": p["spd"],
			"is_wandering": true,
		})
		_zombie_units.append(z)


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


func _select_single_at(screen_pos: Vector2) -> void:
	var hit := rts_camera.screen_to_ground(screen_pos, 0.0)
	if not hit["hit"]:
		return
	var click_pos: Vector3 = hit["point"]
	var best: UnitEntity = null
	var best_dist := 2.4
	for u in _player_units:
		var d := Vector2(u.global_position.x - click_pos.x, u.global_position.z - click_pos.z).length()
		if d < best_dist:
			best_dist = d
			best = u
	if best != null:
		_set_selected_units([best])
	else:
		_set_selected_units([])


func _select_in_rect(rect: Rect2) -> void:
	var cam := rts_camera.get_camera()
	var picked: Array[UnitEntity] = []
	for u in _player_units:
		var p3 := u.global_position + Vector3(0.0, 1.0, 0.0)
		if not cam.is_position_behind(p3):
			var p2 := cam.unproject_position(p3)
			if rect.has_point(p2):
				picked.append(u)
	_set_selected_units(picked)


func _set_selected_units(units: Array[UnitEntity]) -> void:
	for u in _selected_units:
		if is_instance_valid(u):
			u.set_selected(false)
	_selected_units = units
	for u in _selected_units:
		u.set_selected(true)
	GameState.set_selection(_selected_units)


func _issue_move_order(screen_pos: Vector2) -> void:
	if _selected_units.is_empty():
		return
	var hit := rts_camera.screen_to_ground(screen_pos, 0.0)
	if not hit["hit"]:
		return
	var dest: Vector3 = hit["point"]
	var cols := ceili(sqrt(float(_selected_units.size())))
	var spacing := 2.1
	for i in range(_selected_units.size()):
		var row := i / cols
		var col := i % cols
		var offset := Vector3(
			(float(col) - float(cols - 1) * 0.5) * spacing,
			0.0,
			float(row) * spacing
		)
		_selected_units[i].command_move_to(dest + offset)

	if _move_marker != null:
		_move_marker.position = Vector3(dest.x, 0.08, dest.z)
		_move_marker.scale = Vector3(1.0, 0.3, 1.0)
		_move_marker.visible = true
		_move_marker_timer = 0.65


func _on_toggle_gate() -> void:
	var is_open := starter_fort.toggle_gate()
	hud.set_gate_state(is_open)


func _on_toggle_day_night() -> void:
	day_night.toggle_day_night_preview()


func _on_stop_selected() -> void:
	for u in _selected_units:
		if is_instance_valid(u):
			u.command_stop()


func _on_night_factor_changed(factor: float) -> void:
	world_manager.set_night_light_factor(factor)
	starter_fort.set_night_light_factor(factor)
	for u in _player_units:
		u.set_night_light_factor(factor)


func _handle_cmdline_modes() -> void:
	var args := OS.get_cmdline_user_args()
	if "--verify-headless" in args:
		var report := AssetCatalog.verify_all_registered_assets()
		print("VERIFY_MODELS=%d VERIFY_UI=%d MISSING_MODELS=%d MISSING_UI=%d" % [
			report["model_count"], report["texture_count"],
			report["missing_models"].size(), report["missing_textures"].size()
		])
		print("VERIFY_CHUNKS_LOADED=%d VISIBLE=%d CULLED=%d" % [
			world_manager.loaded_chunk_count,
			world_manager.visible_chunk_count,
			world_manager.culled_chunk_count
		])
		# Also instantiate and test-load a Commander to verify 7-node rig + animator
		_on_commander_chosen("forger")
		hud.hide_picker()
		print("VERIFY_COMMANDER_SPAWNED=%s PLAYER_UNITS=%d ZOMBIES=%d" % [
			GameState.starting_commander_id, _player_units.size(), _zombie_units.size()
		])
		if report["missing_models"].size() > 0 or report["missing_textures"].size() > 0:
			push_error("Missing assets detected: " + str(report))
			get_tree().quit(1)
			return
		get_tree().quit(0)
	elif "--capture-preview" in args:
		_run_visual_capture_sequence()


func _run_visual_capture_sequence() -> void:
	# Wait a few frames for GL rendering, capture Picker, Day Fort, and Night Fort!
	var out_dir := "/home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/4a9fed33-0858-4459-84cb-cd77a0089b1d/scratch"
	DirAccess.make_dir_recursive_absolute(out_dir)

	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/m1_commander_picker.png")

	# Pick Forger, open South Gate, capture Day view
	_on_commander_chosen("forger")
	hud.hide_picker()
	starter_fort.toggle_gate()
	hud.set_gate_state(true)
	rts_camera.target_position = Vector3(0.0, 0.0, 5.0)
	rts_camera.global_position = Vector3(0.0, 0.0, 5.0)
	rts_camera.target_zoom = 38.0
	for _i in range(8):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/m1_open_world_day.png")

	# Switch to Night view and capture moody dark night with burn barrels & watchtower spotlights!
	GameState.set_time_state(1, 22.5)
	day_night._apply_lighting_for_hour(22.5)
	for _i in range(8):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out_dir + "/m1_open_world_night.png")

	print("VISUAL_CAPTURES_SAVED_OK")
	get_tree().quit(0)
