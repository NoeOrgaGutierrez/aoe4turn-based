class_name Conquest
extends RefCounted
## Conquistar centros urbanos: el que se queda sin vida pasa, al acabar el turno, a quien tenga tropas de tierra pegadas a él si no
## queda ninguna del dueño ni de sus aliados. Sin nadie al lado queda en ruinas, y se conquista en cuanto llegue alguien.
## Con él pasan los demás edificios de su ciudad (`city_of`), como en Rise of Nations.


## Cambia de dueño los que toque. Quita de `events` el derrumbe de los conquistados este turno. Eventos: captured, con los demás
## edificios que pasan en `city`.
static func apply(state: GameState, data: GameData, events: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		if not state.buildings.has(id):
			continue # una obra de la ciudad que acaba de caer
		var b: Building = state.buildings[id]
		if not b.complete or not b.is_ruined() or not data.is_capturable(b.kind) or not b.inside.is_empty():
			continue
		var winner: String = _winner(state, data, b)
		if winner == "":
			continue
		var from: String = b.owner
		var city: Array[int] = []
		for other in city_of(state, data, b):
			if _take(state, data, other, winner):
				city.append(other.id)
		_hand_over(state, data, b, winner)
		for i in range(events.size() - 1, -1, -1):
			if events[i]["type"] == "ruined" and int(events[i]["building_id"]) == b.id:
				events.remove_at(i)
		out.append({"type": "captured", "building_id": b.id, "pos": b.origin, "kind": b.kind, "owner": winner, "from": from, "city": city})
	return out


## Edificios que han cambiado de dueño en `events` -> quien los tenía.
static func owners_before(events: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for ev in events:
		if String(ev["type"]) == "captured":
			for id: int in [int(ev["building_id"])] + (ev["city"] as Array):
				out[id] = String(ev["from"])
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


## Los demás edificios de la ciudad del centro urbano `center`: los de su dueño a los que llega la frontera del centro y que no tienen
## más cerca otro centro urbano suyo (empate: el más antiguo). Cuentan las obras y las ruinas.
static func city_of(state: GameState, data: GameData, center: Building) -> Array[Building]:
	var centers: Array[Building] = []
	var others: Array[Building] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.owner != center.owner:
			continue
		if not data.is_capturable(b.kind):
			others.append(b)
		elif b.complete or b.id == center.id:
			centers.append(b)
	var reach: int = data.frontier_radius(center.kind, state.age_of(center.owner))
	var out: Array[Building] = []
	for b in others:
		var best: Building = center
		for c in centers:
			var closer: int = _gap(b, c) - _gap(b, best)
			if closer < 0 or (closer == 0 and c.id < best.id):
				best = c
		if best.id == center.id and _gap(b, center) <= reach:
			out.append(b)
	return out


## Casillas entre las huellas de dos edificios (pegados = 1).
static func _gap(a: Building, b: Building) -> int:
	var dx: int = maxi(maxi(b.origin.x - (a.origin.x + a.size.x - 1), a.origin.x - (b.origin.x + b.size.x - 1)), 0)
	var dy: int = maxi(maxi(b.origin.y - (a.origin.y + a.size.y - 1), a.origin.y - (b.origin.y + b.size.y - 1)), 0)
	return maxi(dx, dy)


## `b` pasa a `who` con la misma parte de su vida. Las obras no: se cancelan, y solo pasan las ruinas que se estaban reparando.
static func _take(state: GameState, data: GameData, b: Building, who: String) -> bool:
	if not b.complete and not b.is_ruined():
		Building.cancel_site(state, data, b.id)
		if not state.buildings.has(b.id):
			return false
	Trade.close(state, b) # lo que esperaba en un mercado vuelve a quien lo mandaba
	for u in WorkSplit.villagers(state, b.owner):
		if not u.is_idle() and u.order.type == Order.TYPE_FARM and u.order.target_building_id == b.id:
			WorkSplit._stop(u)
	var hp: int = b.hp
	var max_hp: int = maxi(b.max_hp, 1)
	_hand_over(state, data, b, who)
	b.hp = 0 if hp <= 0 else maxi(b.max_hp * hp / max_hp, 1)
	return true


static func _hand_over(state: GameState, data: GameData, b: Building, who: String) -> void:
	var from: String = b.owner
	if data.is_capturable(b.kind):
		state.lost_center[from] = true
	b.owner = who
	b.queue.clear()
	b.waiting.clear()
	b.rally = {}
	b.repeat = false
	b.double = false
	b.school_kind = ""
	b.school_turns = 0
	b.trade_route = -1
	b.relocate_remaining = 0
	b.relocate_target = Vector2i(-1, -1)
	b.relocate_paid = {}
	b.init_hp(data, state.mods_of(who, data))
	b.hp = maxi(b.max_hp * data.capture_hp_pct() / 100, 1)
	var vision: Vision = state.vision_of(from)
	if vision != null:
		vision._remember_building(b) # quien lo pierde lo sabe, aunque ya no lo vea
	state.rebuild_occupancy()
	Defensas.reset_paths(state) # las puertas se abren ahora a otro
