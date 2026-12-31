class_name RivalAI
extends RefCounted
## IA del rival (`docs/diseño/ia.md`). Es una función del estado: cada turno, antes de resolver, lee solo lo suyo (reservas,
## unidades, edificios y su niebla) y da órdenes por las mismas funciones de `GameSession` que usa la interfaz, así que costes,
## población, niebla y alcance los valida el juego. Lo poco que recuerda va en `GameState.memory_of` y se guarda con la partida. Sin
## azar. Desempates fijos: id menor, luego y menor, luego x menor. Aquí, edades, edificios y producción; el resto va por partes:
## `RivalAITrabajo` (aldeanos), `RivalAIExpansion` (centros urbanos, mercado, ruinas, aliados), `RivalAIGuerra` (tropas),
## `RivalAIDefensas` (torres y murallas) y `RivalAICivs` (lo propio de cada civilización).

## Bando que lleva esta IA.
var who: String = Unit.OWNER_RIVAL
## Parámetro de `data/ai.json` con la cola máxima de cada edificio militar.
const QUEUE_PARAM := {"barracks": "barracks_queue", "archery_range": "archery_queue", "stable": "stable_queue",
	"siege_workshop": "siege_queue", "factory": "factory_queue", "airfield": "airfield_queue"}
## Edificios donde entrena tropa, en orden de prioridad (el establo va primero: ver `_military_buildings`).
const MILITARY_KINDS: Array[String] = ["stable", "barracks", "archery_range", "siege_workshop", "factory", "airfield"]

var _s: GameSession
var _state: GameState
var _data: GameData
var _vision: Vision
## Pesos del reparto de aldeanos de este turno (`RivalAITrabajo.weights`).
var _weights: Dictionary = {}
## Recursos que conoce este turno (`_known_resources`): se consultan muchas veces.
var _known: Dictionary = {}
var _taken: Dictionary = {}
var _taken_count: int = -1
var _tc: Building = null
## Dónde busca este turno a un enemigo que aún no conoce (`_guess_enemy`).
var _guess: Vector2i = Pathfinder.NO_CELL
## Lo que la IA no gasta en tropas, mejoras ni edificios extra este turno porque ahorra para la edad siguiente.
var _reserved: Dictionary = {}
## Con `plan_ahead`, lo que guarda para ese depósito: sin madera para el siguiente campamento se quedaría sin nada.
var _depot_savings: Dictionary = {}
## Lo que guarda para fundar otro centro urbano (`RivalAIExpansion.save`).
var _center_savings: Dictionary = {}
## Lo que guarda para la próxima escuadra mientras casi no tiene tropas (`_save_for_army`).
var _army_savings: Dictionary = {}
## Lo que guarda para la granja siguiente cuando no queda comida silvestre a mano (`_build_farms`).
var _farm_savings: Dictionary = {}
## Grupos que cortan leña porque no hay granja para ellos (`RivalAITrabajo.run`).
var _waiting_farms: int = 0
## Lo que ha dicho `_alarm` este turno (-1: aún nada).
var _alarmed: int = -1
## Le falta un depósito de comida o madera y aún no puede pagarlo: las demás obras esperan (las casas, solo si queda sitio).
var _needs_depot: bool = false


static func play(session: GameSession, owner: String = Unit.OWNER_RIVAL) -> void:
	if session.state == null or session.data == null or session.is_resolving:
		return
	var ai := RivalAI.new()
	ai.who = owner
	ai._s = session
	ai._state = session.state
	ai._data = session.data
	ai._vision = session.state.vision_of(owner)
	ai._run()


## Parámetro de la IA con la dificultad de la partida.
func _p(key: String) -> int:
	return _data.ai_param(key, String(_state.ai.get(who, "normal")))


## Turno (o espera en turnos) `key` de `ai.json` con el ritmo de la partida.
func _paced(key: String) -> int:
	return _data.paced(_p(key))


## Turno en el que piensa pasar a la edad `age`: el de su plan, contado desde la era en la que empieza la partida.
func _age_turn(age: int) -> int:
	return _paced("age%d_turn" % age) - (_paced("age%d_turn" % _data.start_age) if _data.start_age > 1 else 0)


## Hasta qué edad avanza: el `max_age` de su dificultad, que se cuenta desde la era inicial, sin pasar de la era final.
func _last_age() -> int:
	return mini(_p("max_age") + _data.start_age - 1, _data.last_age())


## Reparto de aldeanos por recurso: el de `ai.json` y, con la dificultad, `stone_share` puntos más de piedra (los
## quita de la madera) para poder pagar torres y murallas. Del oro y la piedra que ya sobran (`hoard_limit`, o lo que
## pida la edad siguiente si es más) no recoge: esos puntos pasan a la comida y la madera, a partes iguales.
func _share() -> Dictionary:
	var out: Dictionary = _data.ai_share(_age()).duplicate()
	var stone: int = mini(_p("stone_share"), int(out["wood"]))
	if stone > 0 and not _own_buildings("barracks").is_empty(): # antes, la madera hace falta para arrancar
		out["stone"] = int(out["stone"]) + stone
		out["wood"] = int(out["wood"]) - stone
	var next: Dictionary = _data.age_cost(_age() + 1) if _age() < _last_age() else {}
	for type in ["gold", "stone"]:
		if _stock(type) >= maxi(_p("hoard_limit"), int(next.get(type, 0))):
			var spare: int = int(out[type])
			out[type] = 0
			out["wood"] = int(out["wood"]) + spare / 2
			out["food"] = int(out["food"]) + spare - spare / 2
	return out


func _run() -> void:
	RivalAIApuros.surrender(self)
	_tc = _find_tc()
	if _tc == null:
		RivalAIExpansion.rebuild(self)
		return
	if MilitarySchool.pending_viziers(_state, _data, who) > 0:
		_s.name_vizier(_best_option(MilitarySchool.vizier_options(_state, _data, who).map(func(v: Dictionary) -> String: return v["id"])), who)
	RivalAIGuerra.shelter(self)
	RivalAIApuros.run(self)
	_build_depots()
	_research_economy()
	_advance_age()
	RivalAIExpansion.save(self)
	RivalAICivs.build_and_train(self)
	RivalAITrabajo.run(self)
	_build_house()
	if _p("plan_ahead") > 0:
		_build_farms()
	_save_for_army()
	_build_barracks()
	_build_archery_range()
	_build_stable()
	RivalAIExpansion.run(self)
	_build_extras()
	RivalAIDefensas.run(self)
	if _p("plan_ahead") <= 0:
		_build_farms()
	_research()
	if not _army_savings.is_empty():
		_farm_savings = {}
	_army_savings = {}
	_train_soldiers()
	_set_rally()
	RivalAIGuerra.run(self)
	RivalAICivs.place_units(self)
	RivalAIGuerra.share_spare(self)
	_explore()


