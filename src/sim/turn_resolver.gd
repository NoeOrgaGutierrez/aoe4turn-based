class_name TurnResolver
extends RefCounted
## Resolución determinista del turno (research.md, Resolución de turno simultánea).
## No usa azar: el resultado depende solo del estado y de las órdenes.
## Movimiento (US2) y recolección (US3): ir al recurso, extraer, volver al centro urbano,
## depositar y repetir. Se procesa por id ascendente; cada aldeano gasta hasta
## `move_per_turn` pasos y puede extraer una vez por turno.


## Mejora mínima (en casillas) para que un destino inalcanzable se sustituya por el punto
## alcanzable más cercano en vez de cancelar la orden.
const REACHABLE_GAIN := 0.5
## Holgura al parar en contacto con otra unidad (absorbe el redondeo de posiciones).
const CONTACT_MARGIN := 0.002
## Mejora mínima para cambiar el destino a un punto alcanzable cuando otras unidades lo tapan.
const CROWD_GAIN := 0.05
## Distancia al destino bajo la cual una unidad sin mejora posible se queda donde está.
const SETTLE_DIST := 1.5
## Muestreo (en casillas) al buscar dónde queda a alcance, y margen para no parar justo en el límite.
const REACH_STEP := 0.02
const REACH_MARGIN := 0.005


## Resuelve un turno sobre `state`, lo avanza (+1) y devuelve los eventos para animar.
static func resolve(state: GameState, data: GameData) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var occupied: Dictionary = {}
	for u: Unit in state.units.values():
		occupied[u.cell()] = u.id
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		events.append_array(_process_unit(state, data, state.units[id], occupied))
	events.append_array(_build(state, data))
	events.append_array(_produce(state, data, occupied))
	# Visión con las posiciones ya resueltas (spec 007, FR-003/FR-004/FR-007).
	if state.vision != null:
		state.vision.update(state, data)
	state.turn += 1
	return events


## Orden build: el aldeano camina a una casilla adyacente a la obra. Si la obra ya no existe
## o está terminada, la orden se cancela o se completa. Si no hay ruta, espera sin perder nada.
static func _build_walk(state: GameState, u: Unit, occupied: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var o: Order = u.order
	var site: Building = state.buildings.get(o.target_building_id)
	if site == null:
		_cancel(u)
		return out
	if site.complete:
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
		return out
	o.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	if _in_reach_rect(u, _rect(site)):
		return out
	u.state = Unit.State.MOVING_TO_TARGET
	var start: Vector2 = u.pos
	var traveled: Array[Vector2] = []
	_approach(state, u, {"rect": _rect(site)}, occupied, u.move_per_turn, traveled)
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled})
	return out


