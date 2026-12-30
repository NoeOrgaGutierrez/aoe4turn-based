extends "res://tests/base_test.gd"
## Órdenes con condición (`docs/diseño/combate.md`): emboscar y retirarse.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), str(s.data.errors))
	s.state = GameState.new()
	s.state.map = GameMap.create(60, 40)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, who: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = who
	s.state.units[u.id] = u
	return u


func _town(s: GameSession, who: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "town_center"
	b.owner = who
	b.origin = at
	b.size = s.data.building_size(b.kind)
	b.init_hp(s.data)
	b.hp = b.max_hp
	b.complete = true
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _gap(a: Unit, b: Unit) -> int:
	return maxi(absi(a.pos.x - b.pos.x), absi(a.pos.y - b.pos.y))


func test_ambush_waits_and_springs_with_a_stronger_blow() -> void:
	var s := _session()
	var a := _add(s, "swordsman", Vector2i(20, 20))
	assert_true(s.set_stance([a.id] as Array[int], Unit.STANCE_AMBUSH))
	var foe := _add(s, "scout", Vector2i(26, 20), "rival")
	foe.hp = 500
	foe.max_hp = 500
	TurnResolver.resolve(s.state, s.data)
	assert_eq([a.pos, foe.hp], [Vector2i(20, 20), 500], "a 6 casillas lo ve y no se mueve")
	var normal: int = UnitTraits.damage(s.state, s.data, a, foe)
	s.order_move([foe.id] as Array[int], Vector2i(22, 24), "rival")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(500 - foe.hp, normal * (100 + s.data.ambush_pct()) / 100, "salta y pega más fuerte")
	assert_true(a.pos != Vector2i(20, 20), "ha ido a por él")
	var left: int = foe.hp
	foe.order = null
	TurnResolver.resolve(s.state, s.data)
	assert_eq(left - foe.hp, normal, "si sigue al lado, le pega como siempre")


## Los que disparan tampoco lo hacen hasta que alguien se acerca, aunque lo tengan a tiro.
func test_ambushed_archers_hold_fire() -> void:
	var s := _session()
	var a := _add(s, "archer", Vector2i(20, 20))
	s.set_stance([a.id] as Array[int], Unit.STANCE_AMBUSH)
	var foe := _add(s, "scout", Vector2i(24, 20), "rival")
	TurnResolver.resolve(s.state, s.data)
	assert_eq(foe.hp, foe.max_hp, "a 4 casillas, no")
	foe.pos = Vector2i(23, 20)
	TurnResolver.resolve(s.state, s.data)
	assert_true(foe.hp < foe.max_hp, "a 3, sí")


## Con otra orden hace lo que se le manda; y saltar en el último paso también llega.
func test_ambush_only_rules_when_idle() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(20, 20))
	s.set_stance([a.id] as Array[int], Unit.STANCE_AMBUSH)
	s.order_move([a.id] as Array[int], Vector2i(17, 20))
	TurnResolver.resolve(s.state, s.data)
	assert_eq(a.pos, Vector2i(17, 20))
	var foe := _add(s, "spearman", Vector2i(24, 20), "rival")
	foe.stance = Unit.STANCE_HOLD
	s.order_move([foe.id] as Array[int], Vector2i(20, 20), "rival")
	TurnResolver.resolve(s.state, s.data)
	assert_true(foe.hp < foe.max_hp and _gap(a, foe) == 1, "%s %s" % [a.pos, foe.pos])


func test_retreats_to_the_nearest_town_center() -> void:
	var s := _session()
	_town(s, "player", Vector2i(5, 18))
	var a := _add(s, "spearman", Vector2i(30, 20))
	var brave := _add(s, "spearman", Vector2i(30, 30))
	assert_true(s.set_retreat([a.id] as Array[int], 50))
	assert_true(not s.set_retreat([a.id] as Array[int], 33), "solo los que hay en los datos")
	for u: Unit in [a, brave]:
		u.hp = u.max_hp / 2 + 1
		_add(s, "clubman", u.pos + Vector2i(1, 0), "rival")
	var events := TurnResolver.resolve(s.state, s.data)
	assert_true(a.hp > 0 and a.hp * 2 < a.max_hp, "herida: %d de %d" % [a.hp, a.max_hp])
	assert_eq(events.filter(func(e: Dictionary) -> bool: return e["type"] == "retreat").map(func(e: Dictionary) -> int: return e["unit_id"]), [a.id])
	assert_true(a.order != null and a.order.type == Order.TYPE_MOVE and a.order.target_pos.x < 12, "va hacia el centro urbano")
	assert_true(brave.order == null, "sin la orden, aguanta")
	TurnResolver.resolve(s.state, s.data)
	assert_true(a.pos.x < 30, "y se aleja")


## Quien no recibe golpes no se va, aunque esté malherido: así se le puede volver a mandar.
func test_only_retreats_when_hit() -> void:
	var s := _session()
	_town(s, "player", Vector2i(5, 18))
	var a := _add(s, "spearman", Vector2i(30, 20))
	s.set_retreat([a.id] as Array[int], 50)
	a.hp = 5
	TurnResolver.resolve(s.state, s.data)
	assert_true(a.order == null)


func test_both_survive_saving_and_the_panel_cycles() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(20, 20))
	s.set_stance([a.id] as Array[int], Unit.STANCE_AMBUSH)
	s.set_retreat([a.id] as Array[int], 25)
	var back: Unit = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict()))).units[a.id]
	assert_eq([back.stance, back.retreat], [Unit.STANCE_AMBUSH, 25])
	var found: Array = OrderList.for_selection(s.state, s.data, [a.id] as Array[int], -1, false).filter(func(e: Dictionary) -> bool: return String(e["id"]).begins_with("retreat"))
	assert_eq([found.size(), found[0]["id"], found[0]["badge"], found[0]["active"]], [1, "retreat:50", "25 %", true])
