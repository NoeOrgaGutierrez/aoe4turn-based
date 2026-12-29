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
## NEIGHBORS separados en x e y, para el bucle de find_path.
const _DX: PackedInt32Array = [0, 1, 1, 1, 0, -1, -1, -1]
const _DY: PackedInt32Array = [-1, -1, 0, 1, 1, 1, 0, -1]
const _DIRS := 9  # 8 direcciones + "sin dirección" (casilla de salida)
const NO_DIR := 8
## Coste escalado: un paso vale 1024 y un giro 1, así el giro solo desempata entre rutas igual de
## cortas (hasta 1023 giros por ruta).
const _STEP_COST := 1024
const _TURN_COST := 1
const _STATE_BITS := 32
const _STATE_MASK := (1 << _STATE_BITS) - 1
## Componentes ya calculadas, por lo que se puede pisar: sirven también para las copias del mapa (planes, previsión).
static var _component_cache: Array[Dictionary] = []
## Desde esta distancia la ruta se guía por los pasos reales hasta el destino: rodear un bosque o un lago deja de
## costar explorar medio mapa, y un ejército que va al mismo sitio los calcula una sola vez.
const GUIDED_FROM := 16
static var _guide_cache: Dictionary = {}
static var _from_cache: Dictionary = {} # lo último de `distance_field_from`
static var _work_g := PackedInt64Array()
static var _work_came := PackedInt32Array()
static var _work_closed := PackedByteArray()


## Camino de `from` a `to` sin incluir `from`. Vacío si no hay ruta (o si from == to).
## `extra_blocked` (casilla -> cualquier valor) añade bloqueos temporales, p. ej. unidades.
## `who` (dueño de la unidad que anda): sus puertas cuentan como transitables; sin él, todas están cerradas.
static func find_path(map: GameMap, from: Vector2i, to: Vector2i, extra_blocked: Dictionary = {},
		who: String = "") -> Array[Vector2i]:
	if map.in_bounds(from) and map.is_walkable_for(to, who) and not extra_blocked.has(to) \
			and not _connected(map, from, to, who):
		return []
	return _find_path(map, from, to, extra_blocked, who)


## Etiqueta las componentes transitables para evitar que A* explore el mapa entero en rutas imposibles.
static func _component_labels(map: GameMap, who: String) -> PackedInt32Array:
	var walk: PackedByteArray = map.walkable_grid_for(who)
	for i in _component_cache.size():
		var cached: Dictionary = _component_cache[i]
		if cached["width"] == map.width and cached["walkable"] == walk:
			if i > 0: # la última usada, la primera
				_component_cache.remove_at(i)
				_component_cache.push_front(cached)
			return cached["labels"]
	var labels: PackedInt32Array = _labels_after_opening(walk, map.width)
	if labels.is_empty():
		var framed: PackedByteArray = _framed(walk, map.width)
		labels.resize(framed.size())
		labels.fill(-1)
		var component: int = 0
		for start in framed.size():
			if framed[start] != 0 and labels[start] < 0:
				component += 1
				labels[start] = component
				_flood(framed, map.width + 2, PackedInt32Array([start]), labels, false)
		labels = _unframed(labels, map.width)
	_component_cache.push_front({"width": map.width, "walkable": walk, "labels": labels})
	if _component_cache.size() > 8:
		_component_cache.pop_back()
	return labels


