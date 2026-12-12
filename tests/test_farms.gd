extends "res://tests/base_test.gd"
## Tests de 005 (granjas). Centro urbano en (2,2) (3×3); molino terminado en (8,2).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.stocks["wood"] = 500
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.kind = "town_center"
	tc.size = Vector2i(3, 3)
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	s.state.rebuild_occupancy()
	return s


func _mill(s: GameSession, origin: Vector2i = Vector2i(8, 2), complete: bool = true) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "mill"
	b.size = Vector2i(2, 2)
	b.origin = origin
	b.complete = complete
	if not complete:
		b.effort = 4
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func test_setup_session() -> void:
	var s := _session()
	var m := _mill(s)
	assert_eq(s.state.buildings.size(), 2)
	assert_true(m.complete, "molino terminado")
	assert_eq(Order.TYPE_FARM, "granja")


func test_farm_order_roundtrip() -> void:
	var o := Order.new()
	o.type = Order.TYPE_FARM
	o.target_building_id = 7
	var r := Order.from_dict(o.to_dict())
	assert_eq(r.type, Order.TYPE_FARM)
	assert_eq(r.target_building_id, 7)


# --- US1: construir una granja junto a un molino o centro urbano ---

func _villager(s: GameSession, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "villager", pos, s.data)
	s.state.units[u.id] = u
	return u


func test_coste_exacto_al_ordenar() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	var r: Dictionary = s.order_build([u.id], "granja", Vector2i(10, 2))
	assert_true(r["ok"], "granja ordenada")
	assert_eq(int(s.state.stocks["wood"]), 440, "60 de madera")
	var b: Building = s.state.buildings[int(r["building_id"])]
	assert_eq(b.kind, "granja")
	assert_eq(b.size, Vector2i(3, 3))
	assert_true(not b.complete)


func test_sin_madera_rechazado() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	s.state.stocks["wood"] = 59
	var r: Dictionary = s.order_build([u.id], "granja", Vector2i(10, 2))
	assert_true(not r["ok"])
	assert_eq(r["reason"], "no_resources")
	assert_eq(int(s.state.stocks["wood"]), 59, "sin gasto")
	assert_eq(s.can_build(u.id, "granja", Vector2i(10, 2))["reason"], "no_resources")


func test_lejos_de_molino_y_centro_no_gasta() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	var r: Dictionary = s.order_build([u.id], "granja", Vector2i(20, 22))
	assert_true(not r["ok"])
	assert_eq(r["reason"], "not_near_dropoff")
	assert_eq(int(s.state.stocks["wood"]), 500, "SC-004: sin gasto")
	assert_eq(s.state.buildings.size(), 2, "sin obra")
	# Una casilla de hueco tampoco cuenta como adyacente.
	assert_eq(s.can_build(u.id, "granja", Vector2i(11, 2))["reason"], "not_near_dropoff")


func test_adyacente_al_centro_urbano() -> void:
	var s := _session()
	var u := _villager(s, Vector2i(10, 10))
	assert_true(s.can_build(u.id, "granja", Vector2i(5, 2))["ok"], "lado del centro urbano")


func test_adyacencia_diagonal_aceptada() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	# Molino 8..9 × 2..3; la granja 10..12 × 4..6 solo lo toca por la esquina.
	assert_true(s.can_build(u.id, "granja", Vector2i(10, 4))["ok"], "diagonal")


func test_molino_en_obra_no_cuenta() -> void:
	var s := _session()
	_mill(s, Vector2i(8, 2), false)
	var u := _villager(s, Vector2i(20, 20))
	assert_eq(s.can_build(u.id, "granja", Vector2i(10, 2))["reason"], "not_near_dropoff")


func test_rechazos_de_huella() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	# Casilla ocupada por un edificio.
	assert_eq(s.can_build(u.id, "granja", Vector2i(4, 3))["reason"], "blocked")
	# Recurso en la huella.
	var rn := ResourceNode.new()
	rn.id = s.state.new_id()
	rn.pos = Vector2i(11, 3)
	s.state.resources[rn.id] = rn
	s.state.rebuild_occupancy()
	assert_eq(s.can_build(u.id, "granja", Vector2i(10, 2))["reason"], "blocked")
	# Terreno no transitable.
	s.state.map.set_terrain(Vector2i(6, 2), GameMap.TERRAIN_WATER)
	assert_eq(s.can_build(u.id, "granja", Vector2i(5, 2))["reason"], "blocked")
	# Fuera del mapa (molino en el borde).
	_mill(s, Vector2i(36, 2))
	assert_eq(s.can_build(u.id, "granja", Vector2i(38, 2))["reason"], "out_of_bounds")


func test_construccion_termina_y_evento_built() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	var r: Dictionary = s.order_build([u.id], "granja", Vector2i(10, 2))
	var b: Building = s.state.buildings[int(r["building_id"])]
	var events: Array[Dictionary] = []
	s.turn_resolved.connect(func(e: Array[Dictionary]) -> void: events.append_array(e))
	var turns: int = 0
	while not b.complete and turns < 20:
		s.end_turn()
		turns += 1
	assert_true(b.complete, "granja terminada")
	assert_true(turns < 10, "SC-001: lista en menos de 10 turnos (%d)" % turns)
	var built: Array = events.filter(func(e: Dictionary) -> bool: return e["type"] == "built")
	assert_eq(built.size(), 1)
	assert_eq(int(built[0]["building_id"]), b.id)
	assert_eq(u.order.status, Order.STATUS_COMPLETED)
	assert_eq(u.state, Unit.State.IDLE, "constructor inactivo")


func test_cancelar_reembolsa_y_libera() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	var r: Dictionary = s.order_build([u.id], "granja", Vector2i(10, 2))
	assert_eq(int(s.state.stocks["wood"]), 440)
	assert_eq(s.can_build(u.id, "granja", Vector2i(10, 2))["reason"], "blocked", "huella bloqueada desde la orden")
	assert_true(s.cancel_construction(int(r["building_id"])))
	assert_eq(int(s.state.stocks["wood"]), 500, "SC-005: reembolso íntegro")
	assert_true(s.can_build(u.id, "granja", Vector2i(10, 2))["ok"], "casillas libres")


func test_varias_granjas_junto_al_mismo_molino() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	assert_true(s.order_build([u.id], "granja", Vector2i(10, 2))["ok"], "primera")
	assert_true(s.order_build([u.id], "granja", Vector2i(7, 4))["ok"], "segunda")
	assert_eq(int(s.state.stocks["wood"]), 380)


func test_solape_en_el_mismo_turno() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(20, 20))
	var v := _villager(s, Vector2i(21, 20))
	assert_true(s.order_build([u.id], "granja", Vector2i(10, 2))["ok"])
	var r: Dictionary = s.order_build([v.id], "granja", Vector2i(11, 3))
	assert_true(not r["ok"], "solapada")
	assert_eq(r["reason"], "blocked")
	assert_eq(int(s.state.stocks["wood"]), 440, "solo se paga una")


func test_ayuda_y_cancelacion_aceptan_granja() -> void:
	var s := _session()
	_mill(s)
	var u := _villager(s, Vector2i(13, 3))
	var v := _villager(s, Vector2i(13, 4))
	var r: Dictionary = s.order_build([u.id], "granja", Vector2i(10, 2))
	var id: int = int(r["building_id"])
	# max_builders = 1: ya hay un constructor activo.
	assert_eq(s.order_help_build([v.id], id)["reason"], "site_full")
	# Quien ya construye puede reasignarse a su propia obra.
	assert_true(s.order_help_build([u.id], id)["ok"])
	assert_true(s.cancel_construction(id))
