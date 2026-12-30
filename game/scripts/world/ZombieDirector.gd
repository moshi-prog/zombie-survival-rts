extends Node3D
class_name ZombieDirector
## Controls Daytime ambient infected vs. Deadly Dark-Night Zombie Horde assaults!
## Scales enemy composition across all 8 zombie types including gray/off-white
## elites (Stitched Hulk, Bone Brute, Claw Mutant) and towering Zombie Overlord Boss raids.

signal horde_announced(night_number: int, direction_world: Vector3, has_boss: bool)
signal boss_spawned(boss: UnitEntity)
signal boss_defeated(boss: UnitEntity)

const ZOMBIE_SPECS: Dictionary = {
	"zombie_shambler": {"name": "Shambler", "model_id": "zombie_shambler", "hp": 115, "dmg": 12, "spd": 2.6, "rng": 2.1, "xp": 35, "siege": 14},
	"zombie_runner": {"name": "Fast Runner", "model_id": "zombie_runner", "hp": 85, "dmg": 16, "spd": 4.9, "rng": 2.1, "xp": 45, "siege": 12},
	"zombie_spitter": {"name": "Acid Spitter", "model_id": "zombie_spitter", "hp": 95, "dmg": 19, "spd": 3.0, "rng": 11.0, "xp": 55, "siege": 18},
	"zombie_riot_brute": {"name": "Riot Brute", "model_id": "zombie_riot_brute", "hp": 320, "dmg": 30, "spd": 2.7, "rng": 2.5, "xp": 95, "siege": 45},
	"zombie_stitched_hulk": {"name": "Stitched Hulk", "model_id": "zombie_stitched_hulk", "hp": 390, "dmg": 36, "spd": 2.6, "rng": 2.6, "xp": 115, "siege": 55},
	"zombie_bone_brute": {"name": "Bone Brute", "model_id": "zombie_bone_brute", "hp": 450, "dmg": 40, "spd": 2.5, "rng": 2.7, "xp": 130, "siege": 65},
	"zombie_claw_mutant": {"name": "Claw Mutant", "model_id": "zombie_claw_mutant", "hp": 290, "dmg": 34, "spd": 4.1, "rng": 2.6, "xp": 105, "siege": 35},
	"cmd_zombie_overlord": {
		"name": "Zombie Overlord", "model_id": "cmd_zombie_overlord", "portrait_id": "portrait_cmd_zombie_overlord",
		"hp": 1850, "dmg": 65, "spd": 3.1, "rng": 3.4, "xp": 420, "siege": 95, "is_boss": true, "splash": 4.2
	},
}

var _spawn_unit_cb: Callable
var _fort_manager: FortGridManager = null
var _was_night: bool = false
var _night_wave_timer: float = 0.0
var _waves_this_night: int = 0
var _max_active_zombies: int = 42
var _get_zombies_cb: Callable
var last_horde_origin: Vector3 = Vector3(0.0, 0.0, 50.0)
var has_active_horde: bool = false


func initialize(fort_mgr: FortGridManager, spawn_zombie_cb: Callable, get_zombies_cb: Callable) -> void:
	_fort_manager = fort_mgr
	_spawn_unit_cb = spawn_zombie_cb
	_get_zombies_cb = get_zombies_cb
	_was_night = GameState.is_night


func _process(delta: float) -> void:
	if GameState.is_game_over or _fort_manager == null:
		return

	if GameState.is_night and not _was_night:
		# Night just fell — unleash initial horde wave!
		_was_night = true
		_waves_this_night = 0
		_night_wave_timer = 2.0
		AudioSFX.play("night_horn", 2.0)
		GameState.notify("NIGHT %d FALLS — DEADLY HORDE APPROACHING! HOLD THE WALLS!" % GameState.day_number, Color(1.0, 0.34, 0.32))
	elif not GameState.is_night and _was_night:
		# Dawn broke — celebrate surviving the night!
		_was_night = false
		has_active_horde = false
		GameState.nights_survived += 1
		GameState.add_resources(40, 35, 30)
		GameState.notify("DAWN OF DAY %d — Night %d Survived! (+40W, +35S, +30F)" % [GameState.day_number, GameState.nights_survived], Color(0.55, 0.96, 0.68))

	if GameState.is_night:
		_night_wave_timer -= delta
		if _night_wave_timer <= 0.0 and _waves_this_night < (2 + mini(3, GameState.day_number)):
			_night_wave_timer = 18.0
			_waves_this_night += 1
			spawn_night_horde_wave(GameState.day_number, _waves_this_night == 1 and (GameState.day_number >= 3 or GameState.day_number % 2 == 1 and GameState.day_number >= 3))