## Etiquetas a partir de las últimas calculadas si lo único que ha cambiado es que se han abierto casillas (un árbol talado, una
## mina agotada) pegadas a una sola componente. Vacío si hay que calcularlas de nuevo.
static func _labels_after_opening(walk: PackedByteArray, w: int) -> PackedInt32Array:
	var none := PackedInt32Array()
	if _component_cache.is_empty() or _component_cache[0]["width"] != w:
		return none
	var before: PackedByteArray = _component_cache[0]["walkable"]
	if before.size() != walk.size():
		return none
	var labels: PackedInt32Array = _component_cache[0]["labels"].duplicate()
	for y in walk.size() / w:
		if walk.slice(y * w, (y + 1) * w) == before.slice(y * w, (y + 1) * w):
			continue
		for i in range(y * w, (y + 1) * w):
			if walk[i] == before[i]:
				continue
			if walk[i] == 0:
				return none
			var joined: int = -1
			for near: int in [i - w, i + w, i - 1 if i % w > 0 else -1, i + 1 if i % w < w - 1 else -1]:
				if near < 0 or near >= walk.size() or labels[near] < 0:
					continue
				if joined >= 0 and labels[near] != joined:
					return none
				joined = labels[near]
			if joined < 0:
				return none
			labels[i] = joined
	return labels


static func _connected(map: GameMap, from: Vector2i, to: Vector2i, who: String) -> bool:
	var labels: PackedInt32Array = _component_labels(map, who)
	var walk: PackedByteArray = map.walkable_grid_for(who)
	var target_component: int = labels[to.y * map.width + to.x]
	if target_component < 0:
		return false
	var source_index: int = from.y * map.width + from.x
	if walk[source_index] != 0:
		return labels[source_index] == target_component
	for direction in 8:
		var nx: int = from.x + _DX[direction]
		var ny: int = from.y + _DY[direction]
		if nx < 0 or ny < 0 or nx >= map.width or ny >= map.height:
			continue
		var next: int = ny * map.width + nx
		if walk[next] == 0:
			continue
		if _DX[direction] != 0 and _DY[direction] != 0 \
				and (walk[from.y * map.width + nx] == 0 or walk[ny * map.width + from.x] == 0):
			continue
		if labels[next] == target_component:
			return true
	return false


static func _find_path(map: GameMap, from: Vector2i, to: Vector2i, extra_blocked: Dictionary = {},
		who: String = "") -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if from == to or not map.is_walkable_for(to, who) or extra_blocked.has(to) or not map.in_bounds(from):
		return result
	var w: int = map.width
	var h: int = map.height
	# Arrays empaquetados en vez de diccionarios y consultas al mapa: mismo algoritmo y mismos
	# desempates (mismas rutas), varias veces más rápido. `terrain_ok`: el mapa (terreno y edificios);
	# `walk`: además sin `extra_blocked`.
	var terrain_ok: PackedByteArray = map.walkable_grid_for(who)
	var walk: PackedByteArray = terrain_ok
	if not extra_blocked.is_empty():
		walk = terrain_ok.duplicate()
		for c in extra_blocked:
			if c is Vector2i and map.in_bounds(c):
				walk[c.y * w + c.x] = 0
	var goal: int = to.y * w + to.x
	var guide := PackedInt32Array()
	if _h(from, to) >= GUIDED_FROM:
		guide = _guide(map, to, terrain_ok)
	var start: int = (from.y * w + from.x) * _DIRS + NO_DIR
	# Estado = casilla + dirección de llegada: así el giro se puede penalizar (_TURN_COST).
	var states: int = w * h * _DIRS
	# Se reutilizan de una ruta a otra (se cogen y se devuelven limpias): crearlas cuesta más que una ruta corta.
	var g: PackedInt64Array = _work_g
	var came: PackedInt32Array = _work_came
	var closed: PackedByteArray = _work_closed
	_work_g = PackedInt64Array()
	_work_came = PackedInt32Array()
	_work_closed = PackedByteArray()
	if g.size() != states:
		g.resize(states)
		g.fill(-1)
		came.resize(states)
		closed.resize(states)
		closed.fill(0)
	var used := PackedInt32Array([start])
	g[start] = 0
	var heap: Array[int] = []
	_push(heap, ((_h(from, to) * _STEP_COST) << _STATE_BITS) | start)
	var end: int = -1
	while not heap.is_empty():
		var st: int = _pop(heap) & _STATE_MASK
		if closed[st] == 1:
			continue
		closed[st] = 1
		var idx: int = st / _DIRS
		var dir: int = st % _DIRS
		if idx == goal:
			end = st
			break
		var cx: int = idx % w
		var cy: int = idx / w
		var gst: int = g[st]
		for di in 8:
			var dx: int = _DX[di]
			var dy: int = _DY[di]
			var nx: int = cx + dx
			var ny: int = cy + dy
			if nx < 0 or ny < 0 or nx >= w or ny >= h or walk[ny * w + nx] == 0:
				continue
			# Sin cortar esquinas: las dos casillas laterales deben ser transitables (el terreno
			# y los edificios cuentan; las unidades, no).
			if dx != 0 and dy != 0 and (terrain_ok[cy * w + nx] == 0 or terrain_ok[ny * w + cx] == 0):
				continue
			var ns: int = (ny * w + nx) * _DIRS + di
			if closed[ns] == 1:
				continue
			var ng: int = gst + _STEP_COST + (_TURN_COST if dir != NO_DIR and dir != di else 0)
			var old: int = g[ns]
			if old < 0 or ng < old:
				if old < 0:
					used.append(ns)
				g[ns] = ng
				came[ns] = st
				var hn: int = guide[ny * w + nx] if not guide.is_empty() else maxi(absi(nx - to.x), absi(ny - to.y))
				if hn < 0:
					continue # desde ahí no se llega
				_push(heap, ((ng + hn * _STEP_COST) << _STATE_BITS) | ns)
	var c: int = end
	while c >= 0 and c != start:
		result.append(Vector2i((c / _DIRS) % w, (c / _DIRS) / w))
		c = came[c]
	result.reverse()
	for st in used:
		g[st] = -1
		closed[st] = 0
	_work_g = g
	_work_came = came
	_work_closed = closed
	return result


