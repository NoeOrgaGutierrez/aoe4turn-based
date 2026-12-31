class_name RivalAITactica
extends RefCounted
## Combate del modo diablo (`tactics` de `data/ai.json`, docs/diseño/ia.md). Hace como un buen jugador: da los golpes de uno en uno, mira lo que ha
## pasado y elige el siguiente; tira desde donde no le contestan, remata, y a quien no le conviene pegar lo deja defendiéndose o lo aparta. Usa
## las mismas órdenes y el mismo pronóstico que la interfaz y solo cuenta a los enemigos que ve.

const NONE := Pathfinder.NO_CELL
## Lo que vale rematar, en % del valor de la víctima: deja de pegar, de contestar y de cortar el paso.
const KILL_PCT := 35

var _ai: RivalAI
var _state: GameState
var _data: GameData
var _foes: Array[Unit] = []
## Las que pueden pegarle, con torres aparte.
var _armed: Array[Unit] = []
var _towers: Array[Building] = []
var _stops: Dictionary = {}
var _bold: bool = false


## Maneras de jugar el turno que ensaya: la de las demás dificultades (`spread`), golpe a golpe con más o menos cuidado, esperar defendiéndose y
## apartarse.
enum Style { SPREAD, STRIKE, CAREFUL, ALL_IN, HOLD, LEAVE }

var _fear: int = 0
var _care: int = 100


## Pelea con `men` contra `foes` este turno: ensaya cada manera de jugarlo y hace la que mejor acaba.
static func fight(ai: RivalAI, men: Array[Unit], foes: Array[Unit]) -> void:
	var ready: Array[Unit] = men.filter(func(u: Unit) -> bool: return not u.dead and u.acted != Unit.ACT_STRUCK)
	if ready.is_empty() or foes.is_empty():
		return
	var mem: Dictionary = ai._mem()
	var before: Array = mem.get("standoff", [0, -1]) # turnos seguidos frente a frente sin que nadie pegue, y el último
	var waited: int = int(before[0]) if ai._state.turn - int(before[1]) <= 1 else 0
	var style: int = RivalAIEnsayo.best(ai, ready, foes, waited >= ai._p("tactics_patience"))
	play(ai, ready, foes, style)
	var hit: bool = ready.any(func(u: Unit) -> bool: return u.dead or u.acted == Unit.ACT_STRUCK) or style == Style.SPREAD
	if hit:
		waited = 0
	elif int(before[1]) != ai._state.turn:
		waited += 1
	mem["standoff"] = [waited, ai._state.turn]


## De camino, el que va delante anda primero: si descubre a alguien, los demás aún pueden elegir qué hacer este turno.
static func look_ahead(ai: RivalAI, men: Array[Unit], at: Vector2i) -> void:
	var lead: Unit = null
	for u in men:
		if u.acted == Unit.ACT_FREE and not u.is_idle() and (lead == null or RivalAI._cheb(u.pos, at) < RivalAI._cheb(lead.pos, at)):
			lead = u
	if lead == null or men.size() < 2:
		return
	ai._s.act_ai([lead.id] as Array[int], ai.who)
	var foes: Array[Unit] = RivalAIGuerra.visible_foes(ai).filter(func(f: Unit) -> bool:
		return f.attack > 0 and ai._data.is_military(f.kind) and RivalAI._cheb(f.pos, lead.pos) <= RivalAIGuerra.LOCAL)
	if not foes.is_empty():
		fight(ai, men, foes)


## Todos a defender: con el enemigo en casa y sin tropas bastantes, los grupos de aldeanos que lo tienen al lado le pegan a la vez, siempre que entre
## todos se note (`militia_pct` de la vida de quien atacan). Quien contesta solo contesta a uno. Cuando ya no hace falta, vuelven al trabajo.
static func militia(ai: RivalAI, threats: Array[Unit]) -> void:
	if ai._p("militia_pct") <= 0:
		return
	var free: Array[Unit] = []
	for u in ai._villagers():
		if not u.is_idle() and u.order.type == Order.TYPE_ATTACK:
			ai._s.cancel_orders([u.id] as Array[int], ai.who)
		if u.hp * 2 >= u.max_hp:
			free.append(u)
	var foes: Array[Unit] = threats.filter(func(f: Unit) -> bool: return not f.dead and f.attack > 0 and ai._data.is_military(f.kind) and not f.flying)
	if foes.is_empty() or RivalAIGuerra.ratio(ai, ai._soldiers(), foes) >= ai._p("finish_pct"):
		return
	foes.sort_custom(func(a: Unit, b: Unit) -> bool: return a.hp < b.hp if a.hp != b.hp else a.id < b.id)
	var life: int = 0
	var blows: int = 0
	for f in foes:
		life += f.hp
	for u in free:
		if foes.any(func(f: Unit) -> bool: return RivalAI._cheb(u.pos, f.pos) <= u.move_per_turn + 1):
			blows += UnitTraits.damage(ai._state, ai._data, u, foes[0])
	if blows * 100 < life * ai._p("militia_pct"):
		return
	for f in foes:
		var near: Array[Unit] = free.filter(func(u: Unit) -> bool: return ai._data.can_target(u, f) and RivalAI._cheb(u.pos, f.pos) <= u.move_per_turn + 1)
		near.sort_custom(func(a: Unit, b: Unit) -> bool:
			var da: int = RivalAI._cheb(a.pos, f.pos)
			var db: int = RivalAI._cheb(b.pos, f.pos)
			return da < db if da != db else a.id < b.id)
		var crew: Array[Unit] = []
		var sum: int = 0
		for u in near:
			if sum >= f.hp or crew.size() >= 8:
				break
			crew.append(u)
			sum += UnitTraits.damage(ai._state, ai._data, u, f)
		if crew.size() < 2:
			continue
		ai._s.order_attack(RivalAIGuerra._ids(crew), f.id, ai.who)
		for u in crew:
			free.erase(u)


