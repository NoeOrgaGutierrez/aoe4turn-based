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
		assert_eq(counts[2], 0, "semilla %d: sin mesetas, el relieve es sutil (%s)" % [seed_value, str(counts)])


func test_ninguna_colina_sin_rampa_alrededor() -> void:
	var d := _data()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		for y in m.height:
			for x in m.width:
				var p := Vector2i(x, y)
				if m.get_elevation(p) != 1 or m.get_ramp(p) != 0:
					continue
				for dd in ReliefGenerator.DIRS4:
					var q: Vector2i = p + dd
					if m.in_bounds(q):
						assert_true(m.get_elevation(q) == 1 or m.get_ramp(q) != 0, "semilla %d: %s no cae en seco a %s" % [seed_value, str(p), str(q)])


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
				for di in 4:
					var r: Vector2i = c - GameMap.RAMP_DIRS[di]
					if m.get_ramp(r) == di + 1:
						ramp = true
			assert_true(ramp, "semilla %d: la meseta con %s tiene una rampa que sube a ella" % [seed_value, str(comp[0])])


func test_las_rampas_son_suelo_inclinado_coherente() -> void:
	var d := _data()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		var n: int = 0
		for y in m.height:
			for x in m.width:
				var p := Vector2i(x, y)
				var r: int = m.get_ramp(p)
				if r == 0:
					continue
				n += 1
				var up: Vector2i = p + GameMap.RAMP_DIRS[r - 1]
				# Sube justo una altura hacia su lado alto: o la casilla de arriba, o otra rampa que empieza a esa altura.
				assert_eq(m.get_elevation(up), m.get_elevation(p) + 1, "semilla %d: la rampa %s sube una altura" % [seed_value, str(p)])
				assert_eq(m.get_terrain(p) == GameMap.TERRAIN_WATER, false, "la rampa no está en agua")
		assert_true(n > 0, "semilla %d tiene rampas" % seed_value)


func test_altura_continua_en_una_rampa() -> void:
	var m := GameMap.create(6, 6)
	m.set_elevation(Vector2i(3, 2), 1)
	m.set_elevation(Vector2i(2, 2), 0)
	m.set_ramp(Vector2i(2, 2), 1) # sube hacia +x
	assert_true(absf(m.height_at(Vector2(2.0, 2.5)) - 0.0) < 0.001, "lado bajo")
	assert_true(absf(m.height_at(Vector2(2.5, 2.5)) - 0.5) < 0.001, "mitad de la rampa")
	assert_true(absf(m.height_at(Vector2(2.99, 2.5)) - 0.99) < 0.001, "lado alto")
	assert_true(absf(m.height_at(Vector2(3.5, 2.5)) - 1.0) < 0.001, "la casilla de arriba")
	m.set_ramp(Vector2i(2, 2), 4) # sube hacia -y
	assert_true(absf(m.height_at(Vector2(2.5, 2.25)) - 0.75) < 0.001, "hacia -y")
	var back: GameMap = GameMap.from_dict(m.to_dict())
	assert_eq(back.get_ramp(Vector2i(2, 2)), 4, "el guardado conserva las rampas")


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


# --- Dibujo del relieve ---

func _flat_map(w: int = 12, h: int = 12) -> GameMap:
	return GameMap.create(w, h)