## Casilla transitable y no ocupada más cercana a `target` (distancia de Chebyshev; empate:
## menor y y luego x). `occupied` es casilla -> cualquier valor. NO_CELL si no hay ninguna.
static func nearest_free(map: GameMap, target: Vector2i, occupied: Dictionary = {}, who: String = "") -> Vector2i:
	var max_d: int = maxi(map.width, map.height)
	for d in range(0, max_d + 1):
		for y in range(target.y - d, target.y + d + 1):
			var edge_row: bool = absi(y - target.y) == d
			var x: int = target.x - d
			while x <= target.x + d:
				var p := Vector2i(x, y)
				if map.is_walkable_for(p, who) and not occupied.has(p):
					return p
				x += 1 if edge_row else maxi(2 * d, 1)
	return NO_CELL


## Casilla con hueco para quien pide `capacity` (`Squads.full`) más cercana por ruta a `from` (BFS de 8 vecinos);
## empate: menor y y luego x. `from` cuenta aunque no sea transitable. NO_CELL si no hay ninguna.
## `who`: las puertas de ese dueño se cruzan al andar, pero nunca son casilla de destino.
static func nearest_with_room(map: GameMap, from: Vector2i, counts: Dictionary, capacity: int,
		who: String = "") -> Vector2i:
	if not map.in_bounds(from):
		return NO_CELL
	var walk: PackedByteArray = map.walkable_grid()
	var travel: PackedByteArray = map.walkable_grid_for(who)
	var w: int = map.width
	var h: int = map.height
	var start: int = from.y * w + from.x
	if walk[start] != 0 and not Squads.full(int(counts.get(from, 0)), capacity):
		return from
	var seen := PackedByteArray()
	seen.resize(w * h)
	seen[start] = 1
	var queue := PackedInt32Array()
	queue.resize(w * h)
	queue[0] = start
	var tail: int = 1
	var head: int = 0
	while head < tail:
		var level_end: int = tail
		var best: int = -1
		while head < level_end:
			var ci: int = queue[head]
			head += 1
			var cx: int = ci % w
			var cy: int = ci / w
			for di in 8:
				var dx: int = _DX[di]
				var dy: int = _DY[di]
				var nx: int = cx + dx
				var ny: int = cy + dy
				if nx < 0 or ny < 0 or nx >= w or ny >= h:
					continue
				var ni: int = ny * w + nx
				if travel[ni] == 0 or seen[ni] == 1:
					continue
				if dx != 0 and dy != 0 and (travel[cy * w + nx] == 0 or travel[ny * w + cx] == 0):
					continue
				seen[ni] = 1
				queue[tail] = ni
				tail += 1
				if walk[ni] != 0 and (best < 0 or ni < best) \
						and not Squads.full(int(counts.get(Vector2i(nx, ny), 0)), capacity):
					best = ni
		if best >= 0:
			return Vector2i(best % w, best / w)
	return NO_CELL


