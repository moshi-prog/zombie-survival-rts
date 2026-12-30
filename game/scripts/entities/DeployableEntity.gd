extends Node3D
class_name DeployableEntity
## Commander tactical deployables:
## - AUTO_TURRET (Field Engineer): deploy_auto_turret.glb — tracks & fires at zombies
## - MEDIC_DRONE (Combat Medic): deploy_medic_drone.glb — hovers & heals nearby allies
## - MOLTEN_ANVIL (Forger): deploy_molten_anvil.glb — bright night light, damage aura & zombie scorch
## - SIGNAL_FLARE (Sharpshooter): bright aerial night flare revealing dark areas

enum Kind { AUTO_TURRET, MEDIC_DRONE, MOLTEN_ANVIL, SIGNAL_FLARE }

var kind: Kind = Kind.AUTO_TURRET
var owner_commander: UnitEntity = null
var lifetime: float = 45.0
var max_hp: int = 240
var hp: int = 240

var _model_root: Node3D = null
var _light: OmniLight3D = null
var _action_timer: float = 0.0
var _t: float = 0.0
var _base_y: float = 0.0
var _vfx_root: Node3D = null
var _get_allies_cb: Callable
var _get_zombies_cb: Callable


func setup(p_kind: Kind, p_owner: UnitEntity, vfx_root: Node3D, get_allies: Callable, get_zombies: Callable) -> void:
	kind = p_kind
	owner_commander = p_owner
	_vfx_root = vfx_root
	_get_allies_cb = get_allies
	_get_zombies_cb = get_zombies

	match kind:
		Kind.AUTO_TURRET:
			name = "AutoTurret"
			lifetime = 45.0
			_model_root = AssetCatalog.instantiate_model("deploy_auto_turret", 145.0, true)
			if _model_root != null:
				add_child(_model_root)
			_add_glow_light(Vector3(0.0, 1.8, 0.0), Color(0.35, 0.85, 1.0), 1.6, 10.0)
		Kind.MEDIC_DRONE:
			name = "MedicOrbDrone"
			lifetime = 45.0
			_base_y = 2.1
			_model_root = AssetCatalog.instantiate_model("deploy_medic_drone", 145.0, true)
			if _model_root != null:
				_model_root.position.y = _base_y
				add_child(_model_root)
			_add_glow_light(Vector3(0.0, 2.2, 0.0), Color(0.35, 1.0, 0.65), 2.2, 13.0)
		Kind.MOLTEN_ANVIL:
			name = "MoltenAnvil"
			lifetime = 45.0
			_model_root = AssetCatalog.instantiate_model("deploy_molten_anvil", 145.0, true)
			if _model_root != null:
				add_child(_model_root)
			# Forger's blazing Molten Anvil illuminates pitch-dark nights!
			_add_glow_light(Vector3(0.0, 1.9, 0.0), Color(1.0, 0.56, 0.16), 4.6, 22.0)
		Kind.SIGNAL_FLARE:
			name = "SignalFlare"
			lifetime = 25.0
			var orb := MeshInstance3D.new()
			var sph := SphereMesh.new()
			sph.radius = 0.35
			sph.height = 0.7
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(1.0, 0.92, 0.65)
			mat.emission_enabled = true
			mat.emission = Color(1.0, 0.42, 0.22)
			mat.emission_energy_multiplier = 4.5
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			orb.mesh = sph
			orb.material_override = mat
			orb.position = Vector3(0.0, 6.5, 0.0)
			add_child(orb)
			_model_root = orb
			# Huge night illumination radius!
			_add_glow_light(Vector3(0.0, 6.5, 0.0), Color(1.0, 0.62, 0.35), 7.5, 38.0)


func repair(amount: int) -> void:
	hp = mini(max_hp, hp + amount)


