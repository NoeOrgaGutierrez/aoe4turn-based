extends "res://tests/base_test.gd"
## Parte 4 de #182: órdenes disponibles de la selección (botones, coste, motivo de desactivado) y textos de `data/`.


func _session() -> GameSession:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all(), "datos cargados")
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	s.state.stocks = {"food": 500, "wood": 500, "gold": 0, "stone": 0}
	return s


func _unit(s: GameSession, kind: String) -> int:
	var u: Unit = Unit.create(s.state.new_id(), kind, Vector2i(5, 5), s.data)
	s.state.units[u.id] = u
	return u.id


func _building(s: GameSession, kind: String, complete: bool = true) -> Building:
	var b := Building.new()
	b.id = s.state.new_id()
	b.kind = kind
	b.complete = complete
	s.state.buildings[b.id] = b
	return b


func _orders(s: GameSession, ids: Array[int], building: int = -1, resolving: bool = false) -> Array[Dictionary]:
	return OrderList.for_selection(s.state, s.data, ids, building, resolving)


func _menu(s: GameSession, resolving: bool = false) -> Array[Dictionary]:
	return OrderList.build_menu(s.state, s.data, resolving)


func _find(list: Array[Dictionary], id: String) -> Dictionary:
	for e in list:
		if e["id"] == id:
			return e
	return {}


func test_empty_selection_has_no_orders() -> void:
	var s := _session()
	assert_eq(_orders(s, [] as Array[int]).size(), 0)


func test_only_villagers_get_the_build_menu() -> void:
	var s := _session()
	var worker := _unit(s, "villager")
	var troop := _unit(s, "clubman")
	assert_true(not _find(_orders(s, [worker] as Array[int]), "build:house").is_empty())
	assert_true(not _find(_orders(s, [worker] as Array[int]), "advance_age").is_empty(), "el monumento lo hacen ellos")
	for ids: Array[int] in [[troop] as Array[int], [worker, troop] as Array[int]]:
		assert_true(_find(_orders(s, ids), "build:house").is_empty())
		assert_true(_find(_orders(s, ids), "advance_age").is_empty())


func test_build_menu_has_every_buildable() -> void:
	var s := _session()
	s.state.ages["player"] = s.data.age_count()
	var list := _menu(s)
	assert_eq(list.size(), s.data.buildable_kinds().size())
	for k in s.data.buildable_kinds():
		assert_true(not _find(list, "build:" + k).is_empty(), "construir " + k)


func test_scout_moves_and_explores() -> void:
	var s := _session()
	var list := _orders(s, [_unit(s, "scout")] as Array[int])
	assert_eq(list.size(), 4, "mover, explorar, guardia y descanso")
	assert_eq(list[0]["id"], "move")
	assert_eq(list[1]["id"], "explore")
	assert_eq(list[1]["icon"], "ui/explore")
	assert_true(String(list[1]["description"]) != "", "con descripción emergente")
	assert_true(list[1]["enabled"], "activo")
	assert_true(not _orders(s, [_unit(s, "scout")] as Array[int], -1, true)[1]["enabled"], "desactivado al resolver")


func test_explore_not_offered_without_scout() -> void:
	var s := _session()
	assert_true(_find(_menu(s), "explore").is_empty())
	var tc := _building(s, "town_center")
	assert_true(_find(_orders(s, [] as Array[int], tc.id), "explore").is_empty())


func test_build_disabled_without_resources_with_reason_and_missing() -> void:
	var s := _session()
	s.state.stocks["wood"] = 10
	var e := _find(_menu(s), "build:house")
	assert_true(not e["enabled"], "sin madera no se puede")
	assert_eq(e["reason"], OrderList.REASONS["no_resources"])
	assert_eq(e["missing"], ["wood"] as Array[String])
	assert_eq(e["cost"], {"wood": 50})
	s.state.stocks["wood"] = 50
	e = _find(_menu(s), "build:house")
	assert_true(e["enabled"], "con 50 madera sí")
	assert_eq(e["reason"], "")
	assert_true(String(e["description"]) != "", "la descripción sale de data/")


func test_later_ages_are_not_shown() -> void:
	var s := _session()
	s.state.stocks["wood"] = 50
	s.state.stocks["stone"] = 125
	assert_true(_find(_menu(s), "build:tower").is_empty(), "un edificio de otra edad")
	var units: Array[Dictionary] = _orders(s, [] as Array[int], _building(s, "barracks").id)
	for kind: String in s.data.buildings["barracks"]["produces"]:
		assert_eq(not _find(units, "train:" + kind).is_empty(), s.data.kind_age(kind) <= 1 and s.data.available_to(kind, ""), kind)
	s.state.ages["player"] = 3
	var e := _find(_menu(s), "build:tower")
	assert_true(e["enabled"])


