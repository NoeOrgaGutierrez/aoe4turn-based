class_name ArmyMarch
extends RefCounted
## Ejércitos en formación (`docs/diseño/unidades.md`, «Ejércitos»): las tropas de un ejército andan juntas, las de cuerpo a cuerpo en las
## primeras filas y las que tiran de lejos detrás, mirando al enemigo más cercano o hacia donde van.
##
## Una orden de mover con `Order.march` es de ejército. En cada fase de movimiento (`TurnResolver._move_phase`) se decide hasta qué casilla
## avanza la primera fila sin dejar a nadie atrás y se cambia por un momento la orden de cada una por la de ir a su puesto (`begin`, `end`).

const NONE := Vector2i(-1, -1)
const FAR := 1 << 20


## ¿Va detrás? Las que tiran de lejos.
static func is_back(data: GameData, u: Unit) -> bool:
	return data.unit_range(u) > 1


## Puesto de cada una de `men` con la primera fila centrada en `anchor` y mirando a `face`: id -> casilla. `taken`: casilla -> unidades
## que no son de `men`. Una que no quepa no sale. `tight` recibe algo si a las filas les falta sitio (casas, un paso, la orilla).
static func places(map: GameMap, data: GameData, men: Array[Unit], anchor: Vector2i, face: Vector2i, taken: Dictionary,
		tight: Array = []) -> Dictionary:
	var out: Dictionary = {}
	if men.is_empty():
		return out
	var front: Array[Unit] = men.filter(func(u: Unit) -> bool: return not is_back(data, u))
	var back: Array[Unit] = men.filter(func(u: Unit) -> bool: return is_back(data, u))
	var near: Array[Vector2i] = _near(map, anchor, men.size() + 6, men[0].owner)
	var free: Dictionary = {}
	for c in near:
		if not Squads.full(int(taken.get(c, 0))):
			free[c] = true
	var row: int = 0
	for group: Array[Unit] in [front, back]:
		if group.is_empty():
			continue
		var cells: Array[Vector2i] = []
		while cells.size() < group.size() and row < men.size() + 3:
			for c in _row(anchor, face, row, data.army_rules()["row"]):
				if cells.size() >= group.size():
					break
				if free.has(c):
					cells.append(c)
					free.erase(c)
				else:
					tight.append(c)
			row += 1
		for c in near: # sin sitio en las filas (un paso estrecho, la orilla): lo más cerca que haya
			if cells.size() >= group.size():
				break
			if free.has(c):
				cells.append(c)
				free.erase(c)
		out.merge(_share_out(group, cells))
	return out


## Casillas de la fila `n` (0 = la primera), desde el centro hacia los lados.
static func _row(anchor: Vector2i, face: Vector2i, n: int, width: int) -> Array[Vector2i]:
	var side := Vector2i(-face.y, face.x)
	var center: Vector2i = anchor - face * n
	if face.x != 0 and face.y != 0: # en diagonal las filas se encajan una en otra, sin dejar huecos
		center = anchor - Vector2i(face.x * ((n + 1) / 2), face.y * (n / 2))
	var out: Array[Vector2i] = []
	for i in width:
		out.append(center + side * ((i + 1) / 2 * (1 if i % 2 == 1 else -1)))
	return out


