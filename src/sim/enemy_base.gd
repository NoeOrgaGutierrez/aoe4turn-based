class_name EnemyBase
extends RefCounted
## Terreno de las bases enemigas que conoce un jugador, para que nadie se meta en ellas por su cuenta: ni los aldeanos al elegir dónde
## recoger ni la máquina al construir o comerciar. No es una regla del juego ni se ve: el jugador manda a los suyos donde quiera.
## Una casilla lo es si está a `enemy_base` casillas (`data/game_config.json`) de un edificio enemigo en pie y no tiene más cerca uno propio.

var _foes: Array[Array] = [] # [origen, tamaño, alcance, zona] de cada edificio enemigo, como se vio la última vez
var _own: Array[Building] = []
var _reach := Rect2i() # todo lo que puede ser base enemiga
var _answers: Dictionary = {} # casilla -> si lo es
## Las respuestas de las últimas, por si se vuelve a preguntar con los mismos edificios: [enemigos, propios, respuestas].
static var _kept: Array[Array] = []


static func of(state: GameState, data: GameData, who: String) -> EnemyBase:
	var out := EnemyBase.new()
	var vision: Vision = state.vision_of(who)
	for b: Building in state.buildings.values():
		if b.owner == who:
			if b.complete and not b.is_ruined():
				out._own.append(b)
		elif vision == null and b.complete and not b.is_ruined():
			out._add(state, data, who, b.owner, b.kind, b.origin, b.size)
	if vision != null:
		for id: int in vision.seen_buildings:
			var seen: Dictionary = vision.seen_buildings[id]
			if seen["complete"] and not seen.get("ruined", false):
				out._add(state, data, who, String(seen.get("owner", Unit.OWNER_PLAYER)), seen["kind"], seen["origin"], seen["size"])
	out._recall()
	return out


## Coge las respuestas de otra igual, si la hay.
func _recall() -> void:
	if _foes.is_empty():
		return
	var own: Array = _own.map(func(b: Building) -> Rect2i: return Rect2i(b.origin, b.size))
	for k in _kept:
		if k[0] == _foes and k[1] == own:
			_answers = k[2]
			return
	_kept.push_front([_foes, own, _answers])
	if _kept.size() > 8:
		_kept.pop_back()


func _add(state: GameState, data: GameData, who: String, owner: String, kind: String, origin: Vector2i, size: Vector2i) -> void:
	if owner == who or owner == Unit.OWNER_NEUTRAL or state.allied(owner, who) or data.is_barrier(kind):
		return
	var reach: int = data.enemy_base_radius(kind)
	var area: Rect2i = Rect2i(origin, size).grow(reach)
	_reach = area if _foes.is_empty() else _reach.merge(area)
	_foes.append([origin, size, reach, area])


func has(cell: Vector2i) -> bool:
	if _foes.is_empty() or not _reach.has_point(cell):
		return false
	if not _answers.has(cell):
		_answers[cell] = _is_base(cell)
	return _answers[cell]


func _is_base(cell: Vector2i) -> bool:
	var near: int = -1
	for f in _foes:
		if not (f[3] as Rect2i).has_point(cell):
			continue
		var d: int = CivIncome._distance(cell, f[0], f[1])
		if near < 0 or d < near:
			near = d
	if near < 0:
		return false
	for b in _own:
		if CivIncome._distance(cell, b.origin, b.size) < near:
			return false
	return true
