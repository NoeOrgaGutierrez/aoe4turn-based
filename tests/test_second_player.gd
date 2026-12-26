extends "res://tests/base_test.gd"
## Segundo jugador en la simulación (#222, parte 1): dueño, reservas, población y visión por jugador.


func _game(seed_value: int = 7) -> GameSession:
	var s := GameSession.new()
	s.new_game(seed_value)
	return s


func _units_of(s: GameSession, owner: String, kind: String = "") -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = s.state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = s.state.units[id]
		if u.owner == owner and (kind == "" or u.kind == kind):
			out.append(u)
	return out


func _tc(s: GameSession, owner: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.kind == "town_center" and b.owner == owner:
			return b
	return null


func test_partida_nueva_tiene_rival_en_la_zona_2() -> void:
	var s := _game()
	var mine: Building = _tc(s, "player")
	var rtc: Building = _tc(s, "rival")
	assert_true(rtc != null, "centro urbano del rival")
	assert_eq(_units_of(s, "rival", "villager").size(), s.data.initial_villagers(), "aldeanos del rival")
	assert_eq(_units_of(s, "rival", "scout").size(), s.data.initial_scouts(), "explorador del rival")
	var size: Vector2i = s.data.map_size()
	assert_eq(rtc.origin, MapGenerator.mirror(mine.origin + mine.size - Vector2i.ONE, size), "espejo del centro urbano")
	var near: Vector2i = s.data.start_positions()[1]
	for u in _units_of(s, "rival"):
		assert_true(maxi(absi(u.pos.x - near.x), absi(u.pos.y - near.y)) <= s.data.start_radius(), "en la zona 2")
		assert_true(rtc.is_adjacent(u.pos), "junto a su centro urbano")
	assert_eq(s.state.rival_stocks, s.state.stocks, "mismas reservas iniciales")
	assert_eq(s.population("rival"), s.population("player"), "misma población inicial")


func test_unidades_del_rival_estan_quietas() -> void:
	var s := _game()
	s.rival_ai_enabled = false
	var before: Dictionary = {}
	for u in _units_of(s, "rival"):
		before[u.id] = u.pos
	for i in 5:
		s.end_turn()
	for u in _units_of(s, "rival"):
		assert_eq(u.pos, before[u.id], "el rival no se mueve en la parte 1")
	assert_eq(s.state.rival_stocks, s.state.stocks, "sin tocar reservas")


func test_colores_de_jugador_distintos_en_los_datos() -> void:
	var d := GameData.new()
	assert_true(d.load_all(), "datos válidos: %s" % str(d.errors))
	assert_true(d.player_color("player") != d.player_color("rival"), "colores distintos")
	assert_eq(d.player_start("player"), 0)
	assert_eq(d.player_start("rival"), 1)
	var c: Color = d.player_color("rival")
	var raider := Color(0.9, 0.2, 0.15)
	assert_true(absf(c.r - raider.r) + absf(c.g - raider.g) + absf(c.b - raider.b) > 0.2, "distinto del rojo de los saqueadores")


func test_reservas_por_jugador() -> void:
	var s := _game()
	var p: Building = _tc(s, "player")
	var r: Building = _tc(s, "rival")
	assert_true(s.queue_unit(r.id, "villager", "rival"), "el rival encarga un aldeano")
	assert_eq(s.state.rival_stocks["food"], 300, "paga el rival")
	assert_eq(s.state.stocks["food"], 350, "el jugador no paga")
	assert_true(s.queue_unit(p.id, "villager"), "el jugador encarga otro")
	assert_eq(s.state.stocks["food"], 300)
	assert_true(s.cancel_queued(r.id, 0, "rival"), "cancelar reembolsa al rival")
	assert_eq(s.state.rival_stocks["food"], 350)
	assert_eq(s.state.stocks["food"], 300, "el reembolso no toca al jugador")


func test_poblacion_por_jugador() -> void:
	var s := _game()
	var r: Building = _tc(s, "rival")
	var before: Dictionary = s.population("player")
	assert_true(s.queue_unit(r.id, "villager", "rival"))
	assert_eq(s.population("rival")["current"], before["current"] + 1, "la cola cuenta al rival")
	assert_eq(s.population("player"), before, "y no al jugador")
	assert_eq(s.population("rival")["max"], before["max"], "tope propio")


func test_ordenes_solo_sobre_lo_propio() -> void:
	var s := _game()
	var enemy: Unit = _units_of(s, "rival", "villager")[0]
	var mine: Unit = _units_of(s, "player", "villager")[0]
	var pos: Vector2i = enemy.pos
	s.order_move([enemy.id] as Array[int], Vector2i(30, 30))
	assert_eq(enemy.order, null, "el jugador no manda al rival")
	s.order_move([mine.id] as Array[int], Vector2i(30, 30), "rival")
	assert_eq(mine.order, null, "el rival no manda al jugador")
	assert_eq(enemy.pos, pos)
	var p_tc: Building = _tc(s, "player")
	assert_true(not s.queue_unit(p_tc.id, "villager", "rival"), "el rival no produce en edificios ajenos")
	assert_true(not s.queue_unit(_tc(s, "rival").id, "villager"), "el jugador no produce en edificios ajenos")
	assert_eq(s.state.stocks["food"], 350)


func test_vision_propia_de_cada_jugador() -> void:
	var s := _game()
	var v: Vision = s.state.vision
	var rv: Vision = s.state.rival_vision
	assert_eq(v.owner, "player")
	assert_eq(rv.owner, "rival")
	var rtc: Building = _tc(s, "rival")
	var ptc: Building = _tc(s, "player")
	assert_true(rv.is_visible(rtc.origin), "el rival ve su base")
	assert_true(not v.is_visible(rtc.origin), "el jugador no ve la base del rival")
	assert_true(v.is_visible(ptc.origin), "el jugador ve la suya")
	assert_true(not rv.is_visible(ptc.origin), "el rival no ve la base del jugador")
	assert_true(not v.knows_building(rtc.id), "el jugador no recuerda lo que no vio")
	assert_true(not rv.knows_building(ptc.id), "el rival tampoco")
	assert_true(rv.knows_building(rtc.id), "el rival recuerda su centro urbano")
	var rscout: Unit = _units_of(s, "rival", "scout")[0]
	assert_true(not v.is_visible(rscout.pos), "una unidad del rival no ve para el jugador")


func test_edificio_rival_visto_se_recuerda_en_la_niebla() -> void:
	var s := _game()
	var rtc: Building = _tc(s, "rival")
	var scout: Unit = _units_of(s, "player", "scout")[0]
	scout.pos = rtc.origin + Vector2i(-3, 0)
	s.state.update_visions(s.data)
	assert_true(s.state.vision.knows_building(rtc.id), "el jugador ve el centro urbano rival")
	assert_eq(s.state.vision.seen_buildings[rtc.id]["owner"], "rival", "recuerda de quién es")
	scout.pos = ptc_far(s)
	s.state.update_visions(s.data)
	assert_true(s.state.vision.knows_building(rtc.id), "sigue recordado fuera de la vista")
	assert_true(not s.state.vision.is_visible(rtc.origin), "pero ya no se ve")


func ptc_far(s: GameSession) -> Vector2i:
	return _tc(s, "player").origin + Vector2i(0, 3)


func test_el_rival_deposita_solo_en_lo_suyo() -> void:
	var s := _game()
	var p_tc: Building = _tc(s, "player")
	var r_tc: Building = _tc(s, "rival")
	var d1: Building = TurnResolver._depot(s.state, s.data, r_tc.origin, "wood", "rival")
	assert_eq(d1.id, r_tc.id)
	var d2: Building = TurnResolver._depot(s.state, s.data, r_tc.origin, "wood", "player")
	assert_eq(d2.id, p_tc.id, "cada uno su depósito aunque el ajeno esté más lejos")
	# Un aldeano del rival que recolecta deposita en las reservas del rival.
	var vill: Unit = _units_of(s, "rival", "villager")[0]
	vill.carry_type = "wood"
	vill.carry_amount = 10
	vill.pos = r_tc.adjacent_cells()[0]
	var rest: Array[Dictionary] = []
	var traveled: Array[Vector2i] = []
	TurnResolver._deposit_trip(s.state, s.data, vill, {}, 4, traveled, rest)
	assert_eq(s.state.rival_stocks["wood"], 210, "reserva del rival")
	assert_eq(s.state.stocks["wood"], 200, "reserva del jugador intacta")


func test_nacidos_del_rival_son_del_rival() -> void:
	var s := _game()
	var r_tc: Building = _tc(s, "rival")
	assert_true(s.queue_unit(r_tc.id, "villager", "rival"))
	for i in 3:
		s.end_turn()
	assert_eq(_units_of(s, "rival", "villager").size(), s.data.initial_villagers() + 1, "nace un aldeano del rival")
	assert_eq(_units_of(s, "player", "villager").size(), s.data.initial_villagers())


func test_construccion_del_rival_usa_sus_reservas_y_su_niebla() -> void:
	var s := _game()
	var vill: Unit = _units_of(s, "rival", "villager")[0]
	var rtc: Building = _tc(s, "rival")
	var origin: Vector2i = rtc.origin + Vector2i(-4, 0)
	var res: Dictionary = s.order_build([vill.id] as Array[int], "house", origin, "rival")
	assert_true(res["ok"], "el rival construye una casa: %s" % res["reason"])
	assert_eq(s.state.buildings[res["building_id"]].owner, "rival")
	assert_eq(s.state.rival_stocks["wood"], 200 - s.state.mods_of("rival", s.data).building_cost("house")["wood"])
	assert_eq(s.state.stocks["wood"], 200, "el jugador no paga")
	var far: Dictionary = s.order_build([vill.id] as Array[int], "house", rtc.origin + Vector2i(-40, 0), "rival")
	assert_eq(far["reason"], "unexplored", "el rival no construye donde no ha explorado")


func test_guardado_incluye_al_rival() -> void:
	var s := _game()
	var r_tc: Building = _tc(s, "rival")
	s.queue_unit(r_tc.id, "villager", "rival")
	for i in 2:
		s.end_turn()
	var d: Dictionary = s.state.to_dict()
	var loaded: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(d)), s.data)
	assert_true(loaded != null, "se carga")
	assert_eq(loaded.rival_stocks, s.state.rival_stocks)
	assert_eq(loaded.stocks, s.state.stocks)
	assert_eq(loaded.rival_vision.owner, "rival")
	assert_eq(loaded.rival_vision.explored, s.state.rival_vision.explored)
	assert_eq(loaded.vision.explored, s.state.vision.explored)
	for id in s.state.buildings:
		assert_eq(loaded.buildings[id].owner, s.state.buildings[id].owner)
	for id in s.state.units:
		assert_eq(loaded.units[id].owner, s.state.units[id].owner)
	assert_eq(JSON.stringify(loaded.to_dict()), JSON.stringify(d), "ida y vuelta idéntica")


func test_resolucion_con_rival_es_determinista() -> void:
	var a := _game(11)
	var b := _game(11)
	for i in 6:
		a.end_turn()
		b.end_turn()
	assert_eq(JSON.stringify(a.state.to_dict()), JSON.stringify(b.state.to_dict()))
