class_name TroopTurns
extends RefCounted
## Partida con las tropas por orden (`docs/diseño/turnos_por_orden.md`): primero mueven y atacan las de un equipo y luego las del
## siguiente; la base (aldeanos, edificios, comercio) se resuelve a la vez para todos al cerrar la ronda (`TurnResolver.resolve`).
## Una tropa hace su orden en cuanto se le da: anda y pega una vez, y quien recibe el golpe responde a la vez
## si lo tiene a tiro, los dos con las figuras de antes del choque: pueden caer los dos.

## Las partidas en línea llevan esta opción mientras los turnos por bandos no lleguen a ellas: todo a la vez. No se puede elegir.
const TOGETHER := {"turns": "together"}


static func on(state: GameState) -> bool:
	return state.options.get("turns", "") != TOGETHER["turns"]


## ¿Va con las tropas? Todos menos los aldeanos y los comerciantes, que trabajan a la vez que los del rival.
static func is_troop(data: GameData, u: Unit) -> bool:
	return not data.can_work(u.kind) and not Trade.is_trader(data, u.kind)


## Empieza el turno de las tropas de `who`: vuelven a tener su movimiento y su golpe.
static func begin(state: GameState, data: GameData, who: String) -> void:
	for u: Unit in state.units.values():
		if u.owner == who:
			u.spent = 0
			u.acted = Unit.ACT_FREE
			u.steps_moved_this_turn = 0


## Los que se mueven al cerrar la ronda: aldeanos y comerciantes. Nunca vacío, que para `_move_phase` sería «todos».
static func civilians(state: GameState, data: GameData) -> Array[int]:
	var out: Array[int] = [-1]
	for u: Unit in state.units.values():
		if not is_troop(data, u):
			out.append(u.id)
	return out


## Hace ya las órdenes de `ids`. Los que atacan van de uno en uno, primero los que tiran de más lejos, y paran en cuanto cae el
## objetivo; los demás andan a la vez. Los aldeanos andan hacia su trabajo; lo que hagan allí se cuenta al cerrar la ronda. Devuelve los
## sucesos, en el orden en que pasan.
static func act(state: GameState, data: GameData, ids: Array[int]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	TurnResolver._remove_dead(state)
	var fighters: Array[Unit] = []
	var walkers: Array[int] = []
	var workers: Array[int] = []
	for id in ids:
		var u: Unit = state.units.get(id)
		if u == null or u.acted == Unit.ACT_STRUCK or u.is_idle():
			continue
		if not is_troop(data, u) and u.order.type != Order.TYPE_MOVE:
			workers.append(id)
			continue
		if u.order.type == Order.TYPE_ATTACK:
			fighters.append(u)
		else:
			walkers.append(id)
	_strike_all(state, data, fighters, out)
	_walk(state, data, walkers, out)
	out.append_array(TurnResolver.walk_to_work(state, data, workers))
	_settle(state, data, out)
	return out


## Acaba el turno de las tropas de `who`: lo que quedaba por hacer (órdenes de varios turnos, tropas sueltas que ven a un enemigo) y
## los disparos de sus torres y centros urbanos.
static func finish(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	TurnResolver._remove_dead(state)
	var fighters: Array[Unit] = []
	var walkers: Array[int] = []
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		if u.owner != who or u.acted == Unit.ACT_STRUCK or not is_troop(data, u):
			continue
		var soldier: bool = u.attack > 0 and data.is_military(u.kind)
		if u.is_idle() and u.spent > 0:
			u.acted = Unit.ACT_HALTED # se queda donde la han puesto: solo pega a quien tenga a tiro
		if (soldier and u.is_idle() and not TurnResolver._chase_of(state, data, u).is_empty()) or (not u.is_idle() and u.order.type == Order.TYPE_ATTACK):
			fighters.append(u)
		else:
			walkers.append(id)
	_strike_all(state, data, fighters, out)
	_walk(state, data, walkers, out)
	# A quien ha acabado al lado de un enemigo sin pegar no se le escapa el golpe.
	for id in ids:
		var u: Unit = state.units.get(id)
		if u == null or u.dead or u.owner != who or u.acted == Unit.ACT_STRUCK or u.attack <= 0 or not data.is_military(u.kind):
			continue
		TurnResolver._hold_aim(state, data, TurnResolver._chase(u, null, null))
		if u.attack_unit_id >= 0:
			_blows(state, data, [u] as Array[Unit], out, true)
	var shots: Array[Dictionary] = Defensas.apply_shots(Defensas.plan_shots(state, data, who))
	out.append_array(shots)
	for ev in shots:
		var t: Unit = state.units[ev["victim_id"]]
		if t.hp <= 0 and not t.dead:
			out.append_array(TurnResolver._bury(state, t))
			out[-1]["counted"] = true
	_settle(state, data, out)
	return out


static func _strike_all(state: GameState, data: GameData, men: Array[Unit], out: Array[Dictionary]) -> void:
	men.sort_custom(func(a: Unit, b: Unit) -> bool:
		var ra: int = data.unit_range(a)
		var rb: int = data.unit_range(b)
		return ra > rb if ra != rb else a.id < b.id)
	var ordered: Dictionary = {} # con orden de atacar: si su objetivo cae antes, no hacen nada más
	for u in men:
		ordered[u.id] = not u.is_idle()
	for u in men:
		if u.dead or u.is_idle() == ordered[u.id]:
			continue
		out.append_array(TurnResolver._move_phase(state, data, TurnResolver._counts(state.units), [u.id] as Array[int]))
		_blows(state, data, [u] as Array[Unit], out)


static func _walk(state: GameState, data: GameData, ids: Array[int], out: Array[Dictionary]) -> void:
	if ids.is_empty():
		return
	out.append_array(TurnResolver._move_phase(state, data, TurnResolver._counts(state.units), ids))
	var men: Array[Unit] = []
	for id in ids:
		men.append(state.units[id])
	_blows(state, data, men, out)


## Da los golpes que `men` acaban de apuntar, con su respuesta, y apunta lo que han gastado. `halted`: pegan ya parados, tras andar.
static func _blows(state: GameState, data: GameData, men: Array[Unit], out: Array[Dictionary], halted: bool = false) -> void:
	var struck: Array[Unit] = []
	for u in men:
		if u.attack_unit_id >= 0 or u.attack_building_id >= 0:
			struck.append(u)
	if not struck.is_empty():
		var order: int = out.size()
		for ev in TurnResolver._combat(state, data, true):
			if String(ev["type"]) == "attacked":
				ev["order"] = order
				if halted and not ev.has("counter"):
					ev["step"] = -1
			out.append(ev)
	for u in men:
		u.spent = u.steps_moved_this_turn
		if struck.has(u):
			u.acted = Unit.ACT_STRUCK
			if not u.is_idle() and u.order.type == Order.TYPE_ATTACK and u.order.target_unit_id >= 0:
				u.order.status = Order.STATUS_COMPLETED # el turno siguiente se decide otra vez a quién atacar
				u.path.clear()
				u.state = Unit.State.IDLE
		elif TurnResolver._zoc_stopped.has(u.id):
			u.acted = Unit.ACT_HALTED


static func _settle(state: GameState, data: GameData, events: Array[Dictionary]) -> void:
	if events.is_empty():
		return
	for ev in events:
		if ev["type"] == "moved":
			Treasures.claim(state, (state.units[ev["unit_id"]] as Unit).owner, ev["path"])
	TurnResolver._count_stats(state, events)
	state.update_visions(data)
