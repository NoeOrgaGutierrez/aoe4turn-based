extends "res://tests/base_test.gd"
## Relieve (#210, parte 3): alturas generadas, zonas de inicio llanas, rampas en 8 direcciones (sin paredes), guardado y dibujo.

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
	assert_eq(a.map.ramp, b.map.ramp, "rampas idénticas")
	var c: GameState = MapGenerator.generate(43, d)
	assert_true(a.map.elevation != c.map.elevation or a.map.ramp != c.map.ramp, "otra semilla, otro relieve")


func test_hay_llano_y_colinas_y_rampas() -> void:
	var d := _data()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		var hills: int = 0
		var ramps: int = 0
		for e in m.elevation:
			assert_true(e == 0 or e == 1, "altura %d válida (llano o colina)" % e)
			hills += e
		for r in m.ramp:
			assert_true(r >= 0 and r <= 14, "máscara de rampa %d válida" % r)
			ramps += 1 if r > 0 else 0
		assert_true(hills > 100, "semilla %d: hay colinas (%d)" % [seed_value, hills])
		assert_true(ramps > 0, "semilla %d: hay rampas" % seed_value)
		assert_true(m.elevation.size() - hills > m.elevation.size() / 3, "semilla %d: el llano es lo más común" % seed_value)


func test_el_suelo_es_continuo_sin_escalones() -> void:
	# En cada arista entre dos casillas la altura coincide en sus dos extremos: no hay desniveles en seco (ni paredes).
	var d := _data()
	for seed_value in SEEDS:
		var m: GameMap = MapGenerator.generate(seed_value, d).map
		for y in m.height - 1:
			for x in m.width - 1:
				for t in [0.0, 1.0]:
					# Arista entre (x, y) y (x + 1, y), y entre (x, y) y (x, y + 1).
					var a: float = m.height_at(Vector2(x + 0.999, y + t * 0.999))
					var b: float = m.height_at(Vector2(x + 1.001, y + t * 0.999))
					assert_true(absf(a - b) < 0.01, "semilla %d: sin escalón entre %d,%d y su vecina +x (%f)" % [seed_value, x, y, absf(a - b)])
					var a2: float = m.height_at(Vector2(x + t * 0.999, y + 0.999))
					var b2: float = m.height_at(Vector2(x + t * 0.999, y + 1.001))
					assert_true(absf(a2 - b2) < 0.01, "semilla %d: sin escalón entre %d,%d y su vecina +y" % [seed_value, x, y])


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
						assert_eq(s.map.get_ramp(p), 0, "semilla %d: %s sin rampa" % [seed_value, str(p)])
		# Los recursos de las dos zonas (los garantizados) caen dentro de las zonas llanas.
		for res: ResourceNode in s.resources.values():
			for z in d.start_positions():
				if maxi(absi(res.pos.x - z.x), absi(res.pos.y - z.y)) <= d.start_radius():
					assert_eq(s.map.get_elevation(res.pos), 0, "recurso %s en llano" % str(res.pos))


func _hill_map(cells: Array[Vector2i], w: int = 12, h: int = 12) -> GameMap:
	var hill := PackedByteArray()
	hill.resize(w * h)
	for c in cells:
		hill[c.y * w + c.x] = 1
	var m := GameMap.create(w, h)
	ReliefGenerator.set_ground(m, hill)
	return m


