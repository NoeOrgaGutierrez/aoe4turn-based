class_name OrderList
extends RefCounted
## Órdenes disponibles para la selección (#182, parte 4). Sin nodos: lee el estado y `data/` y devuelve una lista de
## entradas que el panel de órdenes solo pinta como botones con icono.
##
## Cada entrada:
##   "id": "move" | "explore" | "stance:<postura>" | "build:<tipo>" | "train:<unidad>" | "advance_age" | "rally" | "queue:<n>" | "cancel_site",
##   "icon": clave del catálogo de arte ("" si no tiene),
##   "name", "description": textos de `data/`,
##   "cost": {recurso: cantidad} ({} si no cuesta),
##   "missing": recursos que faltan para pagar el coste,
##   "enabled": false si el botón va desactivado (el "rally" es solo informativo y va siempre activo),
##   "active": true si la orden ya está dada (hoy solo "explore": algún explorador seleccionado explora; #205),
##   "reason": por qué está desactivado ("" si no lo está).
## Aldeanos: Mover y un botón por edificio construible. Explorador: Mover y Exploración automática. Centro urbano: entrenar, punto de
## reunión, avanzar de edad y un botón por encargo en cola. Obra: cancelar.

const REASONS := {
	"no_resources": "Faltan recursos",
	"queue_full": "Cola llena",
	"ruined": "En ruinas",
	"relocating": "Reubicando",
	"population_cap": "Población al máximo: construye casas",
	"resolving": "Resolviendo turno",
	"not_producible": "No disponible",
	"age": "Edad insuficiente",
	"unique_limit": "Ya está construido",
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
		return with_hotkeys(_building_orders(state, data, state.buildings[building_id], resolving))
	var any_unit: bool = false
	var any_worker: bool = false
	var any_scout: bool = false
	var exploring: bool = false
	var stances: Dictionary = {} # posturas de los soldados seleccionados (#243, parte 5)
	for id in unit_ids:
		if state.units.has(id):
			any_unit = true
			var su: Unit = state.units[id]
			if su.attack > 0 and data.is_military(su.kind):
				stances[su.stance] = true
			if data.can_explore(state.units[id].kind):
				any_scout = true
				var o: Order = state.units[id].order
				if o != null and o.type == Order.TYPE_EXPLORE and o.is_active():
					exploring = true
			if data.can_work(state.units[id].kind):
				any_worker = true
	if not any_unit:
		return with_hotkeys(out)
	out.append(_entry("move", "move", "", {}, state, resolving, "", data))
	if any_scout:
		var ex: Dictionary = _entry("explore", "explore", "", {}, state, resolving, "", data)
		ex["active"] = exploring
		out.append(ex)
	if any_worker:
		for kind in data.buildable_kinds(state.civ_of(_viewer)):
			out.append(_build(state, data, kind, resolving))
	if not stances.is_empty():
		out.append(_entry("attack_move", "attack_move", "", {}, state, resolving, "", data))
		# Posturas (#243, parte 5): activa la que tienen todos los soldados seleccionados.
		for st: String in Unit.STANCES:
			var e: Dictionary = _entry("stance:" + st, "stance_" + st, "", {}, state, resolving, "", data)
			e["active"] = stances.size() == 1 and stances.has(st)
			out.append(e)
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
	if not b.complete:
		var e: Dictionary = _entry("cancel_site", "cancel_site", "", {}, state, resolving, "", data)
		if b.progress == 0:
			e["description"] += " Con la obra sin empezar se devuelve todo el coste."
		out.append(e)
		return out
	var produces: Array = data.buildings[b.kind].get("produces", [])
	var all_techs: Array[String] = data.techs_of(b.kind)
	var mods: Modifiers = state.mods_of(b.owner, data)
	var can_relocate: bool = mods.relocation_turns(b.kind) > 0 and mods.relocation_cost_mult(b.kind) < 1.0
	if produces.is_empty() and all_techs.is_empty() and not can_relocate:
		return out
	for unit_kind: String in produces:
		if not data.is_available_to_civ(String(unit_kind), state.civ_of(b.owner)):
			continue
		var reason: String = Building.can_queue(state, data, b, unit_kind, resolving)
		var te: Dictionary = _entry("train:" + unit_kind, "train", unit_kind, data.unit_cost(unit_kind), state, resolving, reason, data)
		var matchup: String = matchup_text(data, unit_kind)
		if matchup != "":
			te["description"] += " " + matchup
		out.append(te)
	if b.kind == "town_center":
		out.append(_age_order(state, data, b, resolving))
	for tech_id in Progress.available_techs(state, data, b):
		out.append(_research(state, data, b, tech_id, resolving))
	if not produces.is_empty():
		var rally: Dictionary = _entry("rally", "rally", "", {}, state, false, "", data)
		if not b.rally.is_empty():
			rally["description"] = "Las unidades nuevas van a (%d, %d). Clic derecho en el mapa para cambiarlo." % [
				int(b.rally["pos"][0]), int(b.rally["pos"][1])]
		out.append(rally)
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
	for i in b.queue.size():
		var q: Dictionary = b.queue[i]
		var kind: String = String(q.get("unit_kind", ""))
		var e: Dictionary = _entry("queue:%d" % i, "cancel_queue", kind, {}, state, resolving, "", data)
		if q.has("age"):
			e["name"] = "Cancelar avance a %s" % data.age_name(int(q["age"]))
			e["description"] = "Quedan %d turnos. Clic para cancelar y recuperar el coste." % int(q["remaining"])
		elif q.has("tech"):
			e["name"] = "Cancelar mejora %s" % data.tech_name(String(q["tech"]))
			e["description"] = "Quedan %d turnos. Clic para cancelar y recuperar el coste." % int(q["remaining"])
		else:
			e["name"] = "%s (en cola)" % data.display_name(kind)
			e["description"] = "Quedan %d turnos. Clic para cancelar y recuperar el coste." % int(q["remaining"])
		out.append(e)
	return out


static func _research(state: GameState, data: GameData, building: Building, tech_id: String,
		resolving: bool) -> Dictionary:
	var reason_code: String = Progress.can_research(state, data, building, tech_id, resolving)
	var reason: String = _research_reason(data, tech_id, reason_code)
	var entry: Dictionary = _entry("research:" + tech_id, "research", "", data.tech_cost(tech_id),
		state, resolving, reason, data)
	entry["icon"] = data.tech_icon(tech_id)
	entry["name"] = data.tech_name(tech_id)
	entry["description"] = "%s Tarda %d turnos." % [data.tech_description(tech_id), data.tech_turns(tech_id)]
	entry["hotkey_source"] = data.tech_name(tech_id)
	return entry


static func _research_reason(data: GameData, tech_id: String, reason_code: String) -> String:
	match reason_code:
		"":
			return ""
		"age":
			return "Requiere %s" % data.age_name(data.tech_age(tech_id))
		"requires":
			return "Requiere %s" % data.tech_name(data.tech_requires(tech_id))
		"researching":
			return "Ya está en cola"
		"researched":
			return "Ya investigada"
		"wrong_building":
			return "Investiga en %s" % data.display_name(data.tech_building(tech_id))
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


static func _age_order(state: GameState, data: GameData, town_center: Building, resolving: bool) -> Dictionary:
	var target: int = Progress.next_age(state, data, town_center.owner)
	var cost: Dictionary = data.age_cost(target) if target > 0 else {}
	var reason_code: String = Progress.can_advance(state, data, town_center, resolving)
	var reason: String = _age_reason(state, data, town_center, target, reason_code)
	var entry: Dictionary = _entry("advance_age", "age", "", cost, state, resolving, reason, data)
	entry["icon"] = "ui/town_center"
	if target == 0:
		entry["name"] = "Edad máxima alcanzada"
		entry["description"] = "No hay más edades disponibles."
		return entry
	var requirement: Dictionary = data.age_requirement(target)
	var turns: int = state.mods_of(town_center.owner, data).age_turns(target)
	entry["name"] = "Avanzar a %s" % data.age_name(target)
	entry["description"] = "Requiere %d edificios terminados de edad %d o superior. Tarda %d turnos; el centro urbano no produce durante el avance." % [
		int(requirement["buildings"]), int(requirement["min_age"]), turns]
	return entry


static func _age_reason(state: GameState, data: GameData, town_center: Building, target: int,
		reason_code: String) -> String:
	match reason_code:
		"":
			return ""
		"resolving":
			return "Resolviendo turno"
		"ruined":
			return "En ruinas"
		"incomplete":
			return "En obras"
		"max_age":
			return "Ya has alcanzado la última edad"
		"dynasty_choice_pending":
			return "Elige la dinastía de esta edad"
		"in_progress":
			return "Ya hay un avance de edad en curso"
		"requirements":
			var requirement: Dictionary = data.age_requirement(target)
			var count: int = Progress.requirement_count(state, data, town_center.owner, target)
			return "Faltan edificios: %d/%d de edad %d o superior" % [
				count, int(requirement["buildings"]), int(requirement["min_age"])]
		"queue_full":
			return "Cola llena"
		"no_resources":
			return "Faltan recursos"
		"not_town_center":
			return "Solo el centro urbano puede avanzar de edad"
		_:
			return "No se puede avanzar: %s" % reason_code


## «Fuerte contra jinetes (×1,5). Débil contra arqueros.» según `class`/`bonus` de `data/` ("" si no hay ventajas).
static func matchup_text(data: GameData, unit_kind: String) -> String:
	var parts: Array[String] = []
	var strong: Array[String] = data.strong_against(unit_kind)
	if not strong.is_empty():
		var names: Array[String] = []
		for k in strong:
			names.append(data.plural_name(k))
		var mult: float = data.bonus_vs(unit_kind, data.unit_class(strong[0]))
		parts.append("Fuerte contra %s (×%s)." % [_join_names(names), String.num(mult).replace(".", ",")])
	var weak: Array[String] = data.weak_against(unit_kind)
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
	var cost: Dictionary = data.building_cost(kind)
	var reason: String = ""
	if not String(data.buildings[kind].get("unique_for", "")).is_empty():
		for building: Building in state.buildings.values():
			if building.owner == _viewer and building.kind == kind:
				reason = "unique_limit"
	if not resolving and data.kind_age(kind) > state.age_of(_viewer):
		reason = "age"
	var e: Dictionary = _entry("build:" + kind, "build", kind, cost, state, resolving, reason, data)
	if reason == "age":
		e["reason"] = "Requiere %s" % data.age_name(data.kind_age(kind))
	e["name"] = data.display_name(kind)
	e["description"] = data.description(kind)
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
		"hotkey_source": hotkey_source,
	}