# --- Consulta del propio estado ---

func _find_tc() -> Building:
	var ids: Array = _state.buildings.keys()
	ids.sort()
	var home: Vector2i = _data.start_positions()[_state.players.find(who)]
	var best: Building = null # el más cercano a su zona de inicio
	for id in ids:
		var b: Building = _state.buildings[id]
		if b.owner == who and b.kind == "town_center" and b.complete and not b.is_ruined() \
				and (best == null or _dist_to(b, home) < _dist_to(best, home)):
			best = b
	return best


func _own_buildings(kind: String = "") -> Array[Building]:
	var out: Array[Building] = []
	var ids: Array = _state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = _state.buildings[id]
		if b.owner == who and not b.is_ruined() and (kind == "" or b.kind == kind):
			out.append(b)
	return out


func _villagers() -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = _state.units[id]
		if u.owner == who and not u.dead and _data.can_work(u.kind):
			out.append(u)
	return out


static func _idle(u: Unit) -> bool:
	return u.order == null or not u.order.is_active()


func _stock(type: String) -> int:
	return int(_state.stocks_of(who).get(type, 0))


func _can_pay(kind: String) -> bool:
	return _afford(_mods().building_cost(kind))


## Edad actual del rival (1-6) y sus efectos (civilización, mejoras y edad): los costes que paga ya los llevan aplicados.
func _age() -> int:
	return _state.age_of(who)


func _mods() -> Modifiers:
	return _state.mods_of(who, _data)


func _unit_cost(kind: String) -> Dictionary:
	return _mods().unit_cost(kind)


## ¿Alcanza lo que hay, sin tocar lo reservado para la edad siguiente, para pagar `cost`?
func _afford(cost: Dictionary) -> bool:
	for t in cost:
		if _stock(t) - _saved(t) < int(cost[t]):
			return false
	return true


## Lo que guarda de `type` para la edad siguiente, un depósito u otro centro urbano.
func _saved(type: String) -> int:
	return int(_reserved.get(type, 0)) + int(_depot_savings.get(type, 0)) + int(_center_savings.get(type, 0)) + int(_army_savings.get(type, 0)) + int(_farm_savings.get(type, 0))


## ¿Tiene el rival la edad que pide `kind` (unidad o edificio)?
func _unlocked(kind: String) -> bool:
	return _data.available_to(kind, _state.civ_of(who)) and _s.lock_reason(kind, who) == ""


## Recursos conocidos de `type` que no están en terreno enemigo.
func _known_resources(type: String) -> Array[ResourceNode]:
	if _known.is_empty():
		var enemy := EnemyBase.of(_state, _data, who)
		for t in WorkSplit.TYPES:
			_known[t] = [] as Array[ResourceNode]
		var ids: Array = _state.resources.keys()
		ids.sort()
		for id in ids:
			if _vision != null and not _vision.knows_resource(id):
				continue
			var r: ResourceNode = _state.resources[id]
			if _known.has(r.type) and not enemy.has(r.pos):
				_known[r.type].append(r)
	return _known.get(type, [] as Array[ResourceNode])


static func _dist_to(b: Building, p: Vector2i) -> int:
	var dx: int = maxi(b.origin.x - p.x, maxi(p.x - (b.origin.x + b.size.x - 1), 0))
	var dy: int = maxi(b.origin.y - p.y, maxi(p.y - (b.origin.y + b.size.y - 1), 0))
	return maxi(dx, dy)


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _count_sites(kind: String) -> int:
	var n: int = 0
	for b in _own_buildings(kind):
		if not b.complete:
			n += 1
	return n


# --- 1. Aldeanos (ver `RivalAITrabajo`) ---

## ¿Tiene dónde entrenar y menos tropas de las que tocan? Las que tocan son `early_military_units` o, si es más,
## `army_pct` por cada 100 aldeanos. Mientras falten, van antes que los aldeanos y que ahorrar para la edad siguiente.
func _army_short() -> bool:
	if Squads.men(_soldiers()) >= _army_goal() and not _outmatched():
		return false
	for b in _military_buildings():
		if b.complete and b.hp > 0:
			return true
	return false


## Con menos del `army_first_pct` de las tropas que tocan, la escuadra siguiente va antes que los edificios y las mejoras: guarda lo que cuesta la
## más barata. Si no, cada edificio se lleva la madera justo antes de poder pagarla y la base se queda sin nadie que la defienda.
func _save_for_army() -> void:
	if _p("army_first_pct") <= 0 or Squads.men(_soldiers()) * 100 >= _army_goal() * _p("army_first_pct") or _room() <= 0:
		return
	var weights: Dictionary = _data.ai_unit_weights(_age())
	var best: int = 0
	for b in _military_buildings():
		if not b.complete or b.hp <= 0 or not b.queue.is_empty():
			continue
		for kind in _candidates(b, weights):
			var cost: Dictionary = _unit_cost(kind)
			var sum: int = 0
			for n: int in cost.values():
				sum += n
			if best == 0 or sum < best:
				best = sum
				_army_savings = cost


## Avanzar de edad cuesta como un ejército: no lo hace con menos de `age_army_pct` por cada 100 de las tropas que tocan ni si el enemigo que
## ha visto le supera con claridad.
func _too_weak_to_age() -> bool:
	return Squads.men(_soldiers()) * 100 < _army_goal() * _p("age_army_pct") or _outmatched()


## Tropas que tocan ahora.
func _army_goal() -> int:
	return mini(_p("max_soldiers"), maxi(_p("early_military_units"), RivalAITrabajo.count(self) * _p("army_pct") / 100))


## ¿Ha visto un ejército enemigo mayor que el suyo?
func _outmatched() -> bool:
	return _p("focus") > 0 and RivalAIGuerra.outmatched(self)


## Población contando a cada aldeano de los grupos: con lo que comparan los umbrales `*_after_pop`.
func _people() -> int:
	return Population.current(_state, who) - RivalAITrabajo.groups(self) + RivalAITrabajo.count(self)


## Aldeanos (no grupos) que quiere tener: la base de la dificultad y `villager_per_age` más por cada edad pasada de la primera.
func _villager_target() -> int:
	return _p("villager_target") + _p("villager_per_age") * (_age() - 1)


# --- 1b. Edades, edificios de desbloqueo y mejoras (docs/diseño/epocas.md) ---

