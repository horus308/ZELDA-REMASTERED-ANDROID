@tool
extends Node3D

## Construit un héros stylisé cartoon inspiré de la forêt Kokiri (tunique verte,
## bonnet pointu avec queue articulée, oreilles pointues, bottes cuir, ceinture,
## bouclier Kokiri rond dans le dos) avec des pivots articulés pour l'animation procédurale.

var visual_root: Node3D
var torso_pivot: Node3D
var head_pivot: Node3D
var cap_tail_pivot: Node3D
var arm_l_pivot: Node3D
var arm_r_pivot: Node3D
var leg_l_pivot: Node3D
var leg_r_pivot: Node3D


func _ready() -> void:
	_build()


func _mat(col: Color, rough: float = 0.72) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return m


func _mesh_node(parent: Node3D, node_name: String, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mi)
	return mi


func _build() -> void:
	var old := get_node_or_null("HeroRig")
	if old:
		remove_child(old)
		old.queue_free()

	var tunic_mat := _mat(Color(0.14, 0.62, 0.22), 0.76)
	var tunic_dark := _mat(Color(0.09, 0.44, 0.16), 0.80)
	var skin_mat := _mat(Color(0.96, 0.80, 0.64), 0.68)
	var hair_mat := _mat(Color(0.92, 0.76, 0.24), 0.70)
	var white_mat := _mat(Color(0.95, 0.94, 0.89), 0.78)
	var leather_mat := _mat(Color(0.42, 0.23, 0.11), 0.78)
	var belt_mat := _mat(Color(0.32, 0.17, 0.08), 0.74)
	var gold_mat := _mat(Color(0.92, 0.74, 0.20), 0.40)
	var red_mat := _mat(Color(0.76, 0.16, 0.14), 0.65)
	var eye_mat := _mat(Color(0.10, 0.24, 0.42), 0.25)

	visual_root = Node3D.new()
	visual_root.name = "HeroRig"
	add_child(visual_root)

	# Torse et jupe de tunique (le personnage regarde vers -Z ou +Z : ici +Z = avant)
	torso_pivot = Node3D.new()
	torso_pivot.name = "TorsoPivot"
	torso_pivot.position = Vector3(0.0, 0.56, 0.0)
	visual_root.add_child(torso_pivot)

	var skirt := MeshUtils.create_tapered_cylinder(0.28, 0.19, 0.30, 10, 2, 0.0, 0.03, 5, 0.01, 2)
	_mesh_node(torso_pivot, "TunicSkirt", skirt, tunic_dark, Vector3(0.0, -0.05, 0.0))

	var chest := MeshUtils.create_tapered_cylinder(0.19, 0.21, 0.42, 10, 2, 0.0, 0.0, 4, 0.01, 3)
	_mesh_node(torso_pivot, "Chest", chest, tunic_mat, Vector3(0.0, 0.20, 0.0))

	var collar := MeshUtils.create_tapered_cylinder(0.15, 0.12, 0.10, 8, 1, 0.0, 0.0, 3, 0.0, 1)
	_mesh_node(torso_pivot, "Collar", collar, white_mat, Vector3(0.0, 0.56, 0.0))

	var belt := MeshUtils.create_tapered_cylinder(0.22, 0.21, 0.08, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	_mesh_node(torso_pivot, "Belt", belt, belt_mat, Vector3(0.0, 0.19, 0.0))

	var buckle := BoxMesh.new()
	buckle.size = Vector3(0.09, 0.08, 0.05)
	_mesh_node(torso_pivot, "BeltBuckle", buckle, gold_mat, Vector3(0.0, 0.23, 0.21))

	# Bouclier Kokiri rond stylisé dans le dos (-Z)
	var shield_body := MeshUtils.create_tapered_cylinder(0.28, 0.26, 0.06, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	_mesh_node(torso_pivot, "KokiriShield", shield_body, leather_mat, Vector3(0.0, 0.36, -0.23), Vector3(-PI * 0.5, 0.0, 0.0))
	var shield_emblem := MeshUtils.create_tapered_cylinder(0.14, 0.14, 0.04, 8, 1, 0.0, 0.0, 3, 0.0, 2)
	_mesh_node(torso_pivot, "ShieldEmblem", shield_emblem, red_mat, Vector3(0.0, 0.36, -0.27), Vector3(-PI * 0.5, 0.0, 0.0))

	# Tête + cheveux + oreilles pointues + bonnet Kokiri
	head_pivot = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.63, 0.0)
	torso_pivot.add_child(head_pivot)

	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.24
	head_mesh.height = 0.46
	head_mesh.radial_segments = 12
	head_mesh.rings = 8
	_mesh_node(head_pivot, "Head", head_mesh, skin_mat, Vector3(0.0, 0.22, 0.0))

	# Yeux expressifs orientés vers +Z
	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.042
	eye_mesh.height = 0.095
	eye_mesh.radial_segments = 8
	eye_mesh.rings = 6
	for side in [-1.0, 1.0]:
		_mesh_node(head_pivot, "Eye_%s" % str(side), eye_mesh, eye_mat, Vector3(side * 0.088, 0.22, 0.205))
		var ear := MeshUtils.create_tapered_cylinder(0.055, 0.012, 0.18, 6, 1, 0.0, 0.0, 3, 0.0, 1)
		_mesh_node(head_pivot, "Ear_%s" % str(side), ear, skin_mat, Vector3(side * 0.22, 0.22, -0.02), Vector3(0.18, 0.0, -side * 1.18))

	# Frange blonde stylisée
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.255
	hair_mesh.height = 0.28
	hair_mesh.radial_segments = 10
	hair_mesh.rings = 6
	_mesh_node(head_pivot, "HairCap", hair_mesh, hair_mat, Vector3(0.0, 0.30, -0.02))

	# Bonnet pointu vert + queue animée
	var cap_brim := MeshUtils.create_tapered_cylinder(0.275, 0.23, 0.18, 10, 2, 0.0, 0.02, 4, 0.01, 2)
	_mesh_node(head_pivot, "CapBrim", cap_brim, tunic_mat, Vector3(0.0, 0.30, -0.03), Vector3(-0.22, 0.0, 0.0))

	cap_tail_pivot = Node3D.new()
	cap_tail_pivot.name = "CapTailPivot"
	cap_tail_pivot.position = Vector3(0.0, 0.44, -0.14)
	head_pivot.add_child(cap_tail_pivot)

	var cap_tail := MeshUtils.create_tapered_cylinder(0.17, 0.03, 0.46, 8, 3, 0.0, 0.0, 3, 0.01, 1)
	_mesh_node(cap_tail_pivot, "CapTail", cap_tail, tunic_mat, Vector3(0.0, 0.0, 0.0), Vector3(-1.15, 0.0, 0.0))

	# Bras articulés gauche/droite
	var arm_mesh := MeshUtils.create_tapered_cylinder(0.068, 0.056, 0.36, 7, 2, 0.0, 0.0, 3, 0.0, 1)
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.062
	hand_mesh.height = 0.12
	hand_mesh.radial_segments = 7
	hand_mesh.rings = 5

	arm_l_pivot = Node3D.new()
	arm_l_pivot.name = "ArmLeftPivot"
	arm_l_pivot.position = Vector3(-0.26, 0.54, 0.0)
	torso_pivot.add_child(arm_l_pivot)
	_mesh_node(arm_l_pivot, "ArmL", arm_mesh, tunic_mat, Vector3(0.0, -0.34, 0.0))
	_mesh_node(arm_l_pivot, "HandL", hand_mesh, skin_mat, Vector3(0.0, -0.38, 0.0))

	arm_r_pivot = Node3D.new()
	arm_r_pivot.name = "ArmRightPivot"
	arm_r_pivot.position = Vector3(0.26, 0.54, 0.0)
	torso_pivot.add_child(arm_r_pivot)
	_mesh_node(arm_r_pivot, "ArmR", arm_mesh, tunic_mat, Vector3(0.0, -0.34, 0.0))
	_mesh_node(arm_r_pivot, "HandR", hand_mesh, skin_mat, Vector3(0.0, -0.38, 0.0))

	# Jambes articulées + bottes cuir
	var leg_mesh := MeshUtils.create_tapered_cylinder(0.072, 0.082, 0.34, 7, 1, 0.0, 0.0, 3, 0.0, 1)
	var boot_mesh := MeshUtils.create_tapered_cylinder(0.085, 0.082, 0.24, 7, 1, 0.0, 0.0, 3, 0.0, 1)
	var foot_mesh := SphereMesh.new()
	foot_mesh.radius = 0.082
	foot_mesh.height = 0.14
	foot_mesh.radial_segments = 7
	foot_mesh.rings = 4

	leg_l_pivot = Node3D.new()
	leg_l_pivot.name = "LegLeftPivot"
	leg_l_pivot.position = Vector3(-0.11, 0.52, 0.0)
	visual_root.add_child(leg_l_pivot)
	_mesh_node(leg_l_pivot, "LegL", leg_mesh, white_mat, Vector3(0.0, -0.32, 0.0))
	_mesh_node(leg_l_pivot, "BootL", boot_mesh, leather_mat, Vector3(0.0, -0.50, 0.0))
	_mesh_node(leg_l_pivot, "FootL", foot_mesh, leather_mat, Vector3(0.0, -0.47, 0.06))

	leg_r_pivot = Node3D.new()
	leg_r_pivot.name = "LegRightPivot"
	leg_r_pivot.position = Vector3(0.11, 0.52, 0.0)
	visual_root.add_child(leg_r_pivot)
	_mesh_node(leg_r_pivot, "LegR", leg_mesh, white_mat, Vector3(0.0, -0.32, 0.0))
	_mesh_node(leg_r_pivot, "BootR", boot_mesh, leather_mat, Vector3(0.0, -0.50, 0.0))
	_mesh_node(leg_r_pivot, "FootR", foot_mesh, leather_mat, Vector3(0.0, -0.47, 0.06))
