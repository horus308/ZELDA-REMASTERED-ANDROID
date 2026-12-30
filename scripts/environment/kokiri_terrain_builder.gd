@tool
extends Node3D

## Génère le relief de la première zone de la forêt Kokiri :
## - Terrasses de hauteurs différentes (clairière centrale, terrasse nord, corniche est)
## - Chemins en terre battue peints par couleurs de sommets
## - Lit du ruisseau forestier + surface d'eau animée
## - Herbe stylisée, fleurs et champignons via MultiMeshInstance3D (1 draw call par type -> Pixel 4a)
## - Collision exacte ConcavePolygonShape3D alignée sur le maillage visible

@export var terrain_size: float = 72.0
@export var grid_resolution: int = 56
@export var rebuild: bool = false:
	set(value):
		if value:
			_build()

const TERRAIN_MAT = preload("res://materials/terrain_mat.tres")
const WATER_MAT = preload("res://materials/water_mat.tres")
const GRASS_MAT = preload("res://materials/grass_blade_mat.tres")


static func _smooth(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var denom := ab.length_squared()
	if denom < 0.0001:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / denom, 0.0, 1.0)
	return p.distance_to(a + ab * t)


static func sample_brook_distance(x: float, z: float) -> float:
	var p := Vector2(x, z)
	# Ruisseau sinueux côté sud-ouest -> sud-est
	var center_x := -10.5 + sin(z * 0.14) * 3.8
	var dist_x := absf(x - center_x)
	if z < 3.5 or z > 28.0:
		return maxf(dist_x, maxf(3.5 - z, z - 28.0))
	var width := 2.35 + sin(z * 0.25) * 0.35
	return dist_x - width


