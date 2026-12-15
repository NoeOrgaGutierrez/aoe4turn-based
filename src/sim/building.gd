class_name Building
extends RefCounted
## Edificio (centro urbano). Punto de depósito desde cualquier casilla adyacente.

var id: int = 0
var kind: String = "town_center"
var origin: Vector2i = Vector2i.ZERO # esquina superior izquierda
var size: Vector2i = Vector2i(3, 3)
## Cola de producción: {unit_kind, cost, remaining}; el elemento 0 es el que se produce.
var queue: Array[Dictionary] = []
## Punto de reunión: {pos: [x, y], resource_id, resource_type}; {} si no hay.
var rally: Dictionary = {}
## Esfuerzo total de la obra (0 si no es una obra) y avance acumulado.
var effort: int = 0
var progress: int = 0
## false = obra en construcción (no produce ni aporta población).
var complete: bool = true
## true = los aldeanos pueden pisar su huella (granja); no bloquea el movimiento.
var walkable: bool = false


## Casillas ocupadas por el edificio.
func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			out.append(origin + Vector2i(x, y))
	return out


func occupies(p: Vector2i) -> bool:
	return p.x >= origin.x and p.y >= origin.y \
		and p.x < origin.x + size.x and p.y < origin.y + size.y


## Casillas vecinas del borde (8 vecinas, sin las propias), desde donde se deposita.
func adjacent_cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(origin.y - 1, origin.y + size.y + 1):
		for x in range(origin.x - 1, origin.x + size.x + 1):
			var p := Vector2i(x, y)
			if not occupies(p):
				out.append(p)
	return out


func is_adjacent(p: Vector2i) -> bool:
	return not occupies(p) \
		and p.x >= origin.x - 1 and p.y >= origin.y - 1 \
		and p.x <= origin.x + size.x and p.y <= origin.y + size.y


func to_dict() -> Dictionary:
	var q: Array = []
	for e in queue:
		q.append({"unit_kind": e["unit_kind"], "cost": e["cost"].duplicate(), "remaining": e["remaining"]})
	return {"id": id, "kind": kind, "origin": [origin.x, origin.y], "size": [size.x, size.y],
		"queue": q, "rally": rally.duplicate(true),
		"effort": effort, "progress": progress, "complete": complete, "walkable": walkable}


## Motivo por el que no se puede encargar `kind` en `b`: "" si se puede, o "resolving",
## "not_producible", "queue_full", "no_resources".
static func can_queue(state: GameState, data: GameData, b: Building, kind: String, resolving: bool = false) -> String:
	if resolving:
		return "resolving"
	if not data.units.has(kind) or not data.can_produce(b.kind, kind):
		return "not_producible"
	if b.queue.size() >= data.queue_capacity(b.kind):
		return "queue_full"
	if Population.current(state) >= Population.maximum(state, data):
		return "population_cap"
	var cost: Dictionary = data.unit_cost(kind)
	for t in cost:
		if int(state.stocks.get(t, 0)) < int(cost[t]):
			return "no_resources"
	return ""


## Encarga una unidad: paga el coste y la añade al final de la cola. false si no se puede.
static func queue_unit(state: GameState, data: GameData, b: Building, kind: String, resolving: bool = false) -> bool:
	if can_queue(state, data, b, kind, resolving) != "":
		return false
	var cost: Dictionary = data.unit_cost(kind)
	for t in cost:
		state.stocks[t] = int(state.stocks[t]) - int(cost[t])
	b.queue.append({"unit_kind": kind, "cost": cost, "remaining": data.train_turns(kind)})
	return true


## Cancela el encargo `index` y reembolsa el coste pagado. false si no existe o se resuelve.
static func cancel(state: GameState, b: Building, index: int, resolving: bool = false) -> bool:
	if resolving or index < 0 or index >= b.queue.size():
		return false
	var cost: Dictionary = b.queue[index]["cost"]
	for t in cost:
		state.stocks[t] = int(state.stocks.get(t, 0)) + int(cost[t])
	b.queue.remove_at(index)
	return true


