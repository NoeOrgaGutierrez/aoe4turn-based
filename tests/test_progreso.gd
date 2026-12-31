extends "res://tests/base_test.gd"


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "load_all: %s" % str(d.errors))
	return d


func _building(state: GameState, data: GameData, kind: String) -> Building:
	var b := Building.new()
	b.id = state.new_id()
	b.kind = kind
	b.owner = Unit.OWNER_PLAYER
	b.size = data.building_size(kind)
	b.init_hp(data)
	state.buildings[b.id] = b
	return b


## Monumento de principio a fin: se paga al colocarlo, solo hay uno a la vez, sus aldeanos lo acaban, sube la edad y la
## ventaja elegida (solo esa) funciona y se guarda.
func test_monumento_avanza_de_edad_y_da_la_ventaja_elegida() -> void:
	var data := _data()
	var state := GameState.new()
	state.map = GameMap.create(32, 32)
	state.civs = {"player": "inglaterra", "rival": "rus"}
	state.stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	var ids: Array[int] = []
	for i in 6:
		var u := Unit.create(state.new_id(), "villager", Vector2i(9, 8 + i % 5), data)
		state.units[u.id] = u
		ids.append(u.id)
	var session := GameSession.new()
	session.data = data
	session.state = state
	var food_before: int = state.mods_of("player", data).gather_permille("food")
	var site_pos := Vector2i(10, 9)

	assert_eq(session.can_build(ids[0], "monument", site_pos)["reason"], "not_buildable", "sin ventaja no se puede")
	assert_eq(session.can_build(ids[0], "monument:levas", site_pos)["reason"], "not_buildable", "ventaja de otra civilización")
	var r: Dictionary = session.order_build(ids, "monument:graneros", site_pos)
	assert_true(r["ok"], String(r["reason"]))
	assert_eq(state.stocks["food"], 850)
	assert_eq(state.stocks["wood"], 925)
	assert_eq(session.can_advance_age()["reason"], "in_progress", "solo uno a la vez")
	var site: Building = state.buildings[r["building_id"]]
	assert_eq(site.effort, data.age_effort(2))
	TurnResolver.resolve(state, data)
	assert_eq(site.progress, 4 * data.max_builders("monument"), "no aportan más de los que caben")
	assert_eq(state.age_of("player"), 1)

	state = GameState.from_dict(state.to_dict(), data) # a medio construir también se guarda
	var advanced: Array[Dictionary] = []
	for i in 2:
		advanced.append_array(TurnResolver.resolve(state, data).filter(func(e: Dictionary) -> bool:
			return e["type"] == "age_advanced"))
	assert_eq(advanced.size(), 1)
	assert_eq(advanced[0]["advantage"], "graneros")
	assert_eq(state.age_of("player"), 2)
	assert_eq(state.age_of("rival"), 1)
	var expected: int = int(round(food_before * 1.1))
	assert_eq(state.mods_of("player", data).gather_permille("food"), expected)
	var restored: GameState = GameState.from_dict(state.to_dict(), data)
	assert_eq(restored.mods_of("player", data).gather_permille("food"), expected, "la ventaja se guarda")


func test_guardado_antiguo_devuelve_el_avance_de_edad_en_cola() -> void:
	var session := GameSession.new()
	session.new_game(17)
	var tc: Building = ScoutExplorer.town_center(session.state)
	tc.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 1})
	tc.queue.append({"age": 2, "cost": {"food": 150, "wood": 75}, "remaining": 3})
	var food: int = session.state.stocks["food"]

	var loaded: GameState = GameState.from_dict(session.state.to_dict(), session.data)

	assert_eq(loaded.buildings[tc.id].queue.size(), 1, "solo queda el aldeano")
	assert_eq(int(loaded.stocks["food"]), food + 150)


