class_name OrderList
extends RefCounted
## Órdenes disponibles para la selección (#182, parte 4). Sin nodos: lee el estado y `data/` y devuelve una lista de
## entradas que el panel de órdenes solo pinta como botones con icono.
##
## Cada entrada:
##   "id": "move" | "explore" | "stance:<postura>" | "guard:<guard|rest>" | "army:<form|split>" | "build:<tipo>" | "train:<unidad>" | "advance_age" | "rally" | "trade" | "market" | "exchange" | "route:<edificio>" | "send" | "shelter:<1|0>" | "queue:<n>" | "cancel_site" | "repair" | "clear_ruins" | "demolish",
##   "icon": clave del catálogo de arte ("" si no tiene),
##   "name", "description": textos de `data/`,
##   "stats": vida, ataque, armadura... de la tropa que se entrena, con iconos (solo si lucha),
##   "takes": turnos que tarda (solo al entrenar o investigar),
##   "cost": {recurso: cantidad} ({} si no cuesta),
##   "missing": recursos que faltan para pagar el coste,
##   "enabled": false si el botón va desactivado (el "rally" es solo informativo y va siempre activo),
##   "active": true si la orden ya está dada (hoy solo "explore": algún explorador seleccionado explora; #205),
##   "reason": por qué está desactivado ("" si no lo está).
## Sin selección, `build_menu`: «Avanzar de era» y un botón por edificio construible. Explorador: Mover y Exploración automática. Centro urbano: entrenar, punto de
## reunión y mejoras. Obra: cancelar. Ruinas: reparar y quitar. Terminado: eliminar.

const REASONS := {
	"no_resources": "Faltan recursos",
	"queue_full": "Cola llena",
	"ruined": "En ruinas",
	"relocating": "Reubicando",
	"population_cap": "Población al máximo: construye casas",
	"resolving": "Resolviendo turno",
	"not_producible": "No disponible",
	"evolve": "Antes hay que evolucionar esta línea",
	"superseded": "Ya entrenas una tropa mejor",
	"age": "Edad insuficiente",
	"max_owned": "Ya tienes el máximo",
	"monument": "Los monumentos no se reparan",
	"sheltering": "Tus aldeanos están a salvo: antes mándalos volver al trabajo",
	"cannot_work": "No te quedan aldeanos",
	"occupied": "Hay aldeanos a salvo dentro",
	"capital": "Es tu capital: no se puede eliminar",
	"last_center": "Es tu único centro urbano",
}
const TYPE_NAMES := {"food": "comida", "wood": "madera", "gold": "oro", "stone": "piedra"}


## Texto de coste "50 comida, 20 madera".
static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for t in cost:
		parts.append("%d %s" % [cost[t], TYPE_NAMES.get(t, t)])
	return ", ".join(parts)


## Jugador de la pantalla (#230): el de `for_selection` mientras se calcula la lista (sus reservas y sus edificios).
static var _viewer: String = Unit.OWNER_PLAYER


