extends "res://tests/base_test.gd"
## #221 parte 4: el establo produce jinetes en cola (como el cuartel con lanceros; cuestan comida y oro) y la IA lo usa.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.options = TroopTurns.TOGETHER.duplicate()
	s.state.map = GameMap.create(40, 40)
	s.state.ages["player"] = 2
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "stable"
	b.origin = Vector2i(10, 10)
	b.size = s.data.building_size("stable")
	b.complete = true
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.stocks["food"] = 500
	s.state.stocks["wood"] = 500
	s.state.stocks["gold"] = 500
	add_finished_houses(s.state, 2)
	return s


func _stable(s: GameSession) -> Building:
	return s.state.buildings.values()[0]


func _run(s: GameSession, turns: int) -> void:
	for i in turns:
		TurnResolver.resolve(s.state, s.data)


func test_datos_del_establo_y_el_jinete() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(d.building_size("stable"), Vector2i(3, 3))
	assert_eq(d.building_cost("stable"), {"wood": 200})
	assert_eq(d.build_effort("stable"), 10)
	assert_eq(d.max_hp("stable"), 480)
	assert_eq(d.armor("stable"), 3)
	assert_true(d.is_buildable("stable"))
	assert_eq(d.unit_cost("horseman"), {"food": 160, "gold": 120}, "la escuadra de dos")
	assert_eq(d.train_turns("horseman"), 5)
	assert_true(d.is_military("horseman") and not d.can_work("horseman"))
	assert_true(d.can_produce("stable", "horseman"))
	assert_true(not d.can_produce("stable", "spearman"), "el establo solo entrena jinetes")
	assert_true(not d.can_produce("barracks", "horseman"), "el cuartel no entrena jinetes")
	assert_true(not d.can_produce("archery_range", "horseman"))
	assert_true(d.queue_capacity("stable") > 0)
	assert_eq(d.sprite_kind("horseman"), "horseman", "el jinete ya tiene su dibujo")
	assert_eq(d.portrait_key("horseman"), "ui/portrait_horseman")


func test_encargar_cobra_comida_y_oro() -> void:
	var s := _session()
	assert_true(s.queue_unit(_stable(s).id, "horseman"))
	assert_eq(s.state.stocks["food"], 340)
	assert_eq(s.state.stocks["gold"], 380)
	assert_eq(s.state.stocks["wood"], 500)
	assert_eq(_stable(s).queue.size(), 1)


func test_sin_oro_no_se_puede_encargar() -> void:
	var s := _session()
	s.state.stocks["gold"] = 119
	assert_eq(s.can_queue(_stable(s).id, "horseman")["reason"], "no_resources")
	s.state.stocks["gold"] = 120
	assert_true(s.can_queue(_stable(s).id, "horseman")["ok"])


func test_bloquea_tropa_de_edad_siguiente() -> void:
	var s := _session()
	s.state.ages["player"] = 1
	assert_eq(s.can_queue(_stable(s).id, "horseman")["reason"], "age")


func test_cola_llena_y_tropa_ajena() -> void:
	var s := _session()
	var b := _stable(s)
	s.state.stocks["food"] = 5000
	s.state.stocks["gold"] = 5000
	add_finished_houses(s.state, 4)
	for i in s.data.queue_capacity("stable"):
		assert_true(s.queue_unit(b.id, "horseman"))
	assert_eq(s.can_queue(b.id, "horseman")["reason"], "queue_full")
	assert_eq(s.can_queue(b.id, "spearman")["reason"], "not_producible")


func test_cancelar_reembolsa() -> void:
	var s := _session()
	var b := _stable(s)
	assert_true(s.queue_unit(b.id, "horseman"))
	assert_true(s.cancel_queued(b.id, 0))
	assert_eq(s.state.stocks["food"], 500)
	assert_eq(s.state.stocks["gold"], 500)
	assert_true(b.queue.is_empty())


func test_nace_a_los_5_turnos_con_sus_datos() -> void:
	var s := _session()
	var b := _stable(s)
	assert_true(s.queue_unit(b.id, "horseman"))
	_run(s, 4)
	assert_eq(s.state.units.size(), 0, "aún no ha nacido")
	_run(s, 1)
	assert_eq(s.state.units.size(), 1)
	var u: Unit = s.state.units.values()[0]
	assert_eq(u.kind, "horseman")
	assert_eq(u.hp, u.max_hp)
	assert_eq(u.armor, 1)
	assert_eq(u.attack, 9)
	assert_eq(s.data.move_per_turn("horseman"), 7.0)
	assert_true(u.is_player())
	assert_true(b.is_adjacent(u.pos), "nace junto al establo")


func test_la_cola_cuenta_para_la_poblacion() -> void:
	var s := _session()
	var antes: int = Population.current(s.state)
	assert_true(s.queue_unit(_stable(s).id, "horseman"))
	assert_eq(Population.current(s.state), antes + 1)


func test_punto_de_reunion() -> void:
	var s := _session()
	var b := _stable(s)
	assert_true(s.set_rally_point(b.id, Vector2i(25, 25)))
	assert_true(s.queue_unit(b.id, "horseman"))
	_run(s, 9)
	var u: Unit = s.state.units.values()[0]
	assert_eq(u.pos, Vector2i(25, 25), "el jinete (7 casillas por turno) llega")


