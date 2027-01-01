class_name Order
extends RefCounted
## Orden de un aldeano: mover o recolectar.

const TYPE_MOVE := "move"
const TYPE_GATHER := "gather"
const TYPE_BUILD := "build"
const TYPE_FARM := "farm"
## Exploración automática del explorador (#187): `target_pos` es el destino de este turno.
const TYPE_EXPLORE := "explore"
## Atacar a una unidad enemiga (#220): `target_unit_id`. Persistente hasta que el objetivo muere o se da otra orden.
const TYPE_ATTACK := "attack"
## Curar a una tropa amiga (`Healing`): `target_unit_id`. Sigue hasta que está sana o se da otra orden.
const TYPE_HEAL := "heal"
## Ponerse a salvo dentro de `target_building_id` (`Refuge`).
const TYPE_SHELTER := "shelter"
## Comerciar (`Trade`): `target_building_id` es el edificio al que va ahora (-1 = lo decide al empezar el turno).
const TYPE_TRADE := "trade"
const STATUS_PENDING := "pending"
const STATUS_IN_PROGRESS := "in_progress"
const STATUS_COMPLETED := "completed"
const STATUS_CANCELLED := "cancelled"

var type: String = TYPE_MOVE
var target_pos: Vector2i = Vector2i.ZERO
var target_resource_id: int = -1
## Tipo del recurso a recolectar; permite elegir el siguiente al agotarse el actual.
var resource_type: String = ""
## Obra a construir (orden build); -1 si no aplica.
var target_building_id: int = -1
## Unidad a atacar o a curar (órdenes attack y heal); -1 si no aplica.
var target_unit_id: int = -1
var status: String = STATUS_PENDING
## La ha dado el reparto automático (`WorkSplit`) o una obra al acabar, no el jugador: el reparto puede cambiarla.
var auto: bool = false
## Al mover: hacia dónde ha pedido el jugador que miren al llegar, una de las 8 direcciones (cero = no ha dicho nada).
var look: Vector2i = Vector2i.ZERO
## Al atacar a una unidad: a quiénes van, por orden, los golpes que no hacen falta para tumbarla (ids de unidad o de edificio). Los que
## el jugador no reparte se reparten solos (`TurnResolver._spread_blows`).
var spare: Array[int] = []


## Las que no acaban solas (o casi): detrás de una de estas no se encola nada, se sustituye.
func is_endless() -> bool:
	return type in [TYPE_EXPLORE, TYPE_TRADE, TYPE_GATHER, TYPE_FARM]


func is_active() -> bool:
	return status == STATUS_PENDING or status == STATUS_IN_PROGRESS


func to_dict() -> Dictionary:
	var out: Dictionary = {
		"type": type,
		"target_pos": [target_pos.x, target_pos.y],
		"target_resource_id": target_resource_id,
		"resource_type": resource_type,
		"target_building_id": target_building_id,
		"target_unit_id": target_unit_id,
		"status": status,
	}
	if auto:
		out["auto"] = true
	if look != Vector2i.ZERO:
		out["look"] = [look.x, look.y]
	if not spare.is_empty():
		out["spare"] = spare.duplicate()
	return out


func copy() -> Order:
	var o := Order.new()
	o.type = type
	o.target_pos = target_pos
	o.target_resource_id = target_resource_id
	o.resource_type = resource_type
	o.target_building_id = target_building_id
	o.target_unit_id = target_unit_id
	o.status = status
	o.auto = auto
	o.look = look
	o.spare.assign(spare)
	return o


static func from_dict(d: Dictionary) -> Order:
	var o := Order.new()
	o.type = String(d["type"])
	if o.type == "attack_move": # avanzar atacando, de partidas anteriores: ya no existe
		o.type = TYPE_MOVE
	o.target_pos = Vector2i(int(d["target_pos"][0]), int(d["target_pos"][1]))
	o.target_resource_id = int(d["target_resource_id"])
	o.resource_type = String(d.get("resource_type", ""))
	o.target_building_id = int(d.get("target_building_id", -1))
	o.target_unit_id = int(d.get("target_unit_id", -1))
	o.status = String(d["status"])
	o.auto = bool(d.get("auto", false))
	var side: Array = d.get("look", [0, 0])
	o.look = Vector2i(int(side[0]), int(side[1]))
	for id in d.get("spare", []):
		o.spare.append(int(id))
	return o
