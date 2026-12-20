extends "res://tests/base_test.gd"
## Biomas y terreno del suelo (#210, parte 2): datos, reparto por semilla, zonas de inicio y guardado.

const SEEDS: Array[int] = [1, 2, 3, 42, 777, 2026, 99999, 123456789]


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados: %s" % str(d.errors))
	return d


func test_datos_de_biomas_validos() -> void:
	var d := _data()
	var ids: Array[String] = d.biome_ids()
	assert_eq(ids[0], "meadow", "la pradera es el bioma 0")
	for b in ["meadow", "forest", "desert", "snow"]:
		assert_true(ids.has(b), "existe el bioma %s" % b)
	for id in ids:
		for t in d.biome(id)["terrains"]:
			assert_true(d.terrain_id(String(t)) >= 0, "terreno %s definido" % t)


func test_datos_invalidos_se_detectan() -> void:
	var d := _data()
	d.biomes_data["biomes"]["forest"]["terrains"]["lava"] = 1.0
	assert_true(not d.validate(), "terreno desconocido")
	d = _data()
	d.biomes_data["biomes"]["forest"]["tree_density"] = 2.0
	assert_true(not d.validate(), "densidad fuera de rango")
	d = _data()
	d.biomes_data["biomes"]["desert"]["terrains"] = {"water": 1.0}
	assert_true(not d.validate(), "el suelo de un bioma debe ser transitable")


func test_misma_semilla_mismos_biomas() -> void:
	var d := _data()
	var a: GameState = MapGenerator.generate(42, d)
	var b: GameState = MapGenerator.generate(42, d)
	assert_eq(a.map.biome, b.map.biome, "biomas idénticos")
	assert_eq(a.map.terrain, b.map.terrain, "terreno idéntico")
	var c: GameState = MapGenerator.generate(43, d)
	assert_true(a.map.biome != c.map.biome, "otra semilla, otro reparto")


func test_hay_varios_biomas_con_terreno_propio() -> void:
	var d := _data()
	var ids: Array[String] = d.biome_ids()
	var names: Dictionary = d.terrain_names()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		var counts: Dictionary = {}
		for i in m.biome.size():
			counts[m.biome[i]] = int(counts.get(m.biome[i], 0)) + 1
			var terrain_name: String = names[m.terrain[i]]
			if terrain_name in ["deep_water", "ford", "mountain"]:
				continue
			var allowed: Dictionary = d.biome(ids[m.biome[i]])["terrains"]
			assert_true(allowed.has(terrain_name), "el suelo de la casilla %d es de su bioma" % i)
		assert_true(counts.size() >= 3, "semilla %d: al menos 3 biomas (hay %d)" % [seed_value, counts.size()])
		assert_true(int(counts.get(0, 0)) > m.biome.size() / 10, "semilla %d: la pradera es una parte grande" % seed_value)


func test_zonas_de_inicio_son_pradera() -> void:
	var d := _data()
	var r: int = d.start_radius()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		for s in d.start_positions():
			for y in range(s.y - r, s.y + r + 1):
				for x in range(s.x - r, s.x + r + 1):
					var p := Vector2i(x, y)
					if m.in_bounds(p):
						assert_eq(m.get_biome(p), 0, "semilla %d: %s es pradera" % [seed_value, p])
						assert_eq(m.get_terrain(p), GameMap.TERRAIN_GRASS, "semilla %d: %s es hierba" % [seed_value, p])


func test_biomes_en_manchas_grandes_no_casilla_a_casilla() -> void:
	var d := _data()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		var diff: int = 0
		var total: int = 0
		for y in m.height - 1:
			for x in m.width - 1:
				var p := Vector2i(x, y)
				total += 2
				diff += int(m.get_biome(p) != m.get_biome(p + Vector2i(1, 0)))
				diff += int(m.get_biome(p) != m.get_biome(p + Vector2i(0, 1)))
		assert_true(float(diff) / float(total) < 0.10, "semilla %d: fronteras poco frecuentes (%d/%d)" % [seed_value, diff, total])


func test_todos_los_biomas_son_transitables() -> void:
	var d := _data()
	for id in d.biome_ids():
		var terrains: Dictionary = d.biome(id)["terrains"]
		for terrain_name in terrains:
			assert_true(GameMap.terrain_walkable(d.terrain_id(String(terrain_name))),
				"%s es transitable en el bioma %s" % [terrain_name, id])
	var m := GameMap.create(1, 1)
	var p := Vector2i.ZERO
	for terrain in [GameMap.TERRAIN_GRASS, GameMap.TERRAIN_SAND, GameMap.TERRAIN_SNOW, GameMap.TERRAIN_LEAF]:
		m.set_terrain(p, terrain)
		assert_true(m.is_walkable(p), "el suelo de bioma %d se anda" % terrain)
	m.set_terrain(p, GameMap.TERRAIN_FORD)
	assert_true(m.is_walkable(p), "el vado se anda")
	assert_true(not m.is_buildable_ground(p), "el vado no permite construir")
	m.set_terrain(p, GameMap.TERRAIN_WATER)
	assert_true(not m.is_walkable(p), "el agua profunda no se anda")
	m.set_terrain(p, GameMap.TERRAIN_MOUNTAIN)
	assert_true(not m.is_walkable(p), "la montaña no se anda")


func test_guardar_y_cargar_conserva_biomas() -> void:
	var d := _data()
	var s: GameState = MapGenerator.generate(777, d)
	var m2: GameMap = GameMap.from_dict(JSON.parse_string(JSON.stringify(s.map.to_dict())))
	assert_eq(m2.biome, s.map.biome, "biomas tras guardar/cargar")
	assert_eq(m2.terrain, s.map.terrain, "terreno tras guardar/cargar")


func test_guardado_antiguo_sin_biomas_es_pradera() -> void:
	var old := {"width": 4, "height": 3, "terrain": [0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0]}
	var m: GameMap = GameMap.from_dict(old)
	assert_eq(m.biome.size(), 12, "un bioma por casilla")
	assert_eq(m.get_biome(Vector2i(1, 1)), 0, "pradera")
	assert_eq(m.get_terrain(Vector2i(1, 1)), GameMap.TERRAIN_WATER, "el agua se conserva")


func test_arte_de_suelo_en_el_catalogo() -> void:
	var c := ArtCatalog.load_default()
	var d := _data()
	for n in d.biomes_data["terrains"]:
		for key in d.biomes_data["terrains"][n]["art"]:
			assert_true(c.has_entry(String(key)), "el catálogo tiene %s" % key)
	for f in ["sand", "snow", "leaf"]:
		assert_eq(int(c.entries["terrain/fringe_%s" % f]["frames"]), 15, "borde %s: 15 máscaras" % f)
