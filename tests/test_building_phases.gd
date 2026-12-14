extends "res://tests/base_test.gd"
## Fases de obra de los edificios (016): lo terminado queda idéntico píxel a píxel (FR-004, SC-003) y las
## celdas de obra 1 y 2 caben en su celda. Las sumas se tomaron del arte aprobado; cambian solo si Noe pide redibujar un edificio.

const CHECKSUMS := "res://tests/data/building_checksums.json"
const ART := "res://assets/art/"
## Margen en píxeles para la huella y el estandarte del campamento minero, que se redibuja entero.
const REDRAWN_MARGIN := 8


func _load(key: String) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path(ART + key + ".png"))
	if img == null:
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _sha(data: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(data)
	return ctx.finish().hex_encode()


## Celda `i` de una hoja en fila, como bytes RGBA (fila a fila).
func _cell_bytes(img: Image, fw: int, i: int) -> PackedByteArray:
	var out := PackedByteArray()
	for y in img.get_height():
		for x in range(i * fw, (i + 1) * fw):
			var c := img.get_pixel(x, y)
			out.append(c.r8)
			out.append(c.g8)
			out.append(c.b8)
			out.append(c.a8)
	return out


## Columnas y filas, ordenadas, de los píxeles opacos de la celda `i` desde la fila `y0`.
func _opaque(img: Image, fw: int, i: int, y0: int = 0) -> Array:
	var xs: Array[int] = []
	var ys: Array[int] = []
	for y in range(y0, img.get_height()):
		for x in fw:
			if img.get_pixel(i * fw + x, y).a8 > 0:
				xs.append(x)
				ys.append(y)
	xs.sort()
	ys.sort()
	return [xs, ys]


func _assert_near(got: Array, want: Array, what: String) -> void:
	assert_eq(got.size(), want.size(), "%s: no hay nada dibujado" % what)
	for k in got.size():
		assert_true(absi(got[k] - int(want[k])) <= REDRAWN_MARGIN, "%s: %s, antes %s" % [what, got, want])


func _catalog() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(ART + "catalog.json"))


func test_finished_buildings_are_pixel_identical() -> void:
	var sums: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CHECKSUMS))
	var cat := _catalog()
	for kind: String in sums:
		var want: Dictionary = sums[kind]
		var e: Dictionary = cat["building/" + kind]
		var fw: int = int(e["frame_size"][0])
		var sheet := _load("building/" + kind)
		var mask := _load("building/%s_mask" % kind)
		assert_true(sheet != null and mask != null, "%s: faltan hojas" % kind)
		if sheet == null or mask == null:
			continue
		if kind == "mining_camp":
			var ay: int = int(e["anchor"][1])
			var base: Array = _opaque(sheet, fw, 3, ay)
			var flag: Array = _opaque(mask, fw, 3)
			_assert_near([] if base[0].is_empty() else [base[0][0], base[1][0], base[0][-1], base[1][-1]],
				want["footprint"], "%s, huella" % kind)
			_assert_near([] if flag[0].is_empty() else [flag[0][flag[0].size() / 2], flag[1][flag[1].size() / 2]],
				want["banner"], "%s, estandarte" % kind)
			continue
		assert_eq(_sha(_cell_bytes(sheet, fw, 3)), want["cell3"], "%s: celda 3 cambiada" % kind)
		assert_eq(_sha(_cell_bytes(mask, fw, 3)), want["mask3"], "%s: máscara de la celda 3 cambiada" % kind)
		for part: Array in [["anim", "building/%s_anim" % kind], ["anim_mask", "building/%s_anim_mask" % kind],
				["icon", "ui/" + kind], ["portrait", "ui/portrait_" + kind]]:
			var img := _load(part[1])
			assert_true(img != null, "%s: falta %s" % [kind, part[1]])
			if img != null:
				assert_eq(_sha(img.get_data()), want[part[0]], "%s: %s cambiado" % [kind, part[1]])


func test_build_phase_cells_stay_inside_their_cell() -> void:
	var cat := _catalog()
	for kind: String in ["house", "lumber_camp", "mining_camp", "mill", "town_center"]:
		var e: Dictionary = cat["building/" + kind]
		var fw: int = int(e["frame_size"][0])
		var fh: int = int(e["frame_size"][1])
		var sheet := _load("building/" + kind)
		if sheet == null:
			continue
		for i in [1, 2]:
			var any := false
			var border := 0
			for y in fh:
				for x in fw:
					if sheet.get_pixel(i * fw + x, y).a8 == 0:
						continue
					any = true
					if x == 0 or y == 0 or x == fw - 1 or y == fh - 1:
						border += 1
			assert_true(any, "%s: celda de obra %d vacía" % [kind, i])
			assert_eq(border, 0, "%s: celda de obra %d toca el borde de su celda" % [kind, i])
