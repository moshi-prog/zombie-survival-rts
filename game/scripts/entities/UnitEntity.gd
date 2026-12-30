extends Node3D
class_name UnitEntity
## Articulated 3D RTS unit (Commander, Human Troop, or Zombie).
## Uses voxel_unit_animator.gd for 7-node limb animation and VisibleOnScreenNotifier3D
## to pause off-screen animation (frustum optimization).

enum Team { PLAYER, ZOMBIE }

var display_name: String = "Unit"
var role_label: String = "Troop"
var unit_id: String = ""
var portrait_id: String = "portrait_worker"
var team: Team = Team.PLAYER
var is_commander: bool = false
var abilities: Array = []

var max_hp: int = 120
var hp: int = 120
var damage: int = 14
var move_speed: float = 5.6
var attack_range: float = 2.5
var level: int = 1
var xp: int = 0

var is_selected: bool = false
var has_move_target: bool = false
var move_target: Vector3 = Vector3.ZERO
var patrol_anchor: Vector3 = Vector3.ZERO
var is_wandering: bool = false

var _model_root: Node3D = null
var _selection_ring: MeshInstance3D = null
var _notifier: VisibleOnScreenNotifier3D = null
var _lantern_light: OmniLight3D = null
var _wander_timer: float = 0.0
var _on_screen: bool = true

static var _ring_mesh: TorusMesh = null
static var _ring_mat_player: StandardMaterial3D = null
static var _ring_mat_cmd: StandardMaterial3D = null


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


func setup(config: Dictionary) -> void:
	_ensure_ring_resources()
	unit_id = config.get("id", "worker")
	display_name = config.get("name", "Survivor")
	role_label = config.get("role", "Troop")
	portrait_id = config.get("portrait_id", "portrait_worker")
	team = config.get("team", Team.PLAYER)
	is_commander = config.get("is_commander", false)
	abilities = config.get("abilities", [])
	max_hp = config.get("max_hp", 120)
	hp = max_hp
	damage = config.get("damage", 14)
	move_speed = config.get("move_speed", 5.6)
	attack_range = config.get("attack_range", 2.5)
	is_wandering = config.get("is_wandering", false)
	name = "%s_%s" % [unit_id, str(get_instance_id()).right(4)]

	var model_id: String = config.get("model_id", "char_scavenger_worker")
	_model_root = AssetCatalog.instantiate_model(model_id, 130.0, true)
	if _model_root != null:
		AssetCatalog.attach_unit_animator(_model_root, team == Team.ZOMBIE, 7.5 if team == Team.PLAYER else 5.5)
		add_child(_model_root)

	# Selection ring (cobalt for troops, gold for Commanders)
	_selection_ring = MeshInstance3D.new()
	_selection_ring.mesh = _ring_mesh
	_selection_ring.material_override = _ring_mat_cmd if is_commander else _ring_mat_player
	_selection_ring.position = Vector3(0.0, 0.06, 0.0)
	if is_commander:
		_selection_ring.scale = Vector3(1.22, 0.35, 1.22)
	else:
		_selection_ring.scale = Vector3(0.95, 0.35, 0.95)
	_selection_ring.visible = false
	_selection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_selection_ring)

	# Commanders carry a tactical lantern/visor glow at night
	if is_commander:
		_lantern_light = OmniLight3D.new()
		_lantern_light.position = Vector3(0.0, 2.2, 0.0)
		_lantern_light.light_color = Color(1.0, 0.85, 0.58)
		_lantern_light.light_energy = 0.0
		_lantern_light.omni_range = 12.0
		_lantern_light.omni_attenuation = 1.4
		_lantern_light.shadow_enabled = false
		add_child(_lantern_light)

	# Off-screen frustum animation sleep notifier
	_notifier = VisibleOnScreenNotifier3D.new()
	_notifier.aabb = AABB(Vector3(-1.2, 0.0, -1.2), Vector3(2.4, 3.0, 2.4))
	_notifier.screen_entered.connect(_on_screen_entered)
	_notifier.screen_exited.connect(_on_screen_exited)
	add_child(_notifier)

	patrol_anchor = global_position


func set_selected(sel: bool) -> void:
	is_selected = sel
	if _selection_ring != null:
		_selection_ring.visible = sel


func set_night_light_factor(factor: float) -> void:
	if _lantern_light != null:
		_lantern_light.light_energy = factor * 2.4
		_lantern_light.visible = factor > 0.05


func command_move_to(target: Vector3) -> void:
	move_target = Vector3(target.x, 0.0, target.z)
	has_move_target = true


func command_stop() -> void:
	has_move_target = false
	_set_anim_state(0) # IDLE


func _on_screen_entered() -> void:
	_on_screen = true
	if _model_root != null:
		_model_root.set_process(true)


func _on_screen_exited() -> void:
	_on_screen = false
	if _model_root != null:
		_model_root.set_process(false)


func _process(delta: float) -> void:
	if is_wandering and not has_move_target:
		_wander_timer -= delta
		if _wander_timer <= 0.0:
			_wander_timer = randf_range(2.8, 6.2)
			var angle := randf() * TAU
			var dist := randf_range(2.5, 9.5)
			move_target = patrol_anchor + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
			has_move_target = true

	if has_move_target:
		var to_target := move_target - global_position
		to_target.y = 0.0
		var dist := to_target.length()
		if dist <= 0.35:
			has_move_target = false
			_set_anim_state(0) # IDLE
		else:
			var dir := to_target / dist
			var step := minf(dist, move_speed * delta)
			global_position += dir * step
			# All 22 articulated character .glbs face -Z forward
			var target_yaw := atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 12.0))
			if team == Team.ZOMBIE:
				_set_anim_state(2 if move_speed > 3.6 else 3) # RUN or SHAMBLE
			else:
				_set_anim_state(1) # WALK
	else:
		_set_anim_state(0)


func _set_anim_state(anim_enum_val: int) -> void:
	if _model_root != null and _on_screen:
		_model_root.set("state", anim_enum_val)
