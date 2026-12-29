class_name WallBuilder
extends RefCounted
## Línea de muralla con un arrastre (#227): las casillas de la línea (para que la UI las dibuje mientras se arrastra) y
## la colocación de todas las obras con una sola orden. Cada tramo es un edificio 1×1 normal (`wall`).

const WALL_KIND := "wall"
## Largo máximo de una línea (casillas).
const MAX_LENGTH := 40


## Casillas de la línea de `desde` a `hasta`, en orden, sin huecos: recta (horizontal o vertical) o diagonal de 45°.
## Si el arrastre no cae en una de las 8 direcciones se ajusta a la más cercana (eje si un lado es el doble que el otro
## o más; si no, diagonal con el promedio de los dos lados). Siempre incluye `desde`; como mucho `MAX_LENGTH` casillas.
static func line(desde: Vector2i, hasta: Vector2i) -> Array[Vector2i]:
	var d: Vector2i = hasta - desde
	var ax: int = absi(d.x)
	var ay: int = absi(d.y)
	var step := Vector2i(signi(d.x), signi(d.y))
	var count: int = 0
	if ax >= 2 * ay:
		step.y = 0
		count = ax
	elif ay >= 2 * ax:
		step.x = 0
		count = ay
	else:
		count = (ax + ay + 1) / 2
	var out: Array[Vector2i] = []
	for i in mini(count + 1, MAX_LENGTH):
		out.append(desde + step * i)
	return out


## Qué pasaría con la línea, sin cambiar nada: `cells` (la línea), `reasons` (por casilla: "" si se puede levantar o el
## motivo de `Building.can_build`; "no_resources" desde la casilla en la que no alcanzan los recursos) y `cost` (lo que
## costarían las casillas válidas).
static func preview(state: GameState, data: GameData, builder_id: int, desde: Vector2i, hasta: Vector2i) -> Dictionary:
	var cells: Array[Vector2i] = line(desde, hasta)
	var reasons: Array[String] = []
	var cost: Dictionary = {}
	if not state.units.has(builder_id):
		for _c in cells:
			reasons.append("not_buildable")
		return {"cells": cells, "reasons": reasons, "cost": cost}
	var stocks: Dictionary = state.stocks_of(state.units[builder_id].owner)
	var each: Dictionary = data.building_cost(WALL_KIND)
	for c in cells:
		var reason: String = Building.can_build(state, data, builder_id, WALL_KIND, c)
		if reason == "":
			for t in each:
				if int(stocks.get(t, 0)) < int(cost.get(t, 0)) + int(each[t]):
					reason = "no_resources"
		if reason == "":
			for t in each:
				cost[t] = int(cost.get(t, 0)) + int(each[t])
		reasons.append(reason)
	return {"cells": cells, "reasons": reasons, "cost": cost}


## Coloca las obras de la línea (paga cada tramo) y reparte a los constructores `ids` (aldeanos propios, en orden de id)
## a lo largo de ella; al acabar un tramo, cada uno pasa solo al siguiente por hacer (`Defensas.chain_builders`).
## Una casilla que no se puede levantar (árbol, edificio, sin explorar...) se salta; si faltan recursos se detiene.
## Devuelve `{"ok", "reason", "building_ids", "skipped"}`: `ok` si se creó al menos un tramo (entonces `reason` es "");
## `skipped` son las casillas de la línea sin obra.
static func place_line(state: GameState, data: GameData, ids: Array[int], desde: Vector2i, hasta: Vector2i,
		resolving: bool = false) -> Dictionary:
	var sites: Array[int] = []
	var skipped: Array[Vector2i] = []
	var first_reason: String = ""
	var cells: Array[Vector2i] = line(desde, hasta)
	for i in cells.size():
		var reason: String = Building.can_build(state, data, ids[0], WALL_KIND, cells[i], resolving)
		if reason == "":
			var site: Building = Building.place_site(state, data, ids[0], WALL_KIND, cells[i], resolving)
			sites.append(site.id)
			continue
		if first_reason == "":
			first_reason = reason
		if reason == "no_resources" or reason == "resolving":
			skipped.append_array(cells.slice(i))
			break
		skipped.append(cells[i])
	if sites.is_empty():
		return {"ok": false, "reason": first_reason if first_reason != "" else "not_buildable",
			"building_ids": sites, "skipped": skipped}
	# Los constructores se reparten por la línea (el primero en su inicio, el último hacia su final).
	for k in ids.size():
		var unit: Unit = state.units[ids[k]]
		var site: Building = state.buildings[sites[(k * sites.size() / ids.size()) % sites.size()]]
		var order := Order.new()
		order.type = Order.TYPE_BUILD
		order.target_building_id = site.id
		order.target_pos = site.origin
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
	return {"ok": true, "reason": "", "building_ids": sites, "skipped": skipped}
