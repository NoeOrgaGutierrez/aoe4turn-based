extends "res://tests/base_test.gd"
## Ninguna civilización tiene un edificio que no le sirve de nada (docs/diseño/civilizaciones.md, `not_for`).

## Los que valen por tener más: la casa por la población, la muralla y la puerta por cerrar el paso.
const REPEATABLE: Array[String] = ["house", "wall", "gate"]
## Reglas de `data/buildings.json` que ningún otro edificio suple.
const OWN_RULES: Array[String] = ["defense", "joins_walls", "food_rate", "tree_income", "extract", "school", "market", "shelters"]


func _data() -> GameData:
	var data := GameData.new()
	assert_true(data.load_all(), str(data.errors))
	return data


func _session(civ: String) -> GameSession:
	var s := GameSession.new()
	s.data = _data()
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.civs = {"player": civ, "rival": "rus"}
	s.state.ages = {"player": 2, "rival": 2}
	s.state.stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	return s


## Todo lo que el edificio aporta a la civilización.
func _offers(data: GameData, mods: Modifiers, civ: String, kind: String) -> Array[String]:
	var out: Array[String] = []
	for type in GameData.RESOURCE_TYPES:
		if mods.accepts_type(kind, type):
			out.append("recibe " + type)
	for id in data.tech_ids():
		if data.queue_capacity(kind) > 0 and mods.roles(kind).has(data.tech_building(id)):
			out.append("investiga " + id)
	for unit in data.buildings[kind].get("produces", []):
		if data.available_to(unit, civ):
			out.append("entrena " + unit)
	for rule in OWN_RULES:
		if data.buildings[kind].has(rule):
			out.append(rule)
	return out


func test_ningun_edificio_sobra() -> void:
	var data := _data()
	for civ in data.civ_ids():
		var s := _session(civ)
		var mods: Modifiers = s.state.mods_of("player", data)
		var kinds: Array[String] = data.buildable_kinds(civ)
		for kind in kinds:
			if REPEATABLE.has(kind):
				continue
			var mine: Array[String] = _offers(data, mods, civ, kind)
			assert_true(not mine.is_empty(), "%s: %s no hace nada" % [civ, kind])
			for other in kinds:
				if other != kind:
					var theirs: Array[String] = _offers(data, mods, civ, other)
					assert_true(not mine.all(func(o: String) -> bool: return theirs.has(o)),
						"%s: %s no aporta nada que no haga %s" % [civ, kind, other])


func test_solo_los_japoneses_se_quedan_sin_herreria() -> void:
	var data := _data()
	for civ in data.civ_ids():
		assert_eq(data.buildable_kinds(civ).has("blacksmith"), civ != "japon", civ)
		assert_true(data.buildable_kinds(civ).has("mill"), civ)
		var s := _session(civ)
		for id in data.tech_ids():
			assert_true(not TechPanel.places(s.state, data, "player", id).is_empty(), "%s: %s tiene dónde investigarse" % [civ, id])


func test_menu_construir_japones() -> void:
	var s := _session("japon")
	var by_id: Dictionary = {}
	for e in OrderList.build_menu(s.state, s.data, false):
		by_id[e["id"]] = e
	assert_true(not by_id.has("build:blacksmith"))
	assert_true(String(by_id["build:mining_camp"]["description"]).contains("herrería"), "dice que hace su trabajo")
	s.state.civs["player"] = "rus"
	for e in OrderList.build_menu(s.state, s.data, false):
		by_id[e["id"]] = e
	assert_true(by_id.has("build:blacksmith"))
	assert_true(not String(by_id["build:mining_camp"]["description"]).contains("herrería"))


func test_no_se_puede_construir_pero_la_que_hay_vale() -> void:
	var s := _session("japon")
	var u := Unit.create(s.state.new_id(), "villager", Vector2i(5, 5), s.data)
	s.state.units[u.id] = u
	assert_eq(Building.can_build(s.state, s.data, u.id, "blacksmith", Vector2i(10, 10)), "not_buildable")
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = "blacksmith"
	b.origin = Vector2i(20, 20)
	b.size = s.data.building_size("blacksmith")
	b.init_hp(s.data)
	s.state.buildings[b.id] = b
	assert_eq(TechPanel.place_for(s.state, s.data, "player", "melee_1"), {"building": b.id, "reason": ""}, "de una partida guardada")


func test_not_for_se_valida() -> void:
	var data := _data()
	data.buildings["blacksmith"]["not_for"] = ["atlantes"]
	assert_true(not data.validate())
	assert_true(str(data.errors).contains("not_for"), str(data.errors))


func test_nadie_construye_la_fabrica_y_el_establo_hace_tanques() -> void:
	var data := _data()
	for civ in data.civ_ids():
		assert_true(not data.buildable_kinds(civ).has("factory"), civ)
	assert_true(data.can_produce("stable", "tank"))
	assert_true(not data.ai_extra_buildings().has("factory"), "la IA tampoco")


## Japoneses de la máquina: sin herrería, ponen un campamento minero y mejoran allí las armas.
func test_la_ia_japonesa_mejora_sin_herreria() -> void:
	var s := GameSession.new()
	s.new_game(7, "normal", "inglaterra", "japon")
	for t in s.state.rival_stocks:
		s.state.rival_stocks[t] = 1500
	for i in 60: # según la semilla, entre el turno 30 y el 60
		s.end_turn()
	var kinds: Array = s.state.buildings.values().filter(func(b: Building) -> bool: return b.owner == "rival") \
		.map(func(b: Building) -> String: return b.kind)
	assert_true(not kinds.has("blacksmith"), "sin herrería")
	assert_true(kinds.has("mining_camp"), "con campamento minero")
	assert_true(s.state.techs_of("rival").any(func(id: String) -> bool: return s.data.tech_building(id) == "blacksmith"),
		"mejora las armas: %s" % [s.state.techs_of("rival")])
