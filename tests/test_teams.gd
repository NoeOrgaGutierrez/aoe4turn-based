extends "res://tests/base_test.gd"
## Equipos: los del mismo número no se atacan, comparten lo que ven, se abren las puertas y ganan juntos.


## Partida con un equipo por jugador en `teams`; juegan máquinas desde el puesto `ai_from`.
func _match(teams: Array, ai_from: int = 1) -> GameSession:
	var s := GameSession.new()
	var list: Array = []
	for i in teams.size():
		list.append({"ai": "normal" if i >= ai_from else "", "team": teams[i]})
	s.new_match(11, list, "", 56)
	return s


func _tc(s: GameSession, who: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.kind == "town_center" and b.owner == who:
			return b
	return null


func _wipe(s: GameSession, who: String) -> void:
	_tc(s, who).hp = 0
	for u: Unit in s.state.units.values():
		if u.owner == who and u.kind == "villager":
			u.dead = true


## Dos soldados, uno de cada bando, en casillas vecinas de un mapa vacío.
func _duel(a: String, b: String, teams: Dictionary) -> GameSession:
	var s := GameSession.new()
	s._load_data()
	s.rival_ai_enabled = false
	s.state = GameState.new()
	s.state.set_player_count(3)
	s.state.map = GameMap.create(24, 24)
	s.state.teams = teams
	for i in 2:
		var u := Unit.new()
		u.id = s.state.new_id()
		u.kind = "spearman"
		u.owner = [a, b][i]
		u.pos = Vector2i(10 + i, 10)
		s.state.units[u.id] = u
		s.state.mods_of(u.owner, s.data).apply_to_unit(u)
		u.hp = u.max_hp
	return s


func test_sides() -> void:
	var s := _match([3, 5, 3, 7])
	var st: GameState = s.state
	assert_true(st.allied("player", "p3") and st.allied("p3", "player") and st.allied("rival", "rival"))
	assert_true(not st.allied("player", "rival") and not st.allied("p4", "rival"))
	assert_true(not st.allied("player", Unit.OWNER_NEUTRAL))
	assert_eq(st.active_sides(), ["player", "rival", "p4"] as Array[String])


func test_without_repeated_numbers_everyone_is_alone() -> void:
	assert_true(_match([1, 2, 3]).state.teams.is_empty())
	assert_true(_match([0, 0, 0]).state.teams.is_empty())
	assert_true(_match([2, 2]).state.teams.is_empty(), "todos juntos no es una partida")


func test_allies_do_not_fight() -> void:
	for allied in [true, false]:
		var s := _duel("player", "rival", {"player": 1, "rival": 1, "p3": 2} if allied else {})
		var ids: Array = s.state.units.keys()
		var ok: Dictionary = s.order_attack([ids[0]] as Array[int], ids[1])
		assert_eq(ok["ok"], not allied)
		if allied:
			assert_eq(ok["reason"], "not_enemy")
			assert_true(CombatForecast.fight(s.state, s.data, [ids[0]] as Array[int], ids[1], -1, "player").is_empty())
		s.end_turn()
		var hurt: bool = s.state.units.values().any(func(u: Unit) -> bool: return u.hp < u.max_hp)
		assert_eq(hurt, not allied, "aliados=%s" % allied)


func test_allies_do_not_stop_each_other() -> void:
	var s := _duel("player", "rival", {"player": 1, "rival": 1, "p3": 2})
	var sources: Array = TurnResolver._zoc_sources(s.state, s.data)
	assert_true(not TurnResolver._in_zoc(sources, s.state.side_of("rival"), Vector2i(10, 10)))
	assert_true(TurnResolver._in_zoc(sources, s.state.side_of("p3"), Vector2i(10, 10)))


func test_allies_share_sight() -> void:
	var s := _match([1, 2, 1, 2])
	var mine: Vision = s.state.vision_of("player")
	assert_true(mine.is_visible(_tc(s, "p3").origin), "ve la base de su aliado")
	assert_true(mine.knows_building(_tc(s, "p3").id))
	assert_true(not mine.is_explored(_tc(s, "rival").origin) and not mine.is_explored(_tc(s, "p4").origin))
	assert_true(s.state.vision_of("p4").is_visible(_tc(s, "rival").origin))
	assert_true(TurnResolver._sees(s.state, s.data, "player", _tc(s, "p3").origin), "y sus arqueros disparan a lo que él ve")


func test_gates_open_to_allies() -> void:
	var s := _duel("player", "rival", {"player": 1, "rival": 1, "p3": 2})
	var gate := Vector2i(5, 5)
	s.state.map.blocked[gate] = true
	s.state.map.gates[gate] = "player"
	assert_true(s.state.map.is_walkable_for(gate, "rival"))
	assert_eq(s.state.map.walkable_grid_for("rival")[gate.y * 24 + gate.x], 1)
	assert_true(not s.state.map.is_walkable_for(gate, "p3"))
	assert_true(not s.state.map.is_walkable_for(gate, Unit.OWNER_NEUTRAL))


func test_the_team_wins_together() -> void:
	var s := _match([1, 2, 1, 2])
	s.rival_ai_enabled = false
	_wipe(s, "player") # cae uno de los nuestros, y la partida sigue si queda alguna persona
	s.state.ai.erase("p3")
	s.end_turn()
	assert_eq(s.state.winner, "")
	_wipe(s, "rival")
	s.end_turn()
	assert_eq(s.state.winner, "", "queda uno del otro equipo")
	_wipe(s, "p4")
	s.end_turn()
	assert_eq(s.state.winner, "p3")
	assert_eq(EndScreen.outcome_for(s.state.winner_for("player")), "win", "gana también el que había caído")
	assert_eq(EndScreen.outcome_for(s.state.winner_for("rival"), "rival"), "loss")
	assert_eq(EndBoard.player_name(s.state, s.data, "player", "player"), "Tú (1)", "el tablero dice el equipo")


func test_surrender_with_an_ally_alive_is_a_defeat() -> void:
	var s := _match([1, 1, 2, 3])
	s.concede("player")
	assert_true(["p3", "p4"].has(s.state.winner), "gana otro equipo, aunque quede en pie la máquina aliada")
	assert_eq(EndScreen.outcome_for(s.state.winner_for("player")), "loss")


func test_ai_looks_for_the_other_team() -> void:
	var s := _match([1, 1, 2, 2])
	for who in s.state.players:
		var ai := RivalAI.new()
		ai._s = s
		ai._state = s.state
		ai._data = s.data
		ai.who = who
		var at: int = s.data.start_positions().find(ai._enemy_start())
		assert_true(at >= 0 and not s.state.allied(s.state.players[at], who), "%s marcha hacia un enemigo" % who)


func test_save_keeps_teams() -> void:
	var s := _match([1, 2, 1, 2])
	for i in 2:
		s.end_turn()
	var other := GameSession.new()
	assert_true(other.load_game(GameState.from_dict(JSON.parse_string(JSON.stringify(s.state.to_dict())))))
	assert_eq(other.state.teams, s.state.teams)
	assert_true(other.state.map.sides == s.state.sides)
	s.end_turn()
	other.end_turn()
	assert_eq(other.checksum(), s.checksum(), "sigue idéntica")
