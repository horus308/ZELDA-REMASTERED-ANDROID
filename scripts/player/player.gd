extends CharacterBody3D

## Contrôleur troisième personne complet :
## Marche, Course (joystick analogique ou clavier), Saut (coyote time + jump buffer),
## Roulade 360° avec poussière, Collisions physiques et Action contextuelle.

signal prompt_changed(text: String)
signal interaction_opened(title: String, message: String)

@export var walk_speed: float = 3.8
@export var run_speed: float = 7.4
@export var roll_speed: float = 11.2
@export var roll_duration: float = 0.44
@export var roll_cooldown: float = 0.25
@export var jump_velocity: float = 8.4
@export var acceleration: float = 28.0
@export var deceleration: float = 24.0
@export var air_control: float = 10.0
@export var turn_speed: float = 11.5
@export var coyote_time: float = 0.12
@export var jump_buffer_time: float = 0.12

const AnimatorScript = preload("res://scripts/player/player_animator.gd")
const InteractableScript = preload("res://scripts/environment/interactable.gd")

@onready var mesh_rig: Node3D = $MeshRig
@onready var camera_rig: Node3D = $CameraRig
@onready var interact_sensor: Area3D = $InteractSensor
@onready var dust_particles: CPUParticles3D = $DustPuff

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 20.0)
var _animator = AnimatorScript.new()
var _prev_yaw: float = 0.0

var _virtual_move: Vector2 = Vector2.ZERO
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true

var _is_rolling: bool = false
var _roll_timer: float = 0.0
var _roll_cd_timer: float = 0.0
var _roll_dir: Vector3 = Vector3.FORWARD

var _nearby_interactables: Array[Area3D] = []
var _active_interactable: Area3D = null


func _ready() -> void:
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(50.0)
	_prev_yaw = rotation.y
	_animator.setup(mesh_rig)
	if camera_rig.has_method("set_target"):
		camera_rig.set_target(self)

	interact_sensor.area_entered.connect(_on_interact_area_entered)
	interact_sensor.area_exited.connect(_on_interact_area_exited)


func set_virtual_move(vec: Vector2) -> void:
	_virtual_move = vec.limit_length(1.0)


func trigger_jump() -> void:
	_jump_buffer_timer = jump_buffer_time


func trigger_roll() -> void:
	if _is_rolling or _roll_cd_timer > 0.0 or not is_on_floor():
		return
	var move_dir := _compute_world_move_dir()
	if move_dir.length_squared() > 0.01:
		_roll_dir = move_dir.normalized()
	else:
		_roll_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y)).normalized()
	rotation.y = atan2(_roll_dir.x, _roll_dir.z)
	_is_rolling = true
	_roll_timer = 0.0
	_emit_dust()


func trigger_action() -> void:
	_animator.trigger_action()
	if _active_interactable != null and _active_interactable.can_interact():
		_active_interactable.trigger_interaction(self)
		interaction_opened.emit(_active_interactable.title_text, _active_interactable.message_text)


func add_camera_orbit(dx: float, dy: float) -> void:
	if camera_rig.has_method("add_orbit_delta"):
		camera_rig.add_orbit_delta(dx, dy, true)


func reset_camera() -> void:
	if camera_rig.has_method("reset_behind_target"):
		camera_rig.reset_behind_target()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("jump"):
		trigger_jump()
	elif event.is_action_pressed("roll"):
		trigger_roll()
	elif event.is_action_pressed("action"):
		trigger_action()


func _get_input_vector() -> Vector2:
	var kb := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if _virtual_move.length_squared() > kb.length_squared():
		return _virtual_move
	return kb


func _compute_world_move_dir() -> Vector3:
	var inp := _get_input_vector()
	if inp.length_squared() < 0.0025:
		return Vector3.ZERO
	var fwd: Vector3 = camera_rig.get_forward_xz()
	var rgt: Vector3 = camera_rig.get_right_xz()
	return (fwd * -inp.y + rgt * inp.x)


