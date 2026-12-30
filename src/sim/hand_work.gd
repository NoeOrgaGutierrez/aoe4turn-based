class_name HandWork
extends RefCounted
## Grupos de aldeanos que manda el jugador (la máquina usa `WorkSplit`). Cada uno sigue con lo que se le ordena hasta que se le ordena
## otra cosa, también con un enemigo al lado: apartarlo es cosa del jugador. Si lo deja un rato (una obra o ponerse a salvo), lo suyo
## espera en su cola (`Unit.queue`) y vuelve solo. Determinista y solo con lo que ve su dueño.

const WORK := [Order.TYPE_GATHER, Order.TYPE_FARM]


## ¿Lleva `who` a sus aldeanos a mano?
static func by_hand(state: GameState, who: String) -> bool:
	return who != Unit.OWNER_NEUTRAL and not state.work_split.has(who)


## Aldeano que toca mandar a una obra en `cell` si el jugador no ha elegido ninguno: el parado más cercano y, si no, el que recoge más
## cerca (-1 = no hay).
static func nearest(state: GameState, who: String, cell: Vector2i) -> int:
	var ids: Array[int] = WorkSplit.pick_builders(state, who, cell, 1)
	if not ids.is_empty():
		return ids[0]
	var busy: Array[Unit] = WorkSplit.villagers(state, who)
	return busy[0].id if not busy.is_empty() else -1


## Da a `u` la orden `o` en lugar de lo que hacía. Con `back`, al acabarla vuelve al recurso o la granja donde trabajaba.
static func give(u: Unit, o: Order, back: bool = false) -> void:
	var work: Order = work_order(u) if back else null
	u.queue.clear()
	if work != null:
		u.queue.append(work)
	u.order = o
	u.path.clear()
	u.state = Unit.State.MOVING_TO_TARGET


## Orden de trabajo de `u`: la que hace o la que tiene esperando al final (null = ninguna).
static func work_order(u: Unit) -> Order:
	if not u.is_idle() and WORK.has(u.order.type):
		return u.order
	return u.queue.back() if not u.queue.is_empty() and WORK.has((u.queue.back() as Order).type) else null


## El recurso más cercano a la obra `site` de los que se dejan en ella, si `u` puede llegar (null = no hay, o no es un depósito).
static func resource_beside(state: GameState, data: GameData, u: Unit, site: Building) -> ResourceNode:
	return TurnResolver._nearest_accepted(state, data, site, u) if data.auto_work(site.kind) == "gather" else null


## ¿Recoge ya `u` algo que se dejará en `site`, y a su alcance?
static func works_beside(state: GameState, data: GameData, u: Unit, site: Building) -> bool:
	return not u.is_idle() and u.order.type == Order.TYPE_GATHER and state.resources.has(u.order.target_resource_id) \
		and data.auto_work(site.kind) == "gather" and data.accepts_type(site.kind, u.order.resource_type) \
		and WorkSplit._gap(u.order.target_pos, site) <= data.auto_work_range(site.kind)


## Interrumpe lo que hace `u` para retomarlo después: pasa a ser lo primero de su cola. Con el reparto automático no hace falta.
static func pause(state: GameState, u: Unit) -> void:
	if by_hand(state, u.owner) and not u.is_idle() and not Refuge._going(u):
		u.queue.push_front(u.order)


## ¿Espera `u` a que pase un peligro para retomar lo primero de su cola? `foes`: `Flee.foes` de su dueño.
static func waits(state: GameState, u: Unit, foes: Array[Dictionary]) -> bool:
	if u.queue.is_empty() or foes.is_empty():
		return false
	var next: Order = u.queue[0]
	return (WORK.has(next.type) or next.type == Order.TYPE_BUILD) and Flee.margin(foes, next.target_pos) <= 0


## Los que se han quedado parados con algo pendiente siguen con ello, si no hay peligro.
static func resume(state: GameState, data: GameData, who: String) -> void:
	var foes: Array[Dictionary] = Flee.foes(state, data, who)
	for u in WorkSplit.villagers(state, who):
		if u.is_idle() and not u.queue.is_empty() and not waits(state, u, foes):
			TurnResolver._start_next(state, u)


## Grupos de `who` con un enemigo cerca que no van a ponerse a salvo: nadie los aparta por él.
static func in_danger(state: GameState, data: GameData, who: String) -> Array[Unit]:
	var foes: Array[Dictionary] = Flee.foes(state, data, who)
	return WorkSplit.villagers(state, who).filter(func(u: Unit) -> bool: return Flee.margin(foes, u.pos) <= 0 and not Refuge._going(u))


## Al acabar el turno: se ponen a salvo si se ha dado el aviso y, si no, siguen con lo suyo.
static func end_turn(state: GameState, data: GameData, who: String) -> void:
	var changed: Array[int] = []
	if state.sheltering.has(who):
		Refuge.assign(state, data, who, changed)
		if state.sheltering.has(who):
			return
	resume(state, data, who)


## Cuántos grupos hay y qué hacen: {total, food, wood, gold, stone, build, idle, waiting, inside, on_the_way}.
static func count(state: GameState, who: String) -> Dictionary:
	var inside: int = Refuge.count_inside(state, who)
	var out: Dictionary = {"total": inside, "food": 0, "wood": 0, "gold": 0, "stone": 0, "build": 0, "idle": 0,
		"waiting": 0, "inside": inside, "on_the_way": Refuge.on_the_way(state, who)}
	for u in WorkSplit.villagers(state, who):
		out["total"] += 1
		var type: String = WorkSplit.work_of(u)
		if type != "":
			out[type] += 1
		elif u.is_idle():
			out["idle" if u.queue.is_empty() else "waiting"] += 1
		elif u.order.type == Order.TYPE_BUILD:
			out["build"] += 1
	return out


## Grupos de `who` que recogen el recurso `id` o van hacia él.
static func workers_at(state: GameState, who: String, id: int) -> int:
	return WorkSplit.villagers(state, who).filter(func(u: Unit) -> bool:
		return WorkSplit.work_of(u) != "" and u.order.type == Order.TYPE_GATHER and u.order.target_resource_id == id).size()


## Grupos que trabajan en `type`, el siguiente a `current` primero (para ir pasando de uno a otro).
static func next_in(state: GameState, who: String, type: String, current: Array[int]) -> int:
	var ids: Array[int] = []
	for u in WorkSplit.villagers(state, who):
		if WorkSplit.work_of(u) == type:
			ids.append(u.id)
	if ids.is_empty():
		return -1
	var at: int = ids.find(current[0]) if current.size() == 1 else -1
	return ids[(at + 1) % ids.size()]
