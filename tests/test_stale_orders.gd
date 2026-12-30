extends "res://tests/base_test.gd"
## Órdenes guardadas que ya no se pueden hacer: al empezar el turno se quitan y la unidad vuelve a pedir qué hacer (`StaleOrders`).


func _session() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	s.state.vision.update(s.state, s.data)
	return u


func _building(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = owner
	b.origin = at
	b.size = s.data.building_size(kind)
	b.complete = true
	b.walkable = s.data.is_walkable_building(kind)
	b.effort = 1
	b.progress = 1
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	s.state.vision.update(s.state, s.data)
	return b


## Una tropa que ya ha pegado este turno deja mandado atacar a `foe`, que luego acaba en `to`.
func _saved_attack(foe_at: Vector2i, to: Vector2i, before: Callable = Callable()) -> Array:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	_add(s, "scout", Vector2i(14, 13)) # ve lo que pasa cerca
	var foe := _add(s, "villager", foe_at, "rival")
	u.acted = Unit.ACT_STRUCK
	assert_true(s.order_attack([u.id], foe.id)["ok"])
	assert_true(not u.is_idle(), "queda para el turno siguiente")
	if before.is_valid():
		before.call(s, foe)
	foe.pos = to
	tick(s)
	return [s, u, foe]


func test_si_el_enemigo_se_va_vuelve_a_pedir_orden() -> void:
	var r: Array = _saved_attack(Vector2i(12, 10), Vector2i(16, 10))
	var s: GameSession = r[0]
	assert_true(s.state.vision.is_visible(Vector2i(16, 10)), "se le ve, pero no se le alcanza")
	assert_true(PendingOrders.needs_orders(s.state, r[1]))
	assert_true(TurnResolver.preview_side(s.state, s.data, "player")["events"].is_empty(), "sin silueta")
	assert_eq(s.lost_orders.size(), 1)
	assert_eq(TurnNews.lost_rows(s.lost_orders, "player").size(), 1, "y se avisa")
	assert_true(TurnNews.lost_rows(s.lost_orders, "rival").is_empty())


func test_si_se_pierde_de_vista_tambien() -> void:
	var r: Array = _saved_attack(Vector2i(12, 10), Vector2i(40, 40))
	assert_true(PendingOrders.needs_orders((r[0] as GameSession).state, r[1]))


func test_si_aun_se_le_alcanza_la_orden_vale() -> void:
	var r: Array = _saved_attack(Vector2i(12, 10), Vector2i(13, 11))
	assert_true(not (r[1] as Unit).is_idle())
	assert_true((r[0] as GameSession).lost_orders.is_empty())
	tick(r[0])
	assert_true((r[2] as Unit).hp < (r[2] as Unit).max_hp, "y le pega")


func test_a_uno_lejano_que_no_se_mueve_se_sigue_yendo() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	_add(s, "scout", Vector2i(21, 12)) # lo ve
	var foe := _add(s, "villager", Vector2i(22, 10), "rival")
	s.order_attack([u.id], foe.id)
	tick(s)
	assert_true(not u.is_idle(), "no llega, pero sigue donde estaba")
	foe.pos = Vector2i(24, 10)
	StaleOrders.review(s.state, s.data, "player")
	assert_true(u.is_idle(), "se ha movido y no se le alcanza")


func test_ataque_encolado_a_quien_se_ha_ido() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	_add(s, "scout", Vector2i(16, 13)) # lo ve
	var foe := _add(s, "villager", Vector2i(16, 10), "rival")
	later(s, func() -> void:
		s.order_move([u.id], Vector2i(12, 10))
		assert_true(s.order_next([u.id], "attack", foe.pos, foe.id)["ok"]))
	assert_eq(u.queue.size(), 1)
	foe.pos = Vector2i(18, 10)
	tick(s)
	assert_true(PendingOrders.needs_orders(s.state, u))


func test_ataque_a_un_edificio() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	var b := _building(s, "house", Vector2i(12, 10), "rival")
	s.order_attack_building([u.id], b.id)
	tick(s)
	assert_true(not u.is_idle(), "en pie: se le sigue pegando")
	s.state.buildings.erase(b.id)
	s.state.rebuild_occupancy()
	tick(s)
	assert_true(PendingOrders.needs_orders(s.state, u))


func test_viaje_sin_camino() -> void:
	var s := _session()
	var u := _add(s, "spearman", Vector2i(10, 10))
	s.order_move([u.id], Vector2i(30, 10))
	tick(s)
	assert_true(not u.is_idle())
	for c: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]:
		s.state.map.set_terrain(u.pos + c, GameMap.TERRAIN_WATER)
	s.state.map.version += 1
	s.state.vision.update(s.state, s.data)
	StaleOrders.review(s.state, s.data, "player")
	assert_true(u.is_idle(), "encerrada: pide otra orden sin perder el turno")


func test_aldeano_sin_granja() -> void:
	var s := _session()
	var u := _add(s, "villager", Vector2i(10, 10))
	var farm := _building(s, "farm", Vector2i(12, 10))
	assert_eq(s.order_farm([u.id], farm.id)["reason"], "")
	tick(s)
	assert_true(not u.is_idle())
	farm.hp = 0
	StaleOrders.review(s.state, s.data, "player")
	assert_true(PendingOrders.needs_orders(s.state, u, true), "no se cultiva una granja en ruinas")
	assert_eq(s.order_farm([u.id], farm.id)["reason"], "not_a_farm")


func test_aldeano_sin_mas_recurso_cerca() -> void:
	var s := _session()
	_building(s, "town_center", Vector2i(5, 9))
	var u := _add(s, "villager", Vector2i(10, 10))
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "gold"
	r.pos = Vector2i(12, 10)
	r.remaining = 500
	s.state.resources[r.id] = r
	s.state.rebuild_occupancy()
	s.state.vision.update(s.state, s.data)
	assert_true(s.order_gather([u.id], r.id)["ok"])
	assert_true(StaleOrders.review(s.state, s.data, "player").is_empty(), "con recurso sigue")
	s.state.resources.clear()
	s.state.rebuild_occupancy()
	assert_eq(StaleOrders.review(s.state, s.data, "player").size(), 1)
	assert_true(u.is_idle())


func test_la_maquina_no_lo_usa() -> void:
	var r: Array = _saved_attack(Vector2i(12, 10), Vector2i(16, 10), func(s: GameSession, _foe: Unit) -> void: s.state.ai["player"] = "normal")
	assert_true((r[0] as GameSession).lost_orders.is_empty())
