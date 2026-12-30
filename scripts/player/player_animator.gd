class_name PlayerAnimator
extends RefCounted

## Système d'animation procédural avancé :
## - Respiration et clignement d'yeux en Idle
## - Flexion naturelle des genoux et coudes en Marche/Course
## - Contre-rotation hanches/torse + inclinaison en virage (turn banking)
## - Physique secondaire fluide (ressort) sur la queue du bonnet à 2 segments
## - Saut avec étirement, chute équilibrée, squash-and-stretch à l'atterrissage
## - Roulade 360° dynamique et geste d'interaction

enum AnimState { IDLE, WALK, RUN, JUMP, FALL, ROLL, ACTION }

var _rig: Node
var _phase: float = 0.0
var _idle_look_time: float = 0.0
var _action_timer: float = 0.0
var _land_squash: float = 0.0
var _jump_stretch: float = 0.0
var _blink_timer: float = 3.2
var _blink_active: float = 0.0

# Ressort secondaire pour la queue du bonnet
var _cap_x: float = 0.0
var _cap_z: float = 0.0
var _cap_vx: float = 0.0
var _cap_vz: float = 0.0


func setup(rig: Node) -> void:
	_rig = rig


func trigger_jump() -> void:
	_jump_stretch = 1.0


func trigger_land() -> void:
	_land_squash = 1.0


func trigger_action() -> void:
	_action_timer = 0.40


