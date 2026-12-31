extends "res://tests/base_test.gd"
## «Crear sin parar»: una tropa por edificio.


func _game() -> GameSession:
	var s := GameSession.new()
	s.new_game(7)
	s.rival_ai_enabled = false
	return s


func _barracks(s: GameSession) -> Building:
	var tc: Building = ScoutExplorer.town_center(s.state, "player")
	var b: Building = Building.from_dict(tc.to_dict())
	b.id = s.state.new_id()
	b.kind = "barracks"
	b.queue.clear()
	s.state.buildings[b.id] = b
	s.state.ages["player"] = 2
	s.state.techs["player"] = ["evolve_spearman"]
	return b


func _troops(s: GameSession, kind: String) -> Array:
	return s.state.units.values().filter(func(u: Unit) -> bool: return u.kind == kind and u.owner == "player")


func _make_room(s: GameSession) -> void:
	for u: Unit in _troops(s, "villager") + _troops(s, "clubman"):
		s.state.units.erase(u.id)


func _run(s: GameSession, turns: int) -> void:
	for i in turns:
		TurnResolver._produce(s.state, s.data, {})


func test_repeat_pays_again_waits_for_resources_and_stops() -> void:
	var s := _game()
	var b := _barracks(s)
	_make_room(s)
	var stocks: Dictionary = s.state.stocks_of("player")
	var cost: Dictionary = Building.queue_cost(s.state, s.data, b, "spearman")
	stocks["food"] = 2 * int(cost["food"])
	stocks["wood"] = 1000
	assert_true(s.toggle_repeat(b.id, "spearman"))
	assert_eq([b.queue.size(), stocks["food"]], [1, int(cost["food"])], "al encenderlo ya se encarga una")
	var turns: int = int(b.queue[0]["remaining"])
	_run(s, turns)
	assert_eq(_troops(s, "spearman").size(), 1)
	assert_eq([b.queue.size(), int(b.queue[0]["remaining"]), stocks["food"]], [1, turns, 0], "se encarga otra y se paga")
	_run(s, turns)
	assert_eq([_troops(s, "spearman").size(), b.queue.size(), b.repeat], [2, 0, "spearman"], "sin comida, espera")
	var copy: Building = Building.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())))
	assert_eq(copy.repeat, "spearman", "se guarda")
	stocks["food"] = int(cost["food"])
	_run(s, 1)
	assert_eq(b.queue.size(), 1, "sigue al haber comida")
	assert_true(s.cancel_queued(b.id, 0))
	assert_eq(b.repeat, "", "al cancelar la última se apaga")
	_run(s, 1)
	assert_true(b.queue.is_empty(), "y no vuelve")


func test_only_one_troop_at_a_time() -> void:
	var s := _game()
	var b := _barracks(s)
	_make_room(s)
	var stocks: Dictionary = s.state.stocks_of("player")
	for t in ["food", "wood", "gold", "stone"]:
		stocks[t] = 5000
	assert_true(s.queue_unit(b.id, "slinger"))
	assert_true(s.toggle_repeat(b.id, "spearman"))
	assert_true(s.toggle_repeat(b.id, "slinger"))
	assert_eq(b.repeat, "slinger", "encenderlo en otra lo cambia")
	assert_eq(b.queue.map(func(q: Dictionary) -> String: return q["unit_kind"]), ["slinger", "spearman"], "la que ya estaba en cola vale")
	_run(s, int(b.queue[0]["remaining"]))
	assert_eq(b.queue.map(func(q: Dictionary) -> String: return q["unit_kind"]), ["spearman", "slinger"])
	_run(s, int(b.queue[0]["remaining"]))
	assert_eq(b.queue.map(func(q: Dictionary) -> String: return q["unit_kind"]), ["slinger"], "la encargada a mano no se repite")
	assert_true(s.toggle_repeat(b.id, "slinger"))
	assert_eq([b.repeat, b.queue.size()], ["", 1], "apagarlo no toca la cola")
	assert_true(not s.toggle_repeat(b.id, "villager"), "el cuartel no hace aldeanos")
	assert_true(not s.toggle_repeat(b.id, "clubman"), "ya hay una mejor")


## Las partidas guardadas antes tenían un sí o no para todo el edificio.
func test_old_saves_keep_repeating() -> void:
	var b := _barracks(_game())
	var d: Dictionary = b.to_dict()
	d["repeat"] = true
	d["waiting"] = ["spearman"]
	assert_eq(Building.from_dict(d).repeat, "spearman")
	d["waiting"] = []
	assert_eq(Building.from_dict(d).repeat, "")


func test_the_portrait_shows_it_and_works_without_resources() -> void:
	var s := _game()
	var b := _barracks(s)
	for t in ["food", "wood", "gold", "stone"]:
		s.state.stocks_of("player")[t] = 0
	assert_true(s.toggle_repeat(b.id, "spearman"), "sin recursos también se enciende")
	var list: Array[Dictionary] = OrderList.for_selection(s.state, s.data, [] as Array[int], b.id, false)
	var on: Dictionary = {}
	for e in list:
		if e.has("repeat"):
			on[e["id"]] = [e["repeat"], e["active"], e["enabled"]]
	assert_eq(on, {"train:slinger": [false, false, false], "train:spearman": [true, true, false]})
	var grid := OrderGrid.new()
	grid.show_orders(list)
	var asked: Array[String] = []
	grid.order_pressed.connect(func(id: String) -> void: asked.append(id))
	for c: OrderButton in grid.get_children():
		if c.order_id == "train:slinger":
			c._repeat.pressed.emit()
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_RIGHT
			click.pressed = true
			c._gui_input(click)
	assert_eq(asked, ["repeat:slinger", "repeat:slinger"] as Array[String], "la flecha y el clic derecho")
	grid.free()


func test_toggle_repeat_travels_over_the_net() -> void:
	var s := _game()
	var b := _barracks(s)
	var orders := OrderLog.from_variant([{"f": "toggle_repeat", "a": [b.id, "spearman"]}])
	assert_eq(orders.apply(s, "player"), 1)
	assert_eq(b.repeat, "spearman")
