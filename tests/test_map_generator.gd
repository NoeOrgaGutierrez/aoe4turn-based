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
		assert_eq(_player_units(s).size(), 6, "4 grupos de aldeanos, 1 explorador y una escuadra de garroteros seed %d" % sd)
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


## Recursos garantizados de la zona `z` (0 = jugador, 1 = rival), por tipo.
func _zone_nodes(s: GameState, data: GameData, z: int) -> Array[ResourceNode]:
	var c: Vector2i = data.start_positions()[z]
	var out: Array[ResourceNode] = []
	for r: ResourceNode in s.resources.values():
		if maxi(absi(r.pos.x - c.x), absi(r.pos.y - c.y)) <= 15:
			out.append(r)
	return out


## Las bases salen en cualquier parte: esquinas, bordes o centro, y ni a la misma distancia ni enfrentadas.
func test_starts_are_all_over_the_map() -> void:
	var data := _data()
	var size: int = 72
	var ninths: Dictionary = {}
	var gaps: Array[float] = []
	for sd in 60:
		var spots: Dictionary = MapTypes.scatter(_rng(sd), size, 2, data.map_types_data["starts"])
		var p: Array = spots["start_positions"]
		var r: int = spots["start_radius"]
		for c: Array in p:
			assert_true(c[0] > r and c[1] > r and c[0] < size - 1 - r and c[1] < size - 1 - r, "la zona cabe entera")
		ninths[Vector2i(p[0][0] * 3 / size, p[0][1] * 3 / size)] = true
		gaps.append(Vector2(p[0][0], p[0][1]).distance_to(Vector2(p[1][0], p[1][1])))
		assert_true(maxi(absi(p[0][0] - p[1][0]), absi(p[0][1] - p[1][1])) > 2 * r, "las zonas no se pisan")
	assert_true(ninths.size() >= 8, "por todo el mapa: %s" % str(ninths.keys()))
	assert_true(gaps.max() - gaps.min() > size * 0.25, "unas veces cerca y otras lejos")


func test_scatter_fits_every_size_and_player_count() -> void:
	var data := _data()
	for size: int in [56, 72, 96]:
		for n in range(1, 9):
			for sd in 5:
				var spots: Dictionary = MapTypes.scatter(_rng(sd), data.map_size_for(size, n), n, data.map_types_data["starts"])
				assert_eq(spots.get("start_positions", []).size(), maxi(n, 2), "%d jugadores en %d" % [n, size])


