extends "res://tests/base_test.gd"
## Avanzar hasta que pase algo (`docs/diseño/turnos.md`): cuándo se para.

var pending := PendingOrders.new()


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.map = GameMap.create(60, 60)
	s.state.vision = Vision.create(60, 60)
	var far := _add(s, "spearman", Vector2i(5, 5))
	s.order_move([far.id], Vector2i(55, 5)) # de viaje: no pide nada
	s.state.vision.explored.fill(1)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	s.state.update_visions(s.data)
	return u


func _turn(s: GameSession, a: SkipAhead) -> String:
	var all: Array[Dictionary] = []
	var hear := func(ev: Array[Dictionary]) -> void: all.append_array(ev)
	s.turn_resolved.connect(hear)
	s.end_turn()
	s.turn_resolved.disconnect(hear)
	a.take(all)
	a.turn_began()
	return String(a.reason(s, pending).get("text", ""))


func test_sigue_mientras_no_pasa_nada_hasta_el_tope() -> void:
	var s := _session()
	s.data.units["spearman"]["move_per_turn"] = 1
	for u: Unit in s.state.units.values():
		u.move_per_turn = 1
	var a := SkipAhead.new()
	a.start(s)
	for i in SkipAhead.MOST - 1:
		assert_eq(_turn(s, a), "", "turno %d" % i)
	assert_eq(_turn(s, a), "%d turnos sin novedades" % SkipAhead.MOST)


func test_para_cuando_alguien_pide_ordenes() -> void:
	var s := _session()
	var a := SkipAhead.new()
	a.start(s)
	_add(s, "spearman", Vector2i(20, 20))
	assert_eq(_turn(s, a), "1 tropa sin órdenes")


func test_para_con_un_enemigo_nuevo_y_no_con_el_de_antes() -> void:
	var s := _session()
	var post := _add(s, "spearman", Vector2i(30, 30))
	s.defend([post.id])
	_add(s, "spearman", Vector2i(33, 30), "rival").attack = 0
	var a := SkipAhead.new()
	a.start(s)
	assert_eq(_turn(s, a), "", "ya se veía")
	_add(s, "spearman", Vector2i(30, 33), "rival").attack = 0
	assert_eq(_turn(s, a), "Enemigo a la vista")


func test_para_si_atacan_o_acaba_algo() -> void:
	var s := _session()
	var post := _add(s, "spearman", Vector2i(30, 30))
	s.defend([post.id])
	var foe := _add(s, "spearman", Vector2i(31, 30), "rival")
	var a := SkipAhead.new()
	a.start(s)
	a.take([{"type": "attacked", "attacker_id": foe.id, "victim_id": post.id, "damage": 1}] as Array[Dictionary])
	assert_eq(a.reason(s, pending).get("text", ""), "Unidades tuyas atacadas")
	a.take([{"type": "researched", "owner": "player", "tech": s.data.techs_data.keys()[0], "pos": Vector2i(1, 1)}] as Array[Dictionary])
	assert_true(String(a.reason(s, pending).get("text", "")).begins_with("Mejora terminada"))
	a.take([{"type": "spawned", "unit_id": post.id, "pos": post.pos}] as Array[Dictionary])
	assert_eq(a.reason(s, pending), {}, "una tropa nueva con algo que hacer no para")
