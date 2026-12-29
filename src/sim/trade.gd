class_name Trade
extends RefCounted
## Mercado y rutas comerciales (`docs/diseño/comercio.md`). Los comerciantes (`trader` en `data/units.json`) van solos de su mercado al
## destino de su ruta, un puesto comercial neutral o el mercado de un aliado, y vuelven con oro: más cuanto más lejos. Los
## envíos a un aliado (`GameState.shipments`) viajan con ellos, y solo llegan si el comerciante llega. La resolución los planea sobre
## una copia: aquí no se cambia nunca un `Building`.


static func rules(data: GameData) -> Dictionary:
	return data.config.get("trade", {})


static func is_trader(data: GameData, kind: String) -> bool:
	return data.units.get(kind, {}).has("trader")


static func is_market(data: GameData, b: Building) -> bool:
	return bool(data.buildings.get(b.kind, {}).get("market", false))


## Puesto comercial neutral: ni se ataca ni se destruye.
static func is_post(data: GameData, b: Building) -> bool:
	return bool(data.buildings.get(b.kind, {}).get("trading_post", false))


static func _works(b: Building) -> bool:
	return b != null and b.complete and not b.is_ruined()


## Mercados terminados y en pie de `who`, por id.
static func markets(state: GameState, data: GameData, who: String) -> Array[Building]:
	var out: Array[Building] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.owner == who and is_market(data, b) and _works(b):
			out.append(b)
	return out


## Aliados de `who` que siguen en juego, por orden de plaza.
static func allies(state: GameState, who: String) -> Array[String]:
	return state.active_players().filter(func(o: String) -> bool: return o != who and state.allied(o, who))


## Destinos posibles de las rutas de `who`: los puestos comerciales que ha descubierto y los mercados de sus aliados, por id.
static func destinations(state: GameState, data: GameData, who: String) -> Array[Building]:
	var out: Array[Building] = []
	var fog: Vision = state.vision_of(who)
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if (is_post(data, b) and (fog == null or fog.knows_building(id))) \
				or (b.owner != who and state.allied(b.owner, who) and is_market(data, b) and _works(b)):
			out.append(b)
	return out


## Destino de los comerciantes de `market`: el elegido o, sin elegir o si ya no vale, el más cercano. null si no hay ninguno.
static func route_of(state: GameState, data: GameData, market: Building) -> Building:
	var best: Building = null
	for b in destinations(state, data, market.owner):
		if b.id == market.trade_route:
			return b
		if best == null or Building.gap(market, b) < Building.gap(market, best):
			best = b
	return best


## Destino de `u`, que sale de `market`: el suyo propio o, si no tiene o ya no vale, el de su mercado. null si no hay ninguno.
static func route_for(state: GameState, data: GameData, u: Unit, market: Building) -> Building:
	if u.route >= 0:
		for b in destinations(state, data, u.owner):
			if b.id == u.route:
				return b
	return route_of(state, data, market)


## Oro de un viaje de ida y vuelta entre dos edificios. Crece más que la distancia: una ruta larga renta más por turno.
static func gold_for(data: GameData, from: Building, to: Building) -> int:
	var d: int = Building.gap(from, to)
	return maxi(d * (d + int(rules(data)["base"])) / int(rules(data)["divisor"]), 1)


## Turnos de un viaje entre dos edificios, en línea recta.
static func trip_turns(data: GameData, from: Building, to: Building) -> int:
	return ceili(float(maxi(Building.gap(from, to) - 1, 1)) / float(data.move_per_turn("trader")))


## Oro por turno de un comerciante que va y viene entre dos edificios, contado en línea recta.
static func gold_per_turn(data: GameData, from: Building, to: Building) -> float:
	return float(gold_for(data, from, to)) / float(trip_turns(data, from, to) * 2)


