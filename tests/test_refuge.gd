extends "res://tests/base_test.gd"
## Aldeanos a salvo (`Refuge`): entran en el centro urbano, dentro no les pasa nada y al salir vuelven a lo suyo.


func _session() -> GameSession:
	var s := GameSession.new()
	s.rival_ai_enabled = false
	s.new_game(7, "normal")
	for u in _out(s):
		s.order_gather([u.id] as Array[int], _nearest(s, "food" if u == _out(s)[0] else "wood"))
	return s


## Recurso de ese tipo conocido y más cercano al centro urbano.
func _nearest(s: GameSession, type: String) -> int:
	var best: ResourceNode = null
	for r: ResourceNode in s.state.resources.values():
		if r.type == type and s.state.vision.knows_resource(r.id) \
				and (best == null or WorkSplit._apart(r.pos, _center(s).origin) < WorkSplit._apart(best.pos, _center(s).origin)):
			best = r
	return best.id


## Qué recurso tiene mandado cada uno.
func _jobs(s: GameSession) -> Array:
	return _out(s).map(func(u: Unit) -> int: return u.order.target_resource_id)


func _center(s: GameSession) -> Building:
	return s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "player" and b.kind == "town_center")[0]


func _out(s: GameSession) -> Array[Unit]:
	return WorkSplit.villagers(s.state, "player")


## Da el aviso y pasa turnos hasta que están todos dentro.
func _all_in(s: GameSession) -> int:
	var total: int = _out(s).size()
	s.set_shelter(1)
	for _i in 12:
		if _out(s).is_empty():
			break
		s.end_turn()
	return total


func _raider(s: GameSession, at: Vector2i) -> Unit:
	var u: Unit = Unit.create(s.state.new_id(), "clubman", at, s.data)
	u.owner = "rival"
	s.state.units[u.id] = u
	return u


func _free_beside(s: GameSession, b: Building) -> Vector2i:
	for c in b.adjacent_cells():
		if s.state.map.is_walkable(c):
			return c
	return Vector2i(-1, -1)


func test_everyone_goes_in_and_comes_back_to_work() -> void:
	var s := _session()
	var jobs: Array = _jobs(s)
	var ids: Array = _out(s).map(func(u: Unit) -> int: return u.id)
	assert_eq(s.set_shelter(1).size(), ids.size(), "van todos")
	assert_true(_out(s).all(func(u: Unit) -> bool: return u.order.type == Order.TYPE_SHELTER))
	var population: int = s.population()["current"]
	assert_eq(_all_in(s), ids.size())
	assert_true(_out(s).is_empty(), "ya no están en el mapa")
	assert_eq(_center(s).inside.size(), ids.size())
	assert_eq(s.population()["current"], population, "siguen contando en la población")
	assert_true(_center(s).queue.is_empty(), "no se encargan otros en su lugar")
	var stocks: Dictionary = s.state.stocks.duplicate()
	s.end_turn()
	assert_eq(s.state.stocks, stocks, "dentro no trabajan")
	s.set_shelter(0)
	assert_eq(_center(s).inside.size(), ids.size(), "salen al resolver, no antes")
	s.end_turn()
	var back: Array = _out(s).map(func(u: Unit) -> int: return u.id)
	assert_eq(back, ids, "son los mismos")
	assert_true(_out(s).all(func(u: Unit) -> bool: return WorkSplit.work_of(u) != ""), "y vuelven a trabajar")
	assert_true(_out(s).any(func(u: Unit) -> bool: return not _center(s).is_adjacent(u.pos)), "se ponen en marcha ese mismo turno")
	assert_eq(_jobs(s), jobs, "cada uno a lo que hacía")


func test_calling_it_off_on_the_way_goes_back_to_work() -> void:
	var s := _session()
	var jobs: Array = _jobs(s)
	s.set_shelter(1)
	s.set_shelter(0)
	assert_eq(_jobs(s), jobs)
	assert_true(_out(s).all(func(u: Unit) -> bool: return WorkSplit.work_of(u) != ""))
	assert_true(s.state.sheltering.is_empty())


