class_name Pathfinder
extends RefCounted
## A* propio de 8 direcciones sobre la cuadrícula lógica (research.md, Pathfinding).
## Coste 1 por paso (diagonal incluida), sin cortar esquinas entre dos bloqueos y con
## desempates deterministas: orden fijo de vecinos y, a igual coste, menor y y luego x.

const NO_CELL := Vector2i(-1, -1)
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
]
const NO_POINT := Vector2(-1.0, -1.0)
## Llegada: distancia al destino por debajo de la cual la unidad se da por llegada.
const ARRIVE_EPS := 0.001
const SAMPLE_STEP := 0.1
const SEARCH_RINGS := 30
static var _offsets: Array[Vector2i] = []
const _CELL_BITS := 24
const _CELL_MASK := (1 << _CELL_BITS) - 1


## Camino de `from` a `to` sin incluir `from`. Vacío si no hay ruta (o si from == to).
## `extra_blocked` (casilla -> cualquier valor) añade bloqueos temporales, p. ej. unidades.
static func find_path(map: GameMap, from: Vector2i, to: Vector2i, extra_blocked: Dictionary = {},
		strict_corners: bool = false) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if from == to or not map.is_walkable(to) or extra_blocked.has(to) or not map.in_bounds(from):
		return result
	var w: int = map.width
	var goal: int = to.y * w + to.x
	var start: int = from.y * w + from.x
	var g: Dictionary = {start: 0}
	var came: Dictionary = {}
	var closed: Dictionary = {}
	var heap: Array[int] = []
	_push(heap, (_h(from, to) << _CELL_BITS) | start)
	while not heap.is_empty():
		var idx: int = _pop(heap) & _CELL_MASK
		if closed.has(idx):
			continue
		closed[idx] = true
		if idx == goal:
			break
		var cur := Vector2i(idx % w, idx / w)
		for d in NEIGHBORS:
			var n: Vector2i = cur + d
			if not map.is_walkable(n) or extra_blocked.has(n):
				continue
			if d.x != 0 and d.y != 0:
				var a := Vector2i(cur.x + d.x, cur.y)
				var b := Vector2i(cur.x, cur.y + d.y)
				var sa: bool = _solid(map, a, extra_blocked)
				var sb: bool = _solid(map, b, extra_blocked)
				if (sa or sb) if strict_corners else (sa and sb):
					continue
			var ni: int = n.y * w + n.x
			if closed.has(ni):
				continue
			var ng: int = int(g[idx]) + 1
			if not g.has(ni) or ng < int(g[ni]):
				g[ni] = ng
				came[ni] = idx
				_push(heap, ((ng + _h(n, to)) << _CELL_BITS) | ni)
	if not came.has(goal):
		return result
	var c: int = goal
	while c != start:
		result.append(Vector2i(c % w, c / w))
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


## ¿Cabe un círculo de radio `r` centrado en `p` sin tocar casillas no transitables? (US1: los
## obstáculos son casillas completas; la navegación fina los sustituye en la US2.)
static func point_clear(map: GameMap, p: Vector2, r: float) -> bool:
	for cy in range(floori(p.y - r), floori(p.y + r) + 1):
		for cx in range(floori(p.x - r), floori(p.x + r) + 1):
			if map.is_walkable(Vector2i(cx, cy)):
				continue
			var nearest := Vector2(clampf(p.x, cx, cx + 1), clampf(p.y, cy, cy + 1))
			if nearest.distance_squared_to(p) < r * r:
				return false
	return true


## ¿Recorre el círculo de radio `r` el segmento `a`→`b` sin tocar obstáculos? (muestreo cada 0.1)
static func line_clear(map: GameMap, a: Vector2, b: Vector2, r: float) -> bool:
	var n: int = maxi(ceili(a.distance_to(b) / SAMPLE_STEP), 1)
	for i in n + 1:
		if not point_clear(map, a.lerp(b, float(i) / float(n)), r):
			return false
	return true


## Ruta continua de `from` a `to` (sin incluir `from`): línea recta si está libre; si no, A* por
## casillas suavizado (la unidad corta por el camino más directo). Vacía si no hay ruta o si ya está
## en `to`. `extra_blocked` bloquea casillas solo para el A*, que no corta esquinas para que el círculo de la unidad quepa.
static func find_path_points(map: GameMap, from: Vector2, to: Vector2, r: float,
		extra_blocked: Dictionary = {}) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if from.distance_to(to) <= ARRIVE_EPS:
		return out
	if line_clear(map, from, to, r):
		out.append(to)
		return out
	var cells: Array[Vector2i] = find_path(map, Vector2i(floori(from.x), floori(from.y)),
		Vector2i(floori(to.x), floori(to.y)), extra_blocked, true)
	if cells.is_empty():
		return out
	var pts: Array[Vector2] = []
	for c in cells:
		pts.append(Vector2(c.x + 0.5, c.y + 0.5))
	pts[pts.size() - 1] = to
	var cur: Vector2 = from
	var i: int = 0
	while i < pts.size():
		var j: int = pts.size() - 1
		while j > i and not line_clear(map, cur, pts[j], r):
			j -= 1
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	return out


## Longitud de la poligonal que parte de `from` y pasa por `pts`.
static func path_length(from: Vector2, pts: Array[Vector2]) -> float:
	var total: float = 0.0
	var cur: Vector2 = from
	for p in pts:
		total += cur.distance_to(p)
		cur = p
	return total


## Punto libre más cercano a `target`: él mismo si cabe un círculo de radio `r` y ninguna de
## las posiciones `others` está a menos de 2·r; si no, el más cercano de una rejilla de paso `r`
## (empate: menor y, luego x). `NO_POINT` si no hay ninguno en el entorno.
static func nearest_free_point(map: GameMap, target: Vector2, others: Array[Vector2], r: float) -> Vector2:
	var t := Vector2(clampf(target.x, 0.0, map.width - 0.001), clampf(target.y, 0.0, map.height - 0.001))
	t = Vector2(roundf(t.x * 1000.0) / 1000.0, roundf(t.y * 1000.0) / 1000.0)
	if _spot_free(map, t, others, r):
		return t
	if _offsets.is_empty():
		for j in range(-SEARCH_RINGS, SEARCH_RINGS + 1):
			for i in range(-SEARCH_RINGS, SEARCH_RINGS + 1):
				_offsets.append(Vector2i(i, j))
		_offsets.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
			var da: int = a.x * a.x + a.y * a.y
			var db: int = b.x * b.x + b.y * b.y
			if da != db:
				return da < db
			return a.y < b.y or (a.y == b.y and a.x < b.x))
	for o in _offsets:
		var p: Vector2 = t + Vector2(o) * r
		p = Vector2(roundf(p.x * 1000.0) / 1000.0, roundf(p.y * 1000.0) / 1000.0)
		if _spot_free(map, p, others, r):
			return p
	return NO_POINT


static func _spot_free(map: GameMap, p: Vector2, others: Array[Vector2], r: float) -> bool:
	if not map.in_bounds(Vector2i(floori(p.x), floori(p.y))) or not point_clear(map, p, r):
		return false
	for o in others:
		if o.distance_to(p) < 2.0 * r - 0.0005:
			return false
	return true


static func _solid(map: GameMap, p: Vector2i, extra: Dictionary) -> bool:
	return not map.is_walkable(p) or extra.has(p)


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
