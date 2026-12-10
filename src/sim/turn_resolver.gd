class_name TurnResolver
extends RefCounted
## Resolución determinista del turno (research.md, Resolución de turno simultánea).
## No usa azar: el resultado depende solo del estado y de las órdenes.
## US2: movimiento. La recolección se añade en US3.


## Resuelve un turno sobre `state`, lo avanza (+1) y devuelve los eventos para animar.
static func resolve(state: GameState) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var occupied: Dictionary = {}
	for u: Unit in state.units.values():
		occupied[u.pos] = u.id
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var ev: Dictionary = _move_unit(state, state.units[id], occupied)
		if not ev.is_empty():
			events.append(ev)
	state.turn += 1
	return events


static func _move_unit(state: GameState, u: Unit, occupied: Dictionary) -> Dictionary:
	var o: Order = u.order
	if o == null or not o.is_active() or o.type != Order.TYPE_MOVE:
		return {}
	var map: GameMap = state.map
	o.status = Order.STATUS_IN_PROGRESS
	u.state = Unit.State.MOVING_TO_TARGET
	var start: Vector2i = u.pos
	var traveled: Array[Vector2i] = []
	var steps: int = u.move_per_turn
	var replans: int = 0
	while steps > 0 and u.pos != o.target_pos:
		# Destino ocupado por otra unidad: se redirige a la casilla libre más cercana.
		if occupied.has(o.target_pos) and int(occupied[o.target_pos]) != u.id:
			var t: Vector2i = Pathfinder.nearest_free(map, o.target_pos, occupied)
			if t == Pathfinder.NO_CELL:
				_cancel(u)
				break
			o.target_pos = t
			u.path.clear()
			continue
		if u.path.is_empty():
			u.path = Pathfinder.find_path(map, u.pos, o.target_pos)
			if u.path.is_empty():
				_cancel(u)
				break
		var next: Vector2i = u.path[0]
		if occupied.has(next):
			# Casilla del camino ocupada: se busca un rodeo; si no lo hay, espera.
			if replans >= 2:
				break
			replans += 1
			var blocked: Dictionary = occupied.duplicate()
			blocked.erase(u.pos)
			var detour: Array[Vector2i] = Pathfinder.find_path(map, u.pos, o.target_pos, blocked)
			if detour.is_empty():
				break
			u.path = detour
			continue
		occupied.erase(u.pos)
		u.pos = next
		occupied[u.pos] = u.id
		u.path.remove_at(0)
		traveled.append(next)
		steps -= 1
	if u.order != null and o.is_active() and u.pos == o.target_pos:
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
	if traveled.is_empty():
		return {}
	return {"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled}


static func _cancel(u: Unit) -> void:
	u.order.status = Order.STATUS_CANCELLED
	u.path.clear()
	u.state = Unit.State.IDLE
