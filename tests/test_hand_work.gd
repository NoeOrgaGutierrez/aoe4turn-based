extends "res://tests/base_test.gd"
## Grupos de cuatro aldeanos que manda el jugador (`HandWork`): qué hace un grupo y cómo sigue con lo suyo sin repetir la orden.


## Llano de 60×40 con un centro urbano en (2, 2) y un grupo en cada casilla de `at`.
func _session(at: Array[Vector2i]) -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(60, 40)
	s.state.ages["player"] = 2
	s.state.stocks_by["player"] = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	_built(s, "town_center", Vector2i(2, 2))
	for cell in at:
		var u := Unit.create(s.state.new_id(), "villager", cell, s.data)
		s.state.units[u.id] = u
	return s


func _built(s: GameSession, kind: String, cell: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.origin = cell
	b.size = s.data.building_size(kind)
	b.walkable = s.data.is_walkable_building(kind)
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _node(s: GameSession, type: String, cell: Vector2i, amount: int = 1000) -> ResourceNode:
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = type
	r.pos = cell
	r.remaining = amount
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	return r


func _groups(s: GameSession) -> Array[Unit]:
	return WorkSplit.villagers(s.state, "player")


func _ids(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	out.assign(_groups(s).map(func(u: Unit) -> int: return u.id))
	return out


func _turns(s: GameSession, n: int) -> void:
	for _i in n:
		s.end_turn()


func test_a_group_costs_works_and_fights_like_four_but_counts_as_one() -> void:
	var s := _session([Vector2i(5, 3)])
	var u: Unit = _groups(s)[0]
	assert_eq([u.figures(), u.max_hp], [4, 4 * s.data.max_hp("villager")])
	assert_eq(s.data.unit_cost("villager"), {"food": 200})
	assert_eq(Population.current(s.state), 1, "una casilla, uno de población")
	var tree := _node(s, "wood", Vector2i(6, 3))
	s.order_gather([u.id], tree.id)
	s.end_turn()
	assert_eq(1000 - tree.remaining, 4 * s.data.gather_rate("villager", "wood"), "recogen los cuatro")
	u.hp = u.max_hp / 2
	var before: int = tree.remaining
	s.end_turn()
	assert_eq(before - tree.remaining, 2 * s.data.gather_rate("villager", "wood"), "si caen dos, recogen dos")


func test_the_town_center_makes_groups() -> void:
	var s := _session([])
	var center: Building = s.state.buildings.values()[0]
	assert_true(s.queue_unit(center.id, "villager"))
	assert_eq(s.state.stocks["food"], 800)
	_turns(s, s.data.train_turns("villager"))
	assert_eq(_groups(s).size(), 1)
	assert_eq(_groups(s)[0].figures(), 4)


func test_after_building_they_go_back_to_work() -> void:
	var s := _session([Vector2i(10, 10)])
	var tree := _node(s, "gold", Vector2i(11, 10))
	s.order_gather(_ids(s), tree.id)
	s.end_turn()
	var done: Dictionary = s.order_build(_ids(s), "house", Vector2i(14, 10))
	assert_true(done["ok"], done["reason"])
	assert_eq(_groups(s)[0].order.type, Order.TYPE_BUILD)
	_turns(s, 4)
	assert_true(s.state.buildings[done["building_id"]].complete)
	assert_eq(_groups(s)[0].order.target_resource_id, tree.id)
	assert_true(_groups(s)[0].order.is_active())


func test_without_choosing_the_idle_group_goes_and_else_the_nearest() -> void:
	var s := _session([Vector2i(10, 10), Vector2i(20, 10)])
	var tree := _node(s, "wood", Vector2i(11, 10))
	var ids := _ids(s)
	s.order_gather([ids[0]], tree.id)
	assert_eq(s.order_build([] as Array[int], "house", Vector2i(12, 12))["ids"], [ids[1]] as Array[int], "el parado, aunque esté más lejos")
	var other := _node(s, "wood", Vector2i(21, 10))
	s.order_gather([ids[1]], other.id)
	assert_eq(s.order_build([] as Array[int], "house", Vector2i(8, 12))["ids"], [ids[0]] as Array[int], "si trabajan todos, el más cercano")


func test_only_as_many_as_fit_go_and_the_rest_keep_working() -> void:
	var s := _session([Vector2i(10, 8), Vector2i(10, 9), Vector2i(10, 10), Vector2i(10, 11)])
	var tree := _node(s, "wood", Vector2i(9, 9))
	s.order_gather(_ids(s), tree.id)
	var done: Dictionary = s.order_build(_ids(s), "barracks", Vector2i(12, 9))
	assert_eq((done["ids"] as Array).size(), 2, "un cuartel lo hacen dos grupos")
	assert_eq(HandWork.count(s.state, "player")["wood"], 2)
	assert_eq(HandWork.count(s.state, "player")["build"], 2)


func test_those_who_do_not_fit_in_a_camp_go_to_the_resource_beside_it() -> void:
	var s := _session([Vector2i(8, 8), Vector2i(8, 9), Vector2i(8, 10)])
	var home := _node(s, "wood", Vector2i(7, 9))
	_node(s, "gold", Vector2i(36, 10))
	var gold := _node(s, "gold", Vector2i(33, 10))
	_node(s, "wood", Vector2i(30, 12)) # más cerca, pero la madera no se deja en un campamento minero
	var ids := _ids(s)
	s.order_gather([ids[0]], home.id) # uno trabaja lejos y también va
	var done: Dictionary = s.order_build(ids, "mining_camp", Vector2i(30, 10))
	assert_true(done["ok"], done["reason"])
	assert_eq([(done["ids"] as Array).size(), (done["gather_ids"] as Array).size()], [1, 2])
	assert_eq(HandWork.workers_at(s.state, "player", gold.id), 2)
	_turns(s, 12)
	assert_true(s.state.buildings[done["building_id"]].complete)
	assert_eq(HandWork.workers_at(s.state, "player", gold.id), 3, "y al acabar, los tres")
	assert_true(int(s.state.stocks["gold"]) > 1000, "lo dejan en el campamento nuevo")


func test_a_full_camp_sends_helpers_to_the_resource() -> void:
	var s := _session([Vector2i(20, 8), Vector2i(20, 9)])
	var gold := _node(s, "gold", Vector2i(33, 10))
	var ids := _ids(s)
	var site: int = s.order_build([ids[0]], "mining_camp", Vector2i(30, 10))["building_id"]
	assert_eq(s.order_help_build([ids[1]], site), {"ok": true, "reason": ""})
	assert_eq([s.state.units[ids[0]].order.type, s.state.units[ids[1]].order.target_resource_id], [Order.TYPE_BUILD, gold.id])


func test_spare_groups_keep_their_job_when_the_camp_has_nothing_for_them() -> void:
	var s := _session([Vector2i(21, 8), Vector2i(21, 9), Vector2i(29, 8)])
	var near := _node(s, "gold", Vector2i(28, 8))
	_node(s, "gold", Vector2i(26, 10))
	var walled := _node(s, "gold", Vector2i(24, 12))
	for d: Vector2i in Pathfinder.NEIGHBORS:
		s.state.map.set_terrain(walled.pos + d, GameMap.TERRAIN_WATER)
	var ids := _ids(s)
	s.order_gather([ids[2]], near.id)
	var done: Dictionary = s.order_build(ids, "mining_camp", Vector2i(24, 9))
	assert_eq(s.state.units[ids[2]].order.target_resource_id, near.id, "ya recoge ahí al lado: sigue")
	assert_eq((done["gather_ids"] as Array).size(), 1)
	assert_true(s.state.units[done["gather_ids"][0]].order.target_resource_id != walled.id, "a uno al que se llega")
	var alone := _session([Vector2i(20, 8), Vector2i(20, 9)])
	done = alone.order_build(_ids(alone), "mining_camp", Vector2i(24, 9))
	assert_true(done["ok"], done["reason"])
	assert_eq(done["gather_ids"], [] as Array[int], "sin nada cerca, sigue con lo suyo")


func test_spare_groups_also_go_with_shift() -> void:
	var s := _session([Vector2i(20, 8), Vector2i(20, 9)])
	var gold := _node(s, "gold", Vector2i(33, 10))
	var ids := _ids(s)
	s.order_move([ids[1]], Vector2i(5, 9))
	var done: Dictionary = s.build_next(ids, "mining_camp", Vector2i(30, 10))
	assert_eq([done["ids"], done["gather_ids"]], [[ids[0]] as Array[int], [ids[1]] as Array[int]])
	var u: Unit = s.state.units[ids[1]]
	assert_eq([u.order.type, u.queue.back().target_resource_id], [Order.TYPE_MOVE, gold.id], "primero lo que ya tenía mandado")


func test_several_sites_in_a_row() -> void:
	var s := _session([Vector2i(10, 10)])
	var tree := _node(s, "wood", Vector2i(9, 10))
	s.order_gather(_ids(s), tree.id)
	var sites: Array[int] = []
	for x in [12, 15, 18]:
		var done: Dictionary = s.build_next(_ids(s), "house", Vector2i(x, 10))
		assert_true(done["ok"], done["reason"])
		sites.append(done["building_id"])
	assert_eq(s.state.stocks["wood"], 850, "se pagan al colocarlas")
	for _i in 15:
		s.end_turn()
		if sites.all(func(id: int) -> bool: return s.state.buildings[id].complete):
			break
	assert_true(sites.all(func(id: int) -> bool: return s.state.buildings[id].complete), "las hace una detrás de otra")
	_turns(s, 1)
	assert_eq(_groups(s)[0].order.target_resource_id, tree.id, "y vuelve a su árbol")


func test_a_helper_can_be_sent_to_a_new_site_in_the_same_turn() -> void:
	var s := _session([Vector2i(10, 10), Vector2i(10, 12)])
	s.state.vision = Vision.create(60, 40)
	s.state.update_visions(s.data)
	var ids := _ids(s)
	var site: int = s.order_build([ids[0]], "barracks", Vector2i(11, 10))["building_id"]
	assert_eq(s.order_help_build([ids[1]], site), {"ok": true, "reason": ""})


func test_when_it_runs_out_they_take_the_next_one_nearby() -> void:
	var s := _session([Vector2i(5, 3)])
	var little := _node(s, "wood", Vector2i(6, 3), 10)
	var near := _node(s, "wood", Vector2i(7, 5))
	_node(s, "wood", Vector2i(50, 30))
	s.order_gather(_ids(s), little.id)
	_turns(s, 2)
	assert_eq(_groups(s)[0].order.target_resource_id, near.id)
	near.remaining = 1
	_turns(s, 4)
	assert_true(_groups(s)[0].is_idle(), "no cruza el mapa: se para")
	assert_true(PendingOrders.needs_orders(s.state, _groups(s)[0]), "y pide órdenes")


func test_a_crowded_resource_sends_the_rest_beside() -> void:
	var at: Array[Vector2i] = []
	for i in 6:
		at.append(Vector2i(10 + i, 14))
	var s := _session(at)
	var mine := _node(s, "gold", Vector2i(12, 10))
	var beside := _node(s, "gold", Vector2i(16, 10))
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0)]:
		s.state.map.set_terrain(mine.pos + d, GameMap.TERRAIN_WATER) # solo quedan 4 casillas al lado
	s.order_gather(_ids(s), mine.id)
	_turns(s, 3)
	assert_eq(HandWork.workers_at(s.state, "player", mine.id), 4)
	assert_eq(HandWork.workers_at(s.state, "player", beside.id), 2, "los que no caben, a la veta de al lado")


