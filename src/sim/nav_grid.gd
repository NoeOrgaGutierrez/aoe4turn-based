class_name NavGrid
extends RefCounted
## Navegación fina (spec 165, US2). Los obstáculos son formas reales (rectángulos reducidos para
## edificios y agua, círculos para recursos) y la unidad un círculo de `radius`. Sobre ellos hay una
## rejilla de nodos cada 1/`subdivision` de casilla (los nodos incluyen las líneas de casilla, así un
## paso estrecho entre edificios contiguos tiene nodos), un A* de 8 vecinos con coste euclídeo y un
## suavizado por barrido de círculo. Todo es determinista: orden fijo de vecinos y, a igual coste,
## menor índice (menor y, luego x). `extra_circles` son círculos temporales `Vector3(x, y, radio)`
## (p. ej. otras unidades).

const NO_POINT := Vector2(-1.0, -1.0)
## Llegada: distancia al destino por debajo de la cual la unidad se da por llegada.
const ARRIVE_EPS := 0.001
const SHAPE_RECT := "rect"
const SHAPE_CIRCLE := "circle"
const OWNER_BUILDING := "building"
const OWNER_RESOURCE := "resource"
const OWNER_TERRAIN := "terrain"
## Tolerancia al comparar distancias (el redondeo a 1/1000 de las posiciones no debe expulsar a nadie).
const CLEAR_TOL := 0.001
const UNIT_TOL := 0.0005
const NEIGHBORS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
]
static var _DX := PackedInt32Array([0, 1, 1, 1, 0, -1, -1, -1])
static var _DY := PackedInt32Array([-1, -1, 0, 1, 1, 1, 0, -1])
const _IDX_BITS := 22
const _IDX_MASK := (1 << _IDX_BITS) - 1
const _INF := 1.0e30
const _SQRT2 := 1.41421356
## Peso ligero de la heurística: rompe empates hacia el destino y reduce mucho la búsqueda (ruta
## como máximo un 5 % más larga que la óptima; el suavizado la recorta).
const _H_WEIGHT := 1.05

var width: int = 0
var height: int = 0
var radius: float = 0.2
var subdivision: int = 4
var step: float = 0.25
var obstacles: Array = []
var _bboxes: Array[Rect2] = []
var _buckets: Dictionary = {}
var _nw: int = 0
var _nh: int = 0
var _free: PackedByteArray = PackedByteArray()


static func rect_obstacle(rect: Rect2, owner: String, id: int = -1) -> Dictionary:
	return {"shape": SHAPE_RECT, "rect": rect, "owner": owner, "id": id}


static func circle_obstacle(center: Vector2, r: float, owner: String, id: int = -1) -> Dictionary:
	return {"shape": SHAPE_CIRCLE, "center": center, "r": r, "owner": owner, "id": id}


static func build(map: GameMap, obstacles: Array, radius: float, subdivision: int) -> NavGrid:
	var g := NavGrid.new()
	g.width = map.width
	g.height = map.height
	g.radius = radius
	g.subdivision = maxi(subdivision, 1)
	g.step = 1.0 / float(g.subdivision)
	g.obstacles = obstacles
	g._nw = g.width * g.subdivision + 1
	g._nh = g.height * g.subdivision + 1
	g._index()
	g._compute_free()
	return g


## Longitud de la poligonal que parte de `from` y pasa por `pts`.
static func path_length(from: Vector2, pts: Array[Vector2]) -> float:
	var total: float = 0.0
	var cur: Vector2 = from
	for p in pts:
		total += cur.distance_to(p)
		cur = p
	return total


## ¿Cabe el círculo de la unidad centrado en `p` (dentro del mapa, sin tocar obstáculos ni círculos extra)?
func point_clear(p: Vector2, extras: Array = []) -> bool:
	if not _in_bounds(p):
		return false
	var area := Rect2(p - Vector2(radius, radius), Vector2(radius, radius) * 2.0)
	for i in _near(area):
		if _hits(obstacles[i], p, radius):
			return false
	for e: Vector3 in extras:
		if Vector2(e.x, e.y).distance_to(p) < e.z + radius - UNIT_TOL:
			return false
	return true