## Edad a la que toca avanzar ahora (0 si no toca): la siguiente, desde el turno de su plan `age<N>_turn`, sin pasar de
## `max_age` de la dificultad y sin otro monumento en obras.
func _target_age() -> int:
	var next: int = _age() + 1
	if next > _last_age() or Progress.monument_in_progress(_state, who) \
			or RivalAITrabajo.count(self) < _p("age_min_villagers") + 2 * (next - 2):
		return 0
	if next > 2 and _p("plan_ahead") > 0 and _too_weak_to_age() and not _late_to_age(next):
		return 0 # antes, las tropas: avanzar sin ejército es regalar la base
	return next if _state.turn >= _age_turn(next) else 0


## ¿Lleva `age_patience` turnos de retraso sobre su plan para la edad `age`?
func _late_to_age(age: int) -> bool:
	return _state.turn >= _age_turn(age) + _paced("age_patience")


## ¿Tiene en casa enemigos con los que no puede? Un explorador o unos pocos soldados no son motivo para dejar de ahorrar para la edad: en partidas
## de varios jugadores siempre hay alguno cerca.
func _under_siege() -> bool:
	var foes: Array[Unit] = _threats()
	if _p("plan_ahead") > 0:
		foes = foes.filter(func(t: Unit) -> bool: return t.attack > 0 and _data.is_military(t.kind))
	return not foes.is_empty() and (_p("plan_ahead") <= 0 or RivalAIGuerra.ratio(self, _soldiers(), foes) < _p("siege_pct"))


## Con `standing_pct`, ¿toca dejar de crecer y hacer tropas? Si tiene en casa a quien no puede echar, si lo que ha visto del enemigo le igualaría o si le faltan
## las que ya debería tener: `standing_pct` hombres por cada 100 turnos.
func _alarm() -> bool:
	if _p("standing_pct") <= 0 or _state.turn < _paced("standing_from"):
		return false
	if _alarmed < 0:
		var men: Array[Unit] = _soldiers()
		var few: bool = Squads.men(men) < mini(_state.turn * _p("standing_pct") / 100, _army_goal())
		_alarmed = 1 if few or _under_siege() or RivalAIGuerra.ratio(self, men, RivalAIGuerra._remembered_army(self)) < _p("alarm_pct") else 0
	return _alarmed > 0


## Levanta el monumento de la edad siguiente cuando toca, con una de sus dos ventajas (fija por semilla y edad). Si solo
## le faltan los recursos, los reserva (las tropas, mejoras y edificios extra esperan) salvo que haya enemigos encima
## o, desde la edad 3 (cara), le falten sus `early_military_units` tropas: entonces manda la defensa.
func _advance_age() -> void:
	_reserved = {}
	var target: int = _target_age()
	if _needs_depot and _data.age_cost(maxi(target, 2)).has("wood"):
		return # la madera es para el depósito
	if target == 0:
		return
	var r: Dictionary = _s.can_advance_age(who)
	if r["ok"]:
		var options: Array[String] = _data.monument_advantages(_state.civ_of(who), target)
		if options.is_empty():
			return
		_place("monument:" + _best_option(options, target), _tc.origin + _tc.size / 2, false)
	elif r["reason"] == "no_resources" and not _under_siege() \
			and (target == 2 or _p("plan_ahead") > 0 or not _army_short()):
		# Desde el turno de su plan guarda todo; en fácil, solo cuando ya tiene buena parte (`age_reserve_pct`) o lleva `age_patience` turnos
		# de retraso. Si guardase solo lo que sobra, las tropas se lo gastarían siempre antes y no avanzaría nunca.
		var cost: Dictionary = _data.age_cost(target)
		var late: bool = _late_to_age(target) \
			or (_p("plan_ahead") > 0 and not _unlocked("farm") and _short_of_patch("food") > 0) # se acaba la comida y sin granjas no hay más
		for type in cost:
			if not late and _stock(type) * 100 < int(cost[type]) * _p("age_reserve_pct"):
				return
			if _p("plan_ahead") > 0 and _stock(type) < int(cost[type]) and type in ["gold", "stone"] and not _at_hand(type) \
					and Trade.markets(_state, _data, who).is_empty():
				return # no tiene de dónde sacarlo: guardar lo demás solo la pararía
		_reserved = cost


## La opción (ventaja de un monumento o visir) que más arriba está en `option_priority`; con dificultad fácil o si no hay ninguna, la que
## toque por la semilla.
func _best_option(options: Array, age: int = 0) -> String:
	if _p("plan_ahead") > 0:
		for id: String in _data.ai.get("option_priority", []):
			if options.has(id):
				return id
	return options[posmod(_state.seed + age, options.size())]


## Edificios de `ai.json -> extra_buildings` (herrería, taller de asedio, aeródromo): uno por turno como mucho. Si su
## civilización no tiene uno, pone el que hace su trabajo.
func _build_extras() -> void:
	if _needs_depot or _saving_for_house():
		return
	var extra: Dictionary = _data.ai_extra_buildings()
	for id: String in extra:
		var kind: String = _extra_kind(id)
		if not _wants_extra(kind, extra[id]):
			continue
		if _data.auto_work(kind) == "gather": # ya que lo pone, junto a lo que recoge
			for type in _data.accepts(kind):
				var res: ResourceNode = _target_resource(type)
				if res != null and _dist_to(_tc, res.pos) <= _p("gather_max_distance") and _place_camp(kind, res) >= 0:
					return
		if _place(kind, _tc.origin + _tc.size / 2 + _toward_enemy(int(extra[id]["toward"])), false) >= 0:
			return


## El edificio `id` o, si su civilización no lo tiene, el que hace su trabajo (`works_as`).
func _extra_kind(id: String) -> String:
	if not _data.available_to(id, _state.civ_of(who)):
		for kind in _data.buildable_kinds(_state.civ_of(who)):
			if _mods().roles(kind).has(id):
				return kind
	return id


func _wants_extra(kind: String, plan: Dictionary) -> bool:
	return _needs_extra(kind, plan) and _afford(_mods().building_cost(kind))


func _needs_extra(kind: String, plan: Dictionary) -> bool:
	if not _unlocked(kind) or _count_sites(kind) > 0 or _own_buildings(kind).size() >= int(plan["max"]):
		return false
	if _people() < int(plan["after_pop"]):
		return false
	return true


## Edificios que quiere y aún no ha puesto: el reparto de aldeanos junta para ellos.
func _wishes() -> Array[String]:
	var out: Array[String] = []
	if _wants_barracks():
		out.append("barracks")
	if _wants_archery_range():
		out.append("archery_range")
	if _wants_stable():
		out.append("stable")
	var extra: Dictionary = _data.ai_extra_buildings()
	for kind: String in extra:
		if _needs_extra(_extra_kind(kind), extra[kind]):
			out.append(_extra_kind(kind))
	out.append_array(RivalAIExpansion.wishes(self))
	return out


