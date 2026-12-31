class_name MineGenerator
extends RefCounted
## Vetas de oro y piedra repartidas al azar por todo el mapa, fuera de las zonas de inicio (`mines` de `data/game_config.json`).
## Tantas de oro como de piedra, pero sin reparto justo: a un jugador le pueden caer más cerca que a otro. Usa su propio
## generador sembrado con la semilla.

const TYPES: Array[String] = ["gold", "stone"]
const TRIES: int = 400


## Vetas de todo el mapa: las mismas de oro que de piedra, una de cada como poco.
static func total(data: GameData, size: Vector2i) -> int:
	var count: int = MapTypes.scaled(int(data.mine_rules()["count"]), size.x, size.y)
	return 0 if count <= 0 else maxi(1, roundi(float(count) / TYPES.size())) * TYPES.size()


## Coloca las vetas y devuelve los ids de sus minas. `used`: casillas ocupadas (se actualiza, también con el hueco libre que
## queda alrededor de cada mina para trabajar y pasar). `reach`: casillas a las que se llega andando desde las bases.
static func place(s: GameState, data: GameData, used: Dictionary, reach: PackedByteArray) -> Array[int]:
	var out: Array[int] = []
	var spots: Dictionary = {}
	var starts: Array[Vector2i] = data.start_positions()
	var clear: PackedByteArray = _clear(s, used)
	for y in range(1, s.map.height - 1):
		for x in range(1, s.map.width - 1):
			var p := Vector2i(x, y)
			if clear[y * s.map.width + x] == 1 and reach[y * s.map.width + x] == 1 and MapGenerator._far_from(p, starts, data.start_radius() + 3):
				spots[p] = true
	var free: Array = spots.keys()
	if free.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed, "mines"])
	var rules: Dictionary = data.mine_rules()
	var taken: Array[Vector2i] = []
	for i in total(data, Vector2i(s.map.width, s.map.height)):
		for attempt in TRIES:
			# Si no caben tan separadas, se va conformando con menos.
			var apart: int = int(float(rules["spacing"]) * (1.0 - 0.5 * float(attempt) / float(TRIES)))
			var first: Vector2i = free[rng.randi_range(0, free.size() - 1)]
			if not MapGenerator._far_from(first, taken, apart):
				continue
			for cell in _grow(rng, first, spots, rng.randi_range(int(rules["vein"][0]), int(rules["vein"][1]))):
				out.append(_add(s, data, used, TYPES[i % TYPES.size()], cell))
				taken.append(cell)
			break
	return out


## 1 en las casillas (`y * ancho + x`) libres y edificables con sus 8 vecinas también. Así una veta nunca corta un paso y siempre se puede
## trabajar.
static func _clear(s: GameState, used: Dictionary) -> PackedByteArray:
	var w: int = s.map.width
	var h: int = s.map.height
	var out := PackedByteArray()
	out.resize(w * h)
	out.fill(1)
	for y in h:
		for x in w:
			var p := Vector2i(x, y)
			if not used.has(p) and s.map.is_walkable(p) and s.map.is_buildable_ground(p):
				continue
			for j in range(maxi(y - 1, 0), mini(y + 1, h - 1) + 1):
				for i in range(maxi(x - 1, 0), mini(x + 1, w - 1) + 1):
					out[j * w + i] = 0
	return out


## Veta de `count` minas pegadas a partir de `first`, todas en casillas de `spots` (menos si no caben).
static func _grow(rng: RandomNumberGenerator, first: Vector2i, spots: Dictionary, count: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = [first]
	while out.size() < count:
		var next: Array[Vector2i] = []
		for c in out:
			for d in MapConnectivity.DIRS:
				if spots.has(c + d) and not out.has(c + d) and not next.has(c + d):
					next.append(c + d)
		if next.is_empty():
			break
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