## ¿Recorre el círculo de la unidad el segmento `from`→`to` sin tocar obstáculos?
func sweep_clear(from: Vector2, to: Vector2, extras: Array = []) -> bool:
	if not _in_bounds(from) or not _in_bounds(to):
		return false
	var area := Rect2(from, Vector2.ZERO).expand(to).grow(radius)
	for i in _near(area):
		if _seg_hits(obstacles[i], from, to):
			return false
	for e: Vector3 in extras:
		var c := Vector2(e.x, e.y)
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(c, from, to)
		if q.distance_to(c) < e.z + radius - UNIT_TOL:
			return false
	return true


## Ruta de `from` a `to` sin incluir `from`: línea recta si está libre; si no, A* suavizado. Vacía si
## no hay ruta o si ya está en `to`.
func find_path(from: Vector2, to: Vector2, extras: Array = []) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if from.distance_to(to) <= ARRIVE_EPS:
		return out
	if sweep_clear(from, to, extras):
		out.append(to)
		return out
	var start: Vector2i = _node_of(from)
	var goal: Vector2i = _goal_node(to, extras)
	if goal.x < 0:
		return out
	var pts: Array[Vector2] = []
	if start != goal:
		var nodes: Array[Vector2i] = _astar(start, goal, extras)
		if nodes.is_empty():
			return out
		for i in nodes.size():
			var last: bool = i == nodes.size() - 1
			if last or nodes[i] - (nodes[i - 1] if i > 0 else start) != nodes[i + 1] - nodes[i]:
				pts.append(Vector2(nodes[i]) * step)
	if pts.is_empty() or pts[pts.size() - 1].distance_to(to) > ARRIVE_EPS:
		pts.append(to)
	else:
		pts[pts.size() - 1] = to
	var cur: Vector2 = from
	var i: int = 0
	while i < pts.size():
		var j: int = pts.size() - 1
		while j > i and not sweep_clear(cur, pts[j], extras):
			j -= 1
		out.append(pts[j])
		cur = pts[j]
		i = j + 1
	return out


## Punto libre más cercano a `target` (llevado antes al mapa válido): él mismo si cabe; si no, el nodo
## libre más cercano (empate: menor y, luego x). `NO_POINT` si no hay ninguno.
func nearest_free(target: Vector2, extras: Array = []) -> Vector2:
	var t := Vector2(clampf(target.x, radius, maxf(width - radius, radius)),
		clampf(target.y, radius, maxf(height - radius, radius)))
	t = _round(t)
	if point_clear(t, extras):
		return t
	var c: Vector2i = _node_of(t)
	var best := Vector2i(-1, -1)
	var best_d: float = _INF
	var max_ring: int = maxi(_nw, _nh)
	for d in range(0, max_ring + 1):
		for y in range(c.y - d, c.y + d + 1):
			if y < 0 or y >= _nh:
				continue
			var edge_row: bool = absi(y - c.y) == d
			var x: int = c.x - d
			while x <= c.x + d:
				if x >= 0 and x < _nw and _node_free(Vector2i(x, y), extras):
					var dist: float = (Vector2(x, y) * step).distance_to(t)
					if dist < best_d - 1e-9 or (absf(dist - best_d) <= 1e-9 and \
							(y < best.y or (y == best.y and x < best.x))):
						best_d = dist
						best = Vector2i(x, y)
				x += 1 if edge_row else maxi(2 * d, 1)
		if best.x >= 0 and best_d <= (d + 0.5) * step:
			break
	if best.x < 0:
		return NO_POINT
	return _round(Vector2(best) * step)


