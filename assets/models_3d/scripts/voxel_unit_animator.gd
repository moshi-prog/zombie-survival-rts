extends Node3D
## Rich Archetype-Aware 3D Procedural Animator for all 22 articulated character .glb models.
## Attached automatically to the model root by AssetCatalog.attach_unit_animator().
##
## Preserves 100% backward compatibility with existing UnitEntity.gd integer state calls:
##   0 = IDLE, 1 = WALK, 2 = RUN, 3 = SHAMBLE, 4 = ATTACK
## Plus adds optional states for future wiring:
##   5 = GATHER (chop/repair), 6 = HEAL (medic pulse), 7 = DEATH (collapse), 8 = SEATED (Army Jeep)
##
## Auto-detects unit archetype from node name so every class has unique, snappy, non-flat
## animations: anticipation, torso twist, squash/stretch stride bounce, recoil, and smooth blending!

enum AnimState { IDLE, WALK, RUN, SHAMBLE, ATTACK, GATHER, HEAL, DEATH, SEATED }

enum AttackStyle {
	MELEE_SLASH,    # Vanguard, Chainsword Vanguard, Machete-Bat
	HEAVY_SLAM,     # Forger, Field Engineer, Zombie Overlord, Stitched Hulk, Bone Brute
	DUAL_PISTOL,    # Sharpshooter (alternating left/right pistol recoil)
	RIFLE_BURST,    # Wall Guard, Scout, Sniper, Grenadier
	FLAMETHROWER,   # Flamethrower (braced nozzle sweep)
	HEAL_CAST,      # Combat Medic, Field Medic
	WORKER_CHOP,    # Scavenger Worker (chop wood / hammer repair)
	ZOMBIE_CLAW,    # Shambler, Runner, Riot Brute, Claw Mutant
	ZOMBIE_SPIT,    # Zombie Spitter (head-back acid heave)
}

@export var state: AnimState = AnimState.IDLE
@export var walk_speed: float = 8.0
@export var is_zombie: bool = false

var _torso: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D

var _t: float = 0.0
var _phase_offset: float = 0.0
var _state_time: float = 0.0
var _prev_state: int = -1
var _torso_base_y: float = 0.0
var _attack_style: AttackStyle = AttackStyle.RIFLE_BURST
var _death_progress: float = 0.0


func _ready() -> void:
	_torso = find_child("Torso", true, false) as Node3D
	_head  = find_child("Head", true, false) as Node3D
	_arm_l = find_child("ArmLeft", true, false) as Node3D
	_arm_r = find_child("ArmRight", true, false) as Node3D
	_leg_l = find_child("LegLeft", true, false) as Node3D
	_leg_r = find_child("LegRight", true, false) as Node3D
	if _torso:
		_torso_base_y = _torso.position.y
	# Per-instance phase desync so squads & zombie hordes never march in robotic lockstep
	_phase_offset = fmod(float(get_instance_id() % 997) * 0.137, TAU)
	_attack_style = _detect_attack_style(name.to_lower())


func _detect_attack_style(n: String) -> AttackStyle:
	if n.contains("vanguard") or n.contains("machete"):
		return AttackStyle.MELEE_SLASH
	if n.contains("forger") or n.contains("engineer") or n.contains("overlord") or n.contains("stitched") or n.contains("bone_brute"):
		return AttackStyle.HEAVY_SLAM
	if n.contains("sharpshooter"):
		return AttackStyle.DUAL_PISTOL
	if n.contains("flamethrower"):
		return AttackStyle.FLAMETHROWER
	if n.contains("medic"):
		return AttackStyle.HEAL_CAST
	if n.contains("worker"):
		return AttackStyle.WORKER_CHOP
	if n.contains("spitter"):
		return AttackStyle.ZOMBIE_SPIT
	if is_zombie or n.contains("zombie"):
		return AttackStyle.ZOMBIE_CLAW
	return AttackStyle.RIFLE_BURST


