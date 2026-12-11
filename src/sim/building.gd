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
		"effort": effort, "progress": progress, "complete": complete}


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
	var r: Dictionary = d.get("rally", {})
	if not r.is_empty():
		b.rally = {"pos": [int(r["pos"][0]), int(r["pos"][1])], "resource_id": int(r["resource_id"]),
			"resource_type": String(r["resource_type"])}
	return b