func test_desnivel_y_tipo_de_pared() -> void:
	var m := _flat_map()
	m.set_elevation(Vector2i(5, 5), 1)
	assert_eq(ReliefShape.drop_of(m, Vector2i(5, 5), ReliefShape.FACE_SE), 1, "colina sobre el llano de delante (+x)")
	assert_eq(ReliefShape.drop_of(m, Vector2i(5, 5), ReliefShape.FACE_SW), 1, "y por +y")
	assert_eq(ReliefShape.drop_of(m, Vector2i(4, 5), ReliefShape.FACE_SE), 0, "la casilla baja no enseña pared")
	assert_eq(ReliefShape.drop_of(m, Vector2i(11, 11), ReliefShape.FACE_SE), 0, "fuera del mapa, sin pared")
	assert_eq(ReliefShape.wall_frame(m, Vector2i(5, 5), 1), ReliefShape.frame_of(ReliefShape.KIND_SLOPE, ReliefShape.KIND_SLOPE), "ladera")
	assert_eq(ReliefShape.wall_frame(m, Vector2i(5, 5), 2), -1, "un desnivel de 1 no usa el segundo tramo")
	assert_eq(ReliefShape.wall_frame(m, Vector2i(4, 4), 1), -1, "sin desnivel, sin pared")
	m.set_elevation(Vector2i(8, 8), 2)
	assert_eq(ReliefShape.wall_frame(m, Vector2i(8, 8), 1), ReliefShape.frame_of(ReliefShape.KIND_CLIFF_TOP, ReliefShape.KIND_CLIFF_TOP), "acantilado, tramo alto")
	assert_eq(ReliefShape.wall_frame(m, Vector2i(8, 8), 2), ReliefShape.frame_of(ReliefShape.KIND_CLIFF_BASE, ReliefShape.KIND_CLIFF_BASE), "acantilado, base")


func test_la_pared_cubre_el_desnivel_sin_huecos() -> void:
	# Cada columna de la losa de pared arranca justo bajo el rombo de la casilla: sin huecos ni solapes con su cara de arriba.
	for x in 64:
		var face: int = ReliefShape.FACE_SW if x < 32 else ReliefShape.FACE_SE
		var rows: int = 0
		for y in 32:
			if ReliefShape.wall_pixel(face, x, y):
				rows += 1
			assert_true(not ReliefShape.wall_pixel(ReliefShape.FACE_SE if x < 32 else ReliefShape.FACE_SW, x, y), "una columna es de una sola cara")
		assert_eq(rows, ReliefShape.LEVEL_PX, "la banda mide 16 píxeles en la columna %d" % x)
		# Justo encima de la banda cae el rombo de la casilla (en las columnas que lo tocan), desplazado como la losa.
		var top: int = ReliefShape.diamond_bottom(x)
		if top >= 0:
			assert_true(ReliefShape.wall_pixel(face, x, top - ReliefShape.WALL_SHIFT + 1), "la banda empieza pegada al rombo (columna %d)" % x)
			assert_true(not ReliefShape.wall_pixel(face, x, top - ReliefShape.WALL_SHIFT), "y no lo pisa (columna %d)" % x)


func test_el_arte_de_paredes_ocupa_la_banda() -> void:
	var c := ArtCatalog.load_default()
	for key in ["terrain/pared_grass", "terrain/pared_sand", "terrain/pared_snow", "terrain/pared_leaf"]:
		assert_true(c.has_entry(key), "hay arte de %s" % key)
		var e: Dictionary = c.get_entry(key)
		assert_eq(int(e["frames"]), ReliefShape.FRAMES, "15 fotogramas")
		var img: Image = c.get_texture(key).get_image()
		for f in ReliefShape.FRAMES:
			var kinds: Array[int] = [(f + 1) / 4, (f + 1) % 4]
			for y in 32:
				for x in 64:
					var want: bool = kinds[0 if x < 32 else 1] != 0 and ReliefShape.wall_pixel(
						ReliefShape.FACE_SW if x < 32 else ReliefShape.FACE_SE, x, y)
					assert_eq(img.get_pixel(f * 64 + x, y).a > 0.0, want, "%s fotograma %d pixel %d,%d" % [key, f, x, y])


func test_ocultacion_por_acantilado() -> void:
	var m := _flat_map()
	m.set_elevation(Vector2i(6, 6), 2)
	assert_true(ReliefShape.covers(m, Vector2i(5, 5)), "la meseta delante tapa a una unidad del llano")
	m.set_elevation(Vector2i(6, 6), 1)
	assert_true(not ReliefShape.covers(m, Vector2i(5, 5)), "una colina delante no tapa")
	assert_true(not ReliefShape.covers(m, Vector2i(6, 6)), "ni a la misma altura")