func trigger_attack_pulse() -> void:
	## Optional helper Game Chat can call on exact hit/shot frames to resync strike impact!
	_state_time = 0.0


func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	_t += dt
	if int(state) != _prev_state:
		_prev_state = int(state)
		_state_time = 0.0
	else:
		_state_time += dt

	var blend := clampf(dt * 14.0, 0.05, 0.45)
	var tp := _t + _phase_offset

	match state:
		AnimState.IDLE:
			_apply_idle(tp, blend)
		AnimState.WALK:
			_apply_locomotion(tp, walk_speed, 0.68, 0.56, 0.075, false, blend)
		AnimState.RUN:
			_apply_locomotion(tp, walk_speed * 1.48, 0.96, 0.85, 0.115, true, blend)
		AnimState.SHAMBLE:
			_apply_shamble(tp, blend)
		AnimState.ATTACK:
			_apply_attack(blend)
		AnimState.GATHER:
			_apply_worker_chop(blend)
		AnimState.HEAL:
			_apply_heal_cast(tp, blend)
		AnimState.DEATH:
			_apply_death(dt)
		AnimState.SEATED:
			_apply_seated(tp, blend)


func _lerp_vec3(cur: Vector3, target: Vector3, w: float) -> Vector3:
	return cur.lerp(target, w)


func _apply_idle(tp: float, w: float) -> void:
	var breath := sin(tp * 2.4) * 0.032
	var look_y := sin(tp * 0.85) * 0.16 + sin(tp * 0.37) * 0.07
	var sway_z := sin(tp * 1.2) * 0.028
	if _torso:
		_torso.position.y = lerpf(_torso.position.y, _torso_base_y + breath, w)
		_torso.rotation = _lerp_vec3(_torso.rotation, Vector3(-0.08 if is_zombie else 0.0, 0.0, sway_z), w)
	if _head:
		var head_x := 0.10 + sin(tp * 1.7) * 0.05 if is_zombie else sin(tp * 1.3) * 0.03
		_head.rotation = _lerp_vec3(_head.rotation, Vector3(head_x, look_y, -sway_z * 1.2), w)
	if _leg_l:
		_leg_l.rotation = _lerp_vec3(_leg_l.rotation, Vector3.ZERO, w)
	if _leg_r:
		_leg_r.rotation = _lerp_vec3(_leg_r.rotation, Vector3.ZERO, w)
	var arm_idle := sin(tp * 2.4) * 0.06
	if is_zombie:
		if _arm_l: _arm_l.rotation = _lerp_vec3(_arm_l.rotation, Vector3(-0.32 + arm_idle, 0.0, 0.08), w)
		if _arm_r: _arm_r.rotation = _lerp_vec3(_arm_r.rotation, Vector3(-0.28 - arm_idle, 0.0, -0.08), w)
	else:
		if _arm_l: _arm_l.rotation = _lerp_vec3(_arm_l.rotation, Vector3(arm_idle, 0.0, 0.04), w)
		if _arm_r: _arm_r.rotation = _lerp_vec3(_arm_r.rotation, Vector3(-0.14 - arm_idle, 0.0, -0.04), w)


