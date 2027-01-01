class_name Rts
extends RefCounted
## Modo en tiempo real (`docs/diseño/tiempo_real.md`): la misma partida (edificios, tropas, eras, civilizaciones) sin turnos. El tiempo va
## en pulsos de una décima (`step`), siempre iguales: mismo estado y mismas órdenes en los mismos pulsos, mismo resultado, también en
## línea. Los números que la partida cuenta «por turno» valen aquí por `turn_ticks` pulsos (`data/rts.json`). El modo por turnos no pasa
## por aquí: `GameState.rts` solo existe en estas partidas. Combate y puntería, en `RtsCombat`.

const NONE := Pathfinder.NO_CELL
## Cada cuántos pulsos se repasan las colas de los edificios, los refugios y si alguien ha perdido.
const SLOW := 10
## Lo que responde `_go`: ha llegado, va de camino, espera o no hay por dónde.
enum { ARRIVED, GOING, WAITING, BLOCKED }

var tick: int = 0
## Unidad -> `RtsBody`.
var bodies: Dictionary = {}
## Edificio -> pulsos que lleva el turno de producción de ahora; obra -> milésimas de trabajo sueltas; torre -> pulso en que vuelve a tirar.
var produced: Dictionary = {}
var labour: Dictionary = {}
var reload: Dictionary = {}
## Aldeano de la máquina -> quien le ha pegado desde la última vez que ella repartió el trabajo.
var hurt_by: Dictionary = {}

## Lo demás se calcula en cada pulso.
var rules: Dictionary = {}
var state: GameState
var data: GameData
var combat: RtsCombat
var ids: Array = []
## Casillas guardadas en tierra y en el aire: casilla -> 1.
var ground: Dictionary = {}
var air: Dictionary = {}
var events: Array[Dictionary] = []
var paths_left: int = 0
var _saved: Array = []


static func start(for_data: GameData) -> Rts:
	var r := Rts.new()
	r.rules = for_data.rts
	return r


func to_dict() -> Dictionary:
	var list: Array = []
	for id in GameState._sorted_ids(state.units if state != null else {}):
		if bodies.has(id):
			list.append((bodies[id] as RtsBody).save(state.units[id]))
	return {"tick": tick, "bodies": list if state != null else _saved, "produced": _pairs(produced), "labour": _pairs(labour),
		"reload": _pairs(reload), "hurt_by": _pairs(hurt_by)}


static func from_dict(d: Dictionary, for_state: GameState, for_data: GameData) -> Rts:
	var r := Rts.start(for_data)
	r.tick = int(d["tick"])
	r.state = for_state
	r.data = for_data
	for one: Array in d["bodies"]:
		var u: Unit = for_state.units.get(int(one[0]))
		if u != null:
			r.bodies[u.id] = RtsBody.load_from(one, u)
	for name: String in ["produced", "labour", "reload", "hurt_by"]:
		for pair: Array in d.get(name, []):
			(r.get(name) as Dictionary)[int(pair[0])] = int(pair[1])
	return r


static func _pairs(d: Dictionary) -> Array:
	var keys: Array = d.keys()
	keys.sort()
	return keys.map(func(k: int) -> Array: return [k, d[k]])


func rule(key: String) -> int:
	return int(rules[key])


## Pulsos que dura el «turno» de los datos.
func turn_ticks() -> int:
	return rule("turn_ticks")


func seconds(ticks: float) -> float:
	return ticks / float(rules["ticks_per_second"])


## Pulsos que tarda `u` en andar una casilla (una diagonal, lo que mide).
func cell_ticks(u: Unit, diagonal: bool) -> int:
	var n: int = rule("cell_ticks")
	return maxi((n * 14 / 10 if diagonal else n) / maxi(u.move_per_turn, 1), rule("min_cell_ticks"))