func test_investigar_forja_actualiza_el_ataque_de_unidades_existentes() -> void:
	var data := _data()
	var state := GameState.new()
	state.map = GameMap.create(32, 32)
	state.ages["player"] = 2
	state.civs["player"] = "inglaterra"
	state.stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	var smithy := _building(state, data, "blacksmith")
	smithy.origin = Vector2i(2, 2)
	var id: int = state.new_id()
	var unit := Unit.create(id, "clubman", Vector2i.ZERO, data)
	state.units[id] = unit
	var base_attack: int = unit.attack

	assert_eq(Progress.can_research(state, data, smithy, "melee_1"), "")
	assert_true(Progress.research(state, data, smithy, "melee_1"))
	var event: Dictionary = Progress.complete(state, data, smithy, smithy.queue.pop_front())[0]

	assert_eq(event["type"], "researched")
	assert_true(state.has_tech("player", "melee_1"))
	assert_eq(unit.attack, base_attack + 1)
	assert_eq(Progress.can_research(state, data, smithy, "melee_1"), "researched")

	var barracks := _building(state, data, "barracks")
	barracks.origin = Vector2i(10, 10)
	barracks.queue.append({"unit_kind": "clubman", "cost": {}, "remaining": 1})
	TurnResolver.resolve(state, data)
	var produced: Unit = null
	for candidate: Unit in state.units.values():
		if candidate.id != unit.id and candidate.kind == "clubman":
			produced = candidate
	assert_true(produced != null, "el cuartel termina el encargo")
	assert_eq(produced.attack, base_attack + 1, "la mejora afecta a tropas futuras")

	var restored: GameState = GameState.from_dict(state.to_dict(), data)
	assert_true(restored != null)
	assert_true(restored.has_tech("player", "melee_1"), "la mejora persiste en la partida")
	var saved_attack: int = restored.units[id].attack
	var saved_stock: int = restored.stocks["food"]
	assert_true(not Progress.research(restored, data, restored.buildings[smithy.id], "melee_1"),
		"no se puede investigar dos veces")
	assert_eq(restored.stocks["food"], saved_stock, "un duplicado no cobra recursos")
	assert_eq(restored.units[id].attack, saved_attack)


func test_civilizacion_y_mejora_aplican_multiplicadores_de_recoleccion() -> void:
	var data := _data()
	var civ: Modifiers = Modifiers.build(data, "inglaterra", 1, [])
	var tech: Modifiers = Modifiers.build(data, "", 1, ["wood_axes"])
	assert_eq(civ.gather_permille("food"), 1150)
	assert_eq(civ.gather_permille("wood"), 1000)
	assert_eq(tech.gather_permille("wood"), 1200)


func test_todas_las_mejoras_aplican_sus_efectos_y_se_apilan() -> void:
	var data := _data()
	var economic := Modifiers.build(data, "", 4, [
		"wood_axes", "wood_saw", "mining_picks", "mining_drills", "plough", "irrigation", "baskets",
	])
	assert_eq(economic.gather_permille("wood"), 1440)
	assert_eq(economic.gather_permille("gold"), 1440)
	assert_eq(economic.gather_permille("stone"), 1440)
	assert_eq(economic.gather_permille("food"), 1440)
	assert_eq(economic.carry_add("villager"), 5)

	var military := Modifiers.build(data, "", 4, [
		"melee_1", "melee_2", "ranged_1", "ranged_2", "armor_1", "armor_2",
	])
	assert_eq(military.unit_stat("clubman", "attack", data.attack("clubman")), data.attack("clubman") + 2)
	assert_eq(military.unit_stat("spearman", "attack", data.attack("spearman")), data.attack("spearman") + 2)
	assert_eq(military.unit_stat("horseman", "attack", data.attack("horseman")), data.attack("horseman") + 2)
	assert_eq(military.unit_stat("archer", "attack", data.attack("archer")), data.attack("archer") + 2)
	assert_eq(military.unit_stat("musketeer", "attack", data.attack("musketeer")), data.attack("musketeer") + 2)
	assert_eq(military.unit_stat("clubman", "hp", 20), 24, "dos veces +10 %")
	assert_eq(military.unit_stat("fighter", "hp", 64), 64,
		"las mejoras de vida no afectan a unidades aéreas")


