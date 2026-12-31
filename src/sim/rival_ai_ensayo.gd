class_name RivalAIEnsayo
extends RefCounted
## Ensayo de un combate para el modo diablo (docs/diseño/ia.md): copia las tropas que ve y los edificios que disparan, juega en la copia un par de rondas
## de cada manera (`RivalAITactica.Style`) con las reglas de verdad y dice cuál deja mejor el cambio. La partida no se toca y no sabe nada que no vea quien pregunta.

## Casillas alrededor de los suyos en las que cuenta a los demás.
const NEAR := 16
## Cómo cree que juegan los demás.
const FOE_LEVEL := "hard"


## Manera de jugar el turno de `men` que mejor acaba. `still`: los de enfrente no vienen, así que supone que esperan quietos.
static func best(ai: RivalAI, men: Array[Unit], foes: Array[Unit], still: bool) -> int:
	var base: GameState = _copy(ai, men, foes)
	var ids: Array[int] = RivalAIGuerra._ids(men)
	var out: int = RivalAITactica.Style.SPREAD
	var top: int = -1000000000
	var rounds: int = ai._p("tactics_rounds") if base.units.size() <= ai._p("tactics_big") else 1 # en las grandes, lo que tarda se nota
	for style: int in RivalAITactica.Style.values():
		var got: int = _rehearse(ai, _twin(base, ai._data), ids, style, still, rounds)
		if not still and style == RivalAITactica.Style.HOLD and got > 0: # quizá no vengan: no cuenta con todo lo que ganaría
			got = got * ai._p("tactics_wait_pct") / 100
		if got > top:
			top = got
			out = style
	return out


static func _rehearse(ai: RivalAI, state: GameState, ids: Array[int], style: int, still: bool, rounds: int) -> int:
	var data: GameData = ai._data
	var me: RivalAI = _player(state, data, ai.who)
	var others: Array[String] = []
	for u: Unit in state.units.values():
		if not state.allied(u.owner, ai.who) and not others.has(u.owner):
			others.append(u.owner)
	others.sort()
	var start: int = _balance(state, data, ai.who)
	for n in rounds:
		if n > 0:
			TroopTurns.begin(state, data, ai.who)
		var men: Array[Unit] = me._soldiers().filter(func(u: Unit) -> bool: return n > 0 or ids.has(u.id))
		var foes: Array[Unit] = RivalAIGuerra.visible_foes(me)
		if men.is_empty() or foes.is_empty():
			break
		RivalAITactica.play(me, men, foes, style if n == 0 or style == RivalAITactica.Style.LEAVE else RivalAITactica.Style.STRIKE)
		TroopTurns.finish(state, data, ai.who)
		for who in others:
			TroopTurns.begin(state, data, who)
			var it: RivalAI = _player(state, data, who)
			var theirs: Array[Unit] = it._soldiers()
			var prey: Array[Unit] = RivalAIGuerra.visible_foes(it)
			if theirs.is_empty() or prey.is_empty():
				continue
			if still:
				for u in theirs:
					u.order = null
					u.guard = true
			else:
				RivalAIGuerra.spread(it, theirs, prey)
			TroopTurns.finish(state, data, who)
	return _balance(state, data, ai.who) - start


## Lo que valen los suyos menos lo que valen los de enfrente.
static func _balance(state: GameState, data: GameData, who: String) -> int:
	var sum: int = 0
	for u: Unit in state.units.values():
		if u.dead or u.hp <= 0:
			continue
		var worth: int = TroopTurns._value(data, u) * (u.hp * 100 / maxi(u.max_hp, 1) + u.figures() * 100 / u.men()) / 2
		sum += worth if state.allied(u.owner, who) else -worth
	return sum


static func _player(state: GameState, data: GameData, who: String) -> RivalAI:
	var s := GameSession.new()
	s.data = data
	s.state = state
	s._ai_playing = true
	var ai := RivalAI.new()
	ai.who = who
	ai._s = s
	ai._state = state
	ai._data = data
	return ai


static func _copy(ai: RivalAI, men: Array[Unit], foes: Array[Unit]) -> GameState:
	var from: GameState = ai._state
	var c := GameState.new()
	c.turn = from.turn
	c.next_id = from.next_id
	_same_players(from, c)
	c.map = from.map if ai._vision == null else ai._vision.known_map(from.map, ai._data)
	var at: Vector2i = RivalAIGuerra._center(men)
	for u: Unit in from.units.values():
		if u.dead or not (men.has(u) or foes.has(u) or (RivalAI._cheb(u.pos, at) <= NEAR and (u.owner == ai.who or ai._vision == null or ai._vision.is_visible(u.pos)))):
			continue
		if u.attack > 0 or foes.has(u):
			c.units[u.id] = Unit.from_dict(u.to_dict())
	for b: Building in from.buildings.values():
		if not b.is_ruined() and b.complete and ai._data.is_defensive(b.kind) and Defensas.footprint_distance(at, b) <= NEAR \
				and (b.owner == ai.who or ai._vision == null or ai._vision.seen_buildings.has(b.id)):
			c.buildings[b.id] = b
	for u: Unit in c.units.values():
		if not from.allied(u.owner, ai.who):
			c.ai[u.owner] = FOE_LEVEL
			u.guard = false
	c.visions.clear()
	return c


static func _same_players(from: GameState, to: GameState) -> void:
	from.copy_players_to(to)
	to.ai = from.ai.duplicate()
	to.ai_memories = {}
	to.ages = from.ages
	to.civs = from.civs
	to.techs = from.techs
	to.dynasty_choices = from.dynasty_choices
	to.advantages = from.advantages
	to.hunt_points = from.hunt_points
	for who in from.players:
		to.stats[who] = GameState.new_stats()


static func _twin(from: GameState, data: GameData) -> GameState:
	var c := GameState.new()
	c.turn = from.turn
	c.next_id = from.next_id
	_same_players(from, c)
	c.map = from.map
	c.visions.clear()
	c._mods = from._mods
	for u: Unit in from.units.values():
		c.units[u.id] = Unit.from_dict(u.to_dict())
	for b: Building in from.buildings.values():
		c.buildings[b.id] = Building.from_dict(b.to_dict())
	return c