## Casillas a las que se llega andando desde `from` en `limit` pasos, de más cerca a más lejos.
static func _near(map: GameMap, from: Vector2i, limit: int, who: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not map.is_walkable_for(from, who):
		return out
	var seen: Dictionary = {from: 0}
	out.append(from)
	var i: int = 0
	while i < out.size():
		var p: Vector2i = out[i]
		i += 1
		if int(seen[p]) >= limit:
			continue
		for d in Pathfinder.NEIGHBORS:
			var q: Vector2i = p + d
			if seen.has(q) or not map.is_walkable_for(q, who) or (d.x != 0 and d.y != 0 and not (
					map.is_walkable_for(p + Vector2i(d.x, 0), who) and map.is_walkable_for(p + Vector2i(0, d.y), who))):
				continue
			seen[q] = int(seen[p]) + 1
			out.append(q)
	return out


## Reparte `cells` entre `group` para que nadie ande mucho: id -> casilla.
static func _share_out(group: Array[Unit], cells: Array[Vector2i]) -> Dictionary:
	var at: Array[Vector2i] = []
	var left: Array[Vector2i] = cells.duplicate()
	for u in group:
		var best: int = -1
		for i in left.size():
			if best < 0 or _d2(u.pos, left[i]) < _d2(u.pos, left[best]):
				best = i
		at.append(left[best] if best >= 0 else NONE)
		if best >= 0:
			left.remove_at(best)
	var better: bool = true
	while better: # cambios de dos en dos mientras se ahorre
		better = false
		for i in group.size():
			for j in range(i + 1, group.size()):
				if at[i] != NONE and at[j] != NONE and _d2(group[i].pos, at[j]) + _d2(group[j].pos, at[i]) \
						< _d2(group[i].pos, at[i]) + _d2(group[j].pos, at[j]):
					var c: Vector2i = at[i]
					at[i] = at[j]
					at[j] = c
					better = true
	var out: Dictionary = {}
	for i in group.size():
		if at[i] != NONE:
			out[group[i].id] = at[i]
	return out


## Lo que cuesta ir de `a` a `b`: los pasos al cuadrado (mejor dos cortos que uno largo) y, a igualdad, en línea recta.
static func _d2(a: Vector2i, b: Vector2i) -> int:
	var d: Vector2i = (b - a).abs()
	var steps: int = maxi(d.x, d.y)
	return steps * steps * 64 + mini(d.x, d.y)


## Casilla de la primera fila con la que `men` están ya casi en su sitio mirando a `face`.
static func fit(map: GameMap, data: GameData, men: Array[Unit], face: Vector2i, taken: Dictionary) -> Vector2i:
	var mid := Vector2i.ZERO
	for u in men:
		mid += u.pos
	mid = Vector2i(roundi(float(mid.x) / men.size()), roundi(float(mid.y) / men.size()))
	var best: Vector2i = NONE
	var best_cost: int = 0
	for y in range(-2, 3):
		for x in range(-2, 3):
			var at: Vector2i = mid + Vector2i(x, y)
			if not map.is_walkable_for(at, men[0].owner):
				continue
			var spots: Dictionary = places(map, data, men, at, face, taken)
			var cost: int = (men.size() - spots.size()) * FAR
			for u in men:
				if spots.has(u.id):
					cost += _d2(u.pos, spots[u.id])
			if best == NONE or cost < best_cost:
				best = at
				best_cost = cost
	return best if best != NONE else men[0].pos


## Una de las 8 direcciones: la que más se parece a `v`.
static func toward(v: Vector2i) -> Vector2i:
	if v == Vector2i.ZERO:
		return Vector2i(1, 0)
	var a: Vector2i = v.abs()
	return Vector2i(signi(v.x) if a.x * 2 >= a.y else 0, signi(v.y) if a.y * 2 >= a.x else 0)


## Hacia dónde mira un ejército de `who` en `at`: al soldado enemigo a la vista más cercano, si está a `face_radius`; si no, `otherwise`.
static func facing(state: GameState, data: GameData, who: String, at: Vector2i, otherwise: Vector2i) -> Vector2i:
	var best: Unit = null
	var fog: Vision = state.vision_of(who)
	for t: Unit in state.units.values():
		if t.dead or t.pos == at or state.allied(t.owner, who) or t.attack <= 0 or not data.is_military(t.kind) \
				or (fog != null and not fog.is_visible(t.pos)):
			continue
		var d: int = TurnResolver._cheb(t.pos, at)
		if d <= int(data.army_rules()["face_radius"]) and (best == null or d < TurnResolver._cheb(best.pos, at) \
				or (d == TurnResolver._cheb(best.pos, at) and t.id < best.id)):
			best = t
	return toward(best.pos - at) if best != null else otherwise


## Puestos finales de `men` al mandarlas a `target` por el mapa `map` (el que conoce su dueño): id -> casilla. `look`: hacia dónde ha
## pedido el jugador que miren (`Order.look`).
static func final_places(state: GameState, data: GameData, map: GameMap, men: Array[Unit], target: Vector2i, taken: Dictionary,
		look: Vector2i = Vector2i.ZERO) -> Dictionary:
	var who: String = men[0].owner
	var lead: Unit = _heart(men)
	var goal: Vector2i = Pathfinder.nearest_with_room(map, target, taken, who)
	if goal == Pathfinder.NO_CELL:
		return {}
	var path: Array[Vector2i] = Pathfinder.find_path(map, lead.pos, goal, {}, who)
	if path.is_empty() and lead.pos != goal:
		return {}
	return places(map, data, men, goal, look if look != Vector2i.ZERO else facing(state, data, who, goal, _along(lead.pos, path, path.size())), taken)


## La que tiene a las demás más cerca.
static func _heart(men: Array[Unit]) -> Unit:
	var best: Unit = null
	var best_sum: int = 0
	for u in men:
		var sum: int = 0
		for o in men:
			sum += TurnResolver._cheb(u.pos, o.pos)
		if best == null or sum < best_sum:
			best = u
			best_sum = sum
	return best


## Dirección de la marcha tras `k` pasos de `path`, que sale de `from`.
static func _along(from: Vector2i, path: Array[Vector2i], k: int) -> Vector2i:
	if path.is_empty():
		return Vector2i(1, 0)
	var a: int = clampi(k, 0, path.size())
	var b: int = mini(a + 4, path.size())
	a = maxi(b - 8, 0)
	return toward(path[b - 1] - (from if a == 0 else path[a - 1]))


## A dónde mirar yendo hacia `way`: por un giro pequeño no se rehacen las filas.
static func _turned(face: Vector2i, way: Vector2i) -> Vector2i:
	return face if face.x * way.x + face.y * way.y > 0 else way


# --- Una fase de movimiento ---

## Cambia la orden de las que marchan en ejército por la de ir a su puesto de esta fase. Devuelve lo que `end` necesita para devolvérsela:
## [{u, order, queue, slot, face, arrives, start, able, group}]. Deja en `TurnResolver._reserved` los puestos.
static func begin(state: GameState, data: GameData, only: Array[int]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var groups: Dictionary = {} # [ejército, destino] -> tropas
	for id in only:
		var u: Unit = state.units.get(id)
		if u != null and _marches(u):
			groups[[u.army, u.order.march]] = [] as Array[Unit]
	if groups.is_empty():
		return out
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		if _marches(u) and groups.has([u.army, u.order.march]):
			(groups[[u.army, u.order.march]] as Array[Unit]).append(u)
	for key: Array in groups:
		out.append_array(_stage(state, data, groups[key], key[1]))
	return out


static func _marches(u: Unit) -> bool:
	return not u.dead and u.army != 0 and not u.flying and u.order != null and u.order.is_active() \
		and u.order.type == Order.TYPE_MOVE and u.order.march != NONE and u.acted != Unit.ACT_STRUCK


static func _stage(state: GameState, data: GameData, men: Array[Unit], goal: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var who: String = men[0].owner
	if men.size() < 2: # se ha quedado sola: va a su destino como cualquiera
		men[0].order.march = NONE
		return out
	var taken: Dictionary = _taken(state, men)
	var heart: Unit = _heart(men)
	# Las que están muy lejos no hacen esperar a las demás: las siguen.
	var close: Array[Unit] = men.filter(func(u: Unit) -> bool:
		return TurnResolver._cheb(u.pos, heart.pos) <= int(data.army_rules()["wait_turns"]) * u.move_per_turn)
	var face: Vector2i = heart.order.face
	if face == Vector2i.ZERO:
		face = facing(state, data, who, heart.pos, toward(goal - heart.pos))
	var from: Vector2i = fit(state.map, data, close, face, taken)
	var end_at: Vector2i = Pathfinder.nearest_with_room(state.map, goal, taken, who)
	var path: Array[Vector2i] = TurnResolver._route(state.map, from, end_at, false, who) if end_at != Pathfinder.NO_CELL else ([] as Array[Vector2i])
	if path.is_empty() and from != end_at: # no hay camino: cada una por su lado
		for u in men:
			u.order.march = NONE
		return out
	var most: int = path.size()
	for u in close:
		most = mini(most, u.steps_left())
	var best: Dictionary = {}
	for k in range(most, -1, -1): # hasta dónde avanza la primera fila: lo más lejos que dejen las demás
		var at: Vector2i = from if k == 0 else path[k - 1]
		var look: Vector2i = face if most == 0 and not path.is_empty() else facing(state, data, who, at, face if path.size() < 4 else _turned(face, _along(from, path, k)))
		if k == path.size() and heart.order.look != Vector2i.ZERO:
			look = heart.order.look # al llegar, hacia donde ha dicho el jugador
		var tight: Array = []
		var spots: Dictionary = places(state.map, data, men, at, look, taken, tight)
		var late: int = _late(state, close, spots)
		var stage: Dictionary = {"late": late, "spots": spots, "face": look, "arrives": k == path.size()}
		if late < FAR and (stage["arrives"] or late <= (0 if tight.is_empty() else 1) and k == most):
			best = stage
			break
		if k == most and most > 0 and not _open(state, data, men, path, look, taken):
			break # entre casas o árboles no se paran a formarse: en columna, a paso entero
		if tight.is_empty() and (best.is_empty() or late < int(best["late"])):
			best = stage # a campo abierto se juntan: avanza lo que haga falta para esperar a la última
			if late == 0:
				break
	if best.is_empty() or int(best["late"]) >= FAR:
		return _column(state, data, men, close, end_at, heart)
	for u in men:
		if not (best["spots"] as Dictionary).has(u.id):
			continue
		var slot: Vector2i = best["spots"][u.id]
		out.append(_entry(u, slot, best["face"], best["arrives"], most > 0, heart))
		send(u, slot)
	return out


## ¿Caben las filas en lo que viene de `path`?
static func _open(state: GameState, data: GameData, men: Array[Unit], path: Array[Vector2i], face: Vector2i, taken: Dictionary) -> bool:
	for k: int in data.army_rules()["look_ahead"]:
		var tight: Array = []
		places(state.map, data, men, path[mini(k, path.size()) - 1], face, taken, tight)
		if not tight.is_empty():
			return false
	return true


static func _entry(u: Unit, slot: Vector2i, face: Vector2i, arrives: bool, able: bool, heart: Unit) -> Dictionary:
	return {"u": u, "order": u.order, "queue": u.queue, "slot": slot, "face": face, "arrives": arrives, "start": u.pos, "able": able,
		"group": heart.id}


## Donde no caben las filas pasan en columna: cada una por su camino hacia `goal`, sin que las de delante saquen a la última de `close` más
## de lo que ocupa la columna.
static func _column(state: GameState, data: GameData, men: Array[Unit], close: Array[Unit], goal: Vector2i, heart: Unit) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var field: PackedInt32Array = Pathfinder.distance_field(state.map, goal, men[0].owner)
	var last: int = 0
	for u in close:
		last = maxi(last, field[u.pos.y * state.map.width + u.pos.x] - u.steps_left())
	var able: bool = false
	for u in men:
		var here: int = field[u.pos.y * state.map.width + u.pos.x]
		var steps: int = clampi(here - (last - close.size() - int(data.army_rules()["slack"])), 0, u.steps_left()) if here > 0 else 0
		able = able or steps > 0
		out.append(_entry(u, u.pos, u.order.face, false, true, heart))
		var o := Order.new()
		o.target_pos = goal if steps > 0 else u.pos
		o.pace = u.spent + steps
		u.order = o
		u.queue = [] as Array[Order]
		u.path.clear()
	for entry in out:
		entry["able"] = able
	return out


## Manda a `u` a su puesto `slot`, que queda guardado para ella.
static func send(u: Unit, slot: Vector2i) -> void:
	var o := Order.new()
	o.target_pos = slot
	u.order = o
	u.queue = [] as Array[Order]
	u.path.clear()
	TurnResolver._reserved[slot] = u.id


## Pasos que le faltan a la última de `men` para llegar a su puesto este turno (0 = llegan todas).
static func _late(state: GameState, men: Array[Unit], spots: Dictionary) -> int:
	var out: int = 0
	for u in men:
		if not spots.has(u.id):
			return FAR
		if spots[u.id] == u.pos:
			continue
		var steps: int = TurnResolver._cheb(u.pos, spots[u.id])
		if steps <= u.steps_left() or steps - u.steps_left() > out:
			steps = TurnResolver._route(state.map, u.pos, spots[u.id], false, u.owner).size()
			if steps == 0:
				return FAR
		out = maxi(out, steps - u.steps_left())
	return out


## Unidades por casilla que conoce el dueño de `men`, sin contarlas a ellas.
static func _taken(state: GameState, men: Array[Unit]) -> Dictionary:
	var out: Dictionary = {}
	var fog: Vision = state.vision_of(men[0].owner)
	for u: Unit in state.units.values():
		if not u.dead and not men.has(u) and (fog == null or u.owner == men[0].owner or fog.is_visible(u.pos)):
			out[u.pos] = int(out.get(u.pos, 0)) + 1
	return out


## Devuelve su orden a las de `staged` y, si dos han acabado en la misma casilla, aparta a una. `events`: los de esta fase.
static func end(state: GameState, staged: Array[Dictionary], occupied: Dictionary, events: Array[Dictionary]) -> void:
	TurnResolver._reserved.clear()
	for s in staged:
		_make_room(state, s["u"], occupied, events)
	var going: Dictionary = {} # grupos en los que se ha movido alguna: el que podía y no lo ha hecho está atascado y se deshace
	for s in staged:
		if not s["able"] or (s["u"] as Unit).pos != s["start"]:
			going[s["group"]] = true
	for s in staged:
		var u: Unit = s["u"]
		var o: Order = s["order"]
		u.order = o
		u.queue = s["queue"]
		u.path.clear()
		o.status = Order.STATUS_IN_PROGRESS
		o.face = s["face"]
		if s["arrives"]:
			o.target_pos = s["slot"] if u.pos != s["slot"] else u.pos
			o.march = NONE
			if u.pos == o.target_pos:
				o.status = Order.STATUS_COMPLETED
		elif not going.has(s["group"]):
			o.march = NONE
		u.state = Unit.State.MOVING_TO_TARGET if o.is_active() else Unit.State.IDLE
		if o.is_active():
			u.path = TurnResolver._route(state.map, u.pos, o.target_pos, false, u.owner)
			u.path_version = state.map.version


## Si `u` ha acabado en la casilla de otra, sigue hasta la más cercana con hueco.
static func _make_room(state: GameState, u: Unit, occupied: Dictionary, events: Array[Dictionary]) -> void:
	if int(occupied.get(u.pos, 0)) <= 1:
		return
	var moved: Array[Dictionary] = events.filter(func(ev: Dictionary) -> bool: return ev["type"] == "moved" and ev["unit_id"] == u.id)
	if moved.is_empty():
		return # la que ya estaba se queda
	var cell: Vector2i = Pathfinder.nearest_with_room(state.map, u.pos, occupied, u.owner)
	if cell == Pathfinder.NO_CELL:
		return
	var more: Array[Vector2i] = TurnResolver._route(state.map, u.pos, cell, false, u.owner)
	(moved[-1]["path"] as Array[Vector2i]).append_array(more)
	moved[-1]["to"] = cell
	u.steps_moved_this_turn += more.size()
	TurnResolver._relocate(occupied, u, cell)
	u.pos = cell


# --- Cerrar filas ---

## «Defenderse» con un enemigo cerca: el ejército `men` cierra filas mirándolo y sigue defendiéndose. Solo si nadie ha hecho nada este
## turno ni está pegado a un enemigo, y si a cada una le basta con `close_steps` pasos. Devuelve los sucesos.
static func close_ranks(state: GameState, data: GameData, men: Array[Unit]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	men = men.filter(func(u: Unit) -> bool: return not u.flying)
	if men.size() < 2 or men.any(func(u: Unit) -> bool: return not u.is_idle() or u.spent > 0 or u.acted != Unit.ACT_FREE):
		return out
	var who: String = men[0].owner
	var heart: Unit = _heart(men)
	var face: Vector2i = facing(state, data, who, heart.pos, Vector2i.ZERO)
	if face == Vector2i.ZERO:
		return out
	if heart.order != null and heart.order.look != Vector2i.ZERO:
		face = heart.order.look # el jugador ya dijo hacia dónde
	var taken: Dictionary = _taken(state, men)
	var fog: Vision = state.vision_of(who)
	for t: Unit in state.units.values(): # junto a un enemigo no se cierra: se pararía allí
		if t.dead or state.allied(t.owner, who) or t.attack <= 0 or not data.is_military(t.kind) or (fog != null and not fog.is_visible(t.pos)):
			continue
		for y in range(-1, 2):
			for x in range(-1, 2):
				taken[t.pos + Vector2i(x, y)] = FAR
	if men.any(func(u: Unit) -> bool: return taken.has(u.pos)):
		return out
	var spots: Dictionary = places(state.map, data, men, fit(state.map, data, men, face, taken), face, taken)
	var ids: Array[int] = []
	for u in men:
		if not spots.has(u.id) or (spots[u.id] != u.pos and not range(1, mini(u.steps_left(), int(data.army_rules()["close_steps"])) + 1).has(
				TurnResolver._route(state.map, u.pos, spots[u.id], false, who).size())):
			return out
		if spots[u.id] != u.pos:
			ids.append(u.id)
	if ids.is_empty():
		return out
	var kept: Dictionary = {} # la última orden de cada una, que dice hacia dónde mira
	for u in men:
		kept[u.id] = u.order if u.order != null and u.order.look != Vector2i.ZERO else null
		send(u, spots[u.id])
	var occupied: Dictionary = TurnResolver._counts(state.units)
	out = TurnResolver._move_phase(state, data, occupied, ids)
	TurnResolver._reserved.clear()
	for u in men:
		_make_room(state, u, occupied, out)
		u.order = kept[u.id]
		u.path.clear()
		u.state = Unit.State.IDLE
		u.spent = u.steps_moved_this_turn
		u.closed = true
	return out