## ¿Pasa la línea recta entre dos edificios por la frontera de un enemigo, según lo que conoce `who`?
static func crosses_enemy(state: GameState, data: GameData, who: String, from: Building, to: Building) -> bool:
	var borders: Frontier = Frontier.of(state, data, who)
	var a: Vector2i = from.origin + from.size / 2
	var b: Vector2i = to.origin + to.size / 2
	var steps: int = maxi(maxi(absi(b.x - a.x), absi(b.y - a.y)), 1)
	for i in steps + 1:
		if borders.hostile(state, who, Vector2i((Vector2(a).lerp(Vector2(b), float(i) / steps)).round())):
			return true
	return false


## ¿Está `p` a `radius` casillas o menos de la línea recta entre dos edificios?
static func near_route(from: Building, to: Building, p: Vector2i, radius: int) -> bool:
	var a := Vector2(from.origin + from.size / 2)
	var b := Vector2(to.origin + to.size / 2)
	return Geometry2D.get_closest_point_to_segment(Vector2(p), a, b).distance_to(Vector2(p)) <= radius


static func is_trading(u: Unit) -> bool:
	return u.order != null and u.order.is_active() and u.order.type == Order.TYPE_TRADE


## Qué hace `u` ahora: `{doing, goal, turns}`. `doing`: "out" (va a por oro), "deliver" (lleva un envío), "back" (vuelve al
## mercado), "wait" (espera en él), "settle" (va a un recurso raro), "settled" (instalado en él) u "off" (no comercia). `goal`: edificio al que va, o null. `turns`: lo que le falta, en línea recta.
static func trip_of(state: GameState, data: GameData, u: Unit) -> Dictionary:
	if not is_trading(u):
		return {"doing": "off", "goal": null, "turns": 0}
	var rare: Building = Rares.site_of(state, data, u)
	if rare != null:
		if rare.is_adjacent(u.pos):
			return {"doing": "settled", "goal": rare, "turns": 0}
		return {"doing": "settle", "goal": rare, "turns": ceili(float(maxi(_far(u.pos, rare) - 1, 0)) / float(maxi(u.move_per_turn, 1)))}
	var home: Building = home_of(state, data, u)
	var doing: String = "back"
	var goal: Building = home
	if u.cargo_to != "":
		var to: Building = state.buildings.get(u.order.target_building_id)
		doing = "deliver"
		goal = to if to != null and to.owner == u.cargo_to and _works(to) else delivery_of(state, data, u.cargo_to, u.pos)
	elif u.carry_amount == 0 and home != null:
		var aim: int = u.order.target_building_id
		var leaves: bool = aim < 0 and home.is_adjacent(u.pos)
		if not home.trade_paused and (leaves or (aim >= 0 and aim != home.id)):
			doing = "out"
			goal = route_for(state, data, u, home)
			for b in destinations(state, data, u.owner):
				if b.id == aim:
					goal = b
		if goal == null or (doing == "back" and home.is_adjacent(u.pos)):
			doing = "wait"
			goal = null
	if goal == null:
		return {"doing": "wait", "goal": null, "turns": 0}
	return {"doing": doing, "goal": goal, "turns": ceili(float(maxi(_far(u.pos, goal) - 1, 0)) / float(maxi(u.move_per_turn, 1)))}


## Los comerciantes de `who` que van de vacío toman ya el rumbo que les toca: a su destino o, con el comercio parado, a su mercado.
## Los que están en el mercado lo deciden al salir.
static func redirect(state: GameState, data: GameData, who: String) -> void:
	for u in traders(state, data, who):
		var home: Building = home_of(state, data, u)
		if Rares.site_of(state, data, u) != null and is_trading(u):
			u.order.target_building_id = u.route
			continue
		if home == null or not is_trading(u) or u.carry_amount > 0 or home.is_adjacent(u.pos):
			continue
		var to: Building = home if home.trade_paused else route_for(state, data, u, home)
		if to != null:
			u.order.target_building_id = to.id


