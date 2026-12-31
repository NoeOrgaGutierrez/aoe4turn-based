extends "res://tests/base_test.gd"
## Aviso de quién queda fuera de la partida: qué dice, a quién nombra y que no se repite.


func _session() -> GameSession:
	var s := GameSession.new()
	s.new_match(11, [{"civ": "inglaterra", "team": 1}, {"civ": "francia", "ai": "easy", "team": 1}, {"name": "Ana", "civ": "rus", "team": 2},
		{"civ": "mongoles", "ai": "easy", "team": 3}], "", 56)
	return s


func test_text() -> void:
	var s: GameSession = _session()
	var who: Array[String] = s.state.players
	var text := func(i: int) -> String: return FallenBanner.text(s.state, s.data, who[i], who[0])
	assert_eq(text.call(0), "Has quedado fuera de la partida")
	assert_eq(text.call(1), "Los franceses quedan fuera de la partida")
	assert_eq(text.call(2), "Ana queda fuera de la partida")
	s.state.memory_of(who[1])["resigns"] = true
	assert_eq(text.call(1), "Los franceses se rinden")


func test_each_one_is_told_once() -> void:
	var s: GameSession = _session()
	var who: Array[String] = s.state.players
	var banner := FallenBanner.new()
	s.state.eliminated.append(who[1])
	banner.start(s.state)
	assert_true(banner.take(s.state).is_empty(), "al cargar, los que ya estaban fuera no son novedad")
	s.state.eliminated.append(who[2])
	assert_eq(banner.take(s.state), [who[2]] as Array[String])
	assert_true(banner.take(s.state).is_empty(), "una sola vez")
	s.state.eliminated.append(who[3])
	banner.take(s.state)
	assert_eq(banner.latest(), [who[2], who[3]] as Array[String], "las novedades guardan los dos del turno")
	s.state.turn += 1
	banner.take(s.state)
	assert_true(banner.latest().is_empty(), "al turno siguiente se van")
	banner.free()


func test_skipped_turns_are_not_news() -> void:
	var s: GameSession = _session()
	var banner := FallenBanner.new()
	banner.start(s.state)
	s.state.turn += 5
	s.state.eliminated.append(s.state.players[3])
	assert_true(banner.take(s.state).is_empty(), "al volver a una partida en red")
	banner.free()


func test_news_rows() -> void:
	var s: GameSession = _session()
	var who: Array[String] = s.state.players
	var rows: Array[Dictionary] = FallenBanner.rows(s.state, s.data, [who[1], who[2]] as Array[String], who[0])
	assert_eq(rows[0]["text"], "{death} %s" % s.state.name_of(who[1], s.data))
	assert_true(rows[0]["bad"], "un aliado, en rojo")
	assert_true(not rows[1]["bad"], "un enemigo, no")
	assert_true(rows[0]["cells"].is_empty(), "no lleva a ningún sitio")