## Dónde se ve a `u` ahora mismo, en casillas con decimales. `part`: lo que ha pasado del pulso siguiente (0 a 1).
func position_of(u: Unit, part: float = 0.0) -> Vector2:
	var b: RtsBody = bodies.get(u.id)
	if b == null or b.from == NONE or b.until <= b.start or b.at != u.pos:
		return Vector2(u.pos)
	return Vector2(b.from).lerp(Vector2(u.pos), clampf((tick + part - b.start) / float(b.until - b.start), 0.0, 1.0))


## ¿Está peleando `u`? Si va a por alguien, o si ha dado o recibido un golpe en los últimos `rest_ticks` pulsos.
func in_fight(u: Unit) -> bool:
	var b: RtsBody = bodies.get(u.id)
	if b == null:
		return false
	var soldier: bool = u.attack > 0 and data.is_military(u.kind)
	return (soldier and b.foe >= 0) or tick - (maxi(b.struck, b.hit) if soldier else b.struck) < rule("rest_ticks")


func is_walking(u: Unit) -> bool:
	var b: RtsBody = bodies.get(u.id)
	return b != null and (tick < b.until or not u.path.is_empty())


## Segundos que le faltan al encargo `index` de la cola de `b` (los de delante cuentan).
func seconds_left(b: Building, index: int = 0) -> float:
	var turns: int = 0
	for i in mini(index + 1, b.queue.size()):
		turns += maxi(int(b.queue[i]["remaining"]), 0)
	return maxf(seconds(turns * turn_ticks() - int(produced.get(b.id, 0))), 0.0)


## Lo que le falta a la obra `site` con los que trabajan ahora en ella, en turnos de los datos; 0 si no hay nadie.
func site_turns(site: Building) -> float:
	var men: int = 0
	for u: Unit in state.units.values() if state != null else []:
		if not u.dead and u.order != null and u.order.is_active() and u.order.type == Order.TYPE_BUILD \
				and u.order.target_building_id == site.id and site.is_adjacent(u.pos):
			men += u.figures()
	if men == 0:
		return 0.0
	return (site.effort - site.progress) * 1000.0 / (men * _work_permille()) * rule("work_ticks") / turn_ticks()


## Avanza un pulso y devuelve lo que ha pasado, con los mismos sucesos que `TurnResolver`.
func step(on: GameState, with: GameData) -> Array[Dictionary]:
	state = on
	data = with
	events = []
	if state.winner != "":
		return events
	tick += 1
	if combat == null:
		combat = RtsCombat.new(self)
	combat.begin()
	paths_left = rule("paths_per_tick")
	_claim_cells()
	for id: int in ids:
		var u: Unit = state.units.get(id)
		if u != null and not u.dead:
			_act(u, bodies[id])
	combat.towers()
	combat.land()
	if tick % 5 == 0:
		_shelters()
	if tick % SLOW == 0:
		_produce()
		_resume_work()
		if not state.treasures.is_empty():
			events.append_array(Treasures.collect(state))
	if tick % rule("work_ticks") == 0:
		events.append_array(HolySites.collect(state, data, (tick - 1) % turn_ticks() + 1, rule("work_ticks"), turn_ticks()))
	_see()
	if tick % turn_ticks() == 0:
		_close_turn()
	if not events.is_empty():
		TurnResolver._count_stats(state, events)
	_clear_dead()
	if tick % SLOW == 0:
		events.append_array(TurnResolver._check_victory(state, data))
	return events


# --- Casillas ---

## Pone al día quién hay y qué casilla guarda cada uno. Si dos tienen la misma, se la queda la de id menor.
func _claim_cells() -> void:
	ids = state.units.keys()
	ids.sort()
	ground.clear()
	air.clear()
	for id: int in ids:
		var u: Unit = state.units[id]
		var b: RtsBody = bodies.get(id)
		if b == null:
			b = RtsBody.new()
			b.claim = u.pos
			b.at = u.pos
			b.seen = null
			bodies[id] = b
		elif b.at != u.pos: # la han apartado de una obra
			b.at = u.pos
			b.from = u.pos
			b.until = tick
			b.claim = u.pos
			b.key = NONE
			u.path.clear()
		if b.claim == NONE:
			continue
		var taken: Dictionary = air if u.flying else ground
		if taken.has(b.claim):
			b.claim = NONE
		else:
			taken[b.claim] = 1
	if bodies.size() > ids.size():
		for id: int in bodies.keys():
			if not state.units.has(id):
				bodies.erase(id)