## Como `nearest_with_room`, con la rejilla (`GameMap.walkable_grid`) y el campo de distancias (`distance_field`)
## ya calculados: para preguntar varias veces desde la misma casilla con recuentos distintos.
static func nearest_with_room_in(map: GameMap, walk: PackedByteArray, field: PackedInt32Array, counts: Dictionary,
		capacity: int) -> Vector2i:
	var w: int = map.width
	var best: Vector2i = NO_CELL
	var best_d: int = -1
	for y in map.height:
		for x in w:
			var d: int = field[y * w + x]
			if d < 0 or (best_d >= 0 and d >= best_d) or walk[y * w + x] == 0:
				continue
			var p := Vector2i(x, y)
			if not Squads.full(int(counts.get(p, 0)), capacity):
				best = p
				best_d = d
	return best


## Pasos de ruta desde `from` a cada casilla (BFS de 8 vecinos, sin cortar esquinas); -1 si es
## inalcanzable. Índice `y * ancho + x`. `who`: dueño cuyas puertas se cruzan (sin él, todas cerradas).
static func distance_field(map: GameMap, from: Vector2i, who: String = "") -> PackedInt32Array:
	return _guide(map, from, map.walkable_grid_for(who))


## Como `distance_field`, desde la más cercana de las casillas transitables de `cells` (p. ej. las que rodean los depósitos).
static func distance_field_from(map: GameMap, cells: Array[Vector2i], who: String = "") -> PackedInt32Array:
	var walk: PackedByteArray = map.walkable_grid_for(who)
	var starts := PackedInt32Array()
	for c in cells:
		if map.in_bounds(c) and walk[c.y * map.width + c.x] != 0:
			starts.append((c.y + 1) * (map.width + 2) + c.x + 1)
	if _from_cache.get("starts") == starts and _from_cache["width"] == map.width and _from_cache["walk"] == walk:
		return _from_cache["field"]
	var field := PackedInt32Array()
	field.resize((map.width + 2) * (map.height + 2))
	field.fill(-1)
	_flood(_framed(walk, map.width), map.width + 2, starts, field, true)
	field = _unframed(field, map.width)
	_from_cache = {"starts": starts, "width": map.width, "walk": walk, "field": field}
	return field


## ¿Se puede ir andando de `from` a `to`?
static func reaches(map: GameMap, from: Vector2i, to: Vector2i, who: String = "") -> bool:
	return from == to or _connected(map, from, to, who)


## ¿Sigue valiendo `path` (casillas tras `from`) para las unidades de `who`? Cada casilla transitable para él y
## sin cortar esquinas en los pasos diagonales; no mira las unidades.
static func path_is_clear(map: GameMap, from: Vector2i, path: Array[Vector2i], who: String = "") -> bool:
	var grid: PackedByteArray = map.walkable_grid_for(who)
	var w: int = map.width
	var prev: Vector2i = from
	for c in path:
		if not map.in_bounds(c) or grid[c.y * w + c.x] == 0:
			return false
		if c.x != prev.x and c.y != prev.y and map.in_bounds(prev) \
				and (grid[prev.y * w + c.x] == 0 or grid[c.y * w + prev.x] == 0):
			return false
		prev = c
	return true


