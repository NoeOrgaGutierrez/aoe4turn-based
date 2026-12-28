class_name MapGenerator
extends RefCounted
## Generación determinista del escenario inicial (FR-001..FR-003, FR-016).
## Solo usa un RandomNumberGenerator sembrado: misma semilla ⇒ mismo estado.

const MAX_ATTEMPTS: int = 50
## Distancia máxima (desde el borde del centro urbano) de los recursos garantizados.
const NEAR_MAX: int = 7
## Distancia mínima al centro urbano: deja libre el anillo de aldeanos.
const NEAR_MIN: int = 4
const FOREST_SIZE: int = 10
const BERRY_COUNT: int = 6
const EXTRA_FORESTS: int = 80
const EXTRA_FOREST_MIN: int = 8
const EXTRA_FOREST_MAX: int = 16
## Densidad de referencia: un bioma con esta `tree_density` (bosque) recibe todos los bosques extra que le tocan.
const EXTRA_FOREST_DENSITY_REF: float = 0.30
## Superficie (casillas²) para la que `EXTRA_FORESTS` da la densidad original; en otros tamaños se escala.
const EXTRA_FOREST_REF_AREA: float = 16384.0


## Genera el escenario de `map_type` (de `data/map_types.json`; si no existe, el de por defecto) en un mapa cuadrado de
## `size` casillas (0 = el de `game_config.json`). Con `players` jugadores (de 1 a 8). Misma
## semilla, tipo, tamaño y jugadores ⇒ mismo estado.
static func generate(seed_value: int, data: GameData, map_type: String = "", size: int = 0, players: int = 2) -> GameState:
	data.use_map_size(size, players)
	var type: String = map_type if data.map_type(map_type).size() > 0 else data.default_map_type()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var state: GameState = null
	for attempt in MAX_ATTEMPTS:
		state = _try_generate(seed_value, data, rng, type, attempt, players)
		if state != null:
			return state
	push_error("MapGenerator: no se pudo generar un mapa válido con la semilla %d" % seed_value)
	return _try_generate(seed_value, data, rng, type, MAX_ATTEMPTS, players)


