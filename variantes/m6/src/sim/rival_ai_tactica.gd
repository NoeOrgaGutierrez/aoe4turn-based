class_name RivalAITactica
extends RefCounted
## Combate del modo diablo (`tactics` de `data/ai.json`, docs/diseño/ia.md). Hace como un buen jugador: da los golpes de uno en uno, mira lo que ha
## pasado y elige el siguiente; tira desde donde no le contestan, remata, y a quien no le conviene pegar lo deja defendiéndose o lo aparta. Usa
## las mismas órdenes y el mismo pronóstico que la interfaz y solo cuenta a los enemigos que ve.

const NONE := Pathfinder.NO_CELL
## Lo que vale rematar, en % del valor de la víctima: deja de pegar, de contestar y de cortar el paso.
const KILL_PCT := 35
## Más de este `ratio`, va a por todas.
const CRUSH := 220

var _ai: RivalAI
var _state: GameState
var _data: GameData
var _foes: Array[Unit] = []
## Las que pueden pegarle, con torres aparte.
var _armed: Array[Unit] = []
var _towers: Array[Building] = []
var _stops: Dictionary = {}
var _bold: bool = false


## Pelea con `men` contra `foes` este turno: da los golpes que convienen y coloca a los demás.
static func fight(ai: RivalAI, men: Array[Unit], foes: Array[Unit]) -> void:
	var t := RivalAITactica.new()
	t._ai = ai
	t._state = ai._state
	t._data = ai._data
	t._towers = CombatForecast._known_towers(ai._state, ai._data, ai._vision, ai.who)
	t._fight(men, foes)


func _fight(men: Array[Unit], foes: Array[Unit]) -> void:
	var mem: Dictionary = _ai._mem()
	_look()
	var free: Array[Unit] = men.filter(func(u: Unit) -> bool: return not u.dead and u.acted != Unit.ACT_STRUCK)
	var targets: Array[Unit] = foes.duplicate()
	for f in _foes:
		if not targets.has(f):
			targets.append(f)
	var odds: int = RivalAIGuerra.ratio(_ai, men, _armed)
	var before: Array = mem.get("standoff", [0, -1]) # turnos seguidos frente a frente sin que nadie pegue, y el último
	var waited: int = int(before[0]) if _state.turn - int(before[1]) <= 1 else 0
	_bold = odds >= CRUSH or waited >= _ai._p("tactics_patience")
	var hits: int = _strike(free, targets)
	if hits > 0:
		waited = 0
	elif int(before[1]) != _state.turn:
		waited += 1
	mem["standoff"] = [waited, _state.turn]
	free = free.filter(func(u: Unit) -> bool: return not u.dead and u.acted != Unit.ACT_STRUCK)
	_look()
	_place(free, targets.filter(func(f: Unit) -> bool: return not f.dead), odds)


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
			_ai._s.act_ai([u.id] as Array[int])
		if not u.dead and u.acted != Unit.ACT_STRUCK:
			_ai._s.order_attack([u.id] as Array[int], t.id, _ai.who)
			_ai._s.act_ai([u.id] as Array[int])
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
		gain += _lost(t, hit) * _data.ai_param("tactics_focus_pct", _level()) / 100 # lo que ya no pegará después
	var their_reach: int = _data.unit_range(t)
	var best: Dictionary = {}
	for c: Vector2i in cells:
		var gap: int = RivalAI._cheb(c, t.pos)
		if gap > reach or gap == 0 or (c != u.pos and taken.has(c)):
			continue
		if c != u.pos and not TurnResolver._sees(_state, _data, _ai.who, t.pos):
			continue
		var loss: int = back if gap <= their_reach else 0
		if not _bold:
			loss += _exposed(u, c, danger, t if hit >= t.hp else null) * _data.ai_param("tactics_fear_pct", _level()) / 100
		var net: int = gain * 100 - loss * (60 if _bold else 100)
		if best.is_empty() or net > int(best["net"]) or (net == int(best["net"]) and int(cells[c]) < int(cells[best["cell"]])):
			best = {"u": u, "t": t, "cell": c, "net": net}
	return best


func _level() -> String:
	return String(_state.ai.get(_ai.who, "normal"))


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
func _place(free: Array[Unit], foes: Array[Unit], odds: int) -> void:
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
		var fragile: bool = _data.unit_range(u) > 1 or u.hp * 100 < u.max_hp * 50
		var best: Vector2i = u.pos
		var best_key: Array = []
		for c: Vector2i in cells:
			if c != u.pos and taken.has(c):
				continue
			var risk: int = 0 if _bold else _exposed(u, c, danger)
			if c == u.pos and not fragile:
				risk = risk / 2 # quieta, se defiende
			var key: Array = [-risk, -RivalAI._cheb(c, goal) if odds >= 70 else 0, -int(cells[c])]
			if best_key.is_empty() or key > best_key:
				best = c
				best_key = key
		if best == u.pos:
			_ai._s.cancel_orders([u.id] as Array[int], _ai.who)
			u.guard = true
			continue
		taken.erase(u.pos)
		taken[best] = 1
		_ai._s.order_move([u.id] as Array[int], best, _ai.who)