## Aporta esfuerzo a cada obra: 1 por aldeano adyacente con orden build activa (por id
## ascendente, hasta `max_builders`). Al llegar a `effort` la obra queda terminada, las órdenes
## pasan a completed y se emite `built`.
static func _build(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var unit_ids: Array = state.units.keys()
	unit_ids.sort()
	var site_ids: Array = state.buildings.keys()
	site_ids.sort()
	for sid in site_ids:
		var b: Building = state.buildings[sid]
		if b.complete:
			continue
		var contributors: int = 0
		var limit: int = data.max_builders(b.kind)
		for uid in unit_ids:
			var u: Unit = state.units[uid]
			if _builds(u, b) and contributors < limit and _in_reach_rect(u, _rect(b)):
				contributors += 1
		b.progress = mini(b.progress + contributors, b.effort)
		if b.progress < b.effort:
			continue
		b.complete = true
		for uid in unit_ids:
			var u: Unit = state.units[uid]
			if _builds(u, b):
				u.order.status = Order.STATUS_COMPLETED
				u.path.clear()
				u.state = Unit.State.IDLE
		out.append({"type": "built", "building_id": b.id, "kind": b.kind, "pos": b.origin})
	return out


static func _builds(u: Unit, b: Building) -> bool:
	var o: Order = u.order
	return o != null and o.is_active() and o.type == Order.TYPE_BUILD and o.target_building_id == b.id


## Avanza la cola de cada edificio (por id ascendente). El nacido aparece tras mover a todas
## las unidades, así que no actúa en su turno de nacimiento. Evento: spawned.
static func _produce(state: GameState, data: GameData, occupied: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.queue.is_empty():
			continue
		var job: Dictionary = b.queue[0]
		job["remaining"] = maxi(int(job["remaining"]) - 1, 0)
		if int(job["remaining"]) > 0:
			continue
		var cell: Vector2i = _spawn_cell(state, b, occupied)
		if cell == Pathfinder.NO_CELL:
			continue # sin sitio: conserva el progreso y reintenta el turno siguiente
		var u: Unit = Unit.create(state.new_id(), String(job["unit_kind"]), cell, data)
		state.units[u.id] = u
		occupied[cell] = u.id
		u.order = _rally_order(state, b, u, occupied)
		b.queue.remove_at(0)
		out.append({"type": "spawned", "unit_id": u.id, "building_id": b.id, "pos": cell})
	return out


## Orden inicial del nacido según el punto de reunión: gather (recurso, o el más cercano del
## mismo tipo si ya no existe), move (casilla libre más cercana) o ninguna.
static func _rally_order(state: GameState, b: Building, u: Unit, occupied: Dictionary) -> Order:
	if b.rally.is_empty():
		return null
	var pos := Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1]))
	var o := Order.new()
	if int(b.rally.get("resource_id", -1)) >= 0:
		o.type = Order.TYPE_GATHER
		o.target_resource_id = int(b.rally["resource_id"])
		o.target_pos = Vector2(pos)
		o.resource_type = String(b.rally.get("resource_type", ""))
		if not state.resources.has(o.target_resource_id) and _next_resource(state, o) == null:
			return null
		u.state = Unit.State.GATHERING
		return o
	var taken: Dictionary = occupied.duplicate()
	taken.erase(u.cell())
	var cell: Vector2i = Pathfinder.nearest_free(state.map, pos, taken)
	if cell == Pathfinder.NO_CELL or cell == u.cell():
		return null
	o.type = Order.TYPE_MOVE
	o.target_pos = _center(cell)
	u.state = Unit.State.MOVING_TO_TARGET
	return o


## Casilla adyacente libre y transitable más cercana (Chebyshev) al punto de reunión; sin él,
## menor y y luego menor x. Empate: menor y, luego menor x. NO_CELL si no hay ninguna.
static func _spawn_cell(state: GameState, b: Building, occupied: Dictionary) -> Vector2i:
	var has_ref: bool = not b.rally.is_empty()
	var ref := Vector2i.ZERO
	if has_ref:
		ref = Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1]))
	var best: Vector2i = Pathfinder.NO_CELL
	var best_d: int = 0
	for p in b.adjacent_cells():
		if not state.map.is_walkable(p) or occupied.has(p):
			continue
		var d: int = maxi(absi(p.x - ref.x), absi(p.y - ref.y)) if has_ref else 0
		if best == Pathfinder.NO_CELL or d < best_d \
				or (d == best_d and (p.y < best.y or (p.y == best.y and p.x < best.x))):
			best = p
			best_d = d
	return best


static func _process_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var o: Order = u.order
	if o == null or not o.is_active():
		return out
	if o.type == Order.TYPE_GATHER:
		return _gather_unit(state, data, u, occupied)
	if o.type == Order.TYPE_FARM:
		return _farm_unit(state, data, u, occupied)
	if o.type == Order.TYPE_BUILD:
		return _build_walk(state, u, occupied)
	if o.type == Order.TYPE_EXPLORE:
		return _explore_unit(state, data, u, occupied)
	var ev: Dictionary = _move_unit(state, u, occupied)
	if not ev.is_empty():
		out.append(ev)
	return out


## Exploración automática (#187): cada turno elige destino (`ScoutExplorer`) y se mueve con el movimiento
## normal. Sin nada alcanzable por descubrir, la orden pasa a un mover al centro urbano (su última orden
## automática) o termina si ya está junto a él.
static func _explore_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary) -> Array[Dictionary]:
	var o: Order = u.order
	var pick: Dictionary = ScoutExplorer.choose(state, data, u)
	if pick["kind"] == ScoutExplorer.KIND_NONE:
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
		return []
	var target: Vector2 = pick["target"]
	if target != o.target_pos:
		u.path.clear()
	o.target_pos = target
	var ev: Dictionary = {}
	if pick["kind"] == ScoutExplorer.KIND_HOME:
		if _in_reach_rect(u, _rect(ScoutExplorer.town_center(state))):
			o.status = Order.STATUS_COMPLETED
			u.path.clear()
			u.state = Unit.State.IDLE
			return []
		o.type = Order.TYPE_MOVE # última orden automática: volver a casa
		ev = _move_unit(state, u, occupied)
	else:
		o.type = Order.TYPE_MOVE
		ev = _move_unit(state, u, occupied)
		if u.order == o:
			o.type = Order.TYPE_EXPLORE
			if o.status == Order.STATUS_COMPLETED:
				o.status = Order.STATUS_IN_PROGRESS
				u.state = Unit.State.MOVING_TO_TARGET
	return [ev] if not ev.is_empty() else []


