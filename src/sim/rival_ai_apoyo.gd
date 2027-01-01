class_name RivalAIApoyo
extends RefCounted
## Los curanderos de la IA del rival (`docs/diseño/ia.md`): los entrena en el templo según sus tropas, los manda a curar a quien no está
## peleando y, si no hay a quién, van detrás del ejército sin acercarse al enemigo. Es una parte de `RivalAI` (mismas reglas).

## Casillas a las que un curandero va a buscar a un herido, y las que se queda por detrás del ejército con enemigos cerca.
const REACH := 10
const BEHIND := 4


static func healers(ai: RivalAI) -> Array[Unit]:
	var out: Array[Unit] = []
	for u: Unit in ai._state.units.values():
		if u.owner == ai.who and not u.dead and Healing.is_healer(ai._data, u.kind):
			out.append(u)
	out.sort_custom(func(a: Unit, b: Unit) -> bool: return a.id < b.id)
	return out


## Uno por cada `healer_troops` tropas, hasta `max_healers`. Las tropas que faltan van antes.
static func train(ai: RivalAI) -> void:
	var temples: Array[Building] = ai._own_buildings("temple").filter(func(b: Building) -> bool: return b.complete and b.queue.is_empty())
	if temples.is_empty() or ai._under_siege():
		return
	var goal: int = mini(ai._p("max_healers"), ai._soldiers().size() / maxi(ai._p("healer_troops"), 1))
	if healers(ai).size() >= goal:
		return
	for kind in ai._data.producible_kinds("temple", ai._age(), ai._state.civ_of(ai.who), ai._state.techs_of(ai.who)):
		if ai._afford(ai._unit_cost(kind)) and ai._s.queue_unit(temples[0].id, kind, ai.who):
			return


## Por turnos, después de mover a las tropas: cada uno cura al herido al que antes llega y los demás siguen al ejército.
static func tend(ai: RivalAI) -> void:
	var mine: Array[Unit] = healers(ai).filter(func(h: Unit) -> bool: return h.acted != Unit.ACT_STRUCK)
	if mine.is_empty():
		return
	var foes: Array[Unit] = _armed(ai)
	var missing: Dictionary = {} # herido -> vida que le falta, sin lo que ya le van a curar
	var hurt: Array[Unit] = []
	for t: Unit in ai._state.units.values():
		if not t.dead and t.hp < t.max_hp and ai._state.allied(t.owner, ai.who) and not Healing.in_fight(ai._state, t) and not _in_danger(ai, t.pos, foes):
			hurt.append(t)
			missing[t.id] = t.max_hp - t.hp
	for h in mine:
		var best: Unit = null
		var best_key: Array = []
		for t in hurt:
			var d: int = RivalAI._cheb(h.pos, t.pos)
			if d > REACH or int(missing[t.id]) <= 0 or Healing.refusal(ai._state, ai._data, h, t) != "":
				continue
			# Primero a quien llega este turno; entre esos, a quien más soldados levanta para lo que valen.
			var life: int = mini(Healing.amount(ai._data, h, t), missing[t.id])
			var key: Array = [maxi(d - 1, 0) / maxi(h.move_per_turn, 1), -(t.figures(t.hp + life) - t.figures()) * (t.attack + 1), -life, d, t.id]
			if best == null or key < best_key:
				best = t
				best_key = key
		if best != null and ai._s.order_heal([h.id] as Array[int], best.id, ai.who)["ok"]:
			missing[best.id] = int(missing[best.id]) - Healing.amount(ai._data, h, best)
			continue
		var at: Vector2i = post(ai, h, foes)
		if RivalAI._cheb(h.pos, at) > 3 or (_in_danger(ai, h.pos, foes) and h.pos != at):
			ai._s.order_move([h.id] as Array[int], at, ai.who)
		elif not h.is_idle():
			ai._s.cancel_orders([h.id] as Array[int], ai.who)


## En tiempo real curan solos: solo hay que llevarlos con el ejército y apartarlos de quien se les acerca.
static func follow(ai: RivalAI) -> void:
	var mine: Array[Unit] = healers(ai)
	if mine.is_empty():
		return
	var foes: Array[Unit] = _armed(ai)
	for h in mine:
		var at: Vector2i = post(ai, h, foes)
		var flees: bool = _in_danger(ai, h.pos, foes)
		var b: RtsBody = ai._state.rts.bodies.get(h.id)
		var going: bool = not h.is_idle() and h.order.type == Order.TYPE_MOVE and RivalAI._cheb(h.order.target_pos, at) <= BEHIND
		if going or RivalAI._cheb(h.pos, at) <= (1 if flees else BEHIND + 2) or (not flees and b != null and b.foe >= 0):
			continue
		if flees:
			ai._s.order_move([h.id] as Array[int], at, ai.who)
		else:
			(ai._s as RtsSession).order_advance([h.id] as Array[int], at, ai.who)


## Dónde espera un curandero: con la oleada si ha salido y si no donde se reúnen; con enemigos cerca, unas casillas por detrás.
static func post(ai: RivalAI, h: Unit, foes: Array[Unit]) -> Vector2i:
	var out: Dictionary = {}
	if ai._mem().get("wave_active", false):
		for id: Variant in ai._mem().get("wave_ids", []):
			out[int(id)] = true
	var wave: Array[Unit] = ai._soldiers().filter(func(u: Unit) -> bool: return out.has(u.id))
	var at: Vector2i = RivalAIGuerra._center(wave) if not wave.is_empty() else ai._rally_pos()
	var near: Unit = null
	for t in foes:
		if RivalAI._cheb(t.pos, at) <= RivalAIGuerra.LOCAL and (near == null or RivalAI._cheb(t.pos, at) < RivalAI._cheb(near.pos, at)):
			near = t
	if near == null:
		return at
	var away: Vector2i = (at - near.pos).sign()
	if away == Vector2i.ZERO:
		away = (ai._tc.origin - at).sign()
	for n in range(BEHIND, 0, -1):
		var c: Vector2i = at + away * n
		if ai._state.map.in_bounds(c) and ai._state.map.is_walkable_for(c, ai.who):
			return c
	return at if h.pos.distance_squared_to(near.pos) < at.distance_squared_to(near.pos) else h.pos


static func _armed(ai: RivalAI) -> Array[Unit]:
	return RivalAIGuerra.visible_foes(ai).filter(func(t: Unit) -> bool: return t.attack > 0 and ai._data.is_military(t.kind))


## ¿Le pueden pegar en `at` el turno que viene?
static func _in_danger(ai: RivalAI, at: Vector2i, foes: Array[Unit]) -> bool:
	return foes.any(func(t: Unit) -> bool: return RivalAI._cheb(t.pos, at) <= t.move_per_turn + ai._data.unit_range(t))