func test_load_is_left_inside() -> void:
	var s := _session()
	var u: Unit = _out(s)[0]
	for other in _out(s).slice(1):
		s.state.units.erase(other.id)
	u.pos = _free_beside(s, _center(s))
	u.carry_type = "wood"
	u.carry_amount = 7
	var wood: int = s.state.stocks["wood"]
	s.set_shelter(1)
	s.end_turn()
	assert_eq(_center(s).inside.size(), 1)
	assert_eq(int(s.state.stocks["wood"]), wood + 7)


func test_enemies_cannot_hit_who_is_inside() -> void:
	var s := _session()
	_all_in(s)
	var hp: Array = _center(s).inside.map(func(u: Unit) -> int: return u.hp)
	_raider(s, _free_beside(s, _center(s)))
	for _i in 3:
		s.end_turn()
	assert_eq(_center(s).inside.map(func(u: Unit) -> int: return u.hp), hp)


func test_villager_hit_at_the_door_does_not_get_in() -> void:
	var s := _session()
	var u: Unit = _out(s)[0]
	u.pos = _free_beside(s, _center(s))
	u.hp = 1
	_raider(s, u.pos)
	s.set_shelter(1)
	s.end_turn()
	assert_true(not _center(s).inside.any(func(o: Unit) -> bool: return o.id == u.id), "se entra tras los golpes")


func test_falling_center_lets_them_out() -> void:
	var s := _session()
	var total: int = _all_in(s)
	_center(s).hp = 1
	var foe: Unit = _raider(s, _free_beside(s, _center(s)))
	foe.attack = 100
	foe.order = Order.new()
	foe.order.type = Order.TYPE_ATTACK
	foe.order.target_building_id = _center(s).id
	s.end_turn()
	assert_true(_center(s).is_ruined())
	assert_true(_center(s).inside.is_empty())
	assert_eq(_out(s).size(), total, "salen vivos")
	assert_eq(s.state.winner, "", "y la partida sigue")
	assert_true(s.state.sheltering.is_empty(), "sin otro refugio se acaba el aviso")


func test_nothing_is_built_meanwhile() -> void:
	var s := _session()
	s.set_shelter(1)
	assert_eq(s.can_place("house", _center(s).origin + Vector2i(5, 5)), "sheltering")
	assert_eq(s.build_wall_line([] as Array[int], Vector2i(5, 5), Vector2i(7, 5))["reason"], "sheltering")


func test_new_villager_goes_in_too() -> void:
	var s := _session()
	assert_true(s.queue_unit(_center(s).id, "villager"))
	var total: int = _all_in(s)
	for _i in 10:
		s.end_turn()
	assert_eq(_center(s).inside.size(), total + 1)


func test_saved_and_replayed_the_same() -> void:
	var s := _session()
	_all_in(s)
	var copy: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq(OrderLog.checksum(copy), OrderLog.checksum(s.state))
	var net := _session()
	net.state.options = TroopTurns.TOGETHER.duplicate()
	net.log_owner = "player"
	net._begin_turn_log()
	net.set_shelter(1)
	var local := _session()
	local.state.options = TroopTurns.TOGETHER.duplicate()
	local.set_shelter(1)
	local.end_turn()
	net.resolve_with_orders(net.order_log.to_text(), "[]")
	assert_eq(net.checksum(), local.checksum(), "la orden viaja por la red")


func test_button_and_texts() -> void:
	var s := _session()
	var ids: Callable = func() -> Array: return OrderList.for_selection(s.state, s.data, [] as Array[int], _center(s).id, false).map(
		func(e: Dictionary) -> String: return e["id"])
	assert_true(ids.call().has("shelter:1"))
	var total: int = _all_in(s)
	assert_true(ids.call().has("shelter:0"))
	assert_eq(Hud.villagers_text(HandWork.count(s.state, "player"), true), "{shelter} %d" % total)
	assert_eq(SelectionSummary.summarize(s.state, s.data, [] as Array[int], _center(s).id)["detail"], "{shelter} %d" % total)
	s.set_shelter(0)
	assert_eq(Hud.villagers_text(HandWork.count(s.state, "player")), "{shelter} Salen %d" % total)
