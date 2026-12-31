class_name PendingOrders
extends RefCounted
## Lo que falta por ordenar antes de terminar el turno. Las tropas y los aldeanos sin órdenes lo impiden y se atienden de uno en uno. Un centro urbano parado solo se recuerda una vez por turno. Lee el estado, no lo cambia.

## Centros urbanos ya recordados este turno.
var _seen: Dictionary = {}
## En tiempo real, las tropas paradas no piden nada: se defienden solas. Solo cuentan los aldeanos.
var only_workers: bool = false
## Unidades por las que ya se ha pasado en esta vuelta.
var _visited: Dictionary = {}


func new_turn() -> void:
	_seen.clear()
	_visited.clear()


## ¿Pide órdenes? No, si tiene algo que hacer, se defiende a propósito, espera a que pase un peligro para volver a lo suyo (`HandWork`)
## o sigue pegándose con un enemigo vivo. Tampoco si ya se ha movido o ha pegado este
## turno, salvo un aldeano (`worker`): a ese aún le falta trabajo.
static func needs_orders(state: GameState, u: Unit, worker: bool = false) -> bool:
	if u.dead or u.guard or not u.is_idle() or not u.queue.is_empty() \
			or ((u.spent > 0 or u.acted != Unit.ACT_FREE) and not worker):
		return false
	var foe: Unit = state.units.get(u.attack_unit_id)
	return foe == null or foe.dead


## ¿Se ha movido `u`, aún no ha pegado y tiene a un enemigo a tiro? Las tropas no atacan solas: se recuerda.
static func can_strike(state: GameState, data: GameData, u: Unit) -> bool:
	if u.dead or u.guard or not u.is_idle() or u.spent == 0 or u.acted == Unit.ACT_STRUCK or u.attack <= 0 or not data.is_military(u.kind):
		return false
	var fog: Vision = state.vision_of(u.owner)
	return state.units.values().any(func(t: Unit) -> bool:
		return not t.dead and not state.allied(t.owner, u.owner) and data.can_target(u, t) and (fog == null or fog.is_visible(t.pos)) \
			and TurnResolver._cheb(u.pos, t.pos) <= data.unit_range(u))


## Unidades de `who` sin órdenes, cada una por su lado, por id.
static func groups(state: GameState, data: GameData, who: String) -> Array[Array]:
	var left: Array[Unit] = []
	for u: Unit in state.units.values():
		if u.owner == who and (needs_orders(state, u, data.can_work(u.kind)) or can_strike(state, data, u)) and not (data.can_work(u.kind) and state.sheltering.has(who)):
			left.append(u)
	left.sort_custom(func(a: Unit, b: Unit) -> bool: return a.id < b.id)
	var out: Array[Array] = []
	for u in left:
		out.append([u.id] as Array[int])
	return out


## Centros urbanos de `who` sin nada en cola que podrían entrenar algo ahora mismo y aún no se han recordado.
func idle_centers(state: GameState, data: GameData, who: String) -> Array[int]:
	var out: Array[int] = []
	for b: Building in state.buildings.values():
		if b.owner != who or b.kind != "town_center" or not b.complete or not b.queue.is_empty() or _seen.has(b.id):
			continue
		for kind: String in data.buildings[b.kind].get("produces", []):
			if data.available_to(kind, state.civ_of(who)) and Building.can_queue(state, data, b, kind, false) == "":
				out.append(b.id)
				break
	return out


func _asking(state: GameState, data: GameData, who: String) -> Array[Array]:
	var all: Array[Array] = groups(state, data, who)
	return all if not only_workers else all.filter(func(g: Array) -> bool: return data.can_work((state.units[g[0]] as Unit).kind))


## Rótulo de lo que falta; "" si se puede terminar el turno.
func text(state: GameState, data: GameData, who: String) -> String:
	var workers: int = 0
	var troops: int = 0
	for g in _asking(state, data, who):
		if data.can_work((state.units[g[0]] as Unit).kind):
			workers += g.size()
		else:
			troops += g.size()
	var parts: Array[String] = []
	if troops > 0:
		parts.append("%d tropa%s" % [troops, "" if troops == 1 else "s"])
	if workers > 0:
		parts.append("%d grupo%s de aldeanos" % [workers, "" if workers == 1 else "s"])
	if not parts.is_empty():
		return " y ".join(parts) + " sin órdenes"
	return "" if idle_centers(state, data, who).is_empty() else "Centro urbano parado"


## Lo siguiente que atender: {"units": ids}, {"building": id} (queda recordado) o {} si no falta nada. Desde lo que hay
## seleccionado (`current`) pasa a lo más cercano que no se haya visto en esta vuelta; vistas todas, empieza otra.
func next(state: GameState, data: GameData, who: String, current: Array[int]) -> Dictionary:
	var all: Array[Array] = _asking(state, data, who)
	if not all.is_empty():
		for id in current:
			_visited[id] = true
		var left: Array[Array] = all.filter(_unvisited)
		if left.is_empty():
			_visited.clear()
			for id in current:
				_visited[id] = true
			left = all.filter(_unvisited)
		if left.is_empty():
			left = all # solo queda lo que ya está seleccionado
		var ids: Array[int] = _nearest(state, left, current)
		for id in ids:
			_visited[id] = true
		return {"units": ids}
	var centers: Array[int] = idle_centers(state, data, who)
	if centers.is_empty():
		return {}
	_seen[centers[0]] = true
	return {"building": centers[0]}


func _unvisited(ids: Array) -> bool:
	return not ids.any(func(id: int) -> bool: return _visited.has(id))


## El grupo de `from` más cercano a lo seleccionado; a igual distancia, o sin nada seleccionado, el de menor id.
static func _nearest(state: GameState, from: Array[Array], current: Array[int]) -> Array[int]:
	var here: Unit = null if current.is_empty() else state.units.get(current[0])
	var best: Array[int] = from[0]
	if here == null:
		return best
	var best_distance: int = -1
	for ids: Array[int] in from:
		var d: Vector2i = ((state.units[ids[0]] as Unit).pos - here.pos).abs()
		var distance: int = maxi(d.x, d.y)
		if best_distance < 0 or distance < best_distance:
			best = ids
			best_distance = distance
	return best
