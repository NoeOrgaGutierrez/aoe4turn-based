extends "res://tests/base_test.gd"
## Lo que el jugador no ha visto no se delata: ni la ruta o el plan de una orden, ni el reparto de destinos, ni el
## resaltado bajo el ratón dejan ver edificios, árboles o agua de una zona sin descubrir.

const ROW := 3


func _session(kind: String = "scout") -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.options = TroopTurns.TOGETHER.duplicate()
	s.state.map = GameMap.create(40, 40)
	s.state.vision = Vision.create(40, 40)
	s.state.rival_vision = Vision.create(40, 40, Unit.OWNER_RIVAL)
	var id: int = s.state.new_id()
	s.state.units[id] = Unit.create(id, kind, Vector2i(2, ROW), s.data)
	return s


func _hidden_rival_tc(s: GameSession, origin: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "town_center"
	b.owner = Unit.OWNER_RIVAL
	b.origin = origin
	b.size = Vector2i(3, 3)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _tree(s: GameSession, p: Vector2i) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = p
	r.remaining = 100
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	return r


func _straight(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return Pathfinder.find_path(GameMap.create(40, 40), from, to)


func test_la_ruta_prevista_no_rodea_un_edificio_sin_descubrir() -> void:
	var s := _session()
	_hidden_rival_tc(s, Vector2i(10, ROW - 1))
	var plan: Dictionary = s.preview_path(1, Vector2i(20, ROW))
	assert_eq(plan["path"], _straight(Vector2i(2, ROW), Vector2i(20, ROW)), "va recta: no sabe que hay algo")
	# Destino dentro del edificio oculto: la previsión no lo desplaza (con lo real, acabaría pegada a él).
	var inside: Dictionary = s.preview_path(1, Vector2i(11, ROW))
	var path: Array = inside["path"]
	assert_eq(path[path.size() - 1], Vector2i(11, ROW), "el destino no se mueve por un edificio que no conoce")


func test_la_ruta_prevista_si_rodea_lo_que_el_jugador_recuerda() -> void:
	var s := _session()
	var tc: Building = _hidden_rival_tc(s, Vector2i(10, ROW - 1))
	s.state.vision.explored.fill(1)
	s.state.vision.seen_buildings[tc.id] = {"kind": tc.kind, "owner": tc.owner, "origin": tc.origin, "size": tc.size,
		"complete": true, "progress": 0, "effort": 0, "ruined": false}
	var plan: Dictionary = s.preview_path(1, Vector2i(20, ROW))
	var path: Array = plan["path"]
	assert_true(not path.is_empty(), "hay ruta")
	for cell: Vector2i in path:
		assert_true(not tc.occupies(cell), "la ruta no cruza el edificio recordado %s" % [cell])


func test_la_ruta_prevista_ignora_el_agua_sin_explorar_y_respeta_la_explorada() -> void:
	var s := _session()
	for y in range(0, 40):
		s.state.map.set_terrain(Vector2i(10, y), GameMap.TERRAIN_WATER)
	s.state.map.set_terrain(Vector2i(10, 39), GameMap.TERRAIN_GRASS)
	var unknown: Dictionary = s.preview_path(1, Vector2i(20, ROW))
	assert_eq(unknown["path"], _straight(Vector2i(2, ROW), Vector2i(20, ROW)), "un río sin explorar no se intuye")
	s.state.vision.explored.fill(1)
	var known: Dictionary = s.preview_path(1, Vector2i(20, ROW))
	assert_true((known["path"] as Array).size() > (unknown["path"] as Array).size(), "explorado, sí lo rodea")


func test_ordenar_mover_a_una_casilla_oculta_ocupada_no_desplaza_el_destino() -> void:
	var s := _session("clubman") # un aldeano huiría de las flechas
	var tc: Building = _hidden_rival_tc(s, Vector2i(10, ROW - 1))
	var target := Vector2i(11, ROW)
	s.order_move([1], target)
	assert_eq(s.state.units[1].order.target_pos, target, "el destino es el pedido: no delata lo que hay")
	# Al llegar se ve que está ocupado: acaba en la casilla libre más cercana, pegada al edificio.
	var turns := 0
	while s.state.units[1].order != null and s.state.units[1].order.is_active() and turns < 8:
		s.end_turn()
		s.finish_resolution()
		turns += 1
	var u: Unit = s.state.units[1]
	assert_true(not tc.occupies(u.pos), "no se mete en el edificio")
	assert_true(tc.is_adjacent(u.pos) or u.pos.distance_to(Vector2(target)) <= 2.0, "acaba junto al destino")
	assert_true(u.order == null or not u.order.is_active(), "la orden se da por cumplida")


func test_el_plan_de_una_unidad_no_usa_edificios_ni_arboles_ocultos() -> void:
	var s := _session()
	_hidden_rival_tc(s, Vector2i(5, ROW - 1))
	_tree(s, Vector2i(9, ROW))
	s.order_move([1], Vector2i(30, ROW))
	var before: Dictionary = s.state.to_dict()
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, 1)
	assert_eq(s.state.to_dict(), before, "la previsualización no toca el estado")
	var turn: Array = plan["turn"]
	assert_true(not turn.is_empty(), "hay tramo de este turno")
	for cell: Vector2i in turn:
		assert_eq(cell.y, ROW, "el rastro va recto: no sabe lo que hay delante %s" % [cell])


func test_el_plan_si_usa_lo_recordado() -> void:
	var s := _session()
	var tc: Building = _hidden_rival_tc(s, Vector2i(5, ROW - 1))
	s.state.vision.explored.fill(1)
	s.state.vision.seen_buildings[tc.id] = {"kind": tc.kind, "owner": tc.owner, "origin": tc.origin, "size": tc.size,
		"complete": true, "progress": 0, "effort": 0, "ruined": false}
	s.order_move([1], Vector2i(30, ROW))
	var plan: Dictionary = TurnResolver.preview_unit(s.state, s.data, 1)
	var turn: Array = plan["turn"]
	assert_true(not turn.is_empty(), "hay tramo de este turno")
	for cell: Vector2i in turn:
		assert_true(not tc.occupies(cell), "el rastro rodea el edificio recordado %s" % [cell])


func test_el_mapa_conocido_y_su_cache() -> void:
	var s := _session()
	var vis: Vision = s.state.vision
	s.state.map.set_terrain(Vector2i(8, 8), GameMap.TERRAIN_WATER)
	s.state.map.set_terrain(Vector2i(9, 8), GameMap.TERRAIN_WATER)
	vis.explored[8 * 40 + 9] = 1
	var tc: Building = _hidden_rival_tc(s, Vector2i(20, 20))
	var k: GameMap = vis.known_map(s.state.map, s.data)
	assert_eq(k.get_terrain(Vector2i(8, 8)), GameMap.TERRAIN_GRASS, "agua sin explorar: parece hierba")
	assert_eq(k.get_terrain(Vector2i(9, 8)), GameMap.TERRAIN_WATER, "agua explorada: agua")
	assert_true(k.is_walkable(Vector2i(20, 20)), "edificio sin descubrir: no bloquea")
	assert_eq(s.state.map.get_terrain(Vector2i(8, 8)), GameMap.TERRAIN_WATER, "el mapa real no cambia")
	assert_true(vis.known_map(s.state.map, s.data) == k, "mientras nada cambie se reutiliza")
	vis.seen_buildings[tc.id] = {"kind": tc.kind, "owner": tc.owner, "origin": tc.origin, "size": tc.size,
		"complete": true, "progress": 0, "effort": 0, "ruined": false}
	var k2: GameMap = vis.known_map(s.state.map, s.data)
	assert_true(not k2.is_walkable(Vector2i(20, 20)), "al descubrirlo, bloquea")


func test_el_resaltado_del_raton_no_delata_lo_oculto() -> void:
	var session := GameSession.new()
	session.new_game(11)
	session.state.options = TroopTurns.TOGETHER.duplicate()
	var v := IsoMapView.new()
	v._ready()
	v.session = session
	v.refresh()
	var s: GameState = session.state
	var rival_tc: Building = null
	var rival_unit: Unit = null
	for b: Building in s.buildings.values():
		if b.owner == Unit.OWNER_RIVAL and b.kind == "town_center":
			rival_tc = b
	for u: Unit in s.units.values():
		if u.owner == Unit.OWNER_RIVAL:
			rival_unit = u
	var vis: Vision = s.vision_of(session.me)
	assert_true(rival_tc != null and not vis.is_explored(rival_tc.origin), "el centro urbano rival está sin descubrir")
	assert_true(v.hovered_buildings(rival_tc.origin).is_empty(), "sin resaltar un edificio oculto")
	assert_true(v.hovered_units(rival_unit.pos).is_empty(), "sin resaltar una unidad oculta")
	var mine: Unit = null
	for u: Unit in s.units.values():
		if u.owner == session.me and mine == null:
			mine = u
	assert_true(v.hovered_units(mine.pos).size() >= 1, "las propias sí")
	v.free()
