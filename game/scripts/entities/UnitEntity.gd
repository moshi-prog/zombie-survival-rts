extends Node3D
class_name UnitEntity
## Articulated 3D RTS unit (Commander, Human Troop, or Zombie) with:
## - 7-node voxel_unit_animator.gd animation + VisibleOnScreenNotifier3D off-screen sleep
## - Auto-combat, splash AoE, Field Medic healing, and Zombie wall/building siege AI
## - Scavenger Worker Wood/Scrap harvesting + haul-to-HQ loop & building/wall repair
## - Commander XP/Leveling, buffs, trap slowdowns, ability cooldowns, and Jeep boarding

signal died(unit: UnitEntity, killer: UnitEntity)
signal leveled_up(unit: UnitEntity, new_level: int)

enum Team { PLAYER, ZOMBIE }

var display_name: String = "Unit"
var role_label: String = "Troop"
var unit_id: String = ""
var portrait_id: String = "portrait_worker"
var team: Team = Team.PLAYER
var is_commander: bool = false
var is_boss: bool = false
var abilities: Array = []
var ability_specs: Array = []
var ability_cooldowns: Array[float] = [0.0, 0.0, 0.0]

var max_hp: int = 120
var hp: int = 120
var damage: int = 14
var siege_damage: int = 16
var move_speed: float = 5.6
var attack_range: float = 2.5
var attack_cd: float = 1.0
var splash_radius: float = 0.0
var is_flame: bool = false
var is_healer: bool = false
var heal_amount: int = 0
var heal_range: float = 8.0
var xp_reward: int = 30

var level: int = 1
var xp: int = 0
var xp_to_next: int = 100
var is_dead: bool = false

# Buffs & Trap Slowdowns
var _buff_timer: float = 0.0
var _dmg_mult: float = 1.0
var _spd_mult: float = 1.0
var _armor_mult: float = 1.0
var _slow_timer: float = 0.0
var _slow_mult: float = 1.0

# Orders & state
var is_selected: bool = false
var has_move_target: bool = false
var move_target: Vector3 = Vector3.ZERO
var attack_target: UnitEntity = null
var siege_building_target: BuildingEntity = null
var has_assault_pos: bool = false
var assault_target_pos: Vector3 = Vector3.ZERO
var pending_board_vehicle: VehicleEntity = null
var is_seated: bool = false
var seated_in_vehicle: VehicleEntity = null
var patrol_anchor: Vector3 = Vector3.ZERO
var is_wandering: bool = false

# Scavenger Worker Harvesting & Repair State
var gather_target: ResourceNode = null
var repair_target: BuildingEntity = null
var carrying_kind: int = -1 # 0=Wood, 1=Scrap
var carrying_amount: int = 0
var _work_timer: float = 0.0

var _combat_timer: float = 0.0
var _model_root: Node3D = null
var _selection_ring: MeshInstance3D = null
var _notifier: VisibleOnScreenNotifier3D = null
var _lantern_light: OmniLight3D = null
var _wander_timer: float = 0.0
var _on_screen: bool = true

var _vfx_root: Node3D = null
var _get_allies_cb: Callable
var _get_enemies_cb: Callable
var _fort_manager: FortGridManager = null
var _world_manager: InfiniteWorldManager = null
var _spatial_hash: SpatialHash = null
var _recoil_tween: Tween = null

static var _ring_mesh: TorusMesh = null
static var _ring_mat_player: StandardMaterial3D = null
static var _ring_mat_cmd: StandardMaterial3D = null
static var _ring_mat_boss: StandardMaterial3D = null


static func clear_static_caches() -> void:
	_ring_mesh = null
	_ring_mat_player = null
	_ring_mat_cmd = null
	_ring_mat_boss = null