func _apply_locomotion(tp: float, freq: float, leg_amp: float, arm_amp: float, bob: float, is_run: bool, w: float) -> void:
	var cyc := tp * freq
	var s := sin(cyc)
	var c := cos(cyc)
	# Crisp double-frequency bounce (lifts at each mid-stride passing pose!)
	var bounce := absf(c) * bob
	var lean_x := -0.15 if is_run else -0.06
	var twist_y := s * (0.14 if is_run else 0.08)
	var roll_z := s * (0.075 if is_run else 0.045)

	if _leg_l:
		_leg_l.rotation = _lerp_vec3(_leg_l.rotation, Vector3(s * leg_amp, 0.0, 0.0), w * 1.35)
	if _leg_r:
		_leg_r.rotation = _lerp_vec3(_leg_r.rotation, Vector3(-s * leg_amp, 0.0, 0.0), w * 1.35)
	if _torso:
		_torso.position.y = lerpf(_torso.position.y, _torso_base_y + bounce, w * 1.2)
		_torso.rotation = _lerp_vec3(_torso.rotation, Vector3(lean_x, twist_y, roll_z), w)
	if _head:
		# Counter-stabilize head slightly while running so eyes stay locked forward
		_head.rotation = _lerp_vec3(_head.rotation, Vector3(-lean_x * 0.45, -twist_y * 0.65, -roll_z * 0.5), w)

	var weapon_arm_scale := 0.50 if (not is_zombie and _attack_style in [AttackStyle.RIFLE_BURST, AttackStyle.FLAMETHROWER]) else 1.0
	if _arm_l:
		var al_x := (-0.45 - s * arm_amp * 0.5) if is_zombie else (-s * arm_amp)
		_arm_l.rotation = _lerp_vec3(_arm_l.rotation, Vector3(al_x, 0.0, 0.08), w * 1.2)
	if _arm_r:
		var ar_x := (-0.45 + s * arm_amp * 0.5) if is_zombie else (-0.18 + s * arm_amp * weapon_arm_scale)
		_arm_r.rotation = _lerp_vec3(_arm_r.rotation, Vector3(ar_x, 0.0, -0.08), w * 1.2)


func _apply_shamble(tp: float, w: float) -> void:
	var s := sin(tp * 4.8)
	var sway := sin(tp * 2.4)
	var drag := maxf(0.0, sin(tp * 4.8 + 0.5))
	if _leg_l:
		_leg_l.rotation = _lerp_vec3(_leg_l.rotation, Vector3(s * 0.48, 0.0, 0.04), w)
	if _leg_r:
		_leg_r.rotation = _lerp_vec3(_leg_r.rotation, Vector3(-s * 0.34, 0.0, -0.06), w)
	if _arm_l:
		_arm_l.rotation = _lerp_vec3(_arm_l.rotation, Vector3(-0.78 + sway * 0.22, 0.0, 0.14), w)
	if _arm_r:
		_arm_r.rotation = _lerp_vec3(_arm_r.rotation, Vector3(-0.72 - sway * 0.24, 0.0, -0.14), w)
	if _torso:
		_torso.position.y = lerpf(_torso.position.y, _torso_base_y + drag * 0.055, w)
		_torso.rotation = _lerp_vec3(_torso.rotation, Vector3(-0.18, sway * 0.14, sway * 0.19), w)
	if _head:
		_head.rotation = _lerp_vec3(_head.rotation, Vector3(0.14, -sway * 0.12, -sway * 0.24), w)


func _apply_attack(w: float) -> void:
	match _attack_style:
		AttackStyle.MELEE_SLASH:
			_attack_melee_slash(w)
		AttackStyle.HEAVY_SLAM:
			_attack_heavy_slam(w)
		AttackStyle.DUAL_PISTOL:
			_attack_dual_pistol(w)
		AttackStyle.RIFLE_BURST:
			_attack_rifle_burst(w)
		AttackStyle.FLAMETHROWER:
			_attack_flamethrower(w)
		AttackStyle.HEAL_CAST:
			_apply_heal_cast(_t, w)
		AttackStyle.WORKER_CHOP:
			_apply_worker_chop(w)
		AttackStyle.ZOMBIE_SPIT:
			_attack_zombie_spit(w)
		_:
			_attack_zombie_claw(w)


