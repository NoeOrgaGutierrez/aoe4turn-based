class_name Pathfinder
extends RefCounted
## A* propio de 8 direcciones sobre la cuadrícula lógica (movimiento por casillas, #190).
## Coste 1 por paso (diagonal incluida); un paso diagonal exige las dos casillas laterales
## transitables (no se cortan esquinas). Desempates deterministas: orden fijo de vecinos y,
## a igual coste de pasos gana la ruta con menos giros y, si aún empatan, el orden de vecinos.

const NO_CELL := Vector2i(-1, -1)
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
]
const _DIRS := 9  # 8 direcciones + "sin dirección" (casilla de salida)
const NO_DIR := 8
## Coste escalado: un paso vale 1024 y un giro 1, así el giro solo desempata entre rutas igual de
## cortas (hasta 1023 giros por ruta).
const _STEP_COST := 1024
const _TURN_COST := 1
const _STATE_BITS := 32
const _STATE_MASK := (1 << _STATE_BITS) - 1


## Camino de `from` a `to` sin incluir `from`. Vacío si no hay ruta (o si from == to).
## `extra_blocked` (casilla -> cualquier valor) añade bloqueos temporales, p. ej. unidades.
static func find_path(map: GameMap, from: Vector2i, to: Vector2i, extra_blocked: Dictionary = {}) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if from == to or not map.is_walkable(to) or extra_blocked.has(to) or not map.in_bounds(from):
		return result
	var w: int = map.width
	var goal: int = to.y * w + to.x
	var start: int = (from.y * w + from.x) * _DIRS + NO_DIR
	# Estado = casilla + dirección de llegada: así el giro se puede penalizar (_TURN_COST).
	var g: Dictionary = {start: 0}
	var came: Dictionary = {}
	var closed: Dictionary = {}
	var heap: Array[int] = []
	_push(heap, ((_h(from, to) * _STEP_COST) << _STATE_BITS) | start)
	var end: int = -1
	while not heap.is_empty():
		var st: int = _pop(heap) & _STATE_MASK
		if closed.has(st):
			continue
		closed[st] = true
		var idx: int = st / _DIRS
		var dir: int = st % _DIRS
		if idx == goal:
			end = st
			break
		var cur := Vector2i(idx % w, idx / w)
		for di in NEIGHBORS.size():
			var d: Vector2i = NEIGHBORS[di]
			var n: Vector2i = cur + d
			if not map.is_walkable(n) or extra_blocked.has(n):
				continue
			if d.x != 0 and d.y != 0:
				var a := Vector2i(cur.x + d.x, cur.y)
				var b := Vector2i(cur.x, cur.y + d.y)
				# Sin cortar esquinas: las dos casillas laterales deben ser transitables (el terreno
				# y los edificios cuentan; las unidades, no).
				if not map.is_walkable(a) or not map.is_walkable(b):
					continue
			var ns: int = (n.y * w + n.x) * _DIRS + di
			if closed.has(ns):
				continue
			var ng: int = int(g[st]) + _STEP_COST + (_TURN_COST if dir != NO_DIR and dir != di else 0)
			if not g.has(ns) or ng < int(g[ns]):
				g[ns] = ng
				came[ns] = st
				_push(heap, ((ng + _h(n, to) * _STEP_COST) << _STATE_BITS) | ns)
	if end < 0:
		return result
	var c: int = end
	while c != start:
		result.append(Vector2i((c / _DIRS) % w, (c / _DIRS) / w))
		c = int(came[c])
	result.reverse()
	return result


## Casilla transitable y no ocupada más cercana a `target` (distancia de Chebyshev; empate:
## menor y y luego x). `occupied` es casilla -> cualquier valor. NO_CELL si no hay ninguna.
static func nearest_free(map: GameMap, target: Vector2i, occupied: Dictionary = {}) -> Vector2i:
	var max_d: int = maxi(map.width, map.height)
	for d in range(0, max_d + 1):
		for y in range(target.y - d, target.y + d + 1):
			var edge_row: bool = absi(y - target.y) == d
			var x: int = target.x - d
			while x <= target.x + d:
				var p := Vector2i(x, y)
				if map.is_walkable(p) and not occupied.has(p):
					return p
				x += 1 if edge_row else maxi(2 * d, 1)
	return NO_CELL


## Casilla con hueco (`counts[casilla] < capacity`) más cercana por ruta a `from` (BFS de 8 vecinos);
## empate: menor y y luego x. `from` cuenta aunque no sea transitable. NO_CELL si no hay ninguna.
static func nearest_with_room(map: GameMap, from: Vector2i, counts: Dictionary, capacity: int) -> Vector2i:
	var field: PackedInt32Array = distance_field(map, from)
	var best: Vector2i = NO_CELL
	var best_d: int = -1
	for y in map.height:
		for x in map.width:
			var d: int = field[y * map.width + x]
			if d < 0 or (best_d >= 0 and d >= best_d):
				continue
			var p := Vector2i(x, y)
			if map.is_walkable(p) and int(counts.get(p, 0)) < capacity:
				best = p
				best_d = d
	return best


## Pasos de ruta desde `from` a cada casilla (BFS de 8 vecinos, sin cortar esquinas); -1 si es
## inalcanzable. Índice `y * ancho + x`.
static func distance_field(map: GameMap, from: Vector2i) -> PackedInt32Array:
	var w: int = map.width
	var field := PackedInt32Array()
	field.resize(w * map.height)
	field.fill(-1)
	if not map.in_bounds(from):
		return field
	field[from.y * w + from.x] = 0
	var queue: Array[Vector2i] = [from]
	var head: int = 0
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		var dist: int = field[cur.y * w + cur.x]
		for d in NEIGHBORS:
			var n: Vector2i = cur + d
			if not map.is_walkable(n) or field[n.y * w + n.x] >= 0:
				continue
			if d.x != 0 and d.y != 0 and (not map.is_walkable(Vector2i(cur.x + d.x, cur.y)) \
					or not map.is_walkable(Vector2i(cur.x, cur.y + d.y))):
				continue
			field[n.y * w + n.x] = dist + 1
			queue.append(n)
	return field


static func _h(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


static func _push(heap: Array[int], v: int) -> void:
	heap.append(v)
	var i: int = heap.size() - 1
	while i > 0:
		var parent: int = (i - 1) / 2
		if heap[parent] <= heap[i]:
			break
		var t: int = heap[parent]
		heap[parent] = heap[i]
		heap[i] = t
		i = parent


static func _pop(heap: Array[int]) -> int:
	var top: int = heap[0]
	var last: int = heap.pop_back()
	if not heap.is_empty():
		heap[0] = last
		var i: int = 0
		var n: int = heap.size()
		while true:
			var l: int = 2 * i + 1
			var r: int = l + 1
			var m: int = i
			if l < n and heap[l] < heap[m]:
				m = l
			if r < n and heap[r] < heap[m]:
				m = r
			if m == i:
				break
			var t: int = heap[m]
			heap[m] = heap[i]
			heap[i] = t
			i = m
	return top
