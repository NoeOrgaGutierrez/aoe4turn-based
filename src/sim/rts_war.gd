class_name RtsWar
extends RefCounted
## Tropas de la IA en tiempo real: las mismas decisiones que `RivalAIGuerra` (comparar fuerzas, oleadas, retirarse, volver a defender,
## incursiones, ayudar a aliados, tesoros), con órdenes que valen para el tiempo real: avanzar peleando (`RtsSession.order_advance`) en vez
## de marchar turno a turno. En difícil y diablo, además, dirige los golpes durante la pelea (`micro`).

const NONE := Pathfinder.NO_CELL
const LOCAL := RivalAIGuerra.LOCAL
## A estas casillas del objetivo deja de avanzar y se pone a tirarlo.
const CLOSE := 9

var _ai: RtsAI


func _init(ai: RtsAI) -> void:
	_ai = ai


func run() -> void:
	RivalAIGuerra._remember(_ai)
	var soldiers: Array[Unit] = _ai._soldiers()
	var mem: Dictionary = _ai._mem()
	if soldiers.is_empty():
		if mem.get("wave_active", false):
			_end_wave(soldiers)
		mem.erase("raid_ids")
		return
	var escort: Array[Unit] = RivalAICivs.escort_relic(_ai, soldiers)
	soldiers = soldiers.filter(func(u: Unit) -> bool: return not escort.has(u))
	var threats: Array[Unit] = RivalAIGuerra._threats(_ai)
	var posted: Array[Unit] = RivalAISagrados.run(_ai, soldiers, threats, func(men: Array[Unit], _foes: Array[Unit], site: Vector2i) -> void:
		_advance_to(men, site))
	soldiers = soldiers.filter(func(u: Unit) -> bool: return not posted.has(u))
	var home: Array[Unit] = _raid(_wave(soldiers, threats), threats)
	if RivalAIGuerra._reacts(_ai, threats):
		_defend(home, threats)


## Manda avanzar peleando hacia `at` a los que no vayan ya hacia allí.
func _advance_to(men: Array[Unit], at: Vector2i) -> void:
	var late: Array[Unit] = men.filter(func(u: Unit) -> bool:
		return u.is_idle() and RivalAI._cheb(u.pos, at) > 3 and not _fighting(u) \
			or (not u.is_idle() and (u.order.type != Order.TYPE_MOVE or not u.order.auto or RivalAI._cheb(u.order.target_pos, at) > 5)))
	if not late.is_empty():
		(_ai._s as RtsSession).order_advance(RivalAIGuerra._ids(late), at, _ai.who)


## ¿Está peleando con alguien por su cuenta?
func _fighting(u: Unit) -> bool:
	var b: RtsBody = _ai._state.rts.bodies.get(u.id)
	return b != null and b.foe >= 0


## Se retiran sin pelear hacia `at` los que no vayan ya.
func _fall_back(men: Array[Unit], at: Vector2i) -> void:
	var late: Array[Unit] = men.filter(func(u: Unit) -> bool:
		return RivalAI._cheb(u.pos, at) > 5 and (u.is_idle() or u.order.type != Order.TYPE_MOVE or u.order.auto or RivalAI._cheb(u.order.target_pos, at) > 5))
	if not late.is_empty():
		_ai._s.order_move(RivalAIGuerra._ids(late), at, _ai.who)


# --- Oleadas ---

