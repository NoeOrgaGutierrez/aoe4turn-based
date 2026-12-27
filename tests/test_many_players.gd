extends "res://tests/base_test.gd"
## Partidas de 1 a 8 jugadores: mapa, bandos, IA de cada uno, eliminación y guardado.


func _match(n: int, ai_from: int = 1, size: int = 56) -> GameSession:
	var s := GameSession.new()
	var list: Array = []
	for i in n:
		list.append({"ai": "normal" if i >= ai_from else ""})
	s.new_match(11, list, "", size)
	return s


func _tc(s: GameSession, who: String) -> Building:
	for b: Building in s.state.buildings.values():
		if b.kind == "town_center" and b.owner == who:
			return b
	return null


func test_everyone_starts_with_the_same() -> void:
	for n in [1, 3, 5, 8]:
		var s := _match(n)
		assert_eq(s.state.players.size(), n)
		var reach: PackedByteArray = MapConnectivity.field(s.state.map.walkable_grid(), s.state.map.width, s.state.map.height,
			s.state.units.values()[0].pos)
		for who in s.state.players:
			var tc: Building = _tc(s, who)
			assert_true(tc != null, "%d jugadores: base de %s" % [n, who])
			assert_eq(s.state.stocks_of(who), s.state.stocks, "mismas reservas")
			assert_eq(s.state.units.values().filter(func(u: Unit) -> bool: return u.owner == who).size(), s.data.initial_units().size())
			assert_true(s.state.vision_of(who).is_visible(tc.origin), "ve su base")
			for type in ["food", "wood", "gold", "stone"]:
				assert_true(s.state.resources.values().any(func(r: ResourceNode) -> bool:
					return r.type == type and MapGenerator._dist_to_building(tc, r.pos) <= MapGenerator.NEAR_MAX), "%s junto a %s" % [type, who])
			for u: Unit in s.state.units.values():
				assert_true(reach[u.pos.y * s.state.map.width + u.pos.x] == 1, "se llega a todos andando")


func test_colors_and_names() -> void:
	var s := GameSession.new()
	s.new_match(3, [{"civ": "francia", "color": "#8a43b8"}, {"civ": "francia", "ai": "hard"}, {"civ": "rus", "ai": "easy", "name": "Iván"}], "", 56)
	assert_eq(s.state.color_of("player", s.data).to_html(false), "8a43b8")
	assert_true(s.state.name_of("player", s.data) != s.state.name_of("rival", s.data), "dos con la misma civilización se distinguen")
	assert_eq(s.state.name_of("p3", s.data), "Iván")
	assert_eq(s.state.ai, {"rival": "hard", "p3": "easy"})


## Cada máquina juega lo suyo, y guardar y cargar no cambia nada.
func test_every_ai_plays_and_save_keeps_it() -> void:
	var s := _match(4)
	for i in 3:
		s.end_turn()
	for who in ["rival", "p3", "p4"]:
		assert_true(s.state.stats[who]["produced"] > 0 or s.state.stocks_of(who) != s.data.initial_stocks(), "%s juega" % who)
	var saved: Variant = JSON.parse_string(JSON.stringify(s.state.to_dict()))
	var other := GameSession.new()
	assert_true(other.load_game(GameState.from_dict(saved)))
	assert_eq(other.state.players, s.state.players)
	assert_eq(other.data.start_positions(), s.data.start_positions(), "las zonas de inicio también")
	s.end_turn()
	other.end_turn()
	assert_eq(other.checksum(), s.checksum(), "sigue idéntica")


func _wipe(s: GameSession, who: String) -> void:
	_tc(s, who).hp = 0
	for u: Unit in s.state.units.values():
		if u.owner == who and u.kind == "villager":
			u.dead = true


func test_last_one_standing_wins() -> void:
	var s := _match(3)
	s.rival_ai_enabled = false
	_wipe(s, "p3")
	s.end_turn()
	assert_eq(s.state.winner, "", "quedan dos")
	assert_eq(s.state.eliminated, ["p3"] as Array[String])
	assert_true(s.state.units.values().all(func(u: Unit) -> bool: return u.owner != "p3" or u.dead), "sus tropas desaparecen")
	_wipe(s, "rival")
	s.end_turn()
	assert_eq(s.state.winner, "player")


func test_the_match_ends_without_people() -> void:
	var s := _match(3)
	s.concede("player")
	assert_true(["rival", "p3"].has(s.state.winner), "gana una de las máquinas")
	var two := _match(3, 2)
	two.concede("player")
	assert_eq(two.state.winner, "", "queda otra persona")


func test_alone_never_ends() -> void:
	var s := _match(1)
	for i in 3:
		s.end_turn()
	assert_eq(s.state.winner, "")
