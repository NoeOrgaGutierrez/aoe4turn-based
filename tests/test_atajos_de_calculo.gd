extends "res://tests/base_test.gd"
## Los atajos que aceleran el turno, el mapa y el dibujo dan lo mismo que hacer la cuenta entera.

const SIDE := 28


## Mapa con obstáculos repartidos al azar; `first` queda libre.
func _map(seed_value: int, first: Vector2i) -> GameMap:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var m := GameMap.create(SIDE, SIDE)
	for i in SIDE * SIDE / 3:
		var p := Vector2i(rng.randi() % SIDE, rng.randi() % SIDE)
		if p != first:
			m.blocked[p] = true
	return m


## Los pasos desde `from`, contados aparte y sin atajos.
func _steps(m: GameMap, from: Vector2i) -> Dictionary:
	var out: Dictionary = {from: 0}
	var line: Array[Vector2i] = [from]
	while not line.is_empty():
		var c: Vector2i = line.pop_front()
		for d in Pathfinder.NEIGHBORS:
			var n: Vector2i = c + d
			if out.has(n) or not m.is_walkable(n):
				continue
			if d.x != 0 and d.y != 0 and not (m.is_walkable(c + Vector2i(d.x, 0)) and m.is_walkable(c + Vector2i(0, d.y))):
				continue
			out[n] = int(out[c]) + 1
			line.append(n)
	return out


func test_nearest_goals_match_whole_field() -> void:
	for seed_value in 8:
		var from := Vector2i(5 + seed_value, 9)
		var m: GameMap = _map(seed_value, from)
		var real: Dictionary = _steps(m, from)
		var goals: Array[Vector2i] = []
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		for i in 12:
			goals.append(Vector2i(rng.randi() % SIDE, rng.randi() % SIDE))
		var best: int = 1 << 30
		for g in goals:
			if g != from and real.has(g):
				best = mini(best, real[g])
		var got: PackedInt32Array = Pathfinder.steps_to_nearest(m, from, goals)
		for i in goals.size():
			if goals[i] != from and int(real.get(goals[i], -1)) == best:
				assert_eq(got[i], best, "mapa %d: pasos hasta %s, la más cercana" % [seed_value, goals[i]])
			elif not real.has(goals[i]):
				assert_eq(got[i], -1, "mapa %d: a %s no se llega" % [seed_value, goals[i]])


func test_long_routes_are_shortest() -> void:
	for seed_value in 8:
		var from := Vector2i(1, 2 + seed_value)
		var m: GameMap = _map(seed_value + 50, from)
		var real: Dictionary = _steps(m, from)
		for x in range(18, SIDE, 3):
			for y in range(0, SIDE, 5):
				var to := Vector2i(x, y)
				assert_eq(Pathfinder.find_path(m, from, to).size(), int(real.get(to, 0)), "mapa %d: ruta a %s" % [seed_value, to])
				if real.has(to): # desde dentro de un obstáculo sí se puede salir
					assert_eq(Pathfinder.find_path(m, to, from).size(), int(real[to]), "mapa %d: y de vuelta" % seed_value)


func test_field_follows_opened_cells() -> void:
	for seed_value in 6:
		var from := Vector2i(6, 6)
		var m: GameMap = _map(seed_value + 90, from)
		var doors: Array[Vector2i] = [from]
		Pathfinder.distance_field_from(m, doors) # se guarda; al agotarse un recurso solo se rehace lo que cambia
		for cell: Vector2i in m.blocked.keys().slice(0, 5):
			m.blocked.erase(cell)
			m.blocked = m.blocked.duplicate()
			var got: PackedInt32Array = Pathfinder.distance_field_from(m, doors)
			var real: Dictionary = _steps(m, from)
			var bad: int = 0
			for i in got.size():
				bad += 1 if got[i] != int(real.get(Vector2i(i % SIDE, i / SIDE), -1)) else 0
			assert_eq(bad, 0, "mapa %d: casillas mal contadas al abrir %s" % [seed_value, cell])


## Pone en cada variable de `o` un valor que no es el de fábrica.
func _fill(o: Object, except: Array[String]) -> Array[String]:
	var names: Array[String] = []
	for p: Dictionary in o.get_property_list():
		var name: String = p["name"]
		if not int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE or except.has(name):
			continue
		names.append(name)
		match int(p["type"]):
			TYPE_BOOL: o.set(name, not o.get(name))
			TYPE_INT: o.set(name, 2)
			TYPE_STRING: o.set(name, "x" + name)
			TYPE_VECTOR2I: o.set(name, Vector2i(3, 4))
			TYPE_DICTIONARY: o.set(name, {"wood": 7})
	return names


func test_copies_keep_every_field() -> void:
	var o := Order.new()
	var order_fields: Array[String] = _fill(o, [])
	o.spare = [4, 5]
	var o2: Order = o.copy()
	for f in order_fields:
		assert_eq(o2.get(f), o.get(f), "orden: se copia `%s`" % f)
	o2.spare.append(6)
	assert_eq(o.spare.size(), 2, "la orden copiada es independiente")
	var u := Unit.new()
	# Los que no se copian son de usar y tirar dentro de un turno, y tampoco se guardan.
	var fields: Array[String] = _fill(u, ["path_version", "steps_moved_this_turn"])
	u.order = o
	u.path = [Vector2i(1, 1)]
	u.queue = [o]
	var u2: Unit = u.copy()
	for f in fields:
		if not f in ["order", "queue"]:
			assert_eq(u2.get(f), u.get(f), "unidad: se copia `%s`" % f)
	assert_eq(u2.order.to_dict(), o.to_dict())
	assert_eq(u2.queue.size(), 1)
	u2.path.clear()
	u2.gather_rate["wood"] = 1
	u2.order.target_unit_id = 99
	assert_eq(u.path.size(), 1, "la ruta es suya")
	assert_eq(u.gather_rate["wood"], 7, "y lo que recoge")
	assert_eq(o.target_unit_id, 2, "y la orden")


func test_bands_at_once_match_cell_by_cell() -> void:
	var data := GameData.new()
	data.load_all()
	for seed_value in [1, 77]:
		var grid: PackedByteArray = TreeGenerator.band_grid(96, 80, seed_value, data)
		var bad: int = 0
		for y in 80:
			for x in 96:
				bad += 1 if (grid[y * 96 + x] == 1) != TreeGenerator.in_band(Vector2i(x, y), seed_value, data) else 0
		assert_eq(bad, 0, "semilla %d" % seed_value)


## Un árbol rodeado de árboles no es alcanzable, y tiraba el mapa entero para volver a empezar: ahora se rehace solo ese bosque.
func test_big_woods_leave_every_tree_reachable() -> void:
	var data := GameData.new()
	data.load_all()
	for seed_value in 30:
		var s := GameState.new()
		s.map = GameMap.create(40, 40)
		var center := Building.new()
		center.kind = "town_center"
		center.size = data.building_size("town_center")
		center.origin = Vector2i(18, 18)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var open := PackedByteArray()
		open.resize(1600)
		open.fill(1)
		assert_true(MapGenerator._place_cluster(s, center, rng, data, "wood", 18, {}, true, open), "cabe, semilla %d" % seed_value)
		s.rebuild_occupancy()
		for r: ResourceNode in s.resources.values():
			assert_true(Pathfinder.NEIGHBORS.any(func(d: Vector2i) -> bool: return s.map.is_walkable(r.pos + d)),
				"semilla %d: se llega al árbol de %s" % [seed_value, r.pos])