## Punto alcanzable desde `from` más cercano a `target` (relleno por anchura sobre los nodos libres;
## empate: menor y, luego x). Sirve cuando el destino está rodeado o encerrado (FR-009).
func nearest_reachable(from: Vector2, target: Vector2, extras: Array = []) -> Vector2:
	var seen := PackedByteArray()
	seen.resize(_nw * _nh)
	var start: Vector2i = _node_of(from)
	var queue: Array[int] = [start.y * _nw + start.x]
	seen[queue[0]] = 1
	var head: int = 0
	var best: int = -1
	var best_d: float = _INF
	while head < queue.size():
		var idx: int = queue[head]
		head += 1
		var cx: int = idx % _nw
		var cy: int = idx / _nw
		var d: float = (Vector2(cx, cy) * step).distance_to(target)
		if d < best_d - 1e-9 or (absf(d - best_d) <= 1e-9 and idx < best):
			best_d = d
			best = idx
		for dir in NEIGHBORS:
			var n := Vector2i(cx + dir.x, cy + dir.y)
			if not _node_free(n, extras):
				continue
			var ni: int = n.y * _nw + n.x
			if seen[ni] == 1:
				continue
			if dir.x != 0 and dir.y != 0 and (not _node_free(Vector2i(cx + dir.x, cy), extras) \
					or not _node_free(Vector2i(cx, cy + dir.y), extras)):
				continue
			seen[ni] = 1
			queue.append(ni)
	if best < 0:
		return NO_POINT
	return _round(Vector2(best % _nw, best / _nw) * step)


## Campo de distancias desde `from` por los nodos libres (Dijkstra, 8 vecinos, coste euclídeo en
## casillas) hasta `max_dist`. Devuelve un arreglo por índice de nodo (`y * node_width() + x`) con -1 en
## los nodos no alcanzados. Determinista: el empate se resuelve por menor índice.
func distance_field(from: Vector2, max_dist: float) -> PackedFloat32Array:
	var dist := PackedFloat32Array()
	dist.resize(_nw * _nh)
	dist.fill(-1.0)
	var start: Vector2i = _node_of(from)
	if not _node_free(start, []):
		return dist
	var best := PackedFloat32Array()
	best.resize(_nw * _nh)
	best.fill(_INF)
	var si: int = start.y * _nw + start.x
	best[si] = (Vector2(start) * step).distance_to(from)
	var heap: Array[int] = []
	_push(heap, (_key(best[si]) << _IDX_BITS) | si)
	while not heap.is_empty():
		var idx: int = _pop(heap) & _IDX_MASK
		if dist[idx] >= 0.0:
			continue
		dist[idx] = best[idx]
		var cx: int = idx % _nw
		var cy: int = idx / _nw
		for k in 8:
			var nx: int = cx + _DX[k]
			var ny: int = cy + _DY[k]
			if nx < 0 or ny < 0 or nx >= _nw or ny >= _nh:
				continue
			var ni: int = ny * _nw + nx
			if _free[ni] == 0 or dist[ni] >= 0.0:
				continue
			var cost: float = 1.0
			if _DX[k] != 0 and _DY[k] != 0:
				if _free[cy * _nw + nx] == 0 or _free[ny * _nw + cx] == 0:
					continue
				cost = _SQRT2
			var ng: float = best[idx] + cost * step
			if ng > max_dist + 1e-6 or ng >= best[ni] - 1e-6:
				continue
			best[ni] = ng
			_push(heap, (_key(ng) << _IDX_BITS) | ni)
	return dist


## Nodos por fila de la rejilla fina (para indexar `distance_field`).
func node_width() -> int:
	return _nw


## Posición (en casillas) del nodo de índice `i`.
func node_pos(i: int) -> Vector2:
	return Vector2(i % _nw, i / _nw) * step


# --- construcción ---------------------------------------------------------------------------

func _index() -> void:
	for i in obstacles.size():
		var o: Dictionary = obstacles[i]
		var bb: Rect2
		if o["shape"] == SHAPE_RECT:
			bb = o["rect"]
		else:
			var c: Vector2 = o["center"]
			var r: float = o["r"]
			bb = Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0)
		_bboxes.append(bb)
		for cy in range(maxi(floori(bb.position.y), 0), mini(floori(bb.end.y), height - 1) + 1):
			for cx in range(maxi(floori(bb.position.x), 0), mini(floori(bb.end.x), width - 1) + 1):
				var key: int = cy * width + cx
				if not _buckets.has(key):
					_buckets[key] = []
				(_buckets[key] as Array).append(i)


