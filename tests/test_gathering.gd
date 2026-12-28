extends "res://tests/base_test.gd"
## US3: recolección. Centro urbano en (2,2) (3×3): casillas adyacentes en x,y de 1 a 5.


func _session(units: Array[Vector2i], nodes: Array) -> GameSession:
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
	for n: Array in nodes:
		var r := ResourceNode.new()
		r.id = s.state.new_id()
		r.type = n[0]
		r.pos = n[1]
		r.remaining = n[2]
		s.state.resources[r.id] = r
	for p in units:
		var id: int = s.state.new_id()
		s.state.units[id] = Unit.create(id, "villager", p, s.data)
	s.state.rebuild_occupancy()
	return s


func _unit_ids(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	for id: int in s.state.units.keys():
		if s.state.units[id].is_player():
			out.append(id)
	out.sort()
	return out


func _res_ids(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	for id: int in s.state.resources.keys():
		out.append(id)
	out.sort()
	return out


func test_extraction_is_min_of_rate_gap_remaining() -> void:
	var s := _session([Vector2i(19, 20)], [["wood", Vector2i(20, 20), 100]])
	var uid: int = _unit_ids(s)[0]
	var rid: int = _res_ids(s)[0]
	s.order_gather([uid], rid)
	s.end_turn()
	var u: Unit = s.state.units[uid]
	assert_eq(u.carry_amount, 5, "tasa 5")
	assert_eq(u.carry_type, "wood")
	assert_eq(s.state.resources[rid].remaining, 95, "baja lo mismo que gana")
	assert_eq(int(s.state.stocks["wood"]), 0, "las reservas no cambian hasta depositar")
	# Hueco de carga menor que la tasa: el turno se recoge entero.
	u.carry_amount = 8
	s.end_turn()
	assert_eq(u.carry_amount, 13, "el turno que llena la carga no se pierde")
	assert_eq(s.state.resources[rid].remaining, 90)


func test_extraction_limited_by_remaining() -> void:
	var s := _session([Vector2i(19, 20)], [["gold", Vector2i(20, 20), 3]])
	var uid: int = _unit_ids(s)[0]
	s.order_gather([uid], _res_ids(s)[0])
	s.end_turn()
	assert_eq(s.state.units[uid].carry_amount, 3)
	assert_eq(s.state.units[uid].carry_type, "gold")


func test_full_load_returns_deposits_and_goes_back() -> void:
	var s := _session([Vector2i(9, 3)], [["wood", Vector2i(10, 3), 100]])
	var uid: int = _unit_ids(s)[0]
	var u: Unit = s.state.units[uid]
	u.carry_type = "wood"
	u.carry_amount = 10
	s.order_gather([uid], _res_ids(s)[0])
	s.end_turn()
	assert_true(s.state.buildings.values()[0].is_adjacent(u.pos), "llega al borde del centro urbano")
	assert_eq(int(s.state.stocks["wood"]), 10, "deposita en el tipo correcto")
	assert_eq(int(s.state.stocks["food"]), 0)
	assert_eq(u.carry_amount, 0)
	assert_eq(u.carry_type, "")
	s.end_turn()
	assert_true(maxi(absi(u.pos.x - 10), absi(u.pos.y - 3)) == 1, "regresa junto al recurso")
	assert_eq(u.carry_amount, 5, "y recolecta al llegar")


func test_arrival_with_spare_movement_acts_same_turn() -> void:
	# Llega al recurso con pasos sobrantes y recolecta en el mismo turno.
	var s := _session([Vector2i(12, 3)], [["food", Vector2i(8, 3), 100]])
	var uid: int = _unit_ids(s)[0]
	s.order_gather([uid], _res_ids(s)[0])
	s.end_turn()
	var up: Vector2i = s.state.units[uid].pos
	assert_true(maxi(absi(up.x - 8), absi(up.y - 3)) == 1, "llega junto al recurso")
	assert_eq(s.state.units[uid].carry_amount, 6, "recolecta tras llegar")
	# Llena, junto al centro urbano: deposita y vuelve a recolectar en un solo turno.
	var s2 := _session([Vector2i(6, 3)], [["wood", Vector2i(8, 3), 100]])
	var u2: Unit = s2.state.units[_unit_ids(s2)[0]]
	u2.carry_type = "wood"
	u2.carry_amount = 10
	s2.order_gather([u2.id], _res_ids(s2)[0])
	s2.end_turn()
	assert_eq(int(s2.state.stocks["wood"]), 10, "deposita en el turno")
	assert_eq(u2.carry_amount, 5, "y recolecta en el mismo turno")
	assert_true(maxi(absi(u2.pos.x - 8), absi(u2.pos.y - 3)) == 1, "junto al recurso")


func test_depleted_resource_disappears_and_unit_moves_to_nearest() -> void:
	var s := _session([Vector2i(7, 3)], [
		["wood", Vector2i(8, 3), 3], ["wood", Vector2i(8, 7), 100], ["wood", Vector2i(30, 30), 100],
		["gold", Vector2i(8, 5), 100]])
	var ids := _res_ids(s)
	var uid: int = _unit_ids(s)[0]
	s.order_gather([uid], ids[0])
	s.end_turn()
	assert_true(not s.state.resources.has(ids[0]), "el recurso agotado desaparece")
	assert_true(s.state.map.is_walkable(Vector2i(8, 3)), "su casilla es transitable")
	var u: Unit = s.state.units[uid]
	assert_eq(u.carry_amount, 3)
	assert_eq(u.order.target_resource_id, ids[1], "el más cercano del mismo tipo (no el oro)")
	s.end_turn()
	assert_eq(u.carry_amount, 8)
	assert_eq(s.state.resources[ids[1]].remaining, 95)


func test_no_more_resources_deposits_and_goes_idle() -> void:
	var s := _session([Vector2i(6, 3)], [["wood", Vector2i(7, 3), 3]])
	var uid: int = _unit_ids(s)[0]
	s.order_gather([uid], _res_ids(s)[0])
	s.end_turn()
	var u: Unit = s.state.units[uid]
	assert_eq(int(s.state.stocks["wood"]), 3, "deposita lo que lleva")
	assert_eq(u.carry_amount, 0)
	assert_eq(u.state, Unit.State.IDLE)
	assert_eq(u.order.status, Order.STATUS_COMPLETED)


func test_tie_between_resources_picks_lowest_y_then_x() -> void:
	var s := _session([Vector2i(19, 20)], [
		["wood", Vector2i(20, 20), 2], ["wood", Vector2i(23, 20), 100],
		["wood", Vector2i(17, 17), 100], ["wood", Vector2i(23, 17), 100]])
	var ids := _res_ids(s)
	var uid: int = _unit_ids(s)[0]
	s.order_gather([uid], ids[0])
	s.end_turn()
	# (23,20), (17,17) y (23,17) están a distancia 3 del agotado: gana y=17, x=17.
	assert_eq(s.state.units[uid].order.target_resource_id, ids[2])


func test_several_villagers_never_extract_more_than_remains() -> void:
	var s := _session([Vector2i(19, 20), Vector2i(19, 21)], [["wood", Vector2i(20, 20), 7]])
	var ids := _unit_ids(s)
	s.order_gather(ids, _res_ids(s)[0])
	s.end_turn()
	assert_eq(s.state.units[ids[0]].carry_amount, 5, "el id menor extrae primero")
	assert_eq(s.state.units[ids[1]].carry_amount, 2, "el otro solo lo que queda")
	assert_eq(s.state.resources.size(), 0)


func test_partial_load_of_other_type_is_deposited_first() -> void:
	var s := _session([Vector2i(7, 3)], [["wood", Vector2i(8, 3), 100]])
	var uid: int = _unit_ids(s)[0]
	var u: Unit = s.state.units[uid]
	u.carry_type = "gold"
	u.carry_amount = 4
	s.order_gather([uid], _res_ids(s)[0])
	assert_eq(u.carry_amount, 4, "conserva la carga al recibir la orden")
	assert_eq(u.carry_type, "gold")
	s.end_turn()
	assert_eq(int(s.state.stocks["gold"]), 4, "deposita primero el oro")
	assert_eq(u.carry_type, "wood", "un solo tipo de carga a la vez")
	assert_eq(u.carry_amount, 5)


func test_waits_when_no_free_adjacent_tile() -> void:
	# La única casilla libre junto al árbol ya tiene 4 unidades (capacidad llena): la 5.ª espera.
	var s := _session([Vector2i(19, 20), Vector2i(19, 20), Vector2i(19, 20), Vector2i(19, 20), Vector2i(15, 20)],
			[["wood", Vector2i(20, 20), 100]])
	for p: Vector2i in [Vector2i(19, 19), Vector2i(19, 21), Vector2i(20, 19), Vector2i(20, 21),
			Vector2i(21, 19), Vector2i(21, 20), Vector2i(21, 21)]:
		s.state.map.blocked[p] = true
	var ids := _unit_ids(s)
	s.order_gather(ids, _res_ids(s)[0])
	s.end_turn()
	assert_eq(s.state.units[ids[0]].carry_amount, 5)
	assert_eq(s.state.units[ids[4]].pos, Vector2i(15, 20), "espera en su sitio")
	assert_eq(s.state.units[ids[4]].carry_amount, 0)


func test_order_gather_ignored_while_resolving_or_invalid() -> void:
	var s := _session([Vector2i(19, 20)], [["wood", Vector2i(20, 20), 100]])
	var uid: int = _unit_ids(s)[0]
	var before: Dictionary = s.state.to_dict()
	s.order_gather([uid], 9999)
	assert_eq(s.state.to_dict(), before, "recurso inexistente")
	s.is_resolving = true
	s.order_gather([uid], _res_ids(s)[0])
	assert_eq(s.state.to_dict(), before, "ignorada durante la resolución")


func test_resolution_is_serializable_mid_gathering() -> void:
	var s := _session([Vector2i(19, 20)], [["wood", Vector2i(20, 20), 100]])
	s.order_gather(_unit_ids(s), _res_ids(s)[0])
	s.end_turn()
	ensure_vision(s.state)
	var d: Dictionary = s.state.to_dict()
	var copy: Dictionary = GameState.from_dict(d).to_dict()
	assert_eq(copy, d, "ida y vuelta idéntica con orden de recolectar")


func test_ten_turns_conservation() -> void:
	var s := GameSession.new()
	s.new_game(11)
	plain_ground(s.data)
	s.rival_ai_enabled = false # el rival también recolectaría y cambiaría los totales
	var total_before: int = 0
	for r: ResourceNode in s.state.resources.values():
		total_before += r.remaining
	var stocks_before: int = 0
	for t in s.state.stocks:
		stocks_before += int(s.state.stocks[t])
	var trees: Array[int] = []
	var bushes: Array[int] = []
	for id: int in s.state.resources.keys():
		var r: ResourceNode = s.state.resources[id]
		if r.type == "wood":
			trees.append(id)
		elif r.type == "food":
			bushes.append(id)
	trees.sort()
	bushes.sort()
	var uids := _unit_ids(s)
	for i in uids.size():
		var group: Array[int] = [uids[i]]
		s.order_gather(group, trees[i] if i % 2 == 0 else bushes[i])
	for i in 10:
		s.end_turn()
	var total_after: int = 0
	for r: ResourceNode in s.state.resources.values():
		total_after += r.remaining
	var stocks_after: int = 0
	for t in s.state.stocks:
		stocks_after += int(s.state.stocks[t])
	var carried: int = 0
	for u: Unit in s.state.units.values():
		carried += u.carry_amount
	assert_true(stocks_after > stocks_before, "las reservas han aumentado")
	assert_eq(total_before - total_after, (stocks_after - stocks_before) + carried, "SC-002: lo extraído = depositado + transportado")


## Con todo al lado del depósito, una mejora del 20 % tiene que dar un 20 % más (antes se perdía al llenar la carga).
func test_gather_upgrades_are_not_lost_when_the_load_fills() -> void:
	var got: Array[int] = []
	for techs: Array in [[], ["wood_axes"]]:
		var s := _session([Vector2i(5, 3)], [["wood", Vector2i(6, 3), 1000]])
		s.state.techs["player"] = techs
		s.order_gather([_unit_ids(s)[0]], _res_ids(s)[0])
		for _i in 20:
			s.end_turn()
		got.append(1000 - int(s.state.resources[_res_ids(s)[0]].remaining))
	assert_eq(got[0], 100, "5 por turno")
	assert_eq(got[1], 120, "6 por turno con la mejora")
