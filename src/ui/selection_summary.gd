class_name SelectionSummary
extends RefCounted
## Resumen de la selección para el panel inferior (#182, parte 3). Sin nodos: lee el estado y los datos y
## devuelve un diccionario que el panel solo pinta.
##
## {
##   "mode": "empty" | "unit" | "units" | "building",
##   "title": nombre ("Aldeano", "3 aldeanos", "5 unidades", "Casa"),
##   "detail": una línea de estado con iconos de `IconText` ("" si no hay),
##   "place": lo que le cambia el daño donde está (rodeada, en un vado, entre árboles, con un general) y si tiene suministros,
##   "life": su vida y, en una tropa o un edificio que dispara, ataque, armadura y alcance (no está si no se sabe),
##   "hp": {"current", "max"} para la barra de vida, de una unidad, de todas las seleccionadas o del edificio; {} sin selección,
##   "posts": en un depósito propio, los aldeanos y los puestos de los bosques y las minas que cubre (`WorkPosts`),
##   "portrait": clave del catálogo de arte ("" si no hay),
##   "count": cuántas unidades hay seleccionadas (0 con un edificio),
##   "groups": [{"kind", "name", "portrait", "count"}] por tipo de unidad, en orden alfabético,
##   "progress": {"current", "max"} de una obra, o {} si no hay avance que mostrar,
## }
## Un edificio seleccionado manda sobre las unidades (son excluyentes en el juego).

## Icono de lo que hace una unidad; recolectando se ve el recurso.
const STATE_ICONS := {Unit.State.IDLE: "{alert}", Unit.State.MOVING_TO_TARGET: "{move}", Unit.State.RETURNING: "{move}"}


## Estado del edificio: avance de la obra o cola de producción.
static func status_text(b: Building, queue_capacity: int) -> String:
	if b.is_ruined():
		return "" # ya lo dice la línea de la vida
	if b.repairing:
		return "{repair} %d/%d" % [b.progress, b.effort]
	if not b.complete:
		return "{repair} %d/%d" % [b.progress, b.effort]
	if b.queue.is_empty():
		return ""
	return "Cola %d/%d" % [b.queue.size(), queue_capacity]


static func empty() -> Dictionary:
	return {"mode": "empty", "title": "", "detail": "", "portrait": "", "count": 0, "groups": [], "progress": {}, "hp": {}}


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
		return _single(units[0], data, state, viewer)
	return _group(units, data)


static func _building(state: GameState, b: Building, data: GameData, viewer: String = Unit.OWNER_PLAYER) -> Dictionary:
	var out: Dictionary = empty()
	out["mode"] = "building"
	out["title"] = state.building_name(b, data)
	out["portrait"] = data.portrait_key(b.kind)
	if b.monument_age > 0:
		out["title"] = data.monument_name(state.civ_of(b.owner), b.monument_age)
	var produces: bool = data.buildings[b.kind].has("produces")
	var capacity: int = state.mods_of(b.owner, data).queue_capacity(b.kind, data.queue_capacity(b.kind)) \
		if produces else 0
	out["detail"] = status_text(b, capacity)
	out["hp"] = {"current": b.hp, "max": b.max_hp}
	out["life"] = "En ruinas" if b.is_ruined() else "{life} %d/%d" % [b.hp, b.max_hp]
	var shot: Dictionary = Defensas.shot_of(state, data, b)
	if not shot.is_empty():
		out["life"] += "  {attack} %d  {armor} %d  {range} %d" % [shot["attack"], data.armor(b.kind), shot["range"]]
	if b.owner != viewer:
		out["detail"] = state.of_whom(b.owner, data).strip_edges().replace("del ", "Del ").replace("de ", "De ") # lo que hace por dentro (cola, reservas) no se ve
		if state.allied(b.owner, viewer):
			out["detail"] += " (aliado)"
		if Trade.is_post(data, b) or Rares.is_rare(data, b):
			out["hp"] = {}
		if Trade.is_post(data, b):
			out["detail"] = "Neutral · destino de rutas comerciales"
			out.erase("life")
		elif Rares.is_rare(data, b):
			out["detail"] = rare_text(state, data, b, viewer)
			out["life"] = IconText.iconize(String(data.buildings[b.kind]["rare"]["text"]))
		return out
	if b.is_ruined():
		return out
	if not b.complete:
		out["progress"] = {"current": b.progress, "max": b.effort}
	elif b.monument_age > 0:
		out["detail"] = IconText.iconize("%s: %s" % [data.advantage_name(b.advantage), data.advantage_description(b.advantage)])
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
			out["detail"] = "" # la mejora sale en la franja de la cola
		else:
			total = mods.train_turns(String(job["unit_kind"]))
		out["progress"] = {"current": total - int(job["remaining"]), "max": total}
	if b.complete:
		out["posts"] = posts_text(state, data, b)
	if not b.inside.is_empty():
		var safe: String = "{shelter} %d" % b.inside.size()
		out["detail"] = safe if b.queue.is_empty() and out["detail"] == status_text(b, capacity) else "%s · %s" % [safe, out["detail"]]
	return out