static func _ensure_ring_resources() -> void:
	if _ring_mesh == null:
		_ring_mesh = TorusMesh.new()
		_ring_mesh.inner_radius = 0.72
		_ring_mesh.outer_radius = 0.92
		_ring_mesh.rings = 16
		_ring_mesh.ring_segments = 8
	if _ring_mat_player == null:
		_ring_mat_player = StandardMaterial3D.new()
		_ring_mat_player.albedo_color = Color(0.24, 0.68, 1.0)
		_ring_mat_player.emission_enabled = true
		_ring_mat_player.emission = Color(0.24, 0.68, 1.0)
		_ring_mat_player.emission_energy_multiplier = 1.6
		_ring_mat_player.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _ring_mat_cmd == null:
		_ring_mat_cmd = StandardMaterial3D.new()
		_ring_mat_cmd.albedo_color = Color(1.0, 0.82, 0.24)
		_ring_mat_cmd.emission_enabled = true
		_ring_mat_cmd.emission = Color(1.0, 0.78, 0.20)
		_ring_mat_cmd.emission_energy_multiplier = 1.8
		_ring_mat_cmd.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _ring_mat_boss == null:
		_ring_mat_boss = StandardMaterial3D.new()
		_ring_mat_boss.albedo_color = Color(1.0, 0.22, 0.22)
		_ring_mat_boss.emission_enabled = true
		_ring_mat_boss.emission = Color(1.0, 0.22, 0.22)
		_ring_mat_boss.emission_energy_multiplier = 2.2
		_ring_mat_boss.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func setup(config: Dictionary) -> void:
	_ensure_ring_resources()
	unit_id = config.get("id", "worker")
	display_name = config.get("name", "Survivor")
	role_label = config.get("role", "Troop")
	portrait_id = config.get("portrait_id", "portrait_worker")
	team = config.get("team", Team.PLAYER)
	is_commander = config.get("is_commander", false)
	is_boss = config.get("is_boss", false)
	abilities = config.get("abilities", [])
	ability_specs = config.get("ability_specs", [])
	ability_cooldowns = [0.0, 0.0, 0.0]

	max_hp = config.get("max_hp", 120)
	hp = max_hp
	damage = config.get("damage", 14)
	siege_damage = config.get("siege_damage", damage)
	move_speed = config.get("move_speed", 5.6)
	attack_range = config.get("attack_range", 2.5)
	attack_cd = config.get("attack_cd", 1.0)
	splash_radius = config.get("splash_radius", 0.0)
	is_flame = config.get("is_flame", false)
	is_healer = config.get("healer", false)
	heal_amount = config.get("heal_amount", 18)
	heal_range = config.get("heal_range", 8.5)
	xp_reward = config.get("xp_reward", 35)
	is_wandering = config.get("is_wandering", false)
	if config.has("assault_target_pos"):
		has_assault_pos = true
		assault_target_pos = config["assault_target_pos"]
	name = "%s_%s" % [unit_id, str(get_instance_id()).right(4)]

	var model_id: String = config.get("model_id", "char_scavenger_worker")
	_model_root = AssetCatalog.instantiate_model(model_id, 138.0, true)
	if _model_root != null:
		AssetCatalog.attach_unit_animator(_model_root, team == Team.ZOMBIE, 7.5 if team == Team.PLAYER else 5.5)
		add_child(_model_root)

	_selection_ring = MeshInstance3D.new()
	_selection_ring.mesh = _ring_mesh
	if is_boss:
		_selection_ring.material_override = _ring_mat_boss
		_selection_ring.scale = Vector3(1.65, 0.35, 1.65)
		_selection_ring.visible = true # Boss always has ominous crimson ring!
	elif is_commander:
		_selection_ring.material_override = _ring_mat_cmd
		_selection_ring.scale = Vector3(1.22, 0.35, 1.22)
		_selection_ring.visible = false
	else:
		_selection_ring.material_override = _ring_mat_player
		_selection_ring.scale = Vector3(0.95, 0.35, 0.95)
		_selection_ring.visible = false
	_selection_ring.position = Vector3(0.0, 0.06, 0.0)
	_selection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_selection_ring)

	if is_commander or is_boss:
		_lantern_light = OmniLight3D.new()
		_lantern_light.position = Vector3(0.0, 2.3, 0.0)
		_lantern_light.light_color = Color(1.0, 0.25, 0.25) if is_boss else Color(1.0, 0.85, 0.58)
		_lantern_light.light_energy = 2.8 if is_boss else 0.0
		_lantern_light.omni_range = 14.0 if is_boss else 12.5
		_lantern_light.omni_attenuation = 1.4
		_lantern_light.shadow_enabled = false
		add_child(_lantern_light)

	_notifier = VisibleOnScreenNotifier3D.new()
	_notifier.aabb = AABB(Vector3(-1.4, 0.0, -1.4), Vector3(2.8, 3.2, 2.8))
	_notifier.screen_entered.connect(_on_screen_entered)
	_notifier.screen_exited.connect(_on_screen_exited)
	add_child(_notifier)

	patrol_anchor = global_position


