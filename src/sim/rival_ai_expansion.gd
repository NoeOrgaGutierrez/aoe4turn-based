class_name RivalAIExpansion
extends RefCounted
## Lo que la IA del rival hace fuera de su primera base: más centros urbanos donde hay recursos, Mercado y comerciantes, reparar o quitar
## ruinas, mover depósitos agotados y mandar recursos a sus aliados. Es una parte de `RivalAI` (mismas reglas).


static func run(ai: RivalAI) -> void:
	save_capital(ai)
	_mend(ai)
	_new_center(ai)
	_trade(ai)
	_aid(ai)
	_exchange(ai)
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

## Con la capital en ruinas, repararla va antes que todo, aunque haya enemigos encima: sin ella pierde al acabar el plazo (`Capital`). Si no
## le llega, guarda lo que cuesta. true si ya se está reparando.
static func save_capital(ai: RivalAI) -> bool:
	if not ai._state.capital_lost.has(ai.who):
		return false
	var b: Building = Capital.of(ai._state, ai.who)
	if b == null or not b.is_ruined():
		return b != null
	if ai._state.sheltering.has(ai.who):
		ai._s.set_shelter(0, ai.who)
	if _repair(ai, b):
		return true
	ai._center_savings = Ruins.repair_cost(ai._state, ai._data, b)
	return false


## Sin centro urbano en pie: repara el caído o, si no puede, levanta otro donde le quede algo; mientras, junta madera y piedra. Las tropas
## defienden lo que haya.
static func rebuild(ai: RivalAI) -> void:
	if ai._villagers().is_empty():
		return
	var saved: bool = save_capital(ai)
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
	if not saved and not ai._state.capital_lost.has(ai.who) and not site and (fallen == null or not _repair(ai, fallen)) and ai._unlocked("town_center") and ai._can_pay("town_center"):
		var frontier: Frontier = Frontier.of(ai._state, ai._data, ai.who)
		for u in ai._villagers():
			if not frontier.hostile(ai._state, ai.who, u.pos): # lejos de quien le ha echado
				ai._place("town_center", u.pos, false)
				break
	var people: int = ai._villagers().size()
	ai._s.set_work_goals({"food": people / 4, "wood": people - people / 4 - people / 3, "gold": 0, "stone": people / 3}, ai.who)
	RivalAIGuerra.run(ai)


## Guarda la piedra para el próximo centro urbano y, cuando ya la tiene, también la madera: nunca se juntan solas.
## No si le faltan tropas, casas o un depósito, o si ahorra para la edad.
static func save(ai: RivalAI) -> void:
	if ai._state.capital_lost.has(ai.who): # antes que nada, recuperar la capital
		save_capital(ai)
		return
	if ai._p("plan_ahead") <= 0 or ai._needs_depot or not ai._reserved.is_empty() or not _wants_center(ai) or ai._army_short() \
			or ai._saving_for_house() or not ai._threats().is_empty():
		return
	var cost: Dictionary = ai._mods().building_cost("town_center")
	ai._center_savings = {"stone": int(cost.get("stone", 0))}
	if ai._stock("stone") >= int(cost.get("stone", 0)):
		ai._center_savings = cost


static func _wants_center(ai: RivalAI) -> bool:
	return ai._own_buildings("town_center").size() < ai._p("max_town_centers") and ai._count_sites("town_center") == 0 \
		and ai._unlocked("town_center") and RivalAITrabajo.count(ai) >= ai._p("center_after_villagers") \
		and not ai._own_buildings("barracks").is_empty()


static func _new_center(ai: RivalAI) -> void:
	var saved: Dictionary = ai._center_savings
	ai._center_savings = {}
	if not _found_center(ai):
		ai._center_savings = saved


static func _found_center(ai: RivalAI) -> bool:
	if ai._needs_depot or ai._saving_for_house() or not _wants_center(ai) or not ai._can_pay("town_center") or not ai._threats().is_empty():
		return false
	var spot: Vector2i = _center_spot(ai)
	return spot != Pathfinder.NO_CELL and ai._place("town_center", spot, false) >= 0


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
		and RivalAITrabajo.count(ai) >= ai._p("market_after_villagers") \
		and (_best_destination(ai, ai._tc) != null or (ai._p("max_rares") > 0 and not Rares.known(ai._state, ai._data, ai.who).is_empty()) or (ai._p("exchange_lots") > 0 and ai._age() >= ai._p("exchange_market_age")))


