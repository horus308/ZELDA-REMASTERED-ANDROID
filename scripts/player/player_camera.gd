extends Node3D

## Caméra orbitale troisième personne intelligente avec évitement d'obstacles (SpringArm3D),
## support du glissement tactile Android, souris/flèches PC, recentrage et auto-alignement doux.

@export var target_path: NodePath
@export var follow_height: float = 1.55
@export var follow_smoothness: float = 12.0
@export var orbit_sensitivity_touch: float = 0.0055
@export var orbit_sensitivity_mouse: float = 0.0050
@export var key_orbit_speed: float = 2.1
@export var min_pitch_deg: float = -58.0
@export var max_pitch_deg: float = 28.0
@export var base_fov: float = 62.0
@export var roll_fov: float = 67.0
@export var auto_align_delay: float = 1.9

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var _target: Node3D
var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-18.0)
var _manual_orbit_timer: float = 0.0
var _dragging_mouse: bool = false


func _ready() -> void:
	top_level = true
	if target_path != NodePath():
		_target = get_node_or_null(target_path) as Node3D
	if _target:
		global_position = _target.global_position + Vector3(0.0, follow_height, 0.0)
		_yaw = _target.rotation.y + PI
		if _target is CollisionObject3D:
			spring_arm.add_excluded_object((_target as CollisionObject3D).get_rid())
	_apply_rotation()


func set_target(node: Node3D) -> void:
	_target = node
	if _target:
		global_position = _target.global_position + Vector3(0.0, follow_height, 0.0)
		_yaw = _target.rotation.y + PI
		if _target is CollisionObject3D:
			spring_arm.add_excluded_object((_target as CollisionObject3D).get_rid())
	_apply_rotation()


func add_orbit_delta(dx: float, dy: float, is_touch: bool = true) -> void:
	var sens := orbit_sensitivity_touch if is_touch else orbit_sensitivity_mouse
	_yaw -= dx * sens
	_pitch = clampf(_pitch - dy * sens, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
	_manual_orbit_timer = auto_align_delay
	_apply_rotation()


func reset_behind_target() -> void:
	if _target:
		_yaw = _target.rotation.y + PI
	_pitch = deg_to_rad(-18.0)
	_manual_orbit_timer = 0.0
	_apply_rotation()


func set_roll_boost(active: bool, delta: float) -> void:
	var target_fov := roll_fov if active else base_fov
	camera.fov = lerpf(camera.fov, target_fov, minf(1.0, delta * 9.0))


func get_yaw() -> float:
	return _yaw


func get_forward_xz() -> Vector3:
	return Vector3(-sin(_yaw), 0.0, -cos(_yaw)).normalized()


func get_right_xz() -> Vector3:
	return Vector3(cos(_yaw), 0.0, -sin(_yaw)).normalized()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT or mb.button_index == MOUSE_BUTTON_MIDDLE:
			_dragging_mouse = mb.pressed
	elif event is InputEventMouseMotion and _dragging_mouse:
		var mm := event as InputEventMouseMotion
		add_orbit_delta(mm.relative.x, mm.relative.y, false)
	elif event.is_action_pressed("camera_reset"):
		reset_behind_target()


func _physics_process(delta: float) -> void:
	if _target == null:
		return

	# Rotation clavier flèches pour test PC
	var key_yaw := Input.get_axis("camera_right", "camera_left")
	var key_pitch := Input.get_axis("camera_down", "camera_up")
	if absf(key_yaw) > 0.01 or absf(key_pitch) > 0.01:
		_yaw += key_yaw * key_orbit_speed * delta
		_pitch = clampf(_pitch + key_pitch * key_orbit_speed * 0.65 * delta, deg_to_rad(min_pitch_deg), deg_to_rad(max_pitch_deg))
		_manual_orbit_timer = auto_align_delay

	# Auto-alignement doux derrière le héros quand le joueur avance sans manipuler la caméra
	if _manual_orbit_timer > 0.0:
		_manual_orbit_timer -= delta
	elif _target is CharacterBody3D:
		var vel := (_target as CharacterBody3D).velocity
		var hspeed := Vector2(vel.x, vel.z).length()
		if hspeed > 2.2:
			var target_yaw := _target.rotation.y + PI
			_yaw = lerp_angle(_yaw, target_yaw, minf(1.0, delta * 1.15))

	var goal := _target.global_position + Vector3(0.0, follow_height, 0.0)
	global_position = global_position.lerp(goal, minf(1.0, delta * follow_smoothness))
	_apply_rotation()


func _apply_rotation() -> void:
	rotation = Vector3(_pitch, _yaw, 0.0)
