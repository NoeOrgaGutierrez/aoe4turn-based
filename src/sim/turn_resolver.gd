class_name TurnResolver
extends RefCounted
## Resolución determinista del turno (research.md, Resolución de turno simultánea).
## No usa azar: el resultado depende solo del estado y de las órdenes.
## Movimiento (US2) y recolección (US3): ir al recurso, extraer, volver al centro urbano,
## depositar y repetir. Se procesa por id ascendente; cada aldeano gasta hasta
## `move_per_turn` pasos y puede extraer una vez por turno.


## Unidades por casilla al terminar el turno (`tile_capacity` de `data/game_config.json`); se fija en `resolve`.
static var _capacity: int = 4


## Casilla sin hueco (con `_capacity` unidades o más). `occupied` es casilla -> nº de unidades.
static func _full(occupied: Dictionary, cell: Vector2i) -> bool:
	return int(occupied.get(cell, 0)) >= _capacity


## Cambia de casilla a una unidad en el recuento `occupied`.
static func _relocate(occupied: Dictionary, from: Vector2i, to: Vector2i) -> void:
	occupied[from] = int(occupied.get(from, 0)) - 1
	occupied[to] = int(occupied.get(to, 0)) + 1


## Resuelve un turno sobre `state`, lo avanza (+1) y devuelve los eventos para animar.
static func resolve(state: GameState, data: GameData) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	_capacity = data.tile_capacity()
	var occupied: Dictionary = {}
	for u: Unit in state.units.values():
		occupied[u.pos] = int(occupied.get(u.pos, 0)) + 1
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		events.append_array(_process_unit(state, data, state.units[id], occupied))
	events.append_array(_build(state, data))
	events.append_array(_produce(state, data, occupied))
	# Fin del turno (#205): la casilla de llegada pasa a ser la de inicio del siguiente y se limpia la marca.
	for u: Unit in state.units.values():
		u.turn_start_pos = u.pos
		u.moved = false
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
	if site.is_adjacent(u.pos) or u.moved:
		return out
	u.state = Unit.State.MOVING_TO_TARGET
	var start: Vector2i = u.pos
	var traveled: Array[Vector2i] = []
	_walk(state, u, site.adjacent_cells(), occupied, u.move_per_turn, traveled)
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
			if _builds(u, b) and contributors < limit and b.is_adjacent(u.pos):
				contributors += 1
		b.progress = mini(b.progress + contributors, b.effort)
		if b.progress < b.effort:
			continue
		b.complete = true
		var builders: Array[Unit] = []
		for uid in unit_ids:
			var u: Unit = state.units[uid]
			if _builds(u, b):
				u.order.status = Order.STATUS_COMPLETED
				u.path.clear()
				u.state = Unit.State.IDLE
				if data.can_work(u.kind):
					builders.append(u)
		_auto_work(state, data, b, builders)
		out.append({"type": "built", "building_id": b.id, "kind": b.kind, "pos": b.origin})
	return out


## Al terminar la obra (#201), los constructores (ids ascendentes) se ponen a trabajar según
## `auto_work` del edificio: "farm" cultiva (hasta `workers`; el resto queda inactivo) y "gather"
## recolecta el recurso conocido más cercano, aceptado por el edificio y dentro de su alcance.
static func _auto_work(state: GameState, data: GameData, b: Building, builders: Array[Unit]) -> void:
	var mode: String = data.auto_work(b.kind)
	if mode == "farm":
		for i in mini(builders.size(), data.workers(b.kind)):
			var o := Order.new()
			o.type = Order.TYPE_FARM
			o.target_building_id = b.id
			o.target_pos = b.origin
			builders[i].order = o
			builders[i].state = Unit.State.GATHERING
	elif mode == "gather":
		var res: ResourceNode = _nearest_accepted(state, data, b)
		if res == null:
			return
		for u in builders:
			var o := Order.new()
			o.type = Order.TYPE_GATHER
			o.target_resource_id = res.id
			o.target_pos = res.pos
			o.resource_type = res.type
			u.order = o
			u.state = Unit.State.GATHERING


