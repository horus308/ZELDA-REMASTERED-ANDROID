class_name PlayerAnimator
extends RefCounted

## Système d'animation procédural fluide pilotant les pivots du héros :
## Idle, Marche, Course, Saut, Chute, Roulade 360° et Action contextuelle.

enum AnimState { IDLE, WALK, RUN, JUMP, FALL, ROLL, ACTION }

var _rig: Node
var _phase: float = 0.0
var _roll_progress: float = 0.0
var _action_timer: float = 0.0
var _land_squash: float = 0.0


func setup(rig: Node) -> void:
	_rig = rig


func trigger_land() -> void:
	_land_squash = 1.0


func trigger_action() -> void:
	_action_timer = 0.35


func update(delta: float, state: int, speed_ratio: float, roll_t: float) -> void:
	if _rig == null or _rig.torso_pivot == null:
		return

	_land_squash = maxf(0.0, _land_squash - delta * 5.2)
	_action_timer = maxf(0.0, _action_timer - delta)

	var squash_y := 1.0 - _land_squash * 0.16
	var squash_xz := 1.0 + _land_squash * 0.12
	_rig.visual_root.scale = _rig.visual_root.scale.lerp(Vector3(squash_xz, squash_y, squash_xz), minf(1.0, delta * 18.0))

	if state == AnimState.ROLL:
		_roll_progress = roll_t
		_rig.visual_root.position.y = sin(roll_t * PI) * 0.35
		_rig.visual_root.rotation.x = roll_t * TAU
		_rig.torso_pivot.rotation.x = 0.38
		_rig.leg_l_pivot.rotation.x = -1.1
		_rig.leg_r_pivot.rotation.x = -1.1
		_rig.arm_l_pivot.rotation.x = -1.0
		_rig.arm_r_pivot.rotation.x = -1.0
		_rig.cap_tail_pivot.rotation.x = 0.65
		return

	# Remise à plat après la roulade
	_rig.visual_root.rotation.x = lerp_angle(_rig.visual_root.rotation.x, 0.0, minf(1.0, delta * 18.0))
	var target_root_y := 0.0
	var target_torso_lean := 0.0
	var target_torso_bob := 0.56
	var target_leg_l := 0.0
	var target_leg_r := 0.0
	var target_arm_l := 0.0
	var target_arm_r := 0.0
	var target_head_x := 0.0
	var target_cap_x := 0.0

	match state:
		AnimState.IDLE:
			_phase += delta * 2.2
			target_torso_bob = 0.56 + sin(_phase) * 0.018
			target_arm_l = 0.06 + sin(_phase) * 0.04
			target_arm_r = -0.06 - sin(_phase) * 0.04
			target_cap_x = sin(_phase * 1.1) * 0.08
		AnimState.WALK:
			_phase += delta * lerpf(6.5, 9.5, speed_ratio)
			var swing := sin(_phase) * lerpf(0.35, 0.62, speed_ratio)
			target_torso_bob = 0.56 + absf(sin(_phase)) * 0.045
			target_torso_lean = 0.10 * speed_ratio
			target_leg_l = swing
			target_leg_r = -swing
			target_arm_l = -swing * 0.82
			target_arm_r = swing * 0.82
			target_cap_x = 0.18 + sin(_phase * 2.0) * 0.10
		AnimState.RUN:
			_phase += delta * 13.5
			var swing_r := sin(_phase) * 0.92
			target_torso_bob = 0.56 + absf(sin(_phase)) * 0.085
			target_torso_lean = 0.24
			target_leg_l = swing_r
			target_leg_r = -swing_r
			target_arm_l = -swing_r * 0.95
			target_arm_r = swing_r * 0.95
			target_cap_x = 0.36 + sin(_phase * 2.0) * 0.16
		AnimState.JUMP:
			target_root_y = 0.06
			target_torso_lean = -0.08
			target_leg_l = 0.45
			target_leg_r = -0.25
			target_arm_l = -0.85
			target_arm_r = -0.85
			target_cap_x = -0.25
		AnimState.FALL:
			_phase += delta * 7.0
			target_torso_lean = 0.12
			target_leg_l = 0.22 + sin(_phase) * 0.08
			target_leg_r = -0.18 - sin(_phase) * 0.08
			target_arm_l = -1.25
			target_arm_r = -1.25
			target_cap_x = -0.45

	if _action_timer > 0.0:
		target_arm_r = -1.15
		target_torso_lean += 0.14

	var k := minf(1.0, delta * 14.0)
	_rig.visual_root.position.y = lerpf(_rig.visual_root.position.y, target_root_y, k)
	_rig.torso_pivot.position.y = lerpf(_rig.torso_pivot.position.y, target_torso_bob, k)
	_rig.torso_pivot.rotation.x = lerp_angle(_rig.torso_pivot.rotation.x, target_torso_lean, k)
	_rig.leg_l_pivot.rotation.x = lerp_angle(_rig.leg_l_pivot.rotation.x, target_leg_l, k)
	_rig.leg_r_pivot.rotation.x = lerp_angle(_rig.leg_r_pivot.rotation.x, target_leg_r, k)
	_rig.arm_l_pivot.rotation.x = lerp_angle(_rig.arm_l_pivot.rotation.x, target_arm_l, k)
	_rig.arm_r_pivot.rotation.x = lerp_angle(_rig.arm_r_pivot.rotation.x, target_arm_r, k)
	_rig.head_pivot.rotation.x = lerp_angle(_rig.head_pivot.rotation.x, target_head_x, k)
	_rig.cap_tail_pivot.rotation.x = lerp_angle(_rig.cap_tail_pivot.rotation.x, target_cap_x, k)