func cells_of(u: Unit) -> Dictionary:
	return air if u.flying else ground


## Suelta la casilla que guardaba `u`.
func release(u: Unit, b: RtsBody) -> void:
	if b.claim != NONE:
		cells_of(u).erase(b.claim)
		b.claim = NONE


## Guarda `cell` para `u` si está libre (o ya era suya).
func take(u: Unit, b: RtsBody, cell: Vector2i) -> bool:
	if b.claim == cell:
		return true
	var taken: Dictionary = cells_of(u)
	if taken.has(cell):
		return false
	release(u, b)
	taken[cell] = 1
	b.claim = cell
	return true


func is_free(u: Unit, b: RtsBody, cell: Vector2i) -> bool:
	return b.claim == cell or not cells_of(u).has(cell)


# --- Andar ---

## Da el paso siguiente de su ruta. false si ya no hay por dónde (hay que pensar otra).
func walk(u: Unit, b: RtsBody) -> bool:
	if u.path.is_empty():
		return false
	if not u.flying:
		if u.path_version != state.map.version:
			if not Pathfinder.path_is_clear(state.map, u.pos, u.path, u.owner):
				u.path.clear()
				return false
			u.path_version = state.map.version
		elif not state.map.is_walkable_for(u.path[0], u.owner):
			u.path.clear()
			return false
	var next: Vector2i = u.path.pop_front()
	b.from = u.pos
	b.start = tick
	b.until = tick + cell_ticks(u, next.x != u.pos.x and next.y != u.pos.y)
	b.at = next
	b.moved += 1
	u.pos = next
	if not state.treasures.is_empty():
		Treasures.claim(state, u.owner, [next] as Array[Vector2i])
	return true


## ¿Sigue yendo por la ruta que calculó para `key`? Entonces da un paso más.
func on_way(u: Unit, b: RtsBody, key: Vector2i, stay: bool) -> bool:
	return b.key == key and not u.path.is_empty() and (not stay or b.claim == u.path.back()) and walk(u, b)


## Va a la más cercana de `goals`. `stay`: se quedará en ella, así que tiene que estar libre y la guarda para sí.
func go(u: Unit, b: RtsBody, goals: Array[Vector2i], key: Vector2i, stay: bool) -> int:
	if goals.has(u.pos) and (not stay or take(u, b, u.pos)):
		u.path.clear()
		return ARRIVED
	if tick < b.think or paths_left <= 0:
		return WAITING
	paths_left -= 1
	release(u, b)
	u.path = TurnResolver._best_path(state, u.pos, goals, cells_of(u) if stay else {}, u.flying, u.owner)
	b.key = key
	if u.path.is_empty():
		b.think = tick + SLOW + u.id % 5
		take(u, b, u.pos)
		return BLOCKED
	u.path_version = state.map.version
	if stay:
		take(u, b, u.path.back())
	walk(u, b)
	return GOING


## Quieta en una casilla que sea suya: si la suya es de otra, se aparta a la más cercana. true si ya está en su sitio.
func settle(u: Unit, b: RtsBody) -> bool:
	if b.claim == u.pos or take_here(u, b):
		if not u.path.is_empty():
			u.path.clear()
		return true
	if on_way(u, b, b.claim, true):
		return false
	if paths_left <= 0:
		return false
	paths_left -= 1
	release(u, b)
	var cell: Vector2i = Flight.landing_cell(state.map, u.pos, air) if u.flying else Pathfinder.nearest_with_room(state.map, u.pos, ground, u.owner)
	if cell == NONE or cell == u.pos:
		take(u, b, u.pos)
		return true
	u.path = TurnResolver._route(state.map, u.pos, cell, u.flying, u.owner)
	u.path_version = state.map.version
	b.key = cell
	take(u, b, cell)
	walk(u, b)
	return false


