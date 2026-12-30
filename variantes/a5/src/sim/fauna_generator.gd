class_name FaunaGenerator
extends RefCounted
## Caza del mapa (`data/fauna.json` y `fauna` de cada tipo de `data/map_types.json`): manadas de bisontes y ciervos,
## recursos de comida que cazan los aldeanos.
##
## Al azar por todo el mapa, salvo una manada de ciervos cerca de cada base. Usa su propio generador sembrado con la semilla y
## el tipo de mapa, así no cambia lo que ya colocan los demás generadores.

## Intentos de buscar el punto de cada manada.
const TRIES: int = 400


## Coloca las manadas. `used`: casillas ocupadas (se actualiza). `reach`: casillas a las que se llega
## andando desde las bases (solo se coloca en ellas, para que todo sea alcanzable). `counts`: manadas de cada animal (`fauna` del mapa).
static func place(s: GameState, data: GameData, used: Dictionary, reach: PackedByteArray, map_type: String,
		counts: Dictionary) -> void:
	if counts.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed, "fauna", map_type])
	var herds: Array[Vector2i] = []
	for kind in _animal_kinds(data):
		var total: int = MapTypes.scaled(int(counts.get(kind, 0)), s.map.width, s.map.height)
		var near_count: int = 0
		if kind == "deer" and total > 0: # cada base, con caza a mano desde el principio
			near_count = data.start_positions().size()
			total = maxi(total, near_count)
		for i in total:
			var anchor: Vector2i = _herd(s, data, rng, kind, used, reach, herds, i if i < near_count else -1)
			if anchor != Pathfinder.NO_CELL:
				herds.append(anchor)


## Animales de `fauna.json` en orden alfabético (el orden de un diccionario no debe decidir el resultado).
static func _animal_kinds(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for k in data.fauna_data.get("animals", {}):
		out.append(String(k))
	out.sort()
	return out


## Coloca una manada de `kind`. `near` >= 0: junto a esa base. Devuelve el punto central de la manada o NO_CELL si no cabe.
static func _herd(s: GameState, data: GameData, rng: RandomNumberGenerator, kind: String, used: Dictionary,
		reach: PackedByteArray, herds: Array[Vector2i], near: int) -> Vector2i:
	var info: Dictionary = data.fauna_data["animals"][kind]
	var cfg: Dictionary = data.fauna_data["herds"]
	var size := Vector2i(s.map.width, s.map.height)
	var allowed: Dictionary = _allowed_biomes(data, info)
	var starts: Array[Vector2i] = data.start_positions()
	var zone: int = data.start_radius() + int(cfg["start_margin"])
	var near_max: int = data.start_radius() + int(cfg["near_start_max"])
	for attempt in TRIES:
		var p := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
		if near >= 0:
			if _cheb(p, starts[near]) > near_max:
				continue
		if not _cell_ok(s, used, reach, allowed, p):
			continue
		if not MapGenerator._far_from(p, starts, zone + 1):
			continue
		var apart: bool = true
		for h in herds:
			if _cheb(p, h) < int(cfg["min_herd_distance"]):
				apart = false
				break
		if not apart:
			continue
		var herd: Array = info["herd"]
		var wanted: int = rng.randi_range(int(herd[0]), int(herd[1]))
		var cells: Array[Vector2i] = [p]
		var spread: int = int(cfg["spread"])
		for j in 60:
			if cells.size() >= wanted:
				break
			var q: Vector2i = p + Vector2i(rng.randi_range(-spread, spread), rng.randi_range(-spread, spread))
			if cells.has(q) or not _cell_ok(s, used, reach, allowed, q):
				continue
			if not MapGenerator._far_from(q, starts, zone + 1):
				continue
			cells.append(q)
		for c in cells:
			_add(s, data, used, kind, c)
		return p
	return Pathfinder.NO_CELL


static func _add(s: GameState, data: GameData, used: Dictionary, kind: String, p: Vector2i) -> void:
	var r := ResourceNode.new()
	r.id = s.new_id()
	r.type = String(data.fauna_data["animals"][kind]["type"])
	r.kind = kind
	r.pos = p
	r.remaining = data.resource_amount(r.type, kind)
	s.resources[r.id] = r
	used[p] = true


## ¿Vale `p` para un animal (libre, firme, alcanzable y de un bioma que le gusta)?
static func _cell_ok(s: GameState, used: Dictionary, reach: PackedByteArray, allowed: Dictionary, p: Vector2i) -> bool:
	return s.map.in_bounds(p) and not used.has(p) and s.map.is_walkable(p) and s.map.is_buildable_ground(p) \
			and reach[p.y * s.map.width + p.x] == 1 and allowed.has(s.map.get_biome(p))


## Índices de bioma (de `GameData.biome_ids`) en los que vive el animal.
static func _allowed_biomes(data: GameData, info: Dictionary) -> Dictionary:
	var ids: Array[String] = data.biome_ids()
	var out: Dictionary = {}
	for b in info["biomes"]:
		var i: int = ids.find(String(b))
		if i >= 0:
			out[i] = true
	return out


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))
