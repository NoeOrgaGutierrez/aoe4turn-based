extends "res://tests/base_test.gd"
## Opciones de la partida (`docs/diseño/opciones.md`): recursos, ritmo, era inicial y era final.


func _match(options: Dictionary, list: Array = [{"civ": "inglaterra"}, {"civ": "francia", "ai": "normal"}]) -> GameSession:
	var s := GameSession.new()
	s.new_match(7, list, "arena", 56, options)
	return s


func test_sin_opciones_todo_sigue_igual() -> void:
	var a: GameSession = _match({})
	var b: GameSession = _match({"resources": "normal", "pace": "normal", "start_age": 1, "end_age": 6, "turns": "together"})
	assert_true(b.state.options.is_empty(), "las de siempre no se guardan")
	assert_eq(a.checksum(), b.checksum())
	assert_eq(int(a.state.stocks["food"]), 350)


func test_recursos_cambian_reservas_y_mapa() -> void:
	var normal: GameSession = _match({})
	var rich: GameSession = _match({"resources": "high"})
	assert_eq(int(rich.state.stocks["food"]), 700)
	assert_eq(int(rich.state.rival_stocks["wood"]), 400, "a todos igual")
	assert_eq(normal.state.resources.size(), rich.state.resources.size())
	for id in normal.state.resources:
		var r: ResourceNode = normal.state.resources[id]
		if (rich.state.resources[id] as ResourceNode).remaining != r.remaining * 3 / 2:
			assert_true(false, "%s %s sin la mitad más" % [r.type, r.kind])
			return


func test_ritmo_cambia_recoleccion_y_turnos() -> void:
	var normal: GameSession = _match({})
	var fast: GameSession = _match({"pace": "very_fast"})
	assert_eq(fast.data.build_effort("barracks"), normal.data.build_effort("barracks") / 2)
	assert_eq(fast.data.age_effort(2), 6)
	assert_eq(fast.data.train_turns("villager"), 2)
	assert_eq(fast.data.tech_turns("wood_axes"), 2)
	var a: int = normal.state.mods_of("player", normal.data).gather_permille("gold")
	assert_eq(fast.state.mods_of("player", fast.data).gather_permille("gold"), a * 2)
	var slow: GameSession = _match({"pace": "slow"})
	assert_eq(slow.data.train_turns("villager"), 6)


func test_era_inicial_con_mejoras_y_tropas_de_antes() -> void:
	var s: GameSession = _match({"start_age": 3})
	for who in s.state.players:
		assert_eq(s.state.age_of(who), 3)
		assert_true(s.state.has_tech(who, "melee_1"), "las de eras anteriores, hechas")
		assert_true(not s.state.has_tech(who, "wood_saw"), "las de su era, no")
	var kinds: Array = s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "player").map(func(u: Unit) -> String: return u.kind)
	assert_true(not kinds.has("clubman"), "el garrotero ya es lancero")
	assert_true(kinds.has("spearman"))
	assert_eq(int(s.state.stocks["food"]), 700, "la mitad más de reservas por era")


func test_era_final_no_deja_avanzar() -> void:
	var s: GameSession = _match({"start_age": 2, "end_age": 2})
	assert_eq(Progress.next_age(s.state, s.data, "player"), 0)
	assert_eq(s.can_advance_age()["reason"], "max_age")
	assert_eq(TechPanel.ages(s.data, "gather"), [1, 2] as Array[int], "ni se enseñan las mejoras de después")
	for group in TechPanel.groups(s.data):
		for line in TechPanel.lines(s.state, s.data, "player", group):
			assert_true(int((line.keys() as Array).max()) <= 2)
	assert_eq(s.data.use_options({"start_age": 5, "end_age": 3}), {"start_age": 5, "end_age": 5}, "la final nunca va antes que la inicial")


func test_se_guardan_con_la_partida_y_no_pasan_a_la_siguiente() -> void:
	var options: Dictionary = {"resources": "low", "pace": "fast", "start_age": 2, "end_age": 4}
	var s: GameSession = _match(options)
	assert_eq(s.state.options, options)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.state.to_dict()))
	var other := GameSession.new()
	other.load_game(GameState.from_dict(saved))
	assert_eq(other.state.options, options)
	assert_eq(other.data.last_age(), 4)
	assert_eq(other.data.build_effort("barracks"), s.data.build_effort("barracks"))
	assert_eq(other.checksum(), s.checksum())
	s.new_match(7, [{}, {"ai": "easy"}], "arena", 56)
	assert_eq(s.data.last_age(), 6)
	assert_eq(int(s.state.stocks["food"]), 350)
	s.data.use_options(options)
	s.new_game(7)
	assert_eq(int(s.state.stocks["food"]), 350)


func test_la_ia_cuenta_sus_planes_desde_la_era_inicial() -> void:
	var s: GameSession = _match({"start_age": 3, "end_age": 4, "pace": "very_fast"}, [{"ai": "easy"}, {"ai": "normal"}])
	var ai := RivalAI.new()
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai.who = "rival"
	assert_eq(ai._last_age(), 4, "la era final")
	assert_eq(ai._age_turn(4), 15, "de los 30 turnos entre una y otra, la mitad")
	assert_eq(ai._techs_left(), s.data.ai_param("max_techs"), "las que ya venían hechas no cuentan")
	ai.who = "player"
	assert_eq(ai._last_age(), 4, "la fácil también avanza una")


func test_en_red_llegan_en_la_mesa() -> void:
	var red := PartidaRed.new(RedConfig.new())
	red.crear("Ana", 5, [{"ai": ""}, {"ai": ""}], "arena", 56, {"pace": "fast"})
	assert_eq(red._primero["mesa"]["opciones"], {"pace": "fast"})
	red.free()
	var data := GameData.new()
	data.load_all()
	assert_eq(data.options_text(JSON.parse_string('{"pace": "fast", "resources": "normal", "start_age": 1, "end_age": 3}')),
		"Ritmo: Rápido · Era final: Edad del Hierro")


func test_panel_de_opciones() -> void:
	NewGamePanel._last = {}
	var panel := NewGamePanel.new()
	assert_eq(panel.options, {"resources": "normal", "pace": "normal", "start_age": 1, "end_age": 6, "turns": "together"})
	panel._select_option("end_age", 3)
	panel._select_option("start_age", 4)
	assert_eq(int(panel.options["end_age"]), 4, "la final acompaña a la inicial")
	assert_eq((panel._option_selects["end_age"] as OptionButton).selected, 3)
	panel._select_option("pace", "fast")
	var got: Array = []
	panel.start_requested.connect(func(_s: int, _p: Array, _t: String, _m: int, options: Dictionary) -> void: got.append(options))
	panel._start()
	assert_eq(got, [{"resources": "normal", "pace": "fast", "start_age": 4, "end_age": 4, "turns": "together"}])
	panel.free()
	var again := NewGamePanel.new()
	assert_eq(again.options["pace"], "fast", "recuerda las últimas")
	again.free()
	NewGamePanel._last = {}