## Recurso conocido más cercano al edificio (Chebyshev desde su huella) de un tipo que acepta,
## dentro de `auto_work_range`. Empate: menor y, luego menor x, luego id.
static func _nearest_accepted(state: GameState, data: GameData, b: Building) -> ResourceNode:
	var best: ResourceNode = null
	var best_d: int = data.auto_work_range(b.kind) + 1
	var ids: Array = state.resources.keys()
	ids.sort()
	for id in ids:
		var r: ResourceNode = state.resources[id]
		if not data.accepts_type(b.kind, r.type):
			continue
		if state.vision != null and not state.vision.knows_resource(id):
			continue
		var dx: int = maxi(b.origin.x - r.pos.x, maxi(r.pos.x - (b.origin.x + b.size.x - 1), 0))
		var dy: int = maxi(b.origin.y - r.pos.y, maxi(r.pos.y - (b.origin.y + b.size.y - 1), 0))
		var d: int = maxi(dx, dy)
		if d < best_d or (best != null and d == best_d \
				and (r.pos.y < best.pos.y or (r.pos.y == best.pos.y and r.pos.x < best.pos.x))):
			best = r
			best_d = d
	return best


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
		occupied[cell] = int(occupied.get(cell, 0)) + 1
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
		o.target_pos = pos
		o.resource_type = String(b.rally.get("resource_type", ""))
		if not state.resources.has(o.target_resource_id) and _next_resource(state, o) == null:
			return null
		u.state = Unit.State.GATHERING
		return o
	var taken: Dictionary = occupied.duplicate()
	taken[u.pos] = int(taken.get(u.pos, 0)) - 1
	var cell: Vector2i = Pathfinder.nearest_with_room(state.map, pos, taken, _capacity)
	if cell == Pathfinder.NO_CELL or cell == u.pos:
		return null
	o.type = Order.TYPE_MOVE
	o.target_pos = cell
	u.state = Unit.State.MOVING_TO_TARGET
	return o


## Casilla adyacente con hueco y transitable más cercana (Chebyshev) al punto de reunión; sin él,
## menor y y luego menor x. Empate: menor y, luego menor x. NO_CELL si no hay ninguna.
static func _spawn_cell(state: GameState, b: Building, occupied: Dictionary) -> Vector2i:
	var has_ref: bool = not b.rally.is_empty()
	var ref := Vector2i.ZERO
	if has_ref:
		ref = Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1]))
	var best: Vector2i = Pathfinder.NO_CELL
	var best_d: int = 0
	for p in b.adjacent_cells():
		if not state.map.is_walkable(p) or _full(occupied, p):
			continue
		var d: int = maxi(absi(p.x - ref.x), absi(p.y - ref.y)) if has_ref else 0
		if best == Pathfinder.NO_CELL or d < best_d \
				or (d == best_d and (p.y < best.y or (p.y == best.y and p.x < best.x))):
			best = p
			best_d = d
	if best != Pathfinder.NO_CELL:
		return best
	# Todas las adyacentes llenas: la casilla con hueco más cercana por ruta a las adyacentes transitables
	# (desempate: la primera adyacente por y, x; luego menor y, menor x).
	var best_len: int = -1
	for p in b.adjacent_cells():
		if not state.map.is_walkable(p):
			continue
		var q: Vector2i = Pathfinder.nearest_with_room(state.map, p, occupied, _capacity)
		if q == Pathfinder.NO_CELL:
			continue
		var n: int = Pathfinder.find_path(state.map, p, q).size()
		if best_len < 0 or n < best_len:
			best = q
			best_len = n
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
	var target: Vector2i = pick["target"]
	if target != o.target_pos:
		u.path.clear()
	o.target_pos = target
	var ev: Dictionary = {}
	if pick["kind"] == ScoutExplorer.KIND_HOME:
		if ScoutExplorer.town_center(state).is_adjacent(u.pos):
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


