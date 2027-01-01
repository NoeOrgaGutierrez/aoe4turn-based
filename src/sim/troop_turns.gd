class_name TroopTurns
extends RefCounted
## Partida con las tropas por orden (`docs/diseño/turnos_por_orden.md`): primero mueven y atacan las de un equipo y luego las del
## siguiente; la base (aldeanos, edificios, comercio) se resuelve a la vez para todos al cerrar la ronda (`TurnResolver.resolve`).
## Una tropa hace su orden en cuanto se le da: anda y pega una vez, y quien recibe el golpe responde a la vez
## si lo tiene a tiro, los dos con las figuras de antes del choque: pueden caer los dos.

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
			u.parried = false


## Los que se mueven al cerrar la ronda: aldeanos y comerciantes. Nunca vacío, que para `_move_phase` sería «todos».
static func civilians(state: GameState, data: GameData) -> Array[int]:
	var out: Array[int] = [-1]
	for u: Unit in state.units.values():
		if not is_troop(data, u):
			out.append(u.id)
	return out


## Hace ya las órdenes de `ids`. Los que atacan van de uno en uno, primero los que tiran de más lejos, y paran en cuanto cae el
## objetivo; los demás andan a la vez. Los aldeanos andan hacia su trabajo; lo que hagan allí se cuenta al cerrar la ronda. Devuelve los
## sucesos, en el orden en que pasan. `seer`: solo pone al día lo que ve ese bando (la máquina da muchas órdenes seguidas; `finish` lo hace para todos).
static func act(state: GameState, data: GameData, ids: Array[int], seer: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	TurnResolver._remove_dead(state)
	var fighters: Array[Unit] = []
	var walkers: Array[int] = []
	var workers: Array[int] = []
	var healers: Array[int] = []
	for id in ids:
		var u: Unit = state.units.get(id)
		if u == null or u.acted == Unit.ACT_STRUCK or u.is_idle():
			continue
		u.defending = false
		u.guard = false
		if not is_troop(data, u) and u.order.type != Order.TYPE_MOVE:
			workers.append(id)
			continue
		if u.order.type == Order.TYPE_ATTACK:
			fighters.append(u)
		elif u.order.type == Order.TYPE_HEAL:
			healers.append(id)
		else:
			walkers.append(id)
	_strike_all(state, data, fighters, out)
	_walk(state, data, walkers, out)
	Healing.act(state, data, healers, out)
	out.append_array(TurnResolver.walk_to_work(state, data, workers))
	_settle(state, data, out, seer)
	return out


## Acaba el turno de las tropas de `who`: lo que quedaba por hacer (órdenes de varios turnos) y los disparos de sus torres y centros
## urbanos. Quien no ha hecho nada se defiende hasta que lo haga. Las de la máquina, además, atacan a quien vean si les conviene: es su
## manera de dar esa orden.
static func finish(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	TurnResolver._remove_dead(state)
	var machine: bool = state.ai.has(who)
	var fighters: Array[Unit] = []
	var walkers: Array[int] = []
	var healers: Array[int] = []
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		if u.owner != who or u.acted == Unit.ACT_STRUCK or not is_troop(data, u) or (u.is_idle() and (not machine or u.guard)):
			continue
		if u.is_idle() and u.spent > 0:
			u.acted = Unit.ACT_HALTED # se queda donde la han puesto: solo pega a quien tenga a tiro
		if u.is_idle() and _soldier(data, u):
			var chase: Dictionary = TurnResolver._chase_of(state, data, u)
			if not chase.is_empty():
				if _worth(state, data, u, chase.get("tu")):
					fighters.append(u)
				continue
		if not u.is_idle() and u.order.type == Order.TYPE_ATTACK:
			fighters.append(u)
		elif not u.is_idle() and u.order.type == Order.TYPE_HEAL:
			healers.append(id)
		else:
			walkers.append(id)
	_strike_all(state, data, fighters, out)
	_walk(state, data, walkers, out)
	Healing.act(state, data, healers, out)
	if machine:
		for id in ids: # a quien ha acabado al lado de un enemigo sin pegar no se le escapa el golpe
			var u: Unit = state.units.get(id)
			if u == null or u.dead or u.owner != who or u.acted == Unit.ACT_STRUCK or u.guard or not _soldier(data, u):
				continue
			TurnResolver._hold_aim(state, data, TurnResolver._chase(u, null, null))
			if u.attack_unit_id >= 0 and _worth(state, data, u, state.units[u.attack_unit_id]):
				_blows(state, data, [u] as Array[Unit], out, true)
			u.attack_unit_id = -1
	for u: Unit in state.units.values():
		if u.owner == who:
			u.defending = u.is_idle() and u.spent == 0 and u.acted == Unit.ACT_FREE
			u.fought = false
	var shots: Array[Dictionary] = Defensas.apply_shots(state, data, Defensas.plan_shots(state, data, who))
	out.append_array(shots)
	Healing.note(state, shots)
	for ev in shots:
		var t: Unit = state.units[ev["victim_id"]]
		if t.hp <= 0 and not t.dead:
			out.append_array(TurnResolver._bury(state, t))
			out[-1]["counted"] = true
	_settle(state, data, out)
	return out


static func _soldier(data: GameData, u: Unit) -> bool:
	return u.attack > 0 and data.is_military(u.kind)


## ¿Le compensa a la tropa `u` de la máquina atacar a `t` en vez de defenderse? Compara la parte de cada una que cae en el choque, por lo
## que cuestan; se conforma con `brave_pct` de cada 100 (`data/ai.json`; 0 = ataca siempre).
static func _worth(state: GameState, data: GameData, u: Unit, t: Unit) -> bool:
	var brave: int = data.ai_param("brave_pct", String(state.ai.get(u.owner, "")))
	if t == null or brave <= 0:
		return true
	var blow: int = UnitTraits.damage(state, data, u, t)
	if blow >= t.hp or not _soldier(data, t) or not data.can_target(t, u) or data.unit_range(t) < mini(data.unit_range(u), TurnResolver._cheb(u.pos, t.pos)):
		return true
	return _value(data, t) * blow * u.max_hp * 100 >= _value(data, u) * mini(UnitTraits.answer(state, data, t, u), u.hp) * t.max_hp * brave


static func _value(data: GameData, u: Unit) -> int:
	return maxi(data.unit_cost(u.kind).values().reduce(func(a: int, b: int) -> int: return a + b, 0), 1)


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
		u.defending = false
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
			u.defending = false
			struck.append(u)
	if not struck.is_empty():
		var order: int = out.size()
		var blows: Array[Dictionary] = TurnResolver._combat(state, data)
		Healing.note(state, blows)
		for ev in blows:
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


static func _settle(state: GameState, data: GameData, events: Array[Dictionary], seer: String = "") -> void:
	if events.is_empty():
		return
	for ev in events:
		if ev["type"] == "moved":
			Treasures.claim(state, (state.units[ev["unit_id"]] as Unit).owner, ev["path"])
	TurnResolver._count_stats(state, events)
	if seer == "":
		state.update_visions(data)
	elif state.vision_of(seer) != null and events.any(func(ev: Dictionary) -> bool: return ev["type"] == "moved"):
		state.vision_of(seer).update(state, data)