## Se queda donde está si no va ya hacia otra casilla y esta se puede pisar.
func take_here(u: Unit, b: RtsBody) -> bool:
	return b.claim == NONE and (u.flying or state.map.is_walkable_for(u.pos, u.owner)) and take(u, b, u.pos)


# --- Lo que hace cada una ---

func _act(u: Unit, b: RtsBody) -> void:
	if tick < b.until:
		if u.attack > 0 and data.units[u.kind].get("shoots_moving", false):
			combat.shoot_on_the_move(u, b)
		return
	u.attack_unit_id = -1
	u.attack_building_id = -1
	u.defending = u.guard and u.is_idle()
	if b.seen != u.order: # orden nueva
		b.seen = u.order
		b.foe = -1
		b.foe_building = -1
		b.home = NONE
		b.key = NONE
		b.think = 0
		b.work = 0
		if u.order != null:
			b.razing = false
		if b.claim != u.pos:
			release(u, b)
	var o: Order = u.order
	if o == null or not o.is_active():
		_idle(u, b)
		return
	o.status = Order.STATUS_IN_PROGRESS
	u.guard = false
	match o.type:
		Order.TYPE_MOVE:
			if o.auto and combat.fights(u):
				combat.advance(u, b)
			elif not o.auto or not Healing.is_healer(data, u.kind) or not RtsHealing.tend(self, u, b):
				move(u, b)
		Order.TYPE_ATTACK:
			combat.attack(u, b)
		Order.TYPE_HEAL:
			RtsHealing.order(self, u, b)
		Order.TYPE_GATHER:
			_gather(u, b)
		Order.TYPE_FARM:
			_farm(u, b)
		Order.TYPE_BUILD:
			_build(u, b)
		Order.TYPE_SHELTER:
			_shelter(u, b)
		Order.TYPE_EXPLORE:
			_explore(u, b)
		Order.TYPE_TRADE:
			_trade(u, b)


func _idle(u: Unit, b: RtsBody) -> void:
	if not u.queue.is_empty() and not data.can_work(u.kind): # los aldeanos, en `_resume_work`
		TurnResolver._start_next(state, u)
		return
	if combat.fights(u):
		combat.idle(u, b)
	elif Healing.is_healer(data, u.kind):
		RtsHealing.idle(self, u, b)
	else:
		settle(u, b)


func done(u: Unit, b: RtsBody) -> void:
	u.order.status = Order.STATUS_COMPLETED
	u.path.clear()
	u.state = Unit.State.IDLE
	b.foe = -1
	b.foe_building = -1


## Camina a su destino, o a la casilla libre más cercana a él.
func move(u: Unit, b: RtsBody) -> void:
	var o: Order = u.order
	u.state = Unit.State.MOVING_TO_TARGET
	if on_way(u, b, o.target_pos, true):
		return
	if b.key == o.target_pos and u.pos == b.claim:
		done(u, b)
		return
	if paths_left <= 0 or tick < b.think:
		return
	paths_left -= 1
	release(u, b)
	var cell: Vector2i
	if u.flying:
		cell = Flight.landing_cell(state.map, o.target_pos, air)
	elif state.map.is_walkable_for(o.target_pos, u.owner):
		cell = Pathfinder.nearest_with_room(state.map, o.target_pos, ground, u.owner)
	else: # el destino, sin explorar al dar la orden, ha resultado estar ocupado
		cell = Pathfinder.nearest_free(state.map, o.target_pos, ground, u.owner)
	b.key = o.target_pos
	if cell == NONE or cell == u.pos:
		take(u, b, u.pos)
		done(u, b)
		return
	u.path = TurnResolver._route(state.map, u.pos, cell, u.flying, u.owner)
	u.path_version = state.map.version
	if u.path.is_empty():
		if o.auto and combat.break_wall(u, b, [cell] as Array[Vector2i]):
			return
		TurnResolver._cancel(u)
		return
	take(u, b, cell)
	walk(u, b)


