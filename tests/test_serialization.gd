extends "res://tests/base_test.gd"


func _sample() -> GameState:
	var data := GameData.new()
	data.load_all()
	var s := GameState.new()
	s.turn = 7
	s.seed = 12345
	s.map = GameMap.create(8, 8)
	s.map.set_terrain(Vector2i(0, 7), GameMap.TERRAIN_WATER)
	s.stocks = {"food": 210, "wood": 190, "gold": 200, "stone": 5}
	var b := Building.new()
	b.id = s.new_id()
	b.origin = Vector2i(2, 2)
	s.buildings[b.id] = b
	var r := ResourceNode.new()
	r.id = s.new_id()
	r.type = "gold"
	r.pos = Vector2i(6, 6)
	r.remaining = 650
	s.resources[r.id] = r
	var u := Unit.create(s.new_id(), "villager", Vector2i(1, 1), data)
	u.carry_type = "gold"
	u.carry_amount = 3
	u.state = Unit.State.MOVING_TO_TARGET
	u.path = [Vector2(2.5, 1.5), Vector2(3.5, 1.5)] as Array[Vector2]
	var o := Order.new()
	o.type = Order.TYPE_GATHER
	o.target_resource_id = r.id
	o.target_pos = r.pos
	o.status = Order.STATUS_IN_PROGRESS
	u.order = o
	s.units[u.id] = u
	var idle := Unit.create(s.new_id(), "villager", Vector2i(1, 2), data)
	s.units[idle.id] = idle
	s.rebuild_occupancy()
	ensure_vision(s)
	return s


func test_roundtrip_identical() -> void:
	var s := _sample()
	var d: Dictionary = s.to_dict()
	var copy := GameState.from_dict(d)
	assert_eq(copy.to_dict(), d)


func test_roundtrip_through_json() -> void:
	var s := _sample()
	var json: String = JSON.stringify(s.to_dict())
	var copy := GameState.from_dict(JSON.parse_string(json))
	assert_eq(JSON.stringify(copy.to_dict()), json)


func test_occupancy_rebuilt() -> void:
	var copy := GameState.from_dict(_sample().to_dict())
	assert_true(not copy.map.is_walkable(Vector2i(3, 3)), "centro urbano bloquea")
	assert_true(not copy.map.is_walkable(Vector2i(6, 6)), "recurso bloquea")
	assert_true(not copy.map.is_walkable(Vector2i(0, 7)), "agua bloquea")
	assert_true(copy.map.is_walkable(Vector2i(0, 0)))
	assert_true(not copy.map.is_walkable(Vector2i(-1, 0)))


func test_building_adjacency() -> void:
	var b := Building.new()
	b.origin = Vector2i(10, 10)
	assert_eq(b.adjacent_cells().size(), 16)
	assert_true(b.is_adjacent(Vector2i(9, 9)))
	assert_true(not b.is_adjacent(Vector2i(11, 11)))
	assert_true(not b.is_adjacent(Vector2i(8, 10)))


func test_new_game_session() -> void:
	var session := GameSession.new()
	var got: Array[int] = []
	session.turn_started.connect(func(t: int) -> void: got.append(t))
	session.new_game(5)
	assert_eq(got, [1] as Array[int], "turn_started(1)")
	assert_eq(session.state.turn, 1)
	ensure_vision(session.state)
	var copy := GameState.from_dict(session.state.to_dict())
	assert_eq(copy.to_dict(), session.state.to_dict(), "partida generada serializable")


func test_building_queue_rally_roundtrip() -> void:
	var b := Building.new()
	b.id = 3
	b.queue = [{"unit_kind": "villager", "cost": {"food": 50}, "remaining": 2},
		{"unit_kind": "villager", "cost": {"food": 50}, "remaining": 1}] as Array[Dictionary]
	b.rally = {"pos": [4, 5], "resource_id": 9, "resource_type": "wood"}
	var d: Dictionary = b.to_dict()
	assert_eq(Building.from_dict(d).to_dict(), d)
	var via_json: Dictionary = JSON.parse_string(JSON.stringify(d))
	var copy := Building.from_dict(via_json)
	assert_eq(copy.queue, b.queue, "cola tras JSON")
	assert_eq(copy.rally, b.rally, "rally tras JSON")


func test_building_legacy_dict_defaults() -> void:
	var legacy := {"id": 1, "kind": "town_center", "origin": [2, 2], "size": [3, 3]}
	var b := Building.from_dict(legacy)
	assert_eq(b.queue.size(), 0)
	assert_eq(b.rally, {})
	assert_eq(b.complete, true)
	assert_eq(b.effort, 0)
	assert_eq(b.progress, 0)


func test_building_construction_fields_roundtrip() -> void:
	var b := Building.new()
	b.id = 4
	b.kind = "house"
	b.effort = 6
	b.progress = 2
	b.complete = false
	var d: Dictionary = b.to_dict()
	var copy := Building.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(copy.effort, 6)
	assert_eq(copy.progress, 2)
	assert_eq(copy.complete, false)
	assert_eq(copy.to_dict(), d)