## Juega el turno de `men` a la manera `style`.
static func play(ai: RivalAI, men: Array[Unit], foes: Array[Unit], style: int) -> void:
	if style == Style.SPREAD:
		RivalAIGuerra.spread(ai, men, foes)
		return
	var t := RivalAITactica.new()
	t._ai = ai
	t._state = ai._state
	t._data = ai._data
	t._towers = CombatForecast._known_towers(ai._state, ai._data, ai._vision, ai.who)
	t._fear = 50 if style == Style.CAREFUL else 0
	t._care = 60 if style == Style.ALL_IN else 100
	t._bold = style == Style.ALL_IN
	t._fight(men, foes, style)


func _fight(men: Array[Unit], foes: Array[Unit], style: int) -> void:
	_look()
	if style == Style.HOLD:
		for u in men:
			_hold(u)
		return
	var free: Array[Unit] = men.duplicate()
	var targets: Array[Unit] = foes.duplicate()
	for f in _foes:
		if not targets.has(f):
			targets.append(f)
	if style != Style.LEAVE:
		_strike(free, targets)
		free = free.filter(func(u: Unit) -> bool: return not u.dead and u.acted != Unit.ACT_STRUCK)
		_look()
	_place(free, targets.filter(func(f: Unit) -> bool: return not f.dead), style == Style.LEAVE)


## Lo que ve ahora del enemigo.
func _look() -> void:
	_foes = RivalAIGuerra.visible_foes(_ai)
	_armed = _foes.filter(func(f: Unit) -> bool: return f.attack > 0 and _data.is_military(f.kind))
	_stops.clear()
	for f in _armed:
		for y in range(-1, 2):
			for x in range(-1, 2):
				_stops[f.pos + Vector2i(x, y)] = true


## Da golpes mientras alguno compense, siempre el mejor. Devuelve cuántos.
func _strike(free: Array[Unit], targets: Array[Unit]) -> int:
	var cells: Dictionary = {} # tropa -> {casilla: pasos}
	var danger: Dictionary = {} # tropa -> {casilla: daño que puede recibir allí}
	var plans: Dictionary = {} # [tropa, objetivo] -> plan
	var count: int = 0
	for n in free.size() + 4:
		var taken: Dictionary = TurnResolver._counts(_state.units)
		var best: Dictionary = {}
		for u in free:
			if u.dead or u.acted == Unit.ACT_STRUCK:
				continue
			for t in targets:
				if t.dead or not _data.can_target(u, t) or RivalAI._cheb(u.pos, t.pos) > u.steps_left() + _data.unit_range(u):
					continue
				var key: Array = [u.id, t.id]
				if not plans.has(key):
					if not cells.has(u.id):
						cells[u.id] = CombatForecast._steps_from(_state.map, u.pos, u.steps_left() if u.acted == Unit.ACT_FREE else 0, _ai.who, u.flying, _stops)
						danger[u.id] = {}
					plans[key] = _plan(u, t, cells[u.id], danger[u.id], taken)
				var p: Dictionary = plans[key]
				if p.is_empty() or int(p["net"]) <= 0:
					continue
				if best.is_empty() or int(p["net"]) > int(best["net"]):
					best = p
		if best.is_empty():
			break
		var u: Unit = best["u"]
		var t: Unit = best["t"]
		if best["cell"] != u.pos:
			_ai._s.order_move([u.id] as Array[int], best["cell"], _ai.who)
			_ai._s.act_ai([u.id] as Array[int], _ai.who)
		if not u.dead and u.acted != Unit.ACT_STRUCK:
			_ai._s.order_attack([u.id] as Array[int], t.id, _ai.who)
			_ai._s.act_ai([u.id] as Array[int], _ai.who)
		count += 1
		if u.acted != Unit.ACT_STRUCK: # no ha llegado: que no lo intente otra vez
			free.erase(u)
		if t.dead or t.hp <= 0:
			_look()
			cells.clear()
			danger.clear()
			plans.clear()
			continue
		for key: Array in plans.keys():
			if key[1] == t.id or (not plans[key].is_empty() and plans[key]["cell"] == u.pos):
				plans.erase(key)
	return count


