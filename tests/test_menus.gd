extends "res://tests/base_test.gd"
## Menús (#225): entradas según plataforma y guardados, semilla elegida y descripción de ranuras.


func _texts(entries: Array[Dictionary]) -> Array:
	var out: Array = []
	for e in entries:
		out.append(e["text"])
	return out


func test_main_menu_desktop_has_quit() -> void:
	assert_eq(_texts(MainMenu.entries(false, true)), ["Nueva partida", "Jugar con un amigo", "Continuar", "Cargar", "Opciones", "Salir"])


func test_main_menu_web_has_no_quit() -> void:
	assert_eq(_texts(MainMenu.entries(true, true)), ["Nueva partida", "Jugar con un amigo", "Continuar", "Cargar", "Opciones"])


func test_continue_disabled_without_saves() -> void:
	for e in MainMenu.entries(false, false):
		if e["id"] == "continue" or e["id"] == "load":
			assert_true(not e["enabled"], "%s desactivado sin guardados" % e["id"])
		else:
			assert_true(e["enabled"], "%s activo" % e["id"])
	for e in MainMenu.entries(false, true):
		assert_true(e["enabled"], "con guardados todo activo")


func test_pause_menu_entries() -> void:
	assert_eq(_texts(PauseMenu.entries(false)), ["Seguir jugando", "Guardar", "Cargar", "Opciones", "Salir al menú"])
	for e in PauseMenu.entries(true):
		assert_eq(e["enabled"], e["id"] != "save", "con la partida acabada solo Guardar se desactiva")


func test_seed_from_text() -> void:
	assert_eq(NewGamePanel.seed_from("", 99), 99, "vacía = aleatoria")
	assert_eq(NewGamePanel.seed_from("  ", 99), 99)
	assert_eq(NewGamePanel.seed_from("1234", 99), 1234)
	assert_eq(NewGamePanel.seed_from("castillo", 1), NewGamePanel.seed_from("castillo", 2), "misma palabra, mismo mapa")
	assert_true(NewGamePanel.seed_from("castillo", 1) >= 0)


func test_new_game_uses_chosen_seed() -> void:
	var a := GameSession.new()
	a.new_game(NewGamePanel.seed_from("4242", 1), "hard")
	assert_eq(a.state.seed, 4242)
	assert_eq(a.state.ai_difficulty, "hard")


func test_slot_description() -> void:
	assert_eq(SaveSlotsPanel.describe(2, {"status": "empty"}), "2 · vacía")
	assert_true("incompatible" in SaveSlotsPanel.describe(3, {"status": "incompatible"}))
	var d: String = SaveSlotsPanel.describe(0, {"status": "ok", "name": "Auto", "time": 0, "turn": 5})
	assert_true(d.begins_with("Auto · Auto · ") and d.ends_with("Turno 5"), d)


func test_load_game_in_session() -> void:
	var a := GameSession.new()
	a.new_game(5, "normal")
	a.end_turn()
	var b := GameSession.new()
	assert_true(b.load_game(GameState.from_dict(a.state.to_dict())))
	assert_eq(b.state.to_dict(), a.state.to_dict())
	assert_true(not b.is_resolving)
	assert_true(not b.load_game(null))
