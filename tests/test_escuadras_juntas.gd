extends "res://tests/base_test.gd"
## «Juntar» escuadras a medias (`Squads.merge`, `docs/diseño/unidades.md`, «Juntar escuadras»).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.map = GameMap.create(32, 32)
	s.state.vision = Vision.create(32, 32)
	s.state.ai.clear()
	reveal_all(s.state)
	return s


## Escuadra con `men` soldados enteros en pie, menos `hurt` de vida.
func _add(s: GameSession, men: int, at: Vector2i, kind: String = "spearman", hurt: int = 0, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	u.hp = u.max_hp * men / u.men() - hurt
	s.state.units[u.id] = u
	assert_eq(u.figures(), men, "soldados de partida")
	return u


func _ids(s: GameSession) -> Array[int]:
	var out: Array[int] = []
	out.assign(s.state.units.keys())
	return out


func _button(s: GameSession) -> Array:
	return OrderList.for_selection(s.state, s.data, _ids(s), -1, false).filter(func(e: Dictionary) -> bool: return e["id"] == "merge")


func _men(s: GameSession) -> Array:
	var out: Array = s.state.units.values().map(func(u: Unit) -> int: return u.figures())
	out.sort()
	return out


func test_se_juntan_las_que_caben() -> void:
	for sizes: Array in [[2, 2, [4]], [1, 3, [4]], [1, 2, [3]], [2, 3, [2, 3]], [4, 1, [1, 4]]]:
		var s := _session()
		var a := _add(s, sizes[0], Vector2i(10, 10))
		var b := _add(s, sizes[1], Vector2i(11, 10))
		var life: int = a.hp + b.hp
		s.merge_squads(_ids(s))
		assert_eq(_men(s), sizes[2], "%d y %d" % [sizes[0], sizes[1]])
		assert_eq(s.state.units.values().reduce(func(n: int, u: Unit) -> int: return n + u.hp, 0), life, "la vida se suma")


func test_no_se_pierde_ningun_soldado() -> void:
	var s := _session()
	var a := _add(s, 2, Vector2i(10, 10), "spearman", 8)
	var b := _add(s, 2, Vector2i(11, 10), "spearman", 8)
	var one: int = a.max_hp / a.men()
	var life: int = a.hp + b.hp
	s.merge_squads(_ids(s))
	assert_eq(_men(s), [4], "dos y dos heridas son cuatro")
	var left: Unit = s.state.units.values()[0]
	assert_true(left.hp >= life and left.hp < life + one, "se completa menos de un soldado")


func test_solo_la_misma_tropa_y_cerca() -> void:
	var s := _session()
	_add(s, 2, Vector2i(10, 10))
	_add(s, 2, Vector2i(10, 11), "archer")
	assert_true(_button(s).is_empty(), "sin nada que juntar no hay botón")
	_add(s, 2, Vector2i(20, 10))
	assert_true(not _button(s)[0]["enabled"], "están lejos: el botón dice por qué no")
	assert_true(not s.merge_squads(_ids(s)))
	assert_eq(s.state.units.size(), 3)


func test_se_queda_la_que_tiene_mas_soldados_en_su_sitio() -> void:
	var s := _session()
	var small := _add(s, 1, Vector2i(10, 10))
	var big := _add(s, 3, Vector2i(12, 10))
	var foe := _add(s, 4, Vector2i(5, 10), "spearman", 0, "rival")
	foe.order = Order.new()
	foe.order.type = Order.TYPE_ATTACK
	foe.order.target_unit_id = small.id
	assert_true(_button(s)[0]["enabled"])
	assert_true(s.merge_squads(_ids(s)))
	assert_eq(s.state.units.keys(), [big.id, foe.id])
	assert_eq(big.pos, Vector2i(12, 10))
	assert_eq(foe.order.target_unit_id, big.id, "quien iba a por la otra va a por esta")
	assert_true(_button(s).is_empty())


func test_la_que_ya_ha_pegado_espera_y_nada_se_junta_solo() -> void:
	var s := _session()
	var a := _add(s, 2, Vector2i(10, 10))
	_add(s, 2, Vector2i(11, 10))
	_add(s, 4, Vector2i(28, 28), "spearman", 0, "rival")
	a.acted = Unit.ACT_STRUCK
	assert_true(not s.merge_squads(_ids(s)), "si no, pegaría dos veces")
	s.end_turn()
	while s.is_resolving:
		s.finish_resolution()
	assert_eq(s.state.units.size(), 3, "solo si lo pide el jugador")
	assert_true(s.merge_squads(_ids(s)))
	assert_eq(_men(s), [4, 4])


func test_la_maquina_las_junta() -> void:
	var s := _session()
	s.rival_ai_enabled = true
	s.state.ai["rival"] = "normal"
	_add(s, 2, Vector2i(10, 10), "spearman", 0, "rival")
	_add(s, 2, Vector2i(11, 10), "spearman", 0, "rival")
	_add(s, 4, Vector2i(28, 28))
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.kind = "town_center"
	tc.owner = "rival"
	tc.origin = Vector2i(12, 12)
	tc.size = Vector2i(3, 3)
	tc.complete = true
	tc.hp = 1000
	tc.max_hp = 1000
	s.state.buildings[tc.id] = tc
	s.end_turn()
	assert_eq(s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "rival" and u.kind == "spearman").size(), 1)