static func _try_generate(seed_value: int, data: GameData, rng: RandomNumberGenerator, type: String,
		attempt: int, players: int) -> GameState:
	var size: Vector2i = data.map_size()
	var s := GameState.new()
	s.seed = seed_value
	s.turn = 1
	s.map = GameMap.create(size.x, size.y)
	s.map.map_type = type
	if players != 2:
		s.set_player_count(players)
	for who in s.players:
		s.stocks_by[who] = data.initial_stocks()
	# Biomas por clima y terreno del suelo, luego el relieve (agua, vados, montañas): por hash de la semilla, sin
	# gastar números del `rng`.
	BiomeGenerator.fill(s.map, seed_value, data, type)
	var terrain := TerrainGenerator.build(s.map, seed_value, data, type, attempt)
	var trees_mult: float = float(data.map_type(type).get("trees", 1.0))

	# Zonas de inicio: la 0 es del jugador (centro urbano). Con dos, la 1 es su espejo exacto por giro de 180°.
	var starts: Array[Vector2i] = data.start_positions()
	# Casillas a las que se llega andando desde la zona 0 (solo terreno): ningún recurso garantizado cae en una isla.
	var reach: PackedByteArray = MapConnectivity.field(s.map.walkable_grid(), size.x, size.y, starts[0])
	for start in starts:
		if reach[start.y * size.x + start.x] == 0:
			return null
	var tc: Building = _add_town_center(s, data, s.players[0], starts[0] - data.building_size("town_center") / 2)
	s.rebuild_occupancy()

	# Recursos garantizados (FR-003) de la zona 0; luego se copian espejados a la zona 1. Con más jugadores no hay espejo
	# que valga para todos: cada zona recibe los mismos recursos, a las mismas distancias, colocados al azar.
	var used: Dictionary = {}
	if not _place_start_resources(s, tc, rng, data, used, reach):
		return null
	if starts.size() > 2:
		for i in range(1, starts.size()):
			_add_town_center(s, data, s.players[i], starts[i] - tc.size / 2)
		s.rebuild_occupancy()
		for b: Building in s.buildings.values():
			if b != tc and not _place_start_resources(s, b, rng, data, used, reach):
				return null
	else:
		for r: ResourceNode in s.resources.values().duplicate():
			var m := ResourceNode.new()
			m.id = s.new_id()
			m.type = r.type
			m.pos = mirror(r.pos, size)
			m.remaining = r.remaining
			if used.has(m.pos) or not s.map.is_walkable(m.pos) or not s.map.is_buildable_ground(m.pos):
				return null
			s.resources[m.id] = m
			used[m.pos] = true
	var keep: Dictionary = {}
	for id in s.resources:
		keep[id] = true
	# Casillas del centro urbano de las demás zonas: reservadas y despejadas.
	for c in reserved_town_center_cells(data):
		used[c] = true

	# Vetas de piedra y oro pegadas a las montañas (solo si el tipo de mapa las tiene).
	terrain.place_ores(s, data, used)
	# Oro y piedra por todo el mapa, a partes iguales: se tiene que poder llegar a todas las vetas.
	for id in MineGenerator.place(s, data, used):
		keep[id] = true

	# Bosques extra repartidos por el mapa, fuera de las zonas de inicio (con 2 casillas de margen) (pueden fallar sin invalidar el mapa).
	var zones: Array[Vector2i] = starts
	var forests: int = roundi(float(EXTRA_FORESTS) * float(size.x * size.y) / EXTRA_FOREST_REF_AREA * trees_mult)
	for i in forests:
		var n: int = rng.randi_range(EXTRA_FOREST_MIN, EXTRA_FOREST_MAX)
		_place_cluster(s, tc, rng, data, "wood", n, used, false, zones, data.start_radius() + 2, reach)

	# Árboles sueltos y arboledas por bioma, sin tapar las bandas de paso ni las zonas de inicio (parte 5 de #210).
	TreeGenerator.fill(s, data, used, trees_mult)

	# Aldeanos en casillas libres adyacentes al centro urbano.
	var ring: Array[Vector2i] = _place_units(s, data, tc, rng, used)
	if ring.is_empty():
		return null
	s.rebuild_occupancy()
	if s.players.size() == 2:
		_place_rival(s, data, tc)
	for b: Building in s.buildings.values().duplicate():
		if s.players.size() > 2 and b != tc and _place_units(s, data, b, rng, used).is_empty():
			return null
	# Todo lo garantizado y las unidades de las dos bases deben ser alcanzables: si los árboles lo impiden se abre paso.
	if not MapConnectivity.ensure(s, ring[0], keep):
		return null
	reach = MapConnectivity.field(s.map.walkable_grid(), size.x, size.y, ring[0])
	_place_raider_camps(s, data, reach)
	FaunaGenerator.place(s, data, used, reach, type)
	# Una manada puede haber tapado un paso estrecho: se comprueba otra vez (como mucho borra algún animal).
	if not MapConnectivity.ensure(s, ring[0], keep):
		return null
	Treasures.place(s, data, reach)
	Trade.place_posts(s, data, reach)
	for who in s.players:
		s.visions[who] = Vision.create(size.x, size.y, who)
	for b: Building in s.buildings.values():
		if b.kind == "town_center":
			s.vision_of(b.owner).discover(b.adjacent_cells(), s, data.start_explored() - 1)
	s.update_visions(data)
	return s


static func _add_town_center(s: GameState, data: GameData, who: String, origin: Vector2i) -> Building:
	var b := Building.new()
	b.id = s.new_id()
	b.kind = "town_center"
	b.owner = who
	b.size = data.building_size("town_center")
	b.origin = origin
	b.init_hp(data)
	s.buildings[b.id] = b
	return b


