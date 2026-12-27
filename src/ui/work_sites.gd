class_name WorkSites
extends RefCounted
## Dónde trabajan los aldeanos de cada recurso, para enseñarlo en el mapa al pulsar el recurso en el panel. Solo lee el estado.

## Los sitios a esta distancia o menos (casillas) del primero de su grupo se enseñan de una vez, sin mover la cámara.
const GROUP_RADIUS := 8


## Sitios de `type` con aldeanos de `who`: `[{cell, size, units}]`, `units` con los ids de quienes van o ya están allí.
static func of(state: GameState, who: String, type: String) -> Array[Dictionary]:
	var by_goal: Dictionary = {}
	for u in WorkSplit.villagers(state, who):
		if type == "" or WorkSplit.work_of(u) != type:
			continue
		var farm: bool = u.order.type == Order.TYPE_FARM
		var id: int = u.order.target_building_id if farm else u.order.target_resource_id
		if not (state.buildings if farm else state.resources).has(id):
			continue
		if not by_goal.has(id):
			by_goal[id] = {"cell": (state.buildings[id] as Building).origin if farm else (state.resources[id] as ResourceNode).pos,
				"size": (state.buildings[id] as Building).size if farm else Vector2i.ONE, "units": [] as Array[int]}
		by_goal[id]["units"].append(u.id)
	var out: Array[Dictionary] = []
	out.assign(by_goal.values())
	return out


## Los sitios juntados por zonas, la de más aldeanos primero: el centro de cada una, en casillas.
static func zones(sites: Array[Dictionary]) -> Array[Vector2i]:
	var groups: Array[Dictionary] = []
	for site in sites:
		var into: Dictionary = {}
		for g in groups:
			var d: Vector2i = (g["first"] - site["cell"] as Vector2i).abs()
			if maxi(d.x, d.y) <= GROUP_RADIUS:
				into = g
				break
		if into.is_empty():
			into = {"first": site["cell"], "sum": Vector2i.ZERO, "sites": 0, "units": 0, "n": groups.size()}
			groups.append(into)
		into["sum"] += site["cell"] + (site["size"] as Vector2i) / 2
		into["sites"] += 1
		into["units"] += (site["units"] as Array).size()
	groups.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["units"] > b["units"] if a["units"] != b["units"] else a["n"] < b["n"])
	var out: Array[Vector2i] = []
	for g in groups:
		out.append(g["sum"] / int(g["sites"]))
	return out


## Aldeanos de `who` que recogen el recurso `id` o van hacia él.
static func workers_at(state: GameState, who: String, id: int) -> int:
	return WorkSplit.villagers(state, who).filter(func(u: Unit) -> bool:
		return WorkSplit.work_of(u) != "" and u.order.type == Order.TYPE_GATHER and u.order.target_resource_id == id).size()