# --- Aldeanos ---

## Parte de lo que rinde un turno que toca en cada golpe de trabajo, en milésimas.
func _work_permille() -> int:
	return rule("work_ticks") * 1000 / turn_ticks()


## ¿Toca ya el siguiente golpe de trabajo? El primero cuesta lo mismo que los demás.
func _works_now(b: RtsBody) -> bool:
	if b.work <= 0:
		b.work = tick + rule("work_ticks")
		return false
	if tick < b.work:
		return false
	b.work = tick + rule("work_ticks")
	return true


func _gather(u: Unit, b: RtsBody) -> void:
	var o: Order = u.order
	var res: ResourceNode = state.resources.get(o.target_resource_id)
	if res == null:
		if tick < b.think:
			return
		release(u, b)
		res = TurnResolver._next_resource(state, data, o, u.owner, u.pos, ground)
		b.work = 0
		if res == null and u.carry_amount == 0:
			var farm: Building = TurnResolver._nearest_free_farm(state, data, u) if o.resource_type == "food" else null
			if farm == null:
				done(u, b)
				return
			var next := Order.new()
			next.auto = o.auto
			next.type = Order.TYPE_FARM
			next.target_building_id = farm.id
			next.target_pos = farm.origin
			u.order = next
			return
	if u.carry_amount > 0 and (u.carry_amount >= u.carry_capacity or u.carry_type != o.resource_type or res == null):
		_bring_home(u, b)
		return
	u.state = Unit.State.GATHERING
	var key := Vector2i(-10, res.id)
	if on_way(u, b, key, true):
		b.work = 0
		return
	if not TurnResolver._touching(u.pos, res.pos) or not take(u, b, u.pos):
		b.work = 0
		if tick < b.think or paths_left <= 0:
			return
		release(u, b)
		if TurnResolver._crowded(state, res, ground):
			var other: ResourceNode = TurnResolver._next_resource(state, data, o, u.owner, u.pos, ground)
			if other == null:
				b.think = tick + SLOW * 2
				settle(u, b)
				return
			res = other
			key = Vector2i(-10, res.id)
		if go(u, b, TurnResolver._free_neighbors(state.map, res.pos), key, true) == BLOCKED:
			b.think = tick + SLOW * 3
		return
	if not _works_now(b):
		return
	var rate: int = int(u.gather_rate.get(res.type, 0)) * u.figures()
	if state.ai.has(u.owner):
		rate = _ai_rate(rate, u.owner)
	var amount: int = Progress.gather_amount(state, data, u.owner, res.type, rate, res.remaining,
		UnitTraits.gather_permille(state, data, u) * _work_permille() / 1000)
	if amount <= 0:
		return
	u.carry_type = res.type
	u.carry_amount += amount
	res.remaining -= amount
	events.append({"type": "gathered", "unit_id": u.id, "resource_id": res.id, "resource_type": res.type, "amount": amount, "pos": u.pos})
	if res.remaining <= 0:
		_exhaust(u, res)


## Lo que recoge un aldeano de la máquina, según su dificultad.
func _ai_rate(rate: int, who: String) -> int:
	return maxi(rate * int(rules["ai"][state.ai[who]]["gather_pct"]) / 100, 1)


func _exhaust(u: Unit, res: ResourceNode) -> void:
	state.resources.erase(res.id)
	TurnResolver._free_cell(state.map, res.pos)
	events.append({"type": "depleted", "resource_id": res.id, "resource_type": res.type, "pos": res.pos})
	var bounty: int = state.mods_of(u.owner, data).hunt_bounty(res.kind)
	if bounty > 0:
		var stocks: Dictionary = state.stocks_of(u.owner)
		stocks["gold"] = int(stocks.get("gold", 0)) + bounty
		state.hunt_points[u.owner] = int(state.hunt_points.get(u.owner, 0)) + bounty
		events.append({"type": "hunt_bounty", "owner": u.owner, "resource_id": res.id, "kind": res.kind, "amount": bounty,
			"resource_type": "gold", "pos": res.pos})


