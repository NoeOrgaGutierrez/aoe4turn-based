class_name SelectionSummary
extends RefCounted
## Resumen de la selección para el panel inferior (#182, parte 3). Sin nodos: lee el estado y los datos y
## devuelve un diccionario que el panel solo pinta.
##
## {
##   "mode": "empty" | "unit" | "units" | "building",
##   "title": nombre ("Aldeano", "3 aldeanos", "5 unidades", "Casa"),
##   "detail": una línea de estado ("" si no hay),
##   "portrait": clave del catálogo de arte ("" si no hay),
##   "count": cuántas unidades hay seleccionadas (0 con un edificio),
##   "groups": [{"kind", "name", "portrait", "count"}] por tipo de unidad, en orden alfabético,
##   "progress": {"current", "max"} de una obra, o {} si no hay avance que mostrar,
## }
## Un edificio seleccionado manda sobre las unidades (son excluyentes en el juego).

const STATE_NAMES := {
	Unit.State.IDLE: "inactivo",
	Unit.State.MOVING_TO_TARGET: "en marcha",
	Unit.State.GATHERING: "recolectando",
	Unit.State.RETURNING: "volviendo",
	Unit.State.DEPOSITING: "depositando",
}
const TYPE_NAMES := {"food": "comida", "wood": "madera", "gold": "oro", "stone": "piedra"}


## Estado del edificio: avance de la obra o cola de producción.
static func status_text(b: Building, queue_capacity: int) -> String:
	if b.is_ruined():
		return "Ya no funciona"
	if b.repairing:
		return "En reparación %d/%d" % [b.progress, b.effort]
	if not b.complete:
		return "En obras %d/%d" % [b.progress, b.effort]
	if b.queue.is_empty():
		return "Inactivo"
	return "Produciendo (cola %d/%d)" % [b.queue.size(), queue_capacity]


static func empty() -> Dictionary:
	return {"mode": "empty", "title": "", "detail": "", "portrait": "", "count": 0, "groups": [], "progress": {}}


static func summarize(state: GameState, data: GameData, unit_ids: Array[int], building_id: int,
		viewer: String = Unit.OWNER_PLAYER) -> Dictionary:
	if state == null or data == null:
		return empty()
	if building_id >= 0 and state.buildings.has(building_id):
		return _building(state, state.buildings[building_id], data, viewer)
	var units: Array[Unit] = []
	for id in unit_ids:
		if state.units.has(id):
			units.append(state.units[id])
	if units.is_empty():
		return empty()
	if units.size() == 1:
		return _single(units[0], data, state)
	return _group(units, data)


static func _building(state: GameState, b: Building, data: GameData, viewer: String = Unit.OWNER_PLAYER) -> Dictionary:
	var out: Dictionary = empty()
	out["mode"] = "building"
	out["title"] = data.display_name(b.kind)
	out["portrait"] = data.portrait_key(b.kind)
	if b.monument_age > 0:
		out["title"] = data.monument_name(state.civ_of(b.owner), b.monument_age)
	var produces: bool = data.buildings[b.kind].has("produces")
	var capacity: int = state.mods_of(b.owner, data).queue_capacity(b.kind, data.queue_capacity(b.kind)) \
		if produces else 0
	out["detail"] = status_text(b, capacity)
	out["life"] = "En ruinas" if b.is_ruined() else "Vida %d/%d" % [b.hp, b.max_hp]
	if b.owner != viewer:
		out["detail"] = state.of_whom(b.owner, data).strip_edges().replace("del ", "Del ").replace("de ", "De ") # lo que hace por dentro (cola, reservas) no se ve
		if state.allied(b.owner, viewer):
			out["detail"] += " (aliado)"
		if Trade.is_post(data, b):
			out["detail"] = "Neutral · destino de rutas comerciales"
			out.erase("life")
		return out
	if b.is_ruined():
		return out
	if not b.complete:
		out["progress"] = {"current": b.progress, "max": b.effort}
	elif b.monument_age > 0:
		out["detail"] = "%s: %s" % [data.advantage_name(b.advantage), data.advantage_description(b.advantage)]
	elif b.queue.is_empty() and not b.waiting.is_empty():
		out["detail"] = "Repetir: %s" % String(OrderList.REASONS.get(Building.can_queue(state, data, b, b.waiting[0]), "sigue el turno que viene")).to_lower()
	elif b.queue.is_empty() and Trade.is_market(data, b):
		out["detail"] = _market_text(state, b, data)
	elif b.queue.is_empty() and _income_text(state, b, data) != "":
		out["detail"] = _income_text(state, b, data)
	elif not b.queue.is_empty():
		var job: Dictionary = b.queue[0]
		var mods: Modifiers = state.mods_of(b.owner, data)
		var total: int
		if job.has("tech"):
			total = data.tech_turns(String(job["tech"]))
			out["detail"] = "Investigando mejora"
		else:
			total = mods.train_turns(String(job["unit_kind"]))
		out["progress"] = {"current": total - int(job["remaining"]), "max": total}
	if not b.inside.is_empty():
		var safe: String = "%d aldeano%s a salvo" % [b.inside.size(), "" if b.inside.size() == 1 else "s"]
		out["detail"] = safe if b.queue.is_empty() and out["detail"] == status_text(b, capacity) else "%s · %s" % [safe, out["detail"]]
	return out


