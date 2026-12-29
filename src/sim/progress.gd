class_name Progress
extends RefCounted
## Edades y mejoras (`epocas.md`). De edad se avanza levantando un monumento con aldeanos y eligiendo una de sus dos
## ventajas. Las mejoras se encargan en la MISMA cola que la producción de unidades: `{unit_kind, cost, remaining}`
## (unidad) y `{tech, cost, remaining}` (mejora); `cost` es lo pagado, que se devuelve al cancelar.


## Civilización de la IA cuando no se pide una: determinista por la semilla, entre las que no ha elegido el jugador.
static func pick_rival_civ(data: GameData, seed_value: int, player_civ: String) -> String:
	var options: Array[String] = []
	for id in data.civ_ids():
		if id != player_civ:
			options.append(id)
	if options.is_empty():
		return player_civ
	return options[posmod(seed_value, options.size())]


## Pone las civilizaciones de la partida nueva (las desconocidas pasan a la del jugador por defecto o la elegida por
## semilla), recalcula las estadísticas de las unidades iniciales y la vida de los centros urbanos con sus efectos.
static func assign_civs(state: GameState, data: GameData, player_civ: String, rival_civ: String) -> void:
	if not data.has_civ(player_civ):
		player_civ = data.default_player_civ()
	if not data.has_civ(rival_civ) or rival_civ == "":
		rival_civ = pick_rival_civ(data, state.seed, player_civ)
	state.civs[Unit.OWNER_PLAYER] = player_civ
	if state.players.has(Unit.OWNER_RIVAL):
		state.civs[Unit.OWNER_RIVAL] = rival_civ
	apply_civs(state, data)


## Aplica las civilizaciones de `state.civs` a las unidades iniciales y a los centros urbanos.
static func apply_civs(state: GameState, data: GameData) -> void:
	state._mods.clear()
	for who in state.players:
		var mods: Modifiers = state.mods_of(who, data)
		for b: Building in state.buildings.values():
			if b.owner == who:
				b.init_hp(data, mods)
		state.refresh_units(who, data)
	state.update_visions(data)


## Partida que empieza en una era avanzada (`GameData.start_age`): todos la tienen ya, con las mejoras de las anteriores
## hechas y sus tropas evolucionadas. Las ventajas de los monumentos que se saltan no las tiene nadie.
static func start_at_age(state: GameState, data: GameData) -> void:
	if data.start_age <= 1:
		return
	for who in state.players:
		state.ages[who] = data.start_age
		for id in data.tech_ids():
			if data.tech_age(id) < data.start_age and not state.has_tech(who, id):
				state.techs[who].append(id)
	apply_civs(state, data)
	for who in state.players:
		for id in state.techs_of(who):
			if data.tech_unit(id) != "":
				evolve(state, data, who, data.tech_unit(id))


# --- Edades ---

## Edad a la que avanzaría `owner` ahora (la siguiente); 0 si ya está en la última.
static func next_age(state: GameState, data: GameData, owner: String) -> int:
	var a: int = state.age_of(owner) + 1
	return a if a <= data.last_age() else 0


## true si `owner` tiene un monumento en obras (no en ruinas).
static func monument_in_progress(state: GameState, owner: String) -> bool:
	for b: Building in state.buildings.values():
		if b.owner == owner and b.monument_age > 0 and not b.complete and not b.is_ruined():
			return true
	return false


## Motivo por el que `owner` no puede empezar el monumento de la edad siguiente: "" si se puede, o
## "dynasty_choice_pending", "max_age", "in_progress", "no_resources".
static func can_advance(state: GameState, data: GameData, owner: String) -> String:
	if state.pending_dynasty.has(owner):
		return "dynasty_choice_pending"
	var target: int = next_age(state, data, owner)
	if target == 0:
		return "max_age"
	if monument_in_progress(state, owner):
		return "in_progress"
	if not _can_pay(state, owner, data.age_cost(target)):
		return "no_resources"
	return ""


## Como `can_advance`, con la ventaja elegida: "not_buildable" si el monumento de la edad siguiente no la ofrece.
static func can_raise_monument(state: GameState, data: GameData, owner: String, advantage: String) -> String:
	var reason: String = can_advance(state, data, owner)
	if reason == "" and not data.monument_advantages(state.civ_of(owner), next_age(state, data, owner)).has(advantage):
		return "not_buildable"
	return reason


# --- Mejoras ---

