class_name RivalAIExpansion
extends RefCounted
## Lo que la IA del rival hace fuera de su primera base: más centros urbanos donde hay recursos, Mercado y comerciantes, reparar o quitar
## ruinas, mover depósitos agotados y mandar recursos a sus aliados. Es una parte de `RivalAI` (mismas reglas).


static func run(ai: RivalAI) -> void:
	_mend(ai)
	_new_center(ai)
	_trade(ai)
	_aid(ai)
	_move_camps(ai)


## Edificios de esta parte que quiere y aún no puede pagar.
static func wishes(ai: RivalAI) -> Array[String]:
	var out: Array[String] = []
	if _wants_center(ai):
		out.append("town_center")
	if _wants_market(ai):
		out.append("market")
	return out


# --- Centros urbanos ---

## Sin centro urbano en pie: repara el caído o, si no puede, levanta otro donde le quede algo; mientras, junta madera y piedra. Las tropas
## defienden lo que haya.
static func rebuild(ai: RivalAI) -> void:
	if ai._villagers().is_empty():
		return
	var fallen: Building = null
	var site: bool = false
	for b: Building in ai._state.buildings.values():
		if b.owner == ai.who and b.kind == "town_center":
			site = site or not b.complete
			if b.is_ruined() and (fallen == null or b.id < fallen.id):
				fallen = b
	var left: Array[Building] = ai._own_buildings()
	ai._tc = fallen if fallen != null else (left[0] if not left.is_empty() else null)
	if ai._tc == null:
		ai._tc = Building.new() # ni edificios: alrededor de sus aldeanos
		ai._tc.origin = ai._villagers()[0].pos
	RivalAITrabajo._care_for_sites(ai)
	if not site and (fallen == null or not _repair(ai, fallen)) and ai._unlocked("town_center") and ai._can_pay("town_center"):
		var frontier: Frontier = Frontier.of(ai._state, ai._data, ai.who)
		for u in ai._villagers():
			if not frontier.hostile(ai._state, ai.who, u.pos): # lejos de quien le ha echado
				ai._place("town_center", u.pos, false)
				break
	var people: int = ai._villagers().size()
	ai._s.set_work_goals({"food": people / 4, "wood": people - people / 4 - people / 3, "gold": 0, "stone": people / 3}, ai.who)
	RivalAIGuerra.run(ai)


## Guarda la piedra para el próximo centro urbano y, cuando ya la tiene, también la madera: nunca se juntan solas, y sin otro centro las
## minas de su frontera se acaban. No si le faltan tropas, casas o un depósito, o si ahorra para la edad.
static func save(ai: RivalAI) -> void:
	if ai._p("plan_ahead") <= 0 or ai._needs_depot or not ai._reserved.is_empty() or not _wants_center(ai) or ai._army_short() \
			or ai._saving_for_house() or not ai._threats().is_empty():
		return
	var cost: Dictionary = ai._mods().building_cost("town_center")
	ai._center_savings = {"stone": int(cost.get("stone", 0))}
	if ai._stock("stone") >= int(cost.get("stone", 0)):
		ai._center_savings = cost


## Los que quiere tener: `max_town_centers`, y el doble si ya no le queda oro a mano y conoce una mina fuera de su frontera.
static func _center_goal(ai: RivalAI) -> int:
	var most: int = ai._p("max_town_centers")
	var dry: bool = ai._p("plan_ahead") > 0 and ai._target_resource("gold", true) == null and ai._target_resource("gold") != null
	return most * 2 if dry else most


static func _wants_center(ai: RivalAI) -> bool:
	return ai._own_buildings("town_center").size() < _center_goal(ai) and ai._count_sites("town_center") == 0 \
		and ai._unlocked("town_center") and RivalAITrabajo.count(ai) >= ai._p("center_after_villagers") \
		and not ai._own_buildings("barracks").is_empty()


static func _new_center(ai: RivalAI) -> void:
	ai._center_savings = {}
	if ai._needs_depot or ai._saving_for_house() or not _wants_center(ai) or not ai._can_pay("town_center") or not ai._threats().is_empty():
		return
	var spot: Vector2i = _center_spot(ai)
	if spot != Pathfinder.NO_CELL:
		ai._place("town_center", spot, false)


## Mina conocida fuera de su frontera con más recursos alrededor, más cerca de él que del enemigo; si no hay, junto a su base.
static func _center_spot(ai: RivalAI) -> Vector2i:
	var enemy: Vector2i = ai._enemy_start()
	var frontier: Frontier = Frontier.of(ai._state, ai._data, ai.who)
	var mines: Array[ResourceNode] = ai._known_resources("gold") + ai._known_resources("stone")
	var others: Array[ResourceNode] = ai._known_resources("food") + ai._known_resources("wood")
	var best: Vector2i = Pathfinder.NO_CELL
	var best_score: int = 0
	for r in mines:
		var d: int = RivalAI._dist_to(ai._tc, r.pos)
		if frontier.owner_at(r.pos) == ai.who or d > ai._p("center_max_distance") \
				or (enemy != Pathfinder.NO_CELL and RivalAI._cheb(r.pos, enemy) <= d):
			continue
		var score: int = 100 - d
		for o in mines:
			score += 15 if RivalAI._cheb(o.pos, r.pos) <= 9 else 0
		for o in others:
			score += 1 if RivalAI._cheb(o.pos, r.pos) <= 9 else 0
		if score > best_score:
			best = r.pos
			best_score = score
	return best if best != Pathfinder.NO_CELL else ai._tc.origin - ai._toward_enemy(8)