func update(delta: float, state: int, speed_ratio: float, roll_t: float, turn_rate: float = 0.0) -> void:
	if _rig == null or _rig.torso_pivot == null:
		return

	_land_squash = maxf(0.0, _land_squash - delta * 5.0)
	_jump_stretch = maxf(0.0, _jump_stretch - delta * 4.2)
	_action_timer = maxf(0.0, _action_timer - delta)

	# Clignement périodique des yeux
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_active = 0.14
		_blink_timer = randf_range(2.6, 5.4)
	if _blink_active > 0.0:
		_blink_active = maxf(0.0, _blink_active - delta)
	var eye_scale_y := 0.12 if _blink_active > 0.0 else 1.0
	if _rig.eye_l_node != null and _rig.eye_r_node != null:
		_rig.eye_l_node.scale.y = eye_scale_y
		_rig.eye_r_node.scale.y = eye_scale_y

	# Squash & stretch global (atterrissage / décollage)
	var squash_y := 1.0 - _land_squash * 0.20 + _jump_stretch * 0.16
	var squash_xz := 1.0 + _land_squash * 0.14 - _jump_stretch * 0.09
	_rig.visual_root.scale = _rig.visual_root.scale.lerp(Vector3(squash_xz, squash_y, squash_xz), minf(1.0, delta * 20.0))

	# Inclinaison dans les virages (turn banking)
	var target_bank := clampf(turn_rate * speed_ratio * 0.065, -0.22, 0.22)
	_rig.visual_root.rotation.z = lerp_angle(_rig.visual_root.rotation.z, target_bank, minf(1.0, delta * 10.0))

	if state == AnimState.ROLL:
		_rig.visual_root.position.y = sin(roll_t * PI) * 0.36
		_rig.visual_root.rotation.x = roll_t * TAU
		_rig.torso_pivot.rotation.x = 0.42
		_rig.torso_pivot.rotation.y = 0.0
		_rig.leg_l_pivot.rotation.x = -1.25
		_rig.leg_r_pivot.rotation.x = -1.25
		_rig.knee_l_pivot.rotation.x = 1.45
		_rig.knee_r_pivot.rotation.x = 1.45
		_rig.arm_l_pivot.rotation.x = -1.05
		_rig.arm_r_pivot.rotation.x = -1.05
		_rig.forearm_l_pivot.rotation.x = -0.95
		_rig.forearm_r_pivot.rotation.x = -0.95
		_rig.cap_tail_pivot.rotation.x = 0.68
		_rig.cap_tail_tip_pivot.rotation.x = 0.45
		return

	_rig.visual_root.rotation.x = lerp_angle(_rig.visual_root.rotation.x, 0.0, minf(1.0, delta * 18.0))

	var t_root_y := 0.0
	var t_torso_bob := 0.56
	var t_torso_x := 0.0
	var t_torso_y := 0.0
	var t_head_x := 0.0
	var t_head_y := 0.0
	var t_leg_l := 0.0
	var t_leg_r := 0.0
	var t_knee_l := 0.0
	var t_knee_r := 0.0
	var t_arm_l := 0.0
	var t_arm_r := 0.0
	var t_elb_l := -0.18
	var t_elb_r := -0.18
	var cap_goal_x := 0.0
	var cap_goal_z := clampf(-turn_rate * 0.14, -0.45, 0.45)

	match state:
		AnimState.IDLE:
			_phase += delta * 2.1
			_idle_look_time += delta
			t_torso_bob = 0.56 + sin(_phase) * 0.020
			t_torso_x = sin(_phase) * 0.025
			t_head_y = sin(_idle_look_time * 0.65) * 0.16
			t_head_x = -sin(_phase) * 0.02
			t_arm_l = 0.05 + sin(_phase) * 0.035
			t_arm_r = -0.05 - sin(_phase) * 0.035
			t_elb_l = -0.22
			t_elb_r = -0.22
			t_knee_l = 0.04
			t_knee_r = 0.04
			cap_goal_x = sin(_phase * 1.1) * 0.09
		AnimState.WALK:
			_phase += delta * lerpf(6.8, 9.8, speed_ratio)
			var s := sin(_phase)
			var c := cos(_phase)
			var amp := lerpf(0.38, 0.64, speed_ratio)
			t_torso_bob = 0.56 + absf(s) * 0.048
			t_torso_x = 0.11 * speed_ratio
			t_torso_y = -s * 0.11 * speed_ratio
			t_head_y = s * 0.07 * speed_ratio
			t_leg_l = s * amp
			t_leg_r = -s * amp
			# Flexion du genou quand la jambe est levée/arrière
			t_knee_l = maxf(0.0, c) * 0.55 * speed_ratio + 0.08
			t_knee_r = maxf(0.0, -c) * 0.55 * speed_ratio + 0.08
			t_arm_l = -s * amp * 0.85
			t_arm_r = s * amp * 0.85
			t_elb_l = -0.25 - maxf(0.0, -s) * 0.42
			t_elb_r = -0.25 - maxf(0.0, s) * 0.42
			cap_goal_x = 0.22 + absf(s) * 0.12
		AnimState.RUN:
			_phase += delta * 13.8
			var sr := sin(_phase)
			var cr := cos(_phase)
			t_torso_bob = 0.56 + absf(sr) * 0.095
			t_torso_x = 0.28
			t_torso_y = -sr * 0.20
			t_head_y = sr * 0.12
			t_head_x = -0.14
			t_leg_l = sr * 0.96
			t_leg_r = -sr * 0.96
			t_knee_l = maxf(0.0, cr) * 0.95 + 0.16
			t_knee_r = maxf(0.0, -cr) * 0.95 + 0.16
			t_arm_l = -sr * 1.02
			t_arm_r = sr * 1.02
			t_elb_l = -0.68 - maxf(0.0, -sr) * 0.48
			t_elb_r = -0.68 - maxf(0.0, sr) * 0.48
			cap_goal_x = 0.46 + sin(_phase * 2.0) * 0.18
		AnimState.JUMP:
			t_root_y = 0.08
			t_torso_x = -0.10
			t_leg_l = -0.58
			t_leg_r = 0.35
			t_knee_l = 0.78
			t_knee_r = 0.25
			t_arm_l = -0.95
			t_arm_r = -0.95
			t_elb_l = -0.55
			t_elb_r = -0.55
			cap_goal_x = -0.22
		AnimState.FALL:
			_phase += delta * 7.5
			t_torso_x = 0.14
			t_leg_l = -0.24 + sin(_phase) * 0.12
			t_leg_r = 0.20 - sin(_phase) * 0.12
			t_knee_l = 0.38
			t_knee_r = 0.48
			t_arm_l = -1.35 + sin(_phase * 1.2) * 0.12
			t_arm_r = -1.35 - sin(_phase * 1.2) * 0.12
			t_elb_l = -0.35
			t_elb_r = -0.35
			cap_goal_x = -0.52

	if _action_timer > 0.0:
		t_arm_r = -1.18
		t_elb_r = -0.28
		t_torso_x += 0.14
		t_head_x += 0.12

	# Ressort secondaire sur la queue du bonnet
	var stiffness := 34.0
	var damping := 7.2
	_cap_vx += ((cap_goal_x - _cap_x) * stiffness - _cap_vx * damping) * delta
	_cap_vz += ((cap_goal_z - _cap_z) * stiffness - _cap_vz * damping) * delta
	_cap_x += _cap_vx * delta
	_cap_z += _cap_vz * delta

	var k := minf(1.0, delta * 15.0)
	_rig.visual_root.position.y = lerpf(_rig.visual_root.position.y, t_root_y, k)
	_rig.torso_pivot.position.y = lerpf(_rig.torso_pivot.position.y, t_torso_bob, k)
	_rig.torso_pivot.rotation.x = lerp_angle(_rig.torso_pivot.rotation.x, t_torso_x, k)
	_rig.torso_pivot.rotation.y = lerp_angle(_rig.torso_pivot.rotation.y, t_torso_y, k)
	_rig.head_pivot.rotation.x = lerp_angle(_rig.head_pivot.rotation.x, t_head_x, k)
	_rig.head_pivot.rotation.y = lerp_angle(_rig.head_pivot.rotation.y, t_head_y, k)
	_rig.leg_l_pivot.rotation.x = lerp_angle(_rig.leg_l_pivot.rotation.x, t_leg_l, k)
	_rig.leg_r_pivot.rotation.x = lerp_angle(_rig.leg_r_pivot.rotation.x, t_leg_r, k)
	_rig.knee_l_pivot.rotation.x = lerp_angle(_rig.knee_l_pivot.rotation.x, t_knee_l, k)
	_rig.knee_r_pivot.rotation.x = lerp_angle(_rig.knee_r_pivot.rotation.x, t_knee_r, k)
	_rig.arm_l_pivot.rotation.x = lerp_angle(_rig.arm_l_pivot.rotation.x, t_arm_l, k)
	_rig.arm_r_pivot.rotation.x = lerp_angle(_rig.arm_r_pivot.rotation.x, t_arm_r, k)
	_rig.forearm_l_pivot.rotation.x = lerp_angle(_rig.forearm_l_pivot.rotation.x, t_elb_l, k)
	_rig.forearm_r_pivot.rotation.x = lerp_angle(_rig.forearm_r_pivot.rotation.x, t_elb_r, k)
	_rig.cap_tail_pivot.rotation.x = _cap_x
	_rig.cap_tail_pivot.rotation.z = _cap_z
	_rig.cap_tail_tip_pivot.rotation.x = _cap_x * 0.72 + sin(_phase * 1.4) * 0.06
	_rig.cap_tail_tip_pivot.rotation.z = _cap_z * 0.85