## true si el jugador tiene la mejora en la cola de algún edificio.
static func tech_queued(state: GameState, owner: String, tech_id: String) -> bool:
	for b: Building in state.buildings.values():
		if b.owner == owner:
			for e in b.queue:
				if e.get("tech", "") == tech_id:
					return true
	return false


## Estado de una mejora para `owner`: "researched", "researching" (en cola), "locked_age" (falta la edad),
## "locked_requires" (falta la mejora previa) o "available".
static func tech_state(state: GameState, data: GameData, owner: String, tech_id: String) -> String:
	if state.has_tech(owner, tech_id):
		return "researched"
	if tech_queued(state, owner, tech_id):
		return "researching"
	if data.tech_age(tech_id) > state.age_of(owner):
		return "locked_age"
	var req: String = data.tech_requires(tech_id)
	if req != "" and not state.has_tech(owner, req):
		return "locked_requires"
	return "available"


## Mejoras que investiga un edificio de este tipo y que el dueño aún puede ver (no investigadas ya), en orden de datos.
static func available_techs(state: GameState, data: GameData, b: Building) -> Array[String]:
	var out: Array[String] = []
	for role in state.mods_of(b.owner, data).roles(b.kind):
		if data.queue_capacity(b.kind) <= 0:
			break # sin cola no se investiga (la casa japonesa que hace de molino solo recibe comida)
		for id in data.techs_of(role):
			if state.has_tech(b.owner, id):
				continue
			# De las evoluciones solo se enseña el paso siguiente de cada línea.
			if data.tech_unit(id) != "" and data.tech_requires(id) != "" and not state.has_tech(b.owner, data.tech_requires(id)):
				continue
			out.append(id)
	return out


## Motivo por el que `b` no puede investigar `tech_id`: "" si se puede, o "resolving", "ruined", "incomplete",
## "unknown_tech", "wrong_building", "researched", "researching", "age", "requires", "queue_full", "no_resources".
static func can_research(state: GameState, data: GameData, b: Building, tech_id: String,
		resolving: bool = false) -> String:
	if resolving:
		return "resolving"
	if not data.has_tech(tech_id):
		return "unknown_tech"
	if not state.mods_of(b.owner, data).roles(b.kind).has(data.tech_building(tech_id)):
		return "wrong_building"
	if b.is_ruined():
		return "ruined"
	if not b.complete:
		return "incomplete"
	match tech_state(state, data, b.owner, tech_id):
		"researched":
			return "researched"
		"researching":
			return "researching"
		"locked_age":
			return "age"
		"locked_requires":
			return "requires"
	if b.queue.size() >= state.mods_of(b.owner, data).queue_capacity(b.kind, data.queue_capacity(b.kind)):
		return "queue_full"
	if not _can_pay(state, b.owner, data.tech_cost(tech_id)):
		return "no_resources"
	return ""


## Encarga la mejora: paga y la añade al final de la cola del edificio. false si no se puede.
static func research(state: GameState, data: GameData, b: Building, tech_id: String, resolving: bool = false) -> bool:
	if can_research(state, data, b, tech_id, resolving) != "":
		return false
	var cost: Dictionary = data.tech_cost(tech_id)
	_pay(state, b.owner, cost)
	b.queue.append({"tech": tech_id, "cost": cost, "remaining": data.tech_turns(tech_id)})
	return true


# --- Resolución ---

## Monumento `b` terminado: su dueño alcanza la edad, gana la ventaja elegida y, si su civilización elige dinastía, toca
## elegirla (el rival lo hace solo). Devuelve los eventos.
static func finish_monument(state: GameState, data: GameData, b: Building) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if b.monument_age > state.age_of(b.owner):
		var age: int = b.monument_age
		state.ages[b.owner] = age
		state.advantages[b.owner][str(age)] = b.advantage
		state.refresh_units(b.owner, data)
		out.append({"type": "age_advanced", "owner": b.owner, "age": age, "advantage": b.advantage, "building_id": b.id,
			"pos": b.origin})
		if data.has_dynasty_choice(state.civ_of(b.owner)):
			var options: Array[Dictionary] = data.dynasty_choice_options(state.civ_of(b.owner), age)
			if state.ai.has(b.owner):
				var choice: Dictionary = options[posmod(state.seed + age, options.size())]
				_select_dynasty(state, data, b.owner, age, String(choice["id"]))
			else:
				state.pending_dynasty[b.owner] = age
				var ids: Array[String] = []
				for option in options:
					ids.append(String(option["id"]))
				out.append({"type": "dynasty_choice_required", "owner": b.owner, "age": age, "options": ids})
	return out


