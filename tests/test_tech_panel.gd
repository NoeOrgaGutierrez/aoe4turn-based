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


func test_todas_las_mejoras_en_su_tipo_y_en_su_edad() -> void:
	var state := _state()
	var seen: Array[String] = []
	for group in TechPanel.groups(_data):
		for line in TechPanel.lines(state, _data, "player", group):
			for age: int in line:
				assert_true(TechPanel.ages(_data, group).has(age), "%s tiene columna para la edad %d" % [group, age])
				for tech: Dictionary in line[age]:
					assert_eq(_data.tech_age(tech["id"]), age, tech["id"])
					assert_eq(_data.tech_group(tech["id"]), group, tech["id"])
					seen.append(tech["id"])
	seen.sort()
	var all: Array[String] = _data.tech_ids()
	all.sort()
	assert_eq(seen, all, "están todas y una sola vez")


func test_tipo_de_cada_mejora() -> void:
	_state()
	assert_eq(TechPanel.groups(_data), ["gather", "combat", "troops"] as Array[String], "sin pestañas vacías")
	for id: String in ["wood_axes", "mining_drills", "irrigation", "baskets"]:
		assert_eq(_data.tech_group(id), "gather", id)
	for id: String in ["melee_1", "ranged_2", "armor_1"]:
		assert_eq(_data.tech_group(id), "combat", id)
	assert_eq(_data.tech_group("evolve_archer"), "troops")
	_data.techs_data["rara"] = {"effects": [{"type": "cost_mult", "target": "house", "value": 0.9}]}
	assert_eq(_data.tech_group("rara"), "other")
	assert_eq(TechPanel.groups(_data)[-1], "other", "lo que no encaja sale en «Otras», no se pierde")
	_data.techs_data.erase("rara")


func test_cada_linea_en_su_fila() -> void:
	var state := _state()
	var rows: Array = TechPanel.lines(state, _data, "player", "troops").map(func(line: Dictionary) -> Array:
		return line.values().map(func(techs: Array) -> String: return techs[0]["id"]))
	assert_true(rows.has(["evolve_knight", "evolve_cuirassier", "evolve_dragoon", "evolve_tank"]), str(rows))
	assert_eq(TechPanel.lines(state, _data, "player", "combat").size(), 3, "cuerpo a cuerpo, tiro y armadura")


func test_estado_de_una_mejora() -> void:
	var state := _state()
	assert_eq(_status(state, "wood_axes"), "no_building", "sin campamento maderero")
	assert_eq(_status(state, "wood_saw"), "locked_age")
	var camp: Building = _building(state, "lumber_camp")
	assert_eq(_status(state, "wood_axes"), "available")
	camp.queue.append({"tech": "wood_axes", "cost": {}, "remaining": 2})
	assert_eq(TechPanel.status(state, _data, "player", "wood_axes")["text"], "Investigando: 2 {turn}")
	state.ages["player"] = 3
	assert_eq(TechPanel.status(state, _data, "player", "wood_saw")["text"], "Antes: Hachas de piedra")
	camp.queue.clear()
	state.techs["player"].append("wood_axes")
	assert_eq(_status(state, "wood_axes"), "researched")
	assert_eq(_status(state, "wood_saw"), "available")


func test_edificio_que_hace_el_trabajo_de_otro() -> void:
	var state := _state("japon")
	state.ages["player"] = 2
	assert_eq(TechPanel.places(state, _data, "player", "melee_1"), ["mining_camp"] as Array[String], "no tienen herrería")
	assert_eq(TechPanel.places(state, _data, "player", "plough"), ["mill"] as Array[String], "la casa no investiga")
	assert_eq(_status(state, "melee_1"), "no_building")
	_building(state, "mining_camp")
	assert_eq(_status(state, "melee_1"), "available", "el campamento minero japonés hace de herrería")


func _session() -> GameSession:
	var s := GameSession.new()
	s.state = _state()
	s.data = _data
	for t in GameData.RESOURCE_TYPES:
		s.state.stocks[t] = 1000
	return s


func _panel(s: GameSession) -> TechPanel:
	var none := func(_key: String) -> Texture2D: return null
	return TechPanel.new(s, none, none)


