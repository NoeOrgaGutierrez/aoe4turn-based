class_name Building
extends RefCounted
## Edificio (centro urbano). Punto de depósito desde cualquier casilla adyacente.

var id: int = 0
var kind: String = "town_center"
var origin: Vector2i = Vector2i.ZERO # esquina superior izquierda
var size: Vector2i = Vector2i(3, 3)
## Cola de producción y de investigación: unidad {unit_kind, cost, remaining} o mejora {tech, cost, remaining} (ver
## `Progress`); el elemento 0 es el que avanza. Los guardados antiguos pueden traer un avance de edad {age, ...}, que se
## devuelve al cargar (`GameState.from_dict`).
var queue: Array[Dictionary] = []
## En tiempo real, parte del turno de producción de ahora que ya ha pasado (0 a 1), para enseñarla. No se guarda.
var ticked: float = 0.0
## Punto de reunión: {pos: [x, y], resource_id, resource_type}; {} si no hay.
var rally: Dictionary = {}
## Esfuerzo total de la obra (0 si no es una obra) y avance acumulado.
var effort: int = 0
var progress: int = 0
## false = obra en construcción (no produce ni aporta población).
var complete: bool = true
## true = los aldeanos pueden pisar su huella (granja); no bloquea el movimiento.
var walkable: bool = false
## "wall" (muralla), "gate" (puerta) o "" (de `data/`, `barrier`): bloquea el paso; la puerta se abre a su dueño.
var barrier: String = ""
## Vida actual y máxima (de `data/`). Con vida 0 queda en ruinas: deja de funcionar.
var hp: int = 1
var max_hp: int = 1
## Dueño: "player" o "rival" (#222). Solo el dueño lo usa: produce, deposita y le da visión y población.
var owner: String = Unit.OWNER_PLAYER
## Coste pagado al colocar la obra (con los modificadores de entonces): lo que se devuelve al cancelarla. Vacío =
## el de `data/`.
var paid: Dictionary = {}
## Monumento: edad que se alcanza al terminarlo (0 = no es un monumento) y ventaja elegida (`data/monuments.json`).
var monument_age: int = 0
var advantage: String = ""
## Obra: aldeanos que su dueño quiere en ella (`WorkSplit`); -1 = no lo lleva el reparto (la IA, los tramos de muralla).
var crew: int = -1
## La obra repara unas ruinas (`Ruins`): al cancelarla vuelven a serlo.
var repairing: bool = false
## Producción doble encendida: cada encargo hace dos unidades y cuesta piedra (`double_production`).
var double: bool = false
## «Crear sin parar»: la tropa que se vuelve a encargar sola ("" = ninguna; solo una por edificio).
var repeat: String = ""
## Escuela militar (`school`): tropa elegida ("" = la primera) y turnos que lleva preparando la siguiente.
var school_kind: String = ""
var school_turns: int = 0
## Traslado en curso (`relocate`): destino, turnos restantes y coste ya cobrado.
var relocate_target: Vector2i = Vector2i(-1, -1)
var relocate_remaining: int = 0
var relocate_paid: Dictionary = {}
## Aldeanos a salvo dentro (`Refuge`): no están en `GameState.units` hasta que salen.
var inside: Array[Unit] = []
## Destino elegido para los comerciantes de un mercado (`Trade.route_of`); -1 = el más cercano.
var trade_route: int = -1
## Comercio parado: los comerciantes de este mercado vuelven y esperan en él.
var trade_paused: bool = false


## Casillas ocupadas por el edificio.
func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			out.append(origin + Vector2i(x, y))
	return out


## En ruinas (vida 0): sin población, depósito ni producción; sigue ocupando su huella.
func is_ruined() -> bool:
	return hp <= 0