# --- Mercado ---

static func _wants_market(ai: RivalAI) -> bool:
	return ai._p("max_traders") > 0 and ai._unlocked("market") and ai._own_buildings("market").is_empty() \
		and RivalAITrabajo.count(ai) >= ai._p("market_after_villagers") and _best_destination(ai, ai._tc) != null


## Un Mercado con hasta `max_traders` comerciantes en la ruta que más renta.
static func _trade(ai: RivalAI) -> void:
	if ai._p("max_traders") <= 0:
		return
	if _wants_market(ai) and not ai._needs_depot and not ai._saving_for_house() and ai._can_pay("market"):
		ai._place("market", ai._tc.origin + ai._tc.size / 2, false)
	var idle: Array[int] = []
	var traders: Array[Unit] = Trade.traders(ai._state, ai._data, ai.who)
	for u in traders:
		if RivalAI._idle(u):
			idle.append(u.id)
	for market in Trade.markets(ai._state, ai._data, ai.who):
		var to: Building = _best_destination(ai, market)
		if to == null:
			continue
		if market.trade_route != to.id:
			ai._s.set_trade_route(market.id, to.id, ai.who)
		if not idle.is_empty():
			ai._s.order_trade(idle, ai.who)
			idle = []
		if traders.size() < ai._p("max_traders") and market.queue.is_empty() and not ai._army_short() and ai._threats().is_empty() \
				and ai._afford(ai._unit_cost("trader")):
			ai._s.queue_unit(market.id, "trader", ai.who)
			return


## Destino que más oro da por turno, sin pasar de `trade_max_distance` ni pisar la frontera de un enemigo. null si no conoce ninguno.
static func _best_destination(ai: RivalAI, from: Building) -> Building:
	var best: Building = null
	var frontier: Frontier = Frontier.of(ai._state, ai._data, ai.who)
	for b in Trade.destinations(ai._state, ai._data, ai.who):
		var d: int = Building.gap(from, b)
		if d > ai._p("trade_max_distance") or d < 8 or frontier.hostile(ai._state, ai.who, b.origin):
			continue
		if best == null or d > Building.gap(from, best): # cuanto más lejos, más por turno
			best = b
	return best


## Con un aliado y un Mercado con comerciantes, le manda lo que le sobra de cada recurso por encima de `aid_over`.
static func _aid(ai: RivalAI) -> void:
	if ai._p("aid_over") <= 0 or ai._state.teams.is_empty() or Trade.traders(ai._state, ai._data, ai.who).is_empty():
		return
	var allies: Array[String] = Trade.allies(ai._state, ai.who)
	if allies.is_empty():
		return
	for market in Trade.markets(ai._state, ai._data, ai.who):
		if ai._state.shipments.any(func(s: Dictionary) -> bool: return s["market"] == market.id):
			return # el envío anterior aún espera
		for type in WorkSplit.TYPES:
			if ai._stock(type) - int(ai._reserved.get(type, 0)) >= ai._p("aid_over"):
				ai._s.send_resources(market.id, allies[ai._state.turn % allies.size()], type, ai._p("aid_amount"), ai.who)
				return
		return


# --- Ruinas y traslados ---

## Repara una de sus ruinas por turno, si no hay enemigos encima; quita las que no se pueden reparar.
static func _mend(ai: RivalAI) -> void:
	if ai._p("repairs") <= 0 or not ai._threats().is_empty() or ai._needs_depot:
		return
	var ids: Array = ai._state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = ai._state.buildings[id]
		if b.owner != ai.who or not b.is_ruined():
			continue
		if ai._data.is_monument(b.kind):
			ai._s.clear_ruins(id, ai.who)
		elif ai._afford(Ruins.repair_cost(ai._state, ai._data, b)) and _repair(ai, b):
			return


static func _repair(ai: RivalAI, b: Building) -> bool:
	if not ai._s.repair_building(b.id, ai.who)["ok"]:
		return false
	for _i in RivalAITrabajo.crew(ai, b.kind) - 1:
		ai._s.shift_crew(b.id, 1, ai.who)
	return true


## Quien puede mover edificios (mongoles) lleva junto a otro recurso el depósito que se ha quedado sin nada cerca.
static func _move_camps(ai: RivalAI) -> void:
	if ai._p("plan_ahead") <= 0:
		return
	for b in ai._own_buildings():
		var type: String = "wood" if b.kind == "lumber_camp" else ("gold" if b.kind == "mining_camp" else "")
		if type == "" or not b.complete or ai._mods().relocation_cost_mult(b.kind) >= 1.0 or b.relocate_remaining > 0:
			continue
		var near: Callable = func(t: String) -> bool: return ai._known_resources(t).any(func(r: ResourceNode) -> bool:
			return RivalAI._dist_to(b, r.pos) <= ai._p("deposit_distance"))
		if near.call(type) or (type == "gold" and near.call("stone")):
			continue
		var res: ResourceNode = ai._target_resource(type)
		if res == null or ai._depot_distance(type, res.pos) <= ai._p("deposit_distance"):
			continue
		for origin in RivalAI._camp_cells(b.size, res):
			if ai._s.can_relocate(b.id, origin, ai.who)["ok"]:
				ai._s.relocate_building(b.id, origin, ai.who)
				return