static func _distance_field(map: GameMap, from: Vector2i, walk: PackedByteArray) -> PackedInt32Array:
	var w: int = map.width
	if not map.in_bounds(from):
		var none := PackedInt32Array()
		none.resize(w * map.height)
		none.fill(-1)
		return none
	var field := PackedInt32Array()
	field.resize((w + 2) * (map.height + 2))
	field.fill(-1)
	_flood(_framed(walk, w), w + 2, PackedInt32Array([(from.y + 1) * (w + 2) + from.x + 1]), field, true)
	return _unframed(field, w)


## `walk` con un marco de casillas cerradas alrededor: así `_flood` no comprueba los bordes.
static func _framed(walk: PackedByteArray, w: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w + 3)
	var gap := PackedByteArray([0, 0])
	for y in walk.size() / w:
		out.append_array(walk.slice(y * w, (y + 1) * w))
		out.append_array(gap)
	out.resize(out.size() + w + 1)
	return out


static func _unframed(framed: PackedInt32Array, w: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var row: int = w + 2
	for y in range(1, framed.size() / row - 1):
		out.append_array(framed.slice(y * row + 1, y * row + 1 + w))
	return out


## Recorre desde `starts` todo lo que se alcanza andando (8 vecinos, sin cortar esquinas) por la rejilla con marco `walk`, de
## `w` de ancho, y escribe en `field` (-1 = sin visitar) los pasos hasta cada casilla o, sin `count`, el valor que haya en
## ellas.
static func _flood(walk: PackedByteArray, w: int, starts: PackedInt32Array, field: PackedInt32Array, count: bool) -> void:
	if count:
		for start in starts:
			field[start] = 0
	var add: int = 1 if count else 0
	var queue := PackedInt32Array()
	queue.resize(walk.size() + starts.size())
	for i in starts.size():
		queue[i] = starts[i]
	var tail: int = starts.size()
	var head: int = 0
	while head < tail:
		var c: int = queue[head]
		head += 1
		var d: int = field[c] + add
		var n: int = c - w
		var s: int = c + w
		var up: bool = walk[n] != 0
		var down: bool = walk[s] != 0
		if up and field[n] < 0:
			field[n] = d
			queue[tail] = n
			tail += 1
		if down and field[s] < 0:
			field[s] = d
			queue[tail] = s
			tail += 1
		if walk[c + 1] != 0:
			if field[c + 1] < 0:
				field[c + 1] = d
				queue[tail] = c + 1
				tail += 1
			if up and field[n + 1] < 0 and walk[n + 1] != 0:
				field[n + 1] = d
				queue[tail] = n + 1
				tail += 1
			if down and field[s + 1] < 0 and walk[s + 1] != 0:
				field[s + 1] = d
				queue[tail] = s + 1
				tail += 1
		if walk[c - 1] != 0:
			if field[c - 1] < 0:
				field[c - 1] = d
				queue[tail] = c - 1
				tail += 1
			if up and field[n - 1] < 0 and walk[n - 1] != 0:
				field[n - 1] = d
				queue[tail] = n - 1
				tail += 1
			if down and field[s - 1] < 0 and walk[s - 1] != 0:
				field[s - 1] = d
				queue[tail] = s - 1
				tail += 1


## `_distance_field` desde un destino, guardado mientras no cambie el terreno que se puede pisar.
static func _guide(map: GameMap, to: Vector2i, walk: PackedByteArray) -> PackedInt32Array:
	var cached: Dictionary = _guide_cache.get(to, {})
	if not cached.is_empty() and int(cached["width"]) == map.width and cached["walk"] == walk:
		return cached["field"]
	var field: PackedInt32Array = _distance_field(map, to, walk)
	if _guide_cache.size() >= 32:
		_guide_cache.clear()
	_guide_cache[to] = {"width": map.width, "walk": walk, "field": field}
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
