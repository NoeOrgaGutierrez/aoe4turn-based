class_name Conquest
extends RefCounted
## Conquistar centros urbanos: el que se queda sin vida pasa, al acabar el turno, a quien tenga tropas de tierra pegadas a él si no
## queda ninguna del dueño ni de sus aliados. Sin nadie al lado queda en ruinas, y se conquista en cuanto llegue alguien.


## Cambia de dueño los que toque. Quita de `events` el derrumbe de los conquistados este turno. Eventos: captured.
static func apply(state: GameState, data: GameData, events: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if not b.complete or not b.is_ruined() or not data.is_capturable(b.kind) or not b.inside.is_empty():
			continue
		var winner: String = _winner(state, data, b)
		if winner == "":
			continue
		var from: String = b.owner
		_hand_over(state, data, b, winner)
		for i in range(events.size() - 1, -1, -1):
			if events[i]["type"] == "ruined" and int(events[i]["building_id"]) == b.id:
				events.remove_at(i)
		out.append({"type": "captured", "building_id": b.id, "pos": b.origin, "kind": b.kind, "owner": winner, "from": from})
	return out


## Quien se lo queda: el que más tropas tiene pegadas (empate: por orden de plaza). "" si nadie o si aún lo defienden.
static func _winner(state: GameState, data: GameData, b: Building) -> String:
	var men: Dictionary = {}
	for u: Unit in state.units.values():
		if u.dead or u.flying or u.attack <= 0 or not data.is_military(u.kind) or not state.players.has(u.owner) or not b.is_adjacent(u.pos):
			continue
		if state.allied(u.owner, b.owner):
			return ""
		men[u.owner] = int(men.get(u.owner, 0)) + 1
	var best: String = ""
	for who in state.players:
		if int(men.get(who, 0)) > int(men.get(best, 0)):
			best = who
	return best


static func _hand_over(state: GameState, data: GameData, b: Building, who: String) -> void:
	state.lost_center[b.owner] = true
	b.owner = who
	b.queue.clear()
	b.waiting.clear()
	b.rally = {}
	b.repeat = false
	b.double = false
	b.relocate_remaining = 0
	b.relocate_target = Vector2i(-1, -1)
	b.relocate_paid = {}
	b.init_hp(data, state.mods_of(who, data))
	b.hp = maxi(b.max_hp * data.capture_hp_pct() / 100, 1)
	state.rebuild_occupancy()