## Dónde se le entrega a `ally` lo que sale de `from`: su mercado más cercano o, si no tiene, su centro urbano. null si no
## le queda ninguno.
static func delivery_of(state: GameState, data: GameData, ally: String, from: Vector2i) -> Building:
	var best: Building = null
	var ids: Array = state.buildings.keys()
	ids.sort()
	if state.eliminated.has(ally):
		return null
	for id in ids:
		var b: Building = state.buildings[id]
		if b.owner != ally or not _works(b) or not (is_market(data, b) or b.kind == "town_center"):
			continue
		if best == null or (is_market(data, b) and not is_market(data, best)) \
				or (is_market(data, b) == is_market(data, best) and _far(from, b) < _far(from, best)):
			best = b
	return best


static func _far(p: Vector2i, b: Building) -> int:
	return CivIncome._distance(p, b.origin, b.size)


## Comerciantes de `who` que salen de `market` (-1: todos los suyos).
static func traders(state: GameState, data: GameData, who: String, market: int = -1) -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		if u.owner == who and not u.dead and is_trader(data, u.kind) and (market < 0 or u.market == market):
			out.append(u)
	return out


# --- Envíos a un aliado ---

## Motivo por el que `who` no puede mandar `amount` de `type` a `ally` desde su mercado `market_id` ("" si puede).
static func can_send(state: GameState, data: GameData, who: String, market_id: int, ally: String, type: String,
		amount: int) -> String:
	var b: Building = state.buildings.get(market_id)
	if b == null or b.owner != who or not is_market(data, b) or not _works(b):
		return "no_market"
	if not allies(state, who).has(ally):
		return "not_ally"
	if not GameData.RESOURCE_TYPES.has(type) or amount <= 0:
		return "nothing"
	if int(state.stocks_of(who).get(type, 0)) < amount:
		return "no_resources"
	if delivery_of(state, data, ally, b.origin) == null:
		return "no_delivery"
	return ""


## Aparta los recursos en el mercado: salen de las reservas ya y viajan con los siguientes comerciantes.
static func send(state: GameState, market_id: int, ally: String, type: String, amount: int) -> void:
	var stocks: Dictionary = state.stocks_of((state.buildings[market_id] as Building).owner)
	stocks[type] = int(stocks[type]) - amount
	for s in state.shipments:
		if s["market"] == market_id and s["to"] == ally and s["type"] == type:
			s["amount"] = int(s["amount"]) + amount
			return
	state.shipments.append({"market": market_id, "to": ally, "type": type, "amount": amount})


## Devuelve a `who` lo que aún espera en su mercado para el envío `type` a `ally`. false si no había nada.
static func cancel(state: GameState, who: String, market_id: int, ally: String, type: String) -> bool:
	for s in state.shipments:
		if s["market"] == market_id and s["to"] == ally and s["type"] == type \
				and state.buildings.has(market_id) and (state.buildings[market_id] as Building).owner == who:
			_refund(state, who, s)
			return true
	return false


## El mercado `b` cae: lo que esperaba en él vuelve a las reservas de su dueño.
static func close(state: GameState, b: Building) -> void:
	for s: Dictionary in state.shipments.duplicate():
		if s["market"] == b.id:
			_refund(state, b.owner, s)


static func _refund(state: GameState, who: String, s: Dictionary) -> void:
	var stocks: Dictionary = state.stocks_of(who)
	stocks[s["type"]] = int(stocks.get(s["type"], 0)) + int(s["amount"])
	state.shipments.erase(s)


# --- Viaje ---

## Pone a `u` a comerciar, desde `market_id` (-1: su mercado de antes o el más cercano).
static func start(u: Unit, market_id: int = -1) -> void:
	if market_id >= 0:
		u.market = market_id
	var o := Order.new()
	o.type = Order.TYPE_TRADE
	u.order = o
	u.path.clear()
	u.state = Unit.State.MOVING_TO_TARGET


## Mercado del que sale `u`: el suyo o, si ha caído, el más cercano de su dueño. null si no queda ninguno.
static func home_of(state: GameState, data: GameData, u: Unit) -> Building:
	var best: Building = null
	for b in markets(state, data, u.owner):
		if b.id == u.market:
			return b
		if best == null or _far(u.pos, b) < _far(u.pos, best):
			best = b
	return best


