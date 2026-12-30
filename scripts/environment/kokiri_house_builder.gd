@tool
extends Node3D

## Cabane Kokiri réutilisable avec textures procédurales peintes.

@export var house_title: String = "Maison Kokiri"
@export_multiline var house_message: String = "Une chaleureuse maison taillée dans un tronc séculaire."
@export var roof_color: Color = Color(0.24, 0.48, 0.18, 1.0)
@export var house_scale: float = 1.0
@export var seed_offset: int = 1
@export var rebuild: bool = false:
	set(value):
		if value:
			_build()

const MeshUtilsScript = preload("res://scripts/environment/mesh_utils.gd")
const InteractableScript = preload("res://scripts/environment/interactable.gd")
const ProcTex = preload("res://scripts/environment/procedural_textures.gd")
const WINDOW_MAT = preload("res://materials/window_glow_mat.tres")


func _ready() -> void:
	_build()


func _clear() -> void:
	var old := get_node_or_null("Generated")
	if old:
		remove_child(old)
		old.queue_free()


func _add_mesh(parent: Node3D, node_name: String, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 80.0
	mi.visibility_range_end_margin = 10.0
	parent.add_child(mi)


func _build() -> void:
	_clear()
	var root := Node3D.new()
	root.name = "Generated"
	root.scale = Vector3.ONE * house_scale
	add_child(root)

	var bark_mat := ProcTex.get_bark_material()
	var plank_mat := ProcTex.get_plank_material()
	var dark_wood_mat := ProcTex.get_dark_wood_material()
	var roof_mat := ProcTex.get_roof_shingle_material(roof_color)
	var door_mat := ProcTex.get_door_material()
	var stone_mat := ProcTex.get_stone_material()

	var base_mesh: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(2.75, 2.35, 0.90, 10, 2, 0.1, 0.35, 5, 0.06, seed_offset)
	_add_mesh(root, "Base", base_mesh, bark_mat, Vector3(0.0, -0.35, 0.0))

	var wall_mesh: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(2.25, 2.48, 2.55, 10, 3, 0.05, 0.05, 4, 0.04, seed_offset + 3)
	_add_mesh(root, "Walls", wall_mesh, plank_mat, Vector3(0.0, 0.48, 0.0))

	var belt_mesh: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(2.55, 2.55, 0.22, 10, 1, 0.0, 0.0, 4, 0.01, 1)
	_add_mesh(root, "Belt", belt_mesh, dark_wood_mat, Vector3(0.0, 2.95, 0.0), Vector3.ZERO, false)

	var roof_mesh: ArrayMesh = MeshUtilsScript.create_scalloped_roof(3.55, 3.15, 12, 5, 6, 0.34, 1.45)
	_add_mesh(root, "Roof", roof_mesh, roof_mat, Vector3(0.0, 2.82, 0.0))

	var step_mesh: ArrayMesh = MeshUtilsScript.create_mossy_rock(Vector3(1.15, 0.35, 0.72), 3, 6, seed_offset + 7)
	_add_mesh(root, "DoorStep", step_mesh, stone_mat, Vector3(0.0, 0.05, 2.45), Vector3.ZERO, false)

	var door_frame: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.80, 0.74, 1.80, 8, 1, 0.0, 0.0, 3, 0.01, 1)
	_add_mesh(root, "DoorFrame", door_frame, dark_wood_mat, Vector3(0.0, 0.48, 1.72), Vector3.ZERO, false)
	var door: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.64, 0.60, 1.65, 8, 1, 0.0, 0.0, 3, 0.01, 2)
	_add_mesh(root, "Door", door, door_mat, Vector3(0.0, 0.50, 1.83), Vector3.ZERO, false)

	var win_frame: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.48, 0.48, 0.16, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	var win_glow: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.37, 0.37, 0.14, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	for side in [-1.0, 1.0]:
		var s_tag := "L" if side < 0.0 else "R"
		var ang: float = side * 1.05
		var pos := Vector3(sin(ang) * 2.28, 1.85, cos(ang) * 2.28)
		var rot := Vector3(PI * 0.5, ang, 0.0)
		_add_mesh(root, "WinFrame_%s" % s_tag, win_frame, dark_wood_mat, pos, rot, false)
		_add_mesh(root, "WinGlow_%s" % s_tag, win_glow, WINDOW_MAT, pos + Vector3(sin(ang), 0.0, cos(ang)) * 0.03, rot, false)

	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 2.40
	shape.height = 3.8
	col.shape = shape
	col.position = Vector3(0.0, 1.8, 0.0)
	body.add_child(col)
	root.add_child(body)

	var interact: Area3D = InteractableScript.new()
	interact.name = "DoorInteractable"
	interact.prompt_text = "Frapper"
	interact.title_text = house_title
	interact.message_text = house_message
	interact.position = Vector3(0.0, 1.15, 2.85)
	var ic := CollisionShape3D.new()
	var ishp := SphereShape3D.new()
	ishp.radius = 1.4
	ic.shape = ishp
	interact.add_child(ic)
	root.add_child(interact)