## Las mejoras de recogida (`eco_techs`) se pagan solas en unos diez turnos: con `eco_after_villagers` aldeanos van antes que el siguiente aldeano, la
## edad y los edificios. Solo esperan al depósito que falte.
func _research_economy() -> void:
	if _p("plan_ahead") <= 0 or RivalAITrabajo.count(self) < _p("eco_after_villagers") or _under_siege():
		return
	for tech: String in _data.ai.get("eco_techs", []):
		if _s.tech_state(tech, who) != "available" or _techs_left() <= 0:
			continue
		for b in _own_buildings():
			if _mods().roles(b.kind).has(_data.tech_building(tech)):
				var r: Dictionary = _s.can_research(b.id, tech, who)
				if r["ok"] and _afford(r["cost"]):
					_s.research_tech(b.id, tech, who)
					break


## Investiga una mejora por turno como mucho (la primera de `_tech_wishes` que pague). Con enemigos encima, las tropas van antes.
func _research() -> void:
	if _under_siege():
		return
	for tech in _tech_wishes():
		for b in _own_buildings():
			if not _mods().roles(b.kind).has(_data.tech_building(tech)):
				continue
			var r: Dictionary = _s.can_research(b.id, tech, who)
			if r["ok"] and _afford(r["cost"]):
				_s.research_tech(b.id, tech, who)
				return


## Mejoras que quiere ahora, por orden: las evoluciones de las líneas para las que tiene edificio (primero la que cambia más
## tropas) y luego las de `tech_priority`, hasta `max_techs`.
func _tech_wishes() -> Array[String]:
	var ranked: Array = []
	for tech in _data.tech_ids():
		var step: String = _data.tech_unit(tech)
		if step == "" or _s.tech_state(tech, who) != "available" or _own_buildings(_data.tech_building(tech)).is_empty():
			continue
		var troops: int = Squads.men(_soldiers().filter(func(u: Unit) -> bool: return _data.is_before(u.kind, step)))
		if troops < _p("evolve_min_troops"):
			continue # aún no merece la pena: antes, más tropas de esa línea
		ranked.append([troops, ranked.size(), tech])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array[String] = []
	for r in ranked:
		out.append(String(r[2]))
	if _techs_left() > 0:
		for tech in _data.ai_tech_priority():
			if _s.tech_state(tech, who) == "available":
				out.append(tech)
	return out


## Mejoras que aún puede investigar con su dificultad, sin contar las que están en cola. Las evoluciones y las que ya venían
## hechas con la era inicial van aparte.
func _techs_left() -> int:
	var done: int = _state.techs_of(who).filter(func(id: String) -> bool: return _data.tech_unit(id) == "" and _data.tech_age(id) >= _data.start_age).size()
	for b in _own_buildings():
		for e in b.queue:
			if e.has("tech") and _data.tech_unit(String(e["tech"])) == "":
				done += 1
	return _p("max_techs") - done


# --- 2. Casas ---

## Población que aún cabe.
func _room() -> int:
	return Population.maximum(_state, _data, who) - Population.current(_state, who)


## Casi sin sitio y sin casa en obras: la madera es para la casa, porque sin ella no sale nadie más.
func _saving_for_house() -> bool:
	return _room() <= 2 and _count_sites("house") == 0 and not _at_population_cap()


## ¿Está ya en el tope de población de la partida? Más casas no servirían.
func _at_population_cap() -> bool:
	return Population.maximum(_state, _data, who) >= _data.population_cap()


## Deja más margen cuantos más edificios producen a la vez.
func _build_house() -> void:
	var makers: int = _military_buildings().size() + _own_buildings("town_center").size() - 2 if _p("plan_ahead") > 0 else 0
	var margin: int = 0 if _needs_depot else _p("house_margin") + maxi(makers, 0)
	var sites: int = _count_sites("house")
	if _room() + sites * _data.building_population("house") > margin or _at_population_cap() or sites > 1 \
			or (sites > 0 and _p("plan_ahead") == 0) or not _can_pay("house"):
		return
	_place("house", _tc.origin + _tc.size / 2, false)