## Aldeanos y puestos de un depósito propio en cada recurso que cubre: «{wood} 6/10». "" si no tiene ninguno a su alcance.
static func posts_text(state: GameState, data: GameData, b: Building) -> String:
	var posts := WorkPosts.new(state, data, b.owner)
	var at: Dictionary = posts.workers(state, b.owner).get(b.id, {})
	var types: Array[String] = WorkPosts.types_of(state, data, b.owner, b.kind)
	if types.is_empty():
		return ""
	var parts: Array[String] = []
	for type in types:
		if posts.at(type, b.id) > 0:
			parts.append("{%s} %d/%d" % [type, int(at.get(type, 0)), posts.at(type, b.id)])
	return "{villager} " + ("0 puestos" if parts.is_empty() else "  ".join(parts))


## Puestos que daría un depósito de `kind` en `origin`: «{wood} 8». "" si no es de los que tienen.
static func new_posts_text(state: GameState, data: GameData, who: String, kind: String, origin: Vector2i) -> String:
	var types: Array[String] = WorkPosts.types_of(state, data, who, kind)
	if types.is_empty():
		return ""
	var posts := WorkPosts.new(state, data, who, {"kind": kind, "origin": origin})
	var parts: Array[String] = []
	for type in types:
		if posts.at(type, WorkPosts.NONE) > 0:
			parts.append("{%s} %d" % [type, posts.at(type, WorkPosts.NONE)])
	return "0 puestos" if parts.is_empty() else "%s puestos" % "  ".join(parts)


## De quién es un recurso raro, según lo que ve `viewer`, y lo que da cada turno.
static func rare_text(state: GameState, data: GameData, b: Building, viewer: String) -> String:
	var parts: Array[String] = []
	var income: Dictionary = data.buildings[b.kind]["rare"].get("income", {})
	for type in income:
		parts.append("+%d {%s}/{turn}" % [int(income[type]), type])
	var who: String = Rares.holder_seen(state, b, viewer)
	var fog: Vision = state.vision_of(viewer)
	parts.append("tuyo" if who == viewer else "de %s" % state.name_of(who, data) if who != "" else
		"libre" if fog == null or b.cells().any(fog.is_visible) else "no lo ves ahora")
	return "   ".join(parts)


## Cuántos comerciantes salen de este mercado, adónde van y lo que espera para los aliados.
static func _market_text(state: GameState, b: Building, data: GameData) -> String:
	var parts: Array[String] = []
	var men: Array[Unit] = Trade.traders(state, data, b.owner, b.id)
	parts.append("{trader} %d" % men.size())
	var away: int = men.filter(func(u: Unit) -> bool: return Rares.site_of(state, data, u) != null).size()
	if away > 0:
		parts.append("%d en recursos raros" % away)
	# Los de un recurso raro no hacen ruta: lo del puesto comercial solo va con los demás.
	if away == 0 or away < men.size():
		var to: Building = Trade.route_of(state, data, b)
		parts.append("comercio parado" if b.trade_paused else "sin destino: descubre un puesto comercial" if to == null else
			"{trade} +%d {gold}" % Trade.gold_for(data, b, to))
	var waiting: int = 0
	for s in state.shipments:
		if s["market"] == b.id:
			waiting += int(s["amount"])
	if waiting > 0:
		parts.append("{move} %d" % waiting)
	return " · ".join(parts)


