extends "res://tests/base_test.gd"
## Núcleo de Vision (spec 007): radio, recorte, memoria y serialización.


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "load_all: %s" % str(d.errors))
	return d


func _empty_state(w: int = 20, h: int = 20) -> GameState:
	var s := GameState.new()
	s.map = GameMap.create(w, h)
	s.vision = Vision.create(w, h)
	return s


func _add_unit(s: GameState, d: GameData, kind: String, at: Vector2i) -> Unit:
	var u := Unit.create(s.new_id(), kind, at, d)
	s.units[u.id] = u
	return u


func test_circular_radius() -> void:
	var d := _data()
	var s := _empty_state()
	_add_unit(s, d, "villager", Vector2i(10, 10)) # radio 4
	s.vision.update(s, d)
	assert_true(s.vision.is_visible(Vector2i(10, 10)))
	assert_true(s.vision.is_visible(Vector2i(14, 10)), "borde cardinal")
	assert_true(s.vision.is_visible(Vector2i(12, 13)), "4+9=13 <= 16")
	assert_true(not s.vision.is_visible(Vector2i(14, 12)), "16+4=20 > 16: esquina fuera")
	assert_true(not s.vision.is_visible(Vector2i(15, 10)))
	assert_eq(s.vision.cell_state(Vector2i(10, 10)), Vision.VISIBLE)
	assert_eq(s.vision.cell_state(Vector2i(0, 0)), Vision.UNSEEN)


func test_clipped_at_map_edge() -> void:
	var d := _data()
	var s := _empty_state()
	_add_unit(s, d, "scout", Vector2i(0, 0))
	s.vision.update(s, d)
	assert_true(s.vision.is_visible(Vector2i(8, 0)))
	assert_true(not s.vision.is_visible(Vector2i(-1, 0)))
	assert_eq(s.vision.cell_state(Vector2i(-1, -1)), Vision.UNSEEN)


func test_explored_is_monotonic_and_visible_subset() -> void:
	var d := _data()
	var s := _empty_state()
	var u := _add_unit(s, d, "villager", Vector2i(3, 3))
	s.vision.update(s, d)
	u.set_cell(Vector2i(15, 15))
	s.vision.update(s, d)
	assert_eq(s.vision.cell_state(Vector2i(3, 3)), Vision.EXPLORED)
	assert_eq(s.vision.cell_state(Vector2i(15, 15)), Vision.VISIBLE)
	for i in s.vision.visible.size():
		assert_true(s.vision.visible[i] <= s.vision.explored[i], "visible ⊆ explored")


func test_building_radius_from_nearest_footprint_cell() -> void:
	var d := _data()
	var s := _empty_state(30, 30)
	var tc := Building.new()
	tc.id = s.new_id()
	tc.kind = "town_center"
	tc.size = Vector2i(3, 3)
	tc.origin = Vector2i(10, 10)
	s.buildings[tc.id] = tc
	s.vision.update(s, d)
	assert_true(s.vision.is_visible(Vector2i(20, 11)), "8 desde la columna 12")
	assert_true(not s.vision.is_visible(Vector2i(21, 11)))
	assert_true(s.vision.is_visible(Vector2i(2, 11)))
	assert_true(s.vision.footprint_explored(tc.origin, tc.size))
	assert_true(not s.vision.footprint_explored(Vector2i(25, 25), Vector2i(3, 3)))


func test_construction_site_uses_site_vision() -> void:
	var d := _data()
	var s := _empty_state()
	var h := Building.new()
	h.id = s.new_id()
	h.kind = "house"
	h.size = Vector2i(2, 2)
	h.origin = Vector2i(10, 10)
	h.complete = false
	s.buildings[h.id] = h
	s.vision.update(s, d)
	assert_true(s.vision.is_visible(Vector2i(13, 10)), "1 + site_vision 2")
	assert_true(not s.vision.is_visible(Vector2i(14, 10)))
	h.complete = true
	s.vision.update(s, d)
	assert_true(s.vision.is_visible(Vector2i(14, 10)), "terminada: radio 3")