func test_orders_disabled_while_resolving() -> void:
	var s := _session()
	var list := _menu(s, true)
	assert_true(not list[0]["enabled"])
	assert_eq(list[0]["reason"], OrderList.REASONS["resolving"])


func test_town_center_train_rally_and_queue() -> void:
	var s := _session()
	var tc := _building(s, "town_center")
	s.state.stocks["food"] = 200
	var list := _orders(s, [] as Array[int], tc.id)
	assert_eq(list[0]["id"], "train:villager")
	assert_true(list[0]["enabled"])
	assert_eq(list[0]["cost"], {"food": 200})
	assert_eq(list[1]["id"], "train:scout")
	assert_true(list[1]["enabled"])
	assert_eq(list[1]["cost"], {"food": 80})
	assert_true(_find(list, "advance_age").is_empty(), "avanzar de era está en «Construir»")
	assert_eq(list[2]["id"], "research:baskets")
	assert_eq(list[2]["name"], "Cestas")
	assert_eq(list[3]["id"], "rally")
	assert_true(String(list[3]["description"]).contains("Clic derecho"), "indica cómo fijarlo")
	tc.rally = {"pos": [3, 4], "resource_id": -1, "resource_type": ""}
	assert_true(String(_find(_orders(s, [] as Array[int], tc.id), "rally")["description"]).contains("(3, 4)"))
	tc.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	tc.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	list = _orders(s, [] as Array[int], tc.id)
	assert_eq(list[4]["id"], "repeat")
	assert_eq(list[5]["id"], "shelter:1")
	assert_eq(list[6]["id"], "demolish")
	assert_eq(list.size(), 7, "los encargos no se mezclan con las acciones")
	var queued: Array[Dictionary] = OrderList.queue_of(s.state, s.data, tc.id, false, "player")
	assert_eq(queued.size(), 2)
	assert_eq(queued[1]["id"], "queue:1")
	assert_eq([queued[0]["turns"], queued[1]["turns"]], [2, 4], "el segundo espera al primero")
	assert_true(queued[0]["enabled"], "cancelar encargo")
	assert_true(not queued[0].has("hotkey"), "no quita teclas a las acciones")
	assert_true(OrderList.queue_of(s.state, s.data, tc.id, false, "rival").is_empty(), "la cola ajena no se ve")


func test_advance_age_is_one_button_in_the_build_menu() -> void:
	var s := _session()
	s.state.civs["player"] = "inglaterra"
	s.state.stocks = {"food": 150, "wood": 75, "gold": 0, "stone": 0}
	var entry: Dictionary = _menu(s)[0]
	assert_eq(entry["id"], "advance_age", "el primero de «Construir»")
	assert_eq(entry["name"], "Avanzar de era")
	assert_eq(entry["cost"], {"food": 150, "wood": 75})
	assert_true(String(entry["description"]).contains("Edad del Bronce"), "dice a qué edad se pasa")
	assert_true(entry["enabled"] and entry["active"], "encendido: se puede pagar")
	assert_true(_menu(s).all(func(e: Dictionary) -> bool: return not String(e["id"]).begins_with("build:monument")),
		"los monumentos se eligen en la ventana")
	assert_true(not _menu(s, true)[0]["enabled"], "resolviendo el turno no se abre")
	s.state.stocks["food"] = 149
	entry = _menu(s)[0]
	assert_true(entry["enabled"] and not entry["active"], "sin recursos se abre para mirar, apagado")
	assert_eq(entry["reason"], "Faltan recursos")
	assert_eq(entry["missing"], ["food"] as Array[String])
	s.state.stocks["food"] = 150
	var site := _building(s, "house", false)
	site.kind = "monument"
	site.monument_age = 2
	entry = _menu(s)[0]
	assert_true(not entry["enabled"], "con un monumento en obras no se abre")
	assert_eq(entry["reason"], "Ya tienes un monumento en obras")
	s.state.ages["player"] = 6
	assert_true(_find(_menu(s), "advance_age").is_empty(), "no hay más edades")


func test_monument_window_only_builds_when_affordable() -> void:
	var s := _session()
	s.state.civs["player"] = "inglaterra"
	for food: int in [149, 150]:
		s.state.stocks = {"food": food, "wood": 75, "gold": 0, "stone": 0}
		var panel := MonumentPanel.new(s.state, s.data, "player", null, func(_key: String) -> Texture2D: return null)
		for advantage in ["graneros", "vigias"]:
			var b := panel.find_child("Monumento_" + advantage, true, false) as Button
			assert_eq(b.disabled, food < 150, advantage)
		panel.free()