func test_several_groups_on_a_farm_spread_over_the_free_ones() -> void:
	var s := _session([Vector2i(10, 10), Vector2i(20, 10), Vector2i(30, 10)])
	var a := _built(s, "farm", Vector2i(12, 10))
	var b := _built(s, "farm", Vector2i(16, 10))
	var ids := _ids(s)
	var done: Dictionary = s.order_farm(ids, a.id)
	assert_eq([done["ok"], done["assigned_id"]], [true, ids[0]], "el más cercano, a la pedida")
	assert_eq(s.state.units[ids[1]].order.target_building_id, b.id, "otro, a la que queda libre")
	assert_true(s.state.units[ids[2]].is_idle(), "y para el tercero no hay")
	s.end_turn()
	assert_eq(s.state.units[ids[0]].carry_amount, 4 * s.data.food_rate("farm"), "rinde como cuatro")


func test_a_shift_order_keeps_the_job_for_the_end() -> void:
	var s := _session([Vector2i(10, 10)])
	var tree := _node(s, "wood", Vector2i(9, 10))
	s.order_gather(_ids(s), tree.id)
	var u: Unit = _groups(s)[0]
	var site: int = s.order_build(_ids(s), "house", Vector2i(12, 10))["building_id"]
	assert_eq(u.queue.map(func(o: Order) -> String: return o.type), [Order.TYPE_GATHER])
	assert_true(s.cancel_construction(site))
	s.end_turn()
	assert_eq(u.order.target_resource_id, tree.id, "si se cancela la obra, vuelve al árbol")


