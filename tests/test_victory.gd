extends "res://tests/base_test.gd"
## Victoria, derrota y resumen de la partida (#223).


func _game(seed_value: int = 7) -> GameSession:
	var s := GameSession.new()
	s.new_game(seed_value)
	s.rival_ai_enabled = false
	return s


func _tc(s: GameSession, owner: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.kind == "town_center" and b.owner == owner:
			return b
	return null


func _kill_villagers(s: GameSession, owner: String) -> void:
	for id in s.state.units.keys():
		var u: Unit = s.state.units[id]
		if u.owner == owner and u.kind == "villager":
			s.state.units.erase(id)


func _ruin(s: GameSession, owner: String) -> void:
	_tc(s, owner).hp = 0


func test_partida_nueva_sin_ganador() -> void:
	var s := _game()
	s.end_turn()
	assert_eq(s.state.winner, "", "sin ganador")
	assert_true(not s.is_over(), "en juego")


func test_sin_tc_ni_aldeanos_pierde() -> void:
	var s := _game()
	_ruin(s, "rival")
	_kill_villagers(s, "rival")
	s.end_turn()
	assert_eq(s.state.winner, "player", "gana el jugador")
	var s2 := _game()
	_ruin(s2, "player")
	_kill_villagers(s2, "player")
	s2.end_turn()
	assert_eq(s2.state.winner, "rival", "gana el rival")


func test_con_tc_o_aldeano_no_pierde() -> void:
	var s := _game()
	_kill_villagers(s, "rival")
	s.end_turn()
	assert_eq(s.state.winner, "", "con centro urbano sigue")
	var s2 := _game()
	_ruin(s2, "rival")
	s2.end_turn()
	assert_eq(s2.state.winner, "", "con aldeanos sigue")


func test_ruinas_no_cuentan_y_soldados_no_salvan() -> void:
	var s := _game()
	_ruin(s, "rival")
	_kill_villagers(s, "rival")
	var spear: Unit = Unit.create(s.state.new_id(), "scout", Vector2i(60, 60), s.data)
	spear.owner = "rival"
	s.state.units[spear.id] = spear
	assert_true(TurnResolver.is_eliminated(s.state, "rival"), "eliminado aunque quede un soldado")
	s.end_turn()
	assert_eq(s.state.winner, "player", "gana el jugador")


func test_empate_si_caen_los_dos() -> void:
	var s := _game()
	for who in ["player", "rival"]:
		_ruin(s, who)
		_kill_villagers(s, who)
	s.end_turn()
	assert_eq(s.state.winner, "draw", "empate")
	assert_eq(EndScreen.title_for("draw"), "Empate", "título")


func test_tras_ganador_resolve_no_cambia_nada() -> void:
	var s := _game()
	_ruin(s, "rival")
	_kill_villagers(s, "rival")
	s.end_turn()
	var before: Dictionary = s.state.to_dict()
	var ev: Array[Dictionary] = TurnResolver.resolve(s.state, s.data)
	assert_eq(ev.size(), 0, "sin eventos")
	assert_eq(s.state.to_dict(), before, "estado igual")
	s.end_turn()
	assert_eq(s.state.to_dict(), before, "end_turn ignorado")


func test_evento_game_over_y_senal() -> void:
	var s := _game()
	var got: Array[String] = []
	s.game_over.connect(func(w: String) -> void: got.append(w))
	_ruin(s, "rival")
	_kill_villagers(s, "rival")
	s.hold_resolution = true
	s.end_turn()
	assert_eq(got.size(), 0, "aún no: faltan las animaciones")
	s.finish_resolution()
	assert_eq(got, ["player"] as Array[String], "señal al acabar la resolución")
	assert_true(s.is_resolving, "congelada: sin órdenes")


func test_rendirse() -> void:
	var s := _game()
	var got: Array[String] = []
	s.game_over.connect(func(w: String) -> void: got.append(w))
	s.surrender()
	assert_eq(s.state.winner, "rival", "gana el rival")
	assert_eq(got, ["rival"] as Array[String], "señal")
	s.surrender()
	assert_eq(got.size(), 1, "una sola vez")


func test_estadisticas_recogido_producido() -> void:
	var s := _game()
	var tc: Building = _tc(s, "player")
	assert_eq(s.state.stats["player"]["produced"], 0, "empiezan en 0")
	assert_true(s.queue_unit(tc.id, "villager"), "encola")
	for i in 40:
		s.end_turn()
		if s.state.stats["player"]["produced"] > 0:
			break
	assert_eq(s.state.stats["player"]["produced"], 4, "un grupo: cuatro aldeanos")
	assert_eq(s.state.stats["rival"]["produced"], 0, "el rival no produce")


func test_estadisticas_recolecta() -> void:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var tc := Building.new()
	tc.id = s.state.new_id()
	tc.origin = Vector2i(2, 2)
	s.state.buildings[tc.id] = tc
	var r := ResourceNode.new()
	r.id = s.state.new_id()
	r.type = "wood"
	r.pos = Vector2i(20, 20)
	r.remaining = 500
	s.state.resources[r.id] = r
	var uid: int = s.state.new_id()
	s.state.units[uid] = Unit.create(uid, "villager", Vector2i(19, 20), s.data)
	s.state.rebuild_occupancy()
	s.order_gather([uid] as Array[int], r.id)
	s.end_turn()
	var wood: int = int(s.state.stats["player"]["gathered"]["wood"])
	assert_true(wood > 0, "recogió madera")
	assert_eq(wood, 500 - r.remaining, "cuadra con lo que sale del recurso")
	assert_eq(int(s.state.stats["rival"]["gathered"]["wood"]), 0, "el rival nada")


func test_estadisticas_perdidas_y_matadas() -> void:
	var s := _game()
	var a: Unit = Unit.create(s.state.new_id(), "scout", Vector2i(60, 60), s.data)
	a.owner = "rival"
	a.hp = 0
	s.state.units[a.id] = a
	var ev: Array[Dictionary] = [{"type": "killed", "victim_id": a.id, "pos": a.pos}]
	TurnResolver._count_stats(s.state, ev)
	assert_eq(s.state.stats["rival"]["lost"], 1, "pérdida del rival")
	assert_eq(s.state.stats["player"]["killed"], 1, "muerte del jugador")


func test_guardar_y_cargar_conserva_resultado_y_estadisticas() -> void:
	var s := _game()
	s.state.stats["player"]["gathered"]["wood"] = 55
	s.state.stats["rival"]["lost"] = 3
	s.surrender()
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.state.to_dict()))
	var loaded: GameState = GameState.from_dict(d, s.data)
	assert_eq(loaded.winner, "rival", "ganador")
	assert_eq(loaded.stats, s.state.stats, "estadísticas")


