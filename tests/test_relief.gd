extends "res://tests/base_test.gd"
## Relieve (#210, parte 3): alturas generadas, zonas de inicio llanas, rampas, guardado y orden de dibujo.

const SEEDS: Array[int] = [1, 2, 3, 42, 777, 2026, 99999, 123456789]


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados: %s" % str(d.errors))
	return d


func test_misma_semilla_mismas_alturas() -> void:
	var d := _data()
	var a: GameState = MapGenerator.generate(42, d)
	var b: GameState = MapGenerator.generate(42, d)
	assert_eq(a.map.elevation, b.map.elevation, "alturas idénticas")
	var c: GameState = MapGenerator.generate(43, d)
	assert_true(a.map.elevation != c.map.elevation, "otra semilla, otro relieve")


func test_hay_tres_alturas_y_todas_entre_0_y_2() -> void:
	var d := _data()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		var counts: Array[int] = [0, 0, 0]
		for e in m.elevation:
			assert_true(e >= 0 and e <= 2, "altura %d válida" % e)
			counts[clampi(e, 0, 2)] += 1
		assert_true(counts[0] > m.elevation.size() / 3, "semilla %d: el llano es lo más común (%s)" % [seed_value, str(counts)])
		assert_true(counts[1] > 100, "semilla %d: hay colinas (%s)" % [seed_value, str(counts)])
		assert_true(counts[2] > 30, "semilla %d: hay mesetas (%s)" % [seed_value, str(counts)])


func test_zonas_de_inicio_y_recursos_garantizados_son_llanos() -> void:
	var d := _data()
	var r: int = ReliefGenerator.flat_radius(d)
	for seed_value in SEEDS:
		var s: GameState = MapGenerator.generate(seed_value, d)
		for z in d.start_positions():
			for y in range(z.y - r, z.y + r + 1):
				for x in range(z.x - r, z.x + r + 1):
					var p := Vector2i(x, y)
					if s.map.in_bounds(p):
						assert_eq(s.map.get_elevation(p), 0, "semilla %d: %s llano" % [seed_value, str(p)])
		# Los recursos de las dos zonas (los garantizados) caen dentro de las zonas llanas.
		for res: ResourceNode in s.resources.values():
			for z in d.start_positions():
				if maxi(absi(res.pos.x - z.x), absi(res.pos.y - z.y)) <= d.start_radius():
					assert_eq(s.map.get_elevation(res.pos), 0, "recurso %s en llano" % str(res.pos))


func test_cada_meseta_tiene_rampa() -> void:
	var d := _data()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		for comp: Array in ReliefGenerator.components(m, 2):
			var ramp: bool = false
			for c: Vector2i in comp:
				for dir in ReliefGenerator.DIRS4:
					if m.elevation_or_flat(c + dir) == 1:
						ramp = true
			assert_true(ramp, "semilla %d: la meseta con %s tiene una colina pegada" % [seed_value, str(comp[0])])


func test_el_agua_es_llana() -> void:
	var d := _data()
	var s: GameState = MapGenerator.generate(7, d)
	# Con agua puesta a mano antes de generar el relieve, esa casilla sigue siendo llana.
	var m: GameMap = GameMap.create(s.map.width, s.map.height)
	for y in m.height:
		for x in m.width:
			m.set_terrain(Vector2i(x, y), GameMap.TERRAIN_WATER if x % 2 == 0 else GameMap.TERRAIN_GRASS)
	ReliefGenerator.fill(m, 7, d)
	for y in m.height:
		for x in m.width:
			if m.get_terrain(Vector2i(x, y)) == GameMap.TERRAIN_WATER:
				assert_eq(m.get_elevation(Vector2i(x, y)), 0, "el agua es llana")


func test_guardar_y_cargar_conserva_alturas() -> void:
	var d := _data()
	var s: GameState = MapGenerator.generate(2026, d)
	var back: GameMap = GameMap.from_dict(JSON.parse_string(JSON.stringify(s.map.to_dict())))
	assert_eq(back.elevation, s.map.elevation, "alturas tras guardar y cargar")


func test_guardado_antiguo_sin_alturas_es_llano() -> void:
	var d := _data()
	var dict: Dictionary = MapGenerator.generate(5, d).map.to_dict()
	dict.erase("elevation")
	var m: GameMap = GameMap.from_dict(dict)
	assert_eq(m.elevation.size(), m.width * m.height, "tamaño correcto")
	for e in m.elevation:
		assert_eq(e, 0, "llano")


func test_alturas_invalidas_en_datos_se_detectan() -> void:
	var d := _data()
	d.biomes_data["relief"]["hill_threshold"] = 1.5
	assert_true(not d.validate(), "umbral fuera de rango")