func _add_glow_light(pos: Vector3, col: Color, energy: float, rng: float) -> void:
	_light = OmniLight3D.new()
	_light.position = pos
	_light.light_color = col
	_light.light_energy = energy
	_light.omni_range = rng
	_light.omni_attenuation = 1.35
	_light.shadow_enabled = false
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	match kind:
		Kind.AUTO_TURRET:
			_tick_turret(delta)
		Kind.MEDIC_DRONE:
			_tick_medic_drone(delta)
		Kind.MOLTEN_ANVIL:
			_tick_molten_anvil(delta)
		Kind.SIGNAL_FLARE:
			if _model_root != null:
				_model_root.position.y = 6.5 + sin(_t * 2.5) * 0.35
			if _light != null:
				_light.light_energy = (7.2 + sin(_t * 14.0) * 0.6) * clampf(lifetime / 4.0, 0.0, 1.0)


func _tick_turret(delta: float) -> void:
	_action_timer -= delta
	var zombies: Array = _get_zombies_cb.call() if _get_zombies_cb.is_valid() else []
	var target: UnitEntity = null
	var best_dist := 15.0
	for z in zombies:
		if not is_instance_valid(z) or (z as UnitEntity).is_dead:
			continue
		var d := global_position.distance_to((z as UnitEntity).global_position)
		if d < best_dist:
			best_dist = d
			target = z
	if target != null:
		var dir := target.global_position - global_position
		dir.y = 0.0
		if dir.length_squared() > 0.01:
			rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), minf(1.0, delta * 9.0))
		if _action_timer <= 0.0:
			_action_timer = 0.55
			if _vfx_root != null:
				VFXHelper.spawn_tracer(_vfx_root, global_position + Vector3(0, 1.45, 0), target.global_position + Vector3(0, 1.1, 0), Color(0.45, 0.92, 1.0), 0.09, 0.12)
			target.take_damage(26, owner_commander)


func _tick_medic_drone(delta: float) -> void:
	if _model_root != null:
		_model_root.position.y = _base_y + sin(_t * 3.5) * 0.25
		_model_root.rotation.y += delta * 1.4
	if is_instance_valid(owner_commander) and not owner_commander.is_dead and not owner_commander.is_seated:
		var desired := owner_commander.global_position + Vector3(cos(_t * 1.2) * 2.4, 0.0, sin(_t * 1.2) * 2.4)
		global_position = global_position.lerp(Vector3(desired.x, 0.0, desired.z), minf(1.0, delta * 3.5))
	_action_timer -= delta
	if _action_timer <= 0.0:
		_action_timer = 2.0
		var allies: Array = _get_allies_cb.call() if _get_allies_cb.is_valid() else []
		var healed_any := false
		for a in allies:
			if not is_instance_valid(a) or (a as UnitEntity).is_dead:
				continue
			var u := a as UnitEntity
			if u.hp < u.max_hp and global_position.distance_to(u.global_position) <= 10.5:
				u.heal(28)
				healed_any = true
		if healed_any and _vfx_root != null:
			VFXHelper.spawn_ring_burst(_vfx_root, global_position, 6.5, Color(0.32, 1.0, 0.56, 0.85), 0.45)


func _tick_molten_anvil(delta: float) -> void:
	if _light != null:
		_light.light_energy = 4.6 + sin(_t * 9.0) * 0.45
	_action_timer -= delta
	if _action_timer <= 0.0:
		_action_timer = 1.6
		var allies: Array = _get_allies_cb.call() if _get_allies_cb.is_valid() else []
		for a in allies:
			if is_instance_valid(a) and not (a as UnitEntity).is_dead:
				if global_position.distance_to((a as UnitEntity).global_position) <= 11.0:
					(a as UnitEntity).apply_buff(2.2, 1.30, 1.15)
		var zombies: Array = _get_zombies_cb.call() if _get_zombies_cb.is_valid() else []
		var scorched := false
		for z in zombies:
			if is_instance_valid(z) and not (z as UnitEntity).is_dead:
				if global_position.distance_to((z as UnitEntity).global_position) <= 6.5:
					(z as UnitEntity).take_damage(22, owner_commander)
					scorched = true
		if scorched and _vfx_root != null:
			VFXHelper.spawn_ring_burst(_vfx_root, global_position, 6.5, Color(1.0, 0.48, 0.14, 0.85), 0.42)