func test_establo_en_ruinas_no_produce() -> void:
	var s := _session()
	var b := _stable(s)
	assert_true(s.queue_unit(b.id, "horseman"))
	b.hp = 0
	_run(s, 5)
	assert_eq(s.state.units.size(), 0, "las ruinas no entrenan")


# --- IA del rival ---

func _game(difficulty: String = "") -> GameSession:
	var s := GameSession.new()
	if difficulty == "":
		s.new_game(7)
		s.state.options = TroopTurns.TOGETHER.duplicate()
	else:
		s.new_game(7, difficulty)
		s.state.options = TroopTurns.TOGETHER.duplicate()
	return s


func _own(s: GameSession, kind: String, only_complete: bool = true) -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in s.state.buildings.values():
		if b.owner == "rival" and b.kind == kind and (b.complete or not only_complete):
			out.append(b)
	return out


func _horsemen(s: GameSession) -> int:
	var n: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and u.kind == "horseman" and not u.dead:
			n += 1
	for b in _own(s, "stable"):
		n += b.queue.size()
	return n


func test_la_ia_construye_el_establo() -> void:
	var s := _game()
	for i in 200:
		for b: Building in s.state.buildings.values():
			b.hp = b.max_hp # que el jugador, que no hace nada, no pierda antes
		s.end_turn()
	assert_true(_own(s, "stable").size() >= 1, "ha construido un establo")
	assert_true(_own(s, "stable", false).size() <= s.data.ai_param("max_stables"), "no pasa del máximo")
	assert_true(not s.state.buildings.values().any(func(b: Building) -> bool:
		return b.owner == "player" and b.kind == "stable"), "no toca lo del jugador")


func test_la_ia_entrena_jinetes_con_recursos_y_poblacion() -> void:
	var s := _game()
	s.state.ages["rival"] = 2
	s.state.turn = 45
	s.state.rival_stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	var town_center: Building = null
	for b: Building in s.state.buildings.values():
		if b.owner == "rival" and b.kind == "town_center":
			town_center = b
	assert_true(town_center != null, "el rival tiene centro urbano")
	var stable := Building.new()
	stable.id = s.state.new_id()
	stable.kind = "stable"
	stable.owner = "rival"
	stable.origin = town_center.origin + Vector2i(5, 5)
	stable.size = s.data.building_size("stable")
	stable.complete = true
	stable.init_hp(s.data)
	s.state.buildings[stable.id] = stable
	var house := Building.new()
	house.id = s.state.new_id()
	house.kind = "house"
	house.owner = "rival"
	house.origin = town_center.origin + Vector2i(7, 0)
	house.size = s.data.building_size("house")
	house.complete = true
	house.init_hp(s.data)
	s.state.buildings[house.id] = house
	s.state.rebuild_occupancy()
	RivalAI.play(s)
	assert_true(_horsemen(s) >= 1, "entrena jinetes cuando puede pagarlos")


func test_la_ia_espera_a_la_poblacion_para_el_establo() -> void:
	var s := _game()
	for i in 2:
		s.end_turn()
	assert_eq(_own(s, "stable", false).size(), 0)


func test_en_facil_la_ia_hace_un_establo_como_mucho() -> void:
	var s := _game("easy")
	for i in 200:
		s.end_turn()
	assert_true(_own(s, "stable", false).size() <= 1)
	assert_eq(s.data.ai_param("max_stables", "easy"), 1)
	assert_eq(s.data.ai_param("max_stables", "normal"), 1)
	assert_eq(s.data.ai_param("max_stables", "hard"), 1)


func test_la_ia_con_establo_es_determinista() -> void:
	var a := _game()
	var b := _game()
	for i in 90:
		a.end_turn()
		b.end_turn()
	assert_eq(JSON.stringify(a.state.to_dict()), JSON.stringify(b.state.to_dict()))


func test_hojas_e_iconos_del_jinete_en_el_catalogo() -> void:
	var c := ArtCatalog.load_default()
	for k in ["unit/horseman_idle", "unit/horseman_walk", "icon/horseman", "ui/horseman", "ui/portrait_horseman"]:
		assert_true(c.has_entry(k), "falta %s" % k)
	assert_eq(VisualState.unit_sheet("horseman", "walk", c), "unit/horseman_walk")
	assert_eq(VisualState.unit_sheet("horseman", "idle", c), "unit/horseman_idle")
	# Golpe y caída propios (parte 6).
	assert_eq(VisualState.unit_sheet("horseman", "attack", c), "unit/horseman_attack")
	assert_eq(VisualState.unit_sheet("horseman", "die", c), "unit/horseman_die")


func test_panel_del_jinete_muestra_ataque_armadura_y_alcance() -> void:
	var s := _session()
	var u := Unit.create(s.state.new_id(), "horseman", Vector2i(20, 20), s.data)
	s.state.units[u.id] = u
	var ids: Array[int] = [u.id]
	assert_true(String(SelectionSummary.summarize(s.state, s.data, ids, -1)["life"]).contains("{attack} 9×2  {armor} 1  {range} 1"))