## Lanza, dirige o retira la oleada. Devuelve los soldados que se quedan en casa.
func _wave(soldiers: Array[Unit], threats: Array[Unit]) -> Array[Unit]:
	var mem: Dictionary = _ai._mem()
	if not mem.get("wave_active", false):
		var guards: Array[Unit] = RivalAIGuerra._guards(_ai, soldiers, threats)
		var ready: Array[Unit] = RivalAIGuerra._fit(_ai, soldiers).filter(func(u: Unit) -> bool: return not guards.has(u))
		if not RivalAIGuerra._can_launch(_ai, ready, threats):
			return soldiers
		mem["wave_active"] = true
		mem["wave_ids"] = RivalAIGuerra._ids(ready)
		mem["wave_start"] = Squads.men(ready)
		mem["wave_number"] = int(mem.get("wave_number", 0))
	var in_wave: Dictionary = _set_of(mem["wave_ids"])
	var in_raid: Dictionary = _set_of(mem.get("raid_ids", []))
	var members: Array[Unit] = soldiers.filter(func(u: Unit) -> bool: return in_wave.has(u.id))
	var home: Array[Unit] = soldiers.filter(func(u: Unit) -> bool: return not in_wave.has(u.id) and not in_raid.has(u.id))
	var raiders: Array[Unit] = soldiers.filter(func(u: Unit) -> bool: return in_raid.has(u.id) and not in_wave.has(u.id))
	for u in RivalAIGuerra._hurt(_ai, members):
		members.erase(u)
		home.append(u)
		mem["wave_start"] = int(mem["wave_start"]) - u.figures()
	var fit: Array[Unit] = RivalAIGuerra._fit(_ai, home)
	if Squads.men(fit) >= maxi(_ai._p("wave_size"), Squads.men(members) / 3) and threats.is_empty():
		members.append_array(fit)
		home = home.filter(func(u: Unit) -> bool: return not fit.has(u))
		mem["wave_start"] = Squads.men(members)
	mem["wave_ids"] = RivalAIGuerra._ids(members)
	if members.is_empty() or RivalAIGuerra._should_retreat(_ai, members):
		_end_wave(members)
		return home + raiders
	if RivalAIGuerra._should_recall(_ai, members, home, threats):
		return members + home + raiders
	_push(members)
	return home + raiders


static func _set_of(ids: Array) -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in ids:
		out[int(id)] = true
	return out


func _end_wave(members: Array[Unit]) -> void:
	if not members.is_empty():
		_fall_back(members, _ai._rally_pos())
	var mem: Dictionary = _ai._mem()
	mem["wave_active"] = false
	mem["wave_ids"] = []
	mem["wave_start"] = 0
	mem["wave_number"] = int(mem.get("wave_number", 0)) + 1
	mem["wave_end"] = _ai._state.turn


## La oleada avanza junta hacia su objetivo; ya encima, el asedio tira los edificios y los demás pelean con quien salga.
func _push(members: Array[Unit]) -> void:
	var front: Array[Unit] = RivalAIGuerra._front(_ai, members)
	var at: Vector2i = RivalAIGuerra._center(front)
	if RivalAIGuerra._odds(_ai, members) < _ai._p("retreat_pct"): # la vanguardia va al encuentro de los refuerzos
		var back: Array[Unit] = members.filter(func(u: Unit) -> bool: return not front.has(u))
		if not back.is_empty():
			_fall_back(front, RivalAIGuerra._center(back))
			_advance_to(back, at)
			return
	var target: Dictionary = RivalAIGuerra._objective(_ai, at)
	var foes: Array[Unit] = RivalAIGuerra.visible_foes(_ai).filter(func(t: Unit) -> bool:
		return RivalAI._cheb(t.pos, at) <= _ai._p("engage_radius") + 2 and _ai._data.is_military(t.kind))
	if foes.is_empty() and _wait_for_all(members, at, target):
		return
	if _ai._p("focus") > 0 and not target.get("center", false) and RivalAIGuerra._last_sighting(_ai, true) != NONE:
		target = {} # sin centro urbano a la vista, lo que le queda al enemigo son sus aldeanos
	if target.is_empty():
		_search(members)
		return
	var goal: Vector2i = target["origin"]
	var far: Array[Unit] = []
	var close: Array[Unit] = []
	for u in members:
		if Defensas.footprint_distance(u.pos, _ai._state.buildings[target["id"]]) > CLOSE if _ai._state.buildings.has(target["id"]) else true:
			far.append(u)
		elif _ai._data.building_bonus(u.kind) > 1.0 or foes.is_empty():
			close.append(u)
		else:
			far.append(u) # con enemigos encima, primero ellos
	_advance_to(far, goal)
	var idle: Array[Unit] = close.filter(func(u: Unit) -> bool:
		return u.is_idle() or u.order.type != Order.TYPE_ATTACK or u.order.target_building_id != int(target["id"]))
	if not idle.is_empty():
		_ai._s.order_attack_building(RivalAIGuerra._ids(idle), int(target["id"]), _ai.who)


