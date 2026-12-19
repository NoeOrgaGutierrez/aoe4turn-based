extends "res://tests/base_test.gd"
## Ver la partida como el segundo jugador (#230, parte 4): la pantalla se calcula desde `GameSession.me`.


func _as_rival() -> GameSession:
	var s := GameSession.new()
	s.me = Unit.OWNER_RIVAL
	s.rival_ai_enabled = false
	s.new_game(31, "normal")
	return s


func _ids(s: GameSession, owner: String, kind: String = "") -> Array[int]:
	var out: Array[int] = []
	for u: Unit in s.state.units.values():
		if u.owner == owner and (kind == "" or u.kind == kind):
			out.append(u.id)
	out.sort()
	return out


func _tc(s: GameSession, owner: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.kind == "town_center" and b.owner == owner:
			return b
	return null


func test_contra_la_ia_la_pantalla_es_del_jugador() -> void:
	var s := GameSession.new()
	s.new_game(31, "normal")
	assert_eq(s.me, Unit.OWNER_PLAYER)
	assert_eq(s.opponent_of(s.me), Unit.OWNER_RIVAL)


func test_las_ordenes_de_la_pantalla_son_del_jugador_local() -> void:
	var s := _as_rival()
	var mine: Array[int] = _ids(s, "rival", "scout")
	var theirs: Array[int] = _ids(s, "player", "scout")
	var tc: Building = _tc(s, "rival")
	s.order_move(mine + theirs, tc.origin + Vector2i(5, -5))
	assert_true(s.state.units[mine[0]].order != null, "mi explorador recibe la orden")
	assert_true(s.state.units[theirs[0]].order == null, "el del otro jugador, no")
	assert_true(s.queue_unit(tc.id, "villager"), "encargo en mi centro urbano")
	assert_true(not s.queue_unit(_tc(s, "player").id, "villager"), "no en el del otro")
	assert_true(s.state.rival_stocks["food"] < s.state.stocks["food"], "paga con mis reservas")
	assert_eq(int(s.population()["max"]), int(s.population("rival")["max"]), "mi población")


func test_rendirse_como_segundo_jugador_da_la_victoria_al_primero() -> void:
	var s := _as_rival()
	s.surrender()
	assert_eq(s.state.winner, Unit.OWNER_PLAYER)
	assert_eq(EndScreen.title_for(s.state.winner, s.me), "Derrota")


func test_hud_cuenta_mis_aldeanos_y_mis_recolectores() -> void:
	var s := _as_rival()
	var vills: Array[int] = _ids(s, "rival", "villager")
	assert_eq(Hud.idle_villager_count(s.state, "rival"), vills.size(), "todos inactivos al empezar")
	s.order_move(vills.slice(0, 1), _tc(s, "rival").origin + Vector2i(3, 3))
	assert_eq(Hud.idle_villager_count(s.state, "rival"), vills.size() - 1)
	assert_eq(Hud.idle_villager_count(s.state, "player"), _ids(s, "player", "villager").size(), "los del otro no cambian")
	assert_eq(Hud.next_idle_villager(s.state, -1, "rival"), vills[1], "el siguiente inactivo es mío")
	var food: int = -1
	for r: ResourceNode in s.state.resources.values():
		if r.type == "food" and s.state.rival_vision.knows_resource(r.id) and (food < 0 or r.id < food):
			food = r.id
	assert_true(food >= 0, "conozco comida junto a mi base")
	assert_true(s.order_gather(vills.slice(1, 3), food)["ok"])
	assert_eq(int(Hud.gatherer_counts(s.state, "rival")["food"]), 2)
	assert_eq(int(Hud.gatherer_counts(s.state, "player")["food"]), 0)


func test_ordenes_y_resumen_del_edificio_desde_el_jugador_local() -> void:
	var s := _as_rival()
	var mine: Building = _tc(s, "rival")
	var theirs: Building = _tc(s, "player")
	assert_true(not OrderList.for_selection(s.state, s.data, [] as Array[int], mine.id, false, "rival").is_empty(), "mi centro urbano tiene órdenes")
	assert_true(OrderList.for_selection(s.state, s.data, [] as Array[int], theirs.id, false, "rival").is_empty(), "el del otro solo se mira")
	assert_eq(String(SelectionSummary.summarize(s.state, s.data, [] as Array[int], theirs.id, "rival")["detail"]), "Del rival")
	assert_true(String(SelectionSummary.summarize(s.state, s.data, [] as Array[int], mine.id, "rival")["detail"]) != "Del rival")
	# El coste se compara con mis reservas.
	s.state.rival_stocks["food"] = 0
	var train: Dictionary = {}
	for e: Dictionary in OrderList.for_selection(s.state, s.data, [] as Array[int], mine.id, false, "rival"):
		if String(e.get("id", "")) == "train:villager":
			train = e
	assert_true(not train.is_empty(), "hay botón de entrenar aldeano")
	assert_true(String(train.get("reason", "")) != "", "sin comida propia no se puede: %s" % str(train))


func test_pantalla_final_desde_el_segundo_jugador() -> void:
	assert_eq(EndScreen.title_for("rival", "rival"), "¡Victoria!")
	assert_eq(EndScreen.title_for("player", "rival"), "Derrota")
	assert_eq(EndScreen.title_for("draw", "rival"), "Empate")
	assert_eq(EndScreen.title_for("player"), "¡Victoria!", "contra la IA, como siempre")
	var st := GameState.new()
	st.turn = 5
	st.stats["player"]["produced"] = 3
	st.stats["rival"]["produced"] = 7
	var rows: Array = EndScreen.summary_rows(st, "rival")
	for r: Array in rows:
		if r[0] == EndScreen.ROW_NAMES["produced"]:
			assert_eq([r[1], r[2]], [7, 3], "primera columna (Tú) = el segundo jugador")


func test_mi_vision_es_la_del_segundo_jugador() -> void:
	var s := _as_rival()
	var v: Vision = s.state.vision_of(s.me)
	assert_eq(v.owner, "rival")
	assert_true(v.is_visible(_tc(s, "rival").origin), "veo mi base")
	assert_true(not v.is_visible(_tc(s, "player").origin), "no veo la del otro")
