class_name MeshUtils
extends RefCounted

## Utilitaires de modélisation procédurale low-poly stylisée pour Godot 4.8.
## Permet de générer des formes organiques (troncs, toits, rochers, feuilles, herbe)
## sans jamais utiliser de simples cubes comme résultat final.


static func create_tapered_cylinder(
	bottom_radius: float,
	top_radius: float,
	height: float,
	radial_segments: int = 10,
	height_segments: int = 4,
	twist_radians: float = 0.0,
	root_flare: float = 0.0,
	root_lobes: int = 5,
	noise_amp: float = 0.0,
	seed_val: int = 1,
	cap_bottom: bool = true,
	cap_top: bool = true
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for iy in range(height_segments + 1):
		var t: float = float(iy) / float(height_segments)
		var y: float = t * height
		var base_r: float = lerpf(bottom_radius, top_radius, t)
		var flare: float = pow(1.0 - t, 3.0) * root_flare
		var ring: Array = []
		for ix in range(radial_segments + 1):
			var u: float = float(ix) / float(radial_segments)
			var ang: float = u * TAU + twist_radians * t
			var lobe: float = 0.5 + 0.5 * cos(ang * float(root_lobes) + float(seed_val))
			var organic: float = sin(ang * 3.0 + t * 5.0 + float(seed_val) * 1.7) * noise_amp
			var r: float = maxf(0.02, base_r + flare * lobe + organic)
			var v := Vector3(cos(ang) * r, y, sin(ang) * r)
			ring.append({"pos": v, "uv": Vector2(u, t)})
		rings.append(ring)

	for iy in range(height_segments):
		for ix in range(radial_segments):
			var a = rings[iy][ix]
			var b = rings[iy][ix + 1]
			var c = rings[iy + 1][ix]
			var d = rings[iy + 1][ix + 1]
			st.set_uv(a["uv"])
			st.add_vertex(a["pos"])
			st.set_uv(b["uv"])
			st.add_vertex(b["pos"])
			st.set_uv(c["uv"])
			st.add_vertex(c["pos"])

			st.set_uv(b["uv"])
			st.add_vertex(b["pos"])
			st.set_uv(d["uv"])
			st.add_vertex(d["pos"])
			st.set_uv(c["uv"])
			st.add_vertex(c["pos"])

	if cap_bottom:
		var center_b := Vector3(0.0, 0.0, 0.0)
		for ix in range(radial_segments):
			var a = rings[0][ix]
			var b = rings[0][ix + 1]
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(center_b)
			st.set_uv(a["uv"])
			st.add_vertex(a["pos"])
			st.set_uv(b["uv"])
			st.add_vertex(b["pos"])

	if cap_top:
		var center_t := Vector3(0.0, height, 0.0)
		for ix in range(radial_segments):
			var a = rings[height_segments][ix]
			var b = rings[height_segments][ix + 1]
			st.set_uv(Vector2(0.5, 0.5))
			st.add_vertex(center_t)
			st.set_uv(a["uv"])
			st.add_vertex(a["pos"])
			st.set_uv(b["uv"])
			st.add_vertex(b["pos"])

	st.generate_normals()
	return st.commit()


static func create_foliage_dome(
	radius_xz: float,
	height: float,
	rings: int = 5,
	sectors: int = 10,
	scallop_amp: float = 0.22,
	seed_val: int = 1,
	ao_bottom: float = 0.18
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var grid: Array = []
	for iy in range(rings + 1):
		var v_frac: float = float(iy) / float(rings)
		# Légèrement aplati dessous, dôme organique stylisé N64/remaster dessus
		var phi: float = lerpf(-0.22 * PI, 0.5 * PI, v_frac)
		var ring_r: float = maxf(0.02, cos(phi) * radius_xz)
		var y: float = (sin(phi) + 0.65) * height * 0.62
		var row: Array = []
		for ix in range(sectors + 1):
			var u_frac: float = float(ix) / float(sectors)
			var ang: float = u_frac * TAU
			var lobe: float = 1.0 + sin(ang * 5.0 + float(seed_val) * 2.1 + v_frac * 2.0) * scallop_amp * (1.0 - v_frac * 0.7)
			var drop: float = cos(ang * 4.0 + float(seed_val)) * scallop_amp * height * 0.22 * (1.0 - v_frac)
			var p := Vector3(cos(ang) * ring_r * lobe, y + drop, sin(ang) * ring_r * lobe)
			# COLOR.r = facteur sommet (vent/teinte), COLOR.g = AO précalculée
			var h_col: float = clampf(v_frac, 0.0, 1.0)
			var ao_col: float = lerpf(ao_bottom, 1.0, clampf(v_frac * 1.15, 0.0, 1.0))
			row.append({"pos": p, "uv": Vector2(u_frac, v_frac), "col": Color(h_col, ao_col, 0.0, 1.0)})
		grid.append(row)

	for iy in range(rings):
		for ix in range(sectors):
			var a = grid[iy][ix]
			var b = grid[iy][ix + 1]
			var c = grid[iy + 1][ix]
			var d = grid[iy + 1][ix + 1]

			st.set_color(a["col"]); st.set_uv(a["uv"]); st.add_vertex(a["pos"])
			st.set_color(b["col"]); st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_color(c["col"]); st.set_uv(c["uv"]); st.add_vertex(c["pos"])

			st.set_color(b["col"]); st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_color(d["col"]); st.set_uv(d["uv"]); st.add_vertex(d["pos"])
			st.set_color(c["col"]); st.set_uv(c["uv"]); st.add_vertex(c["pos"])

	st.generate_normals()
	return st.commit()


static func create_scalloped_roof(
	radius: float,
	height: float,
	sectors: int = 12,
	rings: int = 5,
	scallop_count: int = 6,
	scallop_depth: float = 0.28,
	curve_power: float = 1.45
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var grid: Array = []
	for iy in range(rings + 1):
		var t: float = float(iy) / float(rings)
		var r_base: float = maxf(0.03, radius * pow(1.0 - t, 0.85))
		var y_base: float = height * pow(t, 1.0 / curve_power)
		var row: Array = []
		for ix in range(sectors + 1):
			var u: float = float(ix) / float(sectors)
			var ang: float = u * TAU
			var edge_wave: float = abs(sin(ang * float(scallop_count) * 0.5))
			var flare: float = (1.0 - t) * (1.0 - t)
			var r: float = r_base + edge_wave * scallop_depth * flare
			var y: float = y_base - edge_wave * 0.24 * flare
			row.append({"pos": Vector3(cos(ang) * r, y, sin(ang) * r), "uv": Vector2(u * 3.0, t)})
		grid.append(row)

	for iy in range(rings):
		for ix in range(sectors):
			var a = grid[iy][ix]
			var b = grid[iy][ix + 1]
			var c = grid[iy + 1][ix]
			var d = grid[iy + 1][ix + 1]
			st.set_uv(a["uv"]); st.add_vertex(a["pos"])
			st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_uv(c["uv"]); st.add_vertex(c["pos"])

			st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_uv(d["uv"]); st.add_vertex(d["pos"])
			st.set_uv(c["uv"]); st.add_vertex(c["pos"])

	# Sous-face sombre pour fermer le débord de toit
	var center := Vector3(0.0, 0.35, 0.0)
	for ix in range(sectors):
		var a = grid[0][ix]
		var b = grid[0][ix + 1]
		st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(center)
		st.set_uv(a["uv"]); st.add_vertex(a["pos"])
		st.set_uv(b["uv"]); st.add_vertex(b["pos"])

	st.generate_normals()
	return st.commit()


static func create_mossy_rock(
	radius: Vector3 = Vector3(1.1, 0.8, 1.0),
	lat_segments: int = 5,
	lon_segments: int = 8,
	seed_val: int = 3
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val * 7919 + 17

	var grid: Array = []
	for iy in range(lat_segments + 1):
		var v: float = float(iy) / float(lat_segments)
		var phi: float = lerpf(-0.42 * PI, 0.49 * PI, v)
		var row: Array = []
		for ix in range(lon_segments + 1):
			var u: float = float(ix) / float(lon_segments)
			var theta: float = u * TAU
			var dir := Vector3(cos(phi) * cos(theta), sin(phi), cos(phi) * sin(theta))
			var disp: float = 0.86
			disp += 0.14 * sin(theta * 3.0 + float(seed_val)) * cos(phi * 2.5)
			disp += 0.10 * cos(theta * 5.0 - phi * 3.0 + float(seed_val) * 1.4)
			var p := Vector3(dir.x * radius.x * disp, maxf(-radius.y * 0.28, dir.y * radius.y * disp), dir.z * radius.z * disp)
			# Sommet recouvert de mousse verte
			var moss_f: float = smoothstep(0.28, 0.72, dir.y + sin(theta * 4.0 + float(seed_val)) * 0.12)
			var stone_col := Color(0.46, 0.46, 0.41)
			var moss_col := Color(0.28, 0.56, 0.21)
			var col: Color = stone_col.lerp(moss_col, moss_f)
			row.append({"pos": p, "uv": Vector2(u, v), "col": col})
		grid.append(row)

	for iy in range(lat_segments):
		for ix in range(lon_segments):
			var a = grid[iy][ix]
			var b = grid[iy][ix + 1]
			var c = grid[iy + 1][ix]
			var d = grid[iy + 1][ix + 1]
			st.set_color(a["col"]); st.set_uv(a["uv"]); st.add_vertex(a["pos"])
			st.set_color(b["col"]); st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_color(c["col"]); st.set_uv(c["uv"]); st.add_vertex(c["pos"])

			st.set_color(b["col"]); st.set_uv(b["uv"]); st.add_vertex(b["pos"])
			st.set_color(d["col"]); st.set_uv(d["uv"]); st.add_vertex(d["pos"])
			st.set_color(c["col"]); st.set_uv(c["uv"]); st.add_vertex(c["pos"])

	st.generate_normals()
	return st.commit()


static func create_grass_tuft(blade_count: int = 4, height: float = 0.55, width: float = 0.16) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for i in range(blade_count):
		var ang: float = (float(i) / float(blade_count)) * TAU + float(i) * 0.35
		var dir := Vector3(cos(ang), 0.0, sin(ang))
		var side := Vector3(-sin(ang), 0.0, cos(ang))
		var lean := dir * (0.14 + float(i % 2) * 0.08)
		var h: float = height * (0.8 + 0.25 * float(i % 3))
		var base_offset := dir * 0.08

		var p0 := base_offset - side * (width * 0.5)
		var p1 := base_offset + side * (width * 0.5)
		var p2 := base_offset + lean * 0.45 - side * (width * 0.32) + Vector3(0.0, h * 0.55, 0.0)
		var p3 := base_offset + lean * 0.45 + side * (width * 0.32) + Vector3(0.0, h * 0.55, 0.0)
		var tip := base_offset + lean + Vector3(0.0, h, 0.0)

		var tint := Color(0.88 + float(i % 3) * 0.08, 0.94 + float(i % 2) * 0.06, 0.85)
		st.set_color(tint); st.set_uv(Vector2(0.0, 1.0)); st.add_vertex(p0)
		st.set_color(tint); st.set_uv(Vector2(0.2, 0.45)); st.add_vertex(p2)
		st.set_color(tint); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p1)

		st.set_color(tint); st.set_uv(Vector2(1.0, 1.0)); st.add_vertex(p1)
		st.set_color(tint); st.set_uv(Vector2(0.2, 0.45)); st.add_vertex(p2)
		st.set_color(tint); st.set_uv(Vector2(0.8, 0.45)); st.add_vertex(p3)

		st.set_color(tint); st.set_uv(Vector2(0.2, 0.45)); st.add_vertex(p2)
		st.set_color(tint); st.set_uv(Vector2(0.5, 0.0)); st.add_vertex(tip)
		st.set_color(tint); st.set_uv(Vector2(0.8, 0.45)); st.add_vertex(p3)

	st.generate_normals()
	return st.commit()