func _compute_free() -> void:
	_free.resize(_nw * _nh)
	_free.fill(1)
	var ix_min: int = ceili(radius / step - 1e-9)
	var ix_max: int = floori((width - radius) / step + 1e-9)
	var iy_min: int = ceili(radius / step - 1e-9)
	var iy_max: int = floori((height - radius) / step + 1e-9)
	for iy in _nh:
		var row_bad: bool = iy < iy_min or iy > iy_max
		for ix in _nw:
			if row_bad or ix < ix_min or ix > ix_max:
				_free[iy * _nw + ix] = 0
	for i in obstacles.size():
		var bb: Rect2 = _bboxes[i]
		var x0: int = maxi(ceili((bb.position.x - radius) / step), 0)
		var x1: int = mini(floori((bb.end.x + radius) / step), _nw - 1)
		var y0: int = maxi(ceili((bb.position.y - radius) / step), 0)
		var y1: int = mini(floori((bb.end.y + radius) / step), _nh - 1)
		var o: Dictionary = obstacles[i]
		for iy in range(y0, y1 + 1):
			for ix in range(x0, x1 + 1):
				if _hits(o, Vector2(ix, iy) * step, radius):
					_free[iy * _nw + ix] = 0


# --- geometría ------------------------------------------------------------------------------

func _in_bounds(p: Vector2) -> bool:
	return p.x >= radius - CLEAR_TOL and p.y >= radius - CLEAR_TOL \
		and p.x <= width - radius + CLEAR_TOL and p.y <= height - radius + CLEAR_TOL


## Índices de los obstáculos cuyas casillas tocan `area` (pueden repetirse: solo se usan para
## comprobaciones booleanas, que no dependen del orden).
func _near(area: Rect2) -> Array:
	var out: Array = []
	var x0: int = maxi(floori(area.position.x), 0)
	var x1: int = mini(floori(area.end.x), width - 1)
	for cy in range(maxi(floori(area.position.y), 0), mini(floori(area.end.y), height - 1) + 1):
		var row: int = cy * width
		for cx in range(x0, x1 + 1):
			var list: Variant = _buckets.get(row + cx)
			if list != null:
				out.append_array(list)
	return out


## ¿Solapa un círculo de radio `rr` centrado en `p` con el obstáculo `o`?
static func _hits(o: Dictionary, p: Vector2, rr: float) -> bool:
	if o["shape"] == SHAPE_RECT:
		var rc: Rect2 = o["rect"]
		var q := Vector2(clampf(p.x, rc.position.x, rc.end.x), clampf(p.y, rc.position.y, rc.end.y))
		return q.distance_to(p) < rr - CLEAR_TOL
	var c: Vector2 = o["center"]
	return p.distance_to(c) < float(o["r"]) + rr - CLEAR_TOL


## ¿Solapa el círculo que recorre `a`→`b` con el obstáculo `o`?
func _seg_hits(o: Dictionary, a: Vector2, b: Vector2) -> bool:
	if o["shape"] == SHAPE_RECT:
		return _seg_rect_dist(a, b, o["rect"]) < radius - CLEAR_TOL
	var c: Vector2 = o["center"]
	return Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c) < float(o["r"]) + radius - CLEAR_TOL


## Distancia mínima entre el segmento `a`→`b` y el rectángulo `rc` (0 si se tocan).
static func _seg_rect_dist(a: Vector2, b: Vector2, rc: Rect2) -> float:
	if rc.has_point(a) or rc.has_point(b):
		return 0.0
	var corners: Array[Vector2] = [rc.position, Vector2(rc.end.x, rc.position.y), rc.end,
		Vector2(rc.position.x, rc.end.y)]
	var best: float = _INF
	for k in 4:
		var c1: Vector2 = corners[k]
		var c2: Vector2 = corners[(k + 1) % 4]
		if Geometry2D.segment_intersects_segment(a, b, c1, c2) != null:
			return 0.0
		best = minf(best, Geometry2D.get_closest_point_to_segment(a, c1, c2).distance_to(a))
		best = minf(best, Geometry2D.get_closest_point_to_segment(b, c1, c2).distance_to(b))
		best = minf(best, Geometry2D.get_closest_point_to_segment(c1, a, b).distance_to(c1))
		best = minf(best, Geometry2D.get_closest_point_to_segment(c2, a, b).distance_to(c2))
	return best