## Bosque, bayas, oro y piedra a mano de una base. false si no caben.
static func _place_start_resources(s: GameState, tc: Building, rng: RandomNumberGenerator, data: GameData, used: Dictionary,
		reach: PackedByteArray) -> bool:
	for group: Array in [["wood", FOREST_SIZE], ["food", BERRY_COUNT], ["gold", 1], ["stone", 1]]:
		if not _place_cluster(s, tc, rng, data, group[0], group[1], used, true, [], 14, reach):
			return false
	return true


## Unidades iniciales del dueño de `tc`, en casillas libres junto a él. Devuelve las casillas (vacío si no caben).
static func _place_units(s: GameState, data: GameData, tc: Building, rng: RandomNumberGenerator, used: Dictionary) -> Array[Vector2i]:
	var ring: Array[Vector2i] = []
	for c in tc.adjacent_cells():
		if s.map.in_bounds(c) and not used.has(c):
			ring.append(c)
	var kinds: Array[String] = data.initial_units()
	if ring.size() < kinds.size():
		return []
	_shuffle(ring, rng)
	for i in kinds.size():
		var u := Unit.create(s.new_id(), kinds[i], ring[i], data)
		u.owner = tc.owner
		s.units[u.id] = u
	return ring


## Segundo jugador (#222, parte 1): centro urbano, aldeanos y explorador en la zona 2, espejo exacto (giro de 180°) del
## centro urbano y de las unidades del jugador. Si alguna casilla espejada no estuviera libre usa la libre más cercana
## junto al centro urbano rival. No gasta números del `rng` del mapa.
static func _place_rival(s: GameState, data: GameData, tc: Building) -> void:
	var size: Vector2i = data.map_size()
	var rtc: Building = _add_town_center(s, data, Unit.OWNER_RIVAL, mirror(tc.origin + tc.size - Vector2i.ONE, size))
	s.rebuild_occupancy()
	var taken: Dictionary = {}
	var mine: Array = s.units.keys()
	mine.sort()
	for id in mine:
		var pu: Unit = s.units[id]
		if pu.owner != Unit.OWNER_PLAYER:
			continue
		var cell: Vector2i = mirror(pu.pos, size)
		if not s.map.is_walkable(cell) or taken.has(cell):
			cell = Pathfinder.NO_CELL
			for c in rtc.adjacent_cells():
				if s.map.in_bounds(c) and s.map.is_walkable(c) and not taken.has(c):
					cell = c
					break
		var u := Unit.create(s.new_id(), pu.kind, cell, data)
		u.owner = Unit.OWNER_RIVAL
		s.units[u.id] = u
		taken[cell] = true


## Campamentos de saqueadores neutrales (#220, parte 5). Usa su propio generador sembrado con la semilla (no gasta
## números del `rng` del mapa, así recursos y árboles siguen siendo los mismos). Cada campamento es un grupo de
## `units` saqueadores quietos en terreno transitable y libre, a `min_start_distance` de las zonas de inicio y a
## `min_camp_distance` de los otros campamentos.
static func _place_raider_camps(s: GameState, data: GameData, reach: PackedByteArray = PackedByteArray()) -> void:
	var cfg: Dictionary = data.raider_camps()
	var count: int = MapTypes.per_players(int(cfg["count"]), s.players.size())
	if count <= 0 or not data.units.has("raider"):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed, "raider_camps"])
	var centers: Array[Vector2i] = []
	var starts: Array[Vector2i] = data.start_positions()
	for attempt in 2000:
		if centers.size() >= count:
			break
		var c := Vector2i(rng.randi_range(2, s.map.width - 3), rng.randi_range(2, s.map.height - 3))
		if _far_from(c, starts, int(cfg["min_start_distance"])) and _far_from(c, centers, int(cfg["min_camp_distance"])) \
				and _camp_cells(s, c, int(cfg["units"]), reach).size() >= int(cfg["units"]):
			centers.append(c)
	for c in centers:
		s.relics.append(c)
		var cells: Array[Vector2i] = _camp_cells(s, c, int(cfg["units"]), reach)
		for i in int(cfg["units"]):
			var u := Unit.create(s.new_id(), "raider", cells[i], data)
			u.owner = Unit.OWNER_NEUTRAL
			u.home = cells[i] # cada uno guarda su puesto
			s.units[u.id] = u