## Un Mercado con hasta `max_traders` comerciantes en la ruta que más renta; en difícil, repartidos entre las que rentan parecido. Con
## enemigos cerca de una ruta usa otra y, si no queda ninguna, para el comercio hasta que se vayan.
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
	var short: bool = _rares(ai)
	for market in Trade.markets(ai._state, ai._data, ai.who):
		var safe: Array[Building] = _destinations(ai, market, true)
		var stop: bool = safe.is_empty() and not _destinations(ai, market).is_empty()
		if market.trade_paused != stop:
			ai._s.set_trade_paused(market.id, int(stop), ai.who)
		if safe.is_empty() and not short:
			continue
		if not safe.is_empty() and market.trade_route != safe[0].id:
			ai._s.set_trade_route(market.id, safe[0].id, ai.who)
		if not idle.is_empty():
			ai._s.order_trade(idle, ai.who)
			idle = []
		if not safe.is_empty():
			_split_routes(ai, market, safe)
		if traders.size() < ai._p("max_traders") and market.queue.is_empty() and not ai._army_short() and ai._threats().is_empty() \
				and ai._afford(ai._unit_cost("trader")):
			ai._s.queue_unit(market.id, "trader", ai.who)
			return


## Instala comerciantes en los recursos raros que conoce, hasta `max_rares`: primero los más cercanos, de una clase que no tenga y que no vea ya en
## manos de un enemigo. Si por allí hay soldados enemigos, los retira. true si
## le falta un comerciante para alguno.
static func _rares(ai: RivalAI) -> bool:
	var markets: Array[Building] = Trade.markets(ai._state, ai._data, ai.who)
	if ai._p("max_rares") <= 0 or markets.is_empty():
		return false
	_note_rares(ai)
	var mine: Dictionary = {} # sitio -> comerciante
	var kinds: Array[String] = []
	var good: Array[Building] = _reachable(ai, markets[0], Rares.known(ai._state, ai._data, ai.who), 0, true).filter(func(b: Building) -> bool:
		var holder: String = Rares.holder_seen(ai._state, b, ai.who)
		return holder == "" or holder == ai.who)
	for u in Trade.traders(ai._state, ai._data, ai.who):
		var b: Building = ai._state.buildings.get(u.route)
		if not Rares.is_rare(ai._data, b):
			continue
		if not good.has(b) or mine.has(b.id):
			ai._s.set_trader_route([u.id] as Array[int], -1, ai.who)
		else:
			mine[b.id] = u.id
			kinds.append(b.kind)
	good.reverse() # los más cercanos, antes
	for b in good:
		if mine.size() >= ai._p("max_rares"):
			return false
		if mine.has(b.id) or kinds.has(b.kind):
			continue
		for market in markets:
			var u: Unit = Rares.free_trader(ai._state, ai._data, market, b)
			if u != null and ai._s.set_trader_route([u.id] as Array[int], b.id, ai.who):
				mine[b.id] = u.id
				kinds.append(b.kind)
				break
		if not mine.has(b.id):
			return true
	return false


## Apunta los recursos raros que ve en manos de un enemigo: allí van las incursiones (`RivalAIGuerra._raid`).
static func _note_rares(ai: RivalAI) -> void:
	var taken: Dictionary = ai._mem().get("rares_taken", {})
	var fog: Vision = ai._state.vision_of(ai.who)
	for b in Rares.known(ai._state, ai._data, ai.who):
		var holder: String = Rares.holder_seen(ai._state, b, ai.who)
		if holder != "" and not ai._state.allied(holder, ai.who):
			taken[str(b.id)] = ai._state.turn
		elif holder != "" or fog == null or b.cells().any(fog.is_visible):
			taken.erase(str(b.id))
	if taken.is_empty():
		ai._mem().erase("rares_taken")
	else:
		ai._mem()["rares_taken"] = taken


## Destino que más oro da por turno. null si no conoce ninguno que valga.
static func _best_destination(ai: RivalAI, from: Building) -> Building:
	var all: Array[Building] = _destinations(ai, from)
	return null if all.is_empty() else all[0]


## Destinos que valen, primero el que más oro da por turno: sin pasar de `trade_max_distance` ni pisar la frontera de un enemigo. Con
## `safe_now`, sin las rutas que tienen soldados enemigos a la vista a `trade_danger_radius` o menos.
static func _destinations(ai: RivalAI, from: Building, safe_now: bool = false) -> Array[Building]:
	return _reachable(ai, from, Trade.destinations(ai._state, ai._data, ai.who), 8, safe_now)


