class_name Order
extends RefCounted
## Orden de un aldeano: mover o recolectar.

const TYPE_MOVE := "move"
const TYPE_GATHER := "gather"
const TYPE_BUILD := "build"
const TYPE_FARM := "farm"
## Exploración automática del explorador (#187): `target_pos` es el destino de este turno.
const TYPE_EXPLORE := "explore"
const STATUS_PENDING := "pending"
const STATUS_IN_PROGRESS := "in_progress"
const STATUS_COMPLETED := "completed"
const STATUS_CANCELLED := "cancelled"

var type: String = TYPE_MOVE
## Punto pedido en unidades de casilla (continuo).
var target_pos: Vector2 = Vector2.ZERO
var target_resource_id: int = -1
## Tipo del recurso a recolectar; permite elegir el siguiente al agotarse el actual.
var resource_type: String = ""
## Obra a construir (orden build); -1 si no aplica.
var target_building_id: int = -1
var status: String = STATUS_PENDING


## Casilla que contiene a `target_pos`.
func target_cell() -> Vector2i:
	return Vector2i(floori(target_pos.x), floori(target_pos.y))


func is_active() -> bool:
	return status == STATUS_PENDING or status == STATUS_IN_PROGRESS


func to_dict() -> Dictionary:
	return {
		"type": type,
		"target_pos": [target_pos.x, target_pos.y],
		"target_resource_id": target_resource_id,
		"resource_type": resource_type,
		"target_building_id": target_building_id,
		"status": status,
	}


static func from_dict(d: Dictionary) -> Order:
	var o := Order.new()
	o.type = String(d["type"])
	o.target_pos = Vector2(float(d["target_pos"][0]), float(d["target_pos"][1]))
	o.target_resource_id = int(d["target_resource_id"])
	o.resource_type = String(d.get("resource_type", ""))
	o.target_building_id = int(d.get("target_building_id", -1))
	o.status = String(d["status"])
	return o