## Pone la vida de los datos (llamar al crear el edificio); `mods` (civilización, mejoras, edad) la escala con
## `build_hp_mult`.
func init_hp(data: GameData, mods: Modifiers = null) -> void:
	max_hp = data.max_hp(kind)
	if mods != null:
		max_hp = mods.building_hp(kind, max_hp)
	hp = max_hp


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
		var entry: Dictionary = {"cost": e["cost"].duplicate(), "remaining": e["remaining"]}
		for key in ["unit_kind", "tech", "age", "count", "men", "needs_room"]:
			if e.has(key):
				entry[key] = e[key]
		q.append(entry)
	var out: Dictionary = {"id": id, "kind": kind, "origin": [origin.x, origin.y], "size": [size.x, size.y],
		"queue": q, "rally": rally.duplicate(true),
		"effort": effort, "progress": progress, "complete": complete, "walkable": walkable,
		"hp": hp, "max_hp": max_hp, "owner": owner}
	if not paid.is_empty():
		out["paid"] = paid.duplicate()
	if relocate_remaining > 0:
		out["relocate_target"] = [relocate_target.x, relocate_target.y]
		out["relocate_remaining"] = relocate_remaining
		out["relocate_paid"] = relocate_paid.duplicate()
	if barrier != "":
		out["barrier"] = barrier
	if double:
		out["double"] = true
	if repeat != "":
		out["repeat"] = repeat
	if school_kind != "":
		out["school_kind"] = school_kind
	if school_turns > 0:
		out["school_turns"] = school_turns
	if monument_age > 0:
		out["monument_age"] = monument_age
		out["advantage"] = advantage
	if crew >= 0 and not complete:
		out["crew"] = crew
	if trade_route >= 0:
		out["trade_route"] = trade_route
	if trade_paused:
		out["trade_paused"] = true
	if repairing:
		out["repairing"] = true
	if not inside.is_empty():
		out["inside"] = inside.map(func(u: Unit) -> Dictionary: return u.to_dict())
	return out


## Máscara de uniones con las piezas defensivas vecinas del mismo dueño (ver `Defensas.wall_neighbours`).
func wall_neighbours(buildings: Dictionary, data: GameData) -> int:
	return Defensas.wall_neighbours(buildings, data, self)


## Motivo por el que no se puede encargar `kind` en `b`: "" si se puede, o "resolving", "ruined", "unfinished" (aún en obra),
## "not_producible", "age" (aún no se ha alcanzado su edad), "evolve" (falta su mejora), "superseded" (ya se hace otra mejor), "queue_full", "population_cap", "no_resources".
static func can_queue(state: GameState, data: GameData, b: Building, kind: String, resolving: bool = false) -> String:
	if resolving:
		return "resolving"
	if b.is_ruined():
		return "ruined"
	if not b.complete:
		return "unfinished"
	if b.relocate_remaining > 0:
		return "relocating"
	if not data.units.has(kind) or not data.can_produce(b.kind, kind) \
			or not data.available_to(kind, state.civ_of(b.owner)):
		return "not_producible"
	if data.kind_age(kind) > state.age_of(b.owner):
		return "age"
	var step: String = data.step_status(kind, state.age_of(b.owner), state.techs_of(b.owner))
	if step != "":
		return step
	if b.queue.size() >= state.mods_of(b.owner, data).queue_capacity(b.kind, data.queue_capacity(b.kind)):
		return "queue_full"
	var count: int = batch_size(state, data, b)
	var limit: int = data.max_owned(kind)
	if limit > 0 and owned_count(state, b.owner, kind) + count > limit:
		return "max_owned"
	var people: int = Population.current(state, b.owner) + count
	if people > Population.maximum(state, data, b.owner) and people > Population.maximum(state, data, b.owner, true):
		return "population_cap"
	var cost: Dictionary = queue_cost(state, data, b, kind)
	var stocks: Dictionary = state.stocks_of(b.owner)
	for t in cost:
		if int(stocks.get(t, 0)) < int(cost[t]):
			return "no_resources"
	return ""


## Encarga una unidad: paga el coste y la añade al final de la cola. false si no se puede.
static func queue_unit(state: GameState, data: GameData, b: Building, kind: String, resolving: bool = false) -> bool:
	if can_queue(state, data, b, kind, resolving) != "":
		return false
	var mods: Modifiers = state.mods_of(b.owner, data)
	var cost: Dictionary = queue_cost(state, data, b, kind)
	var stocks: Dictionary = state.stocks_of(b.owner)
	for t in cost:
		stocks[t] = int(stocks.get(t, 0)) - int(cost[t])
	var job: Dictionary = {"unit_kind": kind, "cost": cost, "remaining": mods.train_turns(kind)}
	if data.squad(kind) > 1:
		job["men"] = data.squad(kind)
	if batch_size(state, data, b) > 1:
		job["count"] = batch_size(state, data, b)
	if Population.current(state, b.owner) + batch_size(state, data, b) > Population.maximum(state, data, b.owner):
		job["needs_room"] = true # cuenta con una casa que se acaba este turno: no sale hasta que quepa
	b.queue.append(job)
	return true


