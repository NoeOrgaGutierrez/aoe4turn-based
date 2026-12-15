extends "res://tests/base_test.gd"
## US1: encargar y cancelar aldeanos en el centro urbano (FR-003, FR-004, FR-005, SC-002).


func _session(food: int = 200) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	s.state.stocks["food"] = food
	add_finished_houses(s.state, 2) # población máxima suficiente para colas llenas
	return s


func _tc(s: GameSession) -> Building:
	return s.state.buildings.values()[0]


func test_can_queue_motivos() -> void:
	var s := _session(200)
	var tc := _tc(s)
	var ok: Dictionary = s.can_queue(tc.id, "villager")
	assert_true(ok["ok"] and ok["reason"] == "", "se puede encargar")
	assert_eq(s.can_queue(tc.id, "knight")["reason"], "not_producible")
	s.is_resolving = true
	assert_eq(s.can_queue(tc.id, "villager")["reason"], "resolving")
	s.is_resolving = false
	s.state.stocks["food"] = 49
	assert_eq(s.can_queue(tc.id, "villager")["reason"], "no_resources")
	s.state.stocks["food"] = 1000
	for i in s.data.queue_capacity("town_center"):
		assert_true(s.queue_unit(tc.id, "villager"))
	assert_eq(s.can_queue(tc.id, "villager")["reason"], "queue_full")


func test_queue_descuenta_coste_y_crea_encargo() -> void:
	var s := _session(120)
	var tc := _tc(s)
	var cost: int = int(s.data.unit_cost("villager")["food"])
	assert_true(s.queue_unit(tc.id, "villager"))
	assert_eq(s.state.stocks["food"], 120 - cost)
	assert_eq(tc.queue.size(), 1)
	assert_eq(tc.queue[0]["unit_kind"], "villager")
	assert_eq(tc.queue[0]["cost"], s.data.unit_cost("villager"))
	assert_eq(tc.queue[0]["remaining"], s.data.train_turns("villager"))


func test_comida_igual_al_coste_deja_cero() -> void:
	var s := _session(50)
	assert_true(s.queue_unit(_tc(s).id, "villager"))
	assert_eq(s.state.stocks["food"], 0)


func test_rechazo_no_cambia_estado() -> void:
	var s := _session(49)
	var tc := _tc(s)
	var before: Dictionary = s.state.to_dict()
	assert_true(not s.queue_unit(tc.id, "villager"))
	assert_true(not s.queue_unit(tc.id, "knight"))
	assert_true(not s.queue_unit(999, "villager"))
	assert_eq(s.state.to_dict(), before)
	s.state.stocks["food"] = 500
	s.is_resolving = true
	before = s.state.to_dict()
	assert_true(not s.queue_unit(tc.id, "villager"))
	assert_eq(s.state.to_dict(), before)


func test_cancelar_reembolsa_exacto() -> void:
	var s := _session(100)
	var tc := _tc(s)
	s.queue_unit(tc.id, "villager")
	assert_true(s.cancel_queued(tc.id, 0))
	assert_eq(s.state.stocks["food"], 100)
	assert_true(tc.queue.is_empty())


func test_cancelar_primero_deja_siguiente_completo() -> void:
	var s := _session(200)
	var tc := _tc(s)
	s.queue_unit(tc.id, "villager")
	s.queue_unit(tc.id, "villager")
	tc.queue[0]["remaining"] = 1
	assert_true(s.cancel_queued(tc.id, 0))
	assert_eq(tc.queue.size(), 1)
	assert_eq(tc.queue[0]["remaining"], s.data.train_turns("villager"))


func test_cancelar_invalido() -> void:
	var s := _session(200)
	var tc := _tc(s)
	s.queue_unit(tc.id, "villager")
	var before: Dictionary = s.state.to_dict()
	assert_true(not s.cancel_queued(tc.id, 1))
	assert_true(not s.cancel_queued(tc.id, -1))
	assert_true(not s.cancel_queued(999, 0))
	s.is_resolving = true
	assert_true(not s.cancel_queued(tc.id, 0))
	assert_eq(s.state.to_dict(), before)