func bind_combat_context(vfx_root: Node3D, get_allies: Callable, get_enemies: Callable, fort_mgr: FortGridManager = null, world_mgr: InfiniteWorldManager = null, spatial_hash: SpatialHash = null) -> void:
	_vfx_root = vfx_root
	_get_allies_cb = get_allies
	_get_enemies_cb = get_enemies
	_fort_manager = fort_mgr
	_world_manager = world_mgr
	_spatial_hash = spatial_hash


func set_selected(sel: bool) -> void:
	is_selected = sel
	if _selection_ring != null and not is_boss:
		_selection_ring.visible = sel and not is_seated


func set_night_light_factor(factor: float) -> void:
	if _lantern_light != null and not is_boss:
		_lantern_light.light_energy = factor * 2.4
		_lantern_light.visible = factor > 0.05


func command_move_to(target: Vector3) -> void:
	if is_seated:
		return
	pending_board_vehicle = null
	attack_target = null
	gather_target = null
	repair_target = null
	move_target = Vector3(target.x, 0.0, target.z)
	has_move_target = true


func command_attack_target(target: UnitEntity) -> void:
	if is_seated or target == null or target.is_dead:
		return
	pending_board_vehicle = null
	gather_target = null
	repair_target = null
	has_move_target = false
	attack_target = target


func command_gather_resource(res_node: ResourceNode) -> void:
	if is_seated or res_node == null or res_node.is_depleted:
		return
	pending_board_vehicle = null
	attack_target = null
	repair_target = null
	has_move_target = false
	gather_target = res_node


func command_repair_building(b: BuildingEntity) -> void:
	if is_seated or b == null or b.is_destroyed:
		return
	pending_board_vehicle = null
	attack_target = null
	gather_target = null
	has_move_target = false
	repair_target = b


func command_board_vehicle(vehicle: VehicleEntity) -> void:
	if is_seated or vehicle == null:
		return
	attack_target = null
	gather_target = null
	repair_target = null
	pending_board_vehicle = vehicle
	has_move_target = false


func command_stop() -> void:
	has_move_target = false
	attack_target = null
	pending_board_vehicle = null
	gather_target = null
	repair_target = null
	_set_anim_state(0)


func enter_vehicle(vehicle: VehicleEntity, seat_node: Node3D) -> void:
	is_seated = true
	seated_in_vehicle = vehicle
	pending_board_vehicle = null
	has_move_target = false
	attack_target = null
	gather_target = null
	repair_target = null
	set_selected(false)
	_set_anim_state(0)
	var old_parent := get_parent()
	if old_parent != null:
		old_parent.remove_child(self)
	seat_node.add_child(self)
	position = Vector3(0.0, -0.22, 0.0)
	rotation = Vector3.ZERO
	scale = Vector3.ONE * 0.86


