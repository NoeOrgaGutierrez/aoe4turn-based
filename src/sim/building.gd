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
		"queue": q, "rally": rally.duplicate(true)}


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
	var r: Dictionary = d.get("rally", {})
	if not r.is_empty():
		b.rally = {"pos": [int(r["pos"][0]), int(r["pos"][1])], "resource_id": int(r["resource_id"]),
			"resource_type": String(r["resource_type"])}
	return b
