extends "res://tests/base_test.gd"
## #221 parte 1: el campo de tiro produce arqueros en cola (como el cuartel con lanceros) y la IA lo usa.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.options = TroopTurns.TOGETHER.duplicate()
	s.state.map = GameMap.create(40, 40)
	s.state.ages["player"] = 2
	s.state.techs["player"] = ["evolve_archer"]
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "archery_range"
	b.origin = Vector2i(10, 10)
	b.size = s.data.building_size("archery_range")
	b.complete = true
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	s.state.stocks["food"] = 500
	s.state.stocks["wood"] = 500
	add_finished_houses(s.state, 2)
	return s


func _range(s: GameSession) -> Building:
	return s.state.buildings.values()[0]


func _run(s: GameSession, turns: int) -> void:
	for i in turns:
		TurnResolver.resolve(s.state, s.data)


func test_datos_del_campo_de_tiro_y_el_arquero() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(d.building_size("archery_range"), Vector2i(3, 3))
	assert_eq(d.building_cost("archery_range"), {"wood": 150})
	assert_eq(d.build_effort("archery_range"), 8)
	assert_eq(d.max_hp("archery_range"), 420)
	assert_eq(d.armor("archery_range"), 3)
	assert_true(d.is_buildable("archery_range"))
	assert_eq(d.unit_cost("archer"), {"food": 120, "wood": 160}, "la escuadra de cuatro")
	assert_eq(d.train_turns("archer"), 6)
	assert_true(d.is_military("archer") and not d.can_work("archer"))
	assert_true(d.can_produce("archery_range", "archer"))
	assert_true(not d.can_produce("archery_range", "spearman"), "el campo de tiro solo entrena arqueros")
	assert_true(not d.can_produce("barracks", "archer"), "el cuartel no entrena arqueros")
	assert_true(d.queue_capacity("archery_range") > 0)


func test_arquero_con_arte_propio() -> void:
	var d := GameData.new()
	assert_true(d.load_all())
	assert_eq(d.sprite_kind("archer"), "archer", "el arquero ya tiene su dibujo")
	assert_eq(d.portrait_key("archer"), "ui/portrait_archer")
	assert_eq(d.sprite_kind("spearman"), "spearman")
	assert_eq(d.sprite_kind("archery_range"), "archery_range")
	assert_eq(d.attack_range("archer"), 4)
	assert_eq(d.attack_range("spearman"), 1, "sin `range`: cuerpo a cuerpo")


func test_panel_muestra_ataque_armadura_y_alcance() -> void:
	var s := _session()
	var a := Unit.create(s.state.new_id(), "archer", Vector2i(20, 20), s.data)
	s.state.units[a.id] = a
	var sp := Unit.create(s.state.new_id(), "spearman", Vector2i(21, 20), s.data)
	s.state.units[sp.id] = sp
	var ids_a: Array[int] = [a.id]
	var ids_s: Array[int] = [sp.id]
	assert_true(String(SelectionSummary.summarize(s.state, s.data, ids_a, -1)["life"]).contains("{attack} 5×4  {armor} 0  {range} 4"))
	assert_true(String(SelectionSummary.summarize(s.state, s.data, ids_s, -1)["life"]).contains("{attack} 8×4  {armor} 1  {range} 1"))


func test_hojas_e_iconos_del_arquero_en_el_catalogo() -> void:
	var c := ArtCatalog.load_default()
	for k in ["unit/archer_idle", "unit/archer_walk", "icon/archer", "ui/archer", "ui/portrait_archer"]:
		assert_true(c.has_entry(k), "falta %s" % k)
	assert_eq(VisualState.unit_sheet("archer", "walk", c), "unit/archer_walk")
	assert_eq(VisualState.unit_sheet("archer", "idle", c), "unit/archer_idle")


func test_encargar_cobra_coste() -> void:
	var s := _session()
	assert_true(s.queue_unit(_range(s).id, "archer"))
	assert_eq(s.state.stocks["food"], 380)
	assert_eq(s.state.stocks["wood"], 340)
	assert_eq(_range(s).queue.size(), 1)


func test_bloquea_tropa_de_edad_siguiente() -> void:
	var s := _session()
	s.state.ages["player"] = 1
	assert_eq(s.can_queue(_range(s).id, "archer")["reason"], "age")


func test_sin_recursos_cola_llena_y_tropa_ajena() -> void:
	var s := _session()
	var b := _range(s)
	s.state.stocks["wood"] = 10
	assert_eq(s.can_queue(b.id, "archer")["reason"], "no_resources")
	s.state.stocks["wood"] = 5000
	s.state.stocks["food"] = 5000
	add_finished_houses(s.state, 8)
	for i in s.data.queue_capacity("archery_range"):
		assert_true(s.queue_unit(b.id, "archer"))
	assert_eq(s.can_queue(b.id, "archer")["reason"], "queue_full")
	assert_eq(s.can_queue(b.id, "spearman")["reason"], "not_producible")


func test_cancelar_reembolsa() -> void:
	var s := _session()
	var b := _range(s)
	assert_true(s.queue_unit(b.id, "archer"))
	assert_true(s.cancel_queued(b.id, 0))
	assert_eq(s.state.stocks["food"], 500)
	assert_eq(s.state.stocks["wood"], 500)
	assert_true(b.queue.is_empty())


