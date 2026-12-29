extends "res://tests/base_test.gd"

const SEEDS: Array[int] = [1, 2, 3, 42, 777, 2026, 99999, 123456789]


func _data() -> GameData:
	var d := GameData.new()
	assert_true(d.load_all(), "datos cargados")
	return d


func _player_units(s: GameState) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in s.units.values():
		if u.is_player():
			out.append(u)
	return out


func _town_center(s: GameState) -> Building:
	for b: Building in s.buildings.values():
		if b.kind == "town_center" and b.owner == Unit.OWNER_PLAYER:
			return b
	return null


func _rival_town_center(s: GameState) -> Building:
	for b: Building in s.buildings.values():
		if b.kind == "town_center" and b.owner == Unit.OWNER_RIVAL:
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
		if r.type == type and _dist(tc, r.pos) <= 14:
			out.append(r)
	return out


## Mayor componente conexa (8 vecinos) de `nodes` que contiene alguna casilla a <=14.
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
		assert_eq(s.map.width, 128, "ancho seed %d" % sd)
		assert_eq(s.map.height, 128, "alto seed %d" % sd)
		assert_eq(s.turn, 1)
		assert_eq(s.seed, sd)
		assert_eq(s.stocks, {"food": 350, "wood": 200, "gold": 200, "stone": 200}, "reservas")
		var tc: Building = _town_center(s)
		assert_true(tc != null, "hay centro urbano")
		assert_eq(tc.size, Vector2i(3, 3))
		assert_eq(_player_units(s).size(), 8, "6 aldeanos, 1 explorador y una escuadra de garroteros seed %d" % sd)
		var seen: Dictionary = {}
		for u: Unit in _player_units(s):
			assert_true(tc.is_adjacent(u.pos), "aldeano adyacente al centro urbano")
			assert_true(s.map.is_walkable(u.pos), "aldeano en casilla libre")
			assert_true(not seen.has(u.pos), "aldeanos en casillas distintas")
			seen[u.pos] = true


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


## Recursos garantizados de la zona `z` (0 = jugador, 1 = espejo), por tipo.
func _zone_nodes(s: GameState, data: GameData, z: int) -> Array[ResourceNode]:
	var c: Vector2i = data.start_positions()[z]
	var out: Array[ResourceNode] = []
	for r: ResourceNode in s.resources.values():
		if maxi(absi(r.pos.x - c.x), absi(r.pos.y - c.y)) <= 15:
			out.append(r)
	return out


func test_start_zones_are_mirrored() -> void:
	var data := _data()
	var size := data.map_size()
	var starts := data.start_positions()
	assert_eq(starts.size(), 2)
	assert_eq(MapGenerator.mirror(starts[0], size), starts[1], "zona 1 = giro de 180° de la 0")
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		var a: Array[Vector2i] = []
		var b: Array[Vector2i] = []
		for r in _zone_nodes(s, data, 0):
			a.append(MapGenerator.mirror(r.pos, size))
		for r in _zone_nodes(s, data, 1):
			b.append(r.pos)
		a.sort()
		b.sort()
		assert_eq(a, b, "recursos de la zona 1 = espejo de los de la 0, seed %d" % sd)
		assert_true(a.size() >= 18, "zona con sus recursos seed %d" % sd)


func test_both_zones_have_guaranteed_resources_at_4_to_7() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		var tc: Building = _town_center(s)
		var tsize := data.building_size("town_center")
		var mirror_tc := Building.new()
		mirror_tc.size = tsize
		mirror_tc.origin = MapGenerator.mirror(tc.origin + tsize - Vector2i.ONE, data.map_size())
		for b: Building in [tc, mirror_tc]:
			var counts := {"wood": 0, "food": 0, "gold": 0, "stone": 0}
			var wood: Array[ResourceNode] = []
			for r: ResourceNode in s.resources.values():
				var d := _dist(b, r.pos)
				if d <= 7:
					counts[r.type] += 1
					assert_true(d >= 4, "recurso garantizado a >= 4 seed %d" % sd)
					if r.type == "wood":
						wood.append(r)
			assert_true(_largest_cluster(wood) >= 8, "bosque >= 8 seed %d" % sd)
			assert_true(counts["food"] >= 5, "bayas >= 5 seed %d" % sd)
			assert_eq(counts["gold"], 1, "oro seed %d" % sd)
			assert_eq(counts["stone"], 1, "piedra seed %d" % sd)