## Cuántos comerciantes salen de este mercado, adónde van y lo que espera para los aliados.
static func _market_text(state: GameState, b: Building, data: GameData) -> String:
	var parts: Array[String] = []
	var count: int = Trade.traders(state, data, b.owner, b.id).size()
	parts.append("%d comerciante%s" % [count, "" if count == 1 else "s"])
	var to: Building = Trade.route_of(state, data, b)
	parts.append("sin destino: descubre un puesto comercial" if to == null else
		"ruta: %d de oro por viaje" % Trade.gold_for(data, b, to))
	var waiting: int = 0
	for s in state.shipments:
		if s["market"] == b.id:
			waiting += int(s["amount"])
	if waiting > 0:
		parts.append("%d por enviar" % waiting)
	return " · ".join(parts)


## Ingresos por turno y contador de caza del edificio ("" si no tiene).
static func _income_text(state: GameState, b: Building, data: GameData) -> String:
	var parts: Array[String] = []
	var info: Dictionary = data.buildings[b.kind]
	var land: int = Territory.gold(state, data, b.owner) if b.kind == "town_center" else 0
	if land > 0:
		parts.append("Tu territorio: +%d de oro por turno" % land)
	if info.has("tree_income"):
		parts.append("+%d de oro por turno" % int(CivIncome.tree_gold(state, data, b.owner).get(b.id, 0)))
	if info.has("extract"):
		parts.append("+%d de piedra por turno" % int(info["extract"]["amount"]) \
			if CivIncome.has_vein(state, data, b.kind, b.origin) else "Veta agotada: muévelo a otra")
	var thresholds: Array[int] = data.hunt_thresholds(state.civ_of(b.owner))
	if not thresholds.is_empty() and (info.has("tree_income") or b.kind == "town_center"):
		var points: int = int(state.hunt_points.get(b.owner, 0))
		var level: int = data.hunt_level(state.civ_of(b.owner), points)
		parts.append("Recompensa de caza: nivel %d (%d/%d)" % [level, points, thresholds[mini(level, thresholds.size() - 1)]])
	if info.has("school"):
		var kind: String = MilitarySchool.current(state, data, b)
		var wait: int = maxi(int(info["school"]["every"]) - b.school_turns, 1)
		parts.append("%s en %d turno%s" % [data.display_name(kind), wait, "" if wait == 1 else "s"])
		var named: int = state.viziers.get(b.owner, []).size()
		var steps: Array = data.vizier_thresholds(state.civ_of(b.owner))
		if MilitarySchool.pending_viziers(state, data, b.owner) > 0:
			parts.append("puedes nombrar un visir")
		elif named < steps.size():
			parts.append("visir: %d/%d tropas" % [int(state.troops_made.get(b.owner, 0)), int(steps[named])])
	var relics: Dictionary = state.mods_of(b.owner, data).relics()
	if not relics.is_empty() and b.kind in ["town_center", relics["building"]]:
		parts.append("Reliquias: %d" % int(state.relics_held.get(b.owner, 0)))
	var ring: Dictionary = state.mods_of(b.owner, data).farm_ring()
	if not ring.is_empty() and b.kind == ring["building"]:
		parts.append("Rango %d: granjas a %d casillas +%d %%" % [state.age_of(b.owner), ring["radius"], roundi(float(ring["value"]) * 100)])
	return " · ".join(parts)


