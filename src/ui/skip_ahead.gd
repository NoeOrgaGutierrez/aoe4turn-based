class_name SkipAhead
extends RefCounted
## «Avanzar hasta que pase algo»: los turnos se acaban solos mientras no haya nada que decidir. Dice cuándo parar y por qué; los
## turnos los acaba quien la usa. Lee el estado, no lo cambia.

## Como mucho estos turnos seguidos, para no dejar los recursos parados sin que nadie los mire.
const MOST := 10
## Segundos que se ve el mapa quieto entre un turno y el siguiente.
const REST := 0.35

var active: bool = false
var turns: int = 0
## Ha empezado un turno del jugador y falta decidir si se sigue.
var due: bool = false
## Segundos que faltan para decidirlo.
var wait: float = 0.0
var _events: Array[Dictionary] = []
## Enemigos ya vistos desde que se empezó: los que entran y salen de la niebla no paran cada vez.
var _foes: Dictionary = {}
var _foe_buildings: Dictionary = {}
## Edificios propios que estaban produciendo.
var _busy: Dictionary = {}
var _can_age: bool = false
var _full: bool = false


func start(session: GameSession) -> void:
	active = true
	turns = 0
	due = false
	_events = []
	_foes = {}
	_foe_buildings = {}
	_note(session)


func stop() -> void:
	active = false
	due = false
	_events = []


func take(events: Array[Dictionary]) -> void:
	if active:
		_events.append_array(events)


func turn_began() -> void:
	if active:
		turns += 1
		due = true
		wait = REST


## Por qué hay que parar al empezar este turno: `{text, cell}` (`cell`, dónde ha sido, si es en un sitio; `asks`, si es que alguien pide órdenes); {} si se puede seguir.
func reason(session: GameSession, pending: PendingOrders) -> Dictionary:
	var out: Dictionary = _reason(session, pending)
	_note(session)
	_events = []
	return out


func _reason(session: GameSession, pending: PendingOrders) -> Dictionary:
	var state: GameState = session.state
	var data: GameData = session.data
	var me: String = session.me
	var rows: Array[Dictionary] = TurnNews.rows(_events, state, data, me).filter(
		func(r: Dictionary) -> bool: return r["help"] != TurnNews.SPAWNED) # las tropas nuevas ya piden órdenes; los aldeanos van a lo suyo
	var urgent: Array[Dictionary] = rows.filter(func(r: Dictionary) -> bool: return r["bad"])
	urgent.append_array(TurnNews.risk_rows(HandWork.in_danger(state, data, me)))
	if not urgent.is_empty():
		return _of_row(urgent[0])
	for id: int in UndoMove.seen_foes(state, me):
		if not _foes.has(id) and (state.units[id] as Unit).owner != Unit.OWNER_NEUTRAL:
			return _stop("Enemigo a la vista", (state.units[id] as Unit).pos)
	for id: int in _seen_buildings(session):
		if not _foe_buildings.has(id):
			return _stop("Has encontrado un edificio enemigo", (state.vision_of(me).seen_buildings[id] as Dictionary)["origin"])
	var lost: Array[Dictionary] = TurnNews.lost_rows(session.lost_orders, me)
	if not lost.is_empty():
		return _of_row(lost[0])
	for ev in _events:
		match String(ev["type"]):
			"dynasty_choice_required":
				if ev["owner"] == me:
					return _stop("Tienes que elegir gobierno")
			"age_advanced":
				return _stop("Has avanzado a %s" % data.age_name(int(ev["age"])) if ev["owner"] == me \
					else "%s ha avanzado a %s" % [state.name_of(String(ev["owner"]), data), data.age_name(int(ev["age"]))])
			"eliminated":
				return _stop("Un jugador ha quedado fuera")
			"relic":
				if ev["owner"] == me:
					return _stop("Has recogido una reliquia")
			"shipment":
				if ev["to"] == me:
					return _stop("Te han mandado recursos")
	if not rows.is_empty():
		return _of_row(rows[0])
	if state.sheltering.has(me):
		return _stop("Tus aldeanos siguen a salvo, sin trabajar")
	var asks: String = pending.text(state, data, me)
	if asks != "":
		return _stop(asks).merged({"asks": true})
	for id: int in _busy:
		var b: Building = state.buildings.get(id)
		if b != null and b.queue.is_empty() and b.owner == me:
			return _stop("%s ha acabado su cola" % state.building_name(b, data), b.origin)
	if not _can_age and _age_ready(session):
		return _stop("Ya puedes avanzar de era")
	if not _full and _at_cap(session):
		return _stop("Población al máximo")
	if turns >= MOST:
		return _stop("%d turnos sin novedades" % turns)
	return {}


## Apunta cómo está todo, para saber qué hay de nuevo la próxima vez.
func _note(session: GameSession) -> void:
	_foes.merge(UndoMove.seen_foes(session.state, session.me))
	for id: int in _seen_buildings(session):
		_foe_buildings[id] = true
	_busy = {}
	for b: Building in session.state.buildings.values():
		if b.owner == session.me and not b.queue.is_empty():
			_busy[b.id] = true
	_can_age = _age_ready(session)
	_full = _at_cap(session)


static func _age_ready(session: GameSession) -> bool:
	return bool(session.can_advance_age()["ok"])


static func _at_cap(session: GameSession) -> bool:
	var pop: Dictionary = session.population()
	return int(pop["current"]) >= int(pop["max"])


static func _seen_buildings(session: GameSession) -> Array[int]:
	var out: Array[int] = []
	var fog: Vision = session.state.vision_of(session.me)
	if fog != null:
		for id: int in fog.seen_buildings:
			var who: String = String(fog.seen_buildings[id]["owner"])
			if who != Unit.OWNER_NEUTRAL and not session.state.allied(who, session.me):
				out.append(id)
	return out


static func _stop(text: String, cell: Vector2i = Vector2i(-1, -1)) -> Dictionary:
	return {"text": text, "cell": cell}


static func _of_row(r: Dictionary) -> Dictionary:
	var cells: Array = r["cells"]
	var what: String = String(r["help"]).get_slice(":", 0)
	var name: String = TurnNews.plain(r["text"])
	# «Obra terminada: Cuartel», pero no «Unidades tuyas atacadas: Te atacan 2».
	return _stop("%s: %s" % [what, name] if r["help"] in ["Obra terminada", "Mejora terminada", "Tropas perdidas", "Edificio perdido"] else what,
		cells[0] if not cells.is_empty() else Vector2i(-1, -1))
