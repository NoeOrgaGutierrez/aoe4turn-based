extends "res://tests/base_test.gd"
## Panel «Mejoras»: cada mejora en la columna de su edad y con el estado que tiene para el jugador.


var _data := GameData.new()


func _state(civ: String = "inglaterra") -> GameState:
	assert_true(_data.load_all(), "load_all: %s" % str(_data.errors))
	var state := GameState.new()
	state.map = GameMap.create(32, 32)
	state.civs = {"player": civ, "rival": "rus"}
	return state


func _building(state: GameState, kind: String) -> Building:
	var b := Building.new()
	b.id = state.new_id()
	b.kind = kind
	b.owner = Unit.OWNER_PLAYER
	b.size = _data.building_size(kind)
	b.complete = true
	b.init_hp(_data)
	state.buildings[b.id] = b
	return b


func _status(state: GameState, id: String) -> String:
	return TechPanel.status(state, _data, "player", id)["status"]


func test_todas_las_mejoras_en_la_columna_de_su_edad() -> void:
	var state := _state()
	var seen: Array[String] = []
	for column in TechPanel.columns(state, _data, "player"):
		assert_eq(column["reached"], int(column["age"]) <= 1, "solo la primera edad está alcanzada")
		for tech: Dictionary in column["techs"]:
			assert_eq(_data.tech_age(tech["id"]), column["age"], tech["id"])
			seen.append(tech["id"])
	seen.sort()
	var all: Array[String] = _data.tech_ids()
	all.sort()
	assert_eq(seen, all, "están todas y una sola vez")


func test_estado_de_una_mejora() -> void:
	var state := _state()
	assert_eq(_status(state, "wood_axes"), "no_building", "sin campamento maderero")
	assert_eq(_status(state, "wood_saw"), "locked_age")
	var camp: Building = _building(state, "lumber_camp")
	assert_eq(_status(state, "wood_axes"), "available")
	camp.queue.append({"tech": "wood_axes", "cost": {}, "remaining": 2})
	assert_eq(TechPanel.status(state, _data, "player", "wood_axes")["text"], "Investigando: 2 turnos")
	state.ages["player"] = 3
	assert_eq(TechPanel.status(state, _data, "player", "wood_saw")["text"], "Antes: Hachas de piedra")
	camp.queue.clear()
	state.techs["player"].append("wood_axes")
	assert_eq(_status(state, "wood_axes"), "researched")
	assert_eq(_status(state, "wood_saw"), "available")


func test_edificio_que_hace_el_trabajo_de_otro() -> void:
	var state := _state("japon")
	state.ages["player"] = 2
	assert_eq(TechPanel.places(state, _data, "player", "melee_1"), ["blacksmith", "mining_camp"] as Array[String])
	assert_eq(TechPanel.places(state, _data, "player", "plough"), ["mill"] as Array[String], "la casa no investiga")
	assert_eq(_status(state, "melee_1"), "no_building")
	_building(state, "mining_camp")
	assert_eq(_status(state, "melee_1"), "available", "el campamento minero japonés hace de herrería")