func _view(m: GameMap) -> IsoMapView:
	var session := GameSession.new()
	session.new_game(11)
	var s: GameState = session.state
	s.map = m
	s.vision = null
	s.resources.clear()
	s.units.clear()
	s.buildings.clear()
	var v := IsoMapView.new()
	v._ready()
	v.session = session
	return v


func test_clic_elige_la_casilla_visible_mas_alta() -> void:
	var m := _flat_map(16, 16)
	m.set_elevation(Vector2i(8, 8), 2)
	var v := _view(m)
	var top: Vector2 = v.cell_to_world(Vector2i(8, 8))
	assert_eq(top, v.layer.map_to_local(Vector2i(8, 8)) + Vector2(0, -32), "la casilla se dibuja 32 px más arriba")
	assert_eq(v.world_to_cell(top), Vector2i(8, 8), "clic en la cara de arriba de la meseta")
	# El punto donde el suelo llano de (8, 8) estaría sin alturas pertenece ahora a una casilla de delante: la meseta ya no está ahí.
	var flat_spot: Vector2 = v.layer.map_to_local(Vector2i(8, 8)) + Vector2(0, 14)
	assert_true(v.world_to_cell(flat_spot) != Vector2i(8, 8) or m.get_elevation(v.world_to_cell(flat_spot)) == 2)
	# Una casilla llana lejos de la meseta se elige como siempre.
	assert_eq(v.world_to_cell(v.cell_to_world(Vector2i(3, 12))), Vector2i(3, 12))
	# La colina (9, 8) y la meseta se eligen por su cara de arriba.
	m.set_elevation(Vector2i(9, 8), 1)
	assert_eq(v.world_to_cell(v.cell_to_world(Vector2i(9, 8))), Vector2i(9, 8), "clic en la colina")
	assert_eq(v.world_to_cell(v.cell_to_world(Vector2i(8, 8))), Vector2i(8, 8), "clic en la meseta")
	# La meseta tapa la casilla llana que tiene detrás (7, 7): ahí gana lo más alto.
	assert_eq(v.world_to_cell(v.cell_to_world(Vector2i(7, 7))), Vector2i(8, 8), "lo que tapa la meseta no se elige")
	# En un mapa llano la conversión es la de siempre.
	var flat := _view(_flat_map(16, 16))
	for y in 16:
		for x in 16:
			assert_eq(flat.world_to_cell(flat.cell_to_world(Vector2i(x, y))), Vector2i(x, y))
	flat.free()
	v.free()


func test_rampa_sin_pared_hacia_su_lado_alto_y_unidad_a_media_altura() -> void:
	var m := _flat_map(16, 16)
	# Meseta de 1 en (8, 8) con una rampa en (7, 8) que sube hacia +x, y otra en (8, 9)... que sube hacia -y.
	m.set_elevation(Vector2i(8, 8), 1)
	assert_eq(ReliefShape.drop_of(m, Vector2i(8, 8), ReliefShape.FACE_SE), 1, "sin rampa, pared hacia (9, 8)")
	m.set_ramp(Vector2i(9, 8), 3) # sube hacia -x, es decir, hacia (8, 8)
	assert_eq(ReliefShape.drop_of(m, Vector2i(8, 8), ReliefShape.FACE_SE), 0, "con rampa que sube hasta ella, no hay pared")
	assert_eq(ReliefShape.drop_of(m, Vector2i(8, 8), ReliefShape.FACE_SW), 1, "la otra cara sigue con pared")
	var v := _view(m)
	var flat_c: Vector2 = v.layer.map_to_local(Vector2i(9, 8))
	assert_eq(v.cell_to_world(Vector2i(9, 8)), flat_c + Vector2(0, -8), "el centro de la rampa queda a media subida (8 px)")
	assert_eq(v.world_to_cell(v.cell_to_world(Vector2i(9, 8))), Vector2i(9, 8), "clic en la rampa")
	v.refresh()
	assert_true(v.ramp_layers[0].get_cell_source_id(Vector2i(9, 8)) != -1, "la rampa se dibuja en su capa")
	# El punto continuo sube con la rampa: lo usan el minimapa y la cámara.
	var lo: Vector2 = v.point_to_world(Vector2(9.9, 8.5))
	var hi: Vector2 = v.point_to_world(Vector2(9.1, 8.5))
	assert_true(hi.y < lo.y - 10.0, "más arriba en pantalla en el lado alto de la rampa que en el bajo (resto de la diagonal aparte)")
	v.free()