## Motivos por los que una tropa no se puede crear sin parar: no es cosa de esperar a tener recursos o sitio.
const CANNOT_REPEAT: Array[String] = ["not_producible", "superseded", "evolve", "age", "ruined", "unfinished", "relocating"]


## «Crear sin parar»: encarga otra vez la tropa elegida si no queda ninguna en cola. Si no se puede pagar o no cabe, no hace
## nada y se reintenta cada turno.
static func queue_repeat(state: GameState, data: GameData, b: Building) -> void:
	if b.repeat == "" or b.has_queued(b.repeat) or (b.repeat == "villager" and state.work_split.has(b.owner)): # a esos los encarga el contador
		return
	if can_queue(state, data, b, b.repeat) in ["not_producible", "superseded"]:
		b.repeat = ""
	else:
		queue_unit(state, data, b, b.repeat)


func has_queued(unit_kind: String) -> bool:
	return queue.any(func(job: Dictionary) -> bool: return String(job.get("unit_kind", "")) == unit_kind)


## La tropa que se repite en un edificio guardado. Antes `repeat` era sí o no para todo el edificio: vale la primera que esperaba o
## estaba en cola.
static func _repeat_from(d: Dictionary, jobs: Array[Dictionary]) -> String:
	var saved: Variant = d.get("repeat", "")
	if saved is String:
		return saved
	if not saved:
		return ""
	for k in d.get("waiting", []):
		return String(k)
	for job in jobs:
		if job.has("unit_kind"):
			return String(job["unit_kind"])
	return ""


## true si el dueño de `b` puede producir de dos en dos: su civilización lo permite y tiene en pie el edificio que pide.
static func can_double(state: GameState, data: GameData, b: Building) -> bool:
	var rule: Dictionary = state.mods_of(b.owner, data).double_production()
	if rule.is_empty() or data.buildings.get(b.kind, {}).get("produces", []).is_empty():
		return false
	for other: Building in state.buildings.values():
		if other.owner == b.owner and other.kind == rule["building"] and other.complete and not other.is_ruined():
			return true
	return false


## Unidades que hace cada encargo de `b`: 2 con la producción doble encendida y posible; si no, 1.
static func batch_size(state: GameState, data: GameData, b: Building) -> int:
	return 2 if b.double and can_double(state, data, b) else 1


## Coste de encargar `kind` en `b`: el de la unidad o, con producción doble, el de dos más su piedra.
static func queue_cost(state: GameState, data: GameData, b: Building, kind: String) -> Dictionary:
	var mods: Modifiers = state.mods_of(b.owner, data)
	var cost: Dictionary = mods.unit_cost(kind)
	var count: int = batch_size(state, data, b)
	if count > 1:
		for t in cost:
			cost[t] = int(cost[t]) * count
		cost["stone"] = int(cost.get("stone", 0)) + int(mods.double_production()["stone"]) * maxi(data.squad(kind), 1)
	return cost


## Unidades o edificios de `kind` que tiene `owner`, con las que están en cola y las obras.
static func owned_count(state: GameState, owner: String, kind: String) -> int:
	var n: int = 0
	for u: Unit in state.units.values():
		if u.owner == owner and u.kind == kind and not u.dead:
			n += 1
	for b: Building in state.buildings.values():
		if b.owner != owner:
			continue
		if b.kind == kind and not b.is_ruined():
			n += 1
		for e in b.queue:
			if e.get("unit_kind", "") == kind:
				n += int(e.get("count", 1))
	return n


## Cancela el encargo `index` y reembolsa el coste pagado. false si no existe o se resuelve.
static func cancel(state: GameState, b: Building, index: int, resolving: bool = false) -> bool:
	if resolving or index < 0 or index >= b.queue.size():
		return false
	var cost: Dictionary = b.queue[index]["cost"]
	var stocks: Dictionary = state.stocks_of(b.owner)
	for t in cost:
		stocks[t] = int(stocks.get(t, 0)) + int(cost[t])
	b.queue.remove_at(index)
	return true