## Movimiento por casillas (#190): sigue la ruta A* de 8 direcciones, como mucho `move_per_turn`
## pasos (ortogonal o diagonal, coste 1), y acaba siempre en una casilla.
static func _move_unit(state: GameState, u: Unit, occupied: Dictionary) -> Dictionary:
	var o: Order = u.order
	if o == null or not o.is_active() or o.type != Order.TYPE_MOVE:
		return {}
	var map: GameMap = state.map
	o.status = Order.STATUS_IN_PROGRESS
	u.state = Unit.State.MOVING_TO_TARGET
	var start: Vector2i = u.pos
	var traveled: Array[Vector2i] = []
	if u.pos != o.target_pos and not u.moved:
		# Las unidades no se estorban: la ruta solo tiene en cuenta el terreno y los edificios.
		var n: int = mini(u.move_per_turn, u.path.size())
		for i in n:
			if not map.is_walkable(u.path[i]):
				u.path.clear() # el mapa cambió (obra nueva): se vuelve a calcular
				break
		if u.path.is_empty():
			u.path = Pathfinder.find_path(map, u.pos, o.target_pos)
			if u.path.is_empty():
				_cancel(u)
				return {}
		n = mini(u.move_per_turn, u.path.size())
		var reaches: bool = n == u.path.size()
		if not reaches:
			# Acabar el turno solo en casillas con hueco: se retrocede por la ruta hasta una.
			while n > 0 and _full(occupied, u.path[n - 1]):
				n -= 1
		for i in n:
			traveled.append(u.path[i])
		if n > 0:
			_relocate(occupied, u.pos, traveled[n - 1])
			u.pos = traveled[n - 1]
			u.path = u.path.slice(n)
		if u.pos == o.target_pos and int(occupied.get(u.pos, 0)) > _capacity:
			_settle_full_target(state, u, occupied, traveled)
	if o.status == Order.STATUS_COMPLETED or (o.is_active() and u.pos == o.target_pos):
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
	if traveled.is_empty():
		return {}
	return {"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled}


## Destino con más de `_capacity` unidades (la unidad ya cuenta): pasa a la casilla con hueco más cercana por
## ruta (desempate: menor y, menor x) y se da por llegada; los pasos de más se suman a la ruta del evento.
static func _settle_full_target(state: GameState, u: Unit, occupied: Dictionary, traveled: Array[Vector2i]) -> void:
	var counts: Dictionary = occupied.duplicate()
	counts[u.pos] = int(counts[u.pos]) - 1
	var cell: Vector2i = Pathfinder.nearest_with_room(state.map, u.pos, counts, _capacity)
	if cell == Pathfinder.NO_CELL or cell == u.pos:
		return
	traveled.append_array(Pathfinder.find_path(state.map, u.pos, cell))
	_relocate(occupied, u.pos, cell)
	u.pos = cell
	u.order.target_pos = cell
	u.order.status = Order.STATUS_COMPLETED


static func _cancel(u: Unit) -> void:
	u.order.status = Order.STATUS_CANCELLED
	u.path.clear()
	u.state = Unit.State.IDLE


## Ciclo de recolección de un aldeano en un turno. Eventos: moved, gathered, deposited, depleted.
static func _gather_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary) -> Array[Dictionary]:
	var o: Order = u.order
	var rest: Array[Dictionary] = []
	var traveled: Array[Vector2i] = []
	var start: Vector2i = u.pos
	var steps: int = 0 if u.moved else u.move_per_turn # ya movida este turno (#205): solo actúa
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
			var used: int = _deposit_trip(state, data, u, occupied, steps, traveled, rest)
			if used < 0:
				break # sin depósito válido o sin llegar: conserva carga y orden y reintenta
			steps -= used
			continue
		u.state = Unit.State.GATHERING
		if not _touching(u.pos, res.pos):
			steps -= _walk(state, u, _free_neighbors(state.map, res.pos), occupied, steps, traveled)
			if not _touching(u.pos, res.pos):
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
			"resource_type": res.type, "amount": amount, "pos": u.pos})
		if res.remaining <= 0:
			state.resources.erase(res.id)
			state.map.blocked.erase(res.pos)
			rest.append({"type": "depleted", "resource_id": res.id, "resource_type": res.type, "pos": res.pos})
	var out: Array[Dictionary] = []
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled})
	out.append_array(rest)
	return out


