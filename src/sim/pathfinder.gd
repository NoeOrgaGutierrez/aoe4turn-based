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
## Casillas de las que se guardan los pasos, en dos tandas: al llenarse la nueva, la vieja se tira.
const FLOWS_KEPT := 40
## Con más casillas abiertas que estas, los pasos se miden de nuevo (`_after_opening`).
const OPENED_MAX := 24
static var _flows: Dictionary = {} # [x, y, ancho] -> Flow de cada rejilla
static var _old_flows: Dictionary = {}
static var _from_cache: Array[Dictionary] = [] # lo último de `distance_field_from`
static var _work_g := PackedInt64Array()
static var _work_came := PackedInt32Array()
static var _work_closed := PackedByteArray()
static var _work_turns := PackedInt32Array()
static var _work_from := PackedInt32Array()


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
		var flow: Flow = Flow.create(map.width, walk, PackedInt32Array())
		flow.add = 0
		var component: int = 0
		for start in flow.walk.size():
			if flow.walk[start] != 0 and flow.field[start] < 0:
				component += 1
				flow.field[start] = component
				flow.start(PackedInt32Array([start]))
				flow.grow()
		labels = _unframed(flow.field, map.width)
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
		if extra_blocked.is_empty() and _kept_flow(map, to, terrain_ok) == null:
			var out: Flow = _kept_flow(map, from, terrain_ok) # ya medido desde la salida: sirve para volver desde el destino
			if out != null:
				out.reach(PackedInt32Array([out.cell(to)]), _h(from, to))
				if out.field[out.cell(to)] > 0:
					return _downhill(out.back_from(to), from)
		var flow: Flow = _flow(map, to, terrain_ok)
		if extra_blocked.is_empty():
			flow.reach(PackedInt32Array([flow.cell(from)]), _h(from, to)) # más lejos que la salida no hace falta mirar
			if flow.field[flow.cell(from)] > 0:
				return _downhill(flow, from)
		else:
			flow.grow()
		guide = flow.field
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
				var hn: int = guide[(ny + 1) * (w + 2) + nx + 1] if not guide.is_empty() else maxi(absi(nx - to.x), absi(ny - to.y))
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


## La ruta de `_find_path` cuando se saben los pasos que quedan hasta el destino desde cada casilla (`flow`): solo se miran las casillas que
## acercan un paso, que son las únicas que esa búsqueda llegaría a abrir, y entre ellas se elige igual (menos giros y, si empatan, el orden de
## las casillas y de los vecinos).
static func _downhill(flow: Flow, from: Vector2i) -> Array[Vector2i]:
	var w: int = flow.w
	var walk: PackedByteArray = flow.walk
	var field: PackedInt32Array = flow.field
	var around := PackedInt32Array([-w, 1 - w, 1, 1 + w, w, w - 1, -1, -1 - w]) # como `NEIGHBORS`: las impares, en diagonal
	var turns: PackedInt32Array = _work_turns # giros hasta cada estado (casilla y dirección de llegada); -1 = sin ver
	var came: PackedInt32Array = _work_from
	_work_turns = PackedInt32Array()
	_work_from = PackedInt32Array()
	if turns.size() != field.size() * _DIRS:
		turns.resize(field.size() * _DIRS)
		turns.fill(-1)
		came.resize(turns.size())
	var start: int = flow.cell(from) * _DIRS + NO_DIR
	var used := PackedInt32Array([start])
	turns[start] = 0
	# Pendientes, de más a menos (giros y luego estado), para sacar siempre el último: ordenar y meter lo hace el motor.
	var open := PackedInt64Array([-start])
	var end: int = start
	while not open.is_empty():
		var top: int = -open[-1]
		open.resize(open.size() - 1)
		var st: int = top & _STATE_MASK
		if top >> _STATE_BITS != turns[st]:
			continue # ya se llegó con menos giros
		var c: int = st / _DIRS
		if field[c] == 0:
			end = st
			break
		var dir: int = st % _DIRS
		var closer: int = field[c] - 1
		for di in 8:
			var n: int = c + around[di]
			if field[n] != closer or (di % 2 == 1 and (walk[c + around[di - 1]] == 0 or walk[c + around[(di + 1) % 8]] == 0)):
				continue
			var ns: int = n * _DIRS + di
			var t: int = turns[st] + (1 if dir != NO_DIR and dir != di else 0)
			var old: int = turns[ns]
			if old >= 0 and t >= old:
				continue
			if old < 0:
				used.append(ns)
			turns[ns] = t
			came[ns] = st
			var v: int = -((t << _STATE_BITS) | ns)
			open.insert(open.bsearch(v), v)
	var out: Array[Vector2i] = []
	while end != start:
		var c: int = end / _DIRS
		out.append(Vector2i(c % w - 1, c / w - 1))
		end = came[end]
	out.reverse()
	for st in used:
		turns[st] = -1
	_work_turns = turns
	_work_from = came
	return out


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


