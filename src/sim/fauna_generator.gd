class_name FaunaGenerator
extends RefCounted
## Fauna prehistórica del mapa (`data/fauna.json` y `fauna` de cada tipo de `data/map_types.json`): manadas de mamuts y
## ciervos (recursos de comida cazables por aldeanos) y guaridas de lobos (unidades neutrales que atacan a lo que se
## acerque, como los campamentos de saqueadores).
##
## Todo se coloca en pares espejados (giro de 180°): cada lado del mapa tiene lo mismo. Usa su propio generador sembrado
## con la semilla y el tipo de mapa, así no cambia lo que ya colocan los demás generadores.

## Intentos de buscar el punto de cada manada o guarida.
const TRIES: int = 400


## Coloca las manadas y las guaridas. `used`: casillas ocupadas (se actualiza). `reach`: casillas a las que se llega
## andando desde las bases (solo se coloca en ellas, para que todo sea alcanzable).
static func place(s: GameState, data: GameData, used: Dictionary, reach: PackedByteArray, map_type: String) -> void:
	var counts: Dictionary = data.map_type(map_type).get("fauna", {})
	if counts.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.seed, "fauna", map_type])
	var herds: Array[Vector2i] = []
	for kind in _animal_kinds(data):
		var total: int = MapTypes.scaled(int(counts.get(kind, 0)), s.map.width, s.map.height)
		var pairs: int = (total + 1) / 2
		var near_count: int = 0
		if kind == "deer" and pairs > 0: # cada base, con caza a mano; por parejas, basta la mitad si van enfrentadas
			var n: int = data.start_positions().size()
			near_count = n / 2 if n % 2 == 0 else n
			pairs = maxi(pairs, near_count)
		for i in pairs:
			# Las primeras parejas de ciervos quedan a una distancia razonable de las bases: caza a mano desde el principio.
			var anchor: Vector2i = _herd(s, data, rng, kind, used, reach, herds, i if i < near_count else -1)
			if anchor != Pathfinder.NO_CELL:
				herds.append(anchor)
				herds.append(MapGenerator.mirror(anchor, Vector2i(s.map.width, s.map.height)))
	var dens: int = (MapTypes.scaled(int(counts.get("wolf_den", 0)), s.map.width, s.map.height) + 1) / 2
	for i in dens:
		_den(s, data, rng, used, reach, herds)


## Animales de `fauna.json` en orden alfabético (el orden de un diccionario no debe decidir el resultado).
static func _animal_kinds(data: GameData) -> Array[String]:
	var out: Array[String] = []
	for k in data.fauna_data.get("animals", {}):
		out.append(String(k))
	out.sort()
	return out


## Coloca una manada de `kind` y su espejo. `near` >= 0: junto a esa base. Devuelve el punto central de la manada o NO_CELL si no cabe.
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
		if not _pair_ok(s, used, reach, allowed, p):
			continue
		if _too_near(p, starts, zone, size):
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
			if cells.has(q) or MapGenerator.mirror(q, size) in cells or not _pair_ok(s, used, reach, allowed, q):
				continue
			if _too_near(q, starts, zone, size):
				continue
			cells.append(q)
		for c in cells:
			_add(s, data, used, kind, c)
			_add(s, data, used, kind, MapGenerator.mirror(c, size))
		return p
	return Pathfinder.NO_CELL


## Coloca una guarida de lobos y su espejo, cerca de una manada (a `distance` de ella; la presa atrae al depredador) o,
## si no hay sitio, donde quepa, siempre lejos de las bases y de otros campamentos.
static func _den(s: GameState, data: GameData, rng: RandomNumberGenerator, used: Dictionary, reach: PackedByteArray,
		herds: Array[Vector2i]) -> void:
	var cfg: Dictionary = data.fauna_data["wolf_den"]
	var unit: String = String(cfg["unit"])
	var camps: Dictionary = data.raider_camps()
	var size := Vector2i(s.map.width, s.map.height)
	var starts: Array[Vector2i] = data.start_positions()
	var dist: Array = cfg["distance"]
	var others: Array[Vector2i] = []
	for id in s.units:
		var u: Unit = s.units[id]
		if u.owner == Unit.OWNER_NEUTRAL:
			others.append(u.home if u.home != Unit.NO_HOME else u.pos)
	var apart_min: int = int(camps["min_camp_distance"]) / 2
	for attempt in TRIES:
		var p: Vector2i
		if attempt < TRIES / 2 and not herds.is_empty():
			var h: Vector2i = herds[rng.randi_range(0, herds.size() - 1)]
			var d: int = rng.randi_range(int(dist[0]), int(dist[1]))
			p = h + Vector2i(rng.randi_range(-d, d), rng.randi_range(-d, d))
			if _cheb(p, h) < int(dist[0]):
				continue
		else:
			p = Vector2i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3))
		var q: Vector2i = MapGenerator.mirror(p, size)
		if not s.map.in_bounds(p) or _cheb(p, q) < apart_min:
			continue
		var min_start: int = int(camps["min_start_distance"])
		if _too_near(p, starts, min_start - 1, size):
			continue
		var apart: bool = true
		for o in others:
			if _cheb(p, o) < apart_min or _cheb(q, o) < apart_min:
				apart = false
				break
		if not apart:
			continue
		var a: Array[Vector2i] = _den_cells(s, used, reach, p, int(cfg["units"]))
		var b: Array[Vector2i] = _den_cells(s, used, reach, q, int(cfg["units"]))
		if a.size() < int(cfg["units"]) or b.size() < int(cfg["units"]):
			continue
		for cells in [a, b]:
			for c: Vector2i in cells:
				var w := Unit.create(s.new_id(), unit, c, data)
				w.owner = Unit.OWNER_NEUTRAL
				w.home = c
				s.units[w.id] = w
				used[c] = true
			others.append(cells[0])
		return


## Casillas libres y alcanzables junto a `c` para los lobos de una guarida (la propia y sus vecinas, de dentro afuera).
static func _den_cells(s: GameState, used: Dictionary, reach: PackedByteArray, c: Vector2i, count: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for ring in range(0, 3):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var p: Vector2i = c + Vector2i(dx, dy)
				if out.size() < count and s.map.in_bounds(p) and s.map.is_walkable(p) and not used.has(p) \
						and reach[p.y * s.map.width + p.x] == 1:
					out.append(p)
	return out


## ¿Están `p` o su espejo a `dist` casillas o menos de alguna base?
static func _too_near(p: Vector2i, starts: Array[Vector2i], dist: int, size: Vector2i) -> bool:
	var q: Vector2i = MapGenerator.mirror(p, size)
	return starts.any(func(s: Vector2i) -> bool: return _cheb(p, s) <= dist or _cheb(q, s) <= dist)


static func _add(s: GameState, data: GameData, used: Dictionary, kind: String, p: Vector2i) -> void:
	var r := ResourceNode.new()
	r.id = s.new_id()
	r.type = String(data.fauna_data["animals"][kind]["type"])
	r.kind = kind
	r.pos = p
	r.remaining = data.resource_amount(r.type, kind)
	s.resources[r.id] = r
	used[p] = true


## ¿Valen `p` y su espejo para un animal (libres, firmes, alcanzables y de un bioma que le gusta)?
static func _pair_ok(s: GameState, used: Dictionary, reach: PackedByteArray, allowed: Dictionary, p: Vector2i) -> bool:
	var m: Vector2i = MapGenerator.mirror(p, Vector2i(s.map.width, s.map.height))
	return p != m and _cell_ok(s, used, reach, allowed, p) and _cell_ok(s, used, reach, allowed, m)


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
