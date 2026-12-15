class_name Unit
extends RefCounted
## Unidad (aldeano). Los parámetros se leen de data/units.json vía GameData.

enum State { IDLE, MOVING_TO_TARGET, GATHERING, RETURNING, DEPOSITING }

var id: int = 0
var kind: String = "villager"
var pos: Vector2i = Vector2i.ZERO
## Casilla donde estaba al empezar el turno y marca de "ya movida este turno" (#205): la orden manual de mover
## se aplica al darla; la resolución no la mueve más ese turno y la visión usa `vision_pos()`.
var turn_start_pos: Vector2i = Vector2i.ZERO
var moved: bool = false
var order: Order = null
var path: Array[Vector2i] = []
var carry_type: String = "" # "" = sin carga; un solo tipo a la vez
var carry_amount: int = 0
var state: State = State.IDLE
# Parámetros copiados de los datos al crear la unidad.
var move_per_turn: int = 0
var carry_capacity: int = 0
var gather_rate: Dictionary = {}


static func create(unit_id: int, unit_kind: String, at: Vector2i, data: GameData) -> Unit:
	var u := Unit.new()
	u.id = unit_id
	u.kind = unit_kind
	u.pos = at
	u.turn_start_pos = at
	u.move_per_turn = data.move_per_turn(unit_kind)
	u.carry_capacity = data.carry_capacity(unit_kind)
	for t in GameData.RESOURCE_TYPES:
		u.gather_rate[t] = data.gather_rate(unit_kind, t)
	return u


func to_dict() -> Dictionary:
	var path_arr: Array = []
	for p in path:
		path_arr.append([p.x, p.y])
	return {
		"id": id,
		"kind": kind,
		"pos": [pos.x, pos.y],
		"turn_start_pos": [turn_start_pos.x, turn_start_pos.y],
		"moved": moved,
		"order": order.to_dict() if order != null else null,
		"path": path_arr,
		"carry_type": carry_type,
		"carry_amount": carry_amount,
		"state": int(state),
		"move_per_turn": move_per_turn,
		"carry_capacity": carry_capacity,
		"gather_rate": gather_rate.duplicate(),
	}


static func from_dict(d: Dictionary) -> Unit:
	var u := Unit.new()
	u.id = int(d["id"])
	u.kind = String(d["kind"])
	u.pos = Vector2i(int(d["pos"][0]), int(d["pos"][1]))
	u.turn_start_pos = u.pos
	if d.has("turn_start_pos"):
		u.turn_start_pos = Vector2i(int(d["turn_start_pos"][0]), int(d["turn_start_pos"][1]))
	u.moved = bool(d.get("moved", false))
	if d["order"] != null:
		u.order = Order.from_dict(d["order"])
	for p in d["path"]:
		u.path.append(Vector2i(int(p[0]), int(p[1])))
	u.carry_type = String(d["carry_type"])
	u.carry_amount = int(d["carry_amount"])
	u.state = int(d["state"]) as State
	u.move_per_turn = int(d["move_per_turn"])
	u.carry_capacity = int(d["carry_capacity"])
	for t in d["gather_rate"]:
		u.gather_rate[t] = int(d["gather_rate"][t])
	return u


## Casilla que cuenta para la visión: la de inicio de turno si ya se movió (sin ventaja al mover y cancelar).
func vision_pos() -> Vector2i:
	return turn_start_pos if moved else pos