## Ingresos por turno y contador de caza del edificio ("" si no tiene).
static func _income_text(state: GameState, b: Building, data: GameData) -> String:
	var parts: Array[String] = []
	var info: Dictionary = data.buildings[b.kind]
	var land: int = Territory.gold(state, data, b.owner) if b.kind == "town_center" else 0
	if land > 0:
		parts.append("Territorio +%d {gold}" % land)
	if info.has("tree_income"):
		parts.append("+%d {gold}" % int(CivIncome.tree_gold(state, data, b.owner).get(b.id, 0)))
	if info.has("extract"):
		parts.append("+%d {stone}" % int(info["extract"]["amount"]) \
			if CivIncome.has_vein(state, data, b.kind, b.origin) else "Veta agotada: muévelo a otra")
	var thresholds: Array[int] = data.hunt_thresholds(state.civ_of(b.owner))
	if not thresholds.is_empty() and (info.has("tree_income") or b.kind == "town_center"):
		var points: int = int(state.hunt_points.get(b.owner, 0))
		var level: int = data.hunt_level(state.civ_of(b.owner), points)
		parts.append("Caza: nivel %d (%d/%d)" % [level, points, thresholds[mini(level, thresholds.size() - 1)]])
	if info.has("school"):
		var kind: String = MilitarySchool.current(state, data, b)
		var wait: int = maxi(MilitarySchool.every(data, b, kind) - b.school_turns, 1)
		parts.append("%s en %d {turn}" % [data.display_name(kind), wait])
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
		parts.append("{farm} +%d %% a %d casillas" % [roundi(float(ring["value"]) * 100), ring["radius"]])
	return " · ".join(parts)


static func _single(u: Unit, data: GameData, state: GameState, viewer: String) -> Dictionary:
	var out: Dictionary = empty()
	out["mode"] = "unit"
	out["title"] = data.display_name(u.kind)
	out["portrait"] = data.portrait_key(u.kind)
	out["count"] = 1
	out["groups"] = [_group_entry(u.kind, 1, data)]
	var detail: String = String(STATE_ICONS.get(u.state, ""))
	if u.guard != "" and u.is_idle():
		detail = "{%s}" % u.guard
	elif u.state == Unit.State.GATHERING and u.order != null:
		detail = "{%s}" % (u.order.resource_type if u.order.resource_type != "" else "food")
	elif u.order != null and u.order.is_active():
		detail = {Order.TYPE_ATTACK: "{attack_move}", Order.TYPE_ATTACK_MOVE: "{attack_move}", Order.TYPE_EXPLORE: "{explore}"}.get(u.order.type, detail)
	var stats: bool = false
	if data.units[u.kind].has("tax"):
		detail += "  +%d {gold}" % int(CivIncome.tax_gold(state, data, u.owner).get(u.id, 0))
	elif Trade.is_trader(data, u.kind):
		if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_TRADE:
			detail = "{trade}"
			if u.cargo_to != "":
				detail = "{%s} %d → %s" % [u.carry_type, u.carry_amount, state.name_of(u.cargo_to, data)]
			elif u.carry_amount > 0:
				detail = "{gold} %d" % u.carry_amount
			var trip: Dictionary = Trade.trip_of(state, data, u)
			if trip["doing"] == "wait":
				var home: Building = Trade.home_of(state, data, u)
				detail = "Comercio parado" if home != null and home.trade_paused else "Descubre un puesto comercial"
			elif String(trip["doing"]).begins_with("settle"):
				detail = String(data.display_name((trip["goal"] as Building).kind))
				if trip["turns"] > 0:
					detail += " · {turn} %d" % trip["turns"]
			elif trip["turns"] > 0:
				detail += " · {turn} %d" % trip["turns"]
	elif not data.can_work(u.kind):
		stats = u.attack > 0
	elif u.carry_amount > 0:
		detail += "  {%s} %d/%d" % [u.carry_type, u.carry_amount, maxi(u.carry_amount, u.carry_capacity)]
	out["detail"] = detail
	out["hp"] = {"current": u.hp, "max": u.max_hp}
	out["life"] = stats_text(u, data) if stats else "{life} %d/%d" % [u.hp, u.max_hp]
	out["place"] = Battleground.notes(state, data, u)
	if u.owner == viewer:
		out["place"] = "  ".join([out["place"], support_text(state, data, u)]).strip_edges()
	var change: int = Territory.change(state, data, u)
	if change != 0: # lo que gana o pierde al acabar el turno por estar en esa frontera
		var hp: String = "%d/%d" % [u.hp, u.max_hp]
		out["life"] = String(out["life"]).replace(hp, "%s (%s)" % [hp, "−%d" % -change if change < 0 else "+%d" % change])
	return out