func test_reembolso_usa_coste_pagado() -> void:
	var s := _session(100)
	var tc := _tc(s)
	s.queue_unit(tc.id, "villager")
	tc.queue[0]["cost"] = {"food": 77}
	s.cancel_queued(tc.id, 0)
	assert_eq(s.state.stocks["food"], 100 - 50 + 77)


func test_secuencia_cuadra_reservas() -> void:
	var s := _session(300)
	var tc := _tc(s)
	for i in 4:
		s.queue_unit(tc.id, "villager")
	s.cancel_queued(tc.id, 2)
	s.cancel_queued(tc.id, 0)
	s.queue_unit(tc.id, "villager")
	assert_eq(s.state.stocks["food"], 300 - 50 * tc.queue.size())


# --- US2: aparición al pasar turnos (FR-006, FR-008, FR-013, FR-014, SC-003) ---

func _villagers(s: GameSession) -> int:
	var n: int = 0
	for u: Unit in s.state.units.values():
		if u.kind == "villager":
			n += 1
	return n


func test_aparece_tras_t_turnos_adyacente() -> void:
	var s := _session(200)
	var tc := _tc(s)
	var turns: int = s.data.train_turns("villager")
	s.queue_unit(tc.id, "villager")
	for i in turns - 1:
		s.end_turn()
		assert_eq(_villagers(s), 0, "aún no aparece en el turno %d" % (i + 1))
	s.end_turn()
	assert_eq(_villagers(s), 1)
	assert_true(tc.queue.is_empty())
	var u: Unit = s.state.units.values()[0]
	assert_true(tc.is_adjacent(u.pos), "adyacente al centro urbano")
	assert_true(s.state.map.is_walkable(u.pos))
	assert_eq(u.order, null, "sin orden: inactivo")


func test_evento_spawned() -> void:
	var s := _session(200)
	var tc := _tc(s)
	s.queue_unit(tc.id, "villager")
	var found: Array[Dictionary] = []
	for i in s.data.train_turns("villager"):
		for ev in TurnResolver.resolve(s.state, s.data):
			if ev["type"] == "spawned":
				found.append(ev)
	assert_eq(found.size(), 1)
	var u: Unit = s.state.units.values()[0]
	assert_eq(found[0]["unit_id"], u.id)
	assert_eq(found[0]["building_id"], tc.id)
	assert_eq(found[0]["pos"], u.pos)


func test_cola_aparece_de_uno_en_uno_y_en_orden() -> void:
	var s := _session(500)
	var tc := _tc(s)
	var turns: int = s.data.train_turns("villager")
	for i in 3:
		s.queue_unit(tc.id, "villager")
	var counts: Array[int] = []
	for i in turns * 3:
		s.end_turn()
		counts.append(_villagers(s))
	for i in counts.size():
		assert_eq(counts[i], (i + 1) / turns, "turno %d" % (i + 1))
	assert_true(tc.queue.is_empty())
	var ids: Array = s.state.units.keys()
	ids.sort()
	assert_eq(ids.size(), 3)
	var cells: Dictionary = {}
	for u: Unit in s.state.units.values():
		cells[u.pos] = int(cells.get(u.pos, 0)) + 1
	for c: int in cells.values():
		assert_true(c <= s.data.tile_capacity(), "como mucho 4 por casilla")


func test_el_nacido_no_actua_en_su_turno() -> void:
	var s := _session(200)
	var tc := _tc(s)
	s.queue_unit(tc.id, "villager")
	for i in s.data.train_turns("villager"):
		s.end_turn()
	var u: Unit = s.state.units.values()[0]
	assert_eq(u.state, Unit.State.IDLE)
	assert_eq(u.carry_amount, 0)