## Pone una obra de `kind` en la primera casilla libre (y, x) más cercana a `center`, dentro de `build_radius` y lejos de los enemigos; los aldeanos van solos.
## `walkable_ok`: puede tocar otros edificios (granjas). Devuelve el id de la obra o -1.
func _place(kind: String, center: Vector2i, walkable_ok: bool) -> int:
	if _villagers().is_empty():
		return -1
	var threats: Array[Unit] = _threats()
	var size: Vector2i = _data.building_size(GameData.base_kind(kind))
	var radius: int = _p("build_radius")
	var cells: Array[Vector2i] = []
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			cells.append(Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = _cheb(a, center)
		var db: int = _cheb(b, center)
		if da != db:
			return da < db
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	var enemy := EnemyBase.of(_state, _data, who)
	for origin in cells:
		if not _free_spot(origin, size, walkable_ok) or enemy.has(origin) \
				or enemy.has(origin + size - Vector2i.ONE) \
				or threats.any(func(t: Unit) -> bool: return _cheb(t.pos, origin) <= _p("site_danger")):
			continue
		var r: Dictionary = _s.order_site(kind, origin, RivalAITrabajo.crew(self, kind), who)
		if r["ok"]:
			return int(r["building_id"])
		if r["reason"] in ["not_buildable", "cannot_work", "resolving", "age", "no_resources", "sheltering", "max_owned"]:
			break # no depende de la casilla (p. ej. edificio aún no disponible): no sigue probando
	return -1


## Hueco cómodo: huella dentro del mapa y libre, y (salvo granjas) con una casilla libre alrededor para pasar.
func _free_spot(origin: Vector2i, size: Vector2i, walkable_ok: bool) -> bool:
	var m: int = 0 if walkable_ok else 1
	var taken: Dictionary = _taken_cells()
	for y in range(origin.y - m, origin.y + size.y + m):
		for x in range(origin.x - m, origin.x + size.x + m):
			var p := Vector2i(x, y)
			if not _state.map.in_bounds(p) or not _state.map.is_walkable(p):
				return false
			if _vision != null and not _vision.is_explored(p):
				return false
			var inside: bool = p.x >= origin.x and p.x < origin.x + size.x and p.y >= origin.y and p.y < origin.y + size.y
			if taken.has(p) and (inside or not taken[p]):
				return false
	return true


## Casillas con edificio -> si se puede andar por ellas. Se rehace cuando cambia el número de edificios.
func _taken_cells() -> Dictionary:
	if _taken_count != _state.buildings.size():
		_taken_count = _state.buildings.size()
		_taken.clear()
		for b: Building in _state.buildings.values():
			for c in b.cells():
				_taken[c] = b.walkable and bool(_taken.get(c, true))
	return _taken


# --- 4. Depósitos ---

func _build_depots() -> void:
	# La comida y la madera no esperan a nada: sin un depósito cerca, cada viaje largo frena todo lo demás.
	var saving: bool = _saving_for_barracks() or (_p("plan_ahead") <= 0 and (_saving_for_archery() or _saving_for_stable())) \
		or RivalAITrabajo.count(self) < _p("gold_after_villagers")
	var types: Array[String] = ["food", "wood", "gold", "stone"]
	if _p("plan_ahead") > 0 and _short_of_patch("wood") > _short_of_patch("food"):
		types = ["wood", "food", "gold", "stone"]
	for type in types:
		if type in ["gold", "stone"] and (saving or (_p("plan_ahead") > 0 and _farm_phase() and _short_of_patch("food") > 2)):
			continue # primero, comer
		if int(_share()[type]) <= 0 and type != "food":
			continue
		var res: ResourceNode = _target_resource(type)
		var urgent: bool = false # la mitad se queda sin madera: el campamento, antes que las casas
		if _p("plan_ahead") > 0 and res != null:
			var missing: int = _short_of_patch(type)
			var starving: bool = type == "food" and missing >= 4 and _stock("food") < int(_unit_cost("villager").get("food", 0))
			if missing <= 0 or (_saving_for_barracks() and not starving and not _own_buildings(_camp_for(type)).is_empty()):
				continue # hasta tener cuartel, basta con el primero de cada
			if type == "food" and _farm_phase() and not _own_buildings(_camp_for(type)).is_empty():
				continue # una granja cuesta menos que otro molino y no se agota
			res = _best_patch(type, starving)
			urgent = type == "wood" and missing * 2 >= int(_state.work_split[who][type]) * _data.squad("villager")
		if res == null and type in ["food", "wood"] and _state.turn < _paced("farm_wait_turns"):
			_needs_depot = true # aún no lo ha encontrado: guarda la madera para el depósito
		if res == null:
			continue
		var camp: String = _camp_for(type)
		if camp == "" or _count_sites(camp) > 0 or (_saving_for_house() and not urgent and not _own_buildings(camp).is_empty()) \
				or (_p("plan_ahead") <= 0 and _depot_distance(type, res.pos) <= _p("deposit_distance")):
			continue
		if not _can_pay(camp):
			_needs_depot = _needs_depot or type in ["food", "wood"]
			if type == "wood" and _p("plan_ahead") > 0:
				_depot_savings = _mods().building_cost(camp)
			continue
		_place_camp(camp, res)


## Aldeanos que quiere recogiendo `type` del mapa (sin los de las granjas) para los que no hay recursos a mano de un depósito: cada
## recurso a `patch_radius` o menos da trabajo a `patch_workers`. En las minas basta con tener una.
func _short_of_patch(type: String) -> int:
	var people: int = int(_state.work_split.get(who, {}).get(type, 0))
	if type == "food" and _farm_phase():
		people -= _own_buildings("farm").size()
	people *= _data.squad("villager")
	if type in ["gold", "stone"]:
		people = 1
	var depots: Dictionary = _depot_reach(type)
	for r in _known_resources(type):
		if people <= 0:
			break
		if depots.has(r.pos):
			people -= _p("patch_workers")
	return people


## Grupos que pueden sacar comida sin andar de más: uno por granja, y los que quepan en lo que hay a mano de un depósito.
func _food_room() -> int:
	var depots: Dictionary = _depot_reach("food")
	var people: int = 0
	for r in _known_resources("food"):
		people += _p("patch_workers") if depots.has(r.pos) else 0
	return _own_buildings("farm").size() + ceili(float(people) / _data.squad("villager"))


## Casillas a `patch_radius` o menos de cada depósito propio de `type`.
func _depot_reach(type: String) -> Dictionary:
	var out: Dictionary = {}
	for b in _own_buildings():
		if b.complete and _mods().accepts_type(b.kind, type):
			var box: Rect2i = Rect2i(b.origin, b.size).grow(_p("patch_radius"))
			for y in range(box.position.y, box.end.y):
				for x in range(box.position.x, box.end.x):
					out[Vector2i(x, y)] = true
	return out


## El recurso de `type` junto al que mejor queda un depósito: muchos a mano y cerca del centro urbano, sin contar los que ya tienen uno.
## null si a menos de `center_max_distance` (`mill_max_distance` para la comida, si ya cultiva) no hay ningún grupo de `patch_min` (en las
## minas basta con una). Con `any` vale cualquiera.
func _best_patch(type: String, any: bool) -> ResourceNode:
	var depots: Dictionary = _depot_reach(type)
	var far: int = _p("mill_max_distance") if type == "food" and _farm_phase() else _p("center_max_distance")
	var enemy: Vector2i = _known_enemy()
	var all: Array[ResourceNode] = _known_resources(type).filter(func(r: ResourceNode) -> bool:
		var d: int = _dist_to(_tc, r.pos)
		return d <= far and (enemy == Pathfinder.NO_CELL or d < _cheb(r.pos, enemy)) and not depots.has(r.pos))
	var at: Dictionary = {}
	for r in all:
		at[r.pos] = true
	var reach: int = _p("patch_radius")
	var big: int = _p("patch_big")
	var cost: int = _p("patch_distance_cost")
	var scores: Dictionary = {}
	var ranked: Array[ResourceNode] = []
	for r in all:
		var around: int = 0
		for y in range(-reach, reach + 1):
			if around >= big:
				break # más no cuentan
			for x in range(-reach, reach + 1):
				if at.has(r.pos + Vector2i(x, y)):
					around += 1
		if around < _p("patch_min") and not any and type in ["food", "wood"]:
			continue
		scores[r.id] = mini(around, big) * 10 - _dist_to(_tc, r.pos) * cost
		ranked.append(r)
	ranked.sort_custom(func(a: ResourceNode, b: ResourceNode) -> bool:
		return scores[a.id] > scores[b.id] if scores[a.id] != scores[b.id] else a.id < b.id)
	var camp: String = _camp_for(type)
	for r: ResourceNode in ranked.slice(0, _p("patch_tries")): # en medio de un bosque no hay hueco para el campamento
		if _camp_spot(camp, r) != Pathfinder.NO_CELL:
			return r
	return null


func _camp_for(type: String) -> String:
	for kind in _data.buildable_kinds():
		if kind != "farm" and _data.accepts_type(kind, type) and _data.auto_work(kind) == "gather":
			return kind
	return ""


## Distancia del punto al depósito propio terminado más cercano que acepta el recurso.
func _depot_distance(type: String, p: Vector2i) -> int:
	var best: int = 1000000
	for b in _own_buildings():
		if b.complete and _mods().accepts_type(b.kind, type):
			best = mini(best, _dist_to(b, p))
	return best


## Recurso conocido de `type` más cercano al centro urbano; empate por id. Cuando ya puede cultivar, no va a por comida
## a más de `mill_max_distance`.
func _target_resource(type: String) -> ResourceNode:
	var best: ResourceNode = null
	var best_d: int = 0
	for r in _known_resources(type):
		var d: int = _dist_to(_tc, r.pos)
		if best == null or d < best_d:
			best = r
			best_d = d
	if best != null and type == "food" and best_d > _p("mill_max_distance") and _farm_phase():
		return null
	return best


## ¿Conoce algún recurso de `type` a mano: a `gather_max_distance` o menos de un depósito propio?
func _at_hand(type: String) -> bool:
	return _known_resources(type).any(func(r: ResourceNode) -> bool: return _depot_distance(type, r.pos) <= _p("gather_max_distance"))


## Pega un depósito `kind` a `res` (`_camp_spot`). Devuelve el id de la obra o -1.
func _place_camp(kind: String, res: ResourceNode) -> int:
	var origin: Vector2i = _camp_spot(kind, res)
	if origin == Pathfinder.NO_CELL:
		return -1
	var r: Dictionary = _s.order_site(kind, origin, RivalAITrabajo.crew(self, kind), who)
	return int(r["building_id"]) if r["ok"] else -1


## Mejor hueco para el depósito `kind` pegado a `res`. NO_CELL si no hay.
func _camp_spot(kind: String, res: ResourceNode) -> Vector2i:
	var size: Vector2i = _data.building_size(kind)
	for origin in _camp_cells(size, res):
		if _free_spot(origin, size, false):
			return origin
	return Pathfinder.NO_CELL


## Esquinas donde un edificio de `size` queda pegado a `res`, la mejor primero.
static func _camp_cells(size: Vector2i, res: ResourceNode) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(res.pos.y - size.y - 1, res.pos.y + 3):
		for x in range(res.pos.x - size.x - 1, res.pos.x + 3):
			cells.append(Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = _cheb(a + size / 2, res.pos)
		var db: int = _cheb(b + size / 2, res.pos)
		if da != db:
			return da < db
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	return cells


# --- 5. Granjas ---

## ¿Toca cultivar? Hace falta tener la edad de las granjas y, además, que ya no haya comida silvestre conocida o que
## haya llegado `farm_after_turn`.
func _farm_phase() -> bool:
	if not _unlocked("farm"):
		return false
	if _state.turn >= _paced("farm_after_turn"):
		return true
	# Sin comida silvestre conocida: espera a que el explorador la encuentre antes de rendirse a las granjas.
	return _known_resources("food").is_empty() and _state.turn >= _paced("farm_wait_turns")


## Granjas que quiere: una por aldeano de comida, hasta `max_farms`.
func _farm_goal() -> int:
	return mini(_p("max_farms"), maxi(1, int(RivalAITrabajo.split(self, RivalAITrabajo.groups(self))["food"])))


func _build_farms() -> void:
	# Con gente sin comida que recoger, cultivar va antes que todo menos el primer cuartel.
	var hungry: int = _short_of_patch("food") if _p("plan_ahead") > 0 and _farm_phase() else 0
	if _p("farm_rush") > 0 and _farm_phase():
		hungry = maxi(hungry, _waiting_farms)
	if _saving_for_barracks() or (hungry <= 0 and (_needs_depot or _saving_for_house() or _saving_for_archery())):
		return
	if not _farm_phase() or _own_buildings("farm").size() >= _farm_goal():
		return
	# Junto al centro urbano, que las defiende; en fácil, junto al molino si lo hay (salvo si su centro urbano mejora las granjas).
	var anchor: Building = _tc
	for mill in _own_buildings("mill"):
		if _p("plan_ahead") <= 0 and mill.complete and _mods().farm_ring().is_empty() and _dist_to(_tc, mill.origin) <= _p("mill_max_distance"):
			anchor = mill
			break
	for _i in maxi(_p("farm_sites"), mini(hungry, _p("farm_sites") * 2)) - _count_sites("farm"):
		if not _can_pay("farm"):
			if hungry > 0:
				_farm_savings = _mods().building_cost("farm") # un grupo que cultiva saca el doble que uno que va a buscarla lejos
			return
		if _place("farm", anchor.origin + anchor.size / 2, true) < 0:
			return


# --- 6. Explorador ---

## Explora con todos y repone el que cae, hasta `max_scouts`.
func _explore() -> void:
	var ids: Array[int] = []
	var scouts: int = 0
	var all: Array = _state.units.keys()
	all.sort()
	for id in all:
		var u: Unit = _state.units[id]
		if u.owner == who and not u.dead and _data.can_explore(u.kind):
			scouts += 1
			if u.order == null or u.order.type != Order.TYPE_EXPLORE or not u.order.is_active():
				ids.append(id)
	if not ids.is_empty():
		_s.order_explore(ids, who)
	if scouts < _p("max_scouts") and RivalAITrabajo.count(self) >= _p("support_after_villagers") and _tc.queue.is_empty() \
			and _threats().is_empty() and _afford(_unit_cost("scout")):
		_s.queue_unit(_tc.id, "scout", who)


# --- 8. Cuartel y soldados (parte 3) ---

func _soldiers() -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = _state.units[id]
		if u.owner == who and not u.dead and u.attack > 0 and _data.is_military(u.kind):
			out.append(u)
	return out


## Cuartel nuevo cuando la población llega a `barracks_after_pop` (el primero) o hay `second_barracks_villagers`
## aldeanos (los siguientes, hasta `max_barracks`), si hay madera y no hay otro cuartel en obra.
func _build_barracks() -> void:
	var have: int = _own_buildings("barracks").size()
	if _needs_depot or _saving_for_house() or not _wants_barracks() or not _can_pay("barracks"):
		return
	_place("barracks", _tc.origin + _tc.size / 2 + _toward_enemy(4), false)


## ¿Toca ahorrar madera para el primer cuartel? Mientras falte, los depósitos y granjas esperan (las casas no).
func _saving_for_barracks() -> bool:
	return _own_buildings("barracks").is_empty() and _wants_barracks()


## Lo mismo para el primer campo de tiro: al desbloquearse, conserva madera para construirlo antes de seguir expandiendo.
func _saving_for_archery() -> bool:
	return _own_buildings("archery_range").is_empty() and _wants_archery_range()


## Campo de tiro (#221) con la misma idea que el cuartel: al llegar a `archery_after_pop` de población, hasta
## `max_archery_ranges`, si hay madera y no hay otro en obra.
func _build_archery_range() -> void:
	if _needs_depot or _saving_for_house() or not _wants_archery_range() or not _can_pay("archery_range"):
		return
	_place("archery_range", _tc.origin + _tc.size / 2 + _toward_enemy(7), false)


func _wants_archery_range() -> bool:
	if not _unlocked("archery_range") or _own_buildings("archery_range").size() >= _p("max_archery_ranges") \
			or _count_sites("archery_range") > 0:
		return false
	return _people() >= _p("archery_after_pop")


## Lo mismo para el primer establo (#221 parte 4): espera depósitos, pero no las granjas.
func _saving_for_stable() -> bool:
	return _own_buildings("stable").is_empty() and _wants_stable()


## Establo con la misma idea: al llegar a `stable_after_pop` de población, hasta `max_stables`, si hay madera y no hay
## otro en obra. Va junto a su centro urbano hacia la zona del jugador, a otra distancia que el cuartel y el campo de tiro.
func _build_stable() -> void:
	if _needs_depot or _saving_for_house() or not _wants_stable() or not _can_pay("stable"):
		return
	_place("stable", _tc.origin + _tc.size / 2 + _toward_enemy(10), false)


func _wants_stable() -> bool:
	if not _unlocked("stable") or _own_buildings("stable").size() >= _p("max_stables") or _count_sites("stable") > 0:
		return false
	return _people() >= _p("stable_after_pop")


func _wants_barracks() -> bool:
	var have: int = _own_buildings("barracks").size()
	if have >= _p("max_barracks") or _count_sites("barracks") > 0:
		return false
	if have == 0:
		return _people() >= _p("barracks_after_pop")
	return RivalAITrabajo.count(self) >= _p("second_barracks_villagers") + 6 * (have - 1)


## Paso de `n` casillas desde su zona de inicio hacia la base enemiga que conoce; si aún no ha visto ninguna, hacia el centro del mapa.
func _toward_enemy(n: int) -> Vector2i:
	if _enemy_start() == Pathfinder.NO_CELL:
		return Vector2i.ZERO
	var enemy: Vector2i = _known_enemy()
	if enemy == Pathfinder.NO_CELL:
		enemy = Vector2i(_state.map.width, _state.map.height) / 2
	var d: Vector2 = Vector2(enemy - _data.start_positions()[_state.players.find(who)])
	if d == Vector2.ZERO:
		return Vector2i.ZERO
	return Vector2i((d.normalized() * float(n)).round())


## Edificios militares propios (los que entrenan tropa), en orden de `MILITARY_KINDS` y de id.
func _military_buildings() -> Array[Building]:
	var out: Array[Building] = []
	# El establo va primero: sus jinetes cuestan 80 de comida y, si antes entrenan los demás, la comida nunca llega.
	for kind in MILITARY_KINDS:
		out.append_array(_own_buildings(kind))
	return out


## Tropas que puede entrenar `b` ahora y que la IA usa con su edad (peso > 0 en `ai.json`), en el orden de datos.
func _candidates(b: Building, weights: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in _data.producible_kinds(b.kind, _age(), _state.civ_of(who), _state.techs_of(who)):
		if int(weights.get(k, 0)) > 0:
			out.append(k)
	return out


func _offers(kinds: Array[String], wanted: Array[String]) -> bool:
	for k in kinds:
		if wanted.has(k):
			return true
	return false


## Soldados (figuras) propios y encargados en cola, por tipo.
func _kind_counts() -> Dictionary:
	var out: Dictionary = {}
	for u in _soldiers():
		out[u.kind] = int(out.get(u.kind, 0)) + u.men()
	for b in _own_buildings():
		for e in b.queue:
			if e.has("unit_kind") and _data.is_military(String(e["unit_kind"])):
				out[e["unit_kind"]] = int(out.get(e["unit_kind"], 0)) + int(e.get("count", 1)) * int(e.get("men", 1))
	return out


## Tipo de tropa que toca entrenar entre `kinds`: el contador del enemigo si hay (y si no, todos), y entre ellos el más
## por debajo de su peso en la composición (`(cuenta + 1) / peso` menor); empate: el primero en el orden de datos.
func _pick_unit(kinds: Array[String], weights: Dictionary, counts: Dictionary, counters: Array[String]) -> String:
	var pool: Array[String] = kinds
	if _offers(kinds, counters):
		pool = []
		for k in kinds:
			if counters.has(k):
				pool.append(k)
	var best: String = ""
	var best_score: int = 0
	for k in pool:
		var score: int = (int(counts.get(k, 0)) + 1) * 1000 / int(weights[k])
		if best == "" or score < best_score:
			best = k
			best_score = score
	return best


## Entrena la tropa de cada edificio militar terminado, hasta su cola máxima (`<edificio>_queue`), sin quitar sitio a los
## aldeanos (su cola va antes en el turno, y las tropas solo gastan lo que sobra y lo que no se reserva para la edad).
## Qué entrena sale de la edad (`producible_kinds`) y de la composición de `ai.json` (pesos por edad).
func _train_soldiers() -> void:
	var dominant: String = _dominant_enemy()
	var counters: Array[String] = []
	var avoid: Array[String] = []
	if dominant != "":
		counters = _data.weak_against(dominant)
		avoid = _data.strong_against(dominant)
	var weights: Dictionary = _data.ai_unit_weights(_age())
	var cands: Dictionary = {}
	var ready: Array[Building] = []
	var counter_ready: bool = false
	for b in _military_buildings():
		if not b.complete or b.hp <= 0:
			continue
		var list: Array[String] = _candidates(b, weights)
		if list.is_empty():
			continue
		cands[b.id] = list
		ready.append(b)
		counter_ready = counter_ready or _offers(list, counters)
	var order: Array[Building] = ready
	if counter_ready:
		# Composición según lo que ve: primero los edificios que entrenan el contrario del grueso enemigo visible.
		order = []
		for b in ready:
			if _offers(cands[b.id], counters):
				order.append(b)
		for b in ready:
			if not _offers(cands[b.id], counters):
				order.append(b)
	var counts: Dictionary = _kind_counts()
	var total: int = 0
	for k in counts:
		total += int(counts[k])
	for b in order:
		var list: Array[String] = cands[b.id]
		if counter_ready:
			# No entrena lo que el grueso enemigo visible vence.
			var kept: Array[String] = []
			for k in list:
				if not avoid.has(k):
					kept.append(k)
			list = kept
		while b.queue.size() < _p(QUEUE_PARAM[b.kind]) and total < _p("max_soldiers"):
			var unit_kind: String = _pick_unit(list, weights, counts, counters)
			if unit_kind == "":
				break
			var cost: Dictionary = _unit_cost(unit_kind)
			# Con el establo libre, los demás esperan a que la comida llegue al jinete (si no, nunca pasa de 30-60).
			if b.kind != "stable" and _stable_waits_for_food():
				break
			# Ahorrando para el primer establo, una vez con `stable_min_soldiers` soldados, las tropas que cuestan madera esperan
			# (si no, la madera nunca llega a 200), salvo que le falte ejército.
			if _saving_for_stable() and not (_p("plan_ahead") > 0 and _army_short()) and Squads.men(_soldiers()) >= _p("stable_min_soldiers") and int(cost.get("wood", 0)) > 0:
				break
			# Mientras faltan aldeanos, deja la comida de uno para el siguiente.
			if RivalAITrabajo.count(self) < _villager_target() and not _army_short() and not _alarm() \
					and _stock("food") < int(cost.get("food", 0)) + int(_unit_cost("villager").get("food", 0)):
				break
			if not _afford(cost) or not _s.queue_unit(b.id, unit_kind, who):
				break
			var men: int = maxi(_data.squad(unit_kind), 1)
			counts[unit_kind] = int(counts.get(unit_kind, 0)) + men
			total += men


## Tipo de tropa más numeroso entre las enemigas que ve ahora ("" si no ve ninguna). Empate: el tipo con la unidad de id menor.
## Solo cuenta lo que hay en su visión: lo que no ve no cambia su decisión.
func _dominant_enemy() -> String:
	var count: Dictionary = {}
	var first: Dictionary = {}
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = _state.units[id]
		if t.dead or _state.allied(t.owner, who) or t.attack <= 0 or not _data.is_military(t.kind) \
				or (_vision != null and not _vision.is_visible(t.pos)):
			continue
		count[t.kind] = int(count.get(t.kind, 0)) + 1
		if not first.has(t.kind):
			first[t.kind] = id
	var best: String = ""
	for k: String in count:
		if best == "" or int(count[k]) > int(count[best]) or (int(count[k]) == int(count[best]) and int(first[k]) < int(first[best])):
			best = k
	return best


## ¿Hay un establo terminado sin cola al que solo le falta comida para entrenar su mejor jinete (hay oro y población)?
func _stable_waits_for_food() -> bool:
	var kinds: Array[String] = _data.producible_kinds("stable", _age(), _state.civ_of(who), _state.techs_of(who))
	if kinds.is_empty():
		return false
	var cost: Dictionary = _unit_cost(kinds[0])
	if _stock("food") >= int(cost.get("food", 0)) or _stock("gold") < int(cost.get("gold", 0)):
		return false
	for b in _own_buildings("stable"):
		if b.complete and b.queue.is_empty() and b.hp > 0:
			return true
	return false


## Punto de reunión de cada cuartel: entre su centro urbano y la salida hacia la zona del jugador.
func _set_rally() -> void:
	var target: Vector2i = _tc.origin + _tc.size / 2 + _toward_enemy(_p("rally_distance"))
	for b in _military_buildings():
		if b.complete and b.rally.is_empty():
			_s.set_rally_point(b.id, target, -1, who)


## Enemigos visibles (del bando contrario) a `defend_radius` de algún edificio propio, el más cercano primero.
func _threats() -> Array[Unit]:
	var radius: int = _p("defend_radius")
	var found: Array = []
	var ids: Array = _state.units.keys()
	ids.sort()
	var mine: Array[Building] = _own_buildings()
	for id in ids:
		var t: Unit = _state.units[id]
		if t.dead or _state.allied(t.owner, who) or (_vision != null and not _vision.is_visible(t.pos)):
			continue
		var best: int = 1000000
		for b in mine:
			best = mini(best, _dist_to(b, t.pos))
		if best <= radius:
			found.append([best, t.id])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array[Unit] = []
	for f in found:
		out.append(_state.units[f[1]])
	return out


func _rally_pos() -> Vector2i:
	for b in _military_buildings():
		if b.rally.has("pos"):
			return Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1]))
	return _tc.origin + _tc.size / 2 + _toward_enemy(_p("rally_distance"))