## Lo que da un general o un carro de suministros y a cuántas tropas, o lo que le dan a `u` los que tiene cerca.
static func support_text(state: GameState, data: GameData, u: Unit) -> String:
	var def: Dictionary = data.units[u.kind]
	var parts: Array[String] = []
	if def.has("aura") or def.has("supply"):
		var radius: int = int(def.get("aura", def.get("supply"))["radius"])
		var near: int = state.units.values().filter(func(o: Unit) -> bool:
			return o.id != u.id and not o.dead and o.attack > 0 and data.is_military(o.kind) \
				and (o.owner == u.owner or def.has("supply") and state.allied(o.owner, u.owner)) \
				and maxi(absi(o.pos.x - u.pos.x), absi(o.pos.y - u.pos.y)) <= radius).size()
		parts.append("%s  {army_form} %d" % [aura_text(def["aura"]) if def.has("aura") else "{supply} {range} %d" % radius, near])
	elif data.is_military(u.kind):
		var gain: Dictionary = {"attack": UnitTraits.aura(state, data, u, "attack"), "armor": UnitTraits.aura(state, data, u, "armor")}
		if gain["attack"] + gain["armor"] > 0:
			parts.append(aura_text(gain))
		if not u.flying and Frontier.of(state, data, u.owner).hostile(state, u.owner, u.pos) and Territory.supplied(state, data, u):
			parts.append("{supply}")
	return "  ".join(parts)


static func aura_text(gain: Dictionary) -> String:
	var out: String = "{general}"
	for stat: String in ["attack", "armor"]:
		if int(gain.get(stat, 0)) > 0:
			out += " +%d {%s}" % [int(gain[stat]), stat]
	return out


## Vida, ataque, armadura y alcance de una tropa, cada uno con su icono.
static func stats_text(u: Unit, data: GameData) -> String:
	return "{life} %d/%d  {attack} %s  {armor} %d  {range} %d" % [u.hp, u.max_hp, attack_text(u), u.armor, data.unit_range(u)]


## Ataque de cada figura y cuántas pegan: «8×4».
static func attack_text(u: Unit) -> String:
	return str(u.attack) if u.squad <= 1 else "%d×%d" % [u.attack, u.figures()]


static func _group(units: Array[Unit], data: GameData) -> Dictionary:
	var counts: Dictionary = {}
	for u in units:
		counts[u.kind] = int(counts.get(u.kind, 0)) + 1
	var kinds: Array = counts.keys()
	kinds.sort()
	var out: Dictionary = empty()
	out["mode"] = "units"
	out["count"] = units.size()
	out["hp"] = {"current": 0, "max": 0}
	for u in units:
		out["hp"]["current"] += u.hp
		out["hp"]["max"] += u.max_hp
	for k in kinds:
		out["groups"].append(_group_entry(String(k), int(counts[k]), data))
	if kinds.size() == 1:
		out["title"] = ("%d escuadras de %s" if data.squad(kinds[0]) > 1 else "%d %s") % [units.size(), data.plural_name(String(kinds[0]))]
		out["portrait"] = data.portrait_key(String(kinds[0]))
	else:
		out["title"] = "%d unidades" % units.size()
		out["portrait"] = data.portrait_key(String(kinds[0]))
	var pace: int = units[0].hurried(units[0].move_per_turn)
	for u in units:
		pace = mini(pace, u.hurried(u.move_per_turn))
		if u.army == 0 or u.army != units[0].army:
			return out
	out["detail"] = "{army_form}  {speed} %d" % pace
	return out


static func _group_entry(kind: String, count: int, data: GameData) -> Dictionary:
	return {"kind": kind, "name": data.display_name(kind), "portrait": data.portrait_key(kind), "count": count}