func test_camps_and_sites_roundtrip() -> void:
	var data := GameData.new()
	data.load_all()
	var s := _sample()
	var n: int = 0
	for kind in ["lumber_camp", "mill", "mining_camp"]:
		var b := Building.new()
		b.id = s.new_id()
		b.kind = kind
		b.size = Vector2i(2, 2)
		b.origin = Vector2i(10 + 3 * n, 10)
		n += 1
		b.complete = kind != "mill"
		if not b.complete:
			b.effort = 4
			b.progress = 1
		s.buildings[b.id] = b
	ensure_vision(s)
	var d: Dictionary = s.to_dict()
	assert_eq(GameState.from_dict(d).to_dict(), d, "ida y vuelta")
	var json: String = JSON.stringify(d)
	assert_eq(JSON.stringify(GameState.from_dict(JSON.parse_string(json)).to_dict()), json, "tras JSON")


func test_unit_continuous_roundtrip() -> void:
	var data := GameData.new()
	data.load_all()
	var u := Unit.create(1, "villager", Vector2i(3, 4), data)
	assert_eq(u.pos, Vector2(3.5, 4.5), "nace en el centro de la casilla")
	assert_eq(u.cell(), Vector2i(3, 4))
	u.pos = Unit.round_pos(Vector2(3.123456, 4.987654))
	assert_eq(u.pos, Vector2(3.123, 4.988), "redondeo a 1/1000")
	u.path = [Vector2(5.25, 4.5), Vector2(6.5, 7.125)] as Array[Vector2]
	var copy := Unit.from_dict(JSON.parse_string(JSON.stringify(u.to_dict())))
	assert_eq(copy.pos, u.pos)
	assert_eq(copy.path, u.path)
	assert_eq(copy.radius, 0.2)
	assert_eq(copy.reach, 0.6)


## T033 (FR-018, garantía 4): guardar a mitad de camino conserva `pos`, `path` y `target_pos`
## exactos y el turno siguiente es idéntico al de la partida sin guardar.
func test_save_mid_route_resumes_identically() -> void:
	var s := GameSession.new()
	s.data = GameData.new()
	assert_true(s.data.load_all())
	s.state = GameState.new()
	s.state.map = GameMap.create(40, 40)
	var u := Unit.create(s.state.new_id(), "villager", Vector2i(3, 3), s.data)
	s.state.units[u.id] = u
	s.state.rebuild_occupancy()
	s.order_move([u.id], Vector2i(30, 25))
	s.end_turn()
	assert_true(not u.path.is_empty(), "sigue de camino")
	var json: String = JSON.stringify(s.state.to_dict())
	var copy: GameState = GameState.from_dict(JSON.parse_string(json))
	var cu: Unit = copy.units[u.id]
	assert_eq(cu.pos, u.pos, "pos exacta")
	assert_eq(cu.path, u.path, "ruta exacta")
	assert_eq(cu.order.target_pos, u.order.target_pos, "destino exacto")
	TurnResolver.resolve(s.state, s.data)
	TurnResolver.resolve(copy, s.data)
	assert_eq(JSON.stringify(copy.to_dict()["units"]), JSON.stringify(s.state.to_dict()["units"]), "mismo turno siguiente")
	assert_eq(copy.turn, s.state.turn)


func test_migrates_v1_save() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(_sample().to_dict()))
	assert_eq(int(d["version"]), GameState.SAVE_VERSION)
	# Reconstruye un guardado v1: casillas enteras, sin versión ni radio.
	d.erase("version")
	for u: Dictionary in d["units"]:
		u["pos"] = [1, 1]
		u["path"] = [[2, 1]]
		u.erase("radius")
		u.erase("reach")
		if u["order"] != null:
			u["order"]["type"] = "move"
			u["order"]["target_pos"] = [5, 6]
	var loaded := GameState.from_dict(d)
	assert_eq(loaded.units.size(), 2)
	for u: Unit in loaded.units.values():
		assert_eq(u.pos, Vector2(1.5, 1.5), "centro de la casilla")
		assert_true(u.path.is_empty(), "la ruta se recalcula")
		assert_eq(u.radius, 0.2, "valor por defecto")
		if u.order != null:
			assert_eq(u.order.target_pos, Vector2(5.5, 6.5))
	var again: Dictionary = loaded.to_dict()
	assert_eq(int(again["version"]), GameState.SAVE_VERSION)


func test_build_order_roundtrip_and_legacy() -> void:
	var o := Order.new()
	o.type = Order.TYPE_BUILD
	o.target_building_id = 8
	var copy := Order.from_dict(JSON.parse_string(JSON.stringify(o.to_dict())))
	assert_eq(copy.type, "build")
	assert_eq(copy.target_building_id, 8)
	var old := Order.from_dict({"type": "move", "target_pos": [1, 1], "target_resource_id": -1, "status": "pending"})
	assert_eq(old.target_building_id, -1)
