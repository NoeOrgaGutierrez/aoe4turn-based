class_name Demolition
extends RefCounted
## Eliminar edificios propios terminados y en pie: desaparecen en el momento y dejan libre el terreno. No se devuelve su coste, pero
## sí lo que tuvieran encargado. Las obras se cancelan (`Building.cancel_site`) y las ruinas se quitan (`Ruins.clear`).


## Motivo por el que no se puede eliminar `b`: "" si se puede, o "resolving", "ruined", "in_progress", "relocating", "occupied"
## (aldeanos a salvo dentro), "last_center", "under_siege" (centro urbano con tropas enemigas a la vista y cerca).
static func can_demolish(state: GameState, data: GameData, b: Building, resolving: bool = false) -> String:
	if resolving:
		return "resolving"
	if b.is_ruined():
		return "ruined"
	if not b.complete:
		return "in_progress"
	if b.relocate_remaining > 0:
		return "relocating"
	if not b.inside.is_empty():
		return "occupied"
	if b.kind == "town_center" and not _has_other(state, b):
		return "last_center"
	if data.is_capturable(b.kind) and _under_siege(state, data, b):
		return "under_siege"
	return ""


## Elimina `b`. false si `can_demolish` lo rechaza.
static func demolish(state: GameState, data: GameData, b: Building, resolving: bool = false) -> bool:
	if can_demolish(state, data, b, resolving) != "":
		return false
	while not b.queue.is_empty():
		Building.cancel(state, b, b.queue.size() - 1)
	Trade.close(state, b)
	for u in WorkSplit.villagers(state, b.owner):
		if not u.is_idle() and u.order.type == Order.TYPE_FARM and u.order.target_building_id == b.id:
			WorkSplit._stop(u)
	state.buildings.erase(b.id)
	var vision: Vision = state.vision_of(b.owner)
	if vision != null:
		vision.seen_buildings.erase(b.id)
	state.rebuild_occupancy()
	Defensas.reset_paths(state)
	return true


## ¿Tiene su dueño otro edificio igual, terminado y en pie?
static func _has_other(state: GameState, b: Building) -> bool:
	for other: Building in state.buildings.values():
		if other.id != b.id and other.owner == b.owner and other.kind == b.kind and other.complete and not other.is_ruined():
			return true
	return false


## ¿Hay cerca tropas enemigas que su dueño ve? Así no se elimina un centro urbano para que no lo conquisten.
static func _under_siege(state: GameState, data: GameData, b: Building) -> bool:
	var vision: Vision = state.vision_of(b.owner)
	for u: Unit in state.units.values():
		if not u.dead and data.is_military(u.kind) and state.players.has(u.owner) and not state.allied(u.owner, b.owner) \
				and Defensas.footprint_distance(u.pos, b) <= data.demolish_enemy_radius() \
				and (vision == null or vision.is_visible(u.pos)):
			return true
	return false
