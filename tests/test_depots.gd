extends "res://tests/base_test.gd"
## US2 de 004: depósito en el edificio terminado más cercano que acepte el recurso.
## Centro urbano en (2,2) (3×3).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	plain_ground(s.data)
	s.data.buildings["town_center"]["frontier"] = 40 # aquí no se prueba la frontera
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	return s


func _camp(s: GameSession, kind: String, origin: Vector2i, complete: bool = true) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.size = s.data.building_size(kind)
	b.origin = origin
	b.complete = complete
	if not complete:
		b.effort = 4
	s.state.buildings[b.id] = b
	return b


func _node(s: GameSession, type: String, pos: Vector2i, amount: int = 1000) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = type
	r.pos = pos
	r.remaining = amount
	s.state.resources[r.id] = r
	return r


func _villager(s: GameSession, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), "villager", pos, s.data)
	s.state.units[u.id] = u
	return u


func _go(s: GameSession, u: Unit, r: ResourceNode) -> void:
	s.state.rebuild_occupancy()
	s.order_gather([u.id], r.id)


func _deposits(s: GameSession, turns: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	s.turn_resolved.connect(func(e: Array[Dictionary]) -> void:
		for ev in e:
			if ev["type"] == "deposited":
				out.append(ev))
	for i in turns:
		s.end_turn()
	return out


func _valid_depot_adjacent(s: GameSession, pos: Vector2i, type: String) -> bool:
	for b: Building in s.state.buildings.values():
		if b.complete and s.data.accepts_type(b.kind, type) and b.is_adjacent(pos):
			return true
	return false


func test_deposits_in_nearest_camp() -> void:
	var s := _session()
	var camp := _camp(s, "lumber_camp", Vector2i(20, 20))
	var tree := _node(s, "wood", Vector2i(24, 20))
	var u := _villager(s, Vector2i(23, 20))
	u.carry_type = "wood"
	u.carry_amount = 10
	_go(s, u, tree)
	var deps := _deposits(s, 3)
	assert_true(deps.size() >= 1, "deposita")
	if deps.size() >= 1:
		assert_true(camp.is_adjacent(deps[0]["pos"]), "en el campamento, no en el centro urbano")
	assert_true(int(s.state.stocks["wood"]) > 0, "madera sumada al depositar")


func test_wood_only_added_on_deposit() -> void:
	var s := _session()
	_camp(s, "lumber_camp", Vector2i(20, 20))
	var tree := _node(s, "wood", Vector2i(24, 20))
	var u := _villager(s, Vector2i(23, 20))
	_go(s, u, tree)
	var before: int = int(s.state.stocks["wood"])
	s.end_turn()
	assert_eq(int(s.state.stocks["wood"]), before, "sin depositar no hay cambio")
	assert_eq(u.carry_amount, 5)


func test_gold_ignores_lumber_camp() -> void:
	var s := _session()
	var camp := _camp(s, "lumber_camp", Vector2i(20, 20))
	var mine := _node(s, "gold", Vector2i(24, 20))
	var u := _villager(s, Vector2i(23, 20))
	u.carry_type = "gold"
	u.carry_amount = 10
	_go(s, u, mine)
	var deps := _deposits(s, 6)
	for d in deps:
		assert_true(not camp.is_adjacent(d["pos"]), "el maderero no acepta oro")
	assert_true(deps.size() >= 1, "acaba depositando en el centro urbano")


func test_mining_camp_accepts_gold_and_stone() -> void:
	for t in ["gold", "stone"]:
		var s := _session()
		var camp := _camp(s, "mining_camp", Vector2i(20, 20))
		var mine := _node(s, t, Vector2i(24, 20))
		var u := _villager(s, Vector2i(23, 20))
		u.carry_type = t
		u.carry_amount = 10
		_go(s, u, mine)
		var deps := _deposits(s, 3)
		assert_true(deps.size() >= 1 and camp.is_adjacent(deps[0]["pos"]), "minero acepta " + t)


func test_mill_accepts_food_not_wood() -> void:
	var s := _session()
	var mill := _camp(s, "mill", Vector2i(20, 20))
	var bush := _node(s, "food", Vector2i(24, 20))
	var u := _villager(s, Vector2i(23, 20))
	u.carry_type = "food"
	u.carry_amount = 10
	_go(s, u, bush)
	var deps := _deposits(s, 3)
	assert_true(deps.size() >= 1 and mill.is_adjacent(deps[0]["pos"]), "molino acepta comida")
	var s2 := _session()
	var m2 := _camp(s2, "mill", Vector2i(20, 20))
	assert_true(not TurnResolver._depots(s2.state, s2.data, "wood", "player").has(m2), "molino no acepta madera")


func test_tie_goes_to_lowest_id() -> void:
	var s := _session()
	var a := _camp(s, "lumber_camp", Vector2i(20, 10))
	_camp(s, "lumber_camp", Vector2i(20, 15))
	var u := _villager(s, Vector2i(18, 13))
	u.carry_type = "wood"
	u.carry_amount = 10
	_go(s, u, _node(s, "wood", Vector2i(17, 13)))
	var deps := _deposits(s, 3)
	assert_true(deps.size() >= 1 and a.is_adjacent(deps[0]["pos"]), "empate -> menor id")


func test_unfinished_site_is_not_depot() -> void:
	var s := _session()
	var site := _camp(s, "lumber_camp", Vector2i(20, 20), false)
	var kinds: Array = TurnResolver._depots(s.state, s.data, "wood", "player").map(func(b: Building) -> String: return b.kind)
	assert_true(not TurnResolver._depots(s.state, s.data, "wood", "player").has(site), "la obra no cuenta")
	assert_eq(kinds, ["town_center"])


func test_partial_load_of_other_type_deposits_first() -> void:
	var s := _session()
	var tree := _node(s, "wood", Vector2i(6, 3))
	var u := _villager(s, Vector2i(6, 4))
	u.carry_type = "gold"
	u.carry_amount = 4
	_go(s, u, tree)
	var deps := _deposits(s, 3)
	assert_true(deps.size() >= 1, "deposita")
	if deps.size() >= 1:
		assert_eq(deps[0]["resource_type"], "gold", "primero deposita el oro")
	assert_eq(int(s.state.stocks["gold"]), 4)


func test_extracted_equals_deposited_and_only_valid_depots() -> void:
	var s := _session()
	_camp(s, "lumber_camp", Vector2i(20, 20))
	_camp(s, "mill", Vector2i(30, 30), false) # obra: no es depósito
	var tree := _node(s, "wood", Vector2i(24, 20), 60)
	var u := _villager(s, Vector2i(23, 20))
	var start_wood: int = int(s.state.stocks["wood"])
	_go(s, u, tree)
	var deps := _deposits(s, 40)
	var sum: int = 0
	for d in deps:
		sum += int(d["amount"])
		assert_true(_valid_depot_adjacent(s, d["pos"], d["resource_type"]), "SC-003: depósito válido")
	assert_eq(int(s.state.stocks["wood"]) - start_wood, sum, "stock = suma depositada")
	assert_eq(sum + u.carry_amount, 60, "SC-004: extraído = depositado + en mano")


func test_no_depot_keeps_load_and_order_then_retries() -> void:
	var s := _session()
	var tc: Building = s.state.buildings.values()[0]
	tc.kind = "house" # nada acepta madera
	var tree := _node(s, "wood", Vector2i(10, 3))
	var u := _villager(s, Vector2i(9, 3))
	u.carry_type = "wood"
	u.carry_amount = 10
	_go(s, u, tree)
	for i in 3:
		s.end_turn()
	assert_eq(u.carry_amount, 10, "conserva la carga")
	assert_true(u.order != null and u.order.is_active(), "conserva la orden")
	_camp(s, "lumber_camp", Vector2i(12, 3))
	for i in 3:
		s.end_turn()
	assert_true(int(s.state.stocks["wood"]) >= 10, "deposita al terminar un edificio válido")


## US3. Turnos hasta depositar `goal` madera (máx. 200), con el árbol a > 10 casillas del centro urbano.
func _turns_to_deposit(with_camp: bool, goal: int) -> int:
	var s := _session()
	if with_camp:
		_camp(s, "lumber_camp", Vector2i(24, 20))
	var tree := _node(s, "wood", Vector2i(26, 21), 1000)
	var u := _villager(s, Vector2i(25, 21))
	var start: int = int(s.state.stocks["wood"])
	_go(s, u, tree)
	for t in 200:
		s.end_turn()
		if int(s.state.stocks["wood"]) - start >= goal:
			return t + 1
	return 200


func test_sc001_camp_cycle_at_most_60_percent() -> void:
	var far := _turns_to_deposit(false, 50)
	var near := _turns_to_deposit(true, 50)
	assert_true(far < 200, "con centro urbano deposita")
	assert_true(near * 10 <= far * 6, "SC-001: %d turnos con campamento vs %d sin él" % [near, far])


func test_camp_gives_more_reserves_per_turn() -> void:
	var far := _turns_to_deposit(false, 50)
	var near := _turns_to_deposit(true, 50)
	assert_true(50.0 / near > 50.0 / far, "más recurso depositado por turno con campamento")


func test_far_camp_does_not_worsen_cycle() -> void:
	# Árbol pegado al centro urbano: un campamento lejano no cambia el ciclo.
	var results: Array[int] = []
	for with_camp in [false, true]:
		var s := _session()
		if with_camp:
			_camp(s, "lumber_camp", Vector2i(30, 30))
		var tree := _node(s, "wood", Vector2i(6, 3), 1000)
		var u := _villager(s, Vector2i(5, 3))
		var start: int = int(s.state.stocks["wood"])
		_go(s, u, tree)
		var turns: int = 200
		for t in 200:
			s.end_turn()
			if int(s.state.stocks["wood"]) - start >= 30:
				turns = t + 1
				break
		results.append(turns)
	assert_true(results[0] < 200, "deposita")
	assert_eq(results[1], results[0], "campamento lejano no empeora el ciclo")


func test_deposits_at_the_nearest_depot_on_foot() -> void:
	var s := _session()
	var behind := _camp(s, "lumber_camp", Vector2i(20, 20))
	var open := _camp(s, "lumber_camp", Vector2i(30, 20))
	for y in range(5, 36): # un muro de árboles entre el aldeano y el campamento que está más cerca en línea recta
		_node(s, "wood", Vector2i(23, y))
	s.state.rebuild_occupancy()
	var u := _villager(s, Vector2i(24, 20))
	u.carry_type = "wood"
	u.carry_amount = 10
	_go(s, u, s.state.resources.values().filter(func(r: ResourceNode) -> bool: return r.pos == Vector2i(23, 20))[0])
	var deps := _deposits(s, 3)
	assert_true(deps.size() >= 1 and open.is_adjacent(deps[0]["pos"]) and not behind.is_adjacent(deps[0]["pos"]), "rodear cuesta más")
