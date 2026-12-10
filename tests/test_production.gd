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