## Turno de un comerciante: anda hacia donde va y, al llegar, descarga, carga y sigue con los pasos que le queden. Eventos:
## `moved`, `income` (el oro de la ruta) y `shipment` (lo que recibe un aliado).
static func step(state: GameState, data: GameData, u: Unit, occupied: Dictionary, steps: int) -> Array[Dictionary]:
	var rest: Array[Dictionary] = []
	var traveled: Array[Vector2i] = []
	var from: Vector2i = u.pos
	var o: Order = u.order
	o.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	for _i in 8:
		var home: Building = home_of(state, data, u)
		var goal: Building = _goal(state, data, u, home)
		if goal == null: # sin mercado al que volver: se queda donde está, con lo que lleve
			o.status = Order.STATUS_CANCELLED
			u.state = Unit.State.IDLE
			break
		o.target_building_id = goal.id
		o.target_pos = goal.origin
		if not goal.is_adjacent(u.pos):
			u.state = Unit.State.RETURNING if goal == home else Unit.State.MOVING_TO_TARGET
			steps -= TurnResolver._walk(state, u, goal.adjacent_cells(), occupied, steps, traveled)
			if not goal.is_adjacent(u.pos):
				break
		if Rares.is_rare(data, goal): # instalado: no se mueve de allí
			u.state = Unit.State.IDLE
			break
		if goal == home:
			_unload(state, u, rest)
			o.target_building_id = -1
			if not _load(state, data, u, home):
				u.state = Unit.State.IDLE # sin destino o con el comercio parado: espera en el mercado
				break
		else:
			_arrive(state, data, u, home, goal, rest)
	var out: Array[Dictionary] = []
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": from, "to": u.pos, "path": traveled})
	out.append_array(rest)
	return out


## Edificio al que va `u` ahora: quien recibe su envío, su recurso raro, el destino de su ruta o su mercado.
static func _goal(state: GameState, data: GameData, u: Unit, home: Building) -> Building:
	if u.cargo_to != "":
		var to: Building = state.buildings.get(u.order.target_building_id)
		if to != null and to.owner == u.cargo_to and _works(to) and not state.eliminated.has(u.cargo_to):
			return to
		to = delivery_of(state, data, u.cargo_to, u.pos)
		if to != null:
			return to
		u.cargo_to = "" # ya no hay a quién dárselo: lo trae de vuelta
	var rare: Building = Rares.site_of(state, data, u)
	if rare != null:
		return rare
	if u.carry_amount == 0 and u.order.target_building_id >= 0 and not (home != null and home.trade_paused):
		for b in destinations(state, data, u.owner):
			if b.id == u.order.target_building_id:
				return b
	return home


## Llegada al mercado propio: lo que traiga pasa a las reservas.
static func _unload(state: GameState, u: Unit, out: Array[Dictionary]) -> void:
	if u.carry_amount > 0:
		CivIncome._pay(state, out, u.owner, u.carry_type, u.carry_amount, u.pos)
	u.carry_amount = 0
	u.carry_type = ""


## Salida del mercado `home`: con el primer envío que espere en él o, si no hay, de vacío hacia el destino de la ruta. false si no hay
## adónde ir o el comercio está parado.
static func _load(state: GameState, data: GameData, u: Unit, home: Building) -> bool:
	u.market = home.id
	if Rares.site_of(state, data, u) != null:
		u.order.target_building_id = u.route
		return true
	if home.trade_paused:
		return false
	for s: Dictionary in state.shipments.duplicate():
		if s["market"] != home.id:
			continue
		var to: Building = delivery_of(state, data, s["to"], home.origin)
		if to == null:
			_refund(state, u.owner, s)
			continue
		u.carry_type = s["type"]
		u.carry_amount = mini(int(s["amount"]), int(data.units[u.kind]["trader"]["load"]))
		u.cargo_to = s["to"]
		u.order.target_building_id = to.id
		s["amount"] = int(s["amount"]) - u.carry_amount
		if int(s["amount"]) <= 0:
			state.shipments.erase(s)
		return true
	var route: Building = route_for(state, data, u, home)
	if route == null:
		return false
	u.order.target_building_id = route.id
	return true