func test_train_disabled_reasons() -> void:
	var s := _session()
	var tc := _building(s, "town_center")
	s.state.stocks["food"] = 10
	var e := _find(_orders(s, [] as Array[int], tc.id), "train:villager")
	assert_true(not e["enabled"])
	assert_eq(e["reason"], OrderList.REASONS["no_resources"])
	assert_eq(e["missing"], ["food"] as Array[String])
	s.state.stocks["food"] = 500
	for i in s.data.queue_capacity("town_center"):
		tc.queue.append({"unit_kind": "villager", "cost": {}, "remaining": 2})
	e = _find(_orders(s, [] as Array[int], tc.id), "train:villager")
	assert_eq(e["reason"], OrderList.REASONS["queue_full"])
	tc.queue.clear()
	e = _find(_orders(s, [] as Array[int], tc.id), "train:villager")
	assert_true(e["enabled"] or e["reason"] == OrderList.REASONS["population_cap"], "motivo válido")
	e = _find(_orders(s, [] as Array[int], tc.id, true), "train:villager")
	assert_eq(e["reason"], OrderList.REASONS["resolving"])


func test_site_only_offers_cancel() -> void:
	var s := _session()
	var site := _building(s, "house", false)
	site.effort = 6
	var list := _orders(s, [] as Array[int], site.id)
	assert_eq(list.size(), 1)
	assert_eq(list[0]["id"], "cancel_site")
	assert_true(String(list[0]["description"]).contains("devuelve"), "reembolso sin progreso")
	site.progress = 2
	assert_true(not String(_orders(s, [] as Array[int], site.id)[0]["description"]).contains("sin empezar"))


func test_finished_house_can_only_be_demolished() -> void:
	var s := _session()
	assert_eq(_orders(s, [] as Array[int], _building(s, "house").id).map(func(e: Dictionary) -> String: return e["id"]), ["demolish"])


func test_every_order_icon_exists_in_catalog() -> void:
	var art := ArtCatalog.load_default()
	var s := _session()
	for id in s.data.orders:
		var icon: String = String(s.data.orders[id].get("icon", ""))
		assert_true(icon == "" or art.has_entry(icon), "icono de " + id)
	for k in s.data.buildable_kinds():
		assert_true(art.has_entry("ui/" + k), "icono de " + k)
	for k in s.data.units:
		assert_true(art.has_entry("ui/" + k) or String(s.data.units[k].get("icon", "")) == "" , "icono de " + k)
		assert_true(s.data.description(k) != "", "descripción de " + k)
	for k in s.data.buildings:
		assert_true(s.data.description(k) != "", "descripción de " + k)


func test_cursor_art_in_catalog() -> void:
	var art := ArtCatalog.load_default()
	for k in ["ui/cursor", "ui/cursor_wait"]:
		assert_true(art.has_entry(k), k)
		assert_eq(Vector2i(art.get_entry(k)["frame_size"][0], art.get_entry(k)["frame_size"][1]), Vector2i(32, 32))


func test_grid_reuses_buttons_when_ids_same() -> void:
	var s := _session()
	var list := _menu(s)
	var grid := OrderGrid.new()
	grid.show_orders(list)
	var first: Node = grid.get_child(0)
	assert_eq(grid.get_child_count(), list.size())
	grid.show_orders(list)
	assert_true(grid.get_child(0) == first, "mismos botones")
	grid.show_orders(_orders(s, [_unit(s, "scout")] as Array[int]))
	assert_eq(grid.get_child_count(), 4)
	grid.show_orders([] as Array[Dictionary])
	assert_true(not grid.visible, "sin órdenes se oculta")
	grid.free()


## #205: el botón de exploración va activado solo si algún explorador seleccionado tiene la orden.
func test_explore_button_active_state() -> void:
	var s := _session()
	var scout := _unit(s, "scout")
	var ids: Array[int] = [scout]
	assert_true(not bool(_find(_orders(s, ids), "explore")["active"]), "sin orden: desactivado")
	var o := Order.new()
	o.type = Order.TYPE_EXPLORE
	s.state.units[scout].order = o
	assert_true(bool(_find(_orders(s, ids), "explore")["active"]), "con exploración: activado")
	var m := Order.new()
	m.type = Order.TYPE_MOVE
	s.state.units[scout].order = m
	assert_true(not bool(_find(_orders(s, ids), "explore")["active"]), "otra orden la cancela: desactivado")
	assert_true(not bool(_find(_orders(s, ids), "move")["active"]), "mover nunca activo")
	var grid := OrderGrid.new()
	s.state.units[scout].order = o
	grid.show_orders(_orders(s, ids))
	assert_true((grid.get_child(1) as OrderButton).has_theme_stylebox_override("normal"), "aspecto activado")
	s.state.units[scout].order = null
	grid.show_orders(_orders(s, ids))
	assert_true(not (grid.get_child(1) as OrderButton).has_theme_stylebox_override("normal"), "aspecto normal")
	grid.free()