## Movimiento libre (spec 165, US1): línea recta (o ruta suavizada) hasta el punto pedido,
## gastando como mucho `move_per_turn` de longitud de arco por turno.
static func _move_unit(state: GameState, u: Unit, occupied: Dictionary) -> Dictionary:
	var o: Order = u.order
	if o == null or not o.is_active() or o.type != Order.TYPE_MOVE:
		return {}
	var map: GameMap = state.map
	var nav: NavGrid = map.nav(u.radius)
	o.status = Order.STATUS_IN_PROGRESS
	u.state = Unit.State.MOVING_TO_TARGET
	var start: Vector2 = u.pos
	var traveled: Array[Vector2] = []
	if u.pos.distance_to(o.target_pos) > NavGrid.ARRIVE_EPS:
		# Destino ocupado por otra unidad (o no transitable): punto libre más cercano.
		var free: Vector2 = nav.nearest_free(o.target_pos, _circles(state, u.id))
		if free == NavGrid.NO_POINT:
			_cancel(u)
			return {}
		if free != o.target_pos:
			o.target_pos = free
			u.path.clear()
		# La ruta guardada solo se revalida si cambiaron los obstáculos desde que se calculó.
		if not u.path.is_empty() and u.nav_version != map.nav_version \
				and not _path_clear(nav, u):
			u.path.clear()
		u.nav_version = map.nav_version
		if u.path.is_empty():
			u.path = nav.find_path(u.pos, o.target_pos)
			if u.path.is_empty():
				# Destino encerrado o rodeado: se va al punto alcanzable más cercano (FR-009); si no
				# se puede acercar de forma apreciable, la orden se cancela sin bloquear a la unidad.
				var near: Vector2 = nav.nearest_reachable(u.pos, o.target_pos)
				if near == NavGrid.NO_POINT or u.pos.distance_to(o.target_pos) \
						- near.distance_to(o.target_pos) < REACHABLE_GAIN:
					_cancel(u)
					return {}
				o.target_pos = near
				u.path = nav.find_path(u.pos, near)
				if u.path.is_empty():
					_cancel(u)
					return {}
		var used: float = _follow(state, u, occupied, u.move_per_turn, traveled, true)
		if not u.path.is_empty() and used < u.move_per_turn - 1e-9:
			# Contacto con otra unidad: una replanificación con las demás como círculos;
			# si no hay rodeo, espera sin perder la orden (se reintenta el turno siguiente).
			var others: Array = _circles(state, u.id)
			u.path = nav.find_path(u.pos, o.target_pos, others)
			if u.path.is_empty():
				# Destino tapado por otras unidades: al punto alcanzable más cercano, si mejora.
				var near: Vector2 = nav.nearest_reachable(u.pos, o.target_pos, others)
				if near != NavGrid.NO_POINT and u.pos.distance_to(o.target_pos) \
						- near.distance_to(o.target_pos) >= CROWD_GAIN:
					o.target_pos = near
					u.path = nav.find_path(u.pos, near, others)
				elif u.pos.distance_to(o.target_pos) <= SETTLE_DIST:
					# Ya está lo más cerca posible y el hueco está ocupado: se da por llegada.
					o.target_pos = u.pos
			_follow(state, u, occupied, u.move_per_turn - used, traveled, true)
			if traveled.is_empty() and u.pos.distance_to(o.target_pos) <= SETTLE_DIST:
				o.target_pos = u.pos # encajonada junto a su destino: se da por llegada
				u.path.clear()
	if u.order != null and o.is_active() and u.pos.distance_to(o.target_pos) <= NavGrid.ARRIVE_EPS:
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
	if traveled.is_empty():
		return {}
	return {"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled}


## Las demás unidades como círculos `Vector3(x, y, radio)` (id ascendente).
static func _circles(state: GameState, uid: int) -> Array:
	var out: Array = []
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		if id != uid:
			var o: Unit = state.units[id]
			out.append(Vector3(o.pos.x, o.pos.y, o.radius))
	return out


## ¿Sigue libre la ruta guardada de `u` (desde su posición por todos sus puntos)?
static func _path_clear(nav: NavGrid, u: Unit) -> bool:
	var cur: Vector2 = u.pos
	for p in u.path:
		if not nav.sweep_clear(cur, p):
			return false
		cur = p
	return true


## Recorre `u.path` hasta `budget` de longitud. Añade a `traveled` cada punto alcanzado (el último
## puede estar a mitad de tramo). Devuelve la longitud gastada.
## Con `collide` se detiene en contacto con otra unidad (distancia < suma de radios) y deja el
## resto de la ruta en `u.path`.
static func _follow(state: GameState, u: Unit, occupied: Dictionary, budget: float,
		traveled: Array[Vector2], collide: bool = false) -> float:
	var left: float = budget
	var old_cell: Vector2i = u.cell()
	var others: Array = _circles(state, u.id) if collide else []
	while left > 0.0 and not u.path.is_empty():
		var wp: Vector2 = u.path[0]
		var d: float = u.pos.distance_to(wp)
		if collide:
			var t: float = _contact_fraction(u, wp, others)
			if t < 1.0:
				var run: float = minf(t * d, left)
				var hit: bool = t * d <= left + 1e-9
				if run > 0.0:
					u.pos = Unit.round_pos(u.pos + (wp - u.pos) / d * run)
					left -= run
					traveled.append(u.pos)
				if hit:
					break # contacto: el llamador replanifica o espera
				continue
		if d <= left + 1e-9:
			u.pos = Unit.round_pos(wp)
			left -= d
			u.path.remove_at(0)
		else:
			u.pos = Unit.round_pos(u.pos + (wp - u.pos) / d * left)
			left = 0.0
		traveled.append(u.pos)
	if occupied.get(old_cell, -1) == u.id:
		occupied.erase(old_cell)
	occupied[u.cell()] = u.id
	return budget - left


## Fracción (0..1) del tramo `u.pos`→`to` que se puede recorrer antes de tocar a otra unidad
## (1 si ninguna estorba). Si ya solapa con una, solo se permite alejarse de ella.
static func _contact_fraction(u: Unit, to: Vector2, others: Array) -> float:
	var d: Vector2 = to - u.pos
	var a: float = d.dot(d)
	if a <= 0.0:
		return 1.0
	var best: float = 1.0
	for e: Vector3 in others:
		var f: Vector2 = u.pos - Vector2(e.x, e.y)
		var r: float = e.z + u.radius + CONTACT_MARGIN
		var b: float = 2.0 * f.dot(d)
		var c: float = f.dot(f) - r * r
		if c < 0.0:
			if b < 0.0:
				return 0.0
			continue
		var disc: float = b * b - 4.0 * a * c
		if disc < 0.0:
			continue
		var t: float = (-b - sqrt(disc)) / (2.0 * a)
		if t >= 0.0 and t < best:
			best = t
	return best


## Centro de la casilla `c` en coordenadas continuas.
static func _center(c: Vector2i) -> Vector2:
	return Vector2(c.x + 0.5, c.y + 0.5)


static func _to_centers(cells: Array[Vector2i]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for c in cells:
		out.append(_center(c))
	return out


static func _cancel(u: Unit) -> void:
	u.order.status = Order.STATUS_CANCELLED
	u.path.clear()
	u.state = Unit.State.IDLE


## Ciclo de recolección de un aldeano en un turno. Eventos: moved, gathered, deposited, depleted.
static func _gather_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary) -> Array[Dictionary]:
	var o: Order = u.order
	var rest: Array[Dictionary] = []
	var traveled: Array[Vector2] = []
	var start: Vector2 = u.pos
	var steps: float = u.move_per_turn
	var gathered: bool = false
	o.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	for _i in 64:
		var res: ResourceNode = state.resources.get(o.target_resource_id)
		if res == null:
			res = _next_resource(state, o)
			if res == null and u.carry_amount == 0:
				o.status = Order.STATUS_COMPLETED
				u.state = Unit.State.IDLE
				break
		var must_return: bool = u.carry_amount > 0 and (u.carry_amount >= u.carry_capacity \
			or u.carry_type != o.resource_type or res == null)
		if must_return:
			var used: float = _deposit_trip(state, data, u, occupied, steps, traveled, rest)
			if used < 0.0:
				break # sin depósito válido o sin llegar: conserva carga y orden y reintenta
			steps -= used
			continue
		u.state = Unit.State.GATHERING
		var shape: Dictionary = _res_shape(state, res)
		if not _in_reach_shape(u, shape):
			steps -= _approach(state, u, shape, occupied, steps, traveled)
			if not _in_reach_shape(u, shape):
				break
		if gathered:
			break
		var rate: int = int(u.gather_rate.get(res.type, 0))
		var amount: int = mini(mini(rate, u.carry_capacity - u.carry_amount), res.remaining)
		if amount <= 0:
			break
		u.carry_type = res.type
		u.carry_amount += amount
		res.remaining -= amount
		gathered = true
		rest.append({"type": "gathered", "unit_id": u.id, "resource_id": res.id,
			"resource_type": res.type, "amount": amount, "pos": u.cell()})
		if res.remaining <= 0:
			state.resources.erase(res.id)
			state.map.release_resource(res.pos)
			rest.append({"type": "depleted", "resource_id": res.id, "resource_type": res.type, "pos": res.pos})
	var out: Array[Dictionary] = []
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled})
	out.append_array(rest)
	return out