## Viaje de depósito: camina al depósito más cercano que acepte la carga y deposita. Devuelve
## los pasos usados, o -1 si no hay depósito válido o no llega este turno (carga y orden intactas).
static func _deposit_trip(state: GameState, data: GameData, u: Unit, occupied: Dictionary,
		steps: int, traveled: Array[Vector2i], rest: Array[Dictionary]) -> int:
	var depot: Building = _depot(state, data, u.pos, u.carry_type)
	u.state = Unit.State.RETURNING
	if depot == null:
		return -1
	var used: int = 0
	if not depot.is_adjacent(u.pos):
		used = _walk(state, u, depot.adjacent_cells(), occupied, steps, traveled)
		if not depot.is_adjacent(u.pos):
			return -1
	u.state = Unit.State.DEPOSITING
	state.stocks[u.carry_type] = int(state.stocks[u.carry_type]) + u.carry_amount
	rest.append({"type": "deposited", "unit_id": u.id, "resource_type": u.carry_type,
		"amount": u.carry_amount, "pos": u.pos})
	u.carry_amount = 0
	u.carry_type = ""
	return used


## Cultivo de un aldeano en un turno (005): camina al borde de la granja, produce `food_rate`
## una vez por turno, y con la carga llena (o con carga de otro recurso) deposita y vuelve.
## Eventos: moved, gathered (resource_id -1), deposited.
static func _farm_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary) -> Array[Dictionary]:
	var o: Order = u.order
	var rest: Array[Dictionary] = []
	var traveled: Array[Vector2i] = []
	var start: Vector2i = u.pos
	var steps: int = 0 if u.moved else u.move_per_turn # ya movida este turno (#205): solo actúa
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
			var used: int = _deposit_trip(state, data, u, occupied, steps, traveled, rest)
			if used < 0:
				break
			steps -= used
			continue
		u.state = Unit.State.GATHERING
		if not farm.occupies(u.pos):
			steps -= _walk(state, u, farm.cells(), occupied, steps, traveled)
			if not farm.occupies(u.pos):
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
			"resource_type": "food", "amount": amount, "pos": u.pos})
	var out: Array[Dictionary] = []
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled})
	out.append_array(rest)
	return out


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
		var d: int = maxi(absi(r.pos.x - o.target_pos.x), absi(r.pos.y - o.target_pos.y))
		if best == null or d < best_d \
				or (d == best_d and (r.pos.y < best.pos.y or (r.pos.y == best.pos.y and r.pos.x < best.pos.x))):
			best = r
			best_d = d
	if best != null:
		o.target_resource_id = best.id
		o.target_pos = best.pos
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


static func _touching(a: Vector2i, b: Vector2i) -> bool:
	return a != b and absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1