## Motivo por el que `unit_id` no puede construir `kind` (`monument:<ventaja>` para un monumento, con los motivos de
## `Progress.can_raise_monument`) con esquina `origin`: "" si se puede, o
## "resolving", "not_buildable", "age", "no_resources", "out_of_bounds", "blocked", "no_room_to_displace",
## "not_near_dropoff", "unreachable" (research.md §5).
static func can_build(state: GameState, data: GameData, unit_id: int, kind: String, origin: Vector2i,
		resolving: bool = false) -> String:
	if resolving:
		return "resolving"
	var advantage: String = GameData.kind_advantage(kind)
	kind = GameData.base_kind(kind)
	var monument: bool = data.is_monument(kind)
	if not (data.is_buildable(kind) or monument) or not state.units.has(unit_id):
		return "not_buildable"
	var owner: String = state.units[unit_id].owner
	if monument:
		var blocked: String = Progress.can_raise_monument(state, data, owner, advantage)
		if blocked != "":
			return blocked
	if not data.available_to(kind, state.civ_of(owner)):
		return "not_buildable"
	if data.kind_age(kind) > state.age_of(owner):
		return "age"
	if data.max_owned(kind) > 0 and owned_count(state, owner, kind) >= data.max_owned(kind):
		return "max_owned"
	if not monument:
		var cost: Dictionary = state.mods_of(owner, data).building_cost(kind)
		var stocks: Dictionary = state.stocks_of(owner)
		for t in cost:
			if int(stocks.get(t, 0)) < int(cost[t]):
				return "no_resources"
	var footprint: Array[Vector2i] = _footprint(origin, data.building_size(kind))
	for p in footprint:
		if not state.map.in_bounds(p):
			return "out_of_bounds"
	var vision: Vision = state.vision_of(owner)
	if vision != null:
		for p in footprint:
			if not vision.is_explored(p):
				return "unexplored"
	for p in footprint:
		if not state.map.is_walkable(p) or not state.map.is_buildable_ground(p):
			return "blocked"
		# Los edificios transitables no bloquean el mapa: hay que descartar el solape a mano.
		for other_b: Building in state.buildings.values():
			if other_b.occupies(p):
				return "blocked"
	if not CivIncome.has_vein(state, data, kind, origin):
		return "no_vein"
	var u: Unit = state.units[unit_id]
	if not data.can_work(u.kind):
		return "not_a_builder"
	var moves: Dictionary = displacement(state, data, footprint)
	if moves.has(-1):
		return "no_room_to_displace"
	if not _near_required(state, data, kind, origin, owner):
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
	var from: Vector2i = moves.get(unit_id, u.pos)
	if goals.has(from):
		return ""
	for g in goals:
		if not Pathfinder.find_path(state.map, from, g, solid, owner).is_empty():
			return ""
	return "unreachable"


## Coloca la obra (paga el coste y ocupa la huella). Devuelve null si `can_build` la rechaza.
static func place_site(state: GameState, data: GameData, unit_id: int, kind: String, origin: Vector2i,
		resolving: bool = false) -> Building:
	if can_build(state, data, unit_id, kind, origin, resolving) != "":
		return null
	var owner: String = state.units[unit_id].owner
	var mods: Modifiers = state.mods_of(owner, data)
	var advantage: String = GameData.kind_advantage(kind)
	kind = GameData.base_kind(kind)
	var target_age: int = Progress.next_age(state, data, owner) if data.is_monument(kind) else 0
	var cost: Dictionary = data.age_cost(target_age) if target_age > 0 else mods.building_cost(kind)
	var stocks: Dictionary = state.stocks_of(owner)
	for t in cost:
		stocks[t] = int(stocks[t]) - int(cost[t])
	_displace_units(state, data, displacement(state, data, _footprint(origin, data.building_size(kind))))
	var b := Building.new()
	b.id = state.new_id()
	b.kind = kind
	b.owner = owner
	b.origin = origin
	b.size = data.building_size(kind)
	b.effort = mods.age_effort(target_age) if target_age > 0 else data.build_effort(kind)
	b.monument_age = target_age
	b.advantage = advantage
	b.walkable = data.is_walkable_building(kind)
	b.barrier = data.barrier(kind)
	b.progress = 0
	b.complete = false
	b.paid = cost.duplicate()
	b.init_hp(data, mods)
	state.buildings[b.id] = b
	state.rebuild_occupancy()
	return b