## Lleva la carga al depósito más cercano y la deja al llegar a su lado.
func _bring_home(u: Unit, b: RtsBody) -> void:
	u.state = Unit.State.RETURNING
	var key := Vector2i(-20, GameData.RESOURCE_TYPES.find(u.carry_type))
	if on_way(u, b, key, false):
		return
	var depots: Array[Building] = TurnResolver._depots(state, data, u.carry_type, u.owner)
	if not depots.any(func(d: Building) -> bool: return d.is_adjacent(u.pos)):
		if tick < b.think or paths_left <= 0:
			return
		var goals: Array[Vector2i] = []
		for d in depots:
			for c in d.adjacent_cells():
				if state.map.is_walkable_for(c, u.owner):
					goals.append(c)
		if go(u, b, goals, key, false) == BLOCKED:
			b.think = tick + SLOW * 3 # sin depósito: espera con su carga
		return
	var stocks: Dictionary = state.stocks_of(u.owner)
	stocks[u.carry_type] = int(stocks[u.carry_type]) + u.carry_amount
	events.append({"type": "deposited", "unit_id": u.id, "resource_type": u.carry_type, "amount": u.carry_amount, "pos": u.pos})
	u.carry_amount = 0
	u.carry_type = ""
	b.key = NONE
	b.work = 0


func _farm(u: Unit, b: RtsBody) -> void:
	var o: Order = u.order
	var farm: Building = state.buildings.get(o.target_building_id)
	if farm == null or not farm.complete or farm.is_ruined() or not data.is_farm(farm.kind):
		TurnResolver._cancel(u)
		return
	if u.carry_amount > 0 and (u.carry_amount >= u.carry_capacity or u.carry_type != "food"):
		_bring_home(u, b)
		return
	u.state = Unit.State.GATHERING
	var key := Vector2i(-11, farm.id)
	if on_way(u, b, key, true):
		return
	if not farm.occupies(u.pos) or not take(u, b, u.pos):
		b.work = 0
		if go(u, b, farm.cells(), key, true) == BLOCKED:
			b.think = tick + SLOW * 2
		return
	if not _works_now(b):
		return
	for id: int in ids:
		if id >= u.id:
			break
		var other: Unit = state.units.get(id)
		if other != null and other.owner == u.owner and other.order != null and other.order.is_active() and other.order.type == Order.TYPE_FARM \
				and other.order.target_building_id == farm.id:
			TurnResolver._cancel(u) # una granja solo la cultiva un grupo
			return
	var food: int = data.food_rate(farm.kind) * u.figures()
	if state.ai.has(u.owner):
		food = _ai_rate(food, u.owner)
	var amount: int = Progress.gather_amount(state, data, u.owner, "food", food, TurnResolver.NO_LIMIT,
		TurnResolver.farm_permille(state, data, farm) * UnitTraits.gather_permille(state, data, u) / 1000 * _work_permille() / 1000)
	if amount > 0:
		u.carry_type = "food"
		u.carry_amount += amount
		events.append({"type": "gathered", "unit_id": u.id, "resource_id": -1, "resource_type": "food", "amount": amount, "pos": u.pos})


func _walkable_beside(b: Building, who: String) -> Array[Vector2i]:
	return b.adjacent_cells().filter(func(c: Vector2i) -> bool: return state.map.is_walkable_for(c, who))


func _build(u: Unit, b: RtsBody) -> void:
	var site: Building = state.buildings.get(u.order.target_building_id)
	if site == null:
		TurnResolver._cancel(u)
		return
	if site.complete:
		done(u, b)
		return
	u.state = Unit.State.MOVING_TO_TARGET
	var key := Vector2i(-12, site.id)
	if on_way(u, b, key, true):
		b.work = 0
		return
	if not site.is_adjacent(u.pos) or not take(u, b, u.pos):
		b.work = 0
		go(u, b, _walkable_beside(site, u.owner), key, true)
		return
	if site.is_ruined() or not _works_now(b):
		return
	var sum: int = int(labour.get(site.id, 0)) + u.figures() * _work_permille()
	var before: int = site.progress
	site.progress = mini(site.progress + sum / 1000, site.effort)
	labour[site.id] = sum % 1000
	if site.repairing:
		Ruins.gain_hp(site, before)
	if site.progress >= site.effort:
		_finish(site)


