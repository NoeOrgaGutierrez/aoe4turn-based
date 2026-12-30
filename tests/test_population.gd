extends "res://tests/base_test.gd"
## Cálculo de población (FR-002, SC-004).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	return s


func _add_house(s: GameSession, complete: bool) -> Building:
	var h := Building.new()
	h.id = s.state.new_id()
	h.kind = "house"
	h.size = Vector2i(2, 2)
	h.complete = complete
	s.state.buildings[h.id] = h
	return h


func test_current_cuenta_unidades_y_colas() -> void:
	var s := _session()
	for i in 3:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(10 + i, 10), s.data)
		s.state.units[u.id] = u
	assert_eq(Population.current(s.state), 3)
	var tc: Building = s.state.buildings.values()[0]
	tc.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	tc.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	assert_eq(Population.current(s.state), 5)


func test_maximum_centro_y_casas() -> void:
	var s := _session()
	assert_eq(Population.maximum(s.state, s.data), 10)
	_add_house(s, true)
	assert_eq(Population.maximum(s.state, s.data), 15)


func test_obra_no_suma() -> void:
	var s := _session()
	_add_house(s, false)
	assert_eq(Population.maximum(s.state, s.data), 10)


func test_tope_100() -> void:
	var s := _session()
	for i in 60:
		_add_house(s, true)
	assert_eq(Population.maximum(s.state, s.data), 100)


func test_escenario_inicial_6_de_10() -> void:
	var s := GameSession.new()
	s.new_game(42)
<<<<<<< Updated upstream
	assert_eq(s.population(), {"current": 4, "max": 10, "soon": 0})


# --- Encargar con la casa a punto de acabarse (Noe, 30 dic 2026) ---

## Población llena y una casa que hace un grupo a su lado: con `left` de esfuerzo por delante.
func _housed(left: int) -> Array:
	var s := _session()
	s.state.stocks["food"] = 1000
	ensure_vision(s.state)
	reveal_all(s.state)
	var h := _add_house(s, false)
	h.origin = Vector2i(20, 20)
	h.effort = s.data.build_effort("house")
	h.progress = h.effort - left
	h.init_hp(s.data)
	s.state.rebuild_occupancy()
	for i in 10:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(19 + i, 19), s.data)
		s.state.units[u.id] = u
	return [s, s.state.buildings.values()[0], h]


func _send(s: GameSession, h: Building) -> Unit:
	var u: Unit = s.state.units.values()[0]
	u.order = Order.new()
	u.order.type = Order.TYPE_BUILD
	u.order.target_building_id = h.id
	return u


func test_la_casa_que_se_acaba_este_turno_deja_encargar() -> void:
	var t: Array = _housed(4)
	var s: GameSession = t[0]
	assert_eq(s.can_queue(t[1].id, "villager")["reason"], "population_cap", "nadie construye la casa")
	_send(s, t[2])
	assert_eq(s.population(), {"current": 10, "max": 10, "soon": 5})
	for i in 5:
		assert_true(s.queue_unit(t[1].id, "villager"), "cabe en la casa que viene")
	assert_true(not s.can_queue(t[1].id, "villager")["ok"], "ni uno más de los que dará la casa")
	s.end_turn()
	assert_true(t[2].complete, "la casa se ha terminado")
	assert_eq(s.population(), {"current": 15, "max": 15, "soon": 0})


func test_la_casa_que_tarda_mas_no_deja_encargar() -> void:
	var t: Array = _housed(4)
	t[2].effort += 4
	_send(t[0], t[2])
	assert_eq(t[0].can_queue(t[1].id, "villager")["reason"], "population_cap")


func test_si_la_casa_no_se_acaba_la_unidad_espera() -> void:
	var t: Array = _housed(4)
	var s: GameSession = t[0]
	var tc: Building = t[1]
	var builder := _send(s, t[2])
	assert_true(s.queue_unit(tc.id, "villager"))
	tc.queue[0]["remaining"] = 1
	assert_eq(Building.from_dict(tc.to_dict()).queue, tc.queue, "se guarda con la partida")
	builder.order = null
	s.end_turn()
	s.end_turn()
	assert_eq(tc.queue.size(), 1, "sin casa no sale")
	assert_eq(Population.alive(s.state), 10)
	t[2].complete = true
	s.end_turn()
	assert_true(tc.queue.is_empty(), "con la casa hecha, sale")
	assert_eq(Population.alive(s.state), 11)


func test_la_maquina_tambien_encarga_con_la_casa_en_obra() -> void:
	var t: Array = _housed(4)
	var s: GameSession = t[0]
	for b: Building in s.state.buildings.values():
		b.owner = "rival"
	for u: Unit in s.state.units.values():
		u.owner = "rival"
	s.state.stocks_of("rival")["food"] = 1000
	_send(s, t[2])
	assert_true(s.queue_unit(t[1].id, "villager", "rival"))


func test_texto_de_poblacion() -> void:
	var hud: GDScript = load("res://src/ui/hud.gd")
	assert_eq(hud.population_text(10, 10, 5), "10/10 +5")
	assert_eq(hud.population_text(10, 15), "10/15")
=======
	assert_eq(s.population(), {"current": 6, "max": 10})
>>>>>>> Stashed changes
