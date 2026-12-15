class_name Unit
extends RefCounted
## Unidad (aldeano). Los parámetros se leen de data/units.json vía GameData.

enum State { IDLE, MOVING_TO_TARGET, GATHERING, RETURNING, DEPOSITING }

var id: int = 0
var kind: String = "villager"
## Posición continua en unidades de casilla (el centro de la casilla (x, y) es (x + 0.5, y + 0.5)).
var pos: Vector2 = Vector2.ZERO
var order: Order = null
var path: Array[Vector2] = []
## Versión de obstáculos con la que se validó `path` (derivado, no se serializa).
var nav_version: int = -1
var carry_type: String = "" # "" = sin carga; un solo tipo a la vez
var carry_amount: int = 0
var state: State = State.IDLE
# Parámetros copiados de los datos al crear la unidad.
var move_per_turn: float = 0.0
var radius: float = 0.2
var reach: float = 0.6
var carry_capacity: int = 0
var gather_rate: Dictionary = {}


## `at` es la casilla de nacimiento: la unidad aparece en su centro.
static func create(unit_id: int, unit_kind: String, at: Vector2i, data: GameData) -> Unit:
	var u := Unit.new()
	u.id = unit_id
	u.kind = unit_kind
	u.set_cell(at)
	u.move_per_turn = data.move_per_turn(unit_kind)
	u.radius = data.radius(unit_kind)
	u.reach = data.reach(unit_kind)
	u.carry_capacity = data.carry_capacity(unit_kind)
	for t in GameData.RESOURCE_TYPES:
		u.gather_rate[t] = data.gather_rate(unit_kind, t)
	return u


## Redondea una coordenada a 1/1000 (determinismo del guardado, data-model «Unit.pos»).
static func round_pos(p: Vector2) -> Vector2:
	return Vector2(roundf(p.x * 1000.0) / 1000.0, roundf(p.y * 1000.0) / 1000.0)


## Casilla lógica que contiene a la unidad.
func cell() -> Vector2i:
	return Vector2i(floori(pos.x), floori(pos.y))


## Coloca la unidad en el centro de la casilla `c`.
func set_cell(c: Vector2i) -> void:
	pos = Vector2(c.x + 0.5, c.y + 0.5)


func to_dict() -> Dictionary:
	var path_arr: Array = []
	for p in path:
		path_arr.append([p.x, p.y])
	return {
		"id": id,
		"kind": kind,
		"pos": [pos.x, pos.y],
		"order": order.to_dict() if order != null else null,
		"path": path_arr,
		"carry_type": carry_type,
		"carry_amount": carry_amount,
		"state": int(state),
		"move_per_turn": move_per_turn,
			"radius": radius,
			"reach": reach,
		"carry_capacity": carry_capacity,
		"gather_rate": gather_rate.duplicate(),
	}


static func from_dict(d: Dictionary) -> Unit:
	var u := Unit.new()
	u.id = int(d["id"])
	u.kind = String(d["kind"])
	u.pos = Vector2(float(d["pos"][0]), float(d["pos"][1]))
	if d["order"] != null:
		u.order = Order.from_dict(d["order"])
	for p in d["path"]:
		u.path.append(Vector2(float(p[0]), float(p[1])))
	u.carry_type = String(d["carry_type"])
	u.carry_amount = int(d["carry_amount"])
	u.state = int(d["state"]) as State
	u.move_per_turn = float(d["move_per_turn"])
	u.radius = float(d.get("radius", 0.2))
	u.reach = float(d.get("reach", 0.6))
	u.carry_capacity = int(d["carry_capacity"])
	for t in d["gather_rate"]:
		u.gather_rate[t] = int(d["gather_rate"][t])
	return u
