@tool
extends Node3D

## Escalier en rondins et planches reliant les différentes terrasses de la forêt Kokiri.
## Utilise un collider incliné lisse pour éviter tout accrochage du personnage.

@export var step_count: int = 8
@export var width: float = 2.6
@export var total_height: float = 2.0
@export var total_depth: float = 4.2

const PLANK_MAT = preload("res://materials/wood_plank_mat.tres")
const DARK_WOOD_MAT = preload("res://materials/wood_dark_mat.tres")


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

	var tread_depth := total_depth / float(step_count)
	for i in range(step_count):
		var t := (float(i) + 0.5) / float(step_count)
		var tread := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(width, 0.20, tread_depth + 0.14)
		tread.mesh = bm
		tread.material_override = PLANK_MAT
		tread.position = Vector3(0.0, t * total_height - 0.08, (t - 0.5) * total_depth)
		tread.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tread.visibility_range_end = 70.0
		root.add_child(tread)

	var ramp_len := sqrt(total_height * total_height + total_depth * total_depth)
	var pitch := atan2(total_height, total_depth)
	var stringer_mesh := MeshUtils.create_tapered_cylinder(0.14, 0.14, ramp_len + 0.25, 6, 1, 0.0, 0.0, 3, 0.01, 2)
	for side in [-1.0, 1.0]:
		var smi := MeshInstance3D.new()
		smi.mesh = stringer_mesh
		smi.material_override = DARK_WOOD_MAT
		smi.position = Vector3(side * (width * 0.5 + 0.08), -0.05, -total_depth * 0.5)
		smi.rotation = Vector3(PI * 0.5 - pitch, 0.0, 0.0)
		smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(smi)

	var body := StaticBody3D.new()
	body.name = "SlopeCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(width + 0.1, 0.30, ramp_len + 0.45)
	col.shape = shp
	col.position = Vector3(0.0, total_height * 0.5 - 0.14, 0.0)
	col.rotation = Vector3(-pitch, 0.0, 0.0)
	body.add_child(col)
	root.add_child(body)