## Viaje de depósito: camina al depósito más cercano que acepte la carga y deposita. Devuelve
## los pasos usados, o -1 si no hay depósito válido o no llega este turno (carga y orden intactas).
static func _deposit_trip(state: GameState, data: GameData, u: Unit, occupied: Dictionary,
		steps: float, traveled: Array[Vector2], rest: Array[Dictionary]) -> float:
	var depot: Building = _depot(state, data, u.cell(), u.carry_type)
	u.state = Unit.State.RETURNING
	if depot == null:
		return -1.0
	var used: float = 0.0
	if not _in_reach_rect(u, _rect(depot)):
		used = _approach(state, u, {"rect": _rect(depot)}, occupied, steps, traveled)
		if not _in_reach_rect(u, _rect(depot)):
			return -1.0
	u.state = Unit.State.DEPOSITING
	state.stocks[u.carry_type] = int(state.stocks[u.carry_type]) + u.carry_amount
	rest.append({"type": "deposited", "unit_id": u.id, "resource_type": u.carry_type,
		"amount": u.carry_amount, "pos": u.cell()})
	u.carry_amount = 0
	u.carry_type = ""
	return used


## Cultivo de un aldeano en un turno (005): camina al borde de la granja, produce `food_rate`
## una vez por turno, y con la carga llena (o con carga de otro recurso) deposita y vuelve.
## Eventos: moved, gathered (resource_id -1), deposited.
static func _farm_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary) -> Array[Dictionary]:
	var o: Order = u.order
	var rest: Array[Dictionary] = []
	var traveled: Array[Vector2] = []
	var start: Vector2 = u.pos
	var steps: float = u.move_per_turn
	var produced: bool = false
	var farm: Building = state.buildings.get(o.target_building_id)
	if farm == null or not farm.complete or not data.is_farm(farm.kind):
		_cancel(u)
		return []
	for other: Unit in state.units.values():
		if other.id < u.id and other.order != null and other.order.type == Order.TYPE_FARM \
				and other.order.target_building_id == farm.id:
			_cancel(u)  # una granja solo la cultiva un aldeano
			return []
	o.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	for _i in 64:
		if u.carry_amount > 0 and (u.carry_amount >= u.carry_capacity or u.carry_type != "food"):
			var used: float = _deposit_trip(state, data, u, occupied, steps, traveled, rest)
			if used < 0.0:
				break
			steps -= used
			continue
		u.state = Unit.State.GATHERING
		if not _at_farm_center(u, farm):
			steps -= _walk_to_farm_center(state, u, farm, occupied, steps, traveled)
			if not _at_farm_center(u, farm):
				break
		if produced:
			break
		var amount: int = mini(data.food_rate(farm.kind), u.carry_capacity - u.carry_amount)
		if amount <= 0:
			break
		u.carry_type = "food"
		u.carry_amount += amount
		produced = true
		rest.append({"type": "gathered", "unit_id": u.id, "resource_id": -1,
			"resource_type": "food", "amount": amount, "pos": u.cell()})
	var out: Array[Dictionary] = []
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled})
	out.append_array(rest)
	return out


