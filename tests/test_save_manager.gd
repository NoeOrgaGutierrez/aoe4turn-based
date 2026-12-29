extends "res://tests/base_test.gd"
## Guardar y cargar partidas (#225): ranuras, autoguardado, versiones incompatibles y continuar idéntico.

const TMP := "user://test_saves"


func _setup() -> void:
	SaveManager.dir = TMP
	_clean()


func _clean() -> void:
	for s in SaveManager.slots():
		SaveManager.delete(s)


func _end() -> void:
	_clean()
	SaveManager.dir = "user://saves"


func _game(seed_value: int = 7) -> GameSession:
	var s := GameSession.new()
	s.new_game(seed_value, "normal")
	return s


func test_save_load_identical() -> void:
	_setup()
	var s := _game()
	s.end_turn()
	assert_true(SaveManager.save(1, s.state, "Mi partida", 100))
	var r: Dictionary = SaveManager.load_slot(1)
	assert_true(r["ok"])
	assert_eq((r["state"] as GameState).to_dict(), s.state.to_dict())
	var info: Dictionary = SaveManager.slot_info(1)
	assert_eq(info["name"], "Mi partida")
	assert_eq(info["turn"], s.state.turn)
	assert_eq(info["time"], 100)
	_end()


func test_continue_same_result() -> void:
	_setup()
	var a := _game()
	var ids: Array[int] = []
	for id in a.state.units:
		if a.state.units[id].owner == Unit.OWNER_PLAYER:
			ids.append(id)
	a.order_move(ids, Vector2i(a.state.map.width / 2, a.state.map.height / 2))
	SaveManager.save(2, a.state)
	var b := GameSession.new()
	b.data = a.data
	b.state = SaveManager.load_slot(2)["state"]
	for i in 3:
		a.end_turn()
		b.end_turn()
	assert_eq(b.state.to_dict(), a.state.to_dict(), "tras cargar, el resultado es el mismo que sin guardar")
	_end()


func test_seed_kept() -> void:
	_setup()
	var s := _game(98765)
	SaveManager.save(1, s.state)
	assert_eq((SaveManager.load_slot(1)["state"] as GameState).seed, 98765)
	_end()


func test_overwrite_delete_latest() -> void:
	_setup()
	var s := _game()
	assert_eq(SaveManager.latest(), -1)
	SaveManager.save(1, s.state, "A", 10)
	SaveManager.save(3, s.state, "B", 30)
	SaveManager.save(2, s.state, "C", 20)
	assert_eq(SaveManager.latest(), 3)
	SaveManager.save(3, s.state, "B2", 5) # sobrescribe
	assert_eq(SaveManager.slot_info(3)["name"], "B2")
	assert_eq(SaveManager.latest(), 2)
	assert_true(SaveManager.delete(2))
	assert_eq(SaveManager.slot_info(2)["status"], "empty")
	assert_eq(SaveManager.latest(), 1)
	assert_true(not SaveManager.delete(2), "borrar una vacía no hace nada")
	assert_true(not SaveManager.save(9, s.state), "ranura inexistente")
	_end()


func test_autosave_own_slot() -> void:
	_setup()
	var s := _game()
	SaveManager.save(1, s.state, "Manual", 10)
	assert_true(SaveManager.autosave(s.state))
	assert_eq(SaveManager.slot_info(1)["name"], "Manual")
	assert_eq(SaveManager.slot_info(SaveManager.AUTO_SLOT)["status"], "ok")
	assert_eq(SaveManager.latest(), SaveManager.AUTO_SLOT, "la automática es más reciente")
	_end()


func test_ui_state_is_saved_and_loaded_separately_from_simulation() -> void:
	_setup()
	var s := _game()
	var unit_id: int = -1
	for id: int in s.state.units:
		if s.state.units[id].owner == Unit.OWNER_PLAYER:
			unit_id = id
			break
	var ui_state := {"control_groups": {"1": [unit_id]}}
	assert_true(SaveManager.save(1, s.state, "Grupos", 20, ui_state))
	ui_state["control_groups"]["1"].append(9)
	var loaded: Dictionary = SaveManager.load_slot(1)
	assert_true(loaded["ok"])
	assert_eq(loaded["state"].to_dict(), s.state.to_dict(), "la selección local no altera el estado de simulación")
	var groups := ControlGroups.new()
	groups.from_dict(loaded["ui_state"]["control_groups"], loaded["state"], Unit.OWNER_PLAYER)
	assert_eq(groups.members(1, loaded["state"], Unit.OWNER_PLAYER), [unit_id] as Array[int])
	_end()


func test_incompatible_does_not_throw() -> void:
	_setup()
	DirAccess.make_dir_recursive_absolute(TMP)
	var f := FileAccess.open(SaveManager.path_of(1), FileAccess.WRITE)
	f.store_string("{esto no es json")
	f.close()
	assert_eq(SaveManager.slot_info(1)["status"], "incompatible")
	var r: Dictionary = SaveManager.load_slot(1)
	assert_true(not r["ok"])
	assert_eq(r["reason"], "incompatible")
	# Versión antigua
	var s := _game()
	var d: Dictionary = s.state.to_dict()
	d["version"] = 5
	f = FileAccess.open(SaveManager.path_of(2), FileAccess.WRITE)
	f.store_string(JSON.stringify({"name": "vieja", "time": 1, "turn": 1, "state": d}))
	f.close()
	assert_eq(SaveManager.slot_info(2)["status"], "incompatible")
	assert_true(not SaveManager.load_slot(2)["ok"])
	assert_eq(SaveManager.load_slot(4)["reason"], "empty")
	assert_eq(SaveManager.latest(), -1, "las incompatibles no cuentan para continuar")
	_end()


func test_load_migrates_version_six_civilization_ids() -> void:
	_setup()
	var s := _game()
	var d: Dictionary = s.state.to_dict()
	d["version"] = 6
	d["progress"]["player"]["civ"] = "valle"
	DirAccess.make_dir_recursive_absolute(TMP)
	var f := FileAccess.open(SaveManager.path_of(1), FileAccess.WRITE)
	f.store_string(JSON.stringify({"name": "Guardado antiguo", "time": 1, "turn": s.state.turn, "state": d}))
	f.close()

	var result: Dictionary = SaveManager.load_slot(1)

	assert_true(result["ok"], "la ranura v6 se acepta para migración")
	assert_eq((result["state"] as GameState).civ_of("player"), "inglaterra")
	assert_eq((result["state"] as GameState).to_dict()["version"], GameState.SAVE_VERSION)
	_end()
