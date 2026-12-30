@tool
extends Node3D

@export var segments: int = 3
@export var segment_length: float = 2.2
@export var seed_val: int = 1

const MeshUtilsScript = preload("res://scripts/environment/mesh_utils.gd")
const ProcTex = preload("res://scripts/environment/procedural_textures.gd")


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

	var bark_mat := ProcTex.get_bark_material()
	var plank_mat := ProcTex.get_plank_material()

	var total_len := float(segments) * segment_length
	var start_x := -total_len * 0.5
	var post_mesh: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.11, 0.085, 1.15, 6, 1, 0.0, 0.04, 4, 0.015, seed_val)
	var rail_mesh: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.06, 0.055, segment_length + 0.14, 6, 1, 0.0, 0.0, 3, 0.01, seed_val + 2)

	for i in range(segments + 1):
		var px := start_x + float(i) * segment_length
		var pmi := MeshInstance3D.new()
		pmi.mesh = post_mesh
		pmi.material_override = bark_mat
		pmi.position = Vector3(px, -0.1, 0.0)
		pmi.rotation = Vector3(sin(float(i + seed_val) * 1.9) * 0.05, 0.0, cos(float(i + seed_val) * 1.4) * 0.05)
		pmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pmi.visibility_range_end = 65.0
		root.add_child(pmi)

		if i < segments:
			for h in [0.42, 0.82]:
				var rmi := MeshInstance3D.new()
				rmi.mesh = rail_mesh
				rmi.material_override = plank_mat
				rmi.position = Vector3(px - 0.07, h, 0.0)
				rmi.rotation = Vector3(0.0, 0.0, -PI * 0.5)
				rmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				rmi.visibility_range_end = 65.0
				root.add_child(rmi)

	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shp := BoxShape3D.new()
	shp.size = Vector3(total_len + 0.2, 1.1, 0.28)
	col.shape = shp
	col.position = Vector3(0.0, 0.5, 0.0)
	body.add_child(col)
	root.add_child(body)