func _attack_melee_slash(w: float) -> void:
	# Snappy 3-beat sword/chainsword/machete cleave: windup (0..0.32) -> fast strike (0.32..0.58) -> follow-through
	var p := fmod(_state_time * 1.65, 1.0)
	var arm_r_rot: Vector3
	var arm_l_rot: Vector3
	var torso_rot: Vector3
	var bob := 0.0
	if p < 0.34:
		var u := p / 0.34
		arm_r_rot = Vector3(lerpf(-0.3, -2.15, u), lerpf(0.0, -0.35, u), lerpf(0.0, -0.32, u))
		arm_l_rot = Vector3(-0.55, 0.28, 0.18) # shield / guard brace
		torso_rot = Vector3(lerpf(0.0, 0.12, u), lerpf(0.0, -0.44, u), 0.06)
		bob = u * 0.05
	elif p < 0.60:
		var u := (p - 0.34) / 0.26
		var snap := 1.0 - pow(1.0 - u, 3.0)
		arm_r_rot = Vector3(lerpf(-2.15, 0.62, snap), lerpf(-0.35, 0.42, snap), lerpf(-0.32, 0.16, snap))
		arm_l_rot = Vector3(lerpf(-0.55, -0.88, snap), 0.34, 0.22)
		torso_rot = Vector3(lerpf(0.12, -0.24, snap), lerpf(-0.44, 0.46, snap), -0.08)
		bob = -0.04 * snap
	else:
		var u := (p - 0.60) / 0.40
		arm_r_rot = Vector3(lerpf(0.62, -0.3, u), lerpf(0.42, 0.0, u), lerpf(0.16, 0.0, u))
		arm_l_rot = Vector3(lerpf(-0.88, -0.55, u), 0.22, 0.14)
		torso_rot = Vector3(lerpf(-0.24, 0.0, u), lerpf(0.46, 0.0, u), 0.0)
	_apply_combat_pose(torso_rot, arm_l_rot, arm_r_rot, Vector3(0.24, 0.0, 0.0), Vector3(-0.24, 0.0, 0.0), bob, w * 1.4)


func _attack_heavy_slam(w: float) -> void:
	# Dramatic overhead hammer / halberd / hulk smash!
	var p := fmod(_state_time * 1.15, 1.0)
	var ar: Vector3
	var al: Vector3
	var tr: Vector3
	var bob := 0.0
	if p < 0.45:
		var u := p / 0.45
		var lift := sin(u * PI * 0.5)
		ar = Vector3(lerpf(-0.4, -2.55, lift), 0.0, -0.18 * lift)
		al = Vector3(lerpf(-0.3, -1.95, lift), 0.0, 0.18 * lift)
		tr = Vector3(0.22 * lift, -0.14 * lift, 0.0)
		bob = 0.09 * lift
	elif p < 0.65:
		var u := (p - 0.45) / 0.20
		var slam := u * u
		ar = Vector3(lerpf(-2.55, 0.52, slam), 0.0, 0.0)
		al = Vector3(lerpf(-1.95, 0.28, slam), 0.0, 0.0)
		tr = Vector3(lerpf(0.22, -0.34, slam), 0.12 * slam, 0.0)
		bob = -0.07 * slam
	else:
		var u := (p - 0.65) / 0.35
		ar = Vector3(lerpf(0.52, -0.4, u), 0.0, 0.0)
		al = Vector3(lerpf(0.28, -0.3, u), 0.0, 0.0)
		tr = Vector3(lerpf(-0.34, 0.0, u), lerpf(0.12, 0.0, u), 0.0)
		bob = lerpf(-0.07, 0.0, u)
	_apply_combat_pose(tr, al, ar, Vector3(0.26, 0.0, 0.0), Vector3(-0.26, 0.0, 0.0), bob, w * 1.4)


func _attack_dual_pistol(w: float) -> void:
	# Alternating crisp left & right pistol recoil kicks!
	var p := fmod(_state_time * 2.6, 1.0)
	var kick_r := maxf(0.0, 1.0 - absf(p - 0.18) * 7.5)
	var kick_l := maxf(0.0, 1.0 - absf(p - 0.68) * 7.5)
	var ar := Vector3(-1.38 - kick_r * 0.48, 0.0, -0.08)
	var al := Vector3(-1.38 - kick_l * 0.48, 0.0, 0.08)
	var tr := Vector3(-0.05 + (kick_r + kick_l) * 0.08, (kick_l - kick_r) * 0.20, 0.0)
	_apply_combat_pose(tr, al, ar, Vector3(0.16, 0.0, 0.0), Vector3(-0.16, 0.0, 0.0), -(kick_r + kick_l) * 0.025, w * 1.5)