func test_memory_snapshot_and_removal() -> void:
	var d := _data()
	var s := _empty_state()
	var u := _add_unit(s, d, "villager", Vector2i(5, 5))
	var r := ResourceNode.new()
	r.id = s.new_id()
	r.type = "wood"
	r.pos = Vector2i(6, 5)
	r.remaining = 100
	s.resources[r.id] = r
	s.vision.update(s, d)
	assert_true(s.vision.knows_resource(r.id))
	# Se aleja: el recurso cambia fuera de la vista y la memoria conserva lo último visto.
	u.set_cell(Vector2i(19, 19))
	r.remaining = 40
	s.vision.update(s, d)
	assert_eq(s.vision.seen_resources[r.id]["remaining"], 100)
	# Desaparece estando fuera de la vista: se recuerda.
	s.resources.erase(r.id)
	s.vision.update(s, d)
	assert_true(s.vision.knows_resource(r.id))
	# Vuelve a verlo desaparecido: se borra.
	u.set_cell(Vector2i(5, 5))
	s.vision.update(s, d)
	assert_true(not s.vision.knows_resource(r.id))


func test_vision_roundtrip() -> void:
	var d := _data()
	var s := _empty_state()
	_add_unit(s, d, "villager", Vector2i(5, 5))
	var r := ResourceNode.new()
	r.id = s.new_id()
	r.type = "gold"
	r.pos = Vector2i(7, 5)
	r.remaining = 800
	s.resources[r.id] = r
	s.vision.update(s, d)
	var dict: Dictionary = s.vision.to_dict()
	var json: String = JSON.stringify(dict)
	var back: Vision = Vision.from_dict(JSON.parse_string(json))
	assert_eq(back.explored, s.vision.explored)
	assert_eq(back.seen_resources, s.vision.seen_resources)
	assert_eq(JSON.stringify(back.to_dict()), json)


func test_state_roundtrip_recomputes_visible() -> void:
	var d := _data()
	var s := _empty_state()
	_add_unit(s, d, "villager", Vector2i(5, 5))
	s.vision.update(s, d)
	var copy := GameState.from_dict(s.to_dict(), d)
	assert_eq(copy.vision.visible, s.vision.visible)
	assert_eq(copy.vision.explored, s.vision.explored)
	assert_eq(copy.to_dict(), s.to_dict())


func test_save_without_vision_recalculates() -> void:
	var d := _data()
	var s := _empty_state()
	_add_unit(s, d, "villager", Vector2i(5, 5))
	s.vision = null
	var dict: Dictionary = s.to_dict()
	assert_true(not dict.has("vision"), "estado sin visión no la serializa")
	var copy := GameState.from_dict(dict, d)
	assert_true(copy.vision != null)
	assert_true(copy.vision.is_visible(Vector2i(5, 5)))
	assert_true(not copy.vision.is_explored(Vector2i(15, 15)))


func test_new_game_sees_only_initial_surroundings() -> void:
	var d := _data()
	var s := MapGenerator.generate(42, d)
	assert_true(s.vision != null, "la partida nueva trae visión")
	var expected := Vision.create(s.map.width, s.map.height)
	expected.update(s, d)
	assert_eq(s.vision.visible, expected.visible)
	var visible_count: int = 0
	for i in s.vision.visible.size():
		if s.vision.visible[i] == 1:
			visible_count += 1
		assert_true(s.vision.visible[i] <= s.vision.explored[i], "visible ⊆ explored")
	assert_true(visible_count > 0)
	assert_true(visible_count < s.map.width * s.map.height / 4, "la mayor parte sigue en negro")
	for y in s.map.height:
		for x in s.map.width:
			var p := Vector2i(x, y)
			if not s.vision.is_visible(p):
				continue
			var near: bool = false
			for u: Unit in s.units.values():
				var ur: int = d.vision_radius(u.kind)
				if (u.cell() - p).length_squared() <= ur * ur:
					near = true
			for b: Building in s.buildings.values():
				var dx: int = maxi(maxi(b.origin.x - x, 0), x - (b.origin.x + b.size.x - 1))
				var dy: int = maxi(maxi(b.origin.y - y, 0), y - (b.origin.y + b.size.y - 1))
				var br: int = d.vision_radius(b.kind)
				if dx * dx + dy * dy <= br * br:
					near = true
			assert_true(near, "casilla visible fuera de todo radio: %s" % str(p))