## Mientras no estén juntos `together_pct` de cada 100, la vanguardia espera a los demás.
func _wait_for_all(members: Array[Unit], at: Vector2i, target: Dictionary) -> bool:
	if _ai._p("focus") <= 0 or (not target.is_empty() and RivalAI._cheb(at, target["origin"]) <= _ai._p("siege_distance")):
		return false
	var together: Array[Unit] = RivalAIGuerra._near(members, at, LOCAL)
	if together.size() * 100 >= members.size() * _ai._p("together_pct"):
		return false
	_advance_to(members, at)
	return true


## Sin nada conocido que atacar: igual que `RivalAIGuerra._search`.
func _search(members: Array[Unit]) -> void:
	var goal: Vector2i = RivalAIGuerra._last_sighting(_ai, true)
	if goal == NONE:
		goal = RivalAIGuerra._last_sighting(_ai)
	if goal == NONE:
		goal = RivalAIGuerra._zone_target(_ai)
		if _ai._vision != null and _ai._enemy_start() != NONE and _ai._vision.is_explored(_ai._enemy_start()) and _ai._p("focus") > 0:
			goal = RivalAIGuerra._unexplored_near(_ai, _ai._enemy_start())
	if goal == NONE or RivalAIGuerra._near(members, goal, 3).size() * 2 >= members.size():
		_end_wave(members)
		return
	_advance_to(members, goal)


# --- Defensa e incursiones ---

func _defend(home: Array[Unit], threats: Array[Unit]) -> void:
	if home.is_empty():
		return
	if not threats.is_empty():
		if RivalAIGuerra.ratio(_ai, home, threats) < _ai._p("hold_pct"): # espera junto a su centro urbano, salvo que ya estén encima
			var close: Array[Unit] = threats.filter(func(t: Unit) -> bool: return RivalAI._dist_to(_ai._tc, t.pos) <= 6)
			if close.is_empty():
				_fall_back(home, _ai._rally_pos() if _ai._tc == null else _ai._tc.origin + _ai._tc.size / 2)
				return
			threats = close
		_advance_to(home, threats[0].pos)
		return
	var free: Array[Unit] = home.filter(func(u: Unit) -> bool: return not _fighting(u) and (u.is_idle() or u.order.type != Order.TYPE_ATTACK))
	var fit: Array[Unit] = RivalAIGuerra._fit(_ai, free)
	if free.is_empty() or (not fit.is_empty() and (_help_ally(fit) or RivalAIGuerra._loot(_ai, fit))):
		return
	RivalAIGuerra._gather(_ai, free, _ai._rally_pos())


## Acude si ve enemigos junto a los edificios de un aliado y puede con ellos.
func _help_ally(men: Array[Unit]) -> bool:
	if _ai._p("help_allies") <= 0 or _ai._state.teams.is_empty():
		return false
	var foes: Array[Unit] = []
	for t in RivalAIGuerra.visible_foes(_ai):
		if t.attack > 0 and _ai._state.buildings.values().any(func(b: Building) -> bool:
				return b.owner != _ai.who and _ai._state.allied(b.owner, _ai.who) and not b.is_ruined() \
					and RivalAI._dist_to(b, t.pos) <= _ai._p("defend_radius")):
			foes.append(t)
	if foes.is_empty() or RivalAIGuerra.ratio(_ai, men, foes) < _ai._p("attack_pct") * 3 / 4:
		return false
	_advance_to(men, foes[0].pos)
	return true