func exit_vehicle(world_parent: Node3D, drop_pos: Vector3) -> void:
	is_seated = false
	seated_in_vehicle = null
	var old_parent := get_parent()
	if old_parent != null:
		old_parent.remove_child(self)
	world_parent.add_child(self)
	global_position = Vector3(drop_pos.x, 0.0, drop_pos.z)
	rotation = Vector3.ZERO
	scale = Vector3.ONE


func is_ability_ready(idx: int) -> bool:
	return idx >= 0 and idx < ability_cooldowns.size() and ability_cooldowns[idx] <= 0.0


func start_ability_cooldown(idx: int) -> void:
	if idx >= 0 and idx < ability_specs.size():
		ability_cooldowns[idx] = float(ability_specs[idx].get("cd", 10.0))


func apply_buff(duration: float, dmg_mult: float, spd_mult: float, armor_mult: float = 1.0) -> void:
	_buff_timer = maxf(_buff_timer, duration)
	_dmg_mult = maxf(_dmg_mult, dmg_mult)
	_spd_mult = maxf(_spd_mult, spd_mult)
	_armor_mult = minf(_armor_mult, armor_mult)


func apply_slow(duration: float, mult: float) -> void:
	_slow_timer = maxf(_slow_timer, duration)
	_slow_mult = minf(_slow_mult, mult)


func heal(amount: int) -> void:
	if is_dead:
		return
	hp = mini(max_hp, hp + amount)


func take_damage(raw_amount: int, attacker: UnitEntity = null) -> void:
	if is_dead:
		return
	var actual := maxi(1, int(round(float(raw_amount) * _armor_mult)))
	hp -= actual
	_pop_hit_recoil()
	if _vfx_root != null and (actual >= 30 or is_boss or is_commander):
		var pop_col := Color(1.0, 0.36, 0.30) if team == Team.PLAYER else Color(1.0, 0.90, 0.38)
		VFXHelper.spawn_floating_text(_vfx_root, global_position, "-%d" % actual, pop_col, 38 if actual >= 60 else 30)
	if team == Team.ZOMBIE and attack_target == null and attacker != null and is_instance_valid(attacker) and not attacker.is_dead:
		attack_target = attacker
	if hp <= 0:
		hp = 0
		is_dead = true
		set_selected(false)
		died.emit(self, attacker)
		if _vfx_root != null:
			VFXHelper.spawn_ring_burst(_vfx_root, global_position, 3.6 if is_boss else 2.2, Color(0.85, 0.22, 0.22, 0.8), 0.4)
		queue_free()