## La obra `site` está acabada: lo mismo que al cerrar un turno (`TurnResolver._build`).
func _finish(site: Building) -> void:
	site.complete = true
	site.repairing = false
	labour.erase(site.id)
	var builders: Array[Unit] = []
	for id: int in ids:
		var u: Unit = state.units.get(id)
		if u != null and TurnResolver._builds(u, site):
			done(u, bodies[id])
			if data.can_work(u.kind):
				builders.append(u)
	TurnResolver._auto_work(state, data, site, builders.filter(func(u: Unit) -> bool:
		return u.queue.is_empty() or u.queue[0].type in HandWork.WORK))
	if site.barrier == "gate":
		state.rebuild_occupancy()
	Defensas.chain_builders(state, data, site, builders)
	events.append({"type": "built", "building_id": site.id, "kind": site.kind, "pos": site.origin})
	if site.monument_age > 0:
		events.append_array(Progress.finish_monument(state, data, site))


func _shelter(u: Unit, b: RtsBody) -> void:
	var place: Building = state.buildings.get(u.order.target_building_id)
	if place == null or place.is_ruined():
		TurnResolver._cancel(u)
		return
	u.state = Unit.State.MOVING_TO_TARGET
	var key := Vector2i(-13, place.id)
	if not on_way(u, b, key, false) and not place.is_adjacent(u.pos):
		go(u, b, _walkable_beside(place, u.owner), key, false)


func _shelters() -> void:
	var out: Array[Dictionary] = Refuge.leave(state, ground)
	for ev in out:
		var u: Unit = state.units[ev["unit_id"]]
		bodies.erase(u.id) # vuelve a empezar donde sale
	if not state.sheltering.is_empty():
		out.append_array(Refuge.enter(state, data, ground))
	events.append_array(out)


## Los aldeanos del jugador que se han quedado parados con algo pendiente siguen con ello.
func _resume_work() -> void:
	for who in state.active_players():
		if not HandWork.by_hand(state, who):
			continue
		if state.sheltering.has(who):
			HandWork.end_turn(state, data, who)
		elif WorkSplit.villagers(state, who).any(func(u: Unit) -> bool: return u.is_idle() and not u.queue.is_empty()):
			HandWork.resume(state, data, who)


# --- Exploradores y comerciantes ---

func _explore(u: Unit, b: RtsBody) -> void:
	var o: Order = u.order
	u.state = Unit.State.MOVING_TO_TARGET
	if on_way(u, b, o.target_pos, false):
		return
	if tick < b.think or paths_left <= 0:
		return
	paths_left = 0 # mirar todo el mapa cuesta: uno por pulso
	b.think = tick + 5
	var pick: Dictionary = ScoutExplorer.choose(state, data, u)
	if pick["kind"] == ScoutExplorer.KIND_NONE:
		done(u, b)
		return
	o.target_pos = pick["target"]
	if pick["kind"] == ScoutExplorer.KIND_HOME:
		o.type = Order.TYPE_MOVE
		return
	release(u, b)
	u.path = TurnResolver._route(state.map, u.pos, o.target_pos, u.flying, u.owner)
	u.path_version = state.map.version
	b.key = o.target_pos
	if not walk(u, b):
		b.think = tick + SLOW * 2


func _trade(u: Unit, b: RtsBody) -> void:
	var o: Order = u.order
	if on_way(u, b, Vector2i(-14, o.target_building_id), false) or tick < b.think:
		return
	events.append_array(Trade.step(state, data, u, {}, 0)) # sin andar: descarga, carga y dice adónde va
	var goal: Building = state.buildings.get(o.target_building_id)
	if not o.is_active() or goal == null or goal.is_adjacent(u.pos):
		b.think = tick + SLOW * 2
		settle(u, b)
		return
	if go(u, b, _walkable_beside(goal, u.owner), Vector2i(-14, goal.id), false) == BLOCKED:
		b.think = tick + SLOW * 3