func test_a_new_order_forgets_the_old_job() -> void:
	var s := _session([Vector2i(10, 10)])
	s.order_gather(_ids(s), _node(s, "wood", Vector2i(9, 10)).id)
	s.order_build(_ids(s), "house", Vector2i(12, 10))
	s.order_move(_ids(s), Vector2i(20, 20))
	_turns(s, 6)
	assert_true(_groups(s)[0].is_idle() and _groups(s)[0].queue.is_empty(), "se queda donde se le ha mandado")


func test_clicking_a_resource_goes_through_its_groups() -> void:
	var s := _session([Vector2i(10, 10), Vector2i(10, 12), Vector2i(20, 20)])
	var ids := _ids(s)
	var tree := _node(s, "wood", Vector2i(9, 11))
	s.order_gather([ids[0], ids[1]], tree.id)
	var none: Array[int] = []
	assert_eq(HandWork.next_in(s.state, "player", "wood", none), ids[0])
	assert_eq(HandWork.next_in(s.state, "player", "wood", [ids[0]]), ids[1])
	assert_eq(HandWork.next_in(s.state, "player", "wood", [ids[1]]), ids[0])
	assert_eq(HandWork.next_in(s.state, "player", "gold", none), -1)


func test_orders_travel_by_network() -> void:
	var a := GameSession.new()
	a.rival_ai_enabled = false
	a.new_game(7, "normal")
	var start: Dictionary = a.state.to_dict()
	var log := sent(a)
	var center: Building = a.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "player")[0]
	var all := _ids(a)
	var placed: int = 0
	for x in range(4, 12):
		if placed < 2 and a.can_place("house", center.origin + Vector2i(x, 0), "", all) == "":
			placed += int(a.build_next(all, "house", center.origin + Vector2i(x, 0))["ok"])
	assert_eq(placed, 2)
	var b := GameSession.new()
	b.rival_ai_enabled = false
	b.new_game(7, "normal")
	b.state = GameState.from_dict(start, b.data)
	OrderLog.from_variant(log.to_text()).apply(b, "player")
	assert_eq(b.checksum(), a.checksum())