## Las granjas se cultivan desde su centro (se puede pisar la granja).
static func _farm_center(farm: Building) -> Vector2:
	return _rect(farm).get_center()


static func _at_farm_center(u: Unit, farm: Building) -> bool:
	return u.pos.distance_to(_farm_center(farm)) <= 0.05


## Camina hacia el centro de la granja; devuelve la longitud gastada.
static func _walk_to_farm_center(state: GameState, u: Unit, farm: Building, occupied: Dictionary,
		budget: float, traveled: Array[Vector2]) -> float:
	var nav: NavGrid = state.map.nav(u.radius)
	var extras: Array = _circles(state, u.id)
	var path: Array[Vector2] = nav.find_path(u.pos, _farm_center(farm), extras)
	if path.is_empty():
		return 0.0
	u.path = path
	var used: float = _follow(state, u, occupied, budget, traveled, true)
	u.path.clear()
	return used


## Siguiente recurso del mismo tipo: el más cercano al agotado (empate: menor y, luego x).
static func _next_resource(state: GameState, o: Order) -> ResourceNode:
	var best: ResourceNode = null
	var best_d: int = 0
	var ids: Array = state.resources.keys()
	ids.sort()
	for id in ids:
		var r: ResourceNode = state.resources[id]
		if r.type != o.resource_type:
			continue
		if state.vision != null and not state.vision.knows_resource(id):
			continue
		var tc: Vector2i = o.target_cell()
		var d: int = maxi(absi(r.pos.x - tc.x), absi(r.pos.y - tc.y))
		if best == null or d < best_d \
				or (d == best_d and (r.pos.y < best.pos.y or (r.pos.y == best.pos.y and r.pos.x < best.pos.x))):
			best = r
			best_d = d
	if best != null:
		o.target_resource_id = best.id
		o.target_pos = Vector2(best.pos)
	return best


