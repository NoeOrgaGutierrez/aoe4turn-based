extends "res://tests/base_test.gd"
## Edad de cada jugador: lo que dice la lista de jugadores y el aviso cuando otro avanza.


func _session(list: Array) -> GameSession:
	var s := GameSession.new()
	s.new_match(11, list, "", 56)
	return s


func test_list_shows_everyones_age() -> void:
	var s: GameSession = _session([{"civ": "inglaterra", "team": 1}, {"civ": "francia", "ai": "easy", "team": 1}, {"name": "Ana", "civ": "rus", "team": 2}])
	var who: Array[String] = s.state.players
	s.state.ages[who[1]] = 2
	var text := func(i: int) -> String: return Hud.player_text(s.state, s.data, who[i], who[0])
	assert_eq(text.call(0), "Tú · equipo 1 · Edad de Piedra")
	assert_eq(text.call(1), "%s · equipo 1 · Edad del Bronce" % s.state.name_of(who[1], s.data))
	assert_eq(text.call(2), "Ana · equipo 2 · Edad de Piedra")
	s.state.eliminated.append(who[2])
	assert_eq(text.call(2), "Ana · equipo 2 · eliminado", "de quien ya no juega no se dice la edad")


func test_news_of_others() -> void:
	var s: GameSession = _session([{"civ": "inglaterra"}, {"civ": "francia", "ai": "easy"}, {"name": "Ana", "civ": "rus"}])
	var who: Array[String] = s.state.players
	var news := func(owners: Array) -> String:
		var events: Array[Dictionary] = []
		for o: String in owners:
			events.append({"type": "age_advanced", "owner": o, "age": 2})
		return Hud.ages_news(s.state, s.data, events, who[0])
	assert_eq(news.call([who[0]]), "", "lo propio tiene su aviso")
	assert_eq(news.call([who[0], who[1]]), "Los franceses avanzan a la Edad del Bronce.")
	assert_eq(news.call([who[2]]), "Ana avanza a la Edad del Bronce.")
	assert_eq(news.call([who[1], who[2]]), "2 jugadores avanzan de edad.")