## Los de `all` a los que puede mandar comerciantes desde `from`, primero el más lejano.
static func _reachable(ai: RivalAI, from: Building, all: Array[Building], min_distance: int, safe_now: bool) -> Array[Building]:
	var out: Array[Building] = []
	var foes: Array[Unit] = []
	if safe_now and ai._p("trade_danger_radius") > 0:
		foes = RivalAIGuerra.visible_foes(ai).filter(func(u: Unit) -> bool: return u.attack > 0 and ai._data.is_military(u.kind))
	var frontier: Frontier = Frontier.of(ai._state, ai._data, ai.who)
	for b in all:
		var d: int = Building.gap(from, b)
		if d > ai._p("trade_max_distance") or d < min_distance or frontier.hostile(ai._state, ai.who, b.origin):
			continue
		if not foes.any(func(u: Unit) -> bool: return Trade.near_route(from, b, u.pos, ai._p("trade_danger_radius"))):
			out.append(b)
	out.sort_custom(func(a: Building, b: Building) -> bool: # cuanto más lejos, más por turno
		var da: int = Building.gap(from, a)
		var db: int = Building.gap(from, b)
		return da > db if da != db else a.id < b.id)
	return out


## Con `trade_split_pct`, reparte los comerciantes del mercado entre los destinos que dan al menos ese tanto por ciento de lo que da el mejor:
## una emboscada no se los lleva a todos.
static func _split_routes(ai: RivalAI, market: Building, safe: Array[Building]) -> void:
	var good: Array[Building] = safe.slice(0, 1)
	if ai._p("trade_split_pct") > 0:
		var best: float = Trade.gold_per_turn(ai._data, market, safe[0])
		for b in safe.slice(1):
			if Trade.gold_per_turn(ai._data, market, b) * 100.0 >= best * ai._p("trade_split_pct"):
				good.append(b)
	var i: int = 0
	for u in Trade.traders(ai._state, ai._data, ai.who, market.id):
		if Rares.is_rare(ai._data, ai._state.buildings.get(u.route)):
			continue
		var to: int = -1 if i % good.size() == 0 else good[i % good.size()].id
		if u.route != to:
			ai._s.set_trader_route([u.id] as Array[int], to, ai.who)
		i += 1


## Intercambia en el Mercado hasta `exchange_lots` lotes por turno: compra con el oro que sobra lo que le falta para lo que ahorra (edad, centro urbano) o
## para no quedarse a cero (`exchange_floor`), y si lo que falta es oro vende de lo que más le sobra (`exchange_keep` se lo queda). Nunca paga
## ni cobra con el precio a más de `exchange_price_pct` del normal, salvo que venda lo que pasa de `exchange_over`, que no le sirve parado.
static func _exchange(ai: RivalAI) -> void:
	if ai._p("exchange_lots") <= 0 or Trade.markets(ai._state, ai._data, ai.who).is_empty():
		return
	for _i in ai._p("exchange_lots"):
		if not _exchange_one(ai):
			return


static func _exchange_one(ai: RivalAI) -> bool:
	var swing: int = ai._p("exchange_price_pct")
	var spare: Callable = func(type: String) -> int:
		return ai._stock(type) - ai._saved(type) - ai._p("exchange_keep")
	var lacks: Callable = func(type: String) -> int:
		return maxi(ai._saved(type), 0 if type == "stone" else ai._p("exchange_floor")) - ai._stock(type)
	var short: String = ""
	var extra: String = ""
	for type in Exchange.TYPES:
		if lacks.call(type) > 0 and _price_pct(ai, type) <= 100 + swing and (short == "" or lacks.call(type) > lacks.call(short)):
			short = type
		if spare.call(type) >= Exchange.lot(ai._data) and (extra == "" or spare.call(type) > spare.call(extra)):
			extra = type
	if short != "":
		var cost: int = Exchange.gold_for(ai._state, ai._data, ai.who, short, 1)
		if ai._stock("gold") - int(ai._reserved.get("gold", 0)) >= cost:
			return ai._s.exchange(short, 1, ai.who) == ""
	if extra == "":
		return false
	var needs_gold: bool = (short != "" or lacks.call("gold") > 0) and _price_pct(ai, extra) >= 100 - swing
	var piled: bool = ai._stock(extra) - int(ai._reserved.get(extra, 0)) >= ai._p("exchange_over") \
		and ai._stock("gold") < ai._p("exchange_over") and _price_pct(ai, extra) >= 50
	return (needs_gold or piled) and ai._s.exchange(extra, -1, ai.who) == ""


static func _price_pct(ai: RivalAI, type: String) -> int:
	return 100 * Exchange.price(ai._state, ai._data, ai.who, type) / Exchange.base(ai._data, type)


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