func test_new_game_has_initial_scout_and_unseen_far_cells() -> void:
	var d := _data()
	var s := MapGenerator.generate(42, d)
	var scouts: int = 0
	for u: Unit in s.units.values():
		if u.kind == "scout":
			scouts += 1
	assert_eq(scouts, d.initial_scouts())
	assert_eq(s.vision.cell_state(Vector2i(0, 0)), Vision.UNSEEN)


func test_new_game_vision_is_deterministic() -> void:
	var d := _data()
	var a := MapGenerator.generate(42, d)
	var b := MapGenerator.generate(42, d)
	assert_eq(a.vision.explored, b.vision.explored)
	assert_eq(JSON.stringify(a.to_dict()), JSON.stringify(b.to_dict()))


func test_overlapping_sources_are_idempotent() -> void:
	var d := _data()
	var s := _empty_state()
	_add_unit(s, d, "villager", Vector2i(10, 10))
	_add_unit(s, d, "villager", Vector2i(11, 10))
	s.vision.update(s, d)
	var once: PackedByteArray = s.vision.visible.duplicate()
	s.vision.update(s, d)
	assert_eq(s.vision.visible, once)


func test_fog_layer_paints_only_fogged_cells() -> void:
	var d := _data()
	var s := _empty_state()
	_add_unit(s, d, "villager", Vector2i(10, 10))
	s.vision.update(s, d)
	var fog := FogLayer.new()
	fog.update_from(s.vision)
	assert_eq(fog.get_cell_source_id(Vector2i(10, 10)), -1, "visible: sin niebla")
	assert_true(fog.get_cell_source_id(Vector2i(0, 0)) != -1, "nunca vista: negro")
	assert_eq(fog.get_cell_atlas_coords(Vector2i(0, 0)), Vector2i(0, 0))
	# La frontera usa máscara: la casilla negra junto a la explorada lleva bits.
	var edge := Vector2i(15, 10)
	assert_true(s.vision.cell_state(edge) == Vision.UNSEEN and s.vision.is_visible(Vector2i(14, 10)))
	assert_true(FogLayer.neighbor_mask(s.vision, edge) & ArtVariation.SHORE_NW != 0)
	# Al alejarse, lo explorado queda oscurecido (no negro).
	s.units.values()[0].set_cell(Vector2i(2, 2))
	s.vision.update(s, d)
	fog.update_from(s.vision)
	var col: int = fog.get_cell_atlas_coords(Vector2i(14, 10)).x
	assert_true(col >= FogLayer.DIM_BASE, "explorada: oscurecida")
	fog.free()


func test_reveal_all_helper() -> void:
	var s := _empty_state(8, 8)
	reveal_all(s)
	assert_eq(s.vision.cell_state(Vector2i(7, 7)), Vision.VISIBLE)


# --- US2: explorar descubre el mapa y deja memoria (T013/T014) ---

func _move(u: Unit, to: Vector2i) -> void:
	var o := Order.new()
	o.type = Order.TYPE_MOVE
	o.target_pos = to
	u.order = o


func _walk_turns(s: GameState, d: GameData, n: int) -> void:
	for i in n:
		TurnResolver.resolve(s, d)


