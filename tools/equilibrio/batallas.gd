extends SceneTree
## Batallas sin economía entre dos dificultades, para medir cómo pelean (docs/diseño/ia.md). Cada una se juega cuatro veces: cambiando quién lleva cada
## ejército y quién empieza. Uso: godot --headless --script tools/equilibrio/batallas.gd -- devil hard 20 [semilla] [ventaja en %] [clave=valor...]
## Dice cuánto conserva cada una de lo que valía su ejército, de media, y quién se queda con más.

const POOLS := [["spearman", "archer", "horseman"], ["swordsman", "crossbowman", "knight", "archer"], ["musketeer", "halberdier", "knight", "cannon"], ["spearman", "slinger", "clubman"]]
const TURNS := 25

var _s: GameSession = null
## «clave=valor»: parámetros de `ai.json` cambiados en la primera dificultad.
var _change: Array = []


func _init() -> void:
	var all: PackedStringArray = OS.get_cmdline_user_args()
	var a: Array = Array(all).filter(func(x: String) -> bool: return not x.contains("="))
	_change = Array(all).filter(func(x: String) -> bool: return x.contains("="))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a[3]) if a.size() > 3 else 1
	var plus: int = int(a[4]) if a.size() > 4 else 0
	var kept: Array[float] = [0.0, 0.0]
	var wins: Array[float] = [0.0, 0.0]
	var n: int = 0
	for i in int(a[2]):
		var pool: Array = POOLS[rng.randi() % POOLS.size()]
		var armies: Array = [[], []]
		var size: int = rng.randi_range(3, 9)
		for side: Array in armies:
			for k in size:
				side.append(pool[rng.randi() % pool.size()])
		var gap: int = rng.randi_range(9, 14)
		for mode in 4:
			var left: Array = _battle(a[0], a[1], armies[mode % 2], armies[1 - mode % 2], mode < 2, gap, plus)
			n += 1
			for s in 2:
				kept[s] += left[s]
			if absf(left[0] - left[1]) < 0.05:
				wins[0] += 0.5
				wins[1] += 0.5
			else:
				wins[0 if left[0] > left[1] else 1] += 1.0
	print("%s gana %.0f %% de %d batallas; conserva %.0f %%, %s conserva %.0f %%" % [a[0], wins[0] * 100 / n, n, kept[0] * 100 / n, a[1], kept[1] * 100 / n])
	quit()


## `first`: empieza la primera dificultad. Devuelve qué parte de su valor conserva cada una.
func _battle(one: String, two: String, men: Array, foes: Array, first: bool, gap: int, plus: int) -> Array:
	if _s == null:
		_s = GameSession.new()
		_s.new_game(7, "", "francia", "francia", "", 56)
		_s.state.resources.clear()
		_s.state.buildings.clear()
		_s.state.map = GameMap.create(72, 72)
		_s.state.rebuild_occupancy()
		_s._ai_playing = true
		for c: String in _change:
			_s.data.ai["difficulties"][one][c.get_slice("=", 0)] = int(c.get_slice("=", 1))
	var s: GameSession = _s
	s.state.units.clear()
	for v: Vision in s.state.visions.values():
		v.seen_buildings.clear()
	for who in ["player", "rival"]:
		s.state.memory_of(who).clear()
	var level: Dictionary = {"player": one, "rival": two}
	s.state.ai = level
	_line(s, men, "player", Vector2i(36 - gap / 2, 36), -1)
	_line(s, foes, "rival", Vector2i(36 + gap - gap / 2, 36), 1)
	for u: Unit in s.state.units.values():
		if u.owner == "rival" and plus > 0:
			u.max_hp = u.max_hp * (100 + plus) / 100
			u.hp = u.max_hp
	var start: Array = [_worth(s, "player"), _worth(s, "rival")]
	for turn in TURNS:
		s.state.turn = 50 + turn
		for who: String in (["player", "rival"] if first else ["rival", "player"]):
			TroopTurns.begin(s.state, s.data, who)
			s.state.update_visions(s.data)
			_order(s, who)
			TroopTurns.finish(s.state, s.data, who)
			TurnResolver._remove_dead(s.state)
		if _worth(s, "player") == 0 or _worth(s, "rival") == 0:
			break
	return [_worth(s, "player") / float(start[0]), _worth(s, "rival") / float(start[1])]


func _line(s: GameSession, kinds: Array, owner: String, at: Vector2i, back: int) -> void:
	var i: int = 0
	for kind: String in kinds:
		var far: int = 1 if s.data.unit_range(Unit.create(0, kind, at, s.data)) > 1 else 0
		var u := Unit.create(s.state.new_id(), kind, at + Vector2i(back * far * 2, i - kinds.size() / 2), s.data)
		u.owner = owner
		s.state.units[u.id] = u
		i += 1


func _worth(s: GameSession, owner: String) -> int:
	var sum: int = 0
	for u: Unit in s.state.units.values():
		if u.owner == owner and not u.dead:
			sum += TroopTurns._value(s.data, u) * u.hp / u.max_hp
	return sum


## Lo que hace la oleada en campo abierto: va hacia el enemigo y, cuando lo tiene cerca, pelea.
func _order(s: GameSession, who: String) -> void:
	var ai := RivalAI.new()
	ai.who = who
	ai._s = s
	ai._state = s.state
	ai._data = s.data
	ai._vision = s.state.vision_of(who)
	var men: Array[Unit] = ai._soldiers()
	if men.is_empty():
		return
	var at: Vector2i = RivalAIGuerra._center(men)
	var near: Array[Unit] = RivalAIGuerra.visible_foes(ai).filter(func(f: Unit) -> bool: return RivalAI._cheb(f.pos, at) <= ai._p("engage_radius") + 2)
	if near.is_empty():
		RivalAIGuerra._march(ai, men, Vector2i(36, 36))
	else:
		RivalAIGuerra.engage(ai, men, near)