static func for_selection(state: GameState, data: GameData, unit_ids: Array[int], building_id: int, resolving: bool,
		viewer: String = Unit.OWNER_PLAYER) -> Array[Dictionary]:
	_viewer = viewer
	var out: Array[Dictionary] = []
	if state == null or data == null:
		return out
	if building_id >= 0 and state.buildings.has(building_id):
		var b: Building = state.buildings[building_id]
		out = _building_orders(state, data, b, resolving)
		if b.owner == viewer and b.complete and not b.is_ruined(): # la última, para no quitarle la tecla a las demás
			out.append(_entry("demolish", "demolish", "", {}, state, resolving, Demolition.can_demolish(state, data, b, resolving), data))
		return with_hotkeys(out)
	var any_unit: bool = false
	var any_scout: bool = false
	var exploring: bool = false
	var idle: bool = false
	var guards: Dictionary = {} # cómo están las que no tienen orden: de guardia, descansando o "" (sin decidir)
	var armies: Dictionary = {} # ejército de cada soldado seleccionado (0 = ninguno)
	var troops: int = 0
	var traders: int = 0
	var trading: int = 0 # comerciantes que ya están en su ruta
	var retreats: Dictionary = {} # a qué tanto por ciento de vida se retiran
	var stances: Dictionary = {} # posturas de los soldados seleccionados (#243, parte 5)
	for id in unit_ids:
		if state.units.has(id):
			any_unit = true
			var su: Unit = state.units[id]
			if su.is_idle():
				idle = true
				guards[su.guard] = true
			if Trade.is_trader(data, su.kind):
				traders += 1
				trading += int(su.order != null and su.order.is_active() and su.order.type == Order.TYPE_TRADE)
			if data.is_military(su.kind):
				retreats[su.retreat] = true
				armies[su.army] = true
				troops += 1
			if su.attack > 0 and data.is_military(su.kind):
				stances[su.stance] = true
			if data.can_explore(state.units[id].kind):
				any_scout = true
				var o: Order = state.units[id].order
				if o != null and o.type == Order.TYPE_EXPLORE and o.is_active():
					exploring = true
	if not any_unit:
		return out
	out.append(_entry("move", "move", "", {}, state, resolving, "", data))
	if any_scout:
		var ex: Dictionary = _entry("explore", "explore", "", {}, state, resolving, "", data)
		ex["active"] = exploring
		out.append(ex)
	if not stances.is_empty():
		out.append(_entry("attack_move", "attack_move", "", {}, state, resolving, "", data))
		# Posturas (#243, parte 5): activa la que tienen todos los soldados seleccionados.
		for st: String in Unit.STANCES:
			var e: Dictionary = _entry("stance:" + st, "stance_" + st, "", {}, state, resolving, "", data)
			e["active"] = stances.size() == 1 and stances.has(st)
			out.append(e)
	if troops > 0: # un clic pasa al siguiente: nunca, 25 %, 50 %
		var steps: Array[int] = [0]
		steps.append_array(data.retreat_steps())
		var now: int = int(retreats.keys()[0]) if retreats.size() == 1 else 0
		var re: Dictionary = _entry("retreat:%d" % steps[(steps.find(now) + 1) % steps.size()], "retreat", "", {}, state, resolving, "", data)
		re["active"] = now > 0
		re["badge"] = "%d %%" % now if now > 0 else ""
		out.append(re)
	if troops > 1 and (armies.size() > 1 or armies.has(0)):
		out.append(_entry("army:form", "army_form", "", {}, state, resolving, "", data))
	elif troops > 0 and not armies.has(0):
		out.append(_entry("army:split", "army_split", "", {}, state, resolving, "", data))
	if traders > 0:
		var tr: Dictionary = _entry("trade", "trade", "", {}, state, resolving, "", data)
		tr["active"] = trading == traders
		out.append(tr)
	if idle:
		for g: String in Unit.GUARDS:
			var ge: Dictionary = _entry("guard:" + g, g, "", {}, state, resolving, "", data)
			ge["active"] = guards.size() == 1 and guards.has(g)
			out.append(ge)
	return with_hotkeys(out)


## Lo que se puede construir, sin nada seleccionado: «Avanzar de era» y un botón por edificio de las edades
## a las que ya se ha llegado.
static func build_menu(state: GameState, data: GameData, resolving: bool, viewer: String = Unit.OWNER_PLAYER) -> Array[Dictionary]:
	_viewer = viewer
	var out: Array[Dictionary] = _advance_age(state, data, resolving)
	for kind in data.buildable_kinds(state.civ_of(viewer)):
		if data.kind_age(kind) > state.age_of(viewer):
			continue # lo de edades más avanzadas no se enseña
		out.append(_build(state, data, kind, resolving))
	return with_hotkeys(out)


## Asigna a cada acción la primera letra libre de su nombre en `data`.
static func with_hotkeys(entries: Array[Dictionary]) -> Array[Dictionary]:
	var used: Dictionary = {}
	for entry in entries:
		var source: String = String(entry.get("hotkey_source", entry.get("name", ""))).to_lower()
		var hotkey: String = ""
		for i in source.length():
			var character: String = source.substr(i, 1)
			if "abcdefghijklmnopqrstuvwxyz".contains(character) and not used.has(character):
				hotkey = character
				break
		if hotkey == "":
			for i in 26:
				var fallback_character: String = String.chr(97 + i)
				if not used.has(fallback_character):
					hotkey = fallback_character
					break
		if hotkey != "":
			used[hotkey] = true
			entry["hotkey"] = hotkey
	return entries


