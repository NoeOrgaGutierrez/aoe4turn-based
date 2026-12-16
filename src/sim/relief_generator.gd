class_name ReliefGenerator
extends RefCounted
## Alturas del mapa (#210, parte 3): 0 llano, 1 colina, 2 meseta. Determinista por semilla y sin RNG global (hash entero
## de semilla y casilla, como `BiomeGenerator`).
##
## Las colinas salen de un ruido de valores en manchas de `relief.scale` casillas y las mesetas de otro de
## `relief.plateau_scale`. Las zonas de inicio (con `relief.start_margin` casillas de más) son siempre llanas, con un
## degradado de `relief.start_fade` casillas hacia fuera. Una meseta pegada al llano forma un acantilado; para que
## siempre se pueda subir, cada meseta lleva rampas (casillas de colina junto a su borde) cada `relief.ramp_spacing`
## casillas de borde, como mínimo una.

## Mesetas más pequeñas que esto (casillas) se bajan a colina: una meseta de 3 casillas parece un pincho.
const MIN_PLATEAU: int = 8
const DIRS8: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1),
	Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
const DIRS4: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## Casillas que son siempre llanas: la zona de inicio más su margen (`relief.start_margin`).
static func flat_radius(data: GameData) -> int:
	return data.start_radius() + int(data.relief("start_margin"))


static func fill(map: GameMap, seed_value: int, data: GameData) -> void:
	var scale: int = int(data.relief("scale"))
	var pscale: int = int(data.relief("plateau_scale"))
	var hill_t: float = data.relief("hill_threshold")
	var plateau_t: float = data.relief("plateau_threshold")
	var starts: Array[Vector2i] = data.start_positions()
	var flat: int = flat_radius(data)
	var fade: float = maxf(data.relief("start_fade"), 1.0)
	var w: int = map.width
	var factor: PackedFloat32Array = PackedFloat32Array()
	factor.resize(w * map.height)
	for y in map.height:
		for x in w:
			var d: int = 1000000
			for s in starts:
				d = mini(d, maxi(absi(x - s.x), absi(y - s.y)))
			var f: float = clampf(float(d - flat) / fade, 0.0, 1.0)
			factor[y * w + x] = f
			var p := Vector2i(x, y)
			var e: int = 0
			if f > 0.0 and map.get_terrain(p) != GameMap.TERRAIN_WATER:
				var n1: float = 0.7 * BiomeGenerator._noise(seed_value + 7001, p, scale) \
					+ 0.3 * BiomeGenerator._noise(seed_value + 7002, p, maxi(scale / 3, 2))
				var n2: float = 0.75 * BiomeGenerator._noise(seed_value + 7003, p, pscale) \
					+ 0.25 * BiomeGenerator._noise(seed_value + 7004, p, maxi(pscale / 3, 2))
				if n2 * f > plateau_t:
					e = 2
				elif n1 * f > hill_t:
					e = 1
			map.set_elevation(p, e)
	_remove_specks(map)
	_ramps(map, int(data.relief("ramp_spacing")), factor)


## Baja a colina las mesetas diminutas y quita las colinas de una casilla suelta.
static func _remove_specks(map: GameMap) -> void:
	for comp: Array in components(map, 2):
		if comp.size() < MIN_PLATEAU:
			for c: Vector2i in comp:
				map.set_elevation(c, 1)
	for y in map.height:
		for x in map.width:
			var p := Vector2i(x, y)
			if map.get_elevation(p) != 1:
				continue
			var lone: bool = true
			for d in DIRS4:
				if map.elevation_or_flat(p + d) >= 1:
					lone = false
					break
			if lone:
				map.set_elevation(p, 0)


## Componentes (8 vecinos) de casillas con altura `level`, en orden de barrido.
static func components(map: GameMap, level: int) -> Array:
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(map.width * map.height)
	var out: Array = []
	for y in map.height:
		for x in map.width:
			var start := Vector2i(x, y)
			if seen[y * map.width + x] != 0 or map.get_elevation(start) != level:
				continue
			var comp: Array[Vector2i] = []
			var stack: Array[Vector2i] = [start]
			seen[y * map.width + x] = 1
			while not stack.is_empty():
				var c: Vector2i = stack.pop_back()
				comp.append(c)
				for d in DIRS8:
					var q: Vector2i = c + d
					if map.in_bounds(q) and seen[q.y * map.width + q.x] == 0 and map.get_elevation(q) == level:
						seen[q.y * map.width + q.x] = 1
						stack.append(q)
			out.append(comp)
	return out


## Rampas: en el borde de cada meseta que toca el llano, una cada `spacing` casillas (distancia de cuadrícula) y como mínimo
## una. Una rampa sube a colina las casillas llanas pegadas a una casilla del borde.
static func _ramps(map: GameMap, spacing: int, factor: PackedFloat32Array) -> void:
	for comp: Array in components(map, 2):
		var edge: Array[Vector2i] = []
		for c: Vector2i in comp:
			for d in DIRS8:
				if map.in_bounds(c + d) and map.get_elevation(c + d) == 0:
					edge.append(c)
					break
		edge.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
		var ramps: Array[Vector2i] = []
		for c in edge:
			var near: bool = false
			for r in ramps:
				if maxi(absi(c.x - r.x), absi(c.y - r.y)) < spacing:
					near = true
					break
			if near:
				continue
			ramps.append(c)
			for d in DIRS8:
				var q: Vector2i = c + d
				if map.in_bounds(q) and map.get_elevation(q) == 0 and map.get_terrain(q) != GameMap.TERRAIN_WATER \
						and factor[q.y * map.width + q.x] > 0.0:
					map.set_elevation(q, 1)