func test_resolve_updates_vision_and_never_forgets_explored() -> void:
	var d := _data()
	var s := _empty_state(40, 10)
	var u := _add_unit(s, d, "villager", Vector2i(2, 5))
	s.vision.update(s, d)
	var start := Vector2i(2, 5)
	_move(u, Vector2i(30, 5))
	_walk_turns(s, d, 2)
	assert_true(u.cell() != start, "se ha movido")
	assert_true(s.vision.is_visible(u.cell()), "ve su casilla tras resolver")
	var seen: Vector2i = u.cell()
	_walk_turns(s, d, 6)
	assert_true(u.cell().distance_to(Vector2(seen)) > 4.0, "se ha alejado de lo explorado")
	assert_true(s.vision.is_explored(seen), "alejarse no olvida lo explorado (SC-002)")
	assert_eq(s.vision.cell_state(start), Vision.EXPLORED)
	assert_eq(s.vision.cell_state(u.cell()), Vision.VISIBLE)


func test_depleted_resource_out_of_sight_is_remembered() -> void:
	var d := _data()
	var s := _empty_state(40, 10)
	var u := _add_unit(s, d, "villager", Vector2i(5, 5))
	var r := ResourceNode.new()
	r.id = s.new_id()
	r.type = "wood"
	r.pos = Vector2i(6, 5)
	r.remaining = 100
	s.resources[r.id] = r
	s.vision.update(s, d)
	_move(u, Vector2i(35, 5))
	_walk_turns(s, d, 12)
	assert_true(not s.vision.is_visible(r.pos), "ya fuera de la vista")
	s.resources.erase(r.id)
	_walk_turns(s, d, 1)
	assert_true(s.vision.knows_resource(r.id), "agotado fuera de vista: se conserva")
	assert_eq(s.vision.seen_resources[r.id]["remaining"], 100)


func test_site_progress_updates_when_seen_again_and_cancelled_site_removed() -> void:
	var d := _data()
	var s := _empty_state(40, 10)
	var u := _add_unit(s, d, "villager", Vector2i(10, 5))
	var h := Building.new()
	h.id = s.new_id()
	h.kind = "house"
	h.size = Vector2i(2, 2)
	h.origin = Vector2i(12, 5)
	h.complete = false
	h.effort = 10
	s.buildings[h.id] = h
	s.vision.update(s, d)
	assert_eq(s.vision.seen_buildings[h.id]["progress"], 0)
	_move(u, Vector2i(38, 5))
	_walk_turns(s, d, 12)
	# Una obra propia se ve a sí misma (site_vision): su avance se actualiza aunque el aldeano se aleje.
	h.progress = 6
	_walk_turns(s, d, 1)
	assert_eq(s.vision.seen_buildings[h.id]["progress"], 6, "la obra que avanza se actualiza")
	_move(u, Vector2i(14, 5))
	_walk_turns(s, d, 12)
	assert_true(s.vision._any_visible(h.origin, h.size), "vuelve a ver la obra")
	s.buildings.erase(h.id)
	_walk_turns(s, d, 1)
	assert_true(not s.vision.knows_building(h.id), "obra cancelada a la vista: se borra")


func test_lost_unit_keeps_exploration() -> void:
	var d := _data()
	var s := _empty_state(20, 20)
	var u := _add_unit(s, d, "villager", Vector2i(10, 10))
	s.vision.update(s, d)
	var before: PackedByteArray = s.vision.explored.duplicate()
	s.units.erase(u.id)
	_walk_turns(s, d, 1)
	assert_eq(s.vision.explored, before, "perder la unidad no borra lo explorado")
	assert_true(not s.vision.is_visible(Vector2i(10, 10)))


func test_resolve_roundtrip_keeps_memory() -> void:
	var d := _data()
	var s := _empty_state(40, 10)
	var u := _add_unit(s, d, "villager", Vector2i(2, 5))
	s.vision.update(s, d)
	_move(u, Vector2i(30, 5))
	_walk_turns(s, d, 6)
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), d)
	assert_eq(copy.vision.explored, s.vision.explored, "SC-005")
	assert_eq(copy.vision.seen_resources, s.vision.seen_resources)


