extends RefCounted

## Générateur de textures procédurales stylisées (style cartoon peint à la main)
## mises en cache en mémoire (~1 Mo total sur Pixel 4a) pour des matériaux riches
## et 100 % compatibles GL Compatibility / OpenGL ES 3.0 sans fichiers externes.

static var _cache: Dictionary = {}


static func _hash(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 2147483647) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0


static func _tile_noise(u: float, v: float, freq: int, seed_val: int) -> float:
	var fx := u * float(freq)
	var fy := v * float(freq)
	var x0 := int(floorf(fx)) % freq
	var y0 := int(floorf(fy)) % freq
	if x0 < 0: x0 += freq
	if y0 < 0: y0 += freq
	var x1 := (x0 + 1) % freq
	var y1 := (y0 + 1) % freq
	var tx := fx - floorf(fx)
	var ty := fy - floorf(fy)
	var sx := tx * tx * (3.0 - 2.0 * tx)
	var sy := ty * ty * (3.0 - 2.0 * ty)
	var a := _hash(x0, y0, seed_val)
	var b := _hash(x1, y0, seed_val)
	var c := _hash(x0, y1, seed_val)
	var d := _hash(x1, y1, seed_val)
	return lerpf(lerpf(a, b, sx), lerpf(c, d, sx), sy)


static func _fbm_tile(u: float, v: float, base_freq: int, seed_val: int) -> float:
	var val := _tile_noise(u, v, base_freq, seed_val) * 0.60
	val += _tile_noise(u, v, base_freq * 2, seed_val + 17) * 0.28
	val += _tile_noise(u, v, base_freq * 4, seed_val + 53) * 0.12
	return val


static func _make_material(key: String, img: Image, roughness: float = 0.86, uv_scale: Vector3 = Vector3.ONE, vertex_color: bool = false) -> StandardMaterial3D:
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = roughness
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.uv1_scale = uv_scale
	mat.vertex_color_use_as_albedo = vertex_color
	_cache[key] = mat
	return mat


static func get_bark_material() -> StandardMaterial3D:
	if _cache.has("bark"):
		return _cache["bark"]
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var dark := Color(0.24, 0.14, 0.08)
	var mid := Color(0.42, 0.26, 0.14)
	var hi := Color(0.56, 0.37, 0.20)
	var moss := Color(0.24, 0.48, 0.19)
	for y in range(s):
		var v := float(y) / float(s)
		for x in range(s):
			var u := float(x) / float(s)
			var warp := _tile_noise(u, v, 6, 3) * 0.12
			var ridge := 0.5 + 0.5 * sin((u + warp) * TAU * 11.0)
			var fissure := smoothstep(0.08, 0.45, ridge)
			var grain := _fbm_tile(u * 2.0, v * 0.5, 8, 11)
			var col := dark.lerp(mid, fissure * 0.72 + grain * 0.28)
			col = col.lerp(hi, smoothstep(0.68, 0.96, ridge) * 0.42)
			# Touches de mousse verte dans les creux
			var moss_mask := smoothstep(0.62, 0.85, _fbm_tile(u, v, 6, 29)) * (1.0 - fissure * 0.65)
			col = col.lerp(moss, moss_mask * 0.55)
			img.set_pixel(x, y, col)
	return _make_material("bark", img, 0.92, Vector3(2.0, 2.5, 2.0))


static func get_plank_material() -> StandardMaterial3D:
	if _cache.has("plank"):
		return _cache["plank"]
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var seam := Color(0.22, 0.13, 0.06)
	var board_a := Color(0.66, 0.45, 0.24)
	var board_b := Color(0.55, 0.36, 0.18)
	var hi := Color(0.76, 0.55, 0.31)
	var plank_rows := 4
	for y in range(s):
		var v := float(y) / float(s)
		var row_f := v * float(plank_rows)
		var row_i := int(floorf(row_f))
		var ly := row_f - float(row_i)
		var stagger := 0.5 if row_i % 2 == 1 else 0.0
		for x in range(s):
			var u := float(x) / float(s)
			var lx := fmod(u + stagger, 1.0)
			var board_tint := board_a.lerp(board_b, _hash(row_i, int(floorf(u * 2.0 + stagger)), 41))
			var streak := sin((ly * 14.0 + _tile_noise(u, v, 6, 7 + row_i) * 3.0)) * 0.5 + 0.5
			var grain := _fbm_tile(u, v * 2.0, 8, 19 + row_i)
			var col := board_tint.lerp(hi, streak * 0.22 + grain * 0.18)
			# Joints entre planches et chanfrein
			var h_seam := minf(ly, 1.0 - ly)
			var v_seam := minf(lx, 1.0 - lx)
			if h_seam < 0.055 or v_seam < 0.025:
				col = seam
			elif h_seam < 0.10:
				col = col.darkened(0.14)
			# Clous sombres aux extrémités des planches
			var near_end := absf(lx - 0.06) < 0.018 or absf(lx - 0.94) < 0.018
			var near_mid_y := absf(ly - 0.28) < 0.04 or absf(ly - 0.72) < 0.04
			if near_end and near_mid_y:
				col = Color(0.18, 0.15, 0.12)
			img.set_pixel(x, y, col)
	return _make_material("plank", img, 0.80, Vector3(2.0, 2.0, 2.0))