## Motivo por el que `unit_id` no puede construir `kind` con esquina `origin`: "" si se puede, o
## "resolving", "not_buildable", "no_resources", "out_of_bounds", "blocked", "unit_in_the_way",
## "not_near_dropoff", "unreachable" (research.md §5).
static func can_build(state: GameState, data: GameData, unit_id: int, kind: String, origin: Vector2i,
		resolving: bool = false) -> String:
	if resolving:
		return "resolving"
	if not data.is_buildable(kind) or not state.units.has(unit_id):
		return "not_buildable"
	var cost: Dictionary = data.building_cost(kind)
	for t in cost:
		if int(state.stocks.get(t, 0)) < int(cost[t]):
			return "no_resources"
	var footprint: Array[Vector2i] = _footprint(origin, data.building_size(kind))
	for p in footprint:
		if not state.map.in_bounds(p):
			return "out_of_bounds"
	if state.vision != null:
		for p in footprint:
			if not state.vision.is_explored(p):
				return "unexplored"
	for p in footprint:
		if not state.map.is_walkable(p):
			return "blocked"
		# Los edificios transitables no bloquean el mapa: hay que descartar el solape a mano.
		for other_b: Building in state.buildings.values():
			if other_b.occupies(p):
				return "blocked"
	var u: Unit = state.units[unit_id]
	if not data.can_work(u.kind):
		return "not_a_builder"
	for other: Unit in state.units.values():
		if footprint.has(other.pos):
			return "unit_in_the_way"
	if not _near_required(state, data, kind, origin):
		return "not_near_dropoff"
	var solid: Dictionary = {}
	if not data.is_walkable_building(kind):
		for p in footprint:
			solid[p] = true
	var goals: Array[Vector2i] = []
	for y in range(origin.y - 1, origin.y + data.building_size(kind).y + 1):
		for x in range(origin.x - 1, origin.x + data.building_size(kind).x + 1):
			var p := Vector2i(x, y)
			if not footprint.has(p) and state.map.is_walkable(p):
				goals.append(p)
	if goals.has(u.cell()):
		return ""
	for g in goals:
		if not Pathfinder.find_path(state.map, u.cell(), g, solid).is_empty():
			return ""
	return "unreachable"


## Coloca la obra (paga el coste y ocupa la huella). Devuelve null si `can_build` la rechaza.
static func place_site(state: GameState, data: GameData, unit_id: int, kind: String, origin: Vector2i,
		resolving: bool = false) -> Building:
	if can_build(state, data, unit_id, kind, origin, resolving) != "":
		return null
	var cost: Dictionary = data.building_cost(kind)
	for t in cost:
		state.stocks[t] = int(state.stocks[t]) - int(cost[t])
	var b := Building.new()
	b.id = state.new_id()
	b.kind = kind
	b.origin = origin
	b.size = data.building_size(kind)
	b.walkable = data.is_walkable_building(kind)
	b.effort = data.build_effort(kind)
	b.progress = 0
	b.complete = false
	state.buildings[b.id] = b
	state.rebuild_occupancy()
	return b


## Cancela una obra: reembolsa el coste solo si no hay progreso, libera la huella y cancela las
## órdenes build asociadas. false si no es una obra o se está resolviendo.
static func cancel_site(state: GameState, data: GameData, building_id: int, resolving: bool = false) -> bool:
	if resolving or not state.buildings.has(building_id):
		return false
	var b: Building = state.buildings[building_id]
	if b.complete:
		return false
	if b.progress == 0:
		var cost: Dictionary = data.building_cost(b.kind)
		for t in cost:
			state.stocks[t] = int(state.stocks.get(t, 0)) + int(cost[t])
	for u: Unit in state.units.values():
		var o: Order = u.order
		if o != null and o.type == Order.TYPE_BUILD and o.target_building_id == building_id and o.is_active():
			o.status = Order.STATUS_CANCELLED
			u.path.clear()
			u.state = Unit.State.IDLE
	state.buildings.erase(building_id)
	state.rebuild_occupancy()
	return true


## true si `kind` no exige vecindad (`place_near` vacío) o hay un edificio terminado de esos tipos
## a distancia Chebyshev ≤ 1 entre huellas (adyacencia, diagonal incluida).
static func _near_required(state: GameState, data: GameData, kind: String, origin: Vector2i) -> bool:
	var near: Array[String] = data.place_near(kind)
	if near.is_empty():
		return true
	var size: Vector2i = data.building_size(kind)
	for b: Building in state.buildings.values():
		if not b.complete or not near.has(b.kind):
			continue
		var dx: int = maxi(b.origin.x - (origin.x + size.x - 1), origin.x - (b.origin.x + b.size.x - 1))
		var dy: int = maxi(b.origin.y - (origin.y + size.y - 1), origin.y - (b.origin.y + b.size.y - 1))
		if maxi(dx, dy) <= 1:
			return true
	return false


static func _footprint(origin: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			out.append(origin + Vector2i(x, y))
	return out


static func from_dict(d: Dictionary) -> Building:
	var b := Building.new()
	b.id = int(d["id"])
	b.kind = String(d["kind"])
	b.origin = Vector2i(int(d["origin"][0]), int(d["origin"][1]))
	b.size = Vector2i(int(d["size"][0]), int(d["size"][1]))
	for e in d.get("queue", []):
		var cost: Dictionary = {}
		for t in e["cost"]:
			cost[String(t)] = int(e["cost"][t])
		b.queue.append({"unit_kind": String(e["unit_kind"]), "cost": cost, "remaining": int(e["remaining"])})
	b.effort = int(d.get("effort", 0))
	b.progress = int(d.get("progress", 0))
	b.complete = bool(d.get("complete", true))
	b.walkable = bool(d.get("walkable", false))
	var r: Dictionary = d.get("rally", {})
	if not r.is_empty():
		b.rally = {"pos": [int(r["pos"][0]), int(r["pos"][1])], "resource_id": int(r["resource_id"]),
			"resource_type": String(r["resource_type"])}
	return b