## Mejor manera de que `u` pegue a `t`: desde qué casilla y cuánto gana (`net`, en recursos). {} si no llega.
func _plan(u: Unit, t: Unit, cells: Dictionary, danger: Dictionary, taken: Dictionary) -> Dictionary:
	var reach: int = _data.unit_range(u)
	var hit: int = mini(UnitTraits.damage(_state, _data, u, t), t.hp)
	var gain: int = _lost(t, hit) * (100 + (KILL_PCT if hit >= t.hp else 0)) / 100
	var answers: bool = t.attack > 0 and _data.is_military(t.kind) and _data.can_target(t, u)
	var back: int = _lost(u, mini(UnitTraits.answer(_state, _data, t, u), u.hp)) if answers else 0
	if back > 0 and _data.is_military(t.kind):
		gain += _lost(t, hit) * _ai._p("tactics_focus_pct") / 100 # lo que ya no pegará después
	var their_reach: int = _data.unit_range(t)
	var best: Dictionary = {}
	for c: Vector2i in cells:
		var gap: int = RivalAI._cheb(c, t.pos)
		if gap > reach or gap == 0 or (c != u.pos and taken.has(c)):
			continue
		if c != u.pos and not TurnResolver._sees(_state, _data, _ai.who, t.pos):
			continue
		var loss: int = back if gap <= their_reach else 0
		if _fear > 0:
			loss += _exposed(u, c, danger, t if hit >= t.hp else null) * _fear / 100
		var net: int = gain * 100 - loss * _care
		if best.is_empty() or net > int(best["net"]) or (net == int(best["net"]) and int(cells[c]) < int(cells[best["cell"]])):
			best = {"u": u, "t": t, "cell": c, "net": net}
	return best


## Lo que le pueden quitar a `u` en `c` durante el turno del enemigo, en recursos; `fallen` ya no cuenta.
func _exposed(u: Unit, c: Vector2i, danger: Dictionary, fallen: Unit = null) -> int:
	if not danger.has(c):
		danger[c] = _danger(u, c)
	var sum: int = danger[c]
	if fallen != null and _reaches(fallen, c):
		sum -= UnitTraits.damage(_state, _data, fallen, u)
	return _lost(u, clampi(sum, 0, u.hp))


func _danger(u: Unit, c: Vector2i) -> int:
	var sum: int = 0
	for f in _armed:
		if not f.dead and _data.can_target(f, u) and _reaches(f, c):
			sum += UnitTraits.damage(_state, _data, f, u)
	for b in _towers:
		if Defensas.footprint_distance(c, b) <= int(_data.defense(b.kind)["range"]):
			sum += _data.defense_damage(b.kind, u.kind)
	return sum


func _reaches(f: Unit, c: Vector2i) -> bool:
	return RivalAI._cheb(f.pos, c) <= f.move_per_turn + _data.unit_range(f)


## Lo que se pierde de `u` con `damage`, en recursos: la mitad por la vida y la mitad por las figuras que caen.
func _lost(u: Unit, damage: int) -> int:
	var value: int = TroopTurns._value(_data, u)
	return value * damage / maxi(u.max_hp, 1) / 2 + value * (u.figures() - u.figures(maxi(u.hp - damage, 0))) / u.men() / 2


## Los que no pegan: si los de enfrente les pueden, se apartan; si no, esperan defendiéndose fuera de su alcance o avanzan hasta su borde.
func _place(free: Array[Unit], foes: Array[Unit], leave: bool) -> void:
	if foes.is_empty():
		return
	var taken: Dictionary = TurnResolver._counts(_state.units)
	for u in free:
		if u.acted != Unit.ACT_FREE:
			continue
		var cells: Dictionary = CombatForecast._steps_from(_state.map, u.pos, u.steps_left(), _ai.who, u.flying, _stops)
		var danger: Dictionary = {}
		var goal: Vector2i = foes[0].pos
		for f in foes:
			if RivalAI._cheb(f.pos, u.pos) < RivalAI._cheb(goal, u.pos):
				goal = f.pos
		var fragile: bool = _data.unit_range(u) > 1 or u.hp * 100 < u.max_hp * _ai._p("tactics_hurt_pct")
		if not leave and not fragile and not _bold and _exposed(u, u.pos, danger) > 0:
			_hold(u) # ya la alcanzan: quieta pega más y recibe menos que huyendo
			continue
		var best: Vector2i = u.pos
		var best_key: Array = []
		for c: Vector2i in cells:
			if c != u.pos and taken.has(c):
				continue
			var risk: int = 0 if _bold else _exposed(u, c, danger)
			var key: Array = [-risk, -RivalAI._cheb(c, goal) if not leave else 0, -int(cells[c])]
			if best_key.is_empty() or key > best_key:
				best = c
				best_key = key
		if best == u.pos:
			_hold(u)
			continue
		taken.erase(u.pos)
		taken[best] = 1
		_ai._s.order_move([u.id] as Array[int], best, _ai.who)


## Se queda defendiéndose, sin salir detrás de nadie.
func _hold(u: Unit) -> void:
	_ai._s.cancel_orders([u.id] as Array[int], _ai.who)
	u.guard = true