func test_progreso_ausente_en_guardado_vuelve_a_edad_uno() -> void:
	var state := GameState.new()
	state.progress_from_dict({})
	assert_eq(state.age_of("player"), 1)
	assert_eq(state.age_of("rival"), 1)
	assert_eq(state.civ_of("player"), "")
	assert_true(state.techs_of("player").is_empty())


func test_al_avanzar_de_edad_el_mundo_revela_recursos_y_tropas_una_vez() -> void:
	var session := GameSession.new()
	session.new_game(17)
	var town_center: Building = null
	for building: Building in session.state.buildings.values():
		if building.owner == Unit.OWNER_PLAYER and building.kind == "town_center":
			town_center = building
			break
	assert_true(town_center != null, "hay centro urbano del jugador")
	var monument: Building = _building(session.state, session.data, "monument")
	monument.origin = town_center.origin + Vector2i(5, 0)
	monument.monument_age = 2
	monument.advantage = "graneros"
	monument.complete = false # con el esfuerzo a 0 se termina en este turno

	TurnResolver.resolve(session.state, session.data)

	assert_eq(session.state.age_of(Unit.OWNER_PLAYER), 2)
	assert_true(session.state.world_events.has("age2_ruins"), "se registra el descubrimiento de las ruinas")
	var ruins: Array[ResourceNode] = []
	for node: ResourceNode in session.state.resources.values():
		if node.kind == "ruins":
			ruins.append(node)
	assert_eq(ruins.size(), 6, "seis ruinas")
	for node in ruins:
		assert_true(not session.state.vision.is_explored(node.pos), "solo aparece en terreno aún no explorado")

	var saved: Dictionary = session.state.to_dict()
	var loaded: GameState = GameState.from_dict(saved, session.data)
	assert_true(loaded.world_events.has("age2_ruins"), "el evento queda guardado")
	var count_before: int = loaded.resources.size()
	WorldProgression.apply(loaded, session.data)
	assert_eq(loaded.resources.size(), count_before, "cargar no duplica el descubrimiento")


func test_avanzar_a_edad_moderno_materializa_eventos_deterministas_por_edad() -> void:
	var a := GameSession.new()
	var b := GameSession.new()
	a.new_game(23)
	b.new_game(23)
	a.state.ages["player"] = 6
	b.state.ages["player"] = 6

	WorldProgression.apply(a.state, a.data)
	WorldProgression.apply(b.state, b.data)

	assert_eq(a.state.world_events.size(), 3, "se aplica una vez cada evento de las edades 2 a 6")
	assert_eq(JSON.stringify(a.state.to_dict()), JSON.stringify(b.state.to_dict()), "misma semilla, mismo mundo por edades")


func test_en_la_edad_3_salen_minas_de_oro_normales() -> void:
	var session := GameSession.new()
	session.new_game(23)
	session.state.ages["player"] = 2
	WorldProgression.apply(session.state, session.data)
	var before: Dictionary = session.state.resources.duplicate()

	session.state.ages["player"] = 3
	WorldProgression.apply(session.state, session.data)

	var fresh: Array = session.state.resources.values().filter(func(r: ResourceNode) -> bool: return not before.has(r.id))
	assert_eq(fresh.size(), 6, "seis minas nuevas")
	for r: ResourceNode in fresh:
		assert_eq(r.type, "gold")
		assert_eq(r.kind, "", "sin nombre ni dibujo propios")
		assert_eq(r.remaining, session.data.resource_amount("gold"), "lo mismo que cualquier mina de oro")


func test_las_vetas_de_hierro_guardadas_son_minas_de_oro() -> void:
	var r: ResourceNode = ResourceNode.from_dict({"id": 7, "type": "gold", "pos": [3, 4], "remaining": 640, "kind": "iron_vein"})
	assert_eq(r.kind, "")
	assert_eq(r.remaining, 640, "conserva lo que le quedaba")