func _rng(sd: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	return rng


## «Al azar» mezcla el relieve de los demás tipos: salen mapas con y sin cada cosa, y todos valen.
func test_random_type_mixes_the_others() -> void:
	var data := _data()
	var seen: Dictionary = {}
	for sd in 40:
		var v: Dictionary = MapTypes.variant(data.map_types_data, "azar", _rng(sd))
		assert_true(not v.has("mix") and v.has("climate") and v.has("trees") and v.has("fauna"), "tipo completo")
		for k in ["lakes", "river", "mountains", "oases"]:
			seen["%s %s" % [k, v.has(k)]] = true
	assert_eq(seen.size(), 8, "con y sin cada relieve")
	var tried: Dictionary = data.map_types_data.duplicate(true)
	tried["types"]["azar"]["mix"]["lava"] = 1.0
	assert_true(not MapTypes.validate(tried, data.fauna_data, data.biomes_data, data.units).is_empty(), "un relieve que no existe")


## «Al azar» también da mapas de un solo bioma o de dos, con los dos bien presentes (Noe, 30 dic 2026).
func test_random_type_can_have_one_or_two_biomes() -> void:
	var data := _data()
	var counts: Dictionary = {}
	var singles: Dictionary = {}
	for sd in 200:
		var only: Array = MapTypes.variant(data.map_types_data, "azar", _rng(sd))["climate"].get("only", [])
		counts[only.size()] = int(counts.get(only.size(), 0)) + 1
		if only.size() == 1:
			singles[only[0]] = true
		elif only.size() == 2:
			assert_true(only[0] != only[1], "dos distintos")
	assert_true(counts[0] > 30 and counts[1] > 30 and counts[2] > 30, "uno, dos y todos: %s" % counts)
	assert_eq(singles.size(), 4, "cualquiera puede ser el único")
	var climates: Dictionary = BiomeGenerator.climate_index(data.biome_ids(), data)
	for sd in 10:
		for only: Array in [["cold"], ["hot", "wet"]]:
			var map := GameMap.create(72, 72)
			BiomeGenerator.fill(map, sd, data, {"climate": {"only": only, "angle": sd * 36.0}})
			var seen: Dictionary = {}
			for b in map.biome:
				seen[b] = int(seen.get(b, 0)) + 1
			assert_eq(seen.size(), only.size(), "%s semilla %d" % [only, sd])
			for c in only:
				assert_true(int(seen.get(climates[c], 0)) > map.biome.size() / 10, "%s se ve, semilla %d: %s" % [c, sd, seen])


## Una base puede salir mejor que la otra: las dos mitades ya no son espejo.
func test_halves_are_not_mirrored() -> void:
	var data := _data()
	var s: GameState = MapGenerator.generate(3, data, "lagos", 72)
	var same: int = 0
	var water: int = 0
	for i in s.map.terrain.size():
		if s.map.terrain[i] == GameMap.TERRAIN_DEEP_WATER:
			water += 1
			same += int(s.map.terrain[s.map.terrain.size() - 1 - i] == GameMap.TERRAIN_DEEP_WATER)
	assert_true(water > 0 and same < water, "agua %d, repetida enfrente %d" % [water, same])


## Todos los tipos y tamaños dan un mapa en el que se llega andando de una base a las demás.
func test_every_type_connects_the_bases() -> void:
	var data := _data()
	for type in data.map_type_ids():
		for sd in 4:
			var players: int = [2, 2, 3, 6][sd]
			var s: GameState = MapGenerator.generate(sd + 100, data, type, data.map_size_for(56, players), players)
			var field: PackedInt32Array = Pathfinder.distance_field(s.map, s.units.values()[0].pos)
			assert_eq(s.starts.size(), players)
			for u: Unit in s.units.values():
				assert_true(field[u.pos.y * s.map.width + u.pos.x] >= 0, "%s semilla %d: se llega a %s" % [type, sd, u.owner])


func test_starts_survive_saving() -> void:
	var a := GameSession.new()
	a.new_game(5, "", "", "", "azar", 56)
	var b := GameSession.new()
	b.new_game(9, "", "", "", "azar", 72)
	assert_true(b.load_game(GameState.from_dict(JSON.parse_string(JSON.stringify(a.state.to_dict())))))
	assert_eq(b.data.start_positions(), a.data.start_positions())
	assert_eq(b.data.start_radius(), a.data.start_radius())


func test_both_zones_have_guaranteed_resources_at_4_to_7() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		for b: Building in [_town_center(s), _rival_town_center(s)]:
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
			assert_true(counts["gold"] in [1, 2], "oro seed %d" % sd)
			assert_true(counts["stone"] in [1, 2], "piedra seed %d" % sd)


func test_second_zone_is_empty_and_reserved() -> void:
	var data := _data()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		var owned: Array = s.buildings.values().filter(func(b: Building) -> bool: return b.owner != Unit.OWNER_NEUTRAL)
		assert_eq(owned.size(), 2, "un centro urbano por jugador")
		assert_eq(s.buildings.size() - owned.size(), 2, "y dos puestos comerciales neutrales")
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
		# Solo los garantizados: 2 zonas x (8 a 18 árboles + 5 a 9 bayas + 1 o 2 de oro + 1 o 2 de piedra).
		assert_true(near >= 30 and near <= 62, "sin bosques extra dentro de las zonas seed %d" % sd)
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


func test_relics_are_away_from_starts() -> void:
	var data := _data()
	var cfg: Dictionary = data.relic_rules()
	for sd in SEEDS:
		var s: GameState = MapGenerator.generate(sd, data)
		assert_eq(s.relics.size(), int(cfg["count"]), "todas caben, seed %d" % sd)
		for p in s.relics:
			assert_true(s.map.is_walkable(p), "reliquia en casilla transitable")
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