## Edificio terminado más cercano a `pos` que acepta `type` (empate: id menor); null si no hay.
static func _depot(state: GameState, data: GameData, pos: Vector2i, type: String) -> Building:
	var best: Building = null
	var best_d: int = 0
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if not b.complete or not data.accepts_type(b.kind, type):
			continue
		var dx: int = maxi(maxi(b.origin.x - pos.x, 0), pos.x - (b.origin.x + b.size.x - 1))
		var dy: int = maxi(maxi(b.origin.y - pos.y, 0), pos.y - (b.origin.y + b.size.y - 1))
		var d: int = maxi(dx, dy)
		if best == null or d < best_d:
			best = b
			best_d = d
	return best


## Huella completa del edificio como rectángulo continuo.
static func _rect(b: Building) -> Rect2:
	return Rect2(Vector2(b.origin), Vector2(b.size))


## Forma de un recurso: círculo centrado en su casilla (FR-014).
static func _res_shape(state: GameState, r: ResourceNode) -> Dictionary:
	return {"circle": Vector2(r.pos) + Vector2(0.5, 0.5), "r": state.map.resource_radius}


## Distancia de `p` al borde de un rectángulo (0 si está dentro).
static func edge_dist_rect(p: Vector2, rc: Rect2) -> float:
	var dx: float = maxf(maxf(rc.position.x - p.x, 0.0), p.x - rc.end.x)
	var dy: float = maxf(maxf(rc.position.y - p.y, 0.0), p.y - rc.end.y)
	return Vector2(dx, dy).length()


## Para tests y UI: ¿está `u` al alcance del recurso `r` (círculo de radio `radius`)?
static func in_reach_of_resource(u: Unit, r: ResourceNode, radius: float) -> bool:
	return maxf(u.pos.distance_to(Vector2(r.pos) + Vector2(0.5, 0.5)) - radius, 0.0) <= u.reach + 1e-9


static func _in_reach_rect(u: Unit, rc: Rect2) -> bool:
	return edge_dist_rect(u.pos, rc) <= u.reach + 1e-9


## ¿Está `u` a distancia ≤ `reach` del borde de la forma (rect o círculo)?
static func _in_reach_shape(u: Unit, shape: Dictionary) -> bool:
	if shape.has("rect"):
		return _in_reach_rect(u, shape["rect"])
	return maxf(u.pos.distance_to(shape["circle"]) - float(shape["r"]), 0.0) <= u.reach + 1e-9