## Llegada a `goal`: entrega el envío, si lo lleva, y carga el oro de la ruta si allí se comercia.
static func _arrive(state: GameState, data: GameData, u: Unit, home: Building, goal: Building, out: Array[Dictionary]) -> void:
	if u.cargo_to != "":
		var stocks: Dictionary = state.stocks_of(u.cargo_to)
		stocks[u.carry_type] = int(stocks.get(u.carry_type, 0)) + u.carry_amount
		out.append({"type": "shipment", "owner": u.owner, "to": u.cargo_to, "resource_type": u.carry_type,
			"amount": u.carry_amount, "pos": u.pos})
	u.cargo_to = ""
	u.carry_type = ""
	u.carry_amount = 0
	u.order.target_building_id = -1
	if home != null and (is_market(data, goal) or is_post(data, goal)):
		u.carry_type = "gold"
		u.carry_amount = gold_for(data, home, goal)


# --- Puestos comerciales del mapa ---

## Coloca los puestos en parejas espejadas, a media distancia de las bases, con un generador propio (no gasta números del `rng` del
## mapa). El anillo de alrededor queda libre: nunca cortan un paso. `reach`: casillas a las que se llega desde las bases.
static func place_posts(state: GameState, data: GameData, reach: PackedByteArray) -> void:
	var cfg: Dictionary = rules(data)
	var pairs: int = MapTypes.per_players(int(cfg.get("post_pairs", 0)), state.players.size())
	if pairs <= 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([state.seed, "trading_posts"])
	var side: int = mini(state.map.width, state.map.height)
	var size: Vector2i = data.building_size("trading_post")
	var starts: Array[Vector2i] = data.start_positions()
	var corners: Array[Vector2i] = []
	for attempt in 6000:
		if corners.size() >= pairs * 2:
			break
		# Si el terreno no deja, se va conformando con sitios más cerca de las bases y entre sí.
		var ease: float = 1.0 - 0.5 * float(attempt) / 6000.0
		var near: int = int(side * float(cfg["post_min_distance"]) * ease)
		var c := Vector2i(rng.randi_range(2, state.map.width - size.x - 2), rng.randi_range(2, state.map.height - size.y - 2))
		var m: Vector2i = MapGenerator.mirror(c + size - Vector2i.ONE, Vector2i(state.map.width, state.map.height))
		if MapGenerator._far_from(c, starts, near) and MapGenerator._far_from(m, starts, near) \
				and MapGenerator._far_from(c, corners + ([m] as Array[Vector2i]), near) and MapGenerator._far_from(m, corners, near) \
				and _clear(state, c, size, reach) and _clear(state, m, size, reach):
			corners.append_array([c, m])
	for c in corners:
		var b := Building.new()
		b.id = state.new_id()
		b.kind = "trading_post"
		b.owner = Unit.OWNER_NEUTRAL
		b.origin = c
		b.size = size
		b.init_hp(data)
		state.buildings[b.id] = b
	state.rebuild_occupancy()


static func _clear(state: GameState, origin: Vector2i, size: Vector2i, reach: PackedByteArray) -> bool:
	for y in range(origin.y - 1, origin.y + size.y + 1):
		for x in range(origin.x - 1, origin.x + size.x + 1):
			var p := Vector2i(x, y)
			if not state.map.in_bounds(p) or not state.map.is_walkable(p) or not state.map.is_buildable_ground(p) \
					or reach[y * state.map.width + x] != 1:
				return false
	return not state.units.values().any(func(u: Unit) -> bool: return _inside(u.pos, origin, size, 1)) \
		and not state.treasures.any(func(t: Dictionary) -> bool: return _inside(t["pos"], origin, size, 2)) \
		and not state.relics.any(func(r: Vector2i) -> bool: return _inside(r, origin, size, 4))


static func _inside(p: Vector2i, origin: Vector2i, size: Vector2i, margin: int) -> bool:
	return Rect2i(origin, size).grow(margin).has_point(p)