func spawn_night_horde_wave(night_num: int, include_boss: bool = false, forced_dir_angle: float = -999.0) -> void:
	if not _spawn_unit_cb.is_valid() or _fort_manager == null:
		return
	var current_z: Array = _get_zombies_cb.call() if _get_zombies_cb.is_valid() else []
	if current_z.size() >= _max_active_zombies:
		return

	var hqs := _fort_manager.get_hq_positions()
	var target_hq: Vector3 = hqs[0] if not hqs.is_empty() else Vector3.ZERO
	var angle := forced_dir_angle if forced_dir_angle > -100.0 else randf_range(0.0, TAU)
	var dist := randf_range(38.0, 48.0)
	var spawn_center := target_hq + Vector3(cos(angle) * dist, 0.0, sin(angle) * dist)
	last_horde_origin = spawn_center
	has_active_horde = true

	var pool := _get_pool_for_night(night_num)
	var count := mini(5 + night_num * 2, _max_active_zombies - current_z.size())
	for i in range(count):
		var zid: String = pool[randi() % pool.size()]
		var off := Vector3(randf_range(-8.0, 8.0), 0.0, randf_range(-8.0, 8.0))
		_spawn_horde_unit(zid, spawn_center + off, target_hq, night_num)

	var spawned_boss := false
	if include_boss and (GameState.active_boss == null or not is_instance_valid(GameState.active_boss)):
		var boss: UnitEntity = _spawn_horde_unit("cmd_zombie_overlord", spawn_center, target_hq, night_num)
		if boss != null:
			spawned_boss = true
			GameState.active_boss = boss
			boss_spawned.emit(boss)
			boss.died.connect(func(u: UnitEntity, _k: UnitEntity):
				GameState.active_boss = null
				GameState.add_resources(150, 200, 100)
				GameState.notify("ZOMBIE OVERLORD SLAIN! (+150W, +200S, +100F, +420 XP)", Color(1.0, 0.88, 0.35))
				boss_defeated.emit(u)
			)
			AudioSFX.play("boss_roar", 3.0)
			GameState.notify("WARNING: ZOMBIE OVERLORD COMMANDER LEADS THE HORDE!", Color(1.0, 0.25, 0.25))

	horde_announced.emit(night_num, spawn_center, spawned_boss)


func _spawn_horde_unit(zid: String, pos: Vector3, target_hq: Vector3, night_num: int) -> UnitEntity:
	var spec: Dictionary = ZOMBIE_SPECS[zid]
	var scale_hp := 1.0 + float(maxi(0, night_num - 1)) * 0.14
	var cfg := {
		"id": zid,
		"name": spec["name"],
		"role": "Undead Commander Boss" if spec.get("is_boss", false) else "Night Horde",
		"model_id": spec["model_id"],
		"portrait_id": spec.get("portrait_id", "portrait_zombie_stitched_hulk"),
		"team": UnitEntity.Team.ZOMBIE,
		"max_hp": int(round(float(spec["hp"]) * scale_hp)),
		"damage": spec["dmg"],
		"siege_damage": spec["siege"],
		"move_speed": spec["spd"],
		"attack_range": spec["rng"],
		"splash_radius": spec.get("splash", 0.0),
		"xp_reward": spec["xp"],
		"is_boss": spec.get("is_boss", false),
		"is_wandering": false,
		"assault_target_pos": target_hq,
	}
	return _spawn_unit_cb.call(cfg, pos) as UnitEntity


func _get_pool_for_night(night_num: int) -> Array[String]:
	if night_num <= 1:
		return ["zombie_shambler", "zombie_shambler", "zombie_runner", "zombie_runner"]
	if night_num == 2:
		return ["zombie_shambler", "zombie_runner", "zombie_spitter", "zombie_claw_mutant"]
	return [
		"zombie_shambler", "zombie_runner", "zombie_spitter",
		"zombie_riot_brute", "zombie_stitched_hulk", "zombie_bone_brute", "zombie_claw_mutant"
	]
