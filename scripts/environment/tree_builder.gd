@tool
extends Node3D

## Arbre géant stylisé de la forêt Kokiri avec écorce peinte moussue,
## racines contreforts et feuillage animé multi-couches optimisé pour Pixel 4a.

@export var trunk_height: float = 9.0
@export var trunk_radius: float = 1.15
@export var crown_radius: float = 4.4
@export var seed_val: int = 1
@export var cast_dynamic_shadow: bool = true
@export var rebuild: bool = false:
	set(value):
		if value:
			_build()

const MeshUtilsScript = preload("res://scripts/environment/mesh_utils.gd")
const ProcTex = preload("res://scripts/environment/procedural_textures.gd")
const FOLIAGE_MAT = preload("res://materials/foliage_mat.tres")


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

	var trunk_mesh: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(
		trunk_radius * 1.15,
		trunk_radius * 0.42,
		trunk_height,
		9,
		4,
		0.45 * (1.0 if seed_val % 2 == 0 else -1.0),
		trunk_radius * 1.15,
		5,
		0.08,
		seed_val
	)
	var trunk_mi := MeshInstance3D.new()
	trunk_mi.name = "Trunk"
	trunk_mi.mesh = trunk_mesh
	trunk_mi.material_override = bark_mat
	trunk_mi.position = Vector3(0.0, -0.45, 0.0)
	trunk_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_dynamic_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trunk_mi.visibility_range_end = 95.0
	trunk_mi.visibility_range_end_margin = 12.0
	root.add_child(trunk_mi)

	var main_crown: ArrayMesh = MeshUtilsScript.create_foliage_dome(crown_radius, crown_radius * 0.92, 4, 9, 0.24, seed_val, 0.16)
	var crown_mi := MeshInstance3D.new()
	crown_mi.name = "CrownMain"
	crown_mi.mesh = main_crown
	crown_mi.material_override = FOLIAGE_MAT
	crown_mi.position = Vector3(0.0, trunk_height * 0.72, 0.0)
	crown_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_dynamic_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown_mi.visibility_range_end = 105.0
	crown_mi.visibility_range_end_margin = 15.0
	root.add_child(crown_mi)

	for i in range(3):
		var ang: float = (float(i) / 3.0) * TAU + float(seed_val) * 0.85
		var lobe_r: float = crown_radius * (0.52 + 0.10 * float(i % 2))
		var lobe_mesh: ArrayMesh = MeshUtilsScript.create_foliage_dome(lobe_r, lobe_r * 0.88, 3, 7, 0.22, seed_val + i * 5, 0.22)
		var lobe_mi := MeshInstance3D.new()
		lobe_mi.name = "CrownLobe_%d" % i
		lobe_mi.mesh = lobe_mesh
		lobe_mi.material_override = FOLIAGE_MAT
		lobe_mi.position = Vector3(cos(ang) * crown_radius * 0.56, trunk_height * (0.64 + float(i) * 0.06), sin(ang) * crown_radius * 0.56)
		lobe_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lobe_mi.visibility_range_end = 75.0
		lobe_mi.visibility_range_end_margin = 12.0
		root.add_child(lobe_mi)

	var body := StaticBody3D.new()
	body.name = "TrunkCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = trunk_radius * 0.92
	shape.height = trunk_height * 0.8
	col.shape = shape
	col.position = Vector3(0.0, trunk_height * 0.35, 0.0)
	body.add_child(col)
	root.add_child(body)
