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


func test_avanzar_edad_paga_encola_y_aplica_al_completar() -> void:
	var data := _data()
	var state := GameState.new()
	state.stocks = {"food": 1000, "wood": 1000, "gold": 1000, "stone": 1000}
	var town_center := _building(state, data, "town_center")
	_building(state, data, "lumber_camp")
	_building(state, data, "barracks")

	assert_eq(Progress.can_advance(state, data, town_center), "")
	assert_true(Progress.advance_age(state, data, town_center))
	assert_eq(state.stocks["food"], 850)
	assert_eq(state.stocks["wood"], 925)
	assert_eq(town_center.queue[0]["age"], 2)
	assert_eq(town_center.queue[0]["remaining"], data.age_turns(2))

	var events: Array[Dictionary] = Progress.complete(state, data, town_center, town_center.queue.pop_front())
	assert_eq(state.age_of(Unit.OWNER_PLAYER), 2)
	assert_eq(events.size(), 1)
	assert_eq(events[0]["type"], "age_advanced")
	assert_eq(Progress.can_advance(state, data, town_center), "requirements")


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
	assert_eq(military.unit_stat("clubman", "armor", data.armor("clubman")), data.armor("clubman") + 2)
	assert_eq(military.unit_stat("fighter", "armor", data.armor("fighter")), data.armor("fighter"),
		"las mejoras de armadura no afectan a unidades aéreas")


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
	town_center.queue.append({"age": 2, "cost": {}, "remaining": 1})

	TurnResolver.resolve(session.state, session.data)

	assert_eq(session.state.age_of(Unit.OWNER_PLAYER), 2)
	assert_true(session.state.world_events.has("age2_ruins"), "se registra el descubrimiento de las ruinas")
	var ruins: Array[ResourceNode] = []
	for node: ResourceNode in session.state.resources.values():
		if node.kind == "ruins":
			ruins.append(node)
	assert_eq(ruins.size(), 6, "tres pares equilibrados de ruinas")
	for node in ruins:
		assert_eq(session.state.resources.values().filter(func(other: ResourceNode) -> bool:
			return other.kind == "ruins" and other.pos == MapGenerator.mirror(node.pos,
				Vector2i(session.state.map.width, session.state.map.height))).size(), 1, "ruina con espejo")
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

	assert_eq(a.state.world_events.size(), 6, "se aplica una vez cada evento de las edades 2 a 6")
	assert_eq(JSON.stringify(a.state.to_dict()), JSON.stringify(b.state.to_dict()), "misma semilla, mismo mundo por edades")
	var neutral_kinds: Dictionary = {}
	for unit: Unit in a.state.units.values():
		if unit.owner == Unit.OWNER_NEUTRAL and ["swordsman", "rifleman", "tank"].has(unit.kind):
			neutral_kinds[unit.kind] = true
	assert_true(neutral_kinds.has("swordsman"), "la edad de hierro refuerza el mundo")
	assert_true(neutral_kinds.has("rifleman"), "la edad industrial añade fusileros")
	assert_true(neutral_kinds.has("tank"), "la edad moderna añade tanques")
