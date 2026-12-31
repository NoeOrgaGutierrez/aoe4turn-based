extends "res://tests/base_test.gd"
## La máquina avanza de edad a su tiempo (docs/diseño/ia.md, «Economía»): ahorra aunque haya algún enemigo cerca, manda a alguien al oro y
## cultiva en vez de ir lejos a por comida.


func _game(level: String = "normal", people: int = 6) -> GameSession:
	var s := GameSession.new()
	start_with_groups(s, 2) # los demás los pone `people`
	s.new_game(7)
	s.rival_ai_enabled = false
	s.state.ai["rival"] = level
	s.state.turn = 45
	s.state.ages["rival"] = 2
	var tc: Building = _tc(s, "rival")
	for id: int in s.state.units.keys():
		if s.state.units[id].kind != "villager":
			s.state.units.erase(id)
	for i in people:
		_unit(s, "villager", "rival", tc.origin + Vector2i(-2 - i % 4, 4 + i / 4))
	_building(s, "barracks", "rival", tc.origin + Vector2i(-8, 0))
	for i in 12:
		_building(s, "house", "rival", tc.origin + Vector2i(-12 - 3 * (i % 2), -6 + i / 2 * 3))
	s.state.stocks_of("rival").merge({"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}, true)
	s.state.update_visions(s.data)
	return s


func _tc(s: GameSession, owner: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.owner == owner and b.kind == "town_center":
			return b
	return null


func _unit(s: GameSession, kind: String, owner: String, pos: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, pos, s.data)
	u.owner = owner
	s.state.units[u.id] = u
	return u


func _building(s: GameSession, kind: String, owner: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.owner = owner
	b.origin = at
	b.size = s.data.building_size(kind)
	b.walkable = s.data.is_walkable_building(kind)
	b.init_hp(s.data, s.state.mods_of(owner, s.data))
	b.hp = b.max_hp
	b.complete = true
	s.state.buildings[b.id] = b
	s.state.rebuild_occupancy()
	return b


func _count(s: GameSession, kind: String) -> int:
	return s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "rival" and b.kind == kind and not b.is_ruined()).size()


func _brain(s: GameSession) -> RivalAI:
	var ai := RivalAI.new()
	ai.who = "rival"
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of("rival")
	ai._tc = ai._find_tc()
	return ai


func _saving(foes: Array, level: String = "normal") -> Dictionary:
	var s := _game(level)
	s.state.turn = 120
	s.state.stocks_of("rival").merge({"food": 300, "wood": 0, "gold": 1000, "stone": 0}, true)
	var tc: Building = _tc(s, "rival")
	for i in 4:
		_unit(s, "spearman", "rival", tc.origin + Vector2i(-3, -2 - i))
	for i in foes.size():
		_unit(s, foes[i], "player", tc.origin + Vector2i(-6, -2 - i))
	s.state.update_visions(s.data)
	var ai := _brain(s)
	ai._advance_age()
	return ai._reserved


func test_ahorra_para_la_edad_con_un_enemigo_suelto_cerca() -> void:
	assert_true(not _saving([]).is_empty(), "sin enemigos ahorra")
	assert_true(not _saving(["scout"]).is_empty(), "un explorador no la para")
	assert_true(not _saving(["spearman"]).is_empty(), "una escuadra con la que puede, tampoco")
	var army: Array = []
	for i in 9:
		army.append("spearman")
	assert_true(_saving(army).is_empty(), "con un ejército encima, antes las tropas")


func test_facil_tampoco_se_para_por_un_enemigo_suelto() -> void:
	assert_true(not _saving(["scout"], "easy").is_empty(), "un explorador no la para")


func test_manda_a_un_grupo_a_lo_que_no_recoge_nadie() -> void:
	var s := _game()
	s.state.work_split["rival"] = {"food": 5, "wood": 5, "gold": 0, "stone": 0}
	var out: Dictionary = RivalAITrabajo._smooth(_brain(s), {"food": 5, "wood": 4, "gold": 1, "stone": 0})
	assert_eq(int(out["gold"]), 1, "aunque solo falte uno")
	s.state.work_split["rival"] = {"food": 5, "wood": 4, "gold": 1, "stone": 0}
	out = RivalAITrabajo._smooth(_brain(s), {"food": 4, "wood": 4, "gold": 2, "stone": 0})
	assert_eq(int(out["gold"]), 1, "si ya hay alguien, por uno no se mueve nadie")


func test_sin_comida_cerca_cultiva_antes_que_ir_lejos() -> void:
	var s := _game()
	for id: int in s.state.resources.keys():
		if s.state.resources[id].type == "food":
			s.state.resources.erase(id)
	var ai := _brain(s)
	assert_eq(ai._food_room(), 0, "sin granjas ni comida a mano no cabe nadie")
	RivalAI.play(s)
	assert_true(_count(s, "farm") >= 1, "pone granjas")
	assert_true(int(s.state.work_split["rival"]["wood"]) >= int(s.state.work_split["rival"]["food"]), "mientras, más gente a la madera")


func test_guarda_para_una_escuadra_si_casi_no_tiene_tropas() -> void:
	var s := _game("normal", 9)
	s.state.stocks_of("rival").merge({"food": 170, "wood": 160, "gold": 0, "stone": 0}, true)
	var ai := _brain(s)
	ai._save_for_army()
	assert_true(not ai._army_savings.is_empty(), "sin tropas, guarda lo que cuesta la más barata")
	for i in 9:
		_unit(s, "spearman", "rival", _tc(s, "rival").origin + Vector2i(-3, -2 - i))
	ai = _brain(s)
	ai._save_for_army()
	assert_true(ai._army_savings.is_empty(), "con ejército, no")


func test_normal_llega_a_la_edad_3_a_tiempo() -> void:
	var s := GameSession.new()
	s.new_match(3025, [{"civ": "francia", "ai": "normal"}, {"civ": "rus", "ai": "normal"}], "continental", 72)
	while s.state.turn < 85 and not s.is_over():
		s.end_turn()
	assert_true(s.state.age_of("player") >= 3 or s.state.age_of("rival") >= 3, "edades %d y %d en el turno 85" % [s.state.age_of("player"), s.state.age_of("rival")])


## Noe, 31 dic 2026: «que la IA sea competente en cualquier dificultad». Va más despacio, pero no se queda en el Bronce ni sin oro.
func test_facil_avanza_y_recoge_oro() -> void:
	var s := GameSession.new()
	s.new_match(3025, [{"civ": "francia", "ai": "easy"}, {"civ": "rus", "ai": "easy"}], "continental", 72)
	while s.state.turn < 110 and not s.is_over():
		s.end_turn()
	assert_true(s.state.age_of("player") >= 3 and s.state.age_of("rival") >= 3, "edades %d y %d en el turno 110" % [s.state.age_of("player"), s.state.age_of("rival")])
	for who in ["player", "rival"]:
		assert_true(int(s.state.stats[who]["gathered"]["gold"]) > 0, "%s ha recogido oro" % who)


## Noe, 31 dic 2026: en una partida de 159 turnos las máquinas no recogieron nada de piedra. Llega con la edad 3, que es cuando la pide lo demás.
func test_recoge_piedra_para_la_edad_4() -> void:
	var s := _game("normal", 9)
	s.state.ages["rival"] = 3
	s.state.turn = 90
	s.state.stocks_of("rival").merge({"food": 600, "wood": 300, "gold": 500, "stone": 0}, true)
	var tc: Building = _tc(s, "rival")
	var r := ResourceNode.new()
	for id: int in s.state.resources:
		if s.state.resources[id].type == "stone" and RivalAI._dist_to(tc, s.state.resources[id].pos) <= 14:
			r = s.state.resources[id]
	s.state.vision_of("rival").discover([r.pos] as Array[Vector2i], s.state, 6)
	for i in 6:
		_unit(s, "spearman", "rival", tc.origin + Vector2i(-3, -2 - i))
	s.state.update_visions(s.data)
	for _i in 6:
		RivalAI.play(s)
		s.state.turn += 1
	assert_true(int(s.state.work_split["rival"]["stone"]) >= 1, "reparto %s" % str(s.state.work_split["rival"]))