## Casillas libres y transitables junto a `c` (la propia y sus 8 vecinas, en orden fijo) para colocar un campamento.
## `reach`: si no está vacío, solo las casillas a las que se llega desde las bases.
static func _camp_cells(s: GameState, c: Vector2i, count: int, reach: PackedByteArray = PackedByteArray()) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	# Del centro hacia fuera, para que formen un grupo y no una fila.
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1),
			Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		var p: Vector2i = c + d
		if s.map.in_bounds(p) and s.map.is_walkable(p) and out.size() < count \
				and (reach.is_empty() or reach[p.y * s.map.width + p.x] == 1):
			out.append(p)
	return out


static func _far_from(c: Vector2i, others: Array[Vector2i], dist: int) -> bool:
	for o in others:
		if maxi(absi(c.x - o.x), absi(c.y - o.y)) < dist:
			return false
	return true


## Coloca un grupo de `count` recursos conectados por 8 vecinos. `near`: dentro de NEAR_MAX.
static func _place_cluster(s: GameState, tc: Building, rng: RandomNumberGenerator, data: GameData,
		type: String, count: int, used: Dictionary, near: bool, zones: Array[Vector2i] = [], radius: int = 14,
		reach: PackedByteArray = PackedByteArray()) -> bool:
	for attempt in 40:
		var anchor: Vector2i
		if near:
			anchor = Vector2i(
				rng.randi_range(tc.origin.x - NEAR_MAX, tc.origin.x + tc.size.x - 1 + NEAR_MAX),
				rng.randi_range(tc.origin.y - NEAR_MAX, tc.origin.y + tc.size.y - 1 + NEAR_MAX))
		else:
			anchor = Vector2i(rng.randi_range(0, s.map.width - 1), rng.randi_range(0, s.map.height - 1))
		if not _cell_ok(s, tc, anchor, used, near, zones, radius, data, reach):
			continue
		# Los bosques extra siguen la densidad del bioma: casi ninguno en el desierto, más en el bosque (parte 5).
		if not near and type == "wood" \
				and rng.randf() * EXTRA_FOREST_DENSITY_REF >= data.biome_tree_density(s.map.get_biome(anchor)):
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
						if _cell_ok(s, tc, q, used, near, zones, radius, data, reach):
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


static func _cell_ok(s: GameState, tc: Building, p: Vector2i, used: Dictionary, near: bool,
		zones: Array[Vector2i], radius: int, data: GameData, reach: PackedByteArray = PackedByteArray()) -> bool:
	if not s.map.in_bounds(p) or used.has(p) or not s.map.is_walkable(p) or not s.map.is_buildable_ground(p):
		return false
	if not reach.is_empty() and reach[p.y * s.map.width + p.x] == 0:
		return false
	if not near and TreeGenerator.in_band(p, s.seed, data):
		return false
	for z in zones:
		if maxi(absi(p.x - z.x), absi(p.y - z.y)) <= radius:
			return false
	var d: int = _dist_to_building(tc, p)
	if d < NEAR_MIN:
		return false
	return d <= NEAR_MAX if near else true


## Casilla espejo por giro de 180° del mapa.
static func mirror(p: Vector2i, size: Vector2i) -> Vector2i:
	return Vector2i(size.x - 1 - p.x, size.y - 1 - p.y)


## Casillas de centro urbano reservadas en las demás zonas (con dos, el espejo de las del jugador).
static func reserved_town_center_cells(data: GameData) -> Array[Vector2i]:
	var size: Vector2i = data.map_size()
	var tsize: Vector2i = data.building_size("town_center")
	var starts: Array[Vector2i] = data.start_positions()
	var out: Array[Vector2i] = []
	for dy in tsize.y:
		for dx in tsize.x:
			var d := Vector2i(dx, dy) - tsize / 2
			if starts.size() == 2:
				out.append(mirror(starts[0] + d, size))
			else:
				for start in starts.slice(1):
					out.append(start + d)
	return out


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