# --- Edificios ---

## Avanza la cola de cada edificio: lo que en `data/` son turnos dura `turn_ticks` pulsos cada uno.
func _produce() -> void:
	for id: int in GameState._sorted_ids(state.buildings):
		var b: Building = state.buildings[id]
		if b.is_ruined() or b.relocate_remaining > 0 or not b.complete:
			continue
		if b.repeat != "":
			Building.queue_repeat(state, data, b)
		if b.queue.is_empty():
			produced.erase(id)
			b.ticked = 0.0
			continue
		var done_ticks: int = int(produced.get(id, 0)) + SLOW
		if done_ticks < turn_ticks():
			produced[id] = done_ticks
			b.ticked = done_ticks / float(turn_ticks())
			continue
		produced[id] = 0
		b.ticked = 0.0
		var steps: int = state.mods_of(b.owner, data).queue_steps(b.kind, state.turn)
		while steps > 0 and not b.queue.is_empty():
			steps -= 1
			var job: Dictionary = b.queue[0]
			job["remaining"] = maxi(int(job["remaining"]) - 1, 0)
			if int(job["remaining"]) > 0:
				continue
			if not job.has("unit_kind"):
				b.queue.remove_at(0)
				events.append_array(Progress.complete(state, data, b, job))
				continue
			if not TurnResolver._spawn_job(state, data, b, job, ground, events):
				produced[id] = turn_ticks() # sin sitio: lo intenta en cuanto pueda
				break
			Building.queue_repeat(state, data, b)


## Lo que la partida cuenta al acabar cada turno y no es de nadie en concreto.
func _close_turn() -> void:
	events.append_array(TurnResolver._relocate_buildings(state, data))
	events.append_array(TurnResolver._trade_route_income(state, data))
	events.append_array(MilitarySchool.advance(state, data, ground))
	events.append_array(UnitTraits.end_turn(state, data))
	events.append_array(CivIncome.collect(state, data))
	Exchange.recover(state, data)
	WorldProgression.apply(state, data)
	state.update_visions(data) # a la vez para todos: quien carga la partida aquí sigue igual que quien no la ha dejado
	state.turn += 1


## La niebla de cada jugador, por turnos para no hacerlas todas en el mismo pulso: la de las personas, el doble de a menudo.
func _see() -> void:
	if tick % turn_ticks() == 0:
		return # al cerrar el turno se hacen todas
	for i in state.players.size():
		var who: String = state.players[i]
		if (tick + i) % (SLOW if state.ai.has(who) else SLOW / 2) == 0 and not state.eliminated.has(who):
			var v: Vision = state.vision_of(who)
			if v != null:
				v.update(state, data)


func _clear_dead() -> void:
	for id: int in combat.fallen:
		state.units.erase(id)
		bodies.erase(id)
	combat.fallen.clear()


## Suma de control para la red: distinta si dos navegadores ya no juegan la misma partida. Solo enteros, y sin pasar a texto: se hace a menudo.
func checksum(state: GameState) -> int:
	var h: int = state.turn
	for id in GameState._sorted_ids(state.units):
		var u: Unit = state.units[id]
		for n: int in [u.id, u.pos.x, u.pos.y, u.hp, u.carry_amount, u.order.target_pos.x if u.order != null else -1]:
			h = (h * 31 + n) & 0xffffffff
	for id in GameState._sorted_ids(state.buildings):
		var b: Building = state.buildings[id]
		for n: int in [b.id, b.hp, b.progress, b.queue.size()]:
			h = (h * 31 + n) & 0xffffffff
	for who in state.players:
		for type: String in GameData.RESOURCE_TYPES:
			h = (h * 31 + int(state.stocks_by[who].get(type, 0))) & 0xffffffff
	return h