static func _building_orders(state: GameState, data: GameData, b: Building, resolving: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if b.owner != _viewer:
		return out # los edificios del rival solo se miran
	if b.is_ruined():
		var fix: Dictionary = _entry("repair", "repair", "", Ruins.repair_cost(state, data, b), state, resolving,
				Ruins.can_repair(state, data, b, resolving), data)
		fix["description"] += " Son %d turnos de trabajo de un aldeano." % Ruins.repair_effort(data, b.kind)
		if not data.is_monument(b.kind):
			out.append(fix)
		if not Capital.is_capital(state, b):
			out.append(_entry("clear_ruins", "clear_ruins", "", {}, state, resolving, "", data))
		return out
	if not b.complete:
		var e: Dictionary = _entry("cancel_site", "cancel_site", "", {}, state, resolving, "", data)
		if b.repairing:
			e["name"] = "Dejar de reparar"
			e["description"] = "Vuelve a quedar en ruinas."
			if b.progress == 0:
				e["description"] += " Sin empezar se devuelve todo el coste."
		elif b.progress == 0:
			e["description"] += " Con la obra sin empezar se devuelve todo el coste."
		out.append(e)
		return out
	var produces: Array = data.buildings[b.kind].get("produces", [])
	var mods: Modifiers = state.mods_of(b.owner, data)
	var all_techs: Array[String] = []
	if data.queue_capacity(b.kind) > 0:
		for role in mods.roles(b.kind):
			all_techs.append_array(data.techs_of(role))
	var can_relocate: bool = mods.relocation_turns(b.kind) > 0 and mods.relocation_cost_mult(b.kind) < 1.0
	if data.buildings[b.kind].has("school"):
		_school_orders(out, state, data, b, resolving)
	if produces.is_empty() and all_techs.is_empty() and not can_relocate:
		return out
	for unit_kind: String in produces:
		if not data.available_to(unit_kind, state.civ_of(b.owner)) or data.kind_age(unit_kind) > state.age_of(b.owner):
			continue
		# De cada línea, solo la tropa que toca; la que aún no toca se ve apagada si el edificio no tiene otra cosa que hacer.
		var step: String = data.step_status(unit_kind, state.age_of(b.owner), state.techs_of(b.owner))
		if step == "superseded" or (step == "evolve" and produces.size() > 1):
			continue
		if unit_kind == "villager" and state.work_split.has(b.owner):
			continue # los encarga el contador de aldeanos
		var reason: String = Building.can_queue(state, data, b, unit_kind, resolving)
		var te: Dictionary = _entry("train:" + unit_kind, "train", unit_kind, Building.queue_cost(state, data, b, unit_kind), state, resolving, reason, data)
		te["takes"] = mods.train_turns(unit_kind)
		if data.attack(unit_kind) > 0:
			var sample: Unit = Unit.create(-1, unit_kind, b.origin, data)
			mods.apply_to_unit(sample)
			te["stats"] = "{life} %d  {attack} %s  {armor} %d  {range} %d  {speed} %d" % [sample.max_hp, SelectionSummary.attack_text(sample), sample.armor,
				data.unit_range(sample), sample.move_per_turn]
		var matchup: String = matchup_text(data, unit_kind)
		if matchup != "":
			te["description"] += " " + matchup
		if Building.batch_size(state, data, b) > 1:
			te["description"] += " Producción doble: salen dos escuadras a la vez."
		out.append(te)
	if Building.can_double(state, data, b):
		var de: Dictionary = _entry("double", "double", "", {}, state, resolving, "", data)
		de["active"] = b.double
		de["description"] = "Cada encargo hace dos en el tiempo de uno. Cuesta el doble y %d de piedra más por cada soldado." % \
			int(mods.double_production()["stone"])
		out.append(de)
	for tech_id in Progress.available_techs(state, data, b):
		out.append(_research(state, data, b, tech_id, resolving))
	if Trade.is_market(data, b):
		_market_orders(out, state, data, b, resolving)
	elif not produces.is_empty():
		var rally: Dictionary = _entry("rally", "rally", "", {}, state, false, "", data)
		if int(b.rally.get("army", 0)) != 0:
			rally["description"] = "Las tropas nuevas se unen a un ejército. Clic derecho en el mapa para cambiarlo."
		elif not b.rally.is_empty():
			rally["description"] = "Las unidades nuevas van a (%d, %d). Clic derecho en el mapa para cambiarlo." % [
				int(b.rally["pos"][0]), int(b.rally["pos"][1])]
		out.append(rally)
	if not produces.is_empty():
		var again: Dictionary = _entry("repeat", "repeat", "", {}, state, resolving, "", data)
		again["active"] = b.repeat
		out.append(again)
	if data.shelters(b.kind):
		var safe: bool = state.sheltering.has(b.owner)
		var se: Dictionary = _entry("shelter:%d" % int(not safe), "unshelter" if safe else "shelter", "", {}, state, resolving, "", data)
		se["active"] = safe
		se["hotkey_source"] = "salvo" # la misma tecla para ir y para volver
		out.append(se)
	if can_relocate:
		var cost: Dictionary = mods.building_cost(b.kind)
		var multiplier: float = mods.relocation_cost_mult(b.kind)
		for resource in cost:
			cost[resource] = maxi(int(round(float(cost[resource]) * multiplier)), 1)
		var relocate: Dictionary = _entry("relocate", "relocate", "", cost, state, resolving, "", data)
		relocate["name"] = "Reubicar"
		relocate["description"] = "Recoge este edificio y lo vuelve a montar en el destino por el %d %% del coste. Tarda %d turno(s)." % [
			int(round(multiplier * 100.0)), mods.relocation_turns(b.kind)]
		if not b.queue.is_empty() or b.relocate_remaining > 0 or not b.complete or b.is_ruined():
			relocate["enabled"] = false
			relocate["reason"] = "Edificio ocupado"
		else:
			for resource in cost:
				if int(state.stocks_of(_viewer).get(resource, 0)) < int(cost[resource]):
					relocate["enabled"] = false
					relocate["reason"] = String(REASONS["no_resources"])
		out.append(relocate)
	return out


## Un botón por encargo en cola, para la franja «En cola» (aparte de las acciones y sin tecla rápida). `turns`: lo que falta
## para que salga, contando los encargos de delante. Vacío si no es tuyo o no hay nada en cola.
static func queue_of(state: GameState, data: GameData, building_id: int, resolving: bool, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not state.buildings.has(building_id) or (state.buildings[building_id] as Building).owner != who:
		return out
	_viewer = who
	var b: Building = state.buildings[building_id]
	var turns: int = 0
	for i in b.queue.size():
		var q: Dictionary = b.queue[i]
		var kind: String = String(q.get("unit_kind", ""))
		var e: Dictionary = _entry("queue:%d" % i, "cancel_queue", kind, {}, state, resolving, "", data)
		turns += int(q["remaining"])
		e["turns"] = turns
		if q.has("tech"):
			e["icon"] = data.tech_icon(String(q["tech"]))
			e["name"] = data.tech_name(String(q["tech"]), state.civ_of(b.owner))
			if data.tech_unit(String(q["tech"])) != "":
				e["kind"] = data.version_of(data.tech_unit(String(q["tech"])), state.civ_of(b.owner))
				e["age"] = maxi(int(e["age"]), data.kind_age(e["kind"]))
				e["sprite"] = data.sprite_kind(e["kind"], state.civ_of(b.owner))
		else:
			e["name"] = "%s%s" % ["2 × " if int(q.get("count", 1)) > 1 else "", data.display_name(kind)]
		e["description"] = "%s Clic para cancelar y recuperar el coste." % ("Sale en 1 turno." if turns == 1 else "Sale en %d turnos." % turns)
		if kind == "villager" and state.work_split.has(who):
			e["enabled"] = false
			e["reason"] = "Lo ha encargado tu contador de aldeanos: baja un número para quitarlo"
			e["description"] = ""
		out.append(e)
	return out


static func _research(state: GameState, data: GameData, building: Building, tech_id: String,
		resolving: bool) -> Dictionary:
	var reason_code: String = Progress.can_research(state, data, building, tech_id, resolving)
	var civ: String = state.civ_of(building.owner)
	var reason: String = _research_reason(data, tech_id, reason_code, civ, state.age_of(building.owner))
	var entry: Dictionary = _entry("research:" + tech_id, "research", "", data.tech_cost(tech_id),
		state, resolving, reason, data)
	entry["icon"] = data.tech_icon(tech_id)
	entry["name"] = data.tech_name(tech_id, civ)
	entry["description"] = data.tech_description(tech_id, civ)
	entry["takes"] = data.tech_turns(tech_id)
	entry["hotkey_source"] = data.tech_name(tech_id, civ)
	if data.tech_unit(tech_id) != "":
		entry["kind"] = data.version_of(data.tech_unit(tech_id), civ)
		entry["age"] = maxi(int(entry["age"]), data.kind_age(entry["kind"]))
		entry["sprite"] = data.sprite_kind(entry["kind"], civ)
	return entry


static func _research_reason(data: GameData, tech_id: String, reason_code: String, civ: String = "",
		age: int = 1) -> String:
	match reason_code:
		"":
			return ""
		"age":
			return "Requiere %s" % data.age_name(data.tech_age(tech_id))
		"requires":
			return "Requiere %s" % data.tech_name(data.tech_requires(tech_id), civ)
		"researching":
			return "Ya está en cola"
		"researched":
			return "Ya investigada"
		"wrong_building":
			return "Investiga en %s" % data.display_name(data.tech_building(tech_id), age)
		"incomplete":
			return "En obras"
		"ruined":
			return "En ruinas"
		"queue_full":
			return "Cola llena"
		"dynasty_choice_pending":
			return "Elige la dinastía de esta edad"
		"no_resources":
			return "Faltan recursos"
		"resolving":
			return "Resolviendo turno"
		_:
			return "No se puede investigar: %s" % reason_code


## «Avanzar de era»: abre la ventana con los dos monumentos (vacío en la última edad). Sin recursos también se abre, para ver
## qué dan y qué cuestan; se enciende cuando ya se puede pagar.
static func _advance_age(state: GameState, data: GameData, resolving: bool) -> Array[Dictionary]:
	var target: int = Progress.next_age(state, data, _viewer)
	if target == 0:
		return []
	var reason: String = Progress.can_advance(state, data, _viewer)
	var entry: Dictionary = _entry("advance_age", "advance_age", "", data.age_cost(target), state, resolving, age_reason(reason), data)
	entry["description"] = "Pasa a %s construyendo %s. Eliges una de dos ventajas." % [
		data.age_name(target), data.monument_name(state.civ_of(_viewer), target)]
	entry["active"] = reason == "" and not resolving
	if reason == "no_resources" and not resolving:
		entry["enabled"] = true
	return [entry]


## Por qué no se puede avanzar de edad, a partir del código de `Progress.can_advance`.
static func age_reason(reason_code: String) -> String:
	match reason_code:
		"":
			return ""
		"max_age":
			return "Ya has alcanzado la última edad"
		"dynasty_choice_pending":
			return "Elige la dinastía de esta edad"
		"in_progress":
			return "Ya tienes un monumento en obras"
		"no_resources":
			return "Faltan recursos"
		_:
			return "No se puede avanzar: %s" % reason_code


## Mercado: la ventana de sus comerciantes, la de intercambiar, un botón por destino de su ruta (el de ahora, encendido) y, con aliados, el de mandarles recursos.
static func _market_orders(out: Array[Dictionary], state: GameState, data: GameData, b: Building, resolving: bool) -> void:
	out.append(_entry("market", "market", "", {}, state, resolving, "", data))
	out.append(_entry("exchange", "exchange", "", {}, state, resolving, "", data))
	var current: Building = Trade.route_of(state, data, b)
	for to in Trade.destinations(state, data, b.owner):
		var e: Dictionary = _entry("route:%d" % to.id, "trade_route", "", {}, state, resolving, "", data)
		var turns: int = Trade.trip_turns(data, b, to)
		e["active"] = to == current
		e["target"] = str(to.id)
		e["icon"] = "ui/" + to.kind
		e["name"] = "Comerciar con %s" % route_name(state, data, to)
		e["description"] = "Cada viaje trae %d de oro y tarda unos %d turnos entre ir y volver." % [Trade.gold_for(data, b, to), turns * 2]
		out.append(e)
	if not Trade.allies(state, b.owner).is_empty():
		out.append(_entry("send", "send", "", {}, state, resolving, "", data))


## «el puesto comercial (12, 40)» o «el mercado de los franceses».
static func route_name(state: GameState, data: GameData, to: Building) -> String:
	if Rares.is_rare(data, to):
		return "el recurso raro «%s»" % data.display_name(to.kind)
	if Trade.is_post(data, to):
		return "el puesto comercial (%d, %d)" % [to.origin.x, to.origin.y]
	return "el mercado%s" % state.of_whom(to.owner, data)


## Escuela militar: la tropa que entrega (la elegida, encendida) y los visires que se pueden nombrar.
static func _school_orders(out: Array[Dictionary], state: GameState, data: GameData, b: Building, resolving: bool) -> void:
	for kind in MilitarySchool.kinds(state, data, b):
		var e: Dictionary = _entry("school:" + kind, "school", kind, {}, state, resolving, "", data)
		e["active"] = kind == MilitarySchool.current(state, data, b)
		e["name"] = "Enseñar: %s" % data.display_name(kind)
		e["description"] = "La escuela entrega esta tropa gratis cada %d turnos." % MilitarySchool.every(data, b, kind)
		out.append(e)
	if MilitarySchool.pending_viziers(state, data, b.owner) <= 0:
		return
	for v in MilitarySchool.vizier_options(state, data, b.owner):
		var e: Dictionary = _entry("vizier:" + String(v["id"]), "vizier", "", {}, state, resolving, "", data)
		e["target"] = String(v["id"])
		e["icon"] = String(v.get("icon", e["icon"]))
		e["name"] = String(v["name"])
		e["description"] = String(v["description"]) + " Dura toda la partida."
		out.append(e)


## «Fuerte contra jinetes (×1,5). Débil contra arqueros.» según `class`/`bonus` de `data/` ("" si no hay ventajas).
static func matchup_text(data: GameData, unit_kind: String) -> String:
	var parts: Array[String] = []
	# Sin las propias de cada civilización ni el general, y solo las que puede encontrarse: de su edad, la anterior o la siguiente.
	var common: Callable = func(k: String) -> bool:
		return data.kind_civ(k) == "" and data.max_owned(k) == 0 and absi(data.kind_age(k) - data.kind_age(unit_kind)) <= 1
	var strong: Array[String] = data.strong_against(unit_kind).filter(common)
	if not strong.is_empty():
		var names: Array[String] = []
		for k in strong:
			names.append(data.plural_name(k))
		var mult: float = data.bonus_vs(unit_kind, data.unit_class(strong[0]))
		parts.append("Fuerte contra %s (×%s)." % [_join_names(names), String.num(mult).replace(".", ",")])
	var weak: Array[String] = data.weak_against(unit_kind).filter(common)
	if not weak.is_empty():
		var names2: Array[String] = []
		for k in weak:
			names2.append(data.plural_name(k))
		parts.append("Débil contra %s." % _join_names(names2))
	return " ".join(parts)


static func _join_names(names: Array[String]) -> String:
	var result: String = ""
	for i in names.size():
		if i > 0:
			result += " y " if i == names.size() - 1 else ", "
		result += names[i]
	return result


static func _build(state: GameState, data: GameData, kind: String, resolving: bool) -> Dictionary:
	var cost: Dictionary = state.mods_of(_viewer, data).building_cost(kind)
	var reason: String = ""
	if data.max_owned(kind) > 0 and Building.owned_count(state, _viewer, kind) >= data.max_owned(kind):
		reason = "max_owned"
	var e: Dictionary = _entry("build:" + kind, "build", kind, cost, state, resolving, reason, data)
	e["name"] = data.display_name(kind, state.age_of(_viewer)) # la tecla sale del nombre fijo: no cambia de edad en edad
	e["description"] = (data.description(kind) + " " + state.mods_of(_viewer, data).roles_note(kind)).strip_edges()
	return e


## Entrada base de la orden `order` (de `data/orders.json`); `kind` es la unidad o edificio que nombra, si hay.
static func _entry(id: String, order: String, kind: String, cost: Dictionary, state: GameState, resolving: bool,
		reason: String, data: GameData) -> Dictionary:
	var info: Dictionary = data.orders.get(order, {})
	var missing: Array[String] = []
	for t in cost:
		if int(state.stocks_of(_viewer).get(t, 0)) < int(cost[t]):
			missing.append(String(t))
	if reason == "" and resolving:
		reason = "resolving"
	if reason == "" and not missing.is_empty() and order == "build":
		reason = "no_resources"
	var icon: String = String(info.get("icon", ""))
	var entry_name: String = String(info.get("name", id))
	var description: String = String(info.get("description", ""))
	var hotkey_source: String = entry_name
	if kind != "":
		icon = "ui/" + data.sprite_kind(kind)
		hotkey_source = data.display_name(kind)
		if order == "train":
			entry_name = "%s %s" % [entry_name, data.display_name(kind).to_lower()]
			description = data.description(kind)
	return {
		"id": id, "icon": icon, "name": entry_name, "description": description, "cost": cost, "missing": missing,
		"enabled": reason == "", "active": false, "reason": String(REASONS.get(reason, reason)),
		"hotkey_source": hotkey_source, "kind": kind, "sprite": data.sprite_kind(kind, state.civ_of(_viewer)), "civ": state.civ_of(_viewer), "age": maxi(state.age_of(_viewer), data.kind_age(kind)),
		"color": state.color_of(_viewer, data),
	}