func _pop_hit_recoil() -> void:
	if _model_root == null or not is_instance_valid(_model_root) or not _on_screen:
		return
	if _recoil_tween != null and _recoil_tween.is_valid():
		_recoil_tween.kill()
	_model_root.scale = Vector3(1.16, 0.84, 1.16)
	_recoil_tween = _model_root.create_tween()
	_recoil_tween.set_ignore_time_scale(true)
	_recoil_tween.tween_property(_model_root, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func gain_xp(amount: int) -> void:
	if not is_commander or is_dead:
		return
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = int(round(float(xp_to_next) * 1.45))
		max_hp += 65
		hp = max_hp
		damage += 8
		leveled_up.emit(self, level)
		AudioSFX.play("level_up")
		if _vfx_root != null:
			VFXHelper.spawn_ring_burst(_vfx_root, global_position, 5.2, Color(1.0, 0.86, 0.25, 0.95), 0.65)
			VFXHelper.spawn_floating_text(_vfx_root, global_position, "LEVEL %d!" % level, Color(1.0, 0.90, 0.30), 42)
		GameState.notify("%s reached Level %d! (+65 HP, +8 DMG)" % [display_name, level], Color(1.0, 0.88, 0.35))


func get_effective_damage() -> int:
	return int(round(float(damage) * _dmg_mult))


func get_effective_speed() -> float:
	return move_speed * _spd_mult * _slow_mult


func _on_screen_entered() -> void:
	_on_screen = true
	if _model_root != null:
		_model_root.set_process(true)


func _on_screen_exited() -> void:
	_on_screen = false
	if _model_root != null:
		_model_root.set_process(false)


func _process(delta: float) -> void:
	if is_dead:
		return

	for i in range(ability_cooldowns.size()):
		if ability_cooldowns[i] > 0.0:
			ability_cooldowns[i] = maxf(0.0, ability_cooldowns[i] - delta)
	if _buff_timer > 0.0:
		_buff_timer -= delta
		if _buff_timer <= 0.0:
			_dmg_mult = 1.0
			_spd_mult = 1.0
			_armor_mult = 1.0
	if _slow_timer > 0.0:
		_slow_timer -= delta
		if _slow_timer <= 0.0:
			_slow_mult = 1.0

	if is_seated:
		return

	_combat_timer = maxf(0.0, _combat_timer - delta)
	_work_timer = maxf(0.0, _work_timer - delta)

	# 1. Pending Vehicle Boarding
	if pending_board_vehicle != null:
		if not is_instance_valid(pending_board_vehicle) or not pending_board_vehicle.has_free_seat():
			pending_board_vehicle = null
		else:
			if global_position.distance_to(pending_board_vehicle.global_position) <= 3.6:
				if pending_board_vehicle.board_unit(self):
					AudioSFX.play("ui_click")
					GameState.notify("%s boarded Army Jeep (%d/5)" % [display_name, pending_board_vehicle.passengers.size()], Color(0.45, 0.90, 1.0))
					return
				pending_board_vehicle = null
			else:
				_move_step_toward(pending_board_vehicle.global_position, delta)
				return

	# 2. Explicit Move Order
	if has_move_target:
		var dist := _move_step_toward(move_target, delta)
		if dist <= 0.45:
			has_move_target = false
			_set_anim_state(0)
		return

	# 3. Scavenger Worker Building/Wall Repair
	if repair_target != null:
		if not is_instance_valid(repair_target) or repair_target.is_destroyed or repair_target.hp >= repair_target.max_hp:
			repair_target = null
		else:
			if global_position.distance_to(repair_target.global_position) <= 4.2:
				_face_point(repair_target.global_position, delta)
				_set_anim_state(4)
				if _work_timer <= 0.0:
					_work_timer = 0.9
					if _fort_manager != null:
						_fort_manager.repair_building(repair_target, 45)
					else:
						repair_target.repair(45)
					AudioSFX.play("harvest", -4.0)
			else:
				_move_step_toward(repair_target.global_position, delta)
			return

	# 4. Scavenger Worker Wood/Scrap Harvesting & Haul-to-HQ Loop!
	if unit_id == "worker" and (gather_target != null or carrying_amount > 0):
		_tick_worker_harvest(delta)
		return

	# 5. Field Medic passive healing
	if is_healer and _combat_timer <= 0.0 and _get_allies_cb.is_valid():
		var wounded := _find_wounded_ally(heal_range)
		if wounded != null:
			_face_point(wounded.global_position, delta)
			wounded.heal(heal_amount)
			_combat_timer = 1.4
			_set_anim_state(4)
			AudioSFX.play("heal", -6.0, 250)
			if _vfx_root != null:
				VFXHelper.spawn_tracer(_vfx_root, global_position + Vector3(0, 1.3, 0), wounded.global_position + Vector3(0, 1.2, 0), Color(0.32, 1.0, 0.56), 0.07, 0.18)
			return

	# 6. Unit Combat Target Acquisition & Attack
	if attack_target != null and (not is_instance_valid(attack_target) or attack_target.is_dead or attack_target.is_seated):
		attack_target = null
	if attack_target == null and _get_enemies_cb.is_valid():
		var aggro_range := maxf(attack_range + 4.5, 11.5 if team == Team.PLAYER else 14.0)
		attack_target = _find_nearest_enemy(aggro_range)

	if attack_target != null:
		var d_enemy := global_position.distance_to(attack_target.global_position)
		if d_enemy <= attack_range:
			_face_point(attack_target.global_position, delta)
			_set_anim_state(4)
			if _combat_timer <= 0.0:
				_perform_attack(attack_target)
			return
		elif d_enemy <= 24.0:
			_move_step_toward(attack_target.global_position, delta)
			return
		else:
			attack_target = null

	# 7. Night Horde Zombie Siege AI (march toward HQ and chew through walls/buildings blocking them!)
	if team == Team.ZOMBIE and has_assault_pos and _fort_manager != null:
		var b_near := _fort_manager.get_nearest_building(global_position, 18.0)
		if b_near != null:
			var d_b := global_position.distance_to(b_near.global_position)
			var siege_rng := maxf(attack_range + 1.4, 3.6)
			if d_b <= siege_rng:
				_face_point(b_near.global_position, delta)
				_set_anim_state(4)
				if _combat_timer <= 0.0:
					_combat_timer = attack_cd
					b_near.take_damage(siege_damage)
					if is_boss and _vfx_root != null:
						VFXHelper.spawn_ring_burst(_vfx_root, b_near.global_position, 4.0, Color(1.0, 0.25, 0.25, 0.85), 0.35)
				return
			else:
				_move_step_toward(b_near.global_position, delta)
				return
		_move_step_toward(assault_target_pos, delta)
		return

	# 8. Ambient Zombie Wandering
	if is_wandering:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(2.8, 6.2)
			var angle := randf() * TAU
			var dist := randf_range(2.5, 9.5)
			move_target = patrol_anchor + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
			has_move_target = true
			return

	_set_anim_state(0)


func _tick_worker_harvest(delta: float) -> void:
	if carrying_amount > 0:
		var hq := _fort_manager.get_nearest_hq(global_position) if _fort_manager != null else null
		var drop_pos := hq.global_position if hq != null else Vector3(0.0, 0.0, -5.5)
		if global_position.distance_to(drop_pos) <= 5.2:
			if carrying_kind == int(ResourceNode.Kind.WOOD):
				GameState.add_resources(carrying_amount, 0, 0)
				if _vfx_root != null:
					VFXHelper.spawn_floating_text(_vfx_root, global_position, "+%d Wood" % carrying_amount, Color(0.88, 0.74, 0.45), 32)
			else:
				GameState.add_resources(0, carrying_amount, 0)
				if _vfx_root != null:
					VFXHelper.spawn_floating_text(_vfx_root, global_position, "+%d Scrap" % carrying_amount, Color(0.75, 0.86, 0.95), 32)
			carrying_amount = 0
			AudioSFX.play("ui_click", -5.0)
			if (gather_target == null or not is_instance_valid(gather_target) or gather_target.is_depleted) and _world_manager != null:
				gather_target = _world_manager.find_resource_near(global_position, 45.0, carrying_kind)
		else:
			_move_step_toward(drop_pos, delta)
		return

	if gather_target == null or not is_instance_valid(gather_target) or gather_target.is_depleted:
		if _world_manager != null and carrying_kind >= 0:
			gather_target = _world_manager.find_resource_near(global_position, 32.0, carrying_kind)
		else:
			gather_target = null
		if gather_target == null:
			_set_anim_state(0)
			return

	if global_position.distance_to(gather_target.global_position) <= 3.2:
		_face_point(gather_target.global_position, delta)
		_set_anim_state(4)
		if _work_timer <= 0.0:
			_work_timer = 1.6
			carrying_kind = int(gather_target.kind)
			carrying_amount = gather_target.harvest(20)
			AudioSFX.play("harvest", -4.0)
	else:
		_move_step_toward(gather_target.global_position, delta)


func _perform_attack(target: UnitEntity) -> void:
	_combat_timer = attack_cd / maxf(0.5, _spd_mult)
	var dmg := get_effective_damage()
	if _vfx_root != null and attack_range > 3.5:
		var col := Color(1.0, 0.88, 0.35)
		if team == Team.ZOMBIE:
			col = Color(0.45, 1.0, 0.22)
		elif is_flame:
			col = Color(1.0, 0.45, 0.12)
			AudioSFX.play("flame", -4.0, 140)
		elif unit_id == "sniper":
			col = Color(0.45, 0.95, 1.0)
			AudioSFX.play("sniper", -3.0, 140)
		else:
			AudioSFX.play("gunshot", -5.0, 100)
		VFXHelper.spawn_tracer(_vfx_root, global_position + Vector3(0, 1.35, 0), target.global_position + Vector3(0, 1.15, 0), col, 0.11 if is_flame else 0.07, 0.14)

	if splash_radius > 0.1 and _get_enemies_cb.is_valid():
		var enemies: Array = _get_enemies_cb.call()
		for e_any in enemies.duplicate():
			var e := e_any as UnitEntity
			if is_instance_valid(e) and not e.is_dead:
				if e.global_position.distance_to(target.global_position) <= splash_radius:
					e.take_damage(dmg, self)
		if _vfx_root != null:
			var rcol := Color(1.0, 0.25, 0.25, 0.85) if is_boss else Color(1.0, 0.48, 0.14, 0.85)
			VFXHelper.spawn_ring_burst(_vfx_root, target.global_position, splash_radius, rcol, 0.34)
		if not is_flame:
			AudioSFX.play("explosion", -5.0, 180)
	else:
		target.take_damage(dmg, self)


func _find_nearest_enemy(max_dist: float) -> UnitEntity:
	var enemies: Array = _get_enemies_cb.call()
	var best: UnitEntity = null
	var best_d := max_dist
	for e_any in enemies:
		var ue := e_any as UnitEntity
		if not is_instance_valid(ue) or ue.is_dead or ue.is_seated:
			continue
		var d := global_position.distance_to(ue.global_position)
		if d < best_d:
			best_d = d
			best = ue
	return best


func _find_wounded_ally(max_dist: float) -> UnitEntity:
	var allies: Array = _get_allies_cb.call()
	var best: UnitEntity = null
	var best_ratio := 0.99
	for a_any in allies:
		var ua := a_any as UnitEntity
		if not is_instance_valid(ua) or ua.is_dead or ua.is_seated or ua == self:
			continue
		if global_position.distance_to(ua.global_position) <= max_dist:
			var r := float(ua.hp) / float(maxi(1, ua.max_hp))
			if r < best_ratio:
				best_ratio = r
				best = ua
	return best


func _move_step_toward(dest: Vector3, delta: float) -> float:
	var to_target := dest - global_position
	to_target.y = 0.0
	var dist := to_target.length()
	if dist <= 0.1:
		return dist
	var dir := to_target / dist
	# Boid separation via O(1) SpatialHash (prevents squads & hordes stacking into one blob!)
	if _spatial_hash != null:
		var sep := _spatial_hash.compute_separation(self, 1.85 if is_boss else 1.40)
		if sep.length_squared() > 0.001:
			dir = (dir + sep * 0.85).normalized()
	var step := minf(dist, get_effective_speed() * delta)
	global_position += dir * step
	_face_point(dest, delta)
	if team == Team.ZOMBIE:
		_set_anim_state(2 if move_speed > 3.6 else 3)
	else:
		_set_anim_state(1)
	return dist


func _face_point(dest: Vector3, delta: float) -> void:
	var dir := dest - global_position
	dir.y = 0.0
	if dir.length_squared() > 0.001:
		var target_yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 12.0))


func _set_anim_state(anim_enum_val: int) -> void:
	if _model_root != null and _on_screen:
		_model_root.set("state", anim_enum_val)