static func _single(u: Unit, data: GameData, state: GameState) -> Dictionary:
	var out: Dictionary = empty()
	out["mode"] = "unit"
	out["title"] = data.display_name(u.kind)
	out["portrait"] = data.portrait_key(u.kind)
	out["count"] = 1
	out["groups"] = [_group_entry(u.kind, 1, data)]
	var detail: String = String(STATE_NAMES.get(u.state, ""))
	if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_ATTACK:
		detail = "atacando"
	elif u.order != null and u.order.is_active() and u.order.type == Order.TYPE_ATTACK_MOVE:
		detail = "avanzando al ataque"
	if data.units[u.kind].has("tax"):
		detail += " · cobra %d de oro por turno" % int(CivIncome.tax_gold(state, data, u.owner).get(u.id, 0))
	elif Trade.is_trader(data, u.kind):
		if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_TRADE:
			detail = "comerciando"
			if u.cargo_to != "":
				detail = "lleva %d de %s a %s" % [u.carry_amount, TYPE_NAMES[u.carry_type], state.name_of(u.cargo_to, data)]
			elif u.carry_amount > 0:
				detail = "vuelve con %d de oro" % u.carry_amount
			elif u.state == Unit.State.IDLE:
				detail = "espera en el mercado: descubre un puesto comercial"
	elif not data.can_work(u.kind):
		detail += (" · ataque %d · armadura %d · alcance %d" % [u.attack, u.armor, data.attack_range(u.kind)]) \
				if u.attack > 0 else " · solo se mueve"
	elif u.carry_amount > 0:
		detail += " · carga %d/%d %s" % [u.carry_amount, maxi(u.carry_amount, u.carry_capacity), TYPE_NAMES.get(u.carry_type, u.carry_type)]
	else:
		detail += " · sin carga"
	out["detail"] = detail
	out["life"] = "Vida %d/%d" % [u.hp, u.max_hp]
	var change: int = Territory.change(state, data, u)
	if change != 0:
		out["life"] += " · desgaste −%d por turno" % -change if change < 0 else " · se cura +%d por turno" % change
	return out


static func _group(units: Array[Unit], data: GameData) -> Dictionary:
	var counts: Dictionary = {}
	for u in units:
		counts[u.kind] = int(counts.get(u.kind, 0)) + 1
	var kinds: Array = counts.keys()
	kinds.sort()
	var out: Dictionary = empty()
	out["mode"] = "units"
	out["count"] = units.size()
	for k in kinds:
		out["groups"].append(_group_entry(String(k), int(counts[k]), data))
	if kinds.size() == 1:
		out["title"] = "%d %s" % [units.size(), data.plural_name(String(kinds[0]))]
		out["portrait"] = data.portrait_key(String(kinds[0]))
	else:
		out["title"] = "%d unidades" % units.size()
		out["portrait"] = data.portrait_key(String(kinds[0]))
	var pace: int = units[0].move_per_turn
	for u in units:
		pace = mini(pace, u.move_per_turn)
		if u.army == 0 or u.army != units[0].army:
			return out
	out["detail"] = "Ejército · avanza %d casillas por turno" % pace
	return out


static func _group_entry(kind: String, count: int, data: GameData) -> Dictionary:
	return {"kind": kind, "name": data.display_name(kind), "portrait": data.portrait_key(kind), "count": count}
