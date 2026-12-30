class_name SelectionRules
extends RefCounted
## Transformaciones puras de selección; las escenas solo deciden qué unidades están bajo el ratón o en pantalla.


static func toggle(selected: Array[int], affected: Array[int]) -> Array[int]:
	var result: Array[int] = selected.duplicate()
	for id in affected:
		if result.has(id):
			result.erase(id)
		else:
			result.append(id)
	result.sort()
	return result


static func added(selected: Array[int], more: Array[int]) -> Array[int]:
	var result: Array[int] = selected.duplicate()
	for id in more:
		if not result.has(id):
			result.append(id)
	result.sort()
	return result


## De lo que abarca un arrastre, las tropas si hay alguna: a los aldeanos se les coge aparte, para no llevárselos a la guerra.
static func troops_first(state: GameState, data: GameData, ids: Array[int]) -> Array[int]:
	var troops: Array[int] = ids.filter(func(id: int) -> bool: return not data.can_work(state.units[id].kind))
	return ids if troops.is_empty() else troops


## ¿Se dibuja hasta dónde llegan `ids`? Solo con una tropa o un explorador.
static func shows_reach(state: GameState, data: GameData, ids: Array[int], owner: String) -> bool:
	var u: Unit = state.units.get(ids[0]) if ids.size() == 1 else null
	return u != null and not u.dead and u.owner == owner and (data.is_military(u.kind) or data.can_explore(u.kind))


static func same_kind(state: GameState, visible_ids: Array[int], clicked_id: int, owner: String) -> Array[int]:
	var clicked: Unit = state.units.get(clicked_id)
	if clicked == null or clicked.owner != owner or clicked.dead:
		return []
	var result: Array[int] = []
	for id in visible_ids:
		var unit: Unit = state.units.get(id)
		if unit != null and unit.owner == owner and not unit.dead and unit.kind == clicked.kind:
			result.append(id)
	result.sort()
	return result