## Casilla con hueco (`Squads.full`) más cercana por ruta a `from` (BFS de 8 vecinos);
## empate: menor y y luego x. `from` cuenta aunque no sea transitable. NO_CELL si no hay ninguna.
## `who`: las puertas de ese dueño se cruzan al andar, pero nunca son casilla de destino.
static func nearest_with_room(map: GameMap, from: Vector2i, counts: Dictionary,
		who: String = "") -> Vector2i:
	if not map.in_bounds(from):
		return NO_CELL
	var walk: PackedByteArray = map.walkable_grid()
	var travel: PackedByteArray = map.walkable_grid_for(who)
	var w: int = map.width
	var h: int = map.height
	var start: int = from.y * w + from.x
	if walk[start] != 0 and not Squads.full(int(counts.get(from, 0))):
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
						and not Squads.full(int(counts.get(Vector2i(nx, ny), 0))):
					best = ni
		if best >= 0:
			return Vector2i(best % w, best / w)
	return NO_CELL


## Como `nearest_with_room`, con la rejilla (`GameMap.walkable_grid`) y el campo de distancias (`distance_field`)
## ya calculados: para preguntar varias veces desde la misma casilla con recuentos distintos.
static func nearest_with_room_in(map: GameMap, walk: PackedByteArray, field: PackedInt32Array, counts: Dictionary) -> Vector2i:
	var w: int = map.width
	var best: Vector2i = NO_CELL
	var best_d: int = -1
	for y in map.height:
		for x in w:
			var d: int = field[y * w + x]
			if d < 0 or (best_d >= 0 and d >= best_d) or walk[y * w + x] == 0:
				continue
			var p := Vector2i(x, y)
			if not Squads.full(int(counts.get(p, 0))):
				best = p
				best_d = d
	return best


## Pasos de ruta desde `from` a cada casilla (BFS de 8 vecinos, sin cortar esquinas); -1 si es
## inalcanzable. Índice `y * ancho + x`. `who`: dueño cuyas puertas se cruzan (sin él, todas cerradas).
static func distance_field(map: GameMap, from: Vector2i, who: String = "") -> PackedInt32Array:
	if not map.in_bounds(from):
		var none := PackedInt32Array()
		none.resize(map.width * map.height)
		none.fill(-1)
		return none
	return _flow(map, from, map.walkable_grid_for(who)).plain()


## Pasos de ruta desde `from` a la más cercana de `goals`, y a las que estén igual de cerca; las demás, y las inalcanzables, -1. Mucho más
## barato que `distance_field`: solo mira el mapa hasta encontrarla. `from` no cuenta como destino.
static func steps_to_nearest(map: GameMap, from: Vector2i, goals: Array[Vector2i], who: String = "") -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(goals.size())
	out.fill(-1)
	if not map.in_bounds(from):
		return out
	var flow: Flow = _flow(map, from, map.walkable_grid_for(who))
	var cells := PackedInt32Array()
	var least: int = Flow.ALL
	for g in goals:
		if g != from and map.in_bounds(g):
			cells.append(flow.cell(g))
			least = mini(least, _h(from, g))
	if cells.is_empty():
		return out
	flow.reach(cells, least)
	for i in goals.size():
		if goals[i] != from and map.in_bounds(goals[i]):
			out[i] = flow.field[flow.cell(goals[i])]
	return out


## Como `distance_field`, desde la más cercana de las casillas transitables de `cells` (p. ej. las que rodean los depósitos).
static func distance_field_from(map: GameMap, cells: Array[Vector2i], who: String = "") -> PackedInt32Array:
	var walk: PackedByteArray = map.walkable_grid_for(who)
	var starts := PackedInt32Array()
	for c in cells:
		if map.in_bounds(c) and walk[c.y * map.width + c.x] != 0:
			starts.append((c.y + 1) * (map.width + 2) + c.x + 1)
	var flow: Flow = null
	for kept in _from_cache:
		if kept["width"] == map.width and kept["starts"] == starts and kept["walk"] == walk:
			return kept["flow"].plain()
	for kept in _from_cache: # talar un árbol o agotar una mina no obliga a medir otra vez el mapa entero
		if kept["width"] == map.width:
			flow = _after_opening(kept["flow"], kept["starts"], walk, starts)
			if flow != null:
				break
	if flow == null:
		flow = Flow.create(map.width, walk, starts)
	var field: PackedInt32Array = flow.plain()
	_from_cache.push_front({"starts": starts, "width": map.width, "walk": walk, "flow": flow})
	if _from_cache.size() > 40:
		_from_cache.pop_back()
	return field


