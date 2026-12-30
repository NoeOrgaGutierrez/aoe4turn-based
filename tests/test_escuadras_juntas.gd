extends "res://tests/base_test.gd"
## Escuadras a medias que se juntan dentro de un ejército (`Squads.merge`, `docs/diseño/unidades.md`, «Ejércitos»).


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


## Escuadra con `men` soldados enteros en pie, menos `hurt` de vida, del ejército `army`.
func _add(s: GameSession, men: int, at: Vector2i, army: int = 7, kind: String = "spearman", hurt: int = 0, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	u.army = army
	u.hp = u.max_hp * men / u.men() - hurt
	s.state.units[u.id] = u
	assert_eq(u.figures(), men, "soldados de partida")
	return u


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
		Squads.merge(s.state, s.data, "player")
		assert_eq(_men(s), sizes[2], "%d y %d" % [sizes[0], sizes[1]])
		assert_eq(s.state.units.values().reduce(func(n: int, u: Unit) -> int: return n + u.hp, 0), life, "la vida se suma")


func test_no_se_pierde_ningun_soldado() -> void:
	var s := _session()
	var a := _add(s, 2, Vector2i(10, 10), 7, "spearman", 8)
	var b := _add(s, 2, Vector2i(11, 10), 7, "spearman", 8)
	var one: int = a.max_hp / a.men()
	var life: int = a.hp + b.hp
	Squads.merge(s.state, s.data, "player")
	assert_eq(_men(s), [4], "dos y dos heridas son cuatro")
	var left: Unit = s.state.units.values()[0]
	assert_true(left.hp >= life and left.hp < life + one, "se completa menos de un soldado")


func test_solo_en_el_mismo_ejercito_la_misma_tropa_y_cerca() -> void:
	var s := _session()
	_add(s, 2, Vector2i(10, 10))
	_add(s, 2, Vector2i(11, 10), 8)
	_add(s, 2, Vector2i(12, 10), 0)
	_add(s, 2, Vector2i(10, 11), 7, "archer")
	_add(s, 2, Vector2i(20, 10))
	assert_true(Squads.merge(s.state, s.data, "player").is_empty())
	assert_eq(s.state.units.size(), 5)


func test_se_queda_la_que_tiene_mas_soldados_en_su_sitio() -> void:
	var s := _session()
	var small := _add(s, 1, Vector2i(10, 10))
	var big := _add(s, 3, Vector2i(12, 10))
	var foe := _add(s, 4, Vector2i(5, 10), 0, "spearman", 0, "rival")
	foe.order = Order.new()
	foe.order.type = Order.TYPE_ATTACK
	foe.order.target_unit_id = small.id
	var got: Array[Dictionary] = Squads.merge(s.state, s.data, "player")
	assert_eq(s.state.units.keys(), [big.id, foe.id])
	assert_eq(big.pos, Vector2i(12, 10))
	assert_eq(foe.order.target_unit_id, big.id, "quien iba a por la otra va a por esta")
	assert_eq(got[0]["from"], [small.id])
	assert_eq(TurnNews.merged_rows(got, "player").size(), 1, "y se avisa")
	assert_true(TurnNews.merged_rows(got, "rival").is_empty())


func test_la_que_ya_ha_pegado_espera_al_turno_siguiente() -> void:
	var s := _session()
	var a := _add(s, 2, Vector2i(10, 10), 0)
	var b := _add(s, 2, Vector2i(11, 10), 0)
	_add(s, 4, Vector2i(28, 28), 0, "spearman", 0, "rival")
	a.acted = Unit.ACT_STRUCK
	assert_true(s.set_army([a.id, b.id] as Array[int], 1))
	assert_eq(s.state.units.size(), 3, "si no, pegaría dos veces")
	s.end_turn()
	s.finish_resolution()
	while s.is_resolving:
		s.finish_resolution()
	assert_eq(_men(s), [4, 4], "al empezar el turno se juntan")
	assert_eq(s.merged.size(), 1)


func test_al_formar_el_ejercito_se_juntan_ya() -> void:
	var s := _session()
	var a := _add(s, 2, Vector2i(10, 10), 0)
	var b := _add(s, 2, Vector2i(11, 10), 0)
	assert_true(s.set_army([a.id, b.id] as Array[int], 1))
	assert_eq(_men(s), [4])


func test_la_maquina_tambien() -> void:
	var s := _session()
	s.rival_ai_enabled = true
	s.state.ai["rival"] = "normal"
	_add(s, 2, Vector2i(10, 10), 7, "spearman", 0, "rival")
	_add(s, 2, Vector2i(11, 10), 7, "spearman", 0, "rival")
	_add(s, 4, Vector2i(28, 28))
	s.end_turn()
	assert_eq(s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "rival").size(), 1)