func test_nace_a_los_6_turnos_con_vida_y_bando() -> void:
	var s := _session()
	var b := _range(s)
	assert_true(s.queue_unit(b.id, "archer"))
	_run(s, 5)
	assert_eq(s.state.units.size(), 0, "aún no ha nacido")
	_run(s, 1)
	assert_eq(s.state.units.size(), 1)
	var u: Unit = s.state.units.values()[0]
	assert_eq(u.kind, "archer")
	assert_eq(u.hp, u.max_hp)
	assert_eq(u.armor, 0)
	assert_eq(u.attack, 5)
	assert_true(u.is_player())
	assert_true(b.is_adjacent(u.pos), "nace junto al campo de tiro")


func test_la_cola_cuenta_para_la_poblacion() -> void:
	var s := _session()
	var antes: int = Population.current(s.state)
	assert_true(s.queue_unit(_range(s).id, "archer"))
	assert_eq(Population.current(s.state), antes + 1)


func test_punto_de_reunion() -> void:
	var s := _session()
	var b := _range(s)
	assert_true(s.set_rally_point(b.id, Vector2i(25, 25)))
	assert_true(s.queue_unit(b.id, "archer"))
	_run(s, 16)
	var u: Unit = s.state.units.values()[0]
	assert_eq(u.pos, Vector2i(25, 25))


func test_campo_de_tiro_en_ruinas_no_produce() -> void:
	var s := _session()
	var b := _range(s)
	assert_true(s.queue_unit(b.id, "archer"))
	b.hp = 0
	_run(s, 8)
	assert_eq(s.state.units.size(), 0, "las ruinas no entrenan")


func test_el_arquero_pelea_con_sus_datos() -> void:
	# Daño = ataque − armadura (sin bonus hasta la parte 6): el arquero (5) a un lancero (armadura 1) hace 4.
	var s := _session()
	var a := Unit.create(s.state.new_id(), "archer", Vector2i(20, 20), s.data)
	var l := Unit.create(s.state.new_id(), "spearman", Vector2i(21, 20), s.data)
	assert_eq(maxi(s.data.min_damage(), a.attack - l.armor), 4)
	assert_eq(maxi(s.data.min_damage(), l.attack - a.armor), 8)


# --- IA del rival ---

func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.state.options = TroopTurns.TOGETHER.duplicate()
	return s


func _own(s: GameSession, kind: String, only_complete: bool = true) -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in s.state.buildings.values():
		if b.owner == "rival" and b.kind == kind and (b.complete or not only_complete):
			out.append(b)
	return out


func _ranged_units(s: GameSession) -> int:
	var n: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and u.kind in ["archer", "crossbowman"] and not u.dead:
			n += 1
	for b in _own(s, "archery_range"):
		n += b.queue.size()
	return n


func test_la_ia_construye_el_campo_de_tiro() -> void:
	var s := _game()
	for i in 130:
		s.end_turn()
	assert_true(_own(s, "archery_range").size() >= 1,
		"ha construido un campo de tiro: edad=%d población=%d comida=%d madera=%d" % [
			s.state.age_of("rival"), Population.current(s.state, "rival"),
			s.state.rival_stocks["food"], s.state.rival_stocks["wood"]])
	assert_true(_own(s, "archery_range", false).size() <= s.data.ai_param("max_archery_ranges"), "no pasa del máximo")
	assert_true(not s.state.buildings.values().any(func(b: Building) -> bool:
		return b.owner == "player" and b.kind == "archery_range"), "no toca lo del jugador")


func test_la_ia_entrena_arqueros_con_recursos_y_poblacion() -> void:
	var s := _game()
	s.state.ages["rival"] = 2
	s.state.turn = 45
	s.state.rival_stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	var town_center: Building = null
	for b: Building in s.state.buildings.values():
		if b.owner == "rival" and b.kind == "town_center":
			town_center = b
	assert_true(town_center != null, "el rival tiene centro urbano")
	var range := Building.new()
	range.id = s.state.new_id()
	range.kind = "archery_range"
	range.owner = "rival"
	range.origin = town_center.origin + Vector2i(5, 5)
	range.size = s.data.building_size("archery_range")
	range.complete = true
	range.init_hp(s.data)
	s.state.buildings[range.id] = range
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
	assert_true(_ranged_units(s) >= 1, "entrena arqueros cuando puede pagarlos")


func test_la_ia_espera_a_la_poblacion_para_el_campo_de_tiro() -> void:
	var s := _game()
	for i in 2:
		s.end_turn()
	assert_eq(_own(s, "archery_range", false).size(), 0)


func test_en_facil_la_ia_hace_un_campo_de_tiro_como_mucho() -> void:
	var s := GameSession.new()
	s.new_game(7, "easy")
	s.state.options = TroopTurns.TOGETHER.duplicate()
	for i in 130:
		s.end_turn()
	assert_true(_own(s, "archery_range", false).size() <= 1)
	assert_eq(s.data.ai_param("max_archery_ranges", "easy"), 1)
	assert_eq(s.data.ai_param("max_archery_ranges", "hard"), 2)


func test_la_ia_con_arqueros_es_determinista() -> void:
	var a := _game()
	var b := _game()
	for i in 90:
		a.end_turn()
		b.end_turn()
	assert_eq(JSON.stringify(a.state.to_dict()), JSON.stringify(b.state.to_dict()))