func test_second_zone_is_empty_and_reserved() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		var owned: Array = s.buildings.values().filter(func(b: Building) -> bool: return b.owner != Unit.OWNER_NEUTRAL)
		assert_eq(owned.size(), 2, "un centro urbano por jugador")
		var rares: int = Rares._all(s, data).size()
		assert_eq(rares, 4, "dos recursos raros por jugador")
		assert_eq(s.buildings.size() - owned.size() - rares, 2, "y una pareja de puestos comerciales neutrales")
		var res_cells: Dictionary = {}
		for r: ResourceNode in s.resources.values():
			res_cells[r.pos] = true
		for c in MapGenerator.reserved_town_center_cells(data):
			assert_true(not res_cells.has(c), "casilla reservada sin recursos")
		for u: Unit in _player_units(s):
			var d: Vector2i = u.pos - data.start_positions()[0]
			assert_true(maxi(absi(d.x), absi(d.y)) <= data.start_radius(), "unidades en la zona 0")


func test_extra_forests_stay_out_of_start_zones() -> void:
	var data := _data()
	var keep: Dictionary = {}
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		var near := _zone_nodes(s, data, 0).size() + _zone_nodes(s, data, 1).size()
		# Solo los garantizados: 2 zonas x (10 árboles + 6 bayas + oro + piedra).
		assert_eq(near, 36, "sin bosques extra dentro de las zonas seed %d" % sd)
		assert_true(s.resources.size() > 300, "más recursos que en 64x64 seed %d" % sd)
		keep[sd] = true


## Conectividad: desde la zona 0 se llega a la zona 1 y a todos los recursos garantizados de ambas.
func test_connectivity_between_zones_and_resources() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		var tc: Building = _town_center(s)
		var field: PackedInt32Array = Pathfinder.distance_field(s.map, s.units.values()[0].pos)
		var reach := func(p: Vector2i) -> bool:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var q := p + Vector2i(dx, dy)
					if s.map.in_bounds(q) and field[q.y * s.map.width + q.x] >= 0:
						return true
			return false
		for c in _rival_town_center(s).adjacent_cells():
			if s.map.is_walkable(c):
				assert_true(reach.call(c), "zona 1 alcanzable seed %d" % sd)
		for u: Unit in s.units.values():
			if u.owner == Unit.OWNER_RIVAL:
				assert_true(field[u.pos.y * s.map.width + u.pos.x] >= 0, "unidad del rival alcanzable seed %d" % sd)
		for r: ResourceNode in _zone_nodes(s, data, 0) + _zone_nodes(s, data, 1):
			assert_true(reach.call(r.pos), "recurso alcanzable %s seed %d" % [r.type, sd])
		assert_true(tc != null)


func test_relics_come_in_mirrored_pairs_away_from_starts() -> void:
	var data := _data()
	var cfg: Dictionary = data.relic_rules()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		assert_eq(s.relics.size(), int(cfg["pairs"]) * 2, "todas caben, seed %d" % sd)
		for p in s.relics:
			assert_true(s.map.is_walkable(p), "reliquia en casilla transitable")
			assert_true(s.relics.has(MapGenerator.mirror(p, data.map_size())), "tiene su espejo")
			assert_true(MapGenerator._far_from(p, data.start_positions(), int(cfg["min_start_distance"])), "lejos de las bases")
			for o in s.relics:
				assert_true(o == p or MapGenerator._far_from(p, [o] as Array[Vector2i], int(cfg["min_distance"])), "lejos de otras")


## Ni lobos ni garroteros ni mamuts: toda tropa es de un jugador y la caza cuadra en cualquier edad.
func test_every_unit_belongs_to_a_player_and_game_fits_any_age() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		for who in s.players:
			s.ages[who] = data.age_count()
		WorldProgression.apply(s, data)
		assert_true(s.units.values().all(func(u: Unit) -> bool: return s.players.has(u.owner)), "seed %d" % sd)
		var game: Array = s.resources.values().filter(func(r: ResourceNode) -> bool: return r.type == "food" and r.kind != "" and r.kind != "cache")
		assert_true(game.any(func(r: ResourceNode) -> bool: return r.kind == "bison") or game.is_empty())
		assert_true(game.all(func(r: ResourceNode) -> bool: return r.kind in ["bison", "deer"]))


## Una partida guardada antes pierde sus lobos y garroteros, y sus mamuts pasan a ser bisontes.
func test_old_saves_drop_neutral_troops_and_mammoths() -> void:
	var data := _data()
	var s: GameState = MapGenerator.generate(7, data)
	var count: int = s.units.size()
	var d: Dictionary = s.to_dict()
	var old: Dictionary = (d["units"][0] as Dictionary).duplicate(true)
	old.merge({"id": 99999, "kind": "wolf", "owner": "neutral", "home": [3, 3]}, true)
	d["units"].append(old)
	for r: Dictionary in d["resources"]:
		if r.get("kind", "") == "bison":
			r["kind"] = "mammoth"
	var loaded: GameState = GameState.from_dict(d, data)
	assert_eq(loaded.units.size(), count)
	assert_true(loaded.resources.values().all(func(r: ResourceNode) -> bool: return r.kind != "mammoth"))
