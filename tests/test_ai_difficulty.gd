extends "res://tests/base_test.gd"
## Dificultad del rival (#222, parte 5): parámetros por nivel en `data/ai.json`, recolección de difícil, retraso y guardado.


func _game(level: String = "") -> GameSession:
	var s := GameSession.new()
	s.new_game(7, level)
	return s


func _rival_villagers(s: GameSession) -> int:
	var n: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and u.kind == "villager":
			n += 1
	return n


func test_los_tres_niveles_salen_de_los_datos() -> void:
	var d := GameData.new()
	assert_true(d.load_all(), "datos válidos: %s" % str(d.errors))
	assert_eq(d.ai_difficulties(), ["easy", "normal", "hard", "devil"] as Array[String], "cuatro niveles")
	assert_eq(d.ai_default_difficulty(), "normal", "normal por defecto")
	assert_eq(d.ai_param("villager_target", "easy"), 20)
	assert_eq(d.ai_param("villager_target", "normal"), 36)
	assert_eq(d.ai_param("villager_target", "hard"), 48)
	assert_eq(d.ai_param("first_attack_turn", "normal"), 30)
	assert_true(d.ai_param("first_attack_turn", "easy") > d.ai_param("first_attack_turn", "hard"), "difícil ataca antes")
	assert_eq(d.ai_param("house_margin", "hard"), d.ai_param("house_margin", "easy"), "lo común no cambia")


func test_solo_dificil_recolecta_mas() -> void:
	var d := GameData.new()
	d.load_all()
	assert_eq(d.ai_gather(10, "easy"), 10)
	assert_eq(d.ai_gather(10, "normal"), 10)
	assert_eq(d.ai_gather(5, "hard"), 6, "20 % más, también en lo que se recoge de 5 en 5")
	assert_eq(d.ai_gather(2, "hard"), 2, "mínimo la tasa base")


func test_new_game_elige_dificultad() -> void:
	assert_eq(_game().state.ai_difficulty, "normal", "por defecto normal")
	assert_eq(_game("hard").state.ai_difficulty, "hard")
	assert_eq(_game("easy").state.ai_difficulty, "easy")
	assert_eq(_game("imposible").state.ai_difficulty, "normal", "nivel desconocido: normal")


func test_la_dificultad_se_guarda() -> void:
	var s := _game("hard")
	var loaded: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())), s.data)
	assert_eq(loaded.ai_difficulty, "hard", "se restaura")


func test_el_aldeano_del_rival_recoge_mas_en_dificil_y_el_del_jugador_no() -> void:
	var totals: Dictionary = {}
	for level in ["normal", "hard"]:
		var s := _game(level)
		s.rival_ai_enabled = false
		s.state.civs["rival"] = s.state.civ_of("player") # sin las ventajas de otra civilización
		var res: ResourceNode = null
		for r: ResourceNode in s.state.resources.values():
			if r.type == "wood" and (res == null or r.id < res.id):
				res = r
		for owner in ["player", "rival"]:
			var u: Unit = Unit.create(s.state.new_id(), "villager", res.pos + Vector2i(1, 0), s.data)
			u.owner = owner
			u.order = Order.new()
			u.order.type = Order.TYPE_GATHER
			u.order.target_resource_id = res.id
			u.order.resource_type = "wood"
			s.state.units[u.id] = u
			var before: int = res.remaining
			TurnResolver._gather_unit(s.state, s.data, u, {})
			totals["%s_%s" % [level, owner]] = u.carry_amount
			res.remaining = before
			u.carry_amount = 0
	assert_eq(totals["normal_player"], totals["hard_player"], "el jugador no cambia")
	assert_eq(totals["normal_rival"], totals["normal_player"], "en normal, igual que el jugador")
	assert_true(totals["hard_rival"] >= totals["normal_rival"], "difícil no recoge menos")


func test_dificil_entrena_mas_aldeanos_que_facil() -> void:
	var easy := _game("easy")
	var hard := _game("hard")
	for i in 70:
		easy.end_turn()
		hard.end_turn()
	var easy_target: int = easy.data.ai_param("villager_target", "easy") \
		+ easy.data.ai_param("villager_per_age", "easy") * (easy.state.age_of("rival") - 1)
	assert_true(_rival_villagers(easy) <= easy_target,
		"fácil respeta su tope por edad (%d), tiene %d" % [easy_target, _rival_villagers(easy)])
	assert_true(_rival_villagers(hard) > _rival_villagers(easy), "difícil crece más: %d vs %d" % [_rival_villagers(hard), _rival_villagers(easy)])


func test_el_retraso_al_reaccionar_aplaza_la_defensa() -> void:
	var result: Dictionary = {}
	for level in ["normal", "easy"]:
		var s := _game(level)
		s.rival_ai_enabled = false
		var tc: Building = null
		for b: Building in s.state.buildings.values():
			if b.owner == "rival" and b.kind == "town_center":
				tc = b
		var sp := Unit.create(s.state.new_id(), "spearman", tc.origin + Vector2i(-2, -3), s.data)
		sp.owner = "rival"
		s.state.units[sp.id] = sp
		var foe := Unit.create(s.state.new_id(), "spearman", tc.origin + Vector2i(-2, -6), s.data)
		foe.owner = "player"
		s.state.units[foe.id] = foe
		s.state.update_visions(s.data)
		var turns: int = 0
		while turns < 6 and (sp.order == null or not sp.order.is_active()):
			RivalAI.play(s)
			if sp.order != null and sp.order.is_active():
				break
			s.state.turn += 1
			turns += 1
		result[level] = turns
	assert_eq(result["normal"], 0, "normal reacciona al instante")
	assert_eq(result["easy"], 2, "fácil tarda 2 turnos")
