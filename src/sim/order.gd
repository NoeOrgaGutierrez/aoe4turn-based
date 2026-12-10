class_name Order
extends RefCounted
## Orden de un aldeano: mover o recolectar.

const TYPE_MOVE := "move"
const TYPE_GATHER := "gather"
const STATUS_PENDING := "pending"
const STATUS_IN_PROGRESS := "in_progress"
const STATUS_COMPLETED := "completed"
const STATUS_CANCELLED := "cancelled"

var type: String = TYPE_MOVE
var target_pos: Vector2i = Vector2i.ZERO
var target_resource_id: int = -1
## Tipo del recurso a recolectar; permite elegir el siguiente al agotarse el actual.
var resource_type: String = ""
var status: String = STATUS_PENDING


func is_active() -> bool:
	return status == STATUS_PENDING or status == STATUS_IN_PROGRESS


func to_dict() -> Dictionary:
	return {
		"type": type,
		"target_pos": [target_pos.x, target_pos.y],
		"target_resource_id": target_resource_id,
		"resource_type": resource_type,
		"status": status,
	}


static func from_dict(d: Dictionary) -> Order:
	var o := Order.new()
	o.type = String(d["type"])
	o.target_pos = Vector2i(int(d["target_pos"][0]), int(d["target_pos"][1]))
	o.target_resource_id = int(d["target_resource_id"])
	o.resource_type = String(d.get("resource_type", ""))
	o.status = String(d["status"])
	return o