func _square(x0: int, y0: int, x1: int, y1: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			out.append(Vector2i(x, y))
	return out


func test_una_colina_cuadrada_tiene_las_8_direcciones_de_rampa() -> void:
	# Colina de 5×5 casillas (3..7): el núcleo llano es 3×3 y alrededor hay un anillo de 8 casillas de rampa por lado... en total
	# las 4 rectas, las 4 esquinas y ninguna otra.
	var m := _hill_map(_square(3, 3, 7, 7))
	var found: Dictionary = {}
	for y in m.height:
		for x in m.width:
			var p := Vector2i(x, y)
			if m.get_ramp(p) > 0:
				found[m.get_ramp(p)] = true
				assert_eq(m.get_elevation(p), 0, "la rampa tiene la altura de su lado bajo")
	for mask in GameMap.RAMP_8:
		assert_true(found.has(mask), "hay una rampa de máscara %d" % mask)
	assert_eq(found.size(), 8, "solo esas 8 (sin entrantes ni sillas en una colina cuadrada)")
	assert_eq(m.get_elevation(Vector2i(5, 5)), 1, "el centro es colina llana")
	assert_eq(m.get_ramp(Vector2i(4, 4)), 0, "…con su núcleo de 3×3")
	assert_eq(m.get_ramp(Vector2i(3, 3)), GameMap.RAMP_SE, "la esquina noroeste sube hacia el sureste")
	assert_eq(m.get_ramp(Vector2i(7, 7)), GameMap.RAMP_NW, "la esquina sureste sube hacia el noroeste")
	assert_eq(m.get_ramp(Vector2i(5, 3)), GameMap.RAMP_SE | GameMap.RAMP_SW, "el lado norte sube hacia +y")
	assert_eq(m.get_ramp(Vector2i(7, 5)), GameMap.RAMP_NW | GameMap.RAMP_SW, "el lado este sube hacia -x")


func test_colinas_pequenas_desaparecen_y_los_entrantes_tienen_rampa() -> void:
	var small := _hill_map(_square(3, 3, 4, 4))
	for y in small.height:
		for x in small.width:
			assert_eq(small.get_elevation(Vector2i(x, y)), 0, "una colina de 2×2 no deja nada")
			assert_eq(small.get_ramp(Vector2i(x, y)), 0)
	# Una L: el rincón entrante es una rampa de tres esquinas altas.
	var cells: Array[Vector2i] = _square(2, 2, 8, 8)
	for c in _square(6, 2, 8, 4):
		cells.erase(c)
	var l := _hill_map(cells)
	var corner: bool = false
	for y in l.height:
		for x in l.width:
			var r: int = l.get_ramp(Vector2i(x, y))
			if r in [7, 11, 13, 14]:
				corner = true
	assert_true(corner, "la L lleva una rampa de esquina entrante")


func test_altura_continua_en_una_rampa() -> void:
	var m := GameMap.create(6, 6)
	m.set_elevation(Vector2i(3, 2), 1)
	m.set_ramp(Vector2i(2, 2), GameMap.RAMP_NE | GameMap.RAMP_SE) # sube hacia +x
	assert_true(absf(m.height_at(Vector2(2.0, 2.5)) - 0.0) < 0.001, "lado bajo")
	assert_true(absf(m.height_at(Vector2(2.5, 2.5)) - 0.5) < 0.001, "mitad de la rampa")
	assert_true(absf(m.height_at(Vector2(2.99, 2.5)) - 0.99) < 0.001, "lado alto")
	assert_true(absf(m.height_at(Vector2(3.5, 2.5)) - 1.0) < 0.001, "la casilla de arriba")
	m.set_ramp(Vector2i(2, 2), GameMap.RAMP_NW | GameMap.RAMP_NE) # sube hacia -y
	assert_true(absf(m.height_at(Vector2(2.5, 2.25)) - 0.75) < 0.001, "hacia -y")
	m.set_ramp(Vector2i(2, 2), GameMap.RAMP_SE) # esquina: sube hacia el sureste
	assert_true(absf(m.height_at(Vector2(2.5, 2.5)) - 0.25) < 0.001, "centro de una esquina que sobresale")
	assert_true(absf(m.height_at(Vector2(2.999, 2.999)) - 1.0) < 0.01, "la esquina alta")
	assert_true(absf(m.height_at(Vector2(2.0, 2.0))) < 0.001, "la opuesta, baja")
	m.set_ramp(Vector2i(2, 2), GameMap.RAMP_NW | GameMap.RAMP_NE | GameMap.RAMP_SE) # esquina entrante
	assert_true(absf(m.height_at(Vector2(2.5, 2.5)) - 0.75) < 0.001, "centro de una esquina entrante")
	var back: GameMap = GameMap.from_dict(m.to_dict())
	assert_eq(back.get_ramp(Vector2i(2, 2)), 7, "el guardado conserva las rampas")


func test_el_agua_es_llana() -> void:
	var d := _data()
	var s: GameState = MapGenerator.generate(7, d)
	# Con agua puesta a mano antes de generar el relieve, esa casilla sigue siendo llana y sin rampa.
	var m: GameMap = GameMap.create(s.map.width, s.map.height)
	for y in m.height:
		for x in m.width:
			m.set_terrain(Vector2i(x, y), GameMap.TERRAIN_WATER if x % 2 == 0 else GameMap.TERRAIN_GRASS)
	ReliefGenerator.fill(m, 7, d)
	for y in m.height:
		for x in m.width:
			if m.get_terrain(Vector2i(x, y)) == GameMap.TERRAIN_WATER:
				assert_eq(m.get_elevation(Vector2i(x, y)), 0, "el agua es llana")
				assert_eq(m.get_ramp(Vector2i(x, y)), 0, "y sin rampa")


func test_guardar_y_cargar_conserva_alturas() -> void:
	var d := _data()
	var s: GameState = MapGenerator.generate(2026, d)
	var back: GameMap = GameMap.from_dict(JSON.parse_string(JSON.stringify(s.map.to_dict())))
	assert_eq(back.elevation, s.map.elevation, "alturas tras guardar y cargar")
	assert_eq(back.ramp, s.map.ramp, "rampas tras guardar y cargar")


func test_guardado_antiguo_sin_alturas_es_llano() -> void:
	var d := _data()
	var dict: Dictionary = MapGenerator.generate(5, d).map.to_dict()
	dict.erase("elevation")
	dict.erase("ramp")
	var m: GameMap = GameMap.from_dict(dict)
	assert_eq(m.elevation.size(), m.width * m.height, "tamaño correcto")
	for e in m.elevation:
		assert_eq(e, 0, "llano")
	for r in m.ramp:
		assert_eq(r, 0, "sin rampas")


func test_alturas_invalidas_en_datos_se_detectan() -> void:
	var d := _data()
	d.biomes_data["relief"]["hill_threshold"] = 1.5
	assert_true(not d.validate(), "umbral fuera de rango")


# --- Dibujo del relieve ---

func _flat_map(w: int = 12, h: int = 12) -> GameMap:
	return GameMap.create(w, h)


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
	var m := _hill_map(_square(3, 3, 9, 9), 16, 16)
	var v := _view(m)
	var top: Vector2 = v.cell_to_world(Vector2i(6, 6))
	assert_eq(top, v.layer.map_to_local(Vector2i(6, 6)) + Vector2(0, -16), "la colina se dibuja 16 px más arriba")
	assert_eq(v.world_to_cell(top), Vector2i(6, 6), "clic en la cara de arriba de la colina")
	# Una casilla llana lejos de la colina y una rampa se eligen por su centro.
	assert_eq(v.world_to_cell(v.cell_to_world(Vector2i(1, 14))), Vector2i(1, 14))
	assert_eq(v.world_to_cell(v.cell_to_world(Vector2i(6, 3))), Vector2i(6, 3), "clic en una rampa recta")
	assert_eq(v.world_to_cell(v.cell_to_world(Vector2i(3, 3))), Vector2i(3, 3), "clic en una rampa de esquina")
	# En un mapa llano la conversión es la de siempre.
	var flat := _view(_flat_map(16, 16))
	for y in 16:
		for x in 16:
			assert_eq(flat.world_to_cell(flat.cell_to_world(Vector2i(x, y))), Vector2i(x, y))
	flat.free()
	v.free()


func test_unidad_a_media_altura_en_rampa_y_se_dibuja_en_su_capa() -> void:
	var m := _hill_map(_square(3, 3, 9, 9), 16, 16)
	var v := _view(m)
	var flat_c: Vector2 = v.layer.map_to_local(Vector2i(6, 3))
	assert_eq(v.cell_to_world(Vector2i(6, 3)), flat_c + Vector2(0, -8), "el centro de una rampa recta queda a media subida (8 px)")
	var flat_d: Vector2 = v.layer.map_to_local(Vector2i(3, 3))
	assert_eq(v.cell_to_world(Vector2i(3, 3)), flat_d + Vector2(0, -4), "el de una esquina que sobresale, a un cuarto (4 px)")
	v.refresh()
	assert_true(v.ramp_layers[0].get_cell_source_id(Vector2i(6, 3)) != -1, "la rampa se dibuja en su capa")
	assert_true(v.ramp_layers[0].get_cell_source_id(Vector2i(3, 3)) != -1, "también la de esquina")
	assert_true(v.ground_layers[1].get_cell_source_id(Vector2i(6, 6)) != -1, "la colina está en su capa")
	assert_true(v.ground_layers[0].get_cell_source_id(Vector2i(6, 6)) != -1,
		"y debajo, su mismo suelo en el llano (tapado por la colina; asoma si la de delante no se ha visto)")
	v.free()


func test_el_arte_de_rampas_tiene_un_fotograma_por_mascara() -> void:
	var c := ArtCatalog.load_default()
	assert_eq(ReliefShape.RAMP_FRAMES, 14, "14 máscaras (1..14)")
	for key in ["terrain/rampa_grass", "terrain/rampa_sand", "terrain/rampa_snow", "terrain/rampa_leaf"]:
		assert_true(c.has_entry(key), "hay arte de %s" % key)
		assert_eq(int(c.get_entry(key)["frames"]), ReliefShape.RAMP_FRAMES, "un fotograma por máscara")
		var img: Image = c.get_texture(key).get_image()
		assert_eq(img.get_size(), Vector2i(ReliefShape.RAMP_TILE.x * ReliefShape.RAMP_FRAMES, ReliefShape.RAMP_TILE.y))
		for f in ReliefShape.RAMP_FRAMES:
			var mask: int = f + 1
			var used: Rect2i = img.get_region(Rect2i(f * 64, 0, 64, 64)).get_used_rect()
			# La cara sube por encima del rombo (fila 16) solo si la esquina de arriba del rombo (la noroeste) es alta.
			assert_eq(used.position.y < 16, (mask & GameMap.RAMP_NW) != 0, "%s fotograma %d" % [key, f])


func test_no_quedan_paredes() -> void:
	var c := ArtCatalog.load_default()
	for key in ["terrain/pared_grass", "terrain/pared_sand", "terrain/pared_snow", "terrain/pared_leaf"]:
		assert_true(not c.has_entry(key), "%s ya no existe" % key)


func test_limites_de_camara_incluyen_la_altura() -> void:
	var flat: GameMap = _flat_map(16, 16)
	var vf := _view(flat)
	var rf: Rect2 = vf.world_bounds()
	vf.free()
	var tall: GameMap = _flat_map(16, 16)
	tall.set_elevation(Vector2i(0, 0), 1)
	var vt := _view(tall)
	var rt: Rect2 = vt.world_bounds()
	vt.free()
	assert_eq(rt.position.y, rf.position.y - 16.0, "el borde de arriba cede lo que sube la colina")
	assert_eq(rt.end.y, rf.end.y, "el de abajo no cambia")


func test_lo_no_visto_se_dibuja_llano_y_sin_rampas() -> void:
	var m := _hill_map(_square(3, 3, 9, 9), 16, 16)
	var v := _view(m)
	v.session.state.vision = Vision.create(16, 16)
	v.refresh()
	var top: TileMapLayer = v.ground_layers[1]
	var flat: TileMapLayer = v.ground_layers[0]
	var ramp_layer: TileMapLayer = v.ramp_layers[0]
	var hill := Vector2i(6, 6)
	var ramp := Vector2i(6, 3)
	assert_eq(top.get_cell_source_id(hill), -1, "una colina no vista no sube: no delata el relieve")
	assert_true(flat.get_cell_source_id(hill) != -1, "se dibuja en el llano, oscurecida por la niebla")
	assert_eq(ramp_layer.get_cell_source_id(ramp), -1, "una rampa no vista no se dibuja")
	assert_eq(v.cell_to_world(hill), flat.map_to_local(hill), "la casilla no vista está a ras del llano")
	assert_eq(v.world_to_cell(flat.map_to_local(hill)), hill, "y se apunta como llana")
	# Al descubrirla aparece su relieve.
	for p in [hill, ramp]:
		v.session.state.vision.explored[p.y * 16 + p.x] = 1
	v._sync_shown_resources()
	assert_true(top.get_cell_source_id(hill) != -1, "explorada: la colina sube")
	assert_true(flat.get_cell_source_id(hill) != -1, "y deja su suelo debajo, para que no asome el fondo")
	assert_true(ramp_layer.get_cell_source_id(ramp) != -1, "y la rampa aparece")
	assert_eq(v.cell_to_world(hill), flat.map_to_local(hill) + ReliefShape.lift(1), "y se dibuja a su altura")
	v.free()