func _attack_rifle_burst(w: float) -> void:
	# Braced shooting stance with sharp recoil impulse every shot cycle
	var p := fmod(_state_time * 2.1, 1.0)
	var kick := exp(-p * 7.5)
	var ar := Vector3(-1.26 - kick * 0.34, 0.0, -0.06)
	var al := Vector3(-1.12 - kick * 0.24, 0.28, 0.14)
	var tr := Vector3(-0.08 + kick * 0.14, -0.18 + kick * 0.06, 0.0)
	_apply_combat_pose(tr, al, ar, Vector3(0.18, 0.0, 0.0), Vector3(-0.18, 0.0, 0.0), -kick * 0.03, w * 1.5)


func _attack_flamethrower(w: float) -> void:
	# Braced wide stance sweeping the flame nozzle side-to-side!
	var sweep := sin(_state_time * 4.2)
	var jitter := sin(_state_time * 26.0) * 0.04
	var ar := Vector3(-1.05 + jitter, sweep * 0.18, -0.08)
	var al := Vector3(-0.98 - jitter, 0.22 + sweep * 0.16, 0.12)
	var tr := Vector3(-0.12, sweep * 0.34, -sweep * 0.06)
	_apply_combat_pose(tr, al, ar, Vector3(0.22, 0.0, 0.0), Vector3(-0.22, 0.0, 0.0), -0.02, w * 1.3)


func _apply_heal_cast(tp: float, w: float) -> void:
	var pulse := sin(tp * 5.2)
	var ar := Vector3(-1.42 + pulse * 0.24, 0.0, -0.22)
	var al := Vector3(-1.18 - pulse * 0.18, 0.0, 0.24)
	var tr := Vector3(0.06 * pulse, 0.0, 0.0)
	_apply_combat_pose(tr, al, ar, Vector3.ZERO, Vector3.ZERO, 0.04 + pulse * 0.03, w)


func _apply_worker_chop(w: float) -> void:
	# Energetic wood-chopping / wall-repairing overhead swings!
	var p := fmod(_state_time * 1.85, 1.0)
	var swing := sin(p * TAU)
	var ar := Vector3(-1.15 - swing * 1.05, 0.0, -0.10)
	var al := Vector3(-0.85 - swing * 0.65, 0.18, 0.12)
	var tr := Vector3(-0.16 - swing * 0.18, swing * 0.24, 0.0)
	_apply_combat_pose(tr, al, ar, Vector3(0.18, 0.0, 0.0), Vector3(-0.18, 0.0, 0.0), -maxf(0.0, swing) * 0.04, w * 1.35)


func _attack_zombie_claw(w: float) -> void:
	# Alternating feral claw swipes + lunging upper body!
	var s := sin(_state_time * 7.5)
	var c := cos(_state_time * 7.5)
	var ar := Vector3(-1.35 + s * 0.85, 0.0, -0.18)
	var al := Vector3(-1.35 - s * 0.85, 0.0, 0.18)
	var tr := Vector3(-0.22 - absf(c) * 0.14, -s * 0.26, s * 0.10)
	_apply_combat_pose(tr, al, ar, Vector3(0.22, 0.0, 0.0), Vector3(-0.22, 0.0, 0.0), absf(s) * 0.04, w * 1.4)