func _mem() -> Dictionary:
	return _state.memory_of(who)


## Zona de inicio del contrario más cercano que sigue en juego (empate: la primera plaza), de los que ya ha encontrado: ha visto la zona o
## algún edificio suyo. NO_CELL si no conoce ninguno. Las bases salen en cualquier sitio: tiene que explorar, como una persona.
func _known_enemy() -> Vector2i:
	var starts: Array[Vector2i] = _data.start_positions()
	var mine: int = _state.players.find(who)
	var found: Dictionary = {}
	if _vision != null:
		for id in _vision.seen_buildings:
			found[String(_vision.seen_buildings[id]["owner"])] = true
	var best: Vector2i = Pathfinder.NO_CELL
	for other in _state.active_players():
		var i: int = _state.players.find(other)
		if _state.allied(other, who) or i >= starts.size() or mine >= starts.size() \
				or not (_vision == null or found.has(other) or _vision.is_explored(starts[i])):
			continue
		if best == Pathfinder.NO_CELL or starts[i].distance_squared_to(starts[mine]) < best.distance_squared_to(starts[mine]):
			best = starts[i]
	return best


## Dónde buscar al enemigo: `_known_enemy` o, si no conoce a ninguno, el sitio más cercano andando que no ha explorado y donde
## cabría una base. NO_CELL si no quedan contrarios.
func _enemy_start() -> Vector2i:
	var known: Vector2i = _known_enemy()
	if known != Pathfinder.NO_CELL:
		return known
	if not _state.active_players().any(func(o: String) -> bool: return not _state.allied(o, who)):
		return Pathfinder.NO_CELL
	if _guess == Pathfinder.NO_CELL:
		_guess = _guess_enemy()
	return _guess


func _guess_enemy() -> Vector2i:
	var width: int = _state.map.width
	var edge: int = _data.start_radius() + 1
	var home: Vector2i = _data.start_positions()[_state.players.find(who)]
	var field: PackedInt32Array = Pathfinder.distance_field(_state.map, _tc.adjacent_cells()[0] if _tc != null else home, who)
	var best: Vector2i = Pathfinder.NO_CELL
	var best_steps: int = 0
	var spare: Vector2i = Pathfinder.NO_CELL # lo que sea sin explorar, si ya ha mirado todos los sitios donde cabe una base
	for i in field.size():
		if field[i] < 0 or _vision.explored[i] == 1:
			continue
		var c := Vector2i(i % width, i / width)
		spare = c
		if c.x < edge or c.y < edge or c.x >= width - edge or c.y >= _state.map.height - edge or _cheb(c, home) <= 2 * _data.start_radius():
			continue
		if best == Pathfinder.NO_CELL or field[i] < best_steps:
			best = c
			best_steps = field[i]
	if best != Pathfinder.NO_CELL:
		return best
	return spare if spare != Pathfinder.NO_CELL else home
