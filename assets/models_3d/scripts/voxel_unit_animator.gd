extends Node3D
## Drop this script onto any instantiated articulated character .glb
## (char_survivor_scout, char_scavenger_worker, char_wall_guard,
##  zombie_shambler, zombie_runner, or zombie_riot_brute) in Godot 4.
## Animates Torso, Head, ArmLeft, ArmRight, LegLeft, and LegRight procedurally.

enum AnimState { IDLE, WALK, RUN, SHAMBLE, ATTACK }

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
var _torso_base_y: float = 0.0


func _ready() -> void:
	_torso = find_child("Torso", true, false) as Node3D
	_head  = find_child("Head", true, false) as Node3D
	_arm_l = find_child("ArmLeft", true, false) as Node3D
	_arm_r = find_child("ArmRight", true, false) as Node3D
	_leg_l = find_child("LegLeft", true, false) as Node3D
	_leg_r = find_child("LegRight", true, false) as Node3D
	if _torso:
		_torso_base_y = _torso.position.y


func _process(delta: float) -> void:
	_t += delta
	match state:
		AnimState.IDLE:
			_apply_idle()
		AnimState.WALK:
			_apply_locomotion(walk_speed, 0.55, 0.45, 0.04)
		AnimState.RUN:
			_apply_locomotion(walk_speed * 1.55, 0.85, 0.75, 0.08)
		AnimState.SHAMBLE:
			_apply_shamble()
		AnimState.ATTACK:
			_apply_attack()


func _apply_idle() -> void:
	var breath := sin(_t * 2.2) * 0.025
	if _torso:
		_torso.position.y = _torso_base_y + breath
		_torso.rotation = Vector3.ZERO
	if _head:
		_head.rotation = Vector3(0.0, sin(_t * 0.9) * 0.12, 0.0)
	if _leg_l: _leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, 0.15)
	if _leg_r: _leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, 0.15)
	if _arm_l: _arm_l.rotation.x = lerpf(_arm_l.rotation.x, sin(_t * 1.8) * 0.05, 0.15)
	if _arm_r: _arm_r.rotation.x = lerpf(_arm_r.rotation.x, -sin(_t * 1.8) * 0.05, 0.15)


func _apply_locomotion(freq: float, leg_amp: float, arm_amp: float, bob: float) -> void:
	var s := sin(_t * freq)
	if _leg_l: _leg_l.rotation.x = s * leg_amp
	if _leg_r: _leg_r.rotation.x = -s * leg_amp
	if _arm_l: _arm_l.rotation.x = -s * arm_amp
	if _arm_r: _arm_r.rotation.x = s * (arm_amp * 0.45 if not is_zombie else arm_amp)
	if _torso:
		_torso.position.y = _torso_base_y + absf(cos(_t * freq)) * bob
		_torso.rotation = Vector3(-0.08 if state == AnimState.RUN else -0.03, 0.0, s * 0.04)
	if _head:
		_head.rotation = Vector3.ZERO


func _apply_shamble() -> void:
	var s := sin(_t * 4.2)
	var sway := sin(_t * 2.1)
	if _leg_l: _leg_l.rotation.x = s * 0.35
	if _leg_r: _leg_r.rotation.x = -s * 0.35
	if _arm_l: _arm_l.rotation.x = -0.15 + sway * 0.12
	if _arm_r: _arm_r.rotation.x = -0.15 - sway * 0.12
	if _torso:
		_torso.position.y = _torso_base_y + absf(s) * 0.03
		_torso.rotation = Vector3(-0.10, sway * 0.08, sway * 0.14)
	if _head:
		_head.rotation = Vector3(0.08, 0.0, -sway * 0.18)


func _apply_attack() -> void:
	var swing := sin(_t * 10.0)
	if _arm_r: _arm_r.rotation.x = -0.9 + swing * 0.9
	if _arm_l: _arm_l.rotation.x = -0.4 - swing * 0.35
	if _torso: _torso.rotation = Vector3(-0.12, -swing * 0.18, 0.0)
