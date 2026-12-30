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


func test_el_rival_crece_en_45_turnos() -> void:
	var s := _game()
	_play(s, 45)
	assert_true(_villagers(s, "rival") >= 10, "más aldeanos: %d" % _villagers(s, "rival"))
	assert_true(_count(s, "rival", "house") >= 1, "ha construido casas")
	assert_true(s.population("rival")["max"] > 10, "su población máxima ha subido")
	assert_true(_count(s, "rival", "lumber_camp") + _count(s, "rival", "mill") + _count(s, "rival", "farm") >= 1,
		"ha construido depósito o granjas")
	assert_eq(_count(s, "player", "house", false), 0, "no toca lo del jugador")
	assert_eq(_villagers(s, "player"), 6, "ni sus unidades")


func test_construye_granjas_y_las_cultiva() -> void:
	var s := _game()
	_play(s, 80)
	assert_true(_count(s, "rival", "farm") >= 1, "granjas terminadas")
	var farmers: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and u.order != null and u.order.is_active() and u.order.type == Order.TYPE_FARM:
			farmers += 1
	assert_true(farmers >= 1, "hay quien las cultiva")


func test_no_supera_el_objetivo_de_aldeanos() -> void:
	var s := _game()
	_play(s, 70)
	var target: int = s.data.ai_param("villager_target") + s.data.ai_param("villager_per_age") * (s.age_of("rival") - 1)
	assert_true(_villagers(s, "rival") <= target, "tope de aldeanos")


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
	s.state.treasures.clear() # que no la encuentre explorando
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
	assert_eq(_villagers(s, "rival"), 6, "sin IA no produce")


func test_el_hud_no_cuenta_los_aldeanos_del_rival() -> void:
	var s := _game()
	_play(s, 3)
	var sum: int = 0
	var counts: Dictionary = Hud.gatherer_counts(s.state)
	for t in counts:
		sum += int(counts[t])
	assert_eq(sum, 0, "el jugador no ha dado órdenes: nadie recolecta")


# --- Parte 3: IA militar ---

## Los que pelean: el general y los carros de suministros van detrás de ellos (`test_general.gd`).
func _soldiers(s: GameSession, owner: String) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in s.state.units.values():
		if u.owner == owner and not u.dead and u.attack > 0 and s.data.is_military(u.kind) and not RivalAICivs.is_leader(s.data, u.kind):
			out.append(u)
	return out


func test_construye_cuartel_y_entrena_lanceros() -> void:
	var s := _game()
	_play(s, 80)
	assert_true(_count(s, "rival", "barracks") >= 1, "ha construido un cuartel")
	assert_true(_count(s, "rival", "barracks") <= s.data.ai_param("max_barracks"), "no pasa de max_barracks")
	assert_true(_soldiers(s, "rival").size() >= 1, "tiene tropas: %d" % _soldiers(s, "rival").size())
	assert_eq(_count(s, "player", "barracks", false), 0, "no toca lo del jugador")


func test_el_cuartel_espera_a_la_poblacion() -> void:
	var s := _game()
	_play(s, 2)
	assert_eq(_count(s, "rival", "barracks", false), 0, "con población baja no hay cuartel")


func test_los_lanceros_se_reunen_hacia_el_jugador() -> void:
	var s := _game()
	_play(s, 80)
	var b: Building = null
	for x: Building in s.state.buildings.values():
		if x.owner == "rival" and x.kind == "barracks" and x.complete and (b == null or x.id < b.id):
			b = x # el primero: otro puede haberse terminado este mismo turno
	assert_true(b != null and not b.rally.is_empty(), "el cuartel tiene punto de reunión")
	var rally := Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1]))
	var tc: Building = null
	for x: Building in s.state.buildings.values():
		if x.owner == "rival" and x.kind == "town_center" and (tc == null or x.id < tc.id):
			tc = x # el primero: puede haber fundado otro más cerca del jugador
	var starts: Array[Vector2i] = s.data.start_positions()
	assert_true(rally.distance_to(Vector2(starts[0])) < tc.origin.distance_to(Vector2(starts[0])),
		"la reunión está más cerca de la zona del jugador que el centro urbano")


func test_defiende_su_base_de_un_enemigo_visible() -> void:
	var s := _game()
	_play(s, 80)
	var soldiers := _soldiers(s, "rival")
	assert_true(soldiers.size() >= 1, "hay soldados")
	var tc: Building = null
	for x: Building in s.state.buildings.values():
		if x.owner == "rival" and x.kind == "town_center":
			tc = x
	# Un garrotero pegado al centro urbano: lo ve el rival y está dentro de defend_radius.
	var inv := Unit.create(s.state.new_id(), "clubman", tc.origin + Vector2i(-2, -2), s.data)
	inv.owner = Unit.OWNER_PLAYER
	s.state.units[inv.id] = inv
	s.state.update_visions(s.data)
	for u in soldiers:
		u.order = null
	s.state.ai_memory.clear() # sin oleada fuera: todos están en casa
	s.rival_ai_enabled = true
	RivalAI.play(s)
	var attacking: int = 0
	for u in soldiers:
		if u.order != null and u.order.type == Order.TYPE_ATTACK and u.order.target_unit_id == inv.id:
			attacking += 1
	assert_eq(attacking, soldiers.size(), "todos los soldados libres atacan al intruso")
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and s.data.is_military(u.kind) and not soldiers.has(u):
			assert_true(u.order == null or u.order.type != Order.TYPE_ATTACK, "%s no ataca" % u.kind)


func test_no_ataca_lo_que_no_ve() -> void:
	var s := _game()
	_play(s, 80)
	var soldiers := _soldiers(s, "rival")
	# Fuera de su visión: la esquina de la zona del jugador.
	var inv := Unit.create(s.state.new_id(), "clubman", Vector2i(2, 2), s.data)
	inv.owner = Unit.OWNER_PLAYER
	s.state.units[inv.id] = inv
	for u in soldiers:
		u.order = null
	RivalAI.play(s)
	for u in soldiers:
		assert_true(u.order == null or u.order.type != Order.TYPE_ATTACK or u.order.target_unit_id != inv.id,
			"no persigue lo que no ve")