static func _round(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x * 1000.0) / 1000.0, roundf(p.y * 1000.0) / 1000.0)


# --- A* -------------------------------------------------------------------------------------

func _node_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(roundi(p.x / step), 0, _nw - 1), clampi(roundi(p.y / step), 0, _nh - 1))


func _node_free(n: Vector2i, extras: Array) -> bool:
	if n.x < 0 or n.y < 0 or n.x >= _nw or n.y >= _nh or _free[n.y * _nw + n.x] == 0:
		return false
	if extras.is_empty():
		return true
	var p: Vector2 = Vector2(n) * step
	for e: Vector3 in extras:
		if Vector2(e.x, e.y).distance_to(p) < e.z + radius - UNIT_TOL:
			return false
	return true


## ¿No solapa el nodo (nx, ny) con ningún círculo extra?
func _extras_ok(nx: int, ny: int, extras: Array) -> bool:
	var p := Vector2(nx, ny) * step
	for e: Vector3 in extras:
		if Vector2(e.x, e.y).distance_to(p) < e.z + radius - UNIT_TOL:
			return false
	return true


## Nodo libre de destino: el más cercano a `to` entre el suyo y sus 8 vecinos (empate: menor y, luego x).
func _goal_node(to: Vector2, extras: Array) -> Vector2i:
	var c: Vector2i = _node_of(to)
	var best := Vector2i(-1, -1)
	var best_d: float = _INF
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var n := Vector2i(c.x + dx, c.y + dy)
			if not _node_free(n, extras):
				continue
			var d: float = (Vector2(n) * step).distance_to(to)
			if d < best_d - 1e-9:
				best_d = d
				best = n
	return best


func _astar(start: Vector2i, goal: Vector2i, extras: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var total: int = _nw * _nh
	var g := PackedFloat32Array()
	g.resize(total)
	g.fill(_INF)
	var came := PackedInt32Array()
	came.resize(total)
	came.fill(-1)
	var closed := PackedByteArray()
	closed.resize(total)
	var si: int = start.y * _nw + start.x
	var gi: int = goal.y * _nw + goal.x
	var heap: Array[int] = []
	var has_extras: bool = not extras.is_empty()
	g[si] = 0.0
	_push(heap, (_key(_h(start, goal) * _H_WEIGHT) << _IDX_BITS) | si)
	while not heap.is_empty():
		var idx: int = _pop(heap) & _IDX_MASK
		if closed[idx] == 1:
			continue
		closed[idx] = 1
		if idx == gi:
			break
		var cx: int = idx % _nw
		var cy: int = idx / _nw
		var gc: float = g[idx]
		for k in 8:
			var nx: int = cx + _DX[k]
			var ny: int = cy + _DY[k]
			if nx < 0 or ny < 0 or nx >= _nw or ny >= _nh:
				continue
			var ni: int = ny * _nw + nx
			if _free[ni] == 0 or closed[ni] == 1:
				continue
			if has_extras and not _extras_ok(nx, ny, extras):
				continue
			var cost: float = 1.0
			if _DX[k] != 0 and _DY[k] != 0:
				var ax: int = cy * _nw + nx
				var ay: int = ny * _nw + cx
				if _free[ax] == 0 or _free[ay] == 0:
					continue
				if has_extras and not (_extras_ok(nx, cy, extras) and _extras_ok(cx, ny, extras)):
					continue
				cost = _SQRT2
			var ng: float = gc + cost
			if ng < g[ni] - 1e-6:
				g[ni] = ng
				came[ni] = idx
				_push(heap, (_key(ng + _h(Vector2i(nx, ny), goal) * _H_WEIGHT) << _IDX_BITS) | ni)
	if came[gi] < 0:
		return out
	var c: int = gi
	while c != si:
		out.append(Vector2i(c % _nw, c / _nw))
		c = came[c]
	out.reverse()
	return out


static func _key(f: float) -> int:
	return int(f * 64.0)


static func _h(a: Vector2i, b: Vector2i) -> float:
	var dx: int = absi(a.x - b.x)
	var dy: int = absi(a.y - b.y)
	return float(maxi(dx, dy)) + (_SQRT2 - 1.0) * float(mini(dx, dy))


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