## El panel con una pestaña abierta (la abierta se recuerda de una vez para otra).
func _panel_at(s: GameSession, group: String) -> TechPanel:
	var panel := _panel(s)
	panel.show_group(group)
	return panel


func _button(panel: TechPanel, name: String) -> Button:
	return panel.find_child(name, true, false) as Button


func test_se_pide_en_el_edificio_con_menos_cola() -> void:
	var state := _session().state
	assert_eq(TechPanel.place_for(state, _data, "player", "wood_axes")["building"], -1)
	var busy: Building = _building(state, "lumber_camp")
	busy.queue.append({"tech": "otra", "cost": {}, "remaining": 3})
	assert_eq(TechPanel.place_for(state, _data, "player", "wood_axes"), {"building": busy.id, "reason": ""})
	var free: Building = _building(state, "lumber_camp")
	_building(state, "lumber_camp") # igual de libre: gana el más antiguo
	assert_eq(TechPanel.place_for(state, _data, "player", "wood_axes"), {"building": free.id, "reason": ""})
	free.relocate_remaining = 1
	busy.hp = 0
	assert_true(TechPanel.place_for(state, _data, "player", "wood_axes")["building"] > free.id, "ni en ruinas ni en traslado")
	assert_eq(TechPanel.place_for(state, _data, "player", "wood_axes", true)["reason"], "resolving")


func test_pedir_y_cancelar_desde_el_panel() -> void:
	var s := _session()
	var camp: Building = _building(s.state, "lumber_camp")
	var before: Dictionary = s.state.stocks.duplicate()
	var panel := _panel_at(s, "gather")
	assert_eq(_button(panel, "Pedir_wood_saw"), null, "la de otra edad no se puede pedir")
	_button(panel, "Pedir_wood_axes").pressed.emit()
	assert_eq(camp.queue.size(), 1)
	assert_eq(camp.queue[0]["tech"], "wood_axes")
	assert_true(s.state.stocks != before, "se paga al pedirla")
	assert_eq(_button(panel, "Pedir_wood_axes"), null, "el panel se pone al día")
	_button(panel, "Cancelar_wood_axes").pressed.emit()
	assert_eq(camp.queue.size(), 0)
	assert_eq(s.state.stocks, before, "devuelve el coste")
	for t in GameData.RESOURCE_TYPES:
		s.state.stocks[t] = 0
	panel.refresh()
	assert_true(_button(panel, "Pedir_wood_axes").disabled, "sin recursos")
	assert_eq(_button(panel, "Pedir_wood_axes").text, "Faltan recursos")
	panel.free()


func test_evolucion_desde_el_panel() -> void:
	var s := _session()
	s.state.ages["player"] = 2
	var ran: Building = _building(s.state, "archery_range")
	var panel := _panel_at(s, "troops")
	assert_eq(_button(panel, "Pedir_evolve_archer").text, "Evolucionar")
	_button(panel, "Pedir_evolve_archer").pressed.emit()
	assert_eq(ran.queue.size(), 1)
	assert_eq(ran.queue[0]["tech"], "evolve_archer")
	panel.free()


func test_pestanas() -> void:
	var s := _session()
	_building(s.state, "lumber_camp")
	var panel := _panel_at(s, "gather")
	assert_eq(_button(panel, "Tipo_gather").text, "Recolección (1)", "cuenta las que se pueden pedir")
	assert_eq(_button(panel, "Tipo_combat").text, "Ataque y armadura")
	assert_true(panel.find_child("Mejora_wood_axes", true, false) != null)
	assert_eq(panel.find_child("Mejora_melee_1", true, false), null, "las de combate, en su pestaña")
	_button(panel, "Tipo_combat").pressed.emit()
	assert_true(panel.find_child("Mejora_melee_1", true, false) != null)
	assert_eq(panel.find_child("Mejora_wood_axes", true, false), null)
	panel.free()
	panel = _panel(s)
	assert_eq(panel.find_child("Mejora_wood_axes", true, false), null, "se vuelve a abrir por donde estaba")
	panel.free()
