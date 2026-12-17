extends "res://tests/base_test.gd"
## IA económica del rival (#222, parte 2): recolecta, produce aldeanos y construye casas, depósitos y granjas.


func _game(seed_value: int = 7) -> GameSession:
	var s := GameSession.new()
	s.new_game(seed_value)
	return s


func _count(s: GameSession, owner: String, kind: String, only_complete: bool = true) -> int:
	var n: int = 0
	for b: Building in s.state.buildings.values():
		if b.owner == owner and b.kind == kind and (b.complete or not only_complete):
			n += 1
	return n


func _villagers(s: GameSession, owner: String) -> int:
	var n: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == owner and u.kind == "villager":
			n += 1
	return n


func _play(s: GameSession, turns: int) -> void:
	for i in turns:
		s.end_turn()


func test_el_primer_turno_produce_aldeano_y_pone_a_trabajar() -> void:
	var s := _game()
	s.end_turn()
	var tc: Building = null
	for b: Building in s.state.buildings.values():
		if b.owner == "rival" and b.kind == "town_center":
			tc = b
	assert_true(tc != null and not tc.queue.is_empty(), "el centro urbano rival tiene un aldeano en cola")
	assert_true(s.state.rival_stocks["food"] < s.state.stocks["food"] or _villagers(s, "rival") > 3,
		"el rival pagó el aldeano")
	var working: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and u.kind == "villager" and u.order != null and u.order.is_active():
			working += 1
	assert_true(working >= 1, "los aldeanos reciben tarea (construir la casa)")
	assert_true(_count(s, "rival", "house", false) >= 1, "la población está al tope: empieza una casa")


func test_el_rival_crece_en_30_turnos() -> void:
	var s := _game()
	_play(s, 30)
	assert_true(_villagers(s, "rival") >= 10, "más aldeanos: %d" % _villagers(s, "rival"))
	assert_true(_count(s, "rival", "house") >= 1, "ha construido casas")
	assert_true(s.population("rival")["max"] > 5, "su población máxima ha subido")
	assert_true(_count(s, "rival", "lumber_camp") + _count(s, "rival", "mill") + _count(s, "rival", "farm") >= 1,
		"ha construido depósito o granjas")
	assert_eq(_count(s, "player", "house", false), 0, "no toca lo del jugador")
	assert_eq(_villagers(s, "player"), 3, "ni sus unidades")


func test_construye_granjas_y_las_cultiva() -> void:
	var s := _game()
	_play(s, 45)
	assert_true(_count(s, "rival", "farm") >= 1, "granjas terminadas")
	var farmers: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and u.order != null and u.order.is_active() and u.order.type == Order.TYPE_FARM:
			farmers += 1
	assert_true(farmers >= 1, "hay quien las cultiva")


func test_no_supera_el_objetivo_de_aldeanos() -> void:
	var s := _game()
	_play(s, 70)
	assert_true(_villagers(s, "rival") <= s.data.ai_param("villager_target"), "tope de aldeanos")


func test_es_determinista() -> void:
	var a := _game(11)
	var b := _game(11)
	_play(a, 25)
	_play(b, 25)
	assert_eq(JSON.stringify(a.state.to_dict()), JSON.stringify(b.state.to_dict()), "misma semilla, mismo estado")


func test_guardar_y_cargar_no_cambia_lo_que_hace() -> void:
	var a := _game(5)
	_play(a, 12)
	var b := GameSession.new()
	b.data = a.data
	b.new_game(5)
	b.state = GameState.from_dict(JSON.parse_string(JSON.stringify(a.state.to_dict())), a.data)
	_play(a, 12)
	_play(b, 12)
	assert_eq(JSON.stringify(a.state.to_dict()), JSON.stringify(b.state.to_dict()), "igual tras cargar")


func test_las_ordenes_pasan_por_las_validaciones() -> void:
	# Sin madera no construye nada y no gasta lo que no tiene.
	var s := _game()
	s.state.rival_stocks["wood"] = 0
	s.state.rival_stocks["food"] = 0
	_play(s, 3)
	assert_eq(_count(s, "rival", "house", false), 0, "sin madera no hay casa")
	for t in s.state.rival_stocks:
		assert_true(int(s.state.rival_stocks[t]) >= 0, "reservas no negativas: %s" % t)


func test_no_hace_trampas_con_la_niebla() -> void:
	# Un recurso fuera de lo que conoce no se le manda recolectar.
	var s := _game()
	var far: ResourceNode = null
	for r: ResourceNode in s.state.resources.values():
		if not s.state.rival_vision.knows_resource(r.id) and r.type == "gold":
			far = r
			break
	assert_true(far != null, "hay oro desconocido")
	s.end_turn()
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and u.order != null and u.order.type == Order.TYPE_GATHER:
			assert_true(u.order.target_resource_id != far.id or s.state.rival_vision.knows_resource(far.id),
				"solo recolecta lo que conoce")


func test_no_actua_con_el_flag_apagado() -> void:
	var s := _game()
	s.rival_ai_enabled = false
	_play(s, 5)
	assert_eq(_villagers(s, "rival"), 3, "sin IA no produce")


func test_el_hud_no_cuenta_los_aldeanos_del_rival() -> void:
	var s := _game()
	_play(s, 3)
	assert_eq(Hud.idle_villager_count(s.state) + _own_working(s), 3, "solo los 3 aldeanos del jugador")
	var sum: int = 0
	var counts: Dictionary = Hud.gatherer_counts(s.state)
	for t in counts:
		sum += int(counts[t])
	assert_eq(sum, 0, "el jugador no ha dado órdenes: nadie recolecta")
	for id in Hud.idle_villager_ids(s.state):
		assert_eq(s.state.units[id].owner, "player", "solo se salta a aldeanos propios")


func _own_working(s: GameSession) -> int:
	var n: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == "player" and u.kind == "villager" and u.order != null and u.order.is_active():
			n += 1
	return n