static func get_dark_wood_material() -> StandardMaterial3D:
	if _cache.has("dark_wood"):
		return _cache["dark_wood"]
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var base := Color(0.28, 0.17, 0.10)
	var grain_hi := Color(0.42, 0.27, 0.16)
	var deep := Color(0.17, 0.10, 0.06)
	for y in range(s):
		var v := float(y) / float(s)
		for x in range(s):
			var u := float(x) / float(s)
			var n := _fbm_tile(u * 2.0, v, 8, 71)
			var band := 0.5 + 0.5 * sin((u * 9.0 + n * 1.4) * TAU)
			var col := deep.lerp(base, band * 0.65 + n * 0.35)
			col = col.lerp(grain_hi, smoothstep(0.65, 0.95, band) * 0.48)
			img.set_pixel(x, y, col)
	return _make_material("dark_wood", img, 0.88, Vector3(1.5, 1.5, 1.5))


static func get_roof_shingle_material(tint: Color = Color(0.24, 0.49, 0.19)) -> StandardMaterial3D:
	var key := "roof_%s" % tint.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var rows := 6
	var cols := 5
	for y in range(s):
		var v := float(y) / float(s)
		var rf := v * float(rows)
		var ri := int(floorf(rf))
		var ly := rf - float(ri)
		var off := 0.5 if ri % 2 == 1 else 0.0
		for x in range(s):
			var u := float(x) / float(s)
			var cf := fmod(u * float(cols) + off, float(cols))
			var ci := int(floorf(cf))
			var lx := cf - float(ci)
			var h_var := _hash(ci, ri, 97)
			var leaf_col := tint.lerp(tint.lightened(0.24), h_var * 0.55)
			leaf_col = leaf_col.lerp(tint.darkened(0.22), (1.0 - ly) * 0.35)
			# Bord festonné en demi-cercle de chaque bardeau-feuille
			var arc := 1.0 - pow((lx - 0.5) * 2.0, 2.0) * 0.32
			if ly > arc - 0.09:
				leaf_col = tint.darkened(0.50)
			elif ly > arc - 0.16:
				leaf_col = leaf_col.lightened(0.22)
			# Nervure centrale subtile
			if absf(lx - 0.5) < 0.035 and ly > 0.15 and ly < arc - 0.18:
				leaf_col = leaf_col.lightened(0.12)
			img.set_pixel(x, y, leaf_col)
	return _make_material(key, img, 0.86, Vector3(2.2, 1.8, 2.2))


static func get_door_material() -> StandardMaterial3D:
	if _cache.has("door"):
		return _cache["door"]
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var base := Color(0.46, 0.25, 0.11)
	var hi := Color(0.60, 0.35, 0.16)
	var iron := Color(0.22, 0.23, 0.24)
	for y in range(s):
		var v := float(y) / float(s)
		for x in range(s):
			var u := float(x) / float(s)
			var plank := fmod(u * 5.0, 1.0)
			var n := _fbm_tile(u * 2.0, v, 8, 131)
			var col := base.lerp(hi, n * 0.45)
			if minf(plank, 1.0 - plank) < 0.055:
				col = col.darkened(0.55)
			# Pentures en fer forgé
			if (absf(v - 0.26) < 0.045 or absf(v - 0.72) < 0.045) and u < 0.78:
				col = iron
			# Anneau / poignée dorée
			var d_knob := Vector2(u - 0.76, v - 0.50).length()
			if d_knob < 0.065 and d_knob > 0.032:
				col = Color(0.92, 0.74, 0.22)
			img.set_pixel(x, y, col)
	return _make_material("door", img, 0.82, Vector3.ONE)


static func get_stone_material() -> StandardMaterial3D:
	if _cache.has("stone"):
		return _cache["stone"]
	var s := 128
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	for y in range(s):
		var v := float(y) / float(s)
		for x in range(s):
			var u := float(x) / float(s)
			var n1 := _fbm_tile(u, v, 6, 55)
			var n2 := _tile_noise(u, v, 14, 67)
			var lum := lerpf(0.76, 1.06, n1 * 0.72 + n2 * 0.28)
			# Crevasses douces peintes
			if n1 < 0.24:
				lum *= 0.78
			img.set_pixel(x, y, Color(lum, lum * 1.01, lum * 0.96))
	return _make_material("stone", img, 0.90, Vector3(1.5, 1.5, 1.5), true)