static func _free_neighbors(map: GameMap, p: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in Pathfinder.NEIGHBORS:
		if map.is_walkable(p + d):
			out.append(p + d)
	return out


## Avanza hacia la más cercana (por ruta) de las casillas `goals` con hueco; las unidades no estorban
## (se atraviesan casillas ocupadas). Si se queda a medio camino, retrocede hasta una casilla con hueco.
## Devuelve los pasos usados; si no hay ruta, el aldeano espera en su sitio.
static func _walk(state: GameState, u: Unit, goals: Array[Vector2i], occupied: Dictionary,
		steps: int, traveled: Array[Vector2i]) -> int:
	if steps <= 0:
		return 0
	var best: Array[Vector2i] = []
	for g in goals:
		if _full(occupied, g) and g != u.pos:
			continue
		var p: Array[Vector2i] = Pathfinder.find_path(state.map, u.pos, g)
		if not p.is_empty() and (best.is_empty() or p.size() < best.size()):
			best = p
	var n: int = mini(steps, best.size())
	if n < best.size():
		while n > 0 and _full(occupied, best[n - 1]):
			n -= 1
	for i in n:
		traveled.append(best[i])
	if n > 0:
		_relocate(occupied, u.pos, best[n - 1])
		u.pos = best[n - 1]
	return n


## Movimiento manual inmediato (#205): aplica ya el movimiento de este turno de las órdenes manuales de mover,
## recolectar, construir o cultivar (por id ascendente, con las reglas de siempre) y marca a la unidad como
## movida; la resolución del turno no la vuelve a mover. Exploración y viaje a depositar no se previsualizan.
## Devuelve los eventos `moved` de lo que se ha andado, para que la pantalla lo anime (no se teletransportan).
static func manual_moves(state: GameState, data: GameData, unit_ids: Array[int]) -> Array[Dictionary]:
	_capacity = data.tile_capacity()
	var occupied: Dictionary = _occupancy(state)
	var ids: Array[int] = unit_ids.duplicate()
	ids.sort()
	var out: Array[Dictionary] = []
	for id in ids:
		if state.units.has(id):
			var u: Unit = state.units[id]
			var start: Vector2i = u.pos
			var ev: Dictionary = _manual_move(state, u, occupied)
			if ev.is_empty() and u.pos != start:
				ev = {"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": [u.pos]}
			if not ev.is_empty():
				out.append(ev)
	return out


static func _manual_move(state: GameState, u: Unit, occupied: Dictionary) -> Dictionary:
	var o: Order = u.order
	if o == null or not o.is_active() or u.moved:
		return {}
	var traveled: Array[Vector2i] = []
	var start: Vector2i = u.pos
	if o.type == Order.TYPE_MOVE:
		var ev: Dictionary = _move_unit(state, u, occupied)
		u.moved = true
		return ev
	var goals: Array[Vector2i] = []
	if o.type == Order.TYPE_GATHER:
		var res: ResourceNode = state.resources.get(o.target_resource_id)
		if res == null or _touching(u.pos, res.pos):
			return {}
		if u.carry_amount > 0 and (u.carry_amount >= u.carry_capacity or u.carry_type != o.resource_type):
			return {} # primero va a depositar (automático): no se previsualiza
		goals = _free_neighbors(state.map, res.pos)
	elif o.type == Order.TYPE_BUILD:
		var site: Building = state.buildings.get(o.target_building_id)
		if site == null or site.complete or site.is_adjacent(u.pos):
			return {}
		goals = site.adjacent_cells()
	elif o.type == Order.TYPE_FARM:
		var farm: Building = state.buildings.get(o.target_building_id)
		if farm == null or not farm.complete or farm.occupies(u.pos):
			return {}
		goals = farm.cells()
	else:
		return {}
	_walk(state, u, goals, occupied, u.move_per_turn, traveled)
	u.moved = true
	if traveled.is_empty():
		return {}
	return {"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled}


## Devuelve una unidad movida a su casilla de inicio de turno (o a la más cercana con hueco), sin marca ni ruta;
## conserva su orden. Sin efecto si no se había movido.
static func restore_turn_start(state: GameState, data: GameData, u: Unit, occupied: Dictionary) -> void:
	if not u.moved:
		return
	_capacity = data.tile_capacity()
	var counts: Dictionary = occupied.duplicate()
	counts[u.pos] = int(counts.get(u.pos, 0)) - 1
	var cell: Vector2i = u.turn_start_pos
	if not state.map.is_walkable(cell) or _full(counts, cell):
		cell = Pathfinder.nearest_with_room(state.map, cell, counts, _capacity)
		if cell == Pathfinder.NO_CELL:
			cell = u.pos
	_relocate(occupied, u.pos, cell)
	u.pos = cell
	u.turn_start_pos = cell
	u.path.clear()
	u.moved = false


## Unidades por casilla del estado actual.
static func _occupancy(state: GameState) -> Dictionary:
	var occupied: Dictionary = {}
	for u: Unit in state.units.values():
		occupied[u.pos] = int(occupied.get(u.pos, 0)) + 1
	return occupied