## Unidades que estorban en `footprint` y a dónde se apartan: id -> casilla. Cada una va a la casilla
## adyacente a la huella con hueco más cercana por ruta (desempate: menor y, menor x), por id ascendente,
## contando las unidades presentes y las ya apartadas. Si alguna no tiene sitio, devuelve {-1: true}.
static func displacement(state: GameState, data: GameData, footprint: Array[Vector2i]) -> Dictionary:
	var moves: Dictionary = {}
	var ids: Array[int] = []
	var counts: Dictionary = {}
	for u: Unit in state.units.values():
		if footprint.has(u.pos):
			ids.append(u.id)
		else:
			counts[u.pos] = int(counts.get(u.pos, 0)) + 1
	if ids.is_empty():
		return moves
	ids.sort()
	var ring: Array[Vector2i] = []
	for f in footprint:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var p := f + Vector2i(dx, dy)
				if not footprint.has(p) and not ring.has(p) and state.map.is_walkable(p):
					ring.append(p)
	for id in ids:
		var u: Unit = state.units[id]
		var field: PackedInt32Array = Pathfinder.distance_field(state.map, u.pos, u.owner)
		var best: Vector2i = Pathfinder.NO_CELL
		var best_d: int = -1
		for p in ring:
			var d: int = field[p.y * state.map.width + p.x]
			if d < 0 or Squads.full(int(counts.get(p, 0))):
				continue
			if best_d < 0 or d < best_d or (d == best_d and (p.y < best.y or (p.y == best.y and p.x < best.x))):
				best = p
				best_d = d
		if best_d < 0:
			return {-1: true}
		moves[id] = best
		counts[best] = int(counts.get(best, 0)) + 1
	return moves


## Aplica el apartado: mueve las unidades y recalcula la ruta de las que van a una casilla (orden mover);
## el resto conserva su orden y recalcula su ruta al resolver. No gasta movimiento del turno.
static func _displace_units(state: GameState, _data: GameData, moves: Dictionary) -> void:
	for id: int in moves:
		var u: Unit = state.units[id]
		u.pos = moves[id]
		u.path.clear()
		var o: Order = u.order
		if o != null and o.is_active() and o.type == Order.TYPE_MOVE and u.pos != o.target_pos:
			u.path = Pathfinder.find_path(state.map, u.pos, o.target_pos, {}, u.owner)


## Cancela una obra: reembolsa el coste solo si no hay progreso, libera la huella (una reparación vuelve a ser ruinas) y
## cancela las órdenes build asociadas. false si no es una obra, si está en ruinas o se está resolviendo.
static func cancel_site(state: GameState, data: GameData, building_id: int, resolving: bool = false) -> bool:
	if resolving or not state.buildings.has(building_id):
		return false
	var b: Building = state.buildings[building_id]
	if b.complete or b.is_ruined():
		return false
	if b.progress == 0:
		var cost: Dictionary = b.paid if not b.paid.is_empty() else data.building_cost(b.kind)
		var stocks: Dictionary = state.stocks_of(b.owner)
		for t in cost:
			stocks[t] = int(stocks.get(t, 0)) + int(cost[t])
	release_builders(state, building_id)
	if b.repairing:
		Ruins.stop_repair(b)
		return true
	state.buildings.erase(building_id)
	state.rebuild_occupancy()
	return true


## Los que construían en `building_id` quedan sin orden.
static func release_builders(state: GameState, building_id: int) -> void:
	for u: Unit in state.units.values():
		var o: Order = u.order
		if o != null and o.type == Order.TYPE_BUILD and o.target_building_id == building_id and o.is_active():
			o.status = Order.STATUS_CANCELLED
			u.path.clear()
			u.state = Unit.State.IDLE


