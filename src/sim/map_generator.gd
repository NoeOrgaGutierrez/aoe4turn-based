class_name MapGenerator
extends RefCounted
## Generación determinista del escenario inicial (FR-001..FR-003, FR-016).
## Solo usa un RandomNumberGenerator sembrado: misma semilla ⇒ mismo estado.

const MAX_ATTEMPTS: int = 50
## Distancia máxima (desde el borde del centro urbano) de los recursos garantizados.
const NEAR_MAX: int = 10
## Distancia mínima al centro urbano: deja libre el anillo de aldeanos.
const NEAR_MIN: int = 3
const FOREST_SIZE: int = 10
const BERRY_COUNT: int = 6
const EXTRA_FORESTS: int = 12
const EXTRA_FOREST_MIN: int = 8
const EXTRA_FOREST_MAX: int = 16


static func generate(seed_value: int, data: GameData) -> GameState:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var state: GameState = null
	for attempt in MAX_ATTEMPTS:
		state = _try_generate(seed_value, data, rng)
		if state != null:
			return state
	push_error("MapGenerator: no se pudo generar un mapa válido con la semilla %d" % seed_value)
	return _try_generate(seed_value, data, rng)


static func _try_generate(seed_value: int, data: GameData, rng: RandomNumberGenerator) -> GameState:
	var size: Vector2i = data.map_size()
	var s := GameState.new()
	s.seed = seed_value
	s.turn = 1
	s.map = GameMap.create(size.x, size.y)
	s.map.apply_config(data)
	s.stocks = data.initial_stocks()

	# Centro urbano cerca del centro del mapa.
	var tc := Building.new()
	tc.id = s.new_id()
	tc.kind = "town_center"
	tc.size = data.building_size("town_center")
	tc.origin = Vector2i(size.x / 2 - tc.size.x / 2, size.y / 2 - tc.size.y / 2)
	s.buildings[tc.id] = tc
	s.rebuild_occupancy()

	# Recursos garantizados (FR-003).
	var used: Dictionary = {}
	if not _place_cluster(s, tc, rng, data, "wood", FOREST_SIZE, used, true):
		return null
	if not _place_cluster(s, tc, rng, data, "food", BERRY_COUNT, used, true):
		return null
	if not _place_cluster(s, tc, rng, data, "gold", 1, used, true):
		return null
	if not _place_cluster(s, tc, rng, data, "stone", 1, used, true):
		return null

	# Bosques extra repartidos por el mapa (pueden fallar sin invalidar el mapa).
	for i in EXTRA_FORESTS:
		var n: int = rng.randi_range(EXTRA_FOREST_MIN, EXTRA_FOREST_MAX)
		_place_cluster(s, tc, rng, data, "wood", n, used, false)

	# Aldeanos en casillas libres adyacentes al centro urbano.
	var ring: Array[Vector2i] = []
	for c in tc.adjacent_cells():
		if s.map.in_bounds(c) and not used.has(c):
			ring.append(c)
	var initial_units: int = data.initial_villagers() + data.initial_scouts()
	if ring.size() < initial_units:
		return null
	_shuffle(ring, rng)
	for i in initial_units:
		var kind: String = "villager" if i < data.initial_villagers() else "scout"
		var u := Unit.create(s.new_id(), kind, ring[i], data)
		s.units[u.id] = u

	s.rebuild_occupancy()
	s.vision = Vision.create(size.x, size.y)
	s.vision.update(s, data)
	return s


## Coloca un grupo de `count` recursos conectados por 8 vecinos. `near`: dentro de NEAR_MAX.
static func _place_cluster(s: GameState, tc: Building, rng: RandomNumberGenerator, data: GameData,
		type: String, count: int, used: Dictionary, near: bool) -> bool:
	for attempt in 40:
		var anchor: Vector2i
		if near:
			anchor = Vector2i(
				rng.randi_range(tc.origin.x - NEAR_MAX, tc.origin.x + tc.size.x - 1 + NEAR_MAX),
				rng.randi_range(tc.origin.y - NEAR_MAX, tc.origin.y + tc.size.y - 1 + NEAR_MAX))
		else:
			anchor = Vector2i(rng.randi_range(0, s.map.width - 1), rng.randi_range(0, s.map.height - 1))
		if not _cell_ok(s, tc, anchor, used, near):
			continue
		var cells: Array[Vector2i] = [anchor]
		var taken: Dictionary = {anchor: true}
		while cells.size() < count:
			var frontier: Array[Vector2i] = []
			var seen: Dictionary = {}
			for c in cells:
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q := c + Vector2i(dx, dy)
						if taken.has(q) or seen.has(q):
							continue
						seen[q] = true
						if _cell_ok(s, tc, q, used, near):
							frontier.append(q)
			if frontier.is_empty():
				break
			var pick: Vector2i = frontier[rng.randi_range(0, frontier.size() - 1)]
			cells.append(pick)
			taken[pick] = true
		if cells.size() < count:
			continue
		for c in cells:
			var r := ResourceNode.new()
			r.id = s.new_id()
			r.type = type
			r.pos = c
			r.remaining = data.resource_amount(type)
			s.resources[r.id] = r
			used[c] = true
		return true
	return false


static func _cell_ok(s: GameState, tc: Building, p: Vector2i, used: Dictionary, near: bool) -> bool:
	if not s.map.in_bounds(p) or used.has(p) or not s.map.is_walkable(p):
		return false
	var d: int = _dist_to_building(tc, p)
	if d < NEAR_MIN:
		return false
	return d <= NEAR_MAX if near else true


## Distancia en casillas (Chebyshev) desde el borde del edificio hasta `p`.
static func _dist_to_building(b: Building, p: Vector2i) -> int:
	var dx: int = maxi(maxi(b.origin.x - p.x, 0), p.x - (b.origin.x + b.size.x - 1))
	var dy: int = maxi(maxi(b.origin.y - p.y, 0), p.y - (b.origin.y + b.size.y - 1))
	return maxi(dx, dy)


static func _shuffle(arr: Array[Vector2i], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var t: Vector2i = arr[i]
		arr[i] = arr[j]
		arr[j] = t
