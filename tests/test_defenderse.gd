extends "res://tests/base_test.gd"
## «Defenderse»: la tropa que no hace nada en su turno (`docs/diseño/turnos_por_orden.md`).


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.map = GameMap.create(48, 48)
	s.state.vision = Vision.create(48, 48)
	s.state.ai.clear()
	reveal_all(s.state)
	return s


func _add(s: GameSession, kind: String, at: Vector2i, owner: String = "player") -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _hits(events: Array) -> Array:
	return events.filter(func(e: Dictionary) -> bool: return e["type"] == "attacked")


func test_quien_no_hace_nada_se_defiende() -> void:
	var s := _session()
	var quieta := _add(s, "spearman", Vector2i(10, 10))
	var movida := _add(s, "spearman", Vector2i(10, 20))
	var viaje := _add(s, "spearman", Vector2i(10, 30))
	s.order_move([movida.id], Vector2i(11, 20))
	s.order_move([viaje.id], Vector2i(40, 30))
	s.end_turn()
	assert_eq([quieta.defending, movida.defending, viaje.defending], [true, false, false])
	s.end_turn()
	assert_true(movida.defending, "al turno siguiente, quieta, también")
	assert_true(Unit.from_dict(JSON.parse_string(JSON.stringify(quieta.to_dict()))).defending, "se guarda")
	s.order_move([quieta.id], Vector2i(11, 10))
	assert_true(not quieta.defending, "al moverse deja de hacerlo")


func test_sin_orden_no_ataca_sola() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(11, 10), "rival")
	s.end_turn()
	assert_eq([a.hp, b.hp], [a.max_hp, b.max_hp])
	assert_eq(a.pos, Vector2i(10, 10))


func test_recibe_menos_y_responde_mas_fuerte() -> void:
	var blows: Array = []
	for defends in [false, true]:
		var s := _session()
		var a := _add(s, "spearman", Vector2i(10, 10))
		var b := _add(s, "spearman", Vector2i(11, 10), "rival")
		b.defending = defends
		var f: Dictionary = CombatForecast.fight(s.state, s.data, [a.id], b.id, -1, "player")
		var seen: Array = []
		s.troops_acted.connect(func(ev: Array[Dictionary]) -> void: seen.append_array(_hits(ev)))
		s.order_attack([a.id], b.id)
		var got: Array = seen.map(func(e: Dictionary) -> int: return int(e["damage"]))
		assert_eq([int(f["damage"]), int(f["received"])], got, "el pronóstico cuenta la defensa")
		blows.append(got)
	assert_eq(blows[1], [int(blows[0][0]) * 75 / 100, int(blows[0][1]) * 125 / 100])


func test_los_de_al_lado_no_responden_por_ella() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(11, 10), "rival")
	for u: Unit in [b, _add(s, "archer", Vector2i(13, 10), "rival"), _add(s, "spearman", Vector2i(11, 11), "rival")]:
		u.defending = true
	var life: int = a.hp
	var back: int = UnitTraits.answer(s.state, s.data, b, a)
	s.order_attack([a.id], b.id)
	assert_eq(life - a.hp, back)


func test_un_arquero_no_recibe_respuesta() -> void:
	var s := _session()
	var a := _add(s, "archer", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(13, 10), "rival")
	b.defending = true
	s.order_attack([a.id], b.id)
	assert_true(b.hp < b.max_hp)
	assert_eq(a.hp, a.max_hp)


func test_atacar_gasta_la_defensa() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var b := _add(s, "spearman", Vector2i(11, 10), "rival")
	s.end_turn()
	assert_true(a.defending)
	s.order_attack([a.id], b.id)
	assert_true(not a.defending)
	s.end_turn()
	assert_true(not a.defending, "ni durante el turno del rival")


func test_el_boton_solo_quita_el_aviso() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	var ids: Array = OrderList.for_selection(s.state, s.data, [a.id], -1, false).map(func(e: Dictionary) -> String: return e["id"])
	assert_true(ids.has("defend"))
	assert_true(not ids.any(func(id: String) -> bool: return id.begins_with("stance") or id.begins_with("guard")), "%s" % [ids])
	assert_eq(PendingOrders.groups(s.state, s.data, "player").size(), 1)
	s.defend([a.id])
	assert_eq(PendingOrders.groups(s.state, s.data, "player").size(), 0)
	s.end_turn()
	assert_true(a.defending)
	assert_eq(PendingOrders.groups(s.state, s.data, "player").size(), 0, "ni en el turno siguiente")


func test_avisa_de_quien_se_ha_acercado_y_puede_pegar() -> void:
	var s := _session()
	var a := _add(s, "spearman", Vector2i(10, 10))
	_add(s, "spearman", Vector2i(13, 10), "rival")
	s.order_move([a.id], Vector2i(12, 10))
	assert_eq(PendingOrders.groups(s.state, s.data, "player").size(), 1)
	s.end_turn()
	assert_true(not a.defending)


func test_la_maquina_ataca_si_le_compensa_y_si_no_se_defiende() -> void:
	for level in ["easy", "normal", "hard"]:
		for foe in ["villager", "spearman"]:
			var s := _session()
			s.state.ai["rival"] = level
			var r := _add(s, "horseman", Vector2i(11, 10), "rival")
			var t := _add(s, foe, Vector2i(10, 10))
			s.end_turn()
			var attacks: bool = foe == "villager" or level == "easy"
			assert_eq(t.hp < t.max_hp, attacks, "%s contra %s" % [level, foe])
			assert_eq(r.defending, not attacks)
