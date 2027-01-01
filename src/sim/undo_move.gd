class_name UndoMove
extends RefCounted
## Deshacer el último movimiento de un jugador (`docs/diseño/turnos_por_orden.md`). Se toma (`take`) antes de dar la orden y se cierra
## (`close`) con lo que ha pasado al hacerla: solo se puede volver atrás si únicamente se ha andado y no se ha aprendido nada.

## Por qué no se puede deshacer (`refusal`).
const REASONS := {
	"nothing": "No hay ningún movimiento que deshacer",
	"fought": "No se puede deshacer: ha habido pelea",
	"discovered": "No se puede deshacer: has descubierto algo por el camino",
	"treasure": "No se puede deshacer: has cogido un tesoro",
	"changed": "Ya no se puede deshacer: esa tropa ha hecho otra cosa después",
	"occupied": "No se puede deshacer: su casilla ya está ocupada",
}

var who: String = ""
var ids: Array[int] = []
## Dónde estaba la primera unidad: con `ids`, dice de qué movimiento se trata (en red puede haber llegado otro antes).
var from: Vector2i = Vector2i.ZERO
## Lo que se anduvo, para quitarlo de la cuenta de la ronda.
var events: Array[Dictionary] = []
var _before: Dictionary = {} # id -> copia de la unidad antes de la orden
var _after: Dictionary = {} # id -> la unidad como la dejó la orden
var _reason: String = ""
# Lo que sabía el jugador antes; se suelta al cerrar.
var _explored: PackedByteArray = PackedByteArray()
var _resources: Dictionary = {}
var _buildings: Dictionary = {}
var _foes: Dictionary = {}
var _treasures: int = 0


static func take(state: GameState, for_who: String, unit_ids: Array[int]) -> UndoMove:
	var m := UndoMove.new()
	m.who = for_who
	for id in unit_ids:
		var u: Unit = state.units.get(id)
		if u != null and not u.dead and not m._before.has(id):
			m.ids.append(id)
			m._before[id] = u.copy()
	if m.ids.is_empty():
		return null
	m.from = (m._before[m.ids[0]] as Unit).pos
	var fog: Vision = state.vision_of(for_who)
	if fog != null:
		m._explored = fog.explored.duplicate()
		m._resources = fog.seen_resources.duplicate()
		m._buildings = _others(state, for_who, fog)
		m._foes = seen_foes(state, for_who)
	m._treasures = _claimed(state, for_who)
	return m


## La orden ya se ha hecho y ha pasado `done`.
func close(state: GameState, data: GameData, done: Array[Dictionary]) -> void:
	events = done
	for id in ids:
		_after[id] = (state.units[id] as Unit).to_dict() if state.units.has(id) else {}
	if done.any(func(ev: Dictionary) -> bool: return ev["type"] != "moved"):
		_reason = "fought"
	elif _learned(state, data):
		_reason = "discovered"
	elif _claimed(state, who) != _treasures:
		_reason = "treasure"
	_explored = PackedByteArray()
	_resources = {}
	_buildings = {}
	_foes = {}


## Por qué no se puede deshacer ahora (clave de `REASONS`), o "".
func refusal(state: GameState) -> String:
	if _reason != "":
		return _reason
	for id in ids:
		if not state.units.has(id) or (state.units[id] as Unit).to_dict() != _after[id]:
			return "changed"
	var back: Dictionary = {}
	for id in ids:
		var u: Unit = _before[id]
		if u.pos != (state.units[id] as Unit).pos:
			if not u.flying and not state.map.is_walkable(u.pos):
				return "occupied"
			back[u.pos] = true
	if not back.is_empty() and state.units.values().any(func(u: Unit) -> bool: return not u.dead and back.has(u.pos) and not _before.has(u.id)):
		return "occupied"
	return ""


## Deja a las unidades como estaban, con sus casillas por andar y la orden que tenían.
func apply(state: GameState, data: GameData) -> void:
	for id in ids:
		state.units[id] = _before[id]
	state.update_visions(data)


## ¿Sabe ahora el jugador algo que no sabía?
func _learned(state: GameState, data: GameData) -> bool:
	var fog: Vision = state.vision_of(who)
	if fog == null or events.is_empty():
		return false
	if fog.explored != _explored or fog.seen_resources != _resources or _others(state, who, fog) != _buildings:
		return true
	if seen_foes(state, who).keys().any(func(id: int) -> bool: return not _foes.has(id)):
		return true
	# También a quien solo se ha visto al pasar.
	for u: Unit in state.units.values():
		if u.dead or state.allied(u.owner, who) or _foes.has(u.id):
			continue
		for ev in events:
			var walker: Unit = state.units[ev["unit_id"]]
			var r: int = state.mods_of(who, data).vision_radius(walker.kind, data.vision_radius(walker.kind))
			if (ev["path"] as Array).any(func(c: Vector2i) -> bool: return (c - u.pos).length_squared() <= r * r):
				return true
	return false


## Unidades de otros equipos que ve `for_who`: id -> true.
static func seen_foes(state: GameState, for_who: String) -> Dictionary:
	var out: Dictionary = {}
	var fog: Vision = state.vision_of(for_who)
	for u: Unit in state.units.values():
		if not u.dead and not state.allied(u.owner, for_who) and (fog == null or fog.is_visible(u.pos)):
			out[u.id] = true
	return out


## Lo que se recuerda de los edificios de otros equipos.
static func _others(state: GameState, for_who: String, fog: Vision) -> Dictionary:
	var out: Dictionary = {}
	for id: int in fog.seen_buildings:
		if not state.allied(String(fog.seen_buildings[id]["owner"]), for_who):
			out[id] = fog.seen_buildings[id]
	return out


static func _claimed(state: GameState, for_who: String) -> int:
	return state.treasures.filter(func(t: Dictionary) -> bool: return Treasures.taken_by(t, for_who)).size()
