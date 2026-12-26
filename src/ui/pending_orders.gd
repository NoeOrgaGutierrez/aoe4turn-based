class_name PendingOrders
extends RefCounted
## Lo que falta por ordenar antes de terminar el turno. Las tropas sin órdenes lo impiden (y los aldeanos, si no van solos), por grupos
## cercanos para ordenarlos a la vez; un centro urbano parado solo se recuerda una vez por turno. Lee el estado, no lo cambia.

## Casillas de distancia a las que otra unidad sin órdenes entra en el mismo grupo.
const GROUP_RADIUS := 5

## Centros urbanos ya recordados este turno.
var _seen: Dictionary = {}


func new_turn() -> void:
	_seen.clear()


## ¿Pide órdenes? No, si tiene algo que hacer, está de guardia o descansando, ya ha atacado o sigue pegándose con un enemigo vivo.
static func needs_orders(state: GameState, u: Unit) -> bool:
	if u.fallen_for(u.owner) or u.struck or u.guard != "" or not u.is_idle():
		return false
	var foe: Unit = state.units.get(u.attack_unit_id)
	return foe == null or foe.dead


## Unidades de `who` sin órdenes en grupos (cada ejército, aldeanos con aldeanos y tropas con tropas), por id de la primera.
static func groups(state: GameState, data: GameData, who: String) -> Array[Array]:
	var left: Array[Unit] = []
	for u: Unit in state.units.values():
		if u.owner == who and needs_orders(state, u) and not (data.can_work(u.kind) and state.work_split.has(who)):
			left.append(u)
	left.sort_custom(func(a: Unit, b: Unit) -> bool: return a.id < b.id)
	var out: Array[Array] = []
	while not left.is_empty():
		var first: Unit = left[0]
		var ids: Array[int] = []
		var rest: Array[Unit] = []
		for u in left:
			var d: Vector2i = (u.pos - first.pos).abs()
			var together: bool = u.army == first.army if u.army + first.army > 0 else maxi(d.x, d.y) <= GROUP_RADIUS
			if together and data.can_work(u.kind) == data.can_work(first.kind):
				ids.append(u.id)
			else:
				rest.append(u)
		out.append(ids)
		left = rest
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
	if not parts.is_empty():
		return " y ".join(parts) + " sin órdenes"
	return "" if idle_centers(state, data, who).is_empty() else "Centro urbano parado"


## Lo siguiente que atender: {"units": ids}, {"building": id} (queda recordado) o {} si no falta nada. Con `current`
## seleccionado, pasa al grupo de después, para poder recorrerlos todos.
func next(state: GameState, data: GameData, who: String, current: Array[int]) -> Dictionary:
	var all: Array[Array] = groups(state, data, who)
	if not all.is_empty():
		var at: int = -1
		for i in all.size():
			if not current.is_empty() and all[i].has(current[0]):
				at = i
		return {"units": all[(at + 1) % all.size()]}
	var centers: Array[int] = idle_centers(state, data, who)
	if centers.is_empty():
		return {}
	_seen[centers[0]] = true
	return {"building": centers[0]}
