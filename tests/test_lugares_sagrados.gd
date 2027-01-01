extends "res://tests/base_test.gd"
## Lugares sagrados (`HolySites`): dónde salen, quién cobra y que la máquina los ocupa, en los dos modos.

const P := "player"
const R := "rival"


func _session(seed_value: int = 7, rts: bool = false, levels: Array = ["", ""], size: int = 72) -> GameSession:
	var s: GameSession = RtsSession.new() if rts else GameSession.new()
	s.new_match(seed_value, levels.map(func(l: String) -> Dictionary: return {"ai": l}), "continental", size)
	return s


func _put(s: GameSession, kind: String, who: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.state.new_id(), kind, at, s.data)
	u.owner = who
	s.state.units[u.id] = u
	return u


func _gold(s: GameSession, who: String) -> int:
	return int(s.state.stocks_of(who)["gold"])


func test_salen_lejos_de_las_bases_y_uno_cerca_del_centro() -> void:
	for type: String in ["azar", "continental", "lagos", "montanas"]:
		for size: int in [56, 72, 96]:
			var data := GameData.new()
			data.load_all()
			var s: GameState = MapGenerator.generate(5, data, type, size)
			assert_eq(s.holy_sites.size(), 3, "%s %d: salen todos" % [type, size])
			for site in s.holy_sites:
				assert_true(MapGenerator._far_from(site, data.start_positions(), data.start_radius()), "fuera de las bases")
				for c in HolySites.cells(site):
					assert_true(s.map.is_walkable(c), "se pisa")
					assert_true(not s.map.is_buildable_ground(c), "no se construye")
			var copy: GameState = GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), data)
			assert_eq(copy.holy_sites, s.holy_sites, "se guardan")
			assert_eq(copy.map.reserved, s.map.reserved, "y sus casillas también")
			assert_eq(MapGenerator.generate(5, data, type, size).holy_sites, s.holy_sites, "misma semilla, mismos sitios")


func test_mas_jugadores_mas_sitios() -> void:
	var data := GameData.new()
	data.load_all()
	assert_eq(MapGenerator.generate(3, data, "continental", 72, 4).holy_sites.size(), 6)


func test_cobra_quien_tiene_una_tropa_encima() -> void:
	var s := _session()
	var site: Vector2i = s.state.holy_sites[0]
	var gold: int = int(HolySites.rules(s.data)["gold"])
	var before: int = _gold(s, P)
	_put(s, "scout", P, site)
	_put(s, "villager", P, site + Vector2i(1, 0))
	HolySites.collect(s.state, s.data)
	assert_eq(_gold(s, P), before, "un explorador y unos aldeanos no lo ocupan")
	var mine: Unit = _put(s, "spearman", P, site + Vector2i(1, 1))
	HolySites.collect(s.state, s.data)
	assert_eq(_gold(s, P), before + gold, "")
	assert_eq(HolySites.income(s.state, s.data, P), gold, "")
	assert_eq(s.forecast_stock_delta(P)["gold"], gold, "la previsión lo cuenta")
	s.end_turn()
	assert_eq(_gold(s, P), before + gold * 2, "al acabar el turno")
	var foe: Unit = _put(s, "archer", R, site + Vector2i(-1, -1))
	assert_eq(HolySites.collect(s.state, s.data).size(), 0, "disputado, no cobra nadie")
	mine.dead = true
	HolySites.collect(s.state, s.data)
	assert_eq(_gold(s, P), before + gold * 2, "")
	foe.pos = site + Vector2i(2, 0)
	assert_eq(HolySites.collect(s.state, s.data).size(), 0, "fuera del círculo no cuenta")


func test_los_aliados_se_lo_reparten() -> void:
	var s := _session()
	s.state.teams = {P: 1, R: 1}
	var site: Vector2i = s.state.holy_sites[0]
	_put(s, "spearman", P, site)
	_put(s, "spearman", R, site + Vector2i(1, 0))
	assert_eq(HolySites.income(s.state, s.data, P) + HolySites.income(s.state, s.data, R), int(HolySites.rules(s.data)["gold"]), "no se pierde nada")
	assert_eq(HolySites.income(s.state, s.data, R), int(HolySites.rules(s.data)["gold"]) / 2, "")


func test_en_tiempo_real_da_lo_mismo_poco_a_poco() -> void:
	var s: RtsSession = _session(11, true)
	_put(s, "spearman", P, s.state.holy_sites[0])
	var before: int = _gold(s, P)
	var gold: int = int(HolySites.rules(s.data)["gold"])
	for _i in s.state.rts.rule("work_ticks"):
		s.step()
	assert_eq(_gold(s, P), before + gold * s.state.rts.rule("work_ticks") / s.state.rts.turn_ticks(), "a los 2 segundos, su parte")
	while s.state.rts.tick < s.state.rts.turn_ticks():
		s.step()
	assert_eq(_gold(s, P), before + gold, "en un turno, lo mismo que por turnos")


## La máquina, con sitios a la vista y tropas de sobra, ocupa los suyos en cualquier dificultad y modo.
func test_la_maquina_los_ocupa() -> void:
	for rts: bool in [false, true]:
		for level: String in ["easy", "normal", "hard", "devil"]:
			var s := _session(7, rts, ["", level])
			reveal_all(s.state)
			var tc: Building = s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == R)[0]
			for i in 5:
				_put(s, "spearman", R, Pathfinder.nearest_free(s.state.map, tc.origin + Vector2i(-3 + i, 7)))
			var held: bool = false
			for _turn in 14:
				s.end_turn()
				held = held or HolySites.income(s.state, s.data, R) > 0
			assert_true(held, "%s, %s" % [level, "tiempo real" if rts else "por turnos"])


## Y se va si se lo disputa alguien con quien no puede.
func test_la_maquina_no_se_deja_matar_alli() -> void:
	var s := _session(7, false, ["", "normal"])
	reveal_all(s.state)
	s.state.holy_sites = [s.state.holy_sites[0]] as Array[Vector2i]
	var site: Vector2i = s.state.holy_sites[0]
	var ai := RivalAI.new()
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = null
	ai.who = R
	ai._tc = ai._find_tc()
	var men: Array[Unit] = []
	for i in 3:
		men.append(_put(s, "spearman", R, site + Vector2i(i - 1, 0)))
	var nobody := func(_m: Array[Unit], _f: Array[Unit], _s: Vector2i) -> void: pass
	s.data.ai["holy_distance"] = 200
	assert_eq(RivalAISagrados.run(ai, men, [] as Array[Unit], nobody).size(), 1, "una escuadra de las tres")
	for c in HolySites.cells(site + Vector2i(4, 0)):
		_put(s, "swordsman", P, c)
	RivalAISagrados.run(ai, men, [] as Array[Unit], nobody)
	assert_true(ai._mem()["holy_away"].has("0"), "no puede con ellos")


## Su dibujo es el suyo y está en el catálogo (un recurso sin dibujo propio sale como mina de piedra).
func test_tiene_su_dibujo() -> void:
	var key: String = ArtVariation.resource_art_key("", 1, Vector2i.ZERO, "meadow", "holy_site")
	assert_eq(key, "resource/holy_site", "clave")
	assert_true(ArtCatalog.load_default().has_entry(key), "en el catálogo")