## Con `raid_size` jinetes en casa y sin amenazas, salen a por aldeanos enemigos; vuelven si les superan.
func _raid(home: Array[Unit], threats: Array[Unit]) -> Array[Unit]:
	var size: int = _ai._p("raid_size")
	var mem: Dictionary = _ai._mem()
	if size <= 0:
		return home
	var had: Dictionary = _set_of(mem.get("raid_ids", []))
	var men: Array[Unit] = home.filter(func(u: Unit) -> bool: return had.has(u.id))
	var goal: Vector2i = RivalAIGuerra._last_sighting(_ai, true)
	if men.is_empty() and threats.is_empty() and goal != NONE and _ai._state.turn >= _ai._paced("first_attack_turn"):
		var riders: Array[Unit] = home.filter(func(u: Unit) -> bool: return _ai._data.unit_class(u.kind) == "cavalry" and u.kind != "khan")
		if Squads.men(riders) >= size:
			for u in riders:
				if Squads.men(men) < size * 2:
					men.append(u)
	if men.is_empty() or not threats.is_empty():
		mem.erase("raid_ids")
		return home
	var at: Vector2i = RivalAIGuerra._center(men)
	var foes: Array[Unit] = RivalAIGuerra.visible_foes(_ai).filter(func(t: Unit) -> bool: return RivalAI._cheb(t.pos, at) <= LOCAL)
	var rest: Array[Unit] = home.filter(func(u: Unit) -> bool: return not men.has(u))
	if goal == NONE or RivalAIGuerra.ratio(_ai, men, foes, RivalAIGuerra._towers_near(_ai, at, 8)) < 120:
		mem.erase("raid_ids")
		_fall_back(men, _ai._rally_pos())
		return rest
	mem["raid_ids"] = RivalAIGuerra._ids(men)
	var prey: Array[Unit] = foes.filter(func(t: Unit) -> bool: return _ai._data.can_work(t.kind))
	if prey.is_empty():
		_advance_to(men, goal)
	else:
		for u in men:
			var best: Unit = RivalAIGuerra.best_target(_ai, u, prey)
			if best != null and (u.is_idle() or u.order.type != Order.TYPE_ATTACK or u.order.target_unit_id != best.id):
				_ai._s.order_attack([u.id] as Array[int], best.id, _ai.who)
	return rest


# --- Dirigir la pelea ---

## Reparte los golpes de los que están peleando: a quien tienen a tiro, el que antes cae para lo que pega. Con `kite`, los que tiran de
## lejos y corren más que quien se les acerca se apartan entre disparo y disparo.
func micro() -> void:
	var rts: Rts = _ai._state.rts
	if rts.combat == null:
		return
	var aimed: Dictionary = {} # objetivo -> daño que ya lleva encima este repaso
	for u in _ai._soldiers():
		var b: RtsBody = rts.bodies.get(u.id)
		if b == null or b.foe < 0 or not (u.is_idle() or (u.order.type == Order.TYPE_MOVE and u.order.auto)):
			continue
		var reach: int = maxi(_ai._data.unit_range(u), 1)
		var best: Unit = null
		var best_worth: int = -1
		var closest: Unit = null
		for t in rts.combat.foes_near(u.owner, u.pos, reach):
			if not rts.combat.fights(t) or not _ai._data.can_target(u, t) or not rts.combat.sees(u.owner, t.pos):
				continue
			if closest == null or RivalAI._cheb(t.pos, u.pos) < RivalAI._cheb(closest.pos, u.pos):
				closest = t
			var hit: int = _ai._data.damage_vs(u.kind, u.attack, t.kind) * u.figures()
			var left: int = t.hp - int(aimed.get(t.id, 0))
			if left <= 0:
				continue # ya cae con los demás
			var worth: int = hit * (t.attack + 1) * 100 / maxi(left, 1)
			if worth > best_worth or (worth == best_worth and t.id < best.id):
				best = t
				best_worth = worth
		if best == null:
			continue
		if _ai.rule("kite") > 0 and reach > 2 and rts.tick < b.strike - 4 and RivalAI._cheb(closest.pos, u.pos) <= 2 \
				and _ai._data.unit_range(closest) <= 1 and closest.move_per_turn < u.move_per_turn and _step_back(rts, u, b, closest.pos):
			continue
		aimed[best.id] = int(aimed.get(best.id, 0)) + _ai._data.damage_vs(u.kind, u.attack, best.kind) * u.figures() * 3 * rts.rule("strike_pct") / 100
		b.foe = best.id


## Un par de casillas en dirección contraria a `from`, si hay sitio.
func _step_back(rts: Rts, u: Unit, b: RtsBody, from: Vector2i) -> bool:
	if rts.tick < b.until:
		return false
	var away: Vector2i = (u.pos - from).sign()
	var to: Vector2i = u.pos + away * 2
	if away == Vector2i.ZERO or not _ai._state.map.is_walkable_for(u.pos + away, u.owner) or not _ai._state.map.is_walkable_for(to, u.owner) \
			or not rts.is_free(u, b, to):
		return false
	u.path = [u.pos + away, to]
	u.path_version = _ai._state.map.version
	b.key = _ai._state.units[b.foe].pos if _ai._state.units.has(b.foe) else NONE
	b.think = rts.tick + 6
	return rts.take(u, b, to)