func _physics_process(delta: float) -> void:
	_coyote_timer = coyote_time if is_on_floor() else maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)
	_roll_cd_timer = maxf(0.0, _roll_cd_timer - delta)

	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	# Saut avec coyote time + jump buffer
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not _is_rolling:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
		_animator.trigger_jump()
		_emit_dust()

	var move_vec := _compute_world_move_dir()
	var mag := minf(1.0, move_vec.length())

	if _is_rolling:
		_roll_timer += delta
		var speed_curve := lerpf(roll_speed, walk_speed * 0.85, _roll_timer / roll_duration)
		velocity.x = _roll_dir.x * speed_curve
		velocity.z = _roll_dir.z * speed_curve
		if _roll_timer >= roll_duration:
			_is_rolling = false
			_roll_cd_timer = roll_cooldown
	else:
		var want_sprint := Input.is_action_pressed("sprint") or mag > 0.62
		var target_speed := lerpf(walk_speed, run_speed, mag) if want_sprint else walk_speed * mag
		var target_vel := move_vec.normalized() * target_speed if mag > 0.05 else Vector3.ZERO
		var accel := acceleration if mag > 0.05 else deceleration
		if not is_on_floor():
			accel = air_control

		velocity.x = move_toward(velocity.x, target_vel.x, accel * delta)
		velocity.z = move_toward(velocity.z, target_vel.z, accel * delta)

		if mag > 0.08:
			var target_yaw := atan2(move_vec.x, move_vec.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * turn_speed))

	move_and_slide()

	if is_on_floor() and not _was_on_floor:
		_animator.trigger_land()
		_emit_dust()
	_was_on_floor = is_on_floor()

	if camera_rig.has_method("set_roll_boost"):
		camera_rig.set_roll_boost(_is_rolling, delta)

	# Vitesse de rotation pour l'inclinaison naturelle dans les virages et le bonnet
	var yaw_diff := wrapf(rotation.y - _prev_yaw, -PI, PI)
	var turn_rate := yaw_diff / maxf(delta, 0.001)
	_prev_yaw = rotation.y

	# Mise à jour de l'état d'animation procédurale
	var hspeed := Vector2(velocity.x, velocity.z).length()
	var anim_state: int = AnimatorScript.AnimState.IDLE
	if _is_rolling:
		anim_state = AnimatorScript.AnimState.ROLL
	elif not is_on_floor():
		anim_state = AnimatorScript.AnimState.JUMP if velocity.y > 0.1 else AnimatorScript.AnimState.FALL
	elif hspeed > run_speed * 0.66:
		anim_state = AnimatorScript.AnimState.RUN
	elif hspeed > 0.35:
		anim_state = AnimatorScript.AnimState.WALK

	_animator.update(delta, anim_state, clampf(hspeed / run_speed, 0.0, 1.0), clampf(_roll_timer / roll_duration, 0.0, 1.0), turn_rate)

	# Sécurité anti-chute hors de la carte
	if global_position.y < -12.0:
		global_position = Vector3(-10.55, 3.1, 8.86)
		velocity = Vector3.ZERO


func _emit_dust() -> void:
	if dust_particles:
		dust_particles.restart()
		dust_particles.emitting = true


func _refresh_active_interactable() -> void:
	var best: Area3D = null
	var best_d := 9999.0
	for it in _nearby_interactables:
		if is_instance_valid(it) and it.has_method("can_interact") and it.can_interact():
			var d := global_position.distance_squared_to(it.global_position)
			if d < best_d:
				best_d = d
				best = it
	if best != _active_interactable:
		_active_interactable = best
		prompt_changed.emit(best.prompt_text if best != null else "")


func _on_interact_area_entered(area: Area3D) -> void:
	if area.is_in_group("interactables") or area.get_script() == InteractableScript:
		_nearby_interactables.append(area)
		_refresh_active_interactable()


func _on_interact_area_exited(area: Area3D) -> void:
	if area in _nearby_interactables:
		_nearby_interactables.erase(area)
		_refresh_active_interactable()
