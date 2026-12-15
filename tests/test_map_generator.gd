extends "res://tests/base_test.gd"

const SEEDS: Array[int] = [1, 2, 3, 42, 777, 2026, 99999, 123456789]


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados")
	return d


func _town_center(s: GameState) -> Building:
	for b: Building in s.buildings.values():
		if b.kind == "town_center":
			return b
	return null


## Distancia en casillas desde el borde del edificio hasta p (Chebyshev).
func _dist(b: Building, p: Vector2i) -> int:
	var dx: int = maxi(maxi(b.origin.x - p.x, 0), p.x - (b.origin.x + b.size.x - 1))
	var dy: int = maxi(maxi(b.origin.y - p.y, 0), p.y - (b.origin.y + b.size.y - 1))
	return maxi(dx, dy)


func _nodes_near(s: GameState, tc: Building, type: String) -> Array[ResourceNode]:
	var out: Array[ResourceNode] = []
	for r: ResourceNode in s.resources.values():
		if r.type == type and _dist(tc, r.pos) <= 10:
			out.append(r)
	return out


## Mayor componente conexa (8 vecinos) de `nodes` que contiene alguna casilla a <=10.
func _largest_cluster(nodes: Array[ResourceNode]) -> int:
	var cells: Dictionary = {}
	for n in nodes:
		cells[n.pos] = true
	var seen: Dictionary = {}
	var best: int = 0
	for start: Vector2i in cells:
		if seen.has(start):
			continue
		var stack: Array[Vector2i] = [start]
		seen[start] = true
		var size: int = 0
		while not stack.is_empty():
			var c: Vector2i = stack.pop_back()
			size += 1
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q := c + Vector2i(dx, dy)
					if cells.has(q) and not seen.has(q):
						seen[q] = true
						stack.append(q)
		best = maxi(best, size)
	return best


func test_map_size_and_start() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		assert_eq(s.map.width, 64, "ancho seed %d" % sd)
		assert_eq(s.map.height, 64, "alto seed %d" % sd)
		assert_eq(s.turn, 1)
		assert_eq(s.seed, sd)
		assert_eq(s.stocks, {"food": 200, "wood": 200, "gold": 200, "stone": 200}, "reservas")
		var tc: Building = _town_center(s)
		assert_true(tc != null, "hay centro urbano")
		assert_eq(tc.size, Vector2i(3, 3))
		assert_eq(s.units.size(), 4, "3 aldeanos y 1 explorador seed %d" % sd)
		var seen: Dictionary = {}
		for u: Unit in s.units.values():
			assert_true(tc.is_adjacent(u.cell()), "aldeano adyacente al centro urbano")
			assert_true(s.map.is_walkable(u.cell()), "aldeano en casilla libre")
			assert_true(not seen.has(u.cell()), "aldeanos en casillas distintas")
			seen[u.cell()] = true


func test_guaranteed_resources_near() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		var tc: Building = _town_center(s)
		assert_true(_largest_cluster(_nodes_near(s, tc, "wood")) >= 8, "bosque >=8 seed %d" % sd)
		assert_true(_nodes_near(s, tc, "food").size() >= 5, "bayas >=5 seed %d" % sd)
		var gold := _nodes_near(s, tc, "gold")
		var stone := _nodes_near(s, tc, "stone")
		assert_true(gold.size() >= 1, "mina de oro seed %d" % sd)
		assert_true(stone.size() >= 1, "mina de piedra seed %d" % sd)
		for r: ResourceNode in s.resources.values():
			assert_true(r.remaining > 0 and r.is_valid(), "recurso válido")
			assert_true(s.map.in_bounds(r.pos), "recurso dentro del mapa")
		assert_eq(gold[0].remaining, 800)
		assert_eq(stone[0].remaining, 800)


func test_no_overlaps() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		var tc: Building = _town_center(s)
		var seen: Dictionary = {}
		for r: ResourceNode in s.resources.values():
			assert_true(not seen.has(r.pos), "recursos no se solapan")
			assert_true(not tc.occupies(r.pos), "recurso fuera del centro urbano")
			seen[r.pos] = true


func test_same_seed_same_map() -> void:
	var data := _data()
	for sd in SEEDS:
		var a: GameState = MapGenerator.generate(sd, data)
		var b: GameState = MapGenerator.generate(sd, data)
		assert_eq(a.to_dict(), b.to_dict(), "misma semilla ⇒ mismo mapa")


func test_different_seed_different_map() -> void:
	var data := _data()
	var a: GameState = MapGenerator.generate(1, data)
	var b: GameState = MapGenerator.generate(2, data)
	assert_true(a.to_dict() != b.to_dict(), "semillas distintas dan mapas distintos")
