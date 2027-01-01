class_name RtsHealing
extends RefCounted
## Los curanderos en tiempo real (`docs/diseño/tiempo_real.md`): curan solos al herido más cercano que no esté peleando, cada `cure_ticks`
## pulsos la parte que toca de lo que curan en un turno. `RtsBody.foe` es aquí a quién atienden.

const NONE := Pathfinder.NO_CELL


## Sin órdenes: atiende a los heridos de alrededor y vuelve a su sitio. Con «Defenderse» solo a los que tiene al lado.
static func idle(rts: Rts, u: Unit, b: RtsBody) -> void:
	if u.guard:
		b.home = NONE
		if rts.settle(u, b):
			var near: Unit = _patient(rts, u, b, 1)
			if near != null:
				_cure(rts, u, b, near)
		return
	if not tend(rts, u, b):
		rts.combat.go_home(u, b)


## Atiende al herido que ha elegido o elige otro, a `tend_radius` casillas o menos de donde estaba. false si no hay ninguno.
static func tend(rts: Rts, u: Unit, b: RtsBody) -> bool:
	var t: Unit = rts.state.units.get(b.foe) if b.foe >= 0 else null
	if t != null and not _can_tend(rts, u, b, t, rts.rule("tend_radius")):
		t = null
	if t == null:
		if b.foe >= 0:
			b.foe = -1
			b.key = NONE
			u.path.clear()
		if rts.tick < b.think or (rts.tick + u.id) % rts.rule("spot_ticks") != 0:
			return false
		t = _patient(rts, u, b, rts.rule("tend_radius"))
		if t == null:
			return false
		b.foe = t.id
	if b.home == NONE and u.is_idle():
		b.home = u.pos
	if not _attend(rts, u, b, t):
		b.foe = -1
		b.think = rts.tick + Rts.SLOW * 2
	return true


## La orden de curar a una tropa: la sigue hasta que está sana y, mientras pelea, espera a su lado.
static func order(rts: Rts, u: Unit, b: RtsBody) -> void:
	var t: Unit = rts.state.units.get(u.order.target_unit_id)
	if Healing.refusal(rts.state, rts.data, u, t) != "":
		rts.done(u, b)
	elif not _attend(rts, u, b, t):
		b.think = rts.tick + Rts.SLOW * 3


## Va a su lado y lo cura si no está peleando. false si no hay manera de llegar.
static func _attend(rts: Rts, u: Unit, b: RtsBody, t: Unit) -> bool:
	if TurnResolver._cheb(u.pos, t.pos) == 1 and rts.take(u, b, u.pos):
		u.path.clear()
		u.state = Unit.State.IDLE
		b.key = NONE
		_cure(rts, u, b, t)
		return true
	u.state = Unit.State.MOVING_TO_TARGET
	if b.key != t.pos and not u.path.is_empty() and rts.tick < b.think and b.claim == u.path.back():
		return rts.walk(u, b) or true # se ha movido: piensa otra ruta dentro de un momento
	if rts.on_way(u, b, t.pos, true) or rts.tick < b.think or rts.paths_left <= 0:
		return true
	var goals: Array[Vector2i] = TurnResolver._free_neighbors(rts.state.map, t.pos).filter(func(c: Vector2i) -> bool: return rts.is_free(u, b, c))
	if goals.is_empty():
		b.think = rts.tick + Rts.SLOW # todo cogido a su alrededor: espera a que haya sitio
		return rts.settle(u, b) or true
	var how: int = rts.go(u, b, goals, t.pos, true)
	if how == Rts.GOING:
		b.think = rts.tick + rts.rule("spot_ticks")
	return how != Rts.BLOCKED


static func _cure(rts: Rts, u: Unit, b: RtsBody, t: Unit) -> void:
	if rts.tick < b.work or rts.in_fight(t):
		return
	b.work = rts.tick + rts.rule("cure_ticks")
	b.hit = rts.tick
	b.aim = t.pos
	var life: int = maxi(t.max_hp * int(rts.data.units[u.kind]["cure"]["pct"]) * rts.rule("cure_ticks") / (100 * rts.turn_ticks()), 1)
	rts.events.append(Healing.apply(u, t, mini(life, t.max_hp - t.hp)))


static func _can_tend(rts: Rts, u: Unit, b: RtsBody, t: Unit, r: int) -> bool:
	return Healing.refusal(rts.state, rts.data, u, t) == "" and not rts.in_fight(t) \
		and TurnResolver._cheb(t.pos, b.home if b.home != NONE else u.pos) <= r


## El herido más cercano a `u`; antes, los que no atiende ya otro curandero.
static func _patient(rts: Rts, u: Unit, b: RtsBody, r: int) -> Unit:
	var friends: Array[Unit] = rts.combat.near(u.owner, b.home if b.home != NONE else u.pos, r, true)
	var tended: Dictionary = {}
	for h in friends:
		if h != u and Healing.is_healer(rts.data, h.kind) and rts.bodies.has(h.id):
			tended[(rts.bodies[h.id] as RtsBody).foe] = true
	var best: Unit = null
	var best_score: int = 0
	for t in friends:
		if t.hp >= t.max_hp or not _can_tend(rts, u, b, t, r):
			continue
		var score: int = TurnResolver._cheb(u.pos, t.pos) + (r * 2 if tended.has(t.id) else 0)
		if best == null or score < best_score or (score == best_score and t.id < best.id):
			best = t
			best_score = score
	return best
