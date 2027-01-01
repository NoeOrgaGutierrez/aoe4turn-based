class_name RtsAI
extends RivalAI
## La IA en tiempo real (`docs/diseño/tiempo_real.md`): la misma cabeza que por turnos para la economía, los edificios y las mejoras, una
## vez por «turno» de los datos, pero dando cada paso en un pulso distinto para que no se note. Las tropas las lleva `RtsWar`, que
## piensa varias veces por turno según la dificultad (`ai` en `data/rts.json`).

## Pulsos entre un paso y el siguiente del repaso de la base, y en cuál empieza el primer bando.
const STEP_TICKS := 2
const FIRST := 2
## Cada cuánto miran los aldeanos si tienen que huir, y cuándo se reparte otra vez a los parados.
const ALARM := 10

var war: RtsWar
var _steps: Array[Callable] = []
var _next: int = 0
var _places: WorkSplit.Places


static func create(session: GameSession, owner: String) -> RtsAI:
	var ai := RtsAI.new()
	ai.who = owner
	ai._s = session
	ai._state = session.state
	ai._data = session.data
	ai._vision = session.state.vision_of(owner)
	ai.war = RtsWar.new(ai)
	ai._plan()
	return ai


## El ensayo de cada golpe del modo por turnos aquí no vale.
func _p(key: String) -> int:
	if key == "tactics":
		return 0
	var own: Dictionary = _level().get("set", {}) # lo que en tiempo real le conviene distinto
	return int(own[key]) if own.has(key) else super._p(key)


func rule(key: String) -> int:
	return int(_level()[key])


func _level() -> Dictionary:
	var by_level: Dictionary = _data.rts["ai"]
	return by_level.get(String(_state.ai.get(who, "normal")), by_level["normal"])


## Lo que le toca en este pulso. `phase`: pulsos desde el último cierre de turno; `seat`: su plaza.
func tick(now: int, phase: int, seat: int) -> void:
	var rts: Rts = _state.rts
	_mine_at = Vector2i(-1, -1)
	if _next < _steps.size() and phase >= FIRST + seat % STEP_TICKS + _next * STEP_TICKS:
		if _next == 0 or (_tc != null and _state.buildings.has(_tc.id) and not _tc.is_ruined()):
			_steps[_next].call()
		_next += 1
	if (now + seat * 3) % ALARM == 0:
		_alarm(rts)
	if phase == _data.rts["turn_ticks"] / 2 + seat % 8 and _state.work_split.has(who) \
			and WorkSplit.villagers(_state, who).any(func(u: Unit) -> bool: return u.is_idle()):
		WorkSplit.assign(_state, _data, who)
	if (now + seat * 5) % rule("think_ticks") == 0:
		if _tc == null or _tc.is_ruined() or not _state.buildings.has(_tc.id):
			_tc = _find_tc()
		if _tc != null:
			war.run()
			RivalAIApoyo.follow(self)
	if rule("micro_ticks") > 0 and (now + seat) % rule("micro_ticks") == 0:
		war.micro()


## El mismo repaso que `RivalAI._run`, sin las tropas y con lo que por turnos hace `TurnResolver` al cerrar la ronda.
func _plan() -> void:
	_steps = [
		func() -> void:
			RivalAIApuros.surrender(self)
			_tc = _find_tc()
			if _tc == null:
				RivalAIExpansion.rebuild(self),
		func() -> void:
			if MilitarySchool.pending_viziers(_state, _data, who) > 0:
				_s.name_vizier(_best_option(MilitarySchool.vizier_options(_state, _data, who).map(func(v: Dictionary) -> String: return v["id"])), who)
			RivalAIGuerra.shelter(self)
			RivalAIApuros.run(self),
		_build_depots,
		_research_economy,
		_advance_age,
		func() -> void: RivalAIExpansion.save(self),
		func() -> void: RivalAICivs.build_and_train(self),
		func() -> void: RivalAITrabajo.run(self),
		_build_house,
		func() -> void:
			if _p("plan_ahead") > 0:
				_build_farms(),
		func() -> void:
			_save_for_army()
			_build_barracks(),
		_build_archery_range,
		_build_stable,
		func() -> void: RivalAIExpansion.run(self),
		_build_extras,
		func() -> void: RivalAIDefensas.run(self),
		func() -> void:
			if _p("plan_ahead") <= 0:
				_build_farms(),
		func() -> void:
			_research()
			if not _army_savings.is_empty():
				_farm_savings = {}
			_army_savings = {},
		func() -> void:
			_train_soldiers()
			RivalAIApoyo.train(self)
			_set_rally(),
		func() -> void: RivalAICivs.place_units(self),
		_explore,
		func() -> void:
			if _p("focus") > 0:
				_s.merge_squads(RivalAIGuerra._ids(_soldiers()), who),
		func() -> void: _places = WorkSplit.Places.new(_state, _data, who),
		_look_for.bind("wood"), # buscar los sitios es lo que más tarda: un recurso cada vez
		_look_for.bind("food"),
		_look_for.bind("gold"),
		_look_for.bind("stone"),
		func() -> void: WorkSplit.assign(_state, _data, who, {}, _places),
		func() -> void:
			if _state.work_split.has(who):
				WorkSplit.improve(_state, _data, who, _places),
		func() -> void:
			if _state.work_split.has(who):
				WorkSplit.staff(_state, _data, who),
	]


func _look_for(type: String) -> void:
	if _state.work_split.has(who):
		_places._find(type)


## Los aldeanos huyen de quien les pega o se les acerca; los demás siguen trabajando.
func _alarm(rts: Rts) -> void:
	var hits: Dictionary = {}
	for id: int in rts.hurt_by.keys():
		var u: Unit = _state.units.get(id)
		if u == null or u.owner == who:
			var foe: Unit = _state.units.get(int(rts.hurt_by[id]))
			if u != null and foe != null and not foe.dead:
				hits[id] = foe
			rts.hurt_by.erase(id)
	if not _state.work_split.has(who) or _state.sheltering.has(who):
		return
	if not hits.is_empty() or not Flee.foes(_state, _data, who).is_empty() or _villagers().any(Flee.running):
		Flee.assign(_state, _data, who, [] as Array[int], hits)
