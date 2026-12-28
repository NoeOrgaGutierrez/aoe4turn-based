extends "res://tests/base_test.gd"
## Los edificios se llaman según lo que hacen en la edad de su dueño (`age_names`, `docs/diseño/edificios.md`).


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados: %s" % [d.errors])
	return d


func _state(mine: int, theirs: int) -> GameState:
	var s := GameState.new()
	s.map = GameMap.create(40, 40)
	s.ages["player"] = mine
	s.ages["rival"] = theirs
	return s


func _stable(s: GameState, d: GameData, owner: String, at: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.new_id()
	b.kind = "stable"
	b.owner = owner
	b.origin = at
	b.size = d.building_size("stable")
	b.init_hp(d)
	s.buildings[b.id] = b
	return b


func test_name_follows_age() -> void:
	var d := _data()
	assert_eq(d.display_name("stable"), "Establo", "sin edad, el primero")
	assert_eq(d.display_name("stable", 4), "Establo", "hasta la Pólvora no cambia")
	assert_eq(d.display_name("stable", 5), "Cuartel de caballería")
	assert_eq(d.display_name("stable", 6), "Base de blindados")
	assert_eq(d.display_name("archery_range", 5), "Escuela de tiro", "vale el último que tocó")
	assert_eq(d.display_name("house", 6), "Casa", "lo que hace siempre lo mismo no cambia")
	assert_eq(d.display_name("tank", 6), "Tanque", "las tropas no cambian")


func test_names_do_not_repeat_in_an_age() -> void:
	var d := _data()
	for age in range(1, d.age_count() + 1):
		var seen: Dictionary = {}
		for kind: String in d.buildings:
			var name: String = d.display_name(kind, age)
			assert_true(not seen.has(name), "«%s» repetido en la edad %d: %s y %s" % [name, age, kind, seen.get(name, "")])
			seen[name] = kind


func test_each_owner_has_its_age() -> void:
	var d := _data()
	var s := _state(6, 2)
	var mine := _stable(s, d, "player", Vector2i(5, 5))
	var theirs := _stable(s, d, "rival", Vector2i(20, 20))
	assert_eq(SelectionSummary.summarize(s, d, [] as Array[int], mine.id)["title"], "Base de blindados")
	assert_eq(SelectionSummary.summarize(s, d, [] as Array[int], theirs.id)["title"], "Establo")
	theirs.owner = "player"
	assert_eq(s.building_name(theirs, d), "Base de blindados", "conquistado, el del nuevo dueño")


func test_build_menu_changes_name_but_not_hotkey() -> void:
	var d := _data()
	var before: Dictionary = _build_entry(_state(4, 1), d)
	var after: Dictionary = _build_entry(_state(5, 1), d)
	assert_eq(before["name"], "Establo")
	assert_eq(after["name"], "Cuartel de caballería")
	assert_eq(after["hotkey"], before["hotkey"], "la tecla es la misma")


func _build_entry(s: GameState, d: GameData) -> Dictionary:
	for e in OrderList.build_menu(s, d, false):
		if e["id"] == "build:stable":
			return e
	return {}


func test_bad_data_is_rejected() -> void:
	var d := _data()
	d.buildings["stable"]["age_names"] = {"2": "Cuadra", "9": "Nave", "5": ""}
	d.errors.clear()
	d._validate_buildings()
	assert_eq(d.errors.size(), 3, "edad no posterior, edad que no existe y nombre vacío: %s" % [d.errors])