## Termina la mejora `job` de la cola del edificio `b`: aplica el efecto y devuelve los eventos.
static func complete(state: GameState, data: GameData, b: Building, job: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if job.has("tech"):
		var id: String = String(job["tech"])
		if not state.has_tech(b.owner, id):
			state.techs[b.owner].append(id)
		var changed: Dictionary = evolve(state, data, b.owner, data.tech_unit(id)) if data.tech_unit(id) != "" else {}
		state.refresh_units(b.owner, data)
		out.append({"type": "researched", "owner": b.owner, "tech": id, "building_id": b.id, "pos": b.origin})
		if not changed.is_empty():
			out[-1]["evolved"] = changed
	return out


## Pasa a la tropa del paso `step` todas las de `owner` que iban por detrás en esa línea, con la misma parte de vida, y
## también las que están en cola, en «Repetir» o en la escuela. Devuelve el tipo que era cada una: id -> tipo.
static func evolve(state: GameState, data: GameData, owner: String, step: String) -> Dictionary:
	var into: String = data.version_of(step, state.civ_of(owner))
	var mods: Modifiers = state.mods_of(owner, data)
	var changed: Dictionary = {}
	for u: Unit in state.units.values():
		if u.owner == owner and not u.dead and data.is_before(u.kind, step):
			changed[u.id] = u.kind
			u.become(into, data, mods)
	for b: Building in state.buildings.values():
		if b.owner != owner:
			continue
		for job in b.queue:
			if data.is_before(String(job.get("unit_kind", "")), step):
				job["unit_kind"] = into
				job["men"] = maxi(data.squad(into), 1)
		for i in b.waiting.size():
			if data.is_before(b.waiting[i], step):
				b.waiting[i] = into
		if data.is_before(b.school_kind, step):
			b.school_kind = into
	return changed


static func select_dynasty(state: GameState, data: GameData, owner: String, choice_id: String) -> bool:
	var age: int = int(state.pending_dynasty.get(owner, 0))
	var valid: bool = false
	for option in data.dynasty_choice_options(state.civ_of(owner), age):
		if String(option.get("id", "")) == choice_id:
			valid = true
			break
	if age <= 1 or not valid:
		return false
	_select_dynasty(state, data, owner, age, choice_id)
	return true


static func _select_dynasty(state: GameState, data: GameData, owner: String, age: int, choice_id: String) -> void:
	var choices: Dictionary = state.dynasty_choices.get(owner, {}).duplicate()
	choices[str(age)] = choice_id
	state.dynasty_choices[owner] = choices
	state.pending_dynasty.erase(owner)
	state._mods.erase(owner)
	state.refresh_units(owner, data)


## Cantidad recogida en un turno por un trabajador con `rate` de tasa base de `type`, con el `gather_mult` de su dueño.
## Lo no entero se acumula (milésimas) en `state.gather_frac` y se entrega en turnos posteriores. `limit` = lo que cabe
## (carga libre y lo que queda en el recurso); sin multiplicador devuelve `min(rate, limit)`.
static func gather_amount(state: GameState, data: GameData, owner: String, type: String, rate: int, limit: int,
		extra_permille: int = 1000) -> int:
	var permille: int = state.mods_of(owner, data).gather_permille(type) * extra_permille / 1000
	if permille == 1000 or not state.gather_frac.has(owner):
		return mini(rate, limit)
	var frac: Dictionary = state.gather_frac[owner]
	if limit <= 0:
		return 0
	var total: int = int(frac.get(type, 0)) + rate * permille
	var amount: int = mini(total / 1000, limit)
	frac[type] = (total - amount * 1000) % 1000
	return amount


# --- Utilidades ---

static func _can_pay(state: GameState, owner: String, cost: Dictionary) -> bool:
	var stocks: Dictionary = state.stocks_of(owner)
	for t in cost:
		if int(stocks.get(t, 0)) < int(cost[t]):
			return false
	return true


static func _pay(state: GameState, owner: String, cost: Dictionary) -> void:
	var stocks: Dictionary = state.stocks_of(owner)
	for t in cost:
		stocks[t] = int(stocks[t]) - int(cost[t])
