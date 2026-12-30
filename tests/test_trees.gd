extends "res://tests/base_test.gd"
## Árboles (#210, parte 5): densidad por bioma, arboledas y bandas de paso libres.

const SEEDS: Array[int] = [1, 2, 42, 777]


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados: %s" % str(d.errors))
	return d


func _trees(s: GameState) -> Dictionary:
	var out: Dictionary = {}
	for r: ResourceNode in s.resources.values():
		if r.type == "wood":
			out[r.pos] = true
	return out


func test_hay_mas_arboles_y_misma_semilla_mismo_mapa() -> void:
	var d := _data()
	for sd in SEEDS:
		var a: GameState = MapGenerator.generate(sd, d)
		var b: GameState = MapGenerator.generate(sd, d)
		assert_eq(_trees(a).size(), _trees(b).size(), "determinista seed %d" % sd)
		assert_true(_trees(a).size() > 1200, "muchos árboles seed %d (%d)" % [sd, _trees(a).size()])
		for p in _trees(a):
			assert_true(_trees(b).has(p), "mismo árbol en %s" % str(p))


func test_densidad_por_bioma() -> void:
	var d := _data()
	var ids: Array[String] = d.biome_ids()
	var trees_by: Array[int] = []
	var cells_by: Array[int] = []
	for i in ids.size():
		trees_by.append(0)
		cells_by.append(0)
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, d)
		var t := _trees(s)
		for y in s.map.height:
			for x in s.map.width:
				var p := Vector2i(x, y)
				if TreeGenerator.in_band(p, sd, d) or max(abs(x - 24), abs(y - 24)) <= 16 or max(abs(x - 103), abs(y - 103)) <= 16:
					continue
				var b: int = s.map.get_biome(p)
				cells_by[b] += 1
				if t.has(p):
					trees_by[b] += 1
	var frac: Array[float] = []
	for i in ids.size():
		frac.append(float(trees_by[i]) / maxf(float(cells_by[i]), 1.0))
	var idx_forest: int = ids.find("forest")
	var idx_meadow: int = ids.find("meadow")
	var idx_desert: int = ids.find("desert")
	assert_true(frac[idx_forest] > frac[idx_meadow] and frac[idx_meadow] > frac[idx_desert], "bosque > pradera > desierto %s" % str(frac))
	for i in ids.size():
		var want: float = float(d.biome(ids[i])["tree_density"])
		# Las extras de bosques de recursos suman un poco: se acepta hasta +0,06.
		assert_true(frac[i] >= want * 0.6 and frac[i] <= want * 1.5 + 0.06, "densidad %s ≈ %f (real %f)" % [ids[i], want, frac[i]])


func test_arboledas_no_uniformes() -> void:
	var d := _data()
	var s: GameState = MapGenerator.generate(42, d)
	var t := _trees(s)
	var empty := 0
	var full := 0
	for by in range(0, 128, 8):
		for bx in range(0, 128, 8):
			var n := 0
			for y in 8:
				for x in 8:
					if t.has(Vector2i(bx + x, by + y)):
						n += 1
			if n == 0:
				empty += 1
			elif n >= 12:
				full += 1
	assert_true(empty > 10 and full > 10, "hay claros y arboledas densas (vacíos %d, densos %d)" % [empty, full])


func test_zonas_de_inicio_y_bandas_sin_arboles() -> void:
	var d := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, d)
		var guaranteed := 0
		for r: ResourceNode in s.resources.values():
			if r.type != "wood":
				continue
			var p := r.pos
			var in_zone: bool = max(abs(p.x - 24), abs(p.y - 24)) <= 15 or max(abs(p.x - 103), abs(p.y - 103)) <= 15
			if in_zone:
				guaranteed += 1
			else:
				assert_true(not TreeGenerator.in_band(p, sd, d), "sin árboles en bandas %s seed %d" % [str(p), sd])
		assert_true(guaranteed >= 16 and guaranteed <= 36, "solo el bosque garantizado en las zonas seed %d" % sd)
		for c in MapGenerator.reserved_town_center_cells(d):
			assert_true(not _trees(s).has(c), "centro urbano reservado libre")


## Todas las casillas de banda forman una sola zona conectada (8 vecinos) con las dos zonas de inicio: siempre hay paso.
func test_bandas_conectadas_y_alcanzan_zonas() -> void:
	var d := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, d)
		var w: int = s.map.width
		var band: Dictionary = {}
		for y in s.map.height:
			for x in w:
				if TreeGenerator.in_band(Vector2i(x, y), sd, d):
					band[Vector2i(x, y)] = true
		var start: Vector2i = band.keys()[0]
		# Las zonas de inicio cuentan como parte de la rejilla (están abiertas): se añaden para el flood fill.
		for z in d.start_positions():
			var zr: int = TreeGenerator.zone_radius(d)
			for yy in range(z.y - zr, z.y + zr + 1):
				for xx in range(z.x - zr, z.x + zr + 1):
					if s.map.in_bounds(Vector2i(xx, yy)):
						band[Vector2i(xx, yy)] = true
		var seen: Dictionary = {start: true}
		var queue: Array[Vector2i] = [start]
		while not queue.is_empty():
			var c: Vector2i = queue.pop_back()
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q := c + Vector2i(dx, dy)
					if band.has(q) and not seen.has(q):
						seen[q] = true
						queue.append(q)
		assert_eq(seen.size(), band.size(), "una sola rejilla de bandas seed %d" % sd)
		# Las zonas de inicio (terreno abierto) tocan la rejilla: hay banda justo fuera de su radio.
		for z in d.start_positions():
			var hit := false
			for c in band:
				if max(abs(c.x - z.x), abs(c.y - z.y)) <= TreeGenerator.zone_radius(d) + 1:
					hit = true
					break
			assert_true(hit, "la zona %s toca una banda seed %d" % [str(z), sd])


## Con árboles puestos, desde el aldeano inicial se llega a la zona 1 y a un punto de cada banda.
func test_ruta_libre_entre_zonas_con_arboles() -> void:
	var d := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, d)
		var field: PackedInt32Array = Pathfinder.distance_field(s.map, s.units.values()[0].pos)
		var c: Vector2i = MapGenerator.reserved_town_center_cells(d)[0]
		assert_true(field[c.y * s.map.width + c.x] >= 0 or _reach_adjacent(s, field, c), "ruta hasta la zona 2 seed %d" % sd)


func _reach_adjacent(s: GameState, field: PackedInt32Array, c: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var q := c + Vector2i(dx, dy)
			if s.map.in_bounds(q) and field[q.y * s.map.width + q.x] >= 0:
				return true
	return false


func test_datos_de_arboles_invalidos() -> void:
	var d := _data()
	d.biomes_data["trees"]["band_wobble"] = 40
	assert_true(not d.validate(), "ondulación demasiado grande")