## Los botones emiten su id (salvo el punto de reunión, que solo informa) y el cuadro emergente se construye.
func test_grid_emits_ids_and_tooltip_builds() -> void:
	var s := _session()
	var tc := _building(s, "town_center")
	tc.queue.append({"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2})
	var grid := OrderGrid.new()
	grid.show_orders(_orders(s, [] as Array[int], tc.id))
	var emitted: Array[String] = []
	grid.order_pressed.connect(func(id: String) -> void: emitted.append(id))
	for c in grid.get_children():
		(c as OrderButton).pressed.emit()
	assert_eq(emitted, ["train:villager", "train:scout", "research:baskets", "repeat", "shelter:1", "demolish"] as Array[String],
		"el punto de reunión no emite")
	var btn := grid.get_child(0) as OrderButton
	assert_true(btn.tooltip_text.ends_with("[A]"), "el tooltip muestra el atajo calculado desde los datos")
	emitted.clear()
	assert_true(grid.activate_hotkey("a"), "el atajo activa la orden habilitada")
	assert_eq(emitted, ["train:villager"] as Array[String])
	var tip: Control = btn._make_custom_tooltip("") as Control
	assert_true(tip != null, "cuadro emergente")
	tip.free()
	grid.free()


func test_hotkeys_are_unique_within_the_order_grid() -> void:
	var entries: Array[Dictionary] = [
		{"name": "Mover"},
		{"name": "Muralla"},
		{"name": "Madera"},
	]
	OrderList.with_hotkeys(entries)
	var keys: Array[String] = []
	for entry in entries:
		keys.append(String(entry["hotkey"]))
	assert_eq(keys, ["m", "u", "a"] as Array[String])


func test_buildings_offer_research_with_data_cost_icon_and_tooltip() -> void:
	var s := _session()
	s.state.ages["player"] = 6
	var art := ArtCatalog.load_default()
	for tech_id in s.data.tech_ids():
		var building := _building(s, s.data.tech_building(tech_id))
		if s.data.tech_unit(tech_id) != "": # de una línea solo se ofrece el paso siguiente
			s.state.techs["player"] = [s.data.tech_requires(tech_id)]
		var entry: Dictionary = _find(_orders(s, [] as Array[int], building.id), "research:" + tech_id)
		assert_true(not entry.is_empty(), "se ofrece %s" % tech_id)
		assert_eq(entry["name"], s.data.tech_name(tech_id))
		assert_eq(entry["icon"], s.data.tech_icon(tech_id))
		assert_true(art.has_entry(String(entry["icon"])), "icono de %s" % tech_id)
		assert_eq(entry["cost"], s.data.tech_cost(tech_id))
		assert_true(String(entry["description"]).contains(s.data.tech_description(tech_id)))
		assert_eq(int(entry["takes"]), s.data.tech_turns(tech_id))


func test_research_orders_show_age_prerequisite_and_accept_the_order() -> void:
	var s := _session()
	var lumber_camp := _building(s, "lumber_camp")
	s.state.stocks = {"food": 500, "wood": 500, "gold": 500, "stone": 500}
	var locked: Dictionary = _find(_orders(s, [] as Array[int], lumber_camp.id), "research:wood_saw")
	assert_true(not locked["enabled"])
	assert_eq(locked["reason"], "Requiere Edad del Hierro")

	s.state.ages["player"] = 3
	s.state.techs["player"].append("wood_axes")
	var available: Dictionary = _find(_orders(s, [] as Array[int], lumber_camp.id), "research:wood_saw")
	assert_true(available["enabled"], str(available))
	var grid := OrderGrid.new()
	grid.show_orders(_orders(s, [] as Array[int], lumber_camp.id))
	var emitted: Array[String] = []
	grid.order_pressed.connect(func(id: String) -> void: emitted.append(id))
	assert_true(grid.activate_hotkey(String(available["hotkey"])))
	assert_eq(emitted, ["research:wood_saw"] as Array[String])
	assert_true(s.research_tech(lumber_camp.id, "wood_saw"))
	assert_eq(lumber_camp.queue[0]["tech"], "wood_saw")
	assert_eq(s.state.stocks["wood"], 300)
	var queued: Dictionary = OrderList.queue_of(s.state, s.data, lumber_camp.id, false, "player")[0]
	assert_eq(queued["name"], "Sierra")
	assert_eq(queued["icon"], s.data.tech_icon("wood_saw"))
	grid.free()
