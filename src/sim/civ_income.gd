class_name CivIncome
extends RefCounted
## Ingresos por turno: el oro del territorio (`Territory`) y los propios de una civilización (`docs/diseño/civilizaciones.md`), todos descritos en `data/`:
## `tree_income` (cabaña de caza de los rus), `extract` (ovoo mongol) y `tax` (funcionario chino). Se cobran al terminar
## el turno, por id ascendente, para que el resultado sea siempre el mismo.


static func collect(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for owner in state.players:
		var base: Array[Building] = _own(state, owner)
		if not base.is_empty():
			_pay(state, out, owner, "gold", Territory.gold(state, data, owner), base[0].origin)
		var rares: Dictionary = Rares.income(state, data, owner)
		for id in rares:
			for type in rares[id]:
				_pay(state, out, owner, String(type), int(rares[id][type]), state.buildings[id].origin)
		var lodges: Dictionary = tree_gold(state, data, owner)
		for id in lodges:
			_pay(state, out, owner, "gold", int(lodges[id]), state.buildings[id].origin)
		var officials: Dictionary = tax_gold(state, data, owner)
		for id in officials:
			_pay(state, out, owner, "gold", int(officials[id]), state.units[id].pos)
		var relics: Dictionary = state.mods_of(owner, data).relics()
		for b in _own(state, owner):
			if not relics.is_empty() and b.kind == "town_center": # las reliquias se guardan en el centro urbano
				_pay(state, out, owner, "gold", int(relics["gold"]) * int(state.relics_held.get(owner, 0)), b.origin)
				relics = {}
			var rule: Dictionary = data.buildings[b.kind].get("extract", {})
			var vein: ResourceNode = null if rule.is_empty() else _vein(state, rule, b.origin, b.size)
			if vein == null:
				continue
			var amount: int = mini(int(rule["amount"]), vein.remaining)
			if not data.is_endless(vein.type, vein.kind):
				vein.remaining -= amount
			_pay(state, out, owner, vein.type, amount, b.origin)
			if vein.remaining <= 0:
				state.resources.erase(vein.id)
				state.rebuild_occupancy()
				out.append({"type": "depleted", "resource_id": vein.id, "resource_type": vein.type, "pos": vein.pos})
	return out


## Oro por turno de cada cabaña de caza de `owner` (id -> oro). Un árbol cuenta solo para la primera que lo alcanza.
static func tree_gold(state: GameState, data: GameData, owner: String) -> Dictionary:
	var out: Dictionary = {}
	var used: Dictionary = {}
	for b in _own(state, owner):
		var rule: Dictionary = data.buildings[b.kind].get("tree_income", {})
		if rule.is_empty():
			continue
		var trees: int = 0
		for r: ResourceNode in state.resources.values():
			if r.type == "wood" and not used.has(r.id) and _distance(r.pos, b.origin, b.size) <= int(rule["radius"]):
				used[r.id] = true
				trees += 1
		out[b.id] = mini(trees / int(rule["per_trees"]), int(rule["max"]))
	return out


## Oro por turno de cada funcionario de `owner` (id -> oro). Cada edificio terminado paga solo al primero que lo alcanza;
## murallas y puertas no pagan.
static func tax_gold(state: GameState, data: GameData, owner: String) -> Dictionary:
	var out: Dictionary = {}
	var taxed: Dictionary = {}
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		var rule: Dictionary = data.units.get(u.kind, {}).get("tax", {})
		if u.owner != owner or u.dead or rule.is_empty():
			continue
		var payers: int = 0
		for b in _own(state, owner):
			if payers < int(rule["max"]) and b.barrier == "" and not taxed.has(b.id) \
					and _distance(u.pos, b.origin, b.size) <= int(rule["radius"]):
				taxed[b.id] = true
				payers += 1
		out[id] = payers * int(rule["gold"])
	return out


## true si `kind` no extrae nada o hay una veta suya al alcance de `origin`.
static func has_vein(state: GameState, data: GameData, kind: String, origin: Vector2i) -> bool:
	var rule: Dictionary = data.buildings.get(kind, {}).get("extract", {})
	return rule.is_empty() or _vein(state, rule, origin, data.building_size(kind)) != null


## Veta más cercana (desempate: menor id) del tipo y a la distancia de `rule`.
static func _vein(state: GameState, rule: Dictionary, origin: Vector2i, size: Vector2i) -> ResourceNode:
	var best: ResourceNode = null
	var best_d: int = int(rule["radius"]) + 1
	for r: ResourceNode in state.resources.values():
		if r.type != String(rule["type"]) or r.remaining <= 0:
			continue
		var d: int = _distance(r.pos, origin, size)
		if d < best_d or (best != null and d == best_d and r.id < best.id):
			best = r
			best_d = d
	return best


## Edificios terminados y en pie de `owner`, por id ascendente.
static func _own(state: GameState, owner: String) -> Array[Building]:
	var out: Array[Building] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.owner == owner and b.complete and not b.is_ruined() and b.relocate_remaining <= 0:
			out.append(b)
	return out


## Distancia de Chebyshev de una casilla a una huella (0 dentro).
static func _distance(p: Vector2i, origin: Vector2i, size: Vector2i) -> int:
	var dx: int = maxi(maxi(origin.x - p.x, p.x - (origin.x + size.x - 1)), 0)
	var dy: int = maxi(maxi(origin.y - p.y, p.y - (origin.y + size.y - 1)), 0)
	return maxi(dx, dy)


static func _pay(state: GameState, out: Array[Dictionary], owner: String, resource: String, amount: int,
		pos: Vector2i) -> void:
	if amount <= 0:
		return
	var stocks: Dictionary = state.stocks_of(owner)
	stocks[resource] = int(stocks.get(resource, 0)) + amount
	out.append({"type": "income", "owner": owner, "resource_type": resource, "amount": amount, "pos": pos})