func test_misma_semilla_mismo_resultado() -> void:
	var out: Array = []
	for i in 2:
		var s := _game(11)
		_ruin(s, "rival")
		_kill_villagers(s, "rival")
		s.end_turn()
		out.append([s.state.winner, s.state.stats])
	assert_eq(out[0], out[1], "determinista")


func test_pantalla_final_construye_tabla() -> void:
	var s := _game()
	s.state.stats["player"]["gathered"]["gold"] = 40
	s.state.stats["rival"]["killed"] = 2
	s.surrender()
	var rows: Array = EndScreen.summary_rows(s.state)
	assert_eq(rows.size(), 8, "8 filas")
	assert_eq(rows[3], ["Oro recogido", 40, 0], "oro")
	assert_eq(rows[7], ["Unidades matadas", 0, 2], "matadas")
	assert_eq(EndScreen.title_for("rival"), "Derrota", "título")
	assert_eq(EndScreen.title_for("player"), "¡Victoria!", "título")


func test_al_acabar_se_destapa_todo_el_mapa() -> void:
	var s := _game()
	var v := IsoMapView.new()
	v._ready()
	v.session = s
	v._sync_shown_resources()
	var foe: Unit = s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == "rival")[0]
	s.reveal_map()
	assert_true(s.screen_vision() == s.state.vision, "en juego no se destapa")
	assert_true(not v.unit_shown(foe), "ni se ve al rival")
	var fog: String = str(s.state.vision.to_dict())
	s.surrender()
	s.reveal_map()
	v._sync_shown_resources()
	assert_true(s.screen_vision() == null, "acabada, sin niebla")
	assert_true(v.unit_shown(foe), "se ven las tropas del rival")
	assert_eq(v.known_buildings().size(), s.state.buildings.size(), "y todos los edificios")
	assert_eq(v._shown_resources.size(), s.state.resources.size(), "y todos los recursos")
	assert_eq(str(s.state.vision.to_dict()), fog, "la niebla guardada no cambia")
	s.new_game(8)
	assert_true(s.screen_vision() == s.state.vision, "otra partida empieza con niebla")
	v.free()
