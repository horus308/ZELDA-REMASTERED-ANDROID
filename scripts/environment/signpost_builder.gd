@tool
extends Node3D

@export var sign_title: String = "Panneau de la clairière"
@export_multiline var sign_message: String = "Bienvenue dans la Forêt Kokiri !\nMontez au nord vers les maisons de bois ou suivez le ruisseau scintillant."

const MeshUtilsScript = preload("res://scripts/environment/mesh_utils.gd")
const InteractableScript = preload("res://scripts/environment/interactable.gd")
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

	var post := MeshInstance3D.new()
	post.mesh = MeshUtilsScript.create_tapered_cylinder(0.10, 0.08, 1.35, 6, 1, 0.0, 0.04, 3, 0.01, 5)
	post.material_override = ProcTex.get_bark_material()
	post.position = Vector3(0.0, -0.05, 0.0)
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(post)

	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.12, 0.58, 0.10)
	board.mesh = bm
	board.material_override = ProcTex.get_plank_material()
	board.position = Vector3(0.0, 1.12, 0.06)
	board.rotation = Vector3(-0.08, 0.0, 0.04)
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(board)

	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 0.25
	shp.height = 1.35
	col.shape = shp
	col.position = Vector3(0.0, 0.65, 0.0)
	body.add_child(col)
	root.add_child(body)

	var interact: Area3D = InteractableScript.new()
	interact.name = "SignInteractable"
	interact.prompt_text = "Lire"
	interact.title_text = sign_title
	interact.message_text = sign_message
	interact.position = Vector3(0.0, 0.9, 0.3)
	var ic := CollisionShape3D.new()
	var ishp := SphereShape3D.new()
	ishp.radius = 1.5
	ic.shape = ishp
	interact.add_child(ic)
	root.add_child(interact)
