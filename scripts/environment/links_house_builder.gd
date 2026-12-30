@tool
extends Node3D

## Construit procéduralement la maison perchée de Link (souche géante, balcon bois,
## cabane courbée, toit en feuilles/bardeaux, lanterne, escalier d'accès et collisions).

@export var rebuild: bool = false:
	set(value):
		if value:
			_build()

const BARK_MAT = preload("res://materials/bark_mat.tres")
const PLANK_MAT = preload("res://materials/wood_plank_mat.tres")
const DARK_WOOD_MAT = preload("res://materials/wood_dark_mat.tres")
const ROOF_MAT = preload("res://materials/roof_thatch_mat.tres")
const WINDOW_MAT = preload("res://materials/window_glow_mat.tres")
const FOLIAGE_MAT = preload("res://materials/foliage_mat.tres")


func _ready() -> void:
	_build()


func _clear_generated() -> void:
	var old := get_node_or_null("Generated")
	if old:
		remove_child(old)
		old.queue_free()


func _add_mesh(parent: Node3D, node_name: String, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 78.0
	mi.visibility_range_end_margin = 10.0
	parent.add_child(mi)
	return mi


func _build() -> void:
	_clear_generated()
	var root := Node3D.new()
	root.name = "Generated"
	add_child(root)

	# 1. Souche porteuse géante évasée (hauteur 2.6 m)
	var stump_mesh := MeshUtils.create_tapered_cylinder(2.65, 1.85, 2.65, 12, 5, 0.25, 1.15, 6, 0.10, 4)
	_add_mesh(root, "TreeStumpBase", stump_mesh, BARK_MAT, Vector3(0.0, -0.35, 0.0))

	# 2. Plateforme balcon en bois octogonale (sol à y = 2.35)
	var deck_mesh := MeshUtils.create_tapered_cylinder(3.45, 3.55, 0.30, 12, 1, 0.0, 0.0, 4, 0.02, 2)
	_add_mesh(root, "TimberDeck", deck_mesh, PLANK_MAT, Vector3(0.0, 2.15, 0.0))

	# Bordure en rondins sous la plateforme
	var trim_mesh := MeshUtils.create_tapered_cylinder(3.60, 3.60, 0.20, 12, 1, 0.0, 0.0, 4, 0.01, 5)
	_add_mesh(root, "DeckTrim", trim_mesh, DARK_WOOD_MAT, Vector3(0.0, 2.02, 0.0), Vector3.ZERO, false)

	# 3. Corps de la cabane circulaire en bois courbé
	var cabin_mesh := MeshUtils.create_tapered_cylinder(2.25, 2.48, 2.65, 10, 3, 0.08, 0.08, 5, 0.05, 9)
	_add_mesh(root, "CabinWalls", cabin_mesh, PLANK_MAT, Vector3(0.0, 2.42, -0.35))

	# Ceinture bois sombre à mi-hauteur et en haut des murs
	var belt_mesh := MeshUtils.create_tapered_cylinder(2.38, 2.40, 0.18, 10, 1, 0.0, 0.0, 4, 0.01, 1)
	_add_mesh(root, "CabinMidBelt", belt_mesh, DARK_WOOD_MAT, Vector3(0.0, 3.55, -0.35), Vector3.ZERO, false)
	var top_belt := MeshUtils.create_tapered_cylinder(2.58, 2.58, 0.22, 10, 1, 0.0, 0.0, 4, 0.01, 2)
	_add_mesh(root, "CabinTopBelt", top_belt, DARK_WOOD_MAT, Vector3(0.0, 4.92, -0.35), Vector3.ZERO, false)

	# 4. Grand toit festonné inspiré d'Ocarina of Time
	var roof_mesh := MeshUtils.create_scalloped_roof(3.65, 3.35, 14, 6, 7, 0.38, 1.55)
	_add_mesh(root, "CabinRoof", roof_mesh, ROOF_MAT, Vector3(0.0, 4.82, -0.35))

	# Touffe de feuilles décorative au sommet du toit
	var cap_leaf := MeshUtils.create_foliage_dome(1.05, 0.85, 3, 8, 0.28, 11, 0.35)
	_add_mesh(root, "RoofCrownLeaf", cap_leaf, FOLIAGE_MAT, Vector3(0.0, 7.75, -0.35), Vector3.ZERO, false)

	# Petits piliers en rondins supportant le balcon
	var pillar_mesh := MeshUtils.create_tapered_cylinder(0.16, 0.13, 2.45, 7, 2, 0.1, 0.05, 3, 0.02, 7)
	var pillar_angles := [0.65, 1.55, 2.45, 3.65, 4.7, 5.65]
	for i in range(pillar_angles.size()):
		var ang: float = pillar_angles[i]
		_add_mesh(root, "DeckPillar_%d" % i, pillar_mesh, DARK_WOOD_MAT, Vector3(cos(ang) * 3.15, -0.20, sin(ang) * 3.15))

	# 5. Garde-corps du balcon (ouverture devant z+ pour l'escalier)
	var post_mesh := MeshUtils.create_tapered_cylinder(0.09, 0.075, 0.95, 6, 1, 0.0, 0.02, 3, 0.01, 3)
	var rail_count := 12
	var rail_r := 3.25
	var prev_pos := Vector3.ZERO
	var has_prev := false
	for i in range(rail_count + 1):
		var ang: float = lerp(0.55 * PI + 0.35, 2.45 * PI - 0.35, float(i) / float(rail_count))
		# Sauter l'ouverture frontale orientée vers +Z (angle PI/2)
		var pos := Vector3(cos(ang) * rail_r, 2.42, sin(ang) * rail_r)
		_add_mesh(root, "RailPost_%d" % i, post_mesh, DARK_WOOD_MAT, pos, Vector3(0.0, 0.0, sin(float(i) * 1.3) * 0.04), false)
		if has_prev:
			var mid := (prev_pos + pos) * 0.5 + Vector3(0.0, 0.72, 0.0)
			var span := prev_pos.distance_to(pos)
			var bar_mesh := MeshUtils.create_tapered_cylinder(0.055, 0.055, span + 0.08, 6, 1, 0.0, 0.0, 3, 0.0, 1)
			var bar_dir := (pos - prev_pos).normalized()
			var yaw := atan2(bar_dir.x, bar_dir.z)
			_add_mesh(root, "RailBar_%d" % i, bar_mesh, PLANK_MAT, mid - bar_dir * (span * 0.5 + 0.04), Vector3(PI * 0.5, yaw, 0.0), false)
		prev_pos = pos
		has_prev = true

	# 6. Porte arquée + cadre bois + fenêtre ronde lumineuse
	var door_frame := MeshUtils.create_tapered_cylinder(0.86, 0.80, 1.88, 8, 1, 0.0, 0.0, 3, 0.01, 2)
	_add_mesh(root, "DoorFrame", door_frame, DARK_WOOD_MAT, Vector3(0.0, 2.42, 1.50), Vector3.ZERO, false)
	var door_leaf := MeshUtils.create_tapered_cylinder(0.68, 0.64, 1.72, 8, 1, 0.0, 0.0, 3, 0.01, 4)
	_add_mesh(root, "DoorLeaf", door_leaf, WOOD_DOOR_MAT(), Vector3(0.0, 2.44, 1.62), Vector3.ZERO, false)

	var win_mesh := MeshUtils.create_tapered_cylinder(0.42, 0.42, 0.14, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	var win_frame_mesh := MeshUtils.create_tapered_cylinder(0.52, 0.52, 0.16, 10, 1, 0.0, 0.0, 3, 0.0, 1)
	for side in [-1.0, 1.0]:
		var w_ang: float = side * 0.92
		var w_pos := Vector3(sin(w_ang) * 2.24, 3.85, -0.35 + cos(w_ang) * 2.24)
		var w_rot := Vector3(PI * 0.5, w_ang, 0.0)
		_add_mesh(root, "WindowFrame_%s" % str(side), win_frame_mesh, DARK_WOOD_MAT, w_pos, w_rot, false)
		_add_mesh(root, "WindowGlow_%s" % str(side), win_mesh, WINDOW_MAT, w_pos + Vector3(sin(w_ang), 0.0, cos(w_ang)) * 0.03, w_rot, false)

	# 7. Lanterne suspendue devant la porte
	var lantern_mesh := MeshUtils.create_tapered_cylinder(0.18, 0.14, 0.34, 6, 1, 0.0, 0.0, 3, 0.0, 2)
	_add_mesh(root, "PorchLantern", lantern_mesh, WINDOW_MAT, Vector3(1.15, 4.35, 2.25), Vector3.ZERO, false)

	# 8. Rampe d'escalier en bois descendant vers la clairière (+Z)
	var step_count := 10
	var ramp_start := Vector3(0.0, 2.38, 3.05)
	var ramp_end := Vector3(0.0, -0.05, 7.25)
	for i in range(step_count):
		var t: float = (float(i) + 0.5) / float(step_count)
		var p := ramp_start.lerp(ramp_end, t)
		var tread := BoxMesh.new()
		tread.size = Vector3(1.85, 0.14, 0.48)
		_add_mesh(root, "StairTread_%d" % i, tread, PLANK_MAT, p, Vector3.ZERO, false)

	# Deux limons en rondins sur les côtés de l'escalier
	var ramp_len := ramp_start.distance_to(ramp_end)
	var ramp_pitch := atan2(ramp_start.y - ramp_end.y, ramp_end.z - ramp_start.z)
	var stringer_mesh := MeshUtils.create_tapered_cylinder(0.12, 0.12, ramp_len + 0.3, 6, 1, 0.0, 0.0, 3, 0.01, 1)
	for side in [-1.0, 1.0]:
		_add_mesh(root, "RampStringer_%s" % str(side), stringer_mesh, DARK_WOOD_MAT,
			ramp_start + Vector3(side * 0.96, -0.05, 0.0), Vector3(PI * 0.5 + ramp_pitch, 0.0, 0.0), false)

	# 9. Collisions précises (StaticBody3D)
	var body := StaticBody3D.new()
	body.name = "Collisions"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)

	# Cylindre souche
	var col_stump := CollisionShape3D.new()
	var s_shape := CylinderShape3D.new()
	s_shape.radius = 2.15
	s_shape.height = 2.5
	col_stump.shape = s_shape
	col_stump.position = Vector3(0.0, 1.0, 0.0)
	body.add_child(col_stump)

	# Plateforme balcon
	var col_deck := CollisionShape3D.new()
	var d_shape := CylinderShape3D.new()
	d_shape.radius = 3.45
	d_shape.height = 0.30
	col_deck.shape = d_shape
	col_deck.position = Vector3(0.0, 2.28, 0.0)
	body.add_child(col_deck)

	# Corps de la cabane
	var col_cabin := CollisionShape3D.new()
	var c_shape := CylinderShape3D.new()
	c_shape.radius = 2.30
	c_shape.height = 2.90
	col_cabin.shape = c_shape
	col_cabin.position = Vector3(0.0, 3.85, -0.35)
	body.add_child(col_cabin)

	# Rampe lisse pour monter/descendre sans saccade
	var col_ramp := CollisionShape3D.new()
	var r_shape := BoxShape3D.new()
	r_shape.size = Vector3(1.90, 0.28, ramp_len + 0.35)
	col_ramp.shape = r_shape
	col_ramp.position = (ramp_start + ramp_end) * 0.5 + Vector3(0.0, -0.10, 0.0)
	col_ramp.rotation = Vector3(ramp_pitch, 0.0, 0.0)
	body.add_child(col_ramp)

	# Zone d'interaction devant la porte
	var interact := Interactable.new()
	interact.name = "DoorInteractable"
	interact.prompt_text = "Examiner"
	interact.title_text = "Maison de Link"
	interact.message_text = "Votre cabane perchée au cœur de la forêt Kokiri. L'aventure commence au bout du sentier."
	interact.position = Vector3(0.0, 3.1, 2.35)
	var i_col := CollisionShape3D.new()
	var i_shape := SphereShape3D.new()
	i_shape.radius = 1.35
	i_col.shape = i_shape
	interact.add_child(i_col)
	root.add_child(interact)


func WOOD_DOOR_MAT() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.45, 0.24, 0.11, 1.0)
	m.roughness = 0.85
	return m
