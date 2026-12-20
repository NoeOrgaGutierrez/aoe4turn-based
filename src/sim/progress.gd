class_name Progress
extends RefCounted
## Edades y mejoras (`epocas.md`): avanzar de edad y investigar se encargan en la MISMA cola que la producción de
## unidades. Entradas de cola: `{unit_kind, cost, remaining}` (unidad), `{tech, cost, remaining}` (mejora) y
## `{age, cost, remaining}` (avance a la edad `age`); `cost` es lo pagado, que se devuelve al cancelar.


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
	state.civs["player"] = player_civ
	state.civs["rival"] = rival_civ
	state._mods.clear()
	for who in ["player", "rival"]:
		var mods: Modifiers = state.mods_of(who, data)
		for b: Building in state.buildings.values():
			if b.owner == who:
				b.init_hp(data, mods)
		state.refresh_units(who, data)
	state.update_visions(data)


# --- Edades ---

## Edificios terminados del jugador que cuentan para el requisito de la edad `age` (no en ruinas, de edad mínima
## `min_age` y fuera de la lista de excluidos: centro urbano, casas, granjas, muros).
static func requirement_count(state: GameState, data: GameData, owner: String, age: int) -> int:
	var req: Dictionary = data.age_requirement(age)
	var excluded: Array[String] = data.age_requirement_excluded()
	var n: int = 0
	for b: Building in state.buildings.values():
		if b.owner == owner and b.complete and not b.is_ruined() and not excluded.has(b.kind) \
				and data.kind_age(b.kind) >= int(req["min_age"]) and data.is_buildable(b.kind):
			n += 1
	return n


## true si algún edificio del jugador tiene un avance de edad en cola.
static func age_queued(state: GameState, owner: String) -> bool:
	for b: Building in state.buildings.values():
		if b.owner == owner:
			for e in b.queue:
				if e.has("age"):
					return true
	return false


## Edad a la que avanzaría `owner` ahora (la siguiente); 0 si ya está en la última.
static func next_age(state: GameState, data: GameData, owner: String) -> int:
	var a: int = state.age_of(owner) + 1
	return a if a <= data.age_count() else 0


## Motivo por el que `b` no puede encargar el avance de edad: "" si se puede, o "resolving", "ruined", "incomplete",
## "not_town_center", "max_age", "in_progress", "requirements", "queue_full", "no_resources".
static func can_advance(state: GameState, data: GameData, b: Building, resolving: bool = false) -> String:
	if resolving:
		return "resolving"
	if b.kind != "town_center":
		return "not_town_center"
	if b.is_ruined():
		return "ruined"
	if not b.complete:
		return "incomplete"
	if state.pending_dynasty.has(b.owner):
		return "dynasty_choice_pending"
	var target: int = next_age(state, data, b.owner)
	if target == 0:
		return "max_age"
	if age_queued(state, b.owner):
		return "in_progress"
	if requirement_count(state, data, b.owner, target) < int(data.age_requirement(target)["buildings"]):
		return "requirements"
	if b.queue.size() >= state.mods_of(b.owner, data).queue_capacity(b.kind, data.queue_capacity(b.kind)):
		return "queue_full"
	if not _can_pay(state, b.owner, data.age_cost(target)):
		return "no_resources"
	return ""


## Encarga el avance de edad: paga y lo añade al final de la cola del centro urbano. false si no se puede.
static func advance_age(state: GameState, data: GameData, b: Building, resolving: bool = false) -> bool:
	if can_advance(state, data, b, resolving) != "":
		return false
	var target: int = next_age(state, data, b.owner)
	var cost: Dictionary = data.age_cost(target)
	_pay(state, b.owner, cost)
	b.queue.append({"age": target, "cost": cost, "remaining": state.mods_of(b.owner, data).age_turns(target)})
	return true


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
	for id in data.techs_of(b.kind):
		if not state.has_tech(b.owner, id):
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
	if data.tech_building(tech_id) != b.kind:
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

## Termina la entrada de cola `job` (mejora o avance de edad) del edificio `b`: aplica el efecto y devuelve los eventos.
static func complete(state: GameState, data: GameData, b: Building, job: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if job.has("age"):
		var age: int = int(job["age"])
		state.ages[b.owner] = maxi(state.age_of(b.owner), age)
		state.refresh_units(b.owner, data)
		out.append({"type": "age_advanced", "owner": b.owner, "age": age, "building_id": b.id, "pos": b.origin})
		if age > 1 and data.has_dynasty_choice(state.civ_of(b.owner)):
			var options: Array[Dictionary] = data.dynasty_choice_options(state.civ_of(b.owner))
			if b.owner == Unit.OWNER_RIVAL:
				var choice: Dictionary = options[posmod(state.seed + age, options.size())]
				_select_dynasty(state, data, b.owner, age, String(choice["id"]))
			else:
				state.pending_dynasty[b.owner] = age
				var ids: Array[String] = []
				for option in options:
					ids.append(String(option["id"]))
				out.append({"type": "dynasty_choice_required", "owner": b.owner, "age": age, "options": ids})
	elif job.has("tech"):
		var id: String = String(job["tech"])
		if not state.has_tech(b.owner, id):
			state.techs[b.owner].append(id)
		state.refresh_units(b.owner, data)
		out.append({"type": "researched", "owner": b.owner, "tech": id, "building_id": b.id, "pos": b.origin})
	return out


static func select_dynasty(state: GameState, data: GameData, owner: String, choice_id: String) -> bool:
	var age: int = int(state.pending_dynasty.get(owner, 0))
	var valid: bool = false
	for option in data.dynasty_choice_options(state.civ_of(owner)):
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
static func gather_amount(state: GameState, data: GameData, owner: String, type: String, rate: int, limit: int) -> int:
	var permille: int = state.mods_of(owner, data).gather_permille(type)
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
