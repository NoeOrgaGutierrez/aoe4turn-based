class_name PendingOrders
extends RefCounted
## Lo que falta por ordenar antes de terminar el turno. Las tropas sin órdenes lo impiden y se atienden de una en una (un ejército,
## entero); también los aldeanos mal repartidos, que se arreglan con los números del panel: un recurso sin sitio conocido se baja
## (`WorkSplit.without_place`) y con alguien sin hacer nada se sube otro (`WorkSplit.idle`). Un centro urbano parado solo se recuerda una vez por turno. Lee el estado, no lo cambia.

## Centros urbanos ya recordados este turno.
var _seen: Dictionary = {}
## Unidades por las que ya se ha pasado en esta vuelta.
var _visited: Dictionary = {}


func new_turn() -> void:
	_seen.clear()
	_visited.clear()


## ¿Pide órdenes? No, si tiene algo que hacer, está de guardia o descansando o sigue pegándose con un enemigo vivo.
static func needs_orders(state: GameState, u: Unit) -> bool:
	if u.dead or u.guard != "" or not u.is_idle():
		return false
	var foe: Unit = state.units.get(u.attack_unit_id)
	return foe == null or foe.dead


## Unidades de `who` sin órdenes, cada una por su lado y cada ejército junto, por id de la primera.
static func groups(state: GameState, data: GameData, who: String) -> Array[Array]:
	var left: Array[Unit] = []
	for u: Unit in state.units.values():
		if u.owner == who and needs_orders(state, u) and not (data.can_work(u.kind) and state.work_split.has(who)):
			left.append(u)
	left.sort_custom(func(a: Unit, b: Unit) -> bool: return a.id < b.id)
	var out: Array[Array] = []
	var armies: Dictionary = {}
	for u in left:
		if u.army > 0 and armies.has(u.army):
			(armies[u.army] as Array[int]).append(u.id)
			continue
		var ids: Array[int] = [u.id]
		out.append(ids)
		if u.army > 0:
			armies[u.army] = ids
	return out


## Centros urbanos de `who` sin nada en cola que podrían entrenar algo ahora mismo y aún no se han recordado.
func idle_centers(state: GameState, data: GameData, who: String) -> Array[int]:
	var out: Array[int] = []
	if state.work_split.has(who):
		return out # los aldeanos los encarga el contador
	for b: Building in state.buildings.values():
		if b.owner != who or b.kind != "town_center" or not b.complete or not b.queue.is_empty() or _seen.has(b.id):
			continue
		for kind: String in data.buildings[b.kind].get("produces", []):
			if data.available_to(kind, state.civ_of(who)) and Building.can_queue(state, data, b, kind, false) == "":
				out.append(b.id)
				break
	return out


## Rótulo de lo que falta; "" si se puede terminar el turno.
func text(state: GameState, data: GameData, who: String) -> String:
	var workers: int = 0
	var troops: int = 0
	for g in groups(state, data, who):
		if data.can_work((state.units[g[0]] as Unit).kind):
			workers += g.size()
		else:
			troops += g.size()
	var parts: Array[String] = []
	if troops > 0:
		parts.append("%d tropa%s" % [troops, "" if troops == 1 else "s"])
	if workers > 0:
		parts.append("%d aldeano%s" % [workers, "" if workers == 1 else "s"])
	var out: Array[String] = []
	if not parts.is_empty():
		out.append(" y ".join(parts) + " sin órdenes")
	var no_place: String = _no_place(state, data, who)
	var idle: int = WorkSplit.idle(state, data, who).size() if no_place == "" else 0
	if no_place != "":
		out.append("Sin sitios de %s" % String(Hud.BAR_NAMES[no_place]).to_lower())
	if idle > 0:
		out.append("%d aldeano%s sin hacer nada" % [idle, "" if idle == 1 else "s"])
	if not out.is_empty():
		return " · ".join(out)
	return "" if idle_centers(state, data, who).is_empty() else "Centro urbano parado"


## Lo siguiente que atender: {"units": ids}, {"no_place": recurso}, {"villagers": ids} (no se seleccionan: solo se enseñan), {"building": id} (queda recordado) o {} si no falta nada. Desde lo que hay
## seleccionado (`current`) pasa a lo más cercano que no se haya visto en esta vuelta; vistas todas, empieza otra.
func next(state: GameState, data: GameData, who: String, current: Array[int]) -> Dictionary:
	var all: Array[Array] = groups(state, data, who)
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
	var no_place: String = _no_place(state, data, who)
	if no_place != "":
		return {"no_place": no_place}
	var idle: Array[int] = WorkSplit.idle(state, data, who)
	if not idle.is_empty():
		return {"villagers": idle}
	var centers: Array[int] = idle_centers(state, data, who)
	if centers.is_empty():
		return {}
	_seen[centers[0]] = true
	return {"building": centers[0]}


## Con un bosque o una mina llenos, solo cuenta si alguien se ha quedado parado: los demás ya ayudan en otra cosa.
static func _no_place(state: GameState, data: GameData, who: String) -> String:
	if not state.work_split.has(who) or state.sheltering.has(who):
		return ""
	var type: String = WorkSplit.without_place(state, data, who)
	return "" if data.has_posts(type) and WorkSplit.villagers(state, who).all(func(u: Unit) -> bool: return not u.is_idle()) else type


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