## Puntos de espera alrededor de la forma, libres para la unidad (borde + holgura).
static func _stand_points(shape: Dictionary, u: Unit, nav: NavGrid, extras: Array) -> Array:
	var pts: Array[Vector2] = []
	# Dos anillos de espera (cerca y algo más lejos) por si el cercano cae dentro de un obstáculo.
	for extra in [0.0, 0.2]:
		if shape.has("rect"):
			var rc: Rect2 = (shape["rect"] as Rect2).grow(0.1 + extra)
			var nx: int = maxi(ceili(rc.size.x / 0.5), 1)
			var ny: int = maxi(ceili(rc.size.y / 0.5), 1)
			for i in nx + 1:
				var x: float = rc.position.x + rc.size.x * float(i) / float(nx)
				pts.append(Vector2(x, rc.position.y))
				pts.append(Vector2(x, rc.end.y))
			for j in range(1, ny):
				var y: float = rc.position.y + rc.size.y * float(j) / float(ny)
				pts.append(Vector2(rc.position.x, y))
				pts.append(Vector2(rc.end.x, y))
		else:
			var rr: float = float(shape["r"]) + u.radius + 0.05 + extra
			for k in 16:
				var a: float = TAU * float(k) / 16.0
				pts.append((shape["circle"] as Vector2) + Vector2(cos(a), sin(a)) * rr)
	var out: Array = []
	for p in pts:
		var q: Vector2 = Unit.round_pos(p)
		if nav.point_clear(q, extras):
			out.append([u.pos.distance_to(q), q.y, q.x])
	out.sort()
	return out


## Camina hacia el punto libre más cercano (por ruta) al borde de `shape`; gasta como mucho
## `budget` y devuelve la longitud gastada. Sin ruta, el aldeano espera en su sitio.
static func _approach(state: GameState, u: Unit, shape: Dictionary, occupied: Dictionary, budget: float,
		traveled: Array[Vector2]) -> float:
	var nav: NavGrid = state.map.nav(u.radius)
	var total: float = 0.0
	# Hasta 3 intentos: si otra unidad corta el paso se replanifica el resto del turno.
	for _try in 3:
		var left: float = budget - total
		if left <= 1e-9 or _in_reach_shape(u, shape):
			break
		var extras: Array = _circles(state, u.id)
		var best: Array[Vector2] = _best_path(u, nav, _stand_points(shape, u, nav, extras), extras)
		if best.is_empty():
			break
		u.path = best
		# Se detiene en cuanto queda a distancia de acción del borde (no hace falta llegar al punto).
		var limit: float = minf(left, _reach_length(u, shape, best))
		var used: float = _follow(state, u, occupied, limit, traveled, true)
		u.path.clear()
		total += used
		if used >= limit - 1e-9:
			break
	return total


## La ruta más corta a alguno de los puntos candidatos `[distancia, y, x]` (ordenados); vacía si ninguno.
static func _best_path(u: Unit, nav: NavGrid, cands: Array, extras: Array) -> Array[Vector2]:
	var best: Array[Vector2] = []
	var best_len: float = 0.0
	for cand in cands:
		if not best.is_empty() and float(cand[0]) >= best_len:
			break
		var p: Array[Vector2] = nav.find_path(u.pos, Vector2(cand[2], cand[1]), extras)
		if p.is_empty():
			continue
		var l: float = NavGrid.path_length(u.pos, p)
		if best.is_empty() or l < best_len:
			best = p
			best_len = l
	return best


## Longitud de `path` (desde `u.pos`) tras la cual `u` queda a alcance de `shape`; la total si nunca.
static func _reach_length(u: Unit, shape: Dictionary, path: Array[Vector2]) -> float:
	var cur: Vector2 = u.pos
	var acc: float = 0.0
	for wp in path:
		var d: float = cur.distance_to(wp)
		var n: int = maxi(ceili(d / REACH_STEP), 1)
		for i in range(1, n + 1):
			var q: Vector2 = cur.lerp(wp, float(i) / float(n))
			if _reach_at(q, u.reach, shape):
				return acc + d * float(i) / float(n)
		acc += d
		cur = wp
	return acc


static func _reach_at(p: Vector2, reach: float, shape: Dictionary) -> bool:
	if shape.has("rect"):
		return edge_dist_rect(p, shape["rect"]) <= reach - REACH_MARGIN
	return maxf(p.distance_to(shape["circle"]) - float(shape["r"]), 0.0) <= reach - REACH_MARGIN