## Los pasos de `before` puestos al día si desde entonces solo se han abierto unas pocas casillas o hay alguna salida más. null si no.
static func _after_opening(before: Flow, old_starts: PackedInt32Array, walk: PackedByteArray, starts: PackedInt32Array) -> Flow:
	if before.raw.size() != walk.size() or starts.size() < old_starts.size() or starts.size() > old_starts.size() + OPENED_MAX:
		return null
	var added := PackedInt32Array()
	if starts != old_starts:
		for s in old_starts:
			if not starts.has(s):
				return null
		for s in starts:
			if not old_starts.has(s):
				added.append(s)
	var w: int = before.w - 2
	var opened := PackedInt32Array()
	for y in walk.size() / w:
		var row: PackedByteArray = walk.slice(y * w, (y + 1) * w)
		var old: PackedByteArray = before.raw.slice(y * w, (y + 1) * w)
		if row == old:
			continue
		for x in w:
			if row[x] == old[x]:
				continue
			if row[x] == 0 or opened.size() >= OPENED_MAX:
				return null
			opened.append((y + 1) * before.w + x + 1)
	return before.after_opening(walk, opened, added)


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


## Pasos andando (8 vecinos, sin cortar esquinas) desde unas casillas, que se van calculando solo hasta donde hace falta: medir medio mapa
## para ir a diez casillas era lo más lento del turno. Todo va por la rejilla con marco (`_framed`): `(y + 1) * (ancho + 2) + x + 1`.
class Flow:
	const ALL := 1 << 30

	var raw: PackedByteArray # la rejilla sin marco con la que se hizo
	var walk: PackedByteArray
	var w: int # ancho con el marco
	var field: PackedInt32Array # -1 = aún sin alcanzar
	var add: int = 1 # 0: en vez de contar pasos, reparte el valor de la casilla de salida
	var _queue := PackedInt32Array()
	var _head: int = 0
	var _tail: int = 0
	var _plain := PackedInt32Array()

	static func create(map_width: int, grid: PackedByteArray, starts: PackedInt32Array) -> Flow:
		var out := Flow.new()
		out.raw = grid
		out.walk = Pathfinder._framed(grid, map_width)
		out.w = map_width + 2
		out.field.resize(out.walk.size())
		out.field.fill(-1)
		for start in starts:
			out.field[start] = 0
		out.start(starts)
		return out

	func start(starts: PackedInt32Array) -> void:
		_head = 0
		_tail = starts.size()
		_queue.resize(walk.size() + starts.size())
		for i in starts.size():
			_queue[i] = starts[i]

	func done() -> bool:
		return _head >= _tail

	func cell(p: Vector2i) -> int:
		return (p.y + 1) * w + p.x + 1

	## Crece hasta conocer todas las casillas a `until` pasos o menos.
	func grow(until: int = ALL) -> void:
		if done() or field[_queue[_head]] >= until:
			return
		# Se cogen y se devuelven: escribir en ellas mientras las guarda también el objeto las copiaría enteras.
		var f: PackedInt32Array = field
		var queue: PackedInt32Array = _queue
		field = PackedInt32Array()
		_queue = PackedInt32Array()
		var grid: PackedByteArray = walk
		var width: int = w
		var more: int = add
		var head: int = _head
		var tail: int = _tail
		while head < tail:
			var c: int = queue[head]
			var d: int = f[c]
			if d >= until:
				break
			d += more
			head += 1
			var n: int = c - width
			var s: int = c + width
			var up: bool = grid[n] != 0
			var down: bool = grid[s] != 0
			if up and f[n] < 0:
				f[n] = d
				queue[tail] = n
				tail += 1
			if down and f[s] < 0:
				f[s] = d
				queue[tail] = s
				tail += 1
			if grid[c + 1] != 0:
				if f[c + 1] < 0:
					f[c + 1] = d
					queue[tail] = c + 1
					tail += 1
				if up and f[n + 1] < 0 and grid[n + 1] != 0:
					f[n + 1] = d
					queue[tail] = n + 1
					tail += 1
				if down and f[s + 1] < 0 and grid[s + 1] != 0:
					f[s + 1] = d
					queue[tail] = s + 1
					tail += 1
			if grid[c - 1] != 0:
				if f[c - 1] < 0:
					f[c - 1] = d
					queue[tail] = c - 1
					tail += 1
				if up and f[n - 1] < 0 and grid[n - 1] != 0:
					f[n - 1] = d
					queue[tail] = n - 1
					tail += 1
				if down and f[s - 1] < 0 and grid[s - 1] != 0:
					f[s - 1] = d
					queue[tail] = s - 1
					tail += 1
		field = f
		_queue = queue
		_head = head
		_tail = tail
		if head >= tail:
			_queue = PackedInt32Array()

	## Crece hasta alcanzar la más cercana de `cells` (con marco) y todas las que estén a los mismos pasos, sabiendo que ninguna está a
	## menos de `least`.
	func reach(cells: PackedInt32Array, least: int) -> void:
		var until: int = maxi(least, 1)
		while true:
			grow(until)
			if done():
				return
			for c in cells:
				if field[c] >= 0:
					return
			until += 1

	## Lo mismo (ya completo) con las casillas `opened` abiertas y las salidas `added` de más: solo se rehace lo que queda más cerca.
	func after_opening(grid: PackedByteArray, opened: PackedInt32Array, added: PackedInt32Array) -> Flow:
		var out := Flow.new()
		out.raw = grid
		out.walk = walk.duplicate()
		out.w = w
		var f: PackedInt32Array = field.duplicate()
		var line := PackedInt32Array()
		var around: Array[int] = [-w, 1 - w, 1, 1 + w, w, w - 1, -1, -1 - w] # como `NEIGHBORS`: las impares, en diagonal
		for c in opened:
			out.walk[c] = 1
		for c in added:
			f[c] = 0
			line.append(c)
		for c in opened: # abrir una casilla une también las de alrededor entre sí, en diagonal
			for d in around:
				if f[c + d] >= 0:
					line.append(c + d)
		var next: int = 0
		while next < line.size():
			var c: int = line[next]
			next += 1
			var steps: int = f[c] + 1
			for i in 8:
				var n: int = c + around[i]
				if out.walk[n] == 0 or (f[n] >= 0 and f[n] <= steps):
					continue
				if i % 2 == 1 and (out.walk[c + around[i - 1]] == 0 or out.walk[c + around[(i + 1) % 8]] == 0):
					continue
				f[n] = steps
				line.append(n)
		out.field = f
		return out

	## Los pasos hasta `to`, que ya está alcanzada, solo en las casillas por las que pasa alguna de las rutas más cortas desde la salida.
	func back_from(to: Vector2i) -> Flow:
		var out := Flow.new()
		out.raw = raw
		out.walk = walk
		out.w = w
		var f := PackedInt32Array()
		f.resize(field.size())
		f.fill(-1)
		var around := PackedInt32Array([-w, 1 - w, 1, 1 + w, w, w - 1, -1, -1 - w])
		var line := PackedInt32Array([cell(to)])
		f[line[0]] = 0
		var next: int = 0
		while next < line.size():
			var c: int = line[next]
			next += 1
			var closer: int = field[c] - 1
			if closer < 0:
				break
			for i in 8:
				var n: int = c + around[i]
				if field[n] != closer or f[n] >= 0 or (i % 2 == 1 and (walk[c + around[i - 1]] == 0 or walk[c + around[(i + 1) % 8]] == 0)):
					continue
				f[n] = f[c] + 1
				line.append(n)
		out.field = f
		return out

	## Todo el mapa, sin marco (`y * ancho + x`).
	func plain() -> PackedInt32Array:
		if _plain.is_empty():
			grow()
			_plain = Pathfinder._unframed(field, w - 2)
		return _plain


## El `Flow` desde `at` si está guardado; si no, null.
static func _kept_flow(map: GameMap, at: Vector2i, walk: PackedByteArray) -> Flow:
	var key := Vector3i(at.x, at.y, map.width)
	var kept: Array = _flows.get(key, [])
	if kept.is_empty() and _old_flows.has(key):
		kept = _old_flows[key]
		_flows[key] = kept
	for f: Flow in kept:
		if f.raw == walk:
			return f
	return null


## El `Flow` desde `at`, guardado mientras no cambie el terreno que se puede pisar.
static func _flow(map: GameMap, at: Vector2i, walk: PackedByteArray) -> Flow:
	var known: Flow = _kept_flow(map, at, walk)
	if known != null:
		return known
	var key := Vector3i(at.x, at.y, map.width)
	var kept: Array = _flows.get(key, [])
	if _flows.size() >= FLOWS_KEPT: # las que no se han usado desde el último cambio se olvidan
		_old_flows = _flows
		_flows = {}
	var out: Flow = Flow.create(map.width, walk, PackedInt32Array([(at.y + 1) * (map.width + 2) + at.x + 1]))
	kept = [out] + kept.slice(0, 2) # la misma casilla con las puertas o la niebla de otros
	_flows[key] = kept
	return out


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
