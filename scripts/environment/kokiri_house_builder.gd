@tool
extends Node3D

## Cabane Kokiri réutilisable en bois et toit de feuilles/mousse.

@export var house_title: String = "Maison Kokiri"
@export_multiline var house_message: String = "Une chaleureuse maison taillée dans un tronc séculaire."
@export var roof_color: Color = Color(0.24, 0.48, 0.18, 1.0)
@export var house_scale: float = 1.0
@export var seed_offset: int = 1
@export var rebuild: bool = false:
	set(value):
		if value:
			_build()

const BARK_MAT = preload("res://materials/bark_mat.tres")
const PLANK_MAT = preload("res://materials/wood_plank_mat.tres")
const DARK_WOOD_MAT = preload("res://materials/wood_dark_mat.tres")
const WINDOW_MAT = preload("res://materials/window_glow_mat.tres")
const STONE_MAT = preload("res://materials/stone_mat.tres")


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

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = roof_color
	roof_mat.roughness = 0.88
	roof_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	# Socle en bois/écorce
	var base_mesh := MeshUtils.create_tapered_cylinder(2.75, 2.35, 0.90, 10, 2, 0.1, 0.35, 5, 0.06, seed_offset)
	_add_mesh(root, "Base", base_mesh, BARK_MAT, Vector3(0.0, -0.35, 0.0))

	# Corps circulaire chaleureux
	var wall_mesh := MeshUtils.create_tapered_cylinder(2.25, 2.48, 2.55, 10, 3, 0.05, 0.05, 4, 0.04, seed_offset + 3)
	_add_mesh(root, "Walls", wall_mesh, PLANK_MAT, Vector3(0.0, 0.48, 0.0))

	var belt_mesh := MeshUtils.create_tapered_cylinder(2.55, 2.55, 0.22, 10, 1, 0.0, 0.0, 4, 0.01, 1)
	_add_mesh(root, "Belt", belt_mesh, DARK_WOOD_MAT, Vector3(0.0, 2.95, 0.0), Vector3.ZERO, false)

	# Toit organique évasé
	var roof_mesh := MeshUtils.create_scalloped_roof(3.55, 3.15, 12, 5, 6, 0.34, 1.45)
	_add_mesh(root, "Roof", roof_mesh, roof_mat, Vector3(0.0, 2.82, 0.0))

	# Porte + seuil en pierre
	var step_mesh := MeshUtils.create_mossy_rock(Vector3(1.15, 0.35, 0.72), 3, 6, seed_offset + 7)
	_add_mesh(root, "DoorStep", step_mesh, STONE_MAT, Vector3(0.0, 0.05, 2.45), Vector3.ZERO, false)

	var door_frame := MeshUtils.create_tapered_cylinder(0.80, 0.74, 1.80, 8, 1, 0.0, 0.0, 3, 0.01, 1)
	_add_mesh(root, "DoorFrame", door_frame, DARK_WOOD_MAT, Vector3(0.0, 0.48, 1.72), Vector3.ZERO, false)
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.42, 0.23, 0.11)
	door_mat.roughness = 0.86
	var door := MeshUtils.create_tapered_cylinder(0.64, 0.60, 1.65, 8, 1, 0.0, 0.0, 3, 0.01, 2)
	_add_mesh(root, "Door", door, door_mat, Vector3(0.0, 0.50, 1.83), Vector3.ZERO, false)

	# Fenêtres lumineuses latérales
	var win_frame := MeshUtils.create_tapered_cylinder(0.48, 0.48, 0.16, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	var win_glow := MeshUtils.create_tapered_cylinder(0.37, 0.37, 0.14, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	for side in [-1.0, 1.0]:
		var ang: float = side * 1.05
		var pos := Vector3(sin(ang) * 2.28, 1.85, cos(ang) * 2.28)
		var rot := Vector3(PI * 0.5, ang, 0.0)
		_add_mesh(root, "WinFrame_%s" % str(side), win_frame, DARK_WOOD_MAT, pos, rot, false)
		_add_mesh(root, "WinGlow_%s" % str(side), win_glow, WINDOW_MAT, pos + Vector3(sin(ang), 0.0, cos(ang)) * 0.03, rot, false)

	# Collision corps cylindrique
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

	# Interaction
	var interact := Interactable.new()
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
