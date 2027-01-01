class_name StaleOrders
extends RefCounted
## Órdenes guardadas de turnos anteriores que ya no se pueden hacer. Al llegar el turno de una persona se quitan y la unidad vuelve a
## pedir órdenes, en vez de quedarse esperando o perder el turno. La máquina decide de nuevo cada turno para cada tropa: no le hace falta.


## Repasa las órdenes de `who`. Devuelve las que ha quitado: `{unit_id, owner, pos, attack}` (`attack`: era un ataque).
static func review(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if state.ai.has(who):
		return out
	var plan: Dictionary = {} # `TurnResolver.preview_side`, solo si hay tropas con órdenes
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		if u.owner != who or u.dead:
			continue
		var works: bool = data.can_work(u.kind)
		u.queue = u.queue.filter(func(o: Order) -> bool: return not _gone(state, data, u, o))
		if u.is_idle():
			continue
		var attack: bool = u.order.type == Order.TYPE_ATTACK
		var lost: bool = _gone(state, data, u, u.order)
		if not lost and works and not attack:
			lost = _no_work(state, data, u)
		elif not lost and not works and u.order.type in [Order.TYPE_ATTACK, Order.TYPE_MOVE, Order.TYPE_HEAL]:
			if plan.is_empty():
				plan = TurnResolver.preview_side(state, data, who)
			lost = _out_of_reach(state, u, plan) if attack else plan["stuck"].has(id)
		if not lost:
			continue
		u.order.status = Order.STATUS_CANCELLED
		u.path.clear()
		u.state = Unit.State.IDLE
		if works and not u.queue.is_empty():
			continue # sigue con lo que tenía detrás (`HandWork`)
		u.queue.clear()
		out.append({"unit_id": id, "owner": who, "pos": u.pos, "attack": attack})
	return out


## ¿Ya no existe el objetivo de `o`, o es un enemigo al que ya no se ve?
static func _gone(state: GameState, data: GameData, u: Unit, o: Order) -> bool:
	var b: Building = state.buildings.get(o.target_building_id)
	match o.type:
		Order.TYPE_ATTACK:
			if o.target_unit_id < 0:
				return b == null or b.is_ruined() or state.allied(b.owner, u.owner)
			var foe: Unit = state.units.get(o.target_unit_id)
			if foe == null or foe.dead or state.allied(foe.owner, u.owner):
				return true
			var fog: Vision = state.vision_of(u.owner)
			return o == u.order and fog != null and not fog.is_visible(foe.pos) # los encolados, cuando les toque
		Order.TYPE_HEAL:
			return Healing.refusal(state, data, u, state.units.get(o.target_unit_id)) != ""
		Order.TYPE_BUILD:
			return b == null or b.complete
		Order.TYPE_FARM:
			return b == null or b.is_ruined() or not b.complete or not data.is_farm(b.kind)
	return false


## Un ataque ya no vale si el objetivo se ha movido y este turno no se le pega, o si la tropa ni puede acercarse. A uno lejano que sigue
## donde estaba se sigue yendo.
static func _out_of_reach(state: GameState, u: Unit, plan: Dictionary) -> bool:
	var o: Order = u.order
	var aim: int = plan["aims"].get(u.id, -1)
	if o.target_unit_id >= 0:
		var at: Vector2i = (state.units[o.target_unit_id] as Unit).pos
		if at != o.target_pos and aim != o.target_unit_id:
			return true
	elif (state.buildings[o.target_building_id] as Building).origin != o.target_pos:
		return true
	return aim < 0 and not plan["ends"].has(u.id)


## ¿Se ha quedado el grupo de aldeanos `u` sin poder llegar a su obra, su granja o su recurso?
static func _no_work(state: GameState, data: GameData, u: Unit) -> bool:
	var o: Order = u.order
	var reaches := func(c: Vector2i) -> bool:
		return c == u.pos or (state.map.is_walkable_for(c, u.owner) and Pathfinder.reaches(state.map, u.pos, c, u.owner))
	if o.type == Order.TYPE_BUILD:
		return not (state.buildings[o.target_building_id] as Building).adjacent_cells().any(reaches)
	if not HandWork.WORK.has(o.type):
		return false
	if u.carry_amount >= u.carry_capacity and u.carry_amount > 0:
		return false # con la carga llena y sin depósito espera a que haya uno: su recurso sigue ahí
	if o.type == Order.TYPE_FARM:
		return not (state.buildings[o.target_building_id] as Building).cells().any(reaches)
	var res: ResourceNode = state.resources.get(o.target_resource_id)
	if res != null:
		return not TurnResolver._free_neighbors(state.map, res.pos).any(reaches)
	return u.carry_amount == 0 and TurnResolver._next_resource(state, data, o, u.owner, u.pos) == null \
		and (o.resource_type != "food" or TurnResolver._nearest_free_farm(state, data, u) == null)
