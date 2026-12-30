@tool
extends Node3D

@export var rock_size: Vector3 = Vector3(1.25, 0.85, 1.15)
@export var seed_val: int = 3
@export var add_collision: bool = true

const STONE_MAT = preload("res://materials/stone_mat.tres")


func _ready() -> void:
	_build()


func _build() -> void:
	var old := get_node_or_null("Generated")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "Generated"
	add_child(root)

	var mesh := MeshUtils.create_mossy_rock(rock_size, 4, 8, seed_val)
	var mi := MeshInstance3D.new()
	mi.name = "RockMesh"
	mi.mesh = mesh
	mi.material_override = STONE_MAT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 70.0
	mi.visibility_range_end_margin = 10.0
	root.add_child(mi)

	if add_collision:
		var body := StaticBody3D.new()
		body.name = "Collision"
		body.collision_layer = 1
		body.collision_mask = 0
		var col := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = max(rock_size.x, rock_size.z) * 0.72
		col.shape = shape
		col.position = Vector3(0.0, rock_size.y * 0.35, 0.0)
		body.add_child(col)
		root.add_child(body)