func _attack_zombie_spit(w: float) -> void:
	# Arch back to inhale acid -> violent forward spit heave!
	var p := fmod(_state_time * 1.35, 1.0)
	var tr: Vector3
	var hr: Vector3
	var ar: Vector3
	var al: Vector3
	if p < 0.45:
		var u := p / 0.45
		tr = Vector3(0.32 * u, 0.0, 0.0)
		hr = Vector3(0.45 * u, 0.0, 0.0)
		ar = Vector3(-0.45, 0.0, -0.35 * u)
		al = Vector3(-0.45, 0.0, 0.35 * u)
	else:
		var u := minf(1.0, (p - 0.45) / 0.22)
		tr = Vector3(lerpf(0.32, -0.38, u), 0.0, 0.0)
		hr = Vector3(lerpf(0.45, -0.32, u), 0.0, 0.0)
		ar = Vector3(-1.15, 0.0, -0.18)
		al = Vector3(-1.15, 0.0, 0.18)
	_apply_combat_pose(tr, al, ar, Vector3(0.16, 0.0, 0.0), Vector3(-0.16, 0.0, 0.0), 0.0, w * 1.4, hr)


func _apply_death(dt: float) -> void:
	_death_progress = minf(1.0, _death_progress + dt * 2.6)
	var ease_out := 1.0 - pow(1.0 - _death_progress, 3.0)
	if _torso:
		_torso.position.y = lerpf(_torso_base_y, 0.22, ease_out)
		_torso.rotation = Vector3(ease_out * 1.42, 0.0, ease_out * 0.22)
	if _arm_l:
		_arm_l.rotation = Vector3(-0.3 * ease_out, 0.0, 0.85 * ease_out)
	if _arm_r:
		_arm_r.rotation = Vector3(-0.4 * ease_out, 0.0, -0.85 * ease_out)
	if _leg_l:
		_leg_l.rotation = Vector3(0.25 * ease_out, 0.0, 0.12 * ease_out)
	if _leg_r:
		_leg_r.rotation = Vector3(-0.18 * ease_out, 0.0, -0.14 * ease_out)


func _apply_seated(tp: float, w: float) -> void:
	var jolt := sin(tp * 9.5) * 0.025
	if _torso:
		_torso.position.y = lerpf(_torso.position.y, _torso_base_y - 0.14 + jolt, w)
		_torso.rotation = _lerp_vec3(_torso.rotation, Vector3(0.06, sin(tp * 1.4) * 0.12, 0.0), w)
	if _leg_l:
		_leg_l.rotation = _lerp_vec3(_leg_l.rotation, Vector3(-1.25, 0.0, 0.0), w)
	if _leg_r:
		_leg_r.rotation = _lerp_vec3(_leg_r.rotation, Vector3(-1.25, 0.0, 0.0), w)
	if _arm_l:
		_arm_l.rotation = _lerp_vec3(_arm_l.rotation, Vector3(-0.72, 0.0, 0.08), w)
	if _arm_r:
		_arm_r.rotation = _lerp_vec3(_arm_r.rotation, Vector3(-0.78, 0.0, -0.08), w)


func _apply_combat_pose(
	torso_rot: Vector3,
	arm_l_rot: Vector3,
	arm_r_rot: Vector3,
	leg_l_rot: Vector3,
	leg_r_rot: Vector3,
	bob: float,
	w: float,
	head_rot: Vector3 = Vector3.ZERO,
) -> void:
	if _torso:
		_torso.position.y = lerpf(_torso.position.y, _torso_base_y + bob, w)
		_torso.rotation = _lerp_vec3(_torso.rotation, torso_rot, w)
	if _head:
		_head.rotation = _lerp_vec3(_head.rotation, head_rot, w)
	if _arm_l:
		_arm_l.rotation = _lerp_vec3(_arm_l.rotation, arm_l_rot, w)
	if _arm_r:
		_arm_r.rotation = _lerp_vec3(_arm_r.rotation, arm_r_rot, w)
	if _leg_l:
		_leg_l.rotation = _lerp_vec3(_leg_l.rotation, leg_l_rot, w)
	if _leg_r:
		_leg_r.rotation = _lerp_vec3(_leg_r.rotation, leg_r_rot, w)