static func sample_path_weight(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var d := 999.0
	# Chemin de la maison de Link (-7.2, 5.8 pied de la rampe) vers la clairière (0, 0)
	d = minf(d, _dist_to_segment(p, Vector2(-7.2, 5.8), Vector2(-3.2, 2.5)))
	d = minf(d, _dist_to_segment(p, Vector2(-3.2, 2.5), Vector2(0.0, 0.0)))
	# Carrefour central
	d = minf(d, p.distance_to(Vector2(0.0, 0.0)) - 1.6)
	# Chemin vers l'escalier nord et la terrasse supérieure
	d = minf(d, _dist_to_segment(p, Vector2(0.0, 0.0), Vector2(0.0, -16.0)))
	d = minf(d, _dist_to_segment(p, Vector2(0.0, -15.5), Vector2(-8.0, -16.5)))
	d = minf(d, _dist_to_segment(p, Vector2(0.0, -15.5), Vector2(8.0, -16.0)))
	# Chemin vers la corniche est
	d = minf(d, _dist_to_segment(p, Vector2(0.0, 0.0), Vector2(15.5, 2.0)))
	# Petit sentier vers le ruisseau
	d = minf(d, _dist_to_segment(p, Vector2(-2.0, 2.0), Vector2(-6.5, 11.5)))
	return 1.0 - _smooth(1.35, 3.0, d)


static func sample_height(x: float, z: float) -> float:
	var h := 0.0

	# Légère ondulation naturelle de la clairière
	h += sin(x * 0.11 + 0.4) * cos(z * 0.10) * 0.16

	# Plateforme légèrement surélevée sous la maison de Link (sud-ouest)
	var d_link := Vector2(x + 12.5, z - 10.5).length()
	var link_pad := 1.0 - _smooth(4.8, 9.2, d_link)
	h = lerpf(h, 0.42, link_pad)

	# Terrasse nord surélevée (y = 2.0) pour les maisons en bois
	var north_t := _smooth(-8.0, -12.5, z)
	# Pente plus douce dans le couloir central où se trouve l'escalier en bois
	var stair_corridor := 1.0 - _smooth(1.5, 3.6, absf(x))
	h += north_t * lerpf(2.05, 1.85, stair_corridor)

	# Corniche est surélevée (y = 1.45)
	var east_t := _smooth(10.5, 16.0, x) * (1.0 - _smooth(12.0, 20.0, absf(z - 1.5)))
	h += east_t * 1.42

	# Lit du ruisseau forestier
	var brook_d := sample_brook_distance(x, z)
	if brook_d < 1.8:
		var carve := 1.0 - _smooth(-0.9, 1.8, brook_d)
		h -= carve * 0.78

	# Collines périphériques naturelles fermant la forêt Kokiri
	var edge_dist := Vector2(x, z).length()
	var bowl := _smooth(21.5, 34.5, edge_dist)
	h += bowl * (4.2 + sin(atan2(z, x) * 5.0) * 1.1 + cos(atan2(z, x) * 3.0) * 0.8)

	# Garder le centre du carrefour plat
	var flat_center := 1.0 - _smooth(2.5, 6.0, Vector2(x, z).length())
	h = lerpf(h, 0.0, flat_center * 0.85)

	return h


func _ready() -> void:
	_build()


func _build() -> void:
	var old := get_node_or_null("GeneratedTerrain")
	if old:
		remove_child(old)
		old.queue_free()

	var root := Node3D.new()
	root.name = "GeneratedTerrain"
	add_child(root)

	_build_ground(root)
	_build_brook_water(root)
	_build_grass_multimesh(root)
	_build_flowers_and_mushrooms(root)
	_build_forest_pollen(root)


func _build_ground(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half := terrain_size * 0.5
	var step := terrain_size / float(grid_resolution)
	var verts: Array = []

	for iz in range(grid_resolution + 1):
		var z := -half + float(iz) * step
		var row: Array = []
		for ix in range(grid_resolution + 1):
			var x := -half + float(ix) * step
			var y := sample_height(x, z)
			var path_w := sample_path_weight(x, z)
			var brook_d := sample_brook_distance(x, z)
			var sun_w := clampf(0.5 + 0.5 * sin(x * 0.22) * cos(z * 0.19), 0.0, 1.0)
			var rock_w := _smooth(25.0, 32.5, Vector2(x, z).length())
			# Fond du ruisseau sablonneux / terre humide
			if brook_d < 0.7:
				path_w = maxf(path_w, 1.0 - _smooth(-0.3, 0.7, brook_d))
			row.append({
				"pos": Vector3(x, y, z),
				"uv": Vector2(float(ix) / float(grid_resolution), float(iz) / float(grid_resolution)),
				"col": Color(path_w, sun_w, rock_w, 1.0),
			})
		verts.append(row)

	for iz in range(grid_resolution):
		for ix in range(grid_resolution):
			var a = verts[iz][ix]
			var b = verts[iz][ix + 1]
			var c = verts[iz + 1][ix]
			var d = verts[iz + 1][ix + 1]

			# Front-face CW vue depuis +Y
			st.set_color(a["col"]); st.set_uv(a["uv"]); st.add_vertex(a["pos"])
			st.set_color(b["col"]); st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_color(c["col"]); st.set_uv(c["uv"]); st.add_vertex(c["pos"])

			st.set_color(b["col"]); st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_color(d["col"]); st.set_uv(d["uv"]); st.add_vertex(d["pos"])
			st.set_color(c["col"]); st.set_uv(c["uv"]); st.add_vertex(c["pos"])

	st.generate_normals()
	var mesh := st.commit()

	var mi := MeshInstance3D.new()
	mi.name = "GroundMesh"
	mi.mesh = mesh
	mi.material_override = TERRAIN_MAT
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)
	parent.add_child(body)


func _build_brook_water(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var z_segs := 24
	var x_segs := 6
	var water_y := -0.22
	var grid: Array = []
	for iz in range(z_segs + 1):
		var tz := float(iz) / float(z_segs)
		var z := lerpf(3.2, 26.8, tz)
		var center_x := -10.5 + sin(z * 0.14) * 3.8
		var half_w := 2.8 + sin(z * 0.25) * 0.35
		var row: Array = []
		for ix in range(x_segs + 1):
			var tx := float(ix) / float(x_segs)
			var x := center_x + lerpf(-half_w, half_w, tx)
			var shallow := absf(tx - 0.5) * 2.0
			row.append({
				"pos": Vector3(x, water_y, z),
				"uv": Vector2(tx, tz * 6.0),
				"col": Color(shallow, 0.0, 0.0, 1.0),
			})
		grid.append(row)

	for iz in range(z_segs):
		for ix in range(x_segs):
			var a = grid[iz][ix]
			var b = grid[iz][ix + 1]
			var c = grid[iz + 1][ix]
			var d = grid[iz + 1][ix + 1]
			st.set_color(a["col"]); st.set_uv(a["uv"]); st.add_vertex(a["pos"])
			st.set_color(b["col"]); st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_color(c["col"]); st.set_uv(c["uv"]); st.add_vertex(c["pos"])

			st.set_color(b["col"]); st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_color(d["col"]); st.set_uv(d["uv"]); st.add_vertex(d["pos"])
			st.set_color(c["col"]); st.set_uv(c["uv"]); st.add_vertex(c["pos"])

	st.generate_normals()
	var wmi := MeshInstance3D.new()
	wmi.name = "ForestBrookWater"
	wmi.mesh = st.commit()
	wmi.material_override = WATER_MAT
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wmi.visibility_range_end = 75.0
	parent.add_child(wmi)


func _build_grass_multimesh(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4219

	var transforms: Array[Transform3D] = []
	for _i in range(460):
		var x := rng.randf_range(-24.0, 24.0)
		var z := rng.randf_range(-23.0, 24.0)
		if Vector2(x, z).length() > 24.5:
			continue
		if sample_path_weight(x, z) > 0.25:
			continue
		if sample_brook_distance(x, z) < 0.75:
			continue
		# Éviter d'envahir directement l'intérieur des maisons
		if Vector2(x + 12.5, z - 10.5).length() < 4.5:
			continue
		if Vector2(x + 8.5, z + 16.5).length() < 4.0:
			continue
		if Vector2(x - 8.5, z + 16.0).length() < 4.0:
			continue
		if Vector2(x - 16.0, z - 1.5).length() < 4.0:
			continue
		var y := sample_height(x, z)
		var s := rng.randf_range(0.75, 1.38)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s * rng.randf_range(0.85, 1.25), s))
		transforms.append(Transform3D(basis, Vector3(x, y - 0.04, z)))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = transforms.size()
	mm.mesh = MeshUtils.create_grass_tuft(4, 0.56, 0.16)
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "GrassTufts"
	mmi.multimesh = mm
	mmi.material_override = GRASS_MAT
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 42.0
	mmi.visibility_range_end_margin = 8.0
	parent.add_child(mmi)


func _build_flowers_and_mushrooms(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8081

	var flower_mesh := SphereMesh.new()
	flower_mesh.radius = 0.13
	flower_mesh.height = 0.18
	flower_mesh.radial_segments = 6
	flower_mesh.rings = 3

	var f_mat := StandardMaterial3D.new()
	f_mat.vertex_color_use_as_albedo = true
	f_mat.roughness = 0.72
	f_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var f_transforms: Array[Transform3D] = []
	var f_colors: Array[Color] = []
	var palette := [
		Color(1.0, 0.90, 0.30),
		Color(1.0, 0.96, 0.85),
		Color(0.55, 0.82, 1.0),
		Color(0.98, 0.58, 0.65),
	]

	for _i in range(52):
		var x := rng.randf_range(-20.0, 20.0)
		var z := rng.randf_range(-20.0, 20.0)
		if sample_path_weight(x, z) > 0.2 or sample_brook_distance(x, z) < 1.1:
			continue
		var y := sample_height(x, z)
		var sc := rng.randf_range(0.75, 1.25)
		f_transforms.append(Transform3D(Basis().scaled(Vector3(sc, sc * 0.65, sc)), Vector3(x, y + 0.20, z)))
		f_colors.append(palette[rng.randi() % palette.size()])

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = f_transforms.size()
	mm.mesh = flower_mesh
	for i in range(f_transforms.size()):
		mm.set_instance_transform(i, f_transforms[i])
		mm.set_instance_color(i, f_colors[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Wildflowers"
	mmi.multimesh = mm
	mmi.material_override = f_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 36.0
	mmi.visibility_range_end_margin = 6.0
	parent.add_child(mmi)


func _build_forest_pollen(parent: Node3D) -> void:
	var particles := GPUParticles3D.new()
	particles.name = "ForestFireflies"
	particles.position = Vector3(0.0, 2.8, 0.0)
	particles.amount = 28
	particles.lifetime = 5.5
	particles.preprocess = 2.0
	particles.visibility_aabb = AABB(Vector3(-22.0, -4.0, -22.0), Vector3(44.0, 12.0, 44.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(20.0, 3.2, 20.0)
	pmat.direction = Vector3(0.2, 0.4, 0.1)
	pmat.spread = 180.0
	pmat.initial_velocity_min = 0.25
	pmat.initial_velocity_max = 0.75
	pmat.gravity = Vector3(0.0, 0.06, 0.0)
	pmat.scale_min = 0.65
	pmat.scale_max = 1.35
	particles.process_material = pmat

	var orb := SphereMesh.new()
	orb.radius = 0.07
	orb.height = 0.14
	orb.radial_segments = 5
	orb.rings = 3
	var omat := StandardMaterial3D.new()
	omat.albedo_color = Color(1.0, 0.96, 0.62, 0.95)
	omat.emission_enabled = true
	omat.emission = Color(0.95, 1.0, 0.48)
	omat.emission_energy_multiplier = 2.4
	omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb.material = omat
	particles.draw_pass_1 = orb

	parent.add_child(particles)
