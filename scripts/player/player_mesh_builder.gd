@tool
extends Node3D

## Héros stylisé cartoon inspiré de la forêt Kokiri avec rig articulé avancé :
## - Pivots épaules/coudes, hanches/genoux, torse, tête, yeux clignotants
## - Queue de bonnet pointu à 2 segments pour animation secondaire fluide
## - Bouclier Kokiri rond avec bordure dorée, bandoulière et bottes cuir

const MeshUtilsScript = preload("res://scripts/environment/mesh_utils.gd")
const ProcTex = preload("res://scripts/environment/procedural_textures.gd")

var visual_root: Node3D
var torso_pivot: Node3D
var head_pivot: Node3D
var cap_tail_pivot: Node3D
var cap_tail_tip_pivot: Node3D
var arm_l_pivot: Node3D
var arm_r_pivot: Node3D
var forearm_l_pivot: Node3D
var forearm_r_pivot: Node3D
var leg_l_pivot: Node3D
var leg_r_pivot: Node3D
var knee_l_pivot: Node3D
var knee_r_pivot: Node3D
var eye_l_node: MeshInstance3D
var eye_r_node: MeshInstance3D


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

	var tunic_mat := _mat(Color(0.14, 0.64, 0.22), 0.76)
	var tunic_dark := _mat(Color(0.09, 0.45, 0.16), 0.80)
	var skin_mat := _mat(Color(0.96, 0.80, 0.64), 0.66)
	var hair_mat := _mat(Color(0.94, 0.78, 0.24), 0.68)
	var white_mat := _mat(Color(0.95, 0.94, 0.89), 0.78)
	var leather_mat := _mat(Color(0.42, 0.23, 0.11), 0.76)
	var belt_mat := _mat(Color(0.30, 0.16, 0.07), 0.74)
	var gold_mat := _mat(Color(0.94, 0.76, 0.20), 0.36)
	var red_mat := _mat(Color(0.78, 0.17, 0.14), 0.62)
	var eye_mat := _mat(Color(0.10, 0.24, 0.45), 0.22)
	var wood_shield_mat := ProcTex.get_plank_material()

	visual_root = Node3D.new()
	visual_root.name = "HeroRig"
	add_child(visual_root)

	# Torse et jupe de tunique (avant = +Z)
	torso_pivot = Node3D.new()
	torso_pivot.name = "TorsoPivot"
	torso_pivot.position = Vector3(0.0, 0.56, 0.0)
	visual_root.add_child(torso_pivot)

	var skirt: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.29, 0.19, 0.31, 10, 2, 0.0, 0.03, 5, 0.01, 2)
	_mesh_node(torso_pivot, "TunicSkirt", skirt, tunic_dark, Vector3(0.0, -0.05, 0.0))

	var chest: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.19, 0.22, 0.43, 10, 2, 0.0, 0.0, 4, 0.01, 3)
	_mesh_node(torso_pivot, "Chest", chest, tunic_mat, Vector3(0.0, 0.20, 0.0))

	var collar: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.15, 0.12, 0.10, 8, 1, 0.0, 0.0, 3, 0.0, 1)
	_mesh_node(torso_pivot, "Collar", collar, white_mat, Vector3(0.0, 0.56, 0.0))

	var belt: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.22, 0.21, 0.08, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	_mesh_node(torso_pivot, "Belt", belt, belt_mat, Vector3(0.0, 0.19, 0.0))

	var buckle := BoxMesh.new()
	buckle.size = Vector3(0.095, 0.08, 0.05)
	_mesh_node(torso_pivot, "BeltBuckle", buckle, gold_mat, Vector3(0.0, 0.23, 0.215))

	# Bandoulière diagonale sur le torse
	var strap := BoxMesh.new()
	strap.size = Vector3(0.065, 0.48, 0.42)
	_mesh_node(torso_pivot, "BaldricStrap", strap, leather_mat, Vector3(0.0, 0.42, 0.0), Vector3(0.0, 0.0, 0.58))

	# Bouclier Kokiri rond texturé dans le dos (-Z)
	var shield_rim: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.30, 0.30, 0.05, 12, 1, 0.0, 0.0, 3, 0.0, 1)
	_mesh_node(torso_pivot, "KokiriShieldRim", shield_rim, gold_mat, Vector3(0.0, 0.38, -0.225), Vector3(-PI * 0.5, 0.0, 0.0))
	var shield_body: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.27, 0.26, 0.065, 12, 1, 0.0, 0.0, 3, 0.0, 1)
	_mesh_node(torso_pivot, "KokiriShield", shield_body, wood_shield_mat, Vector3(0.0, 0.38, -0.235), Vector3(-PI * 0.5, 0.0, 0.0))
	var shield_emblem: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.13, 0.13, 0.04, 10, 1, 0.0, 0.0, 3, 0.0, 2)
	_mesh_node(torso_pivot, "ShieldEmblem", shield_emblem, red_mat, Vector3(0.0, 0.38, -0.28), Vector3(-PI * 0.5, 0.0, 0.0))

	# Tête + visage expressif + oreilles pointues + bonnet à 2 segments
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

	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.032
	nose_mesh.height = 0.055
	nose_mesh.radial_segments = 6
	nose_mesh.rings = 4
	_mesh_node(head_pivot, "Nose", nose_mesh, skin_mat, Vector3(0.0, 0.18, 0.235))

	var eye_mesh := SphereMesh.new()
	eye_mesh.radius = 0.042
	eye_mesh.height = 0.095
	eye_mesh.radial_segments = 8
	eye_mesh.rings = 6
	eye_l_node = _mesh_node(head_pivot, "EyeL", eye_mesh, eye_mat, Vector3(-0.088, 0.225, 0.205))
	eye_r_node = _mesh_node(head_pivot, "EyeR", eye_mesh, eye_mat, Vector3(0.088, 0.225, 0.205))

	var brow_mesh := BoxMesh.new()
	brow_mesh.size = Vector3(0.085, 0.02, 0.03)
	for side in [-1.0, 1.0]:
		var s_tag := "L" if side < 0.0 else "R"
		_mesh_node(head_pivot, "Brow_%s" % s_tag, brow_mesh, hair_mat, Vector3(side * 0.09, 0.29, 0.205), Vector3(0.0, 0.0, side * 0.14))
		var ear: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.055, 0.012, 0.19, 6, 1, 0.0, 0.0, 3, 0.0, 1)
		_mesh_node(head_pivot, "Ear_%s" % s_tag, ear, skin_mat, Vector3(side * 0.22, 0.22, -0.02), Vector3(0.18, 0.0, -side * 1.18))

	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.258
	hair_mesh.height = 0.29
	hair_mesh.radial_segments = 10
	hair_mesh.rings = 6
	_mesh_node(head_pivot, "HairCap", hair_mesh, hair_mat, Vector3(0.0, 0.30, -0.02))

	var cap_brim: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.28, 0.23, 0.18, 10, 2, 0.0, 0.02, 4, 0.01, 2)
	_mesh_node(head_pivot, "CapBrim", cap_brim, tunic_mat, Vector3(0.0, 0.30, -0.03), Vector3(-0.22, 0.0, 0.0))

	# Bonnet pointu articulé en 2 segments (base + pointe) pour balancement secondaire fluide
	cap_tail_pivot = Node3D.new()
	cap_tail_pivot.name = "CapTailPivot"
	cap_tail_pivot.position = Vector3(0.0, 0.44, -0.14)
	head_pivot.add_child(cap_tail_pivot)
	var cap_seg1: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.17, 0.095, 0.26, 8, 2, 0.0, 0.0, 3, 0.01, 1)
	_mesh_node(cap_tail_pivot, "CapTailBase", cap_seg1, tunic_mat, Vector3.ZERO, Vector3(-1.05, 0.0, 0.0))

	cap_tail_tip_pivot = Node3D.new()
	cap_tail_tip_pivot.name = "CapTailTipPivot"
	cap_tail_tip_pivot.position = Vector3(0.0, 0.125, -0.22)
	cap_tail_pivot.add_child(cap_tail_tip_pivot)
	var cap_seg2: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.095, 0.022, 0.26, 7, 2, 0.0, 0.0, 3, 0.01, 2)
	_mesh_node(cap_tail_tip_pivot, "CapTailTip", cap_seg2, tunic_mat, Vector3.ZERO, Vector3(-1.35, 0.0, 0.0))

	# Bras articulés (épaule + coude)
	var upper_arm: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.068, 0.060, 0.19, 7, 1, 0.0, 0.0, 3, 0.0, 1)
	var lower_arm: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.058, 0.050, 0.19, 7, 1, 0.0, 0.0, 3, 0.0, 1)
	var hand_mesh := SphereMesh.new()
	hand_mesh.radius = 0.060
	hand_mesh.height = 0.115
	hand_mesh.radial_segments = 7
	hand_mesh.rings = 5

	arm_l_pivot = Node3D.new()
	arm_l_pivot.name = "ArmLeftPivot"
	arm_l_pivot.position = Vector3(-0.265, 0.54, 0.0)
	torso_pivot.add_child(arm_l_pivot)
	_mesh_node(arm_l_pivot, "UpperArmL", upper_arm, tunic_mat, Vector3(0.0, -0.18, 0.0))
	forearm_l_pivot = Node3D.new()
	forearm_l_pivot.name = "ForearmLeftPivot"
	forearm_l_pivot.position = Vector3(0.0, -0.18, 0.0)
	arm_l_pivot.add_child(forearm_l_pivot)
	_mesh_node(forearm_l_pivot, "LowerArmL", lower_arm, leather_mat, Vector3(0.0, -0.18, 0.0))
	_mesh_node(forearm_l_pivot, "HandL", hand_mesh, skin_mat, Vector3(0.0, -0.21, 0.0))

	arm_r_pivot = Node3D.new()
	arm_r_pivot.name = "ArmRightPivot"
	arm_r_pivot.position = Vector3(0.265, 0.54, 0.0)
	torso_pivot.add_child(arm_r_pivot)
	_mesh_node(arm_r_pivot, "UpperArmR", upper_arm, tunic_mat, Vector3(0.0, -0.18, 0.0))
	forearm_r_pivot = Node3D.new()
	forearm_r_pivot.name = "ForearmRightPivot"
	forearm_r_pivot.position = Vector3(0.0, -0.18, 0.0)
	arm_r_pivot.add_child(forearm_r_pivot)
	_mesh_node(forearm_r_pivot, "LowerArmR", lower_arm, leather_mat, Vector3(0.0, -0.18, 0.0))
	_mesh_node(forearm_r_pivot, "HandR", hand_mesh, skin_mat, Vector3(0.0, -0.21, 0.0))

	# Jambes articulées (hanche + genou + botte)
	var thigh_mesh: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.078, 0.082, 0.27, 7, 1, 0.0, 0.0, 3, 0.0, 1)
	var calf_mesh: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.085, 0.078, 0.26, 7, 1, 0.0, 0.0, 3, 0.0, 1)
	var boot_cuff: ArrayMesh = MeshUtilsScript.create_tapered_cylinder(0.092, 0.092, 0.06, 8, 1, 0.0, 0.0, 3, 0.0, 2)
	var foot_mesh := SphereMesh.new()
	foot_mesh.radius = 0.084
	foot_mesh.height = 0.14
	foot_mesh.radial_segments = 7
	foot_mesh.rings = 4

	leg_l_pivot = Node3D.new()
	leg_l_pivot.name = "LegLeftPivot"
	leg_l_pivot.position = Vector3(-0.115, 0.52, 0.0)
	visual_root.add_child(leg_l_pivot)
	_mesh_node(leg_l_pivot, "ThighL", thigh_mesh, white_mat, Vector3(0.0, -0.26, 0.0))
	knee_l_pivot = Node3D.new()
	knee_l_pivot.name = "KneeLeftPivot"
	knee_l_pivot.position = Vector3(0.0, -0.26, 0.0)
	leg_l_pivot.add_child(knee_l_pivot)
	_mesh_node(knee_l_pivot, "CalfL", calf_mesh, leather_mat, Vector3(0.0, -0.24, 0.0))
	_mesh_node(knee_l_pivot, "CuffL", boot_cuff, leather_mat, Vector3(0.0, -0.04, 0.0))
	_mesh_node(knee_l_pivot, "FootL", foot_mesh, leather_mat, Vector3(0.0, -0.22, 0.065))

	leg_r_pivot = Node3D.new()
	leg_r_pivot.name = "LegRightPivot"
	leg_r_pivot.position = Vector3(0.115, 0.52, 0.0)
	visual_root.add_child(leg_r_pivot)
	_mesh_node(leg_r_pivot, "ThighR", thigh_mesh, white_mat, Vector3(0.0, -0.26, 0.0))
	knee_r_pivot = Node3D.new()
	knee_r_pivot.name = "KneeRightPivot"
	knee_r_pivot.position = Vector3(0.0, -0.26, 0.0)
	leg_r_pivot.add_child(knee_r_pivot)
	_mesh_node(knee_r_pivot, "CalfR", calf_mesh, leather_mat, Vector3(0.0, -0.24, 0.0))
	_mesh_node(knee_r_pivot, "CuffR", boot_cuff, leather_mat, Vector3(0.0, -0.04, 0.0))
	_mesh_node(knee_r_pivot, "FootR", foot_mesh, leather_mat, Vector3(0.0, -0.22, 0.065))