static func relocation_target_valid(state: GameState, data: GameData, b: Building, target: Vector2i) -> bool:
	if target == b.origin or not CivIncome.has_vein(state, data, b.kind, target):
		return false
	var old_cells: Array[Vector2i] = b.cells()
	for y in b.size.y:
		for x in b.size.x:
			var cell: Vector2i = target + Vector2i(x, y)
			if not state.map.is_buildable_ground(cell):
				return false
			if old_cells.has(cell):
				continue
			if state.map.blocked.has(cell):
				return false
			for other: Building in state.buildings.values():
				if other.id != b.id and other.occupies(cell):
					return false
			for resource: ResourceNode in state.resources.values():
				if resource.pos == cell:
					return false
	return true


## true si `kind` no exige vecindad (`place_near` vacío) o hay un edificio terminado de esos tipos
## a distancia Chebyshev ≤ 1 entre huellas (adyacencia, diagonal incluida).
static func _near_required(state: GameState, data: GameData, kind: String, origin: Vector2i,
		owner: String) -> bool:
	var near: Array[String] = data.place_near(kind)
	if near.is_empty():
		return true
	var size: Vector2i = data.building_size(kind)
	for b: Building in state.buildings.values():
		if not b.complete or b.owner != owner or not near.has(b.kind):
			continue
		var dx: int = maxi(b.origin.x - (origin.x + size.x - 1), origin.x - (b.origin.x + b.size.x - 1))
		var dy: int = maxi(b.origin.y - (origin.y + size.y - 1), origin.y - (b.origin.y + b.size.y - 1))
		if maxi(dx, dy) <= 1:
			return true
	return false


## Casillas (Chebyshev) entre las huellas de dos edificios: 1 si se tocan.
static func gap(a: Building, b: Building) -> int:
	var dx: int = maxi(a.origin.x - (b.origin.x + b.size.x - 1), b.origin.x - (a.origin.x + a.size.x - 1))
	var dy: int = maxi(a.origin.y - (b.origin.y + b.size.y - 1), b.origin.y - (a.origin.y + a.size.y - 1))
	return maxi(maxi(dx, dy), 0)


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
		var entry: Dictionary = {"cost": cost, "remaining": int(e["remaining"])}
		for key in ["unit_kind", "tech"]:
			if e.has(key):
				entry[key] = String(e[key])
		if e.has("age"):
			entry["age"] = int(e["age"])
		if e.has("men"):
			entry["men"] = int(e["men"])
		if e.get("needs_room", false):
			entry["needs_room"] = true
		if e.has("count"):
			entry["count"] = int(e["count"])
		b.queue.append(entry)
	b.effort = int(d.get("effort", 0))
	b.progress = int(d.get("progress", 0))
	b.complete = bool(d.get("complete", true))
	b.walkable = bool(d.get("walkable", false))
	b.barrier = String(d.get("barrier", ""))
	b.double = bool(d.get("double", false))
	b.repeat = _repeat_from(d, b.queue)
	b.school_kind = String(d.get("school_kind", ""))
	b.school_turns = int(d.get("school_turns", 0))
	b.monument_age = int(d.get("monument_age", 0))
	b.advantage = String(d.get("advantage", ""))
	b.crew = int(d.get("crew", -1))
	b.trade_route = int(d.get("trade_route", -1))
	b.trade_paused = bool(d.get("trade_paused", false))
	b.repairing = bool(d.get("repairing", false))
	b.hp = int(d.get("hp", 1))
	b.max_hp = int(d.get("max_hp", b.hp))
	b.owner = String(d.get("owner", Unit.OWNER_PLAYER))
	for t in d.get("paid", {}):
		b.paid[String(t)] = int(d["paid"][t])
	var relocate: Array = d.get("relocate_target", [-1, -1])
	b.relocate_target = Vector2i(int(relocate[0]), int(relocate[1]))
	b.relocate_remaining = int(d.get("relocate_remaining", 0))
	for t in d.get("relocate_paid", {}):
		b.relocate_paid[String(t)] = int(d["relocate_paid"][t])
	for u in d.get("inside", []):
		b.inside.append(Unit.from_dict(u))
	var r: Dictionary = d.get("rally", {})
	if not r.is_empty():
		b.rally = {"pos": [int(r["pos"][0]), int(r["pos"][1])], "resource_id": int(r["resource_id"]),
			"resource_type": String(r["resource_type"])}
	return b