func test_bloqueado_conserva_progreso_y_aparece_al_liberarse() -> void:
	var s := _session(200)
	var tc := _tc(s)
	s.queue_unit(tc.id, "villager")
	var freed: Array[Vector2i] = tc.adjacent_cells()
	for p in freed:
		s.state.map.blocked[p] = true
	for i in s.data.train_turns("villager") + 2:
		s.end_turn()
	assert_eq(_villagers(s), 0)
	assert_eq(tc.queue.size(), 1, "el encargo sigue en cola")
	assert_eq(tc.queue[0]["remaining"], 0)
	assert_eq(tc.queue[0]["cost"], s.data.unit_cost("villager"), "coste conservado")
	s.state.map.blocked.erase(freed[0])
	s.end_turn()
	assert_eq(_villagers(s), 1)
	assert_eq(s.state.units.values()[0].pos, freed[0])
	assert_true(tc.queue.is_empty())


func test_no_comparte_casilla_con_unidad_que_se_mueve() -> void:
	var s := _session(200)
	var tc := _tc(s)
	# Sin punto de reunión, la primera casilla elegida es (1,1): un aldeano va hacia ella.
	var mover := Unit.create(s.state.new_id(), "villager", Vector2i(0, 1), s.data)
	mover.order = Order.new()
	mover.order.type = Order.TYPE_MOVE
	mover.order.target_pos = Vector2i(1, 1)
	s.state.units[mover.id] = mover
	s.queue_unit(tc.id, "villager")
	tc.queue[0]["remaining"] = 1
	s.end_turn()
	assert_eq(mover.pos, Vector2i(1, 1))
	assert_eq(s.state.units.size(), 2)
	var seen: Dictionary = {}
	for u: Unit in s.state.units.values():
		seen[u.pos] = int(seen.get(u.pos, 0)) + 1
		assert_true(seen[u.pos] <= s.data.tile_capacity(), "casilla con más de 4 en %s" % str(u.pos))


# --- US1 (003): límite de población (FR-002, FR-003, SC-002) ---

func _fill_to(s: GameSession, target: int) -> void:
	while Population.current(s.state) < target:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(20 + s.state.units.size(), 20), s.data)
		s.state.units[u.id] = u


func test_poblacion_encargar_y_cancelar_cambia_current() -> void:
	var s := _session(500)
	var tc := _tc(s)
	var before: int = s.population()["current"]
	assert_true(s.queue_unit(tc.id, "villager"))
	assert_eq(s.population()["current"], before + 1)
	assert_true(s.cancel_queued(tc.id, 0))
	assert_eq(s.population()["current"], before)


func test_poblacion_al_maximo_rechaza_sin_consumo() -> void:
	var s := _session(500)
	var tc := _tc(s)
	_fill_to(s, int(s.population()["max"]))
	assert_eq(s.population()["current"], s.population()["max"])
	assert_eq(s.can_queue(tc.id, "villager")["reason"], "population_cap")
	var before: Dictionary = s.state.to_dict()
	for i in 10:
		assert_true(not s.queue_unit(tc.id, "villager"))
	assert_eq(s.state.to_dict(), before, "sin gasto ni cambios")


func test_poblacion_cap_antes_que_no_resources() -> void:
	var s := _session(0)
	_fill_to(s, int(s.population()["max"]))
	assert_eq(s.can_queue(_tc(s).id, "villager")["reason"], "population_cap")


func test_poblacion_lo_encolado_conserva_hueco() -> void:
	var s := _session(500)
	var tc := _tc(s)
	var maxp: int = int(s.population()["max"])
	_fill_to(s, maxp - 1)
	assert_true(s.queue_unit(tc.id, "villager"))
	assert_eq(s.can_queue(tc.id, "villager")["reason"], "population_cap")
	for i in s.data.train_turns("villager"):
		s.end_turn()
	assert_true(tc.queue.is_empty(), "el encargo previo se produce igualmente")
	assert_eq(s.population()["current"], maxp)