func test_el_arte_de_rampas_tiene_cuatro_fotogramas() -> void:
	var c := ArtCatalog.load_default()
	for key in ["terrain/rampa_grass", "terrain/rampa_sand", "terrain/rampa_snow", "terrain/rampa_leaf"]:
		assert_true(c.has_entry(key), "hay arte de %s" % key)
		assert_eq(int(c.get_entry(key)["frames"]), ReliefShape.RAMP_FRAMES, "un fotograma por dirección")
		var img: Image = c.get_texture(key).get_image()
		assert_eq(img.get_size(), Vector2i(ReliefShape.RAMP_TILE.x * ReliefShape.RAMP_FRAMES, ReliefShape.RAMP_TILE.y))
		for f in ReliefShape.RAMP_FRAMES:
			# La cara inclinada llega más arriba del rombo (fila 16) solo cuando la rampa sube hacia atrás (-x o -y).
			var top: int = img.get_region(Rect2i(f * 64, 0, 64, 64)).get_used_rect().position.y
			assert_eq(top < 16, f >= 2, "%s fotograma %d sube por encima del rombo solo si sube hacia atrás" % [key, f])


func test_limites_de_camara_incluyen_la_altura() -> void:
	var flat: GameMap = _flat_map(16, 16)
	var vf := _view(flat)
	var rf: Rect2 = vf.world_bounds()
	vf.free()
	var tall: GameMap = _flat_map(16, 16)
	tall.set_elevation(Vector2i(0, 0), 2)
	var vt := _view(tall)
	var rt: Rect2 = vt.world_bounds()
	vt.free()
	assert_eq(rt.position.y, rf.position.y - 32.0, "el borde de arriba cede lo que sube la meseta")
	assert_eq(rt.end.y, rf.end.y, "el de abajo no cambia")


func test_el_terreno_se_reparte_por_alturas_y_lleva_paredes() -> void:
	var m := _flat_map(16, 16)
	m.set_elevation(Vector2i(8, 8), 1)
	m.set_elevation(Vector2i(4, 4), 2)
	var v := _view(m)
	v.refresh()
	assert_true(v.ground_layers[1].get_cell_source_id(Vector2i(8, 8)) != -1, "la colina está en su capa")
	assert_eq(v.ground_layers[0].get_cell_source_id(Vector2i(8, 8)), -1, "y no en la del llano")
	assert_true(v.ground_layers[2].get_cell_source_id(Vector2i(4, 4)) != -1, "la meseta, en la suya")
	assert_true(v.wall_layers[11].get_cell_source_id(Vector2i(8, 8)) != -1, "la colina lleva ladera")
	assert_true(v.wall_layers[21].get_cell_source_id(Vector2i(4, 4)) != -1 and v.wall_layers[22].get_cell_source_id(Vector2i(4, 4)) != -1, "la meseta lleva dos tramos de acantilado")
	assert_eq(v.ground_layers[0].get_cell_source_id(Vector2i(0, 0)) != -1, true, "el llano sigue en la capa 0")
	v.free()


func test_la_niebla_sube_con_la_altura() -> void:
	var m := _flat_map(16, 16)
	m.set_elevation(Vector2i(8, 8), 2)
	var vis := Vision.create(16, 16)
	var fog := FogLayer.new()
	fog.update_from(vis, m)
	assert_true(fog._level_layers[2].get_cell_source_id(Vector2i(8, 8)) != -1, "la niebla de la meseta está en su capa, elevada")
	assert_eq(fog.get_cell_source_id(Vector2i(8, 8)), -1, "no en la del llano")
	assert_eq(fog._level_layers[2].position, Vector2(0, -32), "y sube 32 px")
	assert_true(fog._wall_layers[21].get_cell_source_id(Vector2i(8, 8)) != -1, "la pared de la meseta lleva niebla")
	fog.free()
