extends "res://tests/base_test.gd"
## El suelo del mapa solo se pinta donde el jugador ya ha explorado: las casillas nunca vistas no enseñan biomas, orillas,
## bordes ni minas, y su niebla es opaca (el terreno real no se transparenta).


func _view(seed_value: int = 11) -> IsoMapView:
	var session := GameSession.new()
	session.new_game(seed_value)
	var v := IsoMapView.new()
	v._ready()
	v.session = session
	v.refresh()
	return v


func test_ground_cells_to_paint_solo_pinta_lo_explorado() -> void:
	var w := 4
	var explored := PackedByteArray([0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	var painted := PackedByteArray()
	painted.resize(16)
	assert_eq(IsoMapView.ground_cells_to_paint(explored, painted, w), PackedInt32Array([1]))
	# Al explorar más, se repintan las vecinas ya pintadas (sus bordes y orillas dependían de lo desconocido).
	painted[1] = 1
	explored[2] = 1
	explored[9] = 1
	var todo: PackedInt32Array = IsoMapView.ground_cells_to_paint(explored, painted, w)
	assert_eq(todo, PackedInt32Array([1, 2, 9]), "las nuevas y su vecina pintada")
	# Una casilla del borde del mapa no se «envuelve» a la fila de al lado.
	explored = PackedByteArray([0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	painted = PackedByteArray([0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
	assert_eq(IsoMapView.ground_cells_to_paint(explored, painted, w), PackedInt32Array([3]),
		"la casilla 4 (otra fila) no es vecina de la 3")


func test_las_casillas_nunca_exploradas_no_tienen_suelo_ni_bordes() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var vis: Vision = s.vision_of(v.session.me)
	var painted := 0
	for y in s.map.height:
		for x in s.map.width:
			var p := Vector2i(x, y)
			var has_ground: bool = v.layer.get_cell_source_id(p) != -1
			if vis.is_explored(p) or vis.is_visible(p):
				assert_true(has_ground, "explorada: con suelo %s" % [p])
				painted += 1
			else:
				assert_true(not has_ground, "sin explorar: sin suelo %s" % [p])
				for fl: TileMapLayer in v.fringe_layers.values():
					assert_eq(fl.get_cell_source_id(p), -1, "sin explorar: sin bordes %s" % [p])
	assert_true(painted > 0 and painted < s.map.width * s.map.height, "se explora solo una parte del mapa")
	v.free()


func test_al_explorar_se_pinta_el_suelo_nuevo_y_se_repinta_el_vecino() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var vis: Vision = s.vision_of(v.session.me)
	# Una casilla fuera de lo explorado, pegada a lo explorado: tras explorarla aparece su suelo.
	var target := Vector2i(-1, -1)
	for y in s.map.height:
		for x in s.map.width:
			var p := Vector2i(x, y)
			if target.x < 0 and not vis.is_explored(p) and vis.is_explored(p + Vector2i(1, 0)) \
					and s.map.get_terrain(p) != GameMap.TERRAIN_WATER:
				target = p
	assert_true(target.x >= 0, "hay una casilla sin explorar junto a lo explorado")
	assert_eq(v.layer.get_cell_source_id(target), -1)
	vis.explored[target.y * s.map.width + target.x] = 1
	v._sync_shown_resources()
	assert_true(v.layer.get_cell_source_id(target) != -1, "recién explorada: con suelo")
	v.free()


func test_las_minas_no_conocidas_no_pintan_tierra_ni_se_delatan() -> void:
	var v := _view()
	var s: GameState = v.session.state
	var vis: Vision = s.vision_of(v.session.me)
	for r: ResourceNode in s.resources.values():
		if (r.type == "gold" or r.type == "stone") and not vis.knows_resource(r.id):
			assert_true(not v._ground_mines.has(r.pos), "mina desconocida: sin tierra bajo ella")
			assert_eq(v.layer.get_cell_source_id(r.pos), -1)
	v.free()


func test_la_orilla_y_los_bordes_no_insinuan_el_terreno_no_explorado() -> void:
	var s := GameState.new()
	s.map = GameMap.create(6, 3)
	# El agua de la columna 3 solo se ve desde la casilla de al lado (explorada); la tierra de la 4 no.
	s.map.set_terrain(Vector2i(3, 1), GameMap.TERRAIN_WATER)
	var explored := PackedByteArray()
	explored.resize(18)
	explored[1 * 6 + 3] = 1
	explored[1 * 6 + 2] = 1
	assert_eq(ArtVariation.shore_mask(s.map, Vector2i(3, 1)), 0b1111, "sin límite: toda la orilla")
	assert_eq(ArtVariation.shore_mask(s.map, Vector2i(3, 1), explored), 1 << 2, "solo el vecino explorado (-x)")


func test_la_niebla_de_lo_nunca_visto_es_opaca() -> void:
	var s := GameState.new()
	s.map = GameMap.create(8, 8)
	s.vision = Vision.create(8, 8)
	s.vision.visible[3 * 8 + 3] = 1
	s.vision.explored[3 * 8 + 3] = 1
	var fog := FogLayer.new()
	fog.update_from(s.vision)
	for p: Vector2i in [Vector2i(4, 3), Vector2i(3, 4), Vector2i(2, 3), Vector2i(3, 2)]:
		assert_eq(FogLayer.neighbor_mask(s.vision, p), 0, "nunca vista junto a lo visible: máscara 0 %s" % [p])
		assert_eq(fog.get_cell_atlas_coords(p), Vector2i(0, 0), "columna opaca %s" % [p])
	fog.free()