func test_old_saves_join_loose_villagers_and_give_the_player_control() -> void:
	var s := GameSession.new()
	s.new_game(7, "normal")
	var one: int = s.data.max_hp("villager")
	for u: Unit in s.state.units.values():
		if u.kind == "villager":
			s.state.units.erase(u.id)
	for i in 6:
		var u := Unit.create(s.state.new_id(), "villager", Vector2i(30 + i, 30), s.data)
		u.squad = 0
		u.max_hp = one
		u.hp = one
		s.state.units[u.id] = u
	s.state.work_split["player"] = {"food": 6, "wood": 0, "gold": 0, "stone": 0}
	var old: Dictionary = s.state.to_dict()
	old["version"] = 9
	var now: GameState = GameState.from_dict(old, s.data)
	var groups: Array[Unit] = WorkSplit.villagers(now, "player")
	assert_eq(groups.map(func(u: Unit) -> int: return u.figures()), [4, 2], "uno entero y otro a medias")
	assert_true(HandWork.by_hand(now, "player"))
	for who: String in now.ai:
		assert_true(not HandWork.by_hand(now, who) or not s.state.work_split.has(who), "la máquina sigue con el suyo")


func test_the_turns_shown_are_the_real_ones() -> void:
	for groups: Array in [[Vector2i(13, 10)], [Vector2i(13, 10), Vector2i(13, 11)], [Vector2i(30, 10)], [Vector2i(13, 10), Vector2i(26, 10)]]:
		for kind: String in ["mill", "barracks", "stable"]:
			var at: Array[Vector2i] = []
			at.assign(groups)
			var s := _session(at)
			var done: Dictionary = s.order_build(_ids(s), kind, Vector2i(10, 10))
			assert_true(done["ok"], done["reason"])
			var site: Building = s.state.buildings[done["building_id"]]
			var said: int = WorkSplit.turns_left(s.state, s.data, site)
			var took: int = 0
			while not site.complete and took < 30:
				s.end_turn()
				took += 1
				site = s.state.buildings[site.id]
			assert_eq(said, took, "%s con %s" % [kind, groups])


func test_a_barracks_says_what_one_group_takes() -> void:
	var s := _session([Vector2i(13, 10)])
	var menu: Array[Dictionary] = OrderList.for_selection(s.state, s.data, _ids(s), -1, false)
	for e in menu:
		if e["id"] == "build:barracks":
			assert_eq(e["takes"], 2, "8 de trabajo entre los cuatro")
		elif e["id"] == "build:mill":
			assert_eq(e["takes"], 1)
