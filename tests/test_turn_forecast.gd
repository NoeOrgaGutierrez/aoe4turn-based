extends "res://tests/base_test.gd"
## Las órdenes que se dan mientras mueven otros se ven como previsión y se hacen al llegar el turno propio.


func _session() -> GameSession:
	var s := GameSession.new()
	listen(s)
	s.data = GameData.new()
	s.data.load_all()
	s.state = GameState.new()
	s.state.map = GameMap.new()
	s.state.map.width = 40
	s.state.map.height = 40
	s.state.map.terrain.resize(1600)
	s.state.rebuild_occupancy()
	s.state.vision = Vision.create(40, 40)
	s.state.rival_vision = Vision.create(40, 40, Unit.OWNER_RIVAL)
	return s


func _unit(s: GameSession, kind: String, owner: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


## Fuera de su turno nadie se mueve: solo se sabe dónde acabará, y se puede cambiar.
func test_an_order_only_shows_where_it_will_end() -> void:
	var s := _session()
	var u := _unit(s, "spearman", "player", Vector2i(5, 20))
	s.state.update_visions(s.data)
	var ids: Array[int] = [u.id]
	later(s, func() -> void: s.order_move(ids, Vector2i(30, 20)))
	assert_eq(TurnResolver.preview_side(s.state, s.data, "player")["ends"], {u.id: Vector2i(9, 20)}, "la silueta, a cuatro casillas")
	assert_eq(u.pos, Vector2i(5, 20), "la unidad sigue en su sitio")
	later(s, func() -> void: s.order_move(ids, Vector2i(5, 18)))
	s.end_turn()
	assert_eq(u.pos, Vector2i(5, 18), "vale la última orden")


## Al atacar, la previsión dice dónde acaba y el daño que hará; el golpe es el previsto.
func test_attack_forecast_matches_the_turn() -> void:
	var s := _session()
	var a := _unit(s, "spearman", "player", Vector2i(10, 10))
	var b := _unit(s, "spearman", "rival", Vector2i(13, 10))
	s.state.update_visions(s.data)
	later(s, func() -> void: s.order_attack([a.id] as Array[int], b.id))
	var plan: Dictionary = TurnResolver.preview_side(s.state, s.data, "player")
	assert_eq(plan["ends"][a.id].x, 12, "llegará a su lado")
	assert_eq((plan["events"][a.id] as Array).map(func(e: Dictionary) -> String: return e["type"]), ["moved", "attacked"],
		"la silueta anda y pega")
	s.state.ai.clear()
	s.end_turn()
	assert_eq(b.hp, b.max_hp - int(plan["units"][b.id]), "hace el daño previsto")
	assert_true(a.hp < a.max_hp, "y le contestan")
