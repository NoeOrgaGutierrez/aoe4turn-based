class_name MineGenerator
extends RefCounted
## Vetas de oro y piedra repartidas por todo el mapa, fuera de las zonas de inicio (`mines` de `data/game_config.json`).
## Reparto justo: cada jugador tiene las mismas, de los mismos recursos y tamaño, a los mismos pasos andando de su base y más
## cerca de él que de nadie. Con dos jugadores son además espejo exacto. Usa su propio generador sembrado con la semilla.

const TYPES: Array[String] = ["gold", "stone"]
## Intentos de colocar cada veta (una por jugador a la vez).
const TRIES: int = 400
## Diferencia máxima de pasos, de su base a su veta, entre dos jugadores.
const STEP_MARGIN: int = 2


## Vetas de cada jugador: las mismas de oro que de piedra, una de cada como poco.
static func per_player(data: GameData, size: Vector2i, players: int) -> int:
	var total: int = MapTypes.scaled(int(data.mine_rules()["count"]), size.x, size.y)
	return 0 if total <= 0 else maxi(1, roundi(float(total) / float(players * TYPES.size()))) * TYPES.size()


## Coloca las vetas y devuelve los ids de sus minas. `used`: casillas ocupadas (se actualiza, también con el hueco libre que
## queda alrededor de cada mina para trabajar y pasar). Las bases y sus recursos ya tienen que estar colocados.
static func place(s: GameState, data: GameData, used: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var size := Vector2i(s.map.width, s.map.height)
	var starts: Array[Vector2i] = data.start_positions()
	var each: int = per_player(data, size, starts.size())
	if each <= 0:
		return out
	s.rebuild_occupancy()
	var steps: Array[PackedInt32Array] = _steps(s, data, starts)
	var spots: Array[Dictionary] = _spots(s, data, used, starts, steps)
	# Con dos jugadores basta la mitad del primero: la del segundo es su espejo.
	var own: Array[Vector2i] = []
	for cells: Array in spots[0].values():
		own.append_array(cells)
	if own.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed, "mines"])
	var rules: Dictionary = data.mine_rules()
	var taken: Array[Vector2i] = []
	for r: ResourceNode in s.resources.values():
		if TYPES.has(r.type):
			taken.append(r.pos)
	for i in each:
		for attempt in TRIES:
			# Si no caben tan separadas, se va conformando con menos.
			var apart: int = int(float(rules["spacing"]) * (1.0 - 0.5 * float(attempt) / float(TRIES)))
			var veins: Array = _veins(rng, own, spots, steps, size, int(rules["vein"]), apart, taken)
			if veins.is_empty():
				continue
			for vein: Array in veins:
				for cell: Vector2i in vein:
					out.append(_add(s, data, used, TYPES[i % TYPES.size()], cell))
					taken.append(cell)
			break
	return out


## Pasos andando desde cada base a cada casilla (-1: no se llega).
static func _steps(s: GameState, data: GameData, starts: Array[Vector2i]) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	var half: Vector2i = data.building_size("town_center") / 2
	for start in starts:
		var door: Array[Vector2i] = []
		for y in range(-half.y - 1, half.y + 2):
			for x in range(-half.x - 1, half.x + 2):
				var c: Vector2i = start + Vector2i(x, y)
				if maxi(absi(x) - half.x, absi(y) - half.y) == 1 and s.map.is_walkable(c):
					door.append(c)
		out.append(Pathfinder.distance_field_from(s.map, door))
	return out


## Casillas donde cabe una mina, por jugador (el más cercano andando) y pasos desde su base.
static func _spots(s: GameState, data: GameData, used: Dictionary, starts: Array[Vector2i], steps: Array[PackedInt32Array]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for start in starts:
		out.append({})
	for y in range(1, s.map.height - 1):
		for x in range(1, s.map.width - 1):
			var p := Vector2i(x, y)
			var at: int = y * s.map.width + x
			var who: int = -1
			var best: int = 1 << 30
			for i in starts.size():
				var d: int = steps[i][at]
				if d >= 0 and d < best:
					best = d
					who = i
				elif d == best:
					who = -1 # igual de cerca de dos: de nadie
			if who < 0 or not MapGenerator._far_from(p, starts, data.start_radius() + 3) or not _clear(s, used, p):
				continue
			if not out[who].has(best):
				out[who][best] = []
			out[who][best].append(p)
	return out


## ¿Libres y edificables la casilla y sus 8 vecinas? Así una veta nunca corta un paso y siempre se puede trabajar.
static func _clear(s: GameState, used: Dictionary, p: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var q := p + Vector2i(dx, dy)
			if used.has(q) or not s.map.is_walkable(q) or not s.map.is_buildable_ground(q):
				return false
	return true


## Una veta por jugador, a los mismos pasos de su base y a `apart` casillas o más de cualquier otra mina. Vacío si no salen.
static func _veins(rng: RandomNumberGenerator, own: Array[Vector2i], spots: Array[Dictionary], steps: Array[PackedInt32Array],
		size: Vector2i, count: int, apart: int, taken: Array[Vector2i]) -> Array:
	var first: Vector2i = own[rng.randi_range(0, own.size() - 1)]
	if not MapGenerator._far_from(first, taken, apart):
		return []
	var vein: Array[Vector2i] = _grow(rng, first, spots[0], steps[0], size.x, count)
	if vein.is_empty():
		return []
	var out: Array = [vein]
	var placed: Array[Vector2i] = taken + vein
	if spots.size() == 2:
		var twin: Array[Vector2i] = []
		for c in vein:
			twin.append(MapGenerator.mirror(c, size))
		return [vein, twin] if twin.all(func(c: Vector2i) -> bool: return MapGenerator._far_from(c, placed, apart)) else []
	var want: int = steps[0][first.y * size.x + first.x]
	for i in range(1, spots.size()):
		var near: Array[Vector2i] = []
		for d in range(want - STEP_MARGIN, want + STEP_MARGIN + 1):
			for c: Vector2i in spots[i].get(d, []):
				if MapGenerator._far_from(c, placed, apart):
					near.append(c)
		if near.is_empty():
			return []
		vein = _grow(rng, near[rng.randi_range(0, near.size() - 1)], spots[i], steps[i], size.x, count)
		if vein.is_empty():
			return []
		out.append(vein)
		placed.append_array(vein)
	return out


## Veta de `count` minas pegadas a partir de `first`, todas en casillas de `spots`. Vacío si no caben.
static func _grow(rng: RandomNumberGenerator, first: Vector2i, spots: Dictionary, steps: PackedInt32Array, width: int, count: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = [first]
	while out.size() < count:
		var next: Array[Vector2i] = []
		for c in out:
			for d in MapConnectivity.DIRS:
				var q: Vector2i = c + d
				if not out.has(q) and not next.has(q) and spots.get(steps[q.y * width + q.x], []).has(q):
					next.append(q)
		if next.is_empty():
			return []
		out.append(next[rng.randi_range(0, next.size() - 1)])
	return out


static func _add(s: GameState, data: GameData, used: Dictionary, type: String, cell: Vector2i) -> int:
	var r := ResourceNode.new()
	r.id = s.new_id()
	r.type = type
	r.pos = cell
	r.remaining = data.resource_amount(type)
	s.resources[r.id] = r
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			used[cell + Vector2i(dx, dy)] = true
	return r.id