func test_same_seed_and_orders_same_explored_each_turn() -> void:
	var d := _data()
	var a := MapGenerator.generate(7, d)
	var b := MapGenerator.generate(7, d)
	for i in 6:
		for s: GameState in [a, b]:
			for u: Unit in s.units.values():
				_move(u, Vector2i(5 + i * 3, 5 + i * 2))
			TurnResolver.resolve(s, d)
		assert_eq(a.vision.explored, b.vision.explored, "turno %d (SC-006)" % i)


# --- spec 165 US4 (FR-015): visión continua desde la posición real ---

func test_cells_seen_from_uses_cell_centers_and_real_position() -> void:
	var near: Array[Vector2i] = Vision.cells_seen_from(Vector2(10.5, 10.5), 2.0, 40, 40)
	assert_true(near.has(Vector2i(12, 10)), "centro a distancia 2")
	assert_true(not near.has(Vector2i(12, 12)), "diagonal a 2,83")
	var shifted: Array[Vector2i] = Vision.cells_seen_from(Vector2(10.9, 10.5), 2.0, 40, 40)
	assert_true(not shifted.has(Vector2i(8, 10)), "el centro 8,5 queda a 2,4")
	assert_true(shifted.has(Vector2i(12, 10)), "el centro 12,5 queda a 1,6")


func test_cells_seen_from_clips_to_map() -> void:
	for c in Vision.cells_seen_from(Vector2(0.5, 0.5), 4.0, 10, 10):
		assert_true(c.x >= 0 and c.y >= 0 and c.x < 10 and c.y < 10)


func test_interpolated_visibility_matches_simulation_at_end() -> void:
	# T034: la capa visual evalúa la misma función con la posición final (plan, decisión 9).
	var s := GameState.new()
	var d := GameData.new()
	assert_true(d.load_all())
	s.map = GameMap.create(40, 40)
	var u := Unit.create(s.new_id(), "villager", Vector2i(10, 10), d)
	u.pos = Vector2(12.37, 10.81)
	s.units[u.id] = u
	s.vision = Vision.create(40, 40)
	s.vision.update(s, d)
	for c in Vision.cells_seen_from(u.pos, float(d.vision_radius("villager")), 40, 40):
		assert_true(s.vision.is_visible(c))
	var count: int = 0
	for y in 40:
		for x in 40:
			if s.vision.is_visible(Vector2i(x, y)):
				count += 1
	assert_eq(count, Vision.cells_seen_from(u.pos, float(d.vision_radius("villager")), 40, 40).size())


func test_live_update_with_final_positions_equals_update() -> void:
	var s := GameState.new()
	var d := GameData.new()
	assert_true(d.load_all())
	s.map = GameMap.create(40, 40)
	var u := Unit.create(s.new_id(), "villager", Vector2i(10, 10), d)
	u.pos = Vector2(15.25, 12.75)
	s.units[u.id] = u
	s.vision = Vision.create(40, 40)
	var live: Vision = s.vision.duplicate_visual()
	live.live_update(s, d, {u.id: u.pos})
	s.vision.update(s, d)
	assert_eq(live.visible, s.vision.visible, "visible coincide al acabar la animación")
	assert_eq(live.explored, s.vision.explored, "explorado coincide al acabar la animación")
	# A mitad de camino solo se explora lo que se ha visto, y lo explorado nunca se pierde.
	var mid: Vision = s.vision.duplicate_visual()
	mid.visible.fill(0)
	mid.live_update(s, d, {u.id: Vector2(11.0, 10.5)})
	assert_true(mid.is_visible(Vector2i(11, 10)))
	assert_true(not mid.is_visible(Vector2i(19, 10)), "aún lejos")
