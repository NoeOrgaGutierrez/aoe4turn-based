class_name TurnResolver
extends RefCounted
## Resolución determinista del turno (research.md, Resolución de turno simultánea).
## No usa azar: el resultado depende solo del estado y de las órdenes.
## Movimiento (US2) y recolección (US3): ir al recurso, extraer, volver al centro urbano,
## depositar y repetir. Se procesa por id ascendente; cada aldeano gasta hasta
## `move_per_turn` pasos y puede extraer una vez por turno.


## Unidades por casilla al terminar el turno (`tile_capacity` de `data/game_config.json`); se fija en `resolve`.
static var _capacity: int = 4


## Casilla sin hueco (con `_capacity` unidades o más). `occupied` es casilla -> nº de unidades.
static func _full(occupied: Dictionary, cell: Vector2i) -> bool:
	return int(occupied.get(cell, 0)) >= _capacity


## Como `_full` para la unidad `u`: un volador solo comparte una casilla no transitable con nadie (`Flight.is_full`).
static func _full_for(state: GameState, u: Unit, occupied: Dictionary, cell: Vector2i) -> bool:
	if u.flying:
		return Flight.is_full(state.map, occupied, cell, _capacity)
	return _full(occupied, cell)


## Cambia de casilla a una unidad en el recuento `occupied`.
static func _relocate(occupied: Dictionary, from: Vector2i, to: Vector2i) -> void:
	occupied[from] = int(occupied.get(from, 0)) - 1
	occupied[to] = int(occupied.get(to, 0)) + 1


## Resuelve un turno sobre `state`, lo avanza (+1) y devuelve los eventos para animar.
static func resolve(state: GameState, data: GameData) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state.winner != "":
		return events # partida acabada (#223): congelada
	_capacity = data.tile_capacity()
	_remove_dead(state)
	events.append_array(_apply_strikes(state))
	for u: Unit in state.units.values():
		u.steps_moved_this_turn = u.steps_used
		if u.guard == Unit.REST or not u.is_idle():
			u.guard = "" # el descanso dura un turno; la guardia, hasta que haya otra orden
	var occupied: Dictionary = {}
	for u: Unit in state.units.values():
		if not u.dead:
			occupied[u.pos] = int(occupied.get(u.pos, 0)) + 1
	_renew_pursuits(state)
	events.append_array(_move_phase(state, data, occupied, -1))
	for u: Unit in state.units.values():
		u.steps_used = 0
	events.append_array(_combat(state, data))
	for u: Unit in state.units.values():
		u.struck = false
		u.answered = false
	events.append_array(_build(state, data))
	events.append_array(_produce(state, data, occupied))
	events.append_array(_relocate_buildings(state, data))
	events.append_array(_trade_route_income(state, data))
	events.append_array(MilitarySchool.advance(state, data, occupied))
	events.append_array(UnitTraits.end_turn(state, data))
	events.append_array(CivIncome.collect(state, data))
	events.append_array(Treasures.collect(state))
	WorldProgression.apply(state, data)
	# Visión con las posiciones ya resueltas (spec 007, FR-003/FR-004/FR-007).
	state.update_visions(data)
	for who in state.work_split:
		WorkSplit.assign(state, data, who)
		WorkSplit.improve(state, data, who)
		WorkSplit.staff(state, data, who)
	_count_stats(state, events)
	state.turn += 1
	events.append_array(_check_victory(state))
	return events


## Suma a `state.stats` lo que cuentan los eventos del turno (#223): recogido, producido, perdido y matado.
static func _count_stats(state: GameState, events: Array[Dictionary]) -> void:
	for ev in events:
		match String(ev["type"]):
			"gathered":
				var u: Unit = state.units.get(int(ev["unit_id"]))
				if u != null and state.stats.has(u.owner):
					var g: Dictionary = state.stats[u.owner]["gathered"]
					var t: String = String(ev["resource_type"])
					g[t] = int(g.get(t, 0)) + int(ev["amount"])
			"income", "treasure":
				if state.stats.has(ev["owner"]):
					var earned: Dictionary = state.stats[ev["owner"]]["gathered"]
					var r: String = String(ev["resource_type"])
					earned[r] = int(earned.get(r, 0)) + int(ev["amount"])
			"spawned":
				var u: Unit = state.units.get(int(ev["unit_id"]))
				if u != null and state.stats.has(u.owner):
					state.stats[u.owner]["produced"] += 1
			"killed":
				var v: Unit = state.units.get(int(ev["victim_id"]))
				if v != null and state.stats.has(v.owner):
					state.stats[v.owner]["lost"] += 1
					var other: String = Unit.OWNER_RIVAL if v.owner == Unit.OWNER_PLAYER else Unit.OWNER_PLAYER
					state.stats[other]["killed"] += 1


## Eliminado (#223): sin centro urbano en pie (las ruinas no cuentan) y sin aldeanos vivos, aunque queden soldados.
static func is_eliminated(state: GameState, owner: String) -> bool:
	for b: Building in state.buildings.values():
		if b.owner == owner and b.kind == "town_center" and not b.is_ruined():
			return false
	for u: Unit in state.units.values():
		if u.owner == owner and u.kind == "villager" and not u.dead:
			return false
	return true


## true si es una partida de dos jugadores: cada uno tiene o tuvo un centro urbano (también en ruinas). Los estados
## armados a mano para probar otras reglas no la tienen, y así no acaban sin querer.
static func _is_duel(state: GameState) -> bool:
	var seen: Dictionary = {}
	for b: Building in state.buildings.values():
		if b.kind == "town_center":
			seen[b.owner] = true
	return seen.has(Unit.OWNER_PLAYER) and seen.has(Unit.OWNER_RIVAL)


## Comprobación de victoria al final del turno (#223). Evento game_over si la partida acaba.
static func _check_victory(state: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _is_duel(state):
		return out
	var me: bool = is_eliminated(state, Unit.OWNER_PLAYER)
	var rv: bool = is_eliminated(state, Unit.OWNER_RIVAL)
	if not me and not rv:
		return out
	state.winner = "draw" if me and rv else (Unit.OWNER_RIVAL if me else Unit.OWNER_PLAYER)
	out.append({"type": "game_over", "winner": state.winner})
	return out


## Quita del estado las unidades que ya completaron su animación de muerte en el turno anterior.
static func _remove_dead(state: GameState) -> void:
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = state.units[id]
		u.attack_unit_id = -1
		u.attack_building_id = -1
		if u.dead:
			state.units.erase(id)


## Distancia de Chebyshev entre dos casillas.
static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## ¿Está `to` al alcance cuerpo a cuerpo de `from` (misma casilla o una de las 8 vecinas)?
static func _unit_reach(from: Vector2i, to: Vector2i) -> bool:
	return _cheb(from, to) <= 1


## Distancia euclídea² de una casilla a la huella de un edificio (como la visión).
static func _dist2_to_building(p: Vector2i, b: Building) -> int:
	var dx: int = maxi(maxi(b.origin.x - p.x, 0), p.x - (b.origin.x + b.size.x - 1))
	var dy: int = maxi(maxi(b.origin.y - p.y, 0), p.y - (b.origin.y + b.size.y - 1))
	return dx * dx + dy * dy


## Casilla de la huella de `b` más cercana a `p`.
static func _nearest_cell(p: Vector2i, b: Building) -> Vector2i:
	return Vector2i(clampi(p.x, b.origin.x, b.origin.x + b.size.x - 1), clampi(p.y, b.origin.y, b.origin.y + b.size.y - 1))


## Posiciones con las que se calcula la visión para atacar a distancia en un paso (#243): id -> casilla del final del
## paso anterior. Vacío = las posiciones actuales (paso 0, que son las del inicio del turno, y fuera de la resolución).
static var _sight_pos: Dictionary = {}


## ¿Ve el bando `owner` la casilla `cell`? Alguna unidad viva o edificio suyo la tiene dentro de su visión, con las
## posiciones de `_sight_pos` (en los pasos 1..N, las del final del paso anterior) o, sin ellas, las actuales. No usa la
## niebla guardada, que se recalcula al acabar el turno.
static func _sees(state: GameState, data: GameData, owner: String, cell: Vector2i) -> bool:
	for u: Unit in state.units.values():
		if u.owner != owner or u.dead:
			continue
		var r: int = state.mods_of(owner, data).vision_radius(u.kind, data.vision_radius(u.kind))
		var d: Vector2i = cell - (_sight_pos.get(u.id, u.pos) as Vector2i)
		if d.x * d.x + d.y * d.y <= r * r:
			return true
	for b: Building in state.buildings.values():
		if b.owner != owner:
			continue
		var r: int = data.vision_radius(b.kind) if b.complete else data.site_vision()
		if _dist2_to_building(cell, b) <= r * r:
			return true
	return false


## ¿Puede `u` golpear ahora a una unidad en `to`? Cuerpo a cuerpo (`range` 1): misma casilla o vecina. A distancia:
## a `range` casillas (Chebyshev) como mucho y, con `ranged_needs_sight`, solo si su bando ve la casilla (#221).
static func _can_hit(state: GameState, data: GameData, u: Unit, to: Vector2i) -> bool:
	var r: int = data.unit_range(u)
	if r <= 1:
		return _unit_reach(u.pos, to)
	return _cheb(u.pos, to) <= r and (not data.ranged_needs_sight() or _sees(state, data, u.owner, to))


## Como `_can_hit`, contra un edificio: desde una casilla adyacente a su huella o, a distancia, a `range` de ella.
static func _can_hit_building(state: GameState, data: GameData, u: Unit, b: Building) -> bool:
	var r: int = data.unit_range(u)
	if r <= 1:
		return b.is_adjacent(u.pos)
	var near: Vector2i = _nearest_cell(u.pos, b)
	return _cheb(u.pos, near) <= r and (not data.ranged_needs_sight() or _sees(state, data, u.owner, near))


## Casillas desde las que una unidad con alcance `r` golpea a quien está en `center` (huella `size`): las del anillo
## más lejano, `r` casillas de ella (la primera de su ruta), y, si no hay ninguna libre, las de más cerca. Sin las
## llenas ni las no transitables. Para `r` = 1 son las vecinas de siempre.
static func _firing_cells(state: GameState, center: Vector2i, size: Vector2i, r: int, occupied: Dictionary) -> Array[Vector2i]:
	for ring in range(r, 0, -1):
		var out: Array[Vector2i] = []
		for y in range(center.y - ring, center.y + size.y + ring):
			for x in range(center.x - ring, center.x + size.x + ring):
				var c := Vector2i(x, y)
				var dx: int = maxi(maxi(center.x - x, 0), x - (center.x + size.x - 1))
				var dy: int = maxi(maxi(center.y - y, 0), y - (center.y + size.y - 1))
				if maxi(dx, dy) == ring and state.map.is_walkable(c) and not _full(occupied, c):
					out.append(c)
		if not out.is_empty():
			return out
	return []


## Ataque automático (#220): una unidad militar inactiva elige al enemigo más cercano por ruta (empate: id
## menor) dentro de su visión (unidades antes que edificios) y lo persigue. Devuelve su registro de persecución
## (`_chase`) o `{}` si no hay objetivo (entonces vuelve a casa). No cambia sus órdenes.
static func _auto_target(state: GameState, data: GameData, u: Unit) -> Dictionary:
	var anchor: Vector2i = _anchor(u)
	var leash: int = _leash(data, u)
	var radius: int = state.mods_of(u.owner, data).vision_radius(u.kind, data.vision_radius(u.kind))
	var r2: int = radius * radius
	u.state = Unit.State.IDLE
	var best_unit: Unit = null
	var best_len: int = 0
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = state.units[id]
		if t.dead or t.owner == u.owner or not data.can_target(u, t):
			continue
		var d: Vector2i = t.pos - u.pos
		if d.x * d.x + d.y * d.y > r2:
			continue
		if anchor != Unit.NO_HOME and _cheb(t.pos, anchor) > leash:
			continue # un saqueador (o una defensiva) no persigue más allá de su correa
		if best_unit != null and best_len == 0:
			break # ya se encontró un objetivo a alcance; los siguientes no pueden mejorar
		var can_hit: bool = _can_hit(state, data, u, t.pos)
		var n: int = 0
		if not can_hit:
			if best_unit != null and _cheb(u.pos, t.pos) >= best_len:
				continue # la ruta no puede mejorar la distancia del mejor objetivo
			var path: Array[Vector2i] = _route(state.map, u.pos, t.pos, u.flying, u.owner)
			if path.is_empty():
				continue # sin ruta
			n = path.size()
		if best_unit == null or n < best_len:
			best_unit = t
			best_len = n
	if best_unit != null:
		return _chase(u, best_unit, null)
	var best_b: Building = null
	var best_d: int = 0
	var bids: Array = state.buildings.keys()
	bids.sort()
	for bid in bids:
		var b: Building = state.buildings[bid]
		if b.is_ruined() or u.owner != Unit.OWNER_NEUTRAL:
			continue # solo los neutrales atacan edificios (del jugador)
		var d2: int = _dist2_to_building(u.pos, b)
		if anchor != Unit.NO_HOME and _cheb(b.origin, anchor) > leash:
			continue
		if d2 <= r2 and (best_b == null or d2 < best_d):
			best_b = b
			best_d = d2
	if best_b == null:
		return {}
	return _chase(u, null, best_b)


## Punto del que no se aleja una unidad inactiva: el campamento de un saqueador o el puesto de una defensiva (#243,
## parte 5). NO_HOME = sin correa (agresiva del jugador o del rival).
static func _anchor(u: Unit) -> Vector2i:
	if u.home != Unit.NO_HOME:
		return u.home
	if u.stance == Unit.STANCE_DEFENSIVE:
		return u.post
	return Unit.NO_HOME


static func _leash(data: GameData, u: Unit) -> int:
	if u.home != Unit.NO_HOME:
		return int(data.raider_camps()["leash"])
	return data.defensive_leash()


## Una unidad inactiva sin enemigos a la vista (o que se ha pasado de su correa) vuelve a su campamento o a su puesto
## (defensiva) y queda quieta.
static func _return_home(state: GameState, u: Unit, occupied: Dictionary, steps: int) -> Array[Dictionary]:
	var anchor: Vector2i = _anchor(u)
	if anchor == Unit.NO_HOME or u.pos == anchor:
		return []
	var start: Vector2i = u.pos
	var traveled: Array[Vector2i] = []
	u.state = Unit.State.MOVING_TO_TARGET
	_walk(state, u, [anchor], occupied, steps, traveled)
	if u.pos == anchor:
		u.state = Unit.State.IDLE
	if traveled.is_empty():
		return []
	return [{"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled}]


## Fase de combate (#220), tras todos los movimientos: cada unidad viva con objetivo a su alcance golpea con el
## daño `max(min_damage, ataque − armadura)`. Todos los golpes se calculan antes de aplicar ninguno, así que
## dos unidades pueden matarse a la vez y el orden por id no da ventaja. Las torres disparan en la misma tanda
## (`Defensas`). Eventos: attacked, defense_shot, killed, died, ruined.
static func _combat(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hits: Array[Dictionary] = []
	var shots: Array[Dictionary] = Defensas.plan_shots(state, data) # las torres apuntan con las posiciones finales
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var a: Unit = state.units[id]
		if a.dead or a.attack <= 0:
			continue
		# El golpe lo apuntó el movimiento en el paso en que el objetivo entró a alcance (#243): se aplica
		# aunque el objetivo se haya alejado después.
		if a.attack_unit_id >= 0:
			var t: Unit = state.units.get(a.attack_unit_id)
			if t != null and not t.dead and t.owner != a.owner:
				var unit_damage: int = UnitTraits.damage(state, data, a, t)
				unit_damage = state.mods_of(a.owner, data).charged_damage(a.kind, a.steps_moved_this_turn,
					unit_damage, data.min_damage())
				hits.append({"a": a, "unit": t, "damage": unit_damage,
					"from": _aimed_from(a), "to": t.pos, "step": _aimed_step(a)})
				for s in UnitTraits.splash_hits(state, data, a, t):
					hits.append({"a": a, "unit": s["unit"], "damage": s["damage"],
						"from": _aimed_from(a), "to": (s["unit"] as Unit).pos, "step": _aimed_step(a)})
		elif a.attack_building_id >= 0:
			var tb: Building = state.buildings.get(a.attack_building_id)
			if tb != null and not tb.is_ruined():
				var building_damage: int = UnitTraits.building_damage(state, data, a, tb)
				building_damage = state.mods_of(a.owner, data).charged_damage(a.kind, a.steps_moved_this_turn,
					building_damage, data.min_damage())
				hits.append({"a": a, "building": tb, "damage": building_damage,
					"from": _aimed_from(a), "to": tb.origin, "step": _aimed_step(a)})
	UnitTraits.deflect(data, hits)
	for h in hits:
		var a: Unit = h["a"]
		if h.has("unit"):
			var t: Unit = h["unit"]
			t.hp = maxi(t.hp - int(h["damage"]), 0)
			out.append({"type": "attacked", "attacker_id": a.id, "victim_id": t.id, "damage": h["damage"],
				"from": h["from"], "to": t.pos, "hp": t.hp, "ranged": data.unit_range(a) > 1,
				"step": h["step"]})
		else:
			var tb: Building = h["building"]
			var was_standing: bool = tb.hp > 0
			tb.hp = maxi(tb.hp - int(h["damage"]), 0)
			out.append({"type": "attacked", "attacker_id": a.id, "building_id": tb.id, "damage": h["damage"],
				"from": h["from"], "to": tb.origin, "hp": tb.hp, "ranged": data.unit_range(a) > 1,
				"step": h["step"]})
			if was_standing and tb.hp <= 0:
				out.append(_ruin(state, tb))
	out.append_array(_counterattack(state, data, hits))
	out.append_array(Defensas.apply_shots(shots))
	Defensas.take_down_barriers(state) # los muros y puertas caídos desaparecen y dejan el paso libre
	for id in ids:
		var u: Unit = state.units[id]
		if u.hp <= 0 and not u.dead:
			out.append_array(_bury(state, u))
		u.attack_unit_id = -1
		u.attack_building_id = -1
	return out


## Marca muerta a `u` (vida 0): suelta su carga y su orden, y quien la atacaba da la suya por cumplida.
static func _bury(state: GameState, u: Unit) -> Array[Dictionary]:
	u.dead = true
	u.carry_amount = 0
	u.carry_type = ""
	u.path.clear()
	u.state = Unit.State.IDLE
	if u.order != null and u.order.is_active():
		u.order.status = Order.STATUS_CANCELLED
	_complete_attacks(state, u.id, -1)
	return [{"type": "killed", "victim_id": u.id, "pos": u.pos},
		{"type": "died", "victim_id": u.id, "kind": u.kind, "pos": u.pos, "owner": u.owner}]


## Deja en ruinas un edificio sin vida: pierde la cola y quien lo atacaba da su orden por cumplida.
static func _ruin(state: GameState, b: Building) -> Dictionary:
	b.queue.clear()
	_complete_attacks(state, -1, b.id)
	return {"type": "ruined", "building_id": b.id, "pos": b.origin, "kind": b.kind, "removed": b.barrier != ""}


## Da por cumplida la orden de atacar a esa unidad (o, si es -1, a ese edificio); con `who`, solo a las suyas.
static func _complete_attacks(state: GameState, unit_id: int, building_id: int, who: String = "") -> void:
	for u: Unit in state.units.values():
		var o: Order = u.order
		if o == null or not o.is_active() or o.type != Order.TYPE_ATTACK or (who != "" and u.owner != who):
			continue
		if o.target_unit_id == unit_id if unit_id >= 0 else (o.target_unit_id < 0 and o.target_building_id == building_id):
			o.status = Order.STATUS_COMPLETED
			u.path.clear()
			u.state = Unit.State.IDLE


## Contraataque (#243, parte 5), segunda ola tras los golpes: un soldado que ha recibido daño, sigue vivo, no ha
## apuntado golpe este turno, no tiene orden de atacar y su postura es agresiva o defensiva devuelve un golpe al
## atacante que más daño le hizo (empate: id menor) si lo tiene a alcance sin moverse. Simultáneo entre todos; un
## contraataque no provoca otro. Eventos `attacked` con `counter: true`.
static func _counterattack(state: GameState, data: GameData, hits: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var dealt: Dictionary = {} # víctima -> {atacante -> daño}
	for h in hits:
		if h.has("unit"):
			var by: Dictionary = dealt.get_or_add((h["unit"] as Unit).id, {})
			var aid: int = (h["a"] as Unit).id
			by[aid] = int(by.get(aid, 0)) + int(h["damage"])
	var counters: Array[Dictionary] = []
	var vids: Array = dealt.keys()
	vids.sort()
	for vid in vids:
		var v: Unit = state.units[vid]
		if v.hp <= 0 or v.dead or v.attack <= 0 or not data.is_military(v.kind) or v.stance == Unit.STANCE_HOLD:
			continue
		if v.attack_unit_id >= 0 or v.attack_building_id >= 0 or v.has_hit():
			continue # ya golpeó este turno
		if v.order != null and v.order.is_active() and v.order.type == Order.TYPE_ATTACK:
			continue
		var best: Unit = null
		var best_dmg: int = 0
		var by: Dictionary = dealt[vid]
		var aids: Array = by.keys()
		aids.sort()
		for aid in aids:
			var a: Unit = state.units[aid]
			if a.hp > 0 and int(by[aid]) > best_dmg and data.can_target(v, a) and _can_hit(state, data, v, a.pos):
				best = a
				best_dmg = int(by[aid])
		if best != null:
			counters.append({"a": v, "unit": best, "damage": UnitTraits.damage(state, data, v, best)})
	for h in counters:
		var a: Unit = h["a"]
		var t: Unit = h["unit"]
		t.hp = maxi(t.hp - int(h["damage"]), 0)
		out.append({"type": "attacked", "attacker_id": a.id, "victim_id": t.id, "damage": h["damage"],
			"from": a.pos, "to": t.pos, "hp": t.hp, "ranged": data.unit_range(a) > 1, "counter": true})
	return out


## Orden build: el aldeano camina a una casilla adyacente a la obra. Si la obra ya no existe
## o está terminada, la orden se cancela o se completa. Si no hay ruta, espera sin perder nada.
static func _build_walk(state: GameState, u: Unit, occupied: Dictionary, steps: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var o: Order = u.order
	var site: Building = state.buildings.get(o.target_building_id)
	if site == null:
		_cancel(u)
		return out
	if site.complete:
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
		return out
	o.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	if site.is_adjacent(u.pos):
		return out
	u.state = Unit.State.MOVING_TO_TARGET
	var start: Vector2i = u.pos
	var traveled: Array[Vector2i] = []
	_walk(state, u, site.adjacent_cells(), occupied, steps, traveled)
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled})
	return out


## Aporta esfuerzo a cada obra: 1 por aldeano adyacente con orden build activa (por id
## ascendente, hasta `max_builders`). Al llegar a `effort` la obra queda terminada, las órdenes
## pasan a completed y se emite `built`.
static func _build(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var unit_ids: Array = state.units.keys()
	unit_ids.sort()
	var site_ids: Array = state.buildings.keys()
	site_ids.sort()
	for sid in site_ids:
		var b: Building = state.buildings[sid]
		if b.complete or b.is_ruined():
			continue
		var contributors: int = 0
		var limit: int = data.max_builders(b.kind)
		for uid in unit_ids:
			var u: Unit = state.units[uid]
			if _builds(u, b) and contributors < limit and b.is_adjacent(u.pos):
				contributors += 1
		b.progress = mini(b.progress + contributors, b.effort)
		if b.progress < b.effort:
			continue
		b.complete = true
		var builders: Array[Unit] = []
		for uid in unit_ids:
			var u: Unit = state.units[uid]
			if _builds(u, b):
				u.order.status = Order.STATUS_COMPLETED
				u.path.clear()
				u.state = Unit.State.IDLE
				if data.can_work(u.kind):
					builders.append(u)
		_auto_work(state, data, b, builders)
		if b.barrier == "gate":
			state.rebuild_occupancy() # la puerta terminada se abre a su dueño
			Defensas.reset_paths(state)
		Defensas.chain_builders(state, data, b, builders)
		out.append({"type": "built", "building_id": b.id, "kind": b.kind, "pos": b.origin})
		if b.monument_age > 0:
			out.append_array(Progress.finish_monument(state, data, b))
	return out


## Al terminar la obra (#201), los constructores (ids ascendentes) se ponen a trabajar según
## `auto_work` del edificio: "farm" cultiva (hasta `workers`; el resto queda inactivo) y "gather"
## recolecta el recurso conocido más cercano, aceptado por el edificio y dentro de su alcance.
static func _auto_work(state: GameState, data: GameData, b: Building, builders: Array[Unit]) -> void:
	var mode: String = data.auto_work(b.kind)
	if mode == "farm":
		for i in mini(builders.size(), data.workers(b.kind)):
			var o := Order.new()
			o.auto = true
			o.type = Order.TYPE_FARM
			o.target_building_id = b.id
			o.target_pos = b.origin
			builders[i].order = o
			builders[i].state = Unit.State.GATHERING
	elif mode == "gather":
		var res: ResourceNode = _nearest_accepted(state, data, b)
		if res == null:
			return
		for u in builders:
			var o := Order.new()
			o.auto = true
			o.type = Order.TYPE_GATHER
			o.target_resource_id = res.id
			o.target_pos = res.pos
			o.resource_type = res.type
			u.order = o
			u.state = Unit.State.GATHERING


## Recurso conocido más cercano al edificio (Chebyshev desde su huella) de un tipo que acepta,
## dentro de `auto_work_range`. Empate: menor y, luego menor x, luego id.
static func _nearest_accepted(state: GameState, data: GameData, b: Building) -> ResourceNode:
	var best: ResourceNode = null
	var best_d: int = data.auto_work_range(b.kind) + 1
	var ids: Array = state.resources.keys()
	ids.sort()
	for id in ids:
		var r: ResourceNode = state.resources[id]
		if not data.accepts_type(b.kind, r.type):
			continue
		var vision: Vision = state.vision_of(b.owner)
		if vision != null and not vision.knows_resource(id):
			continue
		var dx: int = maxi(b.origin.x - r.pos.x, maxi(r.pos.x - (b.origin.x + b.size.x - 1), 0))
		var dy: int = maxi(b.origin.y - r.pos.y, maxi(r.pos.y - (b.origin.y + b.size.y - 1), 0))
		var d: int = maxi(dx, dy)
		if d < best_d or (best != null and d == best_d \
				and (r.pos.y < best.pos.y or (r.pos.y == best.pos.y and r.pos.x < best.pos.x))):
			best = r
			best_d = d
	return best


static func _builds(u: Unit, b: Building) -> bool:
	var o: Order = u.order
	return not u.dead and o != null and o.is_active() and o.type == Order.TYPE_BUILD and o.target_building_id == b.id


## Avanza la cola de cada edificio (por id ascendente). El nacido aparece tras mover a todas
## las unidades, así que no actúa en su turno de nacimiento. Evento: spawned.
static func _produce(state: GameState, data: GameData, occupied: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.is_ruined() or b.relocate_remaining > 0:
			continue
		Building.queue_waiting(state, data, b)
		# Lo que sobra de un paso extra (`queue_haste`) pasa al encargo siguiente.
		var steps: int = state.mods_of(b.owner, data).queue_steps(b.kind, state.turn)
		while steps > 0 and not b.queue.is_empty():
			steps -= 1
			var job: Dictionary = b.queue[0]
			job["remaining"] = maxi(int(job["remaining"]) - 1, 0)
			if int(job["remaining"]) > 0:
				continue
			if not job.has("unit_kind"):
				b.queue.remove_at(0) # mejora: se aplica y no ocupa casilla
				out.append_array(Progress.complete(state, data, b, job))
				continue
			var done: String = String(job["unit_kind"])
			if not _spawn_job(state, data, b, job, occupied, out):
				break
			if b.repeat and not (done == "villager" and state.work_split.has(b.owner)): # los aldeanos los encarga el contador
				b.waiting.append(done)
				Building.queue_waiting(state, data, b)
	return out


## Crea una unidad junto a `b` con su orden de reunión y devuelve su evento `spawned`; vacío si no hay sitio.
static func spawn(state: GameState, data: GameData, b: Building, kind: String, occupied: Dictionary) -> Dictionary:
	var cell: Vector2i = _spawn_cell(state, b, occupied)
	if cell == Pathfinder.NO_CELL:
		return {}
	var u: Unit = Unit.create(state.new_id(), kind, cell, data)
	u.owner = b.owner
	state.mods_of(b.owner, data).apply_to_unit(u)
	state.units[u.id] = u
	occupied[cell] = int(occupied.get(cell, 0)) + 1
	u.order = _rally_order(state, data, b, u, occupied)
	if data.is_military(kind):
		if int(b.rally.get("army", 0)) != 0 and state.units.values().any(func(o: Unit) -> bool:
				return o.army == int(b.rally["army"]) and o.owner == b.owner and not o.dead):
			u.army = int(b.rally["army"])
		state.troops_made[b.owner] = int(state.troops_made.get(b.owner, 0)) + 1
	return {"type": "spawned", "unit_id": u.id, "building_id": b.id, "pos": cell}


## Saca las unidades del encargo `job` (el primero de la cola de `b`). false si no caben todas: lo que falte sigue en cola.
static func _spawn_job(state: GameState, data: GameData, b: Building, job: Dictionary, occupied: Dictionary,
		out: Array[Dictionary]) -> bool:
	var left: int = int(job.get("count", 1))
	while left > 0:
		var event: Dictionary = spawn(state, data, b, String(job["unit_kind"]), occupied)
		if event.is_empty():
			break # sin sitio: conserva el progreso y reintenta el turno siguiente
		left -= 1
		out.append(event)
	if left == 0:
		b.queue.remove_at(0)
		return true
	if left < int(job.get("count", 1)):
		job["count"] = left
		job["cost"] = {} # ya ha salido una de las dos: cancelar no devuelve nada
	return false


static func _relocate_buildings(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	var changed: bool = false
	for id in ids:
		var b: Building = state.buildings[id]
		if b.relocate_remaining <= 0:
			continue
		b.relocate_remaining -= 1
		if b.relocate_remaining > 0:
			continue
		var from: Vector2i = b.origin
		var moves: Dictionary = Building.displacement(state, data, Building._footprint(b.relocate_target, b.size))
		if not moves.has(-1) and Building.relocation_target_valid(state, data, b, b.relocate_target):
			Building._displace_units(state, data, moves) # quien esté en el destino se aparta
			b.origin = b.relocate_target
			out.append({"type": "relocated", "building_id": b.id, "kind": b.kind, "from": from,
				"to": b.origin, "owner": b.owner})
			changed = true
		else:
			var stocks: Dictionary = state.stocks_of(b.owner)
			for resource in b.relocate_paid:
				stocks[resource] = int(stocks.get(resource, 0)) + int(b.relocate_paid[resource])
			out.append({"type": "relocation_cancelled", "building_id": b.id, "owner": b.owner})
		b.relocate_target = Vector2i(-1, -1)
		b.relocate_paid.clear()
	if changed:
		state.rebuild_occupancy()
		Defensas.reset_paths(state)
	return out


static func _trade_route_income(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for owner in [Unit.OWNER_PLAYER, Unit.OWNER_RIVAL]:
		var rules: Dictionary = state.mods_of(owner, data).trade_route_rules()
		if rules.is_empty():
			continue
		var town_centers: Array[Building] = []
		var depots: Array[Building] = []
		for b: Building in state.buildings.values():
			if b.owner != owner or not b.complete or b.is_ruined():
				continue
			if b.kind == "town_center":
				town_centers.append(b)
			elif not data.accepts(b.kind).is_empty():
				depots.append(b)
		var villagers: int = 0
		for u: Unit in state.units.values():
			if u.owner == owner and not u.dead and u.kind == "villager":
				villagers += 1
		if villagers == 0:
			continue
		var per_route: int = mini(villagers, int(rules["max_villagers"])) * int(rules["gold_per_villager"])
		for town_center in town_centers:
			for depot in depots:
				var distance: int = _building_route_distance(state.map, town_center, depot, owner)
				if distance < int(rules["min_distance"]):
					continue
				var amount: int = per_route
				var stocks: Dictionary = state.stocks_of(owner)
				stocks["gold"] = int(stocks.get("gold", 0)) + amount
				out.append({"type": "trade_route_income", "owner": owner, "town_center_id": town_center.id,
					"depot_id": depot.id, "villagers": mini(villagers, int(rules["max_villagers"])),
					"amount": amount})
	return out


static func _building_route_distance(map: GameMap, from: Building, to: Building, owner: String) -> int:
	var best: int = -1
	for start in from.adjacent_cells():
		if not map.in_bounds(start) or not map.is_walkable_for(start, owner):
			continue
		for finish in to.adjacent_cells():
			if not map.in_bounds(finish) or not map.is_walkable_for(finish, owner):
				continue
			var path: Array[Vector2i] = Pathfinder.find_path(map, start, finish, {}, owner)
			if not path.is_empty() and (best < 0 or path.size() < best):
				best = path.size()
	return best


## Orden inicial del nacido según el punto de reunión: gather (recurso, o el más cercano del
## mismo tipo si ya no existe; los soldados no), move (casilla libre más cercana) o ninguna.
static func _rally_order(state: GameState, data: GameData, b: Building, u: Unit, occupied: Dictionary) -> Order:
	if b.rally.is_empty() or (data.can_work(u.kind) and state.work_split.has(u.owner)):
		return null
	if int(b.rally.get("army", 0)) != 0 and not data.is_military(u.kind):
		return null # al ejército solo van las tropas
	var pos: Vector2i = Building.rally_cell(state, b)
	var o := Order.new()
	# Un soldado (no trabaja) con el punto sobre un recurso simplemente va hasta allí.
	if int(b.rally.get("resource_id", -1)) >= 0 and data.can_work(u.kind):
		o.type = Order.TYPE_GATHER
		o.target_resource_id = int(b.rally["resource_id"])
		o.target_pos = pos
		o.resource_type = String(b.rally.get("resource_type", ""))
		if not state.resources.has(o.target_resource_id) and _next_resource(state, o, u.owner) == null:
			return null
		u.state = Unit.State.GATHERING
		return o
	var taken: Dictionary = occupied.duplicate()
	taken[u.pos] = int(taken.get(u.pos, 0)) - 1
	var cell: Vector2i = Pathfinder.nearest_with_room(state.map, pos, taken, _capacity, u.owner)
	if cell == Pathfinder.NO_CELL or cell == u.pos:
		return null
	o.type = Order.TYPE_MOVE
	o.target_pos = cell
	u.state = Unit.State.MOVING_TO_TARGET
	return o


## Casilla adyacente con hueco y transitable más cercana (Chebyshev) al punto de reunión; sin él,
## menor y y luego menor x. Empate: menor y, luego menor x. NO_CELL si no hay ninguna.
static func _spawn_cell(state: GameState, b: Building, occupied: Dictionary) -> Vector2i:
	var has_ref: bool = not b.rally.is_empty()
	var ref := Vector2i.ZERO
	if has_ref:
		ref = Building.rally_cell(state, b)
	var best: Vector2i = Pathfinder.NO_CELL
	var best_d: int = 0
	for p in b.adjacent_cells():
		if not state.map.is_walkable(p) or _full(occupied, p):
			continue
		var d: int = maxi(absi(p.x - ref.x), absi(p.y - ref.y)) if has_ref else 0
		if best == Pathfinder.NO_CELL or d < best_d \
				or (d == best_d and (p.y < best.y or (p.y == best.y and p.x < best.x))):
			best = p
			best_d = d
	if best != Pathfinder.NO_CELL:
		return best
	# Todas las adyacentes llenas: la casilla con hueco más cercana por ruta a las adyacentes transitables
	# (desempate: la primera adyacente por y, x; luego menor y, menor x).
	var best_len: int = -1
	for p in b.adjacent_cells():
		if not state.map.is_walkable(p):
			continue
		var q: Vector2i = Pathfinder.nearest_with_room(state.map, p, occupied, _capacity, b.owner)
		if q == Pathfinder.NO_CELL:
			continue
		var n: int = Pathfinder.find_path(state.map, p, q, {}, b.owner).size()
		if best_len < 0 or n < best_len:
			best = q
			best_len = n
	return best


## Turno de una unidad sin persecución (mover, recolectar, cultivar, construir, explorar, volver a casa). `steps`:
## casillas que puede andar (por defecto, `move_per_turn`; menos si se paró en los pasos).
static func _process_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary,
		steps: int = -1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if steps < 0:
		steps = u.steps_left()
	var o: Order = u.order
	if u.dead:
		return out
	if (o == null or not o.is_active()) and u.attack > 0 and data.is_military(u.kind):
		return _return_home(state, u, occupied, steps) # sin objetivo que perseguir (ver `_move_phase`)
	if o == null or not o.is_active():
		return out
	if o.type == Order.TYPE_GATHER:
		return _gather_unit(state, data, u, occupied, steps)
	if o.type == Order.TYPE_FARM:
		return _farm_unit(state, data, u, occupied, steps)
	if o.type == Order.TYPE_BUILD:
		return _build_walk(state, u, occupied, steps)
	if o.type == Order.TYPE_EXPLORE:
		return _explore_unit(state, data, u, occupied, steps)
	if o.type == Order.TYPE_ATTACK:
		return out # la persecución se resuelve por pasos (`_move_phase`)
	var ev: Dictionary = _move_unit(state, u, occupied, steps)
	if not ev.is_empty():
		out.append(ev)
	return out


## Exploración automática (#187): cada turno elige destino (`ScoutExplorer`) y se mueve con el movimiento
## normal. Sin nada alcanzable por descubrir, la orden pasa a un mover al centro urbano (su última orden
## automática) o termina si ya está junto a él.
static func _explore_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary, steps: int) -> Array[Dictionary]:
	var o: Order = u.order
	var pick: Dictionary = ScoutExplorer.choose(state, data, u)
	if pick["kind"] == ScoutExplorer.KIND_NONE:
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
		return []
	var target: Vector2i = pick["target"]
	if target != o.target_pos:
		u.path.clear()
	o.target_pos = target
	var ev: Dictionary = {}
	if pick["kind"] == ScoutExplorer.KIND_HOME:
		if ScoutExplorer.town_center(state, u.owner).is_adjacent(u.pos):
			o.status = Order.STATUS_COMPLETED
			u.path.clear()
			u.state = Unit.State.IDLE
			return []
		o.type = Order.TYPE_MOVE # última orden automática: volver a casa
		ev = _move_unit(state, u, occupied, steps)
	else:
		o.type = Order.TYPE_MOVE
		ev = _move_unit(state, u, occupied, steps)
		if u.order == o:
			o.type = Order.TYPE_EXPLORE
			if o.status == Order.STATUS_COMPLETED:
				o.status = Order.STATUS_IN_PROGRESS
				u.state = Unit.State.MOVING_TO_TARGET
	return [ev] if not ev.is_empty() else []


## Movimiento por casillas (#190): sigue la ruta A* de 8 direcciones, como mucho `move_per_turn`
## pasos (ortogonal o diagonal, coste 1; `steps` si se da), y acaba siempre en una casilla.
static func _move_unit(state: GameState, u: Unit, occupied: Dictionary, steps: int = -1) -> Dictionary:
	var o: Order = u.order
	if steps < 0:
		steps = u.steps_left()
	if o == null or not o.is_active() or (o.type != Order.TYPE_MOVE and o.type != Order.TYPE_ATTACK_MOVE):
		return {}
	var map: GameMap = state.map
	o.status = Order.STATUS_IN_PROGRESS
	u.state = Unit.State.MOVING_TO_TARGET
	var start: Vector2i = u.pos
	var traveled: Array[Vector2i] = []
	if u.pos != o.target_pos:
		# Las unidades no se estorban: la ruta solo tiene en cuenta el terreno y los edificios.
		var n: int = mini(steps, u.path.size())
		for i in n:
			if not u.flying and not map.is_walkable_for(u.path[i], u.owner):
				u.path.clear() # el mapa cambió (obra nueva): se vuelve a calcular
				break
		# Una muralla o puerta nueva o abierta puede cortar la ruta más adelante: si el mapa cambió desde que se
		# guardó, se comprueba entera y, si ya no vale, se recalcula (sin recalcular las que siguen valiendo).
		if not u.flying and not u.path.is_empty() and u.path_version != map.version \
				and not Pathfinder.path_is_clear(map, u.pos, u.path, u.owner):
			u.path.clear()
		u.path_version = map.version
		if u.path.is_empty():
			var goal: Vector2i = o.target_pos
			if not u.flying and not map.is_walkable_for(goal, u.owner):
				# Un destino sin explorar que resultó estar ocupado (el jugador no podía saberlo al ordenar): va a la
				# casilla libre más cercana y se da por llegada al alcanzarla, sin delatar antes qué hay allí.
				var full: Dictionary = {}
				for cell: Vector2i in occupied:
					if int(occupied[cell]) - (1 if cell == u.pos else 0) >= _capacity:
						full[cell] = true
				goal = Pathfinder.nearest_free(map, goal, full, u.owner)
				if goal == Pathfinder.NO_CELL:
					_cancel(u)
					return {}
			u.path = _route(map, u.pos, goal, u.flying, u.owner) if goal != u.pos else ([] as Array[Vector2i])
			if u.path.is_empty() and goal != u.pos:
				_cancel(u)
				return {}
		n = mini(steps, u.path.size())
		var reaches: bool = n == u.path.size()
		if not reaches:
			# Acabar el turno solo en casillas con hueco: se retrocede por la ruta hasta una.
			while n > 0 and _full_for(state, u, occupied, u.path[n - 1]):
				n -= 1
		for i in n:
			traveled.append(u.path[i])
		if n > 0:
			_relocate(occupied, u.pos, traveled[n - 1])
			u.pos = traveled[n - 1]
			u.path = u.path.slice(n)
		if u.path.is_empty() and u.pos != o.target_pos and not u.flying \
				and not map.is_walkable_for(o.target_pos, u.owner):
			o.target_pos = u.pos
		if u.pos == o.target_pos and (int(occupied.get(u.pos, 0)) > _capacity \
				or (u.flying and not map.is_walkable(u.pos) and int(occupied.get(u.pos, 0)) > 1)):
			_settle_full_target(state, u, occupied, traveled)
	if o.status == Order.STATUS_COMPLETED or (o.is_active() and u.pos == o.target_pos):
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
	if traveled.is_empty():
		return {}
	u.steps_moved_this_turn += traveled.size()
	return {"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled}


## Destino con más de `_capacity` unidades (la unidad ya cuenta): pasa a la casilla con hueco más cercana por
## ruta (desempate: menor y, menor x) y se da por llegada; los pasos de más se suman a la ruta del evento.
static func _settle_full_target(state: GameState, u: Unit, occupied: Dictionary, traveled: Array[Vector2i]) -> void:
	var counts: Dictionary = occupied.duplicate()
	counts[u.pos] = int(counts[u.pos]) - 1
	var cell: Vector2i = Flight.landing_cell(state.map, u.pos, counts, _capacity) if u.flying \
		else Pathfinder.nearest_with_room(state.map, u.pos, counts, _capacity, u.owner)
	if cell == Pathfinder.NO_CELL or cell == u.pos:
		return
	traveled.append_array(_route(state.map, u.pos, cell, u.flying, u.owner))
	_relocate(occupied, u.pos, cell)
	u.pos = cell
	u.order.target_pos = cell
	u.order.status = Order.STATUS_COMPLETED


static func _cancel(u: Unit) -> void:
	u.order.status = Order.STATUS_CANCELLED
	u.path.clear()
	u.state = Unit.State.IDLE


## Ciclo de recolección de un aldeano en un turno. Eventos: moved, gathered, deposited, depleted.
static func _gather_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary,
		steps: int = -1) -> Array[Dictionary]:
	var o: Order = u.order
	var rest: Array[Dictionary] = []
	var traveled: Array[Vector2i] = []
	var start: Vector2i = u.pos
	if steps < 0:
		steps = u.steps_left()
	var gathered: bool = false
	o.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	for _i in 64:
		var res: ResourceNode = state.resources.get(o.target_resource_id)
		if res == null:
			res = _next_resource(state, o, u.owner)
			if res == null and u.carry_amount == 0:
				if o.resource_type == "food":
					var farm: Building = _nearest_free_farm(state, data, u)
					if farm != null:
						var farm_order := Order.new()
						farm_order.auto = o.auto
						farm_order.type = Order.TYPE_FARM
						farm_order.target_building_id = farm.id
						farm_order.target_pos = farm.origin
						u.order = farm_order
						var gather_end: Vector2i = u.pos
						var farm_events: Array[Dictionary] = _farm_unit(state, data, u, occupied, steps)
						var out: Array[Dictionary] = []
						if not traveled.is_empty():
							out.append({"type": "moved", "unit_id": u.id, "from": start, "to": gather_end, "path": traveled})
						out.append_array(rest)
						out.append_array(farm_events)
						return out
				o.status = Order.STATUS_COMPLETED
				u.state = Unit.State.IDLE
				break
		var must_return: bool = u.carry_amount > 0 and (u.carry_amount >= u.carry_capacity \
			or u.carry_type != o.resource_type or res == null)
		if must_return:
			var used: int = _deposit_trip(state, data, u, occupied, steps, traveled, rest)
			if used < 0:
				break # sin depósito válido o sin llegar: conserva carga y orden y reintenta
			steps -= used
			continue
		u.state = Unit.State.GATHERING
		if not _touching(u.pos, res.pos):
			steps -= _walk(state, u, _free_neighbors(state.map, res.pos), occupied, steps, traveled)
			if not _touching(u.pos, res.pos):
				break
		if gathered:
			break
		var rate: int = int(u.gather_rate.get(res.type, 0))
		if u.owner == Unit.OWNER_RIVAL:
			rate = data.ai_gather(rate, state.ai_difficulty)
		var amount: int = Progress.gather_amount(state, data, u.owner, res.type, rate,
			mini(u.carry_capacity - u.carry_amount, res.remaining), UnitTraits.gather_permille(state, data, u))
		if amount <= 0:
			break
		u.carry_type = res.type
		u.carry_amount += amount
		res.remaining -= amount
		gathered = true
		rest.append({"type": "gathered", "unit_id": u.id, "resource_id": res.id,
			"resource_type": res.type, "amount": amount, "pos": u.pos})
		if res.remaining <= 0:
			state.resources.erase(res.id)
			_free_cell(state.map, res.pos)
			rest.append({"type": "depleted", "resource_id": res.id, "resource_type": res.type, "pos": res.pos})
			var bounty: int = state.mods_of(u.owner, data).hunt_bounty(res.kind)
			if bounty > 0:
				var stocks: Dictionary = state.stocks_of(u.owner)
				stocks["gold"] = int(stocks.get("gold", 0)) + bounty
				state.hunt_points[u.owner] = int(state.hunt_points.get(u.owner, 0)) + bounty
				rest.append({"type": "hunt_bounty", "owner": u.owner, "resource_id": res.id,
					"kind": res.kind, "amount": bounty, "resource_type": "gold", "pos": res.pos})
	var out: Array[Dictionary] = []
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled})
	out.append_array(rest)
	return out


## Viaje de depósito: camina al depósito más cercano que acepte la carga y deposita. Devuelve
## los pasos usados, o -1 si no hay depósito válido o no llega este turno (carga y orden intactas).
static func _deposit_trip(state: GameState, data: GameData, u: Unit, occupied: Dictionary,
		steps: int, traveled: Array[Vector2i], rest: Array[Dictionary]) -> int:
	var depot: Building = _depot(state, data, u.pos, u.carry_type, u.owner)
	u.state = Unit.State.RETURNING
	if depot == null:
		return -1
	var used: int = 0
	if not depot.is_adjacent(u.pos):
		used = _walk(state, u, depot.adjacent_cells(), occupied, steps, traveled)
		if not depot.is_adjacent(u.pos):
			return -1
	u.state = Unit.State.DEPOSITING
	var stocks: Dictionary = state.stocks_of(u.owner)
	stocks[u.carry_type] = int(stocks[u.carry_type]) + u.carry_amount
	rest.append({"type": "deposited", "unit_id": u.id, "resource_type": u.carry_type,
		"amount": u.carry_amount, "pos": u.pos})
	u.carry_amount = 0
	u.carry_type = ""
	return used


## Cultivo de un aldeano en un turno (005): camina al borde de la granja, produce `food_rate`
## una vez por turno, y con la carga llena (o con carga de otro recurso) deposita y vuelve.
## Eventos: moved, gathered (resource_id -1), deposited.
static func _farm_unit(state: GameState, data: GameData, u: Unit, occupied: Dictionary,
		steps: int = -1) -> Array[Dictionary]:
	var o: Order = u.order
	var rest: Array[Dictionary] = []
	var traveled: Array[Vector2i] = []
	var start: Vector2i = u.pos
	if steps < 0:
		steps = u.steps_left()
	var produced: bool = false
	var farm: Building = state.buildings.get(o.target_building_id)
	if farm == null or not farm.complete or not data.is_farm(farm.kind):
		_cancel(u)
		return []
	for other: Unit in state.units.values():
		if other.owner == u.owner and other.id < u.id and other.order != null and other.order.is_active() \
				and other.order.type == Order.TYPE_FARM \
				and other.order.target_building_id == farm.id:
			_cancel(u)  # una granja solo la cultiva un aldeano
			return []
	o.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	for _i in 64:
		if u.carry_amount > 0 and (u.carry_amount >= u.carry_capacity or u.carry_type != "food"):
			var used: int = _deposit_trip(state, data, u, occupied, steps, traveled, rest)
			if used < 0:
				break
			steps -= used
			continue
		u.state = Unit.State.GATHERING
		if not farm.occupies(u.pos):
			steps -= _walk(state, u, farm.cells(), occupied, steps, traveled)
			if not farm.occupies(u.pos):
				break
		if produced:
			break
		var food: int = data.food_rate(farm.kind)
		if u.owner == Unit.OWNER_RIVAL:
			food = data.ai_gather(food, state.ai_difficulty)
		var amount: int = Progress.gather_amount(state, data, u.owner, "food", food, u.carry_capacity - u.carry_amount,
			farm_permille(state, data, farm) * UnitTraits.gather_permille(state, data, u) / 1000)
		if amount <= 0:
			break
		u.carry_type = "food"
		u.carry_amount += amount
		produced = true
		rest.append({"type": "gathered", "unit_id": u.id, "resource_id": -1,
			"resource_type": "food", "amount": amount, "pos": u.pos})
	var out: Array[Dictionary] = []
	if not traveled.is_empty():
		out.append({"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled})
	out.append_array(rest)
	return out


## Rendimiento de una granja en milésimas: 1000, o más si tiene cerca el edificio de `farm_ring`.
static func farm_permille(state: GameState, data: GameData, farm: Building) -> int:
	var ring: Dictionary = state.mods_of(farm.owner, data).farm_ring()
	if ring.is_empty():
		return 1000
	for b: Building in state.buildings.values():
		if b.owner == farm.owner and b.kind == ring["building"] and b.complete and not b.is_ruined() \
				and Building.gap(b, farm) <= int(ring["radius"]):
			return 1000 + int(round(float(ring["value"]) * 1000.0))
	return 1000


## Granja terminada, accesible y con puesto libre más cercana (empate: menor id), o null si no hay ninguna.
static func _nearest_free_farm(state: GameState, data: GameData, u: Unit) -> Building:
	var best: Building = null
	var best_distance: int = 0
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var farm: Building = state.buildings[id]
		if farm.owner != u.owner or not farm.complete or farm.is_ruined() or not data.is_farm(farm.kind):
			continue
		var workers: int = data.workers(farm.kind)
		var assigned: int = 0
		for other: Unit in state.units.values():
			if other.owner == u.owner and other.order != null and other.order.is_active() \
					and other.order.type == Order.TYPE_FARM and other.order.target_building_id == farm.id:
				assigned += 1
		if assigned >= workers:
			continue
		var reachable: bool = farm.occupies(u.pos)
		if not reachable:
			for cell: Vector2i in farm.cells():
				if not _route(state.map, u.pos, cell, u.flying, u.owner).is_empty():
					reachable = true
					break
		if not reachable:
			continue
		var distance: int = maxi(absi(u.pos.x - farm.origin.x), absi(u.pos.y - farm.origin.y))
		if best == null or distance < best_distance:
			best = farm
			best_distance = distance
	return best


## Siguiente recurso del mismo tipo: el más cercano al agotado (empate: menor y, luego x).
static func _next_resource(state: GameState, o: Order, owner: String = Unit.OWNER_PLAYER) -> ResourceNode:
	var vision: Vision = state.vision_of(owner)
	var best: ResourceNode = null
	var best_d: int = 0
	var ids: Array = state.resources.keys()
	ids.sort()
	for id in ids:
		var r: ResourceNode = state.resources[id]
		if r.type != o.resource_type:
			continue
		if vision != null and not vision.knows_resource(id):
			continue
		var d: int = maxi(absi(r.pos.x - o.target_pos.x), absi(r.pos.y - o.target_pos.y))
		if best == null or d < best_d \
				or (d == best_d and (r.pos.y < best.pos.y or (r.pos.y == best.pos.y and r.pos.x < best.pos.x))):
			best = r
			best_d = d
	if best != null:
		o.target_resource_id = best.id
		o.target_pos = best.pos
	return best


## Edificio terminado más cercano a `pos` que acepta `type` (empate: id menor); null si no hay.
static func _depot(state: GameState, data: GameData, pos: Vector2i, type: String,
		owner: String = Unit.OWNER_PLAYER) -> Building:
	var best: Building = null
	var best_d: int = 0
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.owner != owner or not b.complete or b.is_ruined() or not state.mods_of(owner, data).accepts_type(b.kind, type):
			continue
		var dx: int = maxi(maxi(b.origin.x - pos.x, 0), pos.x - (b.origin.x + b.size.x - 1))
		var dy: int = maxi(maxi(b.origin.y - pos.y, 0), pos.y - (b.origin.y + b.size.y - 1))
		var d: int = maxi(dx, dy)
		if best == null or d < best_d:
			best = b
			best_d = d
	return best


## Casillas a las que ir para golpear a la unidad en `at`: las vecinas (cuerpo a cuerpo) o las del anillo de su
## alcance. Si está en alcance pero no la ve (niebla), se acerca como un cuerpo a cuerpo hasta verla.
static func _goals_for_unit(state: GameState, data: GameData, u: Unit, at: Vector2i, occupied: Dictionary) -> Array[Vector2i]:
	var r: int = data.unit_range(u)
	if r > 1 and _cheb(u.pos, at) > r:
		var cells: Array[Vector2i] = _firing_cells(state, at, Vector2i.ONE, r, occupied)
		if not cells.is_empty():
			return cells
	return _free_neighbors(state.map, at)


static func _touching(a: Vector2i, b: Vector2i) -> bool:
	return a != b and absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1


static func _free_neighbors(map: GameMap, p: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in Pathfinder.NEIGHBORS:
		if map.is_walkable(p + d):
			out.append(p + d)
	return out


## Avanza hacia la más cercana (por ruta) de las casillas `goals` con hueco; las unidades no estorban
## (se atraviesan casillas ocupadas). Si se queda a medio camino, retrocede hasta una casilla con hueco.
## Devuelve los pasos usados; si no hay ruta, el aldeano espera en su sitio.
static func _walk(state: GameState, u: Unit, goals: Array[Vector2i], occupied: Dictionary,
		steps: int, traveled: Array[Vector2i]) -> int:
	if steps <= 0:
		return 0
	# Las más cercanas en línea recta primero: las que ni así mejoran la mejor ruta no se calculan. A igual ruta, la primera de `goals`.
	var near: Array = [] # [casillas en línea recta, puesto en `goals`]
	for i in goals.size():
		if not _full(occupied, goals[i]) and goals[i] != u.pos:
			near.append([_cheb(u.pos, goals[i]), i])
	near.sort()
	var best: Array[Vector2i] = []
	var best_i: int = -1
	for n: Array in near:
		if best_i >= 0 and (n[0] > best.size() or (n[0] == best.size() and n[1] > best_i)):
			continue
		var p: Array[Vector2i] = _route(state.map, u.pos, goals[n[1]], u.flying, u.owner)
		if not p.is_empty() and (best_i < 0 or p.size() < best.size() or (p.size() == best.size() and n[1] < best_i)):
			best = p
			best_i = n[1]
	var n: int = mini(steps, best.size())
	if n < best.size():
		while n > 0 and _full_for(state, u, occupied, best[n - 1]):
			n -= 1
	for i in n:
		traveled.append(best[i])
	if n > 0:
		_relocate(occupied, u.pos, best[n - 1])
		u.pos = best[n - 1]
		u.steps_moved_this_turn += n
	return n


## Casilla desde la que cada unidad apuntó su golpe este turno (id -> casilla), para el evento `attacked`.
static var _aim_from: Dictionary = {}
## Unidades paradas por zona de control este turno (id -> casilla), para el plan del turno (#243, parte 3).
static var _zoc_stopped: Dictionary = {}


## Soldados que crean zona de control (#243): unidades vivas, militares y con ataque. Lista de [bando, casilla].
static func _zoc_sources(state: GameState, data: GameData) -> Array:
	var out: Array = []
	for t: Unit in state.units.values():
		if not t.dead and t.attack > 0 and data.is_military(t.kind):
			out.append([t.owner, t.pos])
	return out


## ¿Está `cell` en la zona de control de un soldado enemigo de `owner` (su casilla o una de las 8 vecinas)?
static func _in_zoc(sources: Array, owner: String, cell: Vector2i) -> bool:
	for src in sources:
		if src[0] != owner and _cheb(src[1], cell) <= 1:
			return true
	return false
## Paso en que cada unidad apuntó su golpe este turno (id -> paso; 0 = paso 0), para animarlo en su paso (#243).
static var _aim_step: Dictionary = {}


static func _aimed_from(a: Unit) -> Vector2i:
	return _aim_from.get(a.id, a.pos)


## Paso del golpe de `a` (sin registro, el de después de su movimiento: -1 deja que la animación lo decida).
static func _aimed_step(a: Unit) -> int:
	return int(_aim_step.get(a.id, -1))


## Registro de persecución de una unidad hacia una unidad `tu` o un edificio `tb` (uno de los dos).
static func _chase(u: Unit, tu: Unit, tb: Building) -> Dictionary:
	return {"u": u, "tu": tu, "tb": tb, "start": u.pos, "traveled": [] as Array[Vector2i], "done": false,
		"path": [] as Array[Vector2i], "path_for": Vector2i(-9999, -9999),
		"seen": tu.pos if tu != null else Vector2i(-1, -1)}


## Casilla hacia la que va quien persigue a una unidad (#243, parte 4): la del objetivo si su bando lo ve (con las
## posiciones del final del paso anterior); si no, la última donde lo vio. Actualiza esa última casilla vista.
static func _chase_goal(state: GameState, data: GameData, c: Dictionary) -> Vector2i:
	var u: Unit = c["u"]
	var tu: Unit = c["tu"]
	if _sees(state, data, u.owner, tu.pos):
		c["seen"] = tu.pos
		if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_ATTACK:
			u.order.target_pos = tu.pos
	return c["seen"]


## Orden de prioridad de las unidades para los empates de casilla llena (#243): los bandos rotan cada turno
## (el primero es `turno mod n` entre los bandos ordenados por nombre); dentro de un bando, id menor.
static func _priority_ids(state: GameState) -> Array:
	var owners: Array = []
	for u: Unit in state.units.values():
		if not owners.has(u.owner):
			owners.append(u.owner)
	owners.sort()
	var n: int = maxi(owners.size(), 1)
	var rank: Dictionary = {}
	for i in owners.size():
		rank[owners[i]] = (i - state.turn % n + n) % n
	var ids: Array = state.units.keys()
	ids.sort_custom(func(a: int, b: int) -> bool:
		var ra: int = int(rank[state.units[a].owner])
		var rb: int = int(rank[state.units[b].owner])
		return ra < rb or (ra == rb and a < b))
	return ids


## ¿Tiene `c` a su objetivo a alcance con las posiciones actuales?
static func _chase_in_reach(state: GameState, data: GameData, c: Dictionary) -> bool:
	var u: Unit = c["u"]
	if c["tu"] != null:
		return data.can_target(u, c["tu"] as Unit) and _can_hit(state, data, u, (c["tu"] as Unit).pos)
	return _can_hit_building(state, data, u, c["tb"])


## Unidad quieta (postura `hold`): elige al enemigo que pueda golpear ya sin moverse (el de id menor) y apunta.
static func _hold_aim(state: GameState, data: GameData, c: Dictionary, step: int = 0) -> void:
	var u: Unit = c["u"]
	if u.has_hit():
		return
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = state.units[id]
		if not t.dead and t.owner != u.owner and data.can_target(u, t) and _can_hit(state, data, u, t.pos):
			c["tu"] = t
			_chase_aim(c)
			_aim_step[u.id] = step
			return


## Unidades que disparan sin pararse (`shoots_moving`, mangudai) y van con la orden de mover: la que aún no ha apuntado
## este turno apunta al enemigo más cercano a su alcance (empate: id menor) y sigue su camino.
static func _moving_aim(state: GameState, data: GameData, runners: Array[Unit], step: int) -> void:
	var ids: Array = state.units.keys()
	ids.sort()
	for u in runners:
		if u.attack_unit_id >= 0 or u.has_hit():
			continue
		var best: Unit = null
		for id in ids:
			var t: Unit = state.units[id]
			if not t.dead and t.owner != u.owner and data.can_target(u, t) and _can_hit(state, data, u, t.pos) \
					and (best == null or _cheb(u.pos, t.pos) < _cheb(u.pos, best.pos)):
				best = t
		if best != null:
			u.attack_unit_id = best.id
			_aim_from[u.id] = u.pos
			_aim_step[u.id] = step


## Apunta el golpe de `c` (se aplicará en la fase de golpes) y la detiene este turno.
static func _chase_aim(c: Dictionary) -> void:
	var u: Unit = c["u"]
	if u.has_hit():
		pass # ya ha pegado este turno: se queda junto a su objetivo
	elif c["tu"] != null:
		u.attack_unit_id = (c["tu"] as Unit).id
	else:
		u.attack_building_id = (c["tb"] as Building).id
	_aim_from[u.id] = u.pos
	_aim_step[u.id] = (c["traveled"] as Array).size()
	c["done"] = true
	u.path.clear()
	u.state = Unit.State.IDLE


## Casillas a las que ir para golpear al edificio `b`: las del anillo de alcance (a distancia) o las adyacentes.
static func _goals_for_building(state: GameState, data: GameData, u: Unit, b: Building, occupied: Dictionary) -> Array[Vector2i]:
	var goals: Array[Vector2i] = []
	if data.unit_range(u) > 1:
		goals = _firing_cells(state, b.origin, b.size, data.unit_range(u), occupied)
	if goals.is_empty():
		for c in b.adjacent_cells():
			if state.map.is_walkable(c):
				goals.append(c)
	return goals


## Avanzar atacando sin ruta (muralla o puerta enemiga que cierra el paso): ataca el tramo que le cierra el camino
## (`Defensas.blocking_barrier`) hasta abrirlo; luego sigue hacia su casilla. `{}` si tiene ruta o no hay tramo.
static func _blocked_chase(state: GameState, u: Unit, o: Order) -> Dictionary:
	if u.pos == o.target_pos or (not u.path.is_empty() and u.path_version == state.map.version):
		return {}
	if not _route(state.map, u.pos, o.target_pos, u.flying, u.owner).is_empty():
		return {}
	var wall: Building = Defensas.blocking_barrier(state, u, o.target_pos)
	if wall == null:
		return {}
	u.path.clear()
	return _chase(u, null, wall)


## Atacar un edificio sin ruta hasta él (una muralla o puerta enemiga cierra el paso): ataca el tramo que le cierra el
## camino; la orden sigue siendo la misma y, al abrirse el paso, vuelve a ir al edificio. `{}` si tiene ruta o no hay tramo.
static func _blocked_building_chase(state: GameState, data: GameData, u: Unit, tb: Building) -> Dictionary:
	if u.flying or tb.barrier != "" or not Defensas.has_enemy_barrier(state, u.owner):
		return {}
	var goals: Array[Vector2i] = _goals_for_building(state, data, u, tb, {})
	if goals.is_empty() or goals.has(u.pos) or not _best_path(state, u.pos, goals, {}, u.flying, u.owner).is_empty():
		return {}
	var wall: Building = Defensas.blocking_barrier_to(state, u, goals)
	if wall == null:
		return {}
	u.path.clear()
	return _chase(u, null, wall)


## Registro de persecución de `u` según su orden de atacar o, sin orden, su ataque automático. `{}` si no persigue
## (la orden no vale y se completa, o no hay objetivo).
static func _chase_of(state: GameState, data: GameData, u: Unit) -> Dictionary:
	var o: Order = u.order
	if o == null or not o.is_active():
		if u.attack > 0 and data.is_military(u.kind):
			# Posturas (#243, parte 5): quieta no se mueve (golpea lo que tenga a alcance en cualquier paso);
			# defensiva persigue poco desde su puesto (donde quedó inactiva) y vuelve; agresiva, como siempre.
			if u.stance == Unit.STANCE_HOLD:
				var h: Dictionary = _chase(u, null, null)
				h["hold"] = true
				return h
			if u.stance == Unit.STANCE_DEFENSIVE and u.post == Unit.NO_HOME:
				u.post = u.pos
			return _auto_target(state, data, u)
		return {}
	if u.stance == Unit.STANCE_DEFENSIVE:
		u.post = Unit.NO_HOME # con una orden, el puesto será donde vuelva a quedar inactiva
	if o.type == Order.TYPE_ATTACK_MOVE:
		# Avanzar atacando (#243, parte 6): como una agresiva, persigue al enemigo más cercano que ve; sin ninguno,
		# sigue hacia su casilla (como mover, en `_process_unit`).
		o.status = Order.STATUS_IN_PROGRESS
		var am: Dictionary = _auto_target(state, data, u) if u.attack > 0 else {}
		if not am.is_empty():
			u.path.clear() # al volver a avanzar recalcula la ruta desde donde esté
		elif u.attack > 0 and data.is_military(u.kind):
			am = _blocked_chase(state, u, o)
		return am
	if o.type != Order.TYPE_ATTACK:
		return {}
	var tb: Building = null
	var tu: Unit = null
	var valid: bool = u.attack > 0
	if o.target_unit_id < 0 and o.target_building_id >= 0:
		tb = state.buildings.get(o.target_building_id)
		valid = valid and tb != null and not tb.is_ruined() and tb.owner != u.owner
	else:
		tu = state.units.get(o.target_unit_id)
		valid = valid and tu != null and not tu.dead and tu.owner != u.owner
	if not valid:
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
		return {}
	o.status = Order.STATUS_IN_PROGRESS
	if tu != null:
		# Perseguir sin hacer trampa (#243, parte 4): `target_pos` es la última casilla donde su bando vio al objetivo.
		if _sees(state, data, u.owner, tu.pos):
			o.target_pos = tu.pos
		elif _cheb(u.pos, o.target_pos) <= 1:
			# Ha llegado a donde lo vio por última vez y no está: lo da por perdido y queda inactiva.
			o.status = Order.STATUS_COMPLETED
			u.path.clear()
			u.state = Unit.State.IDLE
			return {}
	var c: Dictionary = _chase(u, tu, tb)
	if tu != null:
		c["seen"] = o.target_pos
	elif tb != null and u.attack > 0:
		var behind: Dictionary = _blocked_building_chase(state, data, u, tb)
		if not behind.is_empty():
			return behind
	return c


## Camino más corto desde `from` a la más cercana de las casillas `goals` con hueco (sin ellas, vacío).
static func _best_path(state: GameState, from: Vector2i, goals: Array[Vector2i], counts: Dictionary,
		flying: bool = false, who: String = "") -> Array[Vector2i]:
	if flying or goals.size() <= 1:
		var best: Array[Vector2i] = []
		for g in goals:
			if _full(counts, g) and g != from:
				continue
			var p: Array[Vector2i] = _route(state.map, from, g, flying, who)
			if not p.is_empty() and (best.is_empty() or p.size() < best.size()):
				best = p
		return best
	var distances: PackedInt32Array = Pathfinder.distance_field(state.map, from, who)
	var best_goal: Vector2i = Pathfinder.NO_CELL
	var best_distance: int = -1
	for g in goals:
		if g == from or not state.map.in_bounds(g) or _full(counts, g):
			continue
		var distance: int = distances[g.y * state.map.width + g.x]
		if distance > 0 and (best_distance < 0 or distance < best_distance):
			best_goal = g
			best_distance = distance
	if best_goal == Pathfinder.NO_CELL:
		return []
	return _route(state.map, from, best_goal, false, who)


## Rutas ya calculadas en esta fase de movimiento (#243): cada unidad de economía calcula su ruta al planear y otra vez
## al actuar. Clave: recursos agotados en la fase en ese mapa (lo único que cambia el mapa en ella) -> origen y destino,
## así planear (sobre la copia) y actuar comparten las rutas mientras su mapa sea el mismo. Fuera de la fase no se usa.
static var _route_memo: Dictionary = {}
## Casillas que ha liberado cada mapa en esta fase (id de instancia -> texto con las casillas, en orden).
static var _route_freed: Dictionary = {}
static var _route_memo_on: bool = false


## Ruta con caché por fase y propietario; las unidades voladoras ignoran el terreno y las barreras.
static func _route(map: GameMap, from: Vector2i, to: Vector2i, flying: bool = false,
		who: String = "") -> Array[Vector2i]:
	if flying:
		return Flight.path(map, from, to)
	if not _route_memo_on:
		return Pathfinder.find_path(map, from, to, {}, who)
	var by_map: Dictionary = _route_memo.get_or_add(who + "|" + String(_route_freed.get(map.get_instance_id(), "")), {})
	var key := Vector4i(from.x, from.y, to.x, to.y)
	if not by_map.has(key):
		by_map[key] = Pathfinder.find_path(map, from, to, {}, who)
	return (by_map[key] as Array[Vector2i]).duplicate()


## Libera la casilla de un recurso agotado (y lo apunta para la caché de rutas).
static func _free_cell(map: GameMap, cell: Vector2i) -> void:
	map.blocked.erase(cell)
	if _route_memo_on:
		var id: int = map.get_instance_id()
		_route_freed[id] = String(_route_freed.get(id, "")) + "%d,%d;" % [cell.x, cell.y]


## Copia ligera del estado para planear el recorrido de las unidades (#243): unidades y recursos copiados, mapa con
## su propia ocupación y reservas propias; edificios y niebla se comparten porque planear solo los lee.
static func _plan_copy(state: GameState) -> GameState:
	var c := GameState.new()
	c.turn = state.turn
	c.seed = state.seed
	c.next_id = state.next_id
	c.ai_difficulty = state.ai_difficulty
	c.ai_memory = state.ai_memory
	c.map = GameMap.new()
	c.map.width = state.map.width
	c.map.height = state.map.height
	c.map.terrain = state.map.terrain
	c.map.biome = state.map.biome
	c.map.blocked = state.map.blocked.duplicate()
	c.map.gates = state.map.gates
	c.map.version = state.map.version
	c.stocks = state.stocks.duplicate()
	c.rival_stocks = state.rival_stocks.duplicate()
	state.copy_progress_to(c)
	for u: Unit in state.units.values():
		var copy: Unit = Unit.from_dict(u.to_dict())
		copy.path_version = u.path_version
		c.units[u.id] = copy
	for r: ResourceNode in state.resources.values():
		c.resources[r.id] = ResourceNode.from_dict(r.to_dict())
	c.buildings = state.buildings
	c.vision = state.vision
	c.rival_vision = state.rival_vision
	return c


## Recorrido casilla a casilla de cada unidad de `walkers` (ids en orden de prioridad) si hiciera su turno entero:
## se calcula sobre una copia (`_plan_copy`), así que no cambia nada. id -> Array[Vector2i] (sin las que no andan).
static func _plan_walks(state: GameState, data: GameData, walkers: Array, occupied: Dictionary) -> Dictionary:
	var traces: Dictionary = {}
	if walkers.is_empty():
		return traces
	var copy: GameState = _plan_copy(state)
	var occ: Dictionary = occupied.duplicate()
	for id in walkers:
		var trace: Array[Vector2i] = []
		for ev: Dictionary in _process_unit(copy, data, copy.units[id], occ):
			if ev["type"] == "moved":
				trace.append_array(ev["path"])
		if not trace.is_empty():
			traces[id] = trace
	return traces


## Fase de movimiento por pasos simultáneos (#243), previa a los golpes:
## 1. Paso 0: quien persigue (orden de atacar o ataque automático) y ya tiene a su objetivo a alcance apunta su
##    golpe y no se mueve.
## 2. Las demás unidades (mover, recolectar, cultivar, construir, explorar, volver a casa) planean su recorrido del
##    turno sobre una copia (`_plan_walks`), por prioridad rotatoria.
## 3. Pasos 1..N: **todas** avanzan una casilla a la vez con las posiciones del final del paso anterior: las de
##    economía, por su recorrido; el perseguidor, hacia donde está su objetivo (recalcula solo si se ha movido).
##    Tras cada paso, el perseguidor que tiene a su objetivo a alcance apunta su golpe y se para (a distancia, con la
##    visión del final del paso anterior). El golpe se aplica aunque el objetivo se aleje después.
## 4. Acciones de economía (recolectar, depositar, construir, cultivar) por prioridad, desde el inicio del turno y
##    con las casillas que cada una ha andado en los pasos (si no la ha parado nada, su turno entero).
## 5. Casillas llenas: el perseguidor que acaba en una con `_capacity` retrocede por su recorrido.
## `only_id` >= 0 (plan del turno): solo esa unidad se mueve; el resto queda quieto donde está.
static func _move_phase(state: GameState, data: GameData, occupied: Dictionary, only_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_aim_from.clear()
	_aim_step.clear()
	_zoc_stopped.clear()
	_sight_pos.clear()
	_route_memo.clear()
	_route_freed.clear()
	_route_memo_on = true
	var order_ids: Array = _priority_ids(state)
	# Paso 0 (posiciones de inicio): registros de persecución y golpes ya a alcance.
	var chasers: Array[Dictionary] = []
	var chasing: Dictionary = {}
	var walkers: Array = []
	for id in order_ids:
		var u: Unit = state.units[id]
		if u.dead or (only_id >= 0 and id != only_id):
			continue
		var c: Dictionary = _chase_of(state, data, u)
		if c.is_empty():
			walkers.append(id)
			continue
		chasers.append(c)
		chasing[id] = true
	for c in chasers:
		if c.get("hold", false):
			_hold_aim(state, data, c)
		elif _chase_in_reach(state, data, c):
			_chase_aim(c)
	var runners: Array[Unit] = []
	for id in walkers:
		var u: Unit = state.units[id]
		if data.units[u.kind].get("shoots_moving", false) and u.order != null and u.order.is_active() \
				and u.order.type == Order.TYPE_MOVE:
			runners.append(u)
	_moving_aim(state, data, runners, 0)
	# Recorrido planeado de las demás (no cambia el estado).
	var traces: Dictionary = _plan_walks(state, data, walkers, occupied)
	var walked: Dictionary = {} # id -> casillas andadas en los pasos
	var starts: Dictionary = {}
	for id in walkers:
		starts[id] = (state.units[id] as Unit).pos
	# Pasos 1..N.
	var max_steps: int = 0
	for c in chasers:
		if not c["done"] and not c.get("hold", false):
			max_steps = maxi(max_steps, (c["u"] as Unit).steps_left())
	for id in traces:
		max_steps = maxi(max_steps, (traces[id] as Array).size())
	for k in range(1, max_steps + 1):
		# Todos deciden con las posiciones del final del paso anterior (también la visión para disparar).
		_sight_pos.clear()
		var counts: Dictionary = {}
		for u: Unit in state.units.values():
			_sight_pos[u.id] = u.pos
			if not u.dead:
				counts[u.pos] = int(counts.get(u.pos, 0)) + 1
		var moves: Array = [] # [registro, casilla]
		for c in chasers:
			var u: Unit = c["u"]
			if c["done"] or c.get("hold", false) or k > u.steps_left():
				continue
			var tpos: Vector2i = _chase_goal(state, data, c) if c["tu"] != null else Vector2i(-1, -1)
			var path: Array[Vector2i] = c["path"]
			if path.is_empty() or c["path_for"] != tpos:
				var goals: Array[Vector2i]
				if c["tu"] != null:
					goals = _goals_for_unit(state, data, u, tpos, counts)
				else:
					goals = _goals_for_building(state, data, u, c["tb"], counts)
				path = _best_path(state, u.pos, goals, counts, u.flying, u.owner)
				c["path"] = path
				c["path_for"] = tpos
			if path.is_empty():
				c["done"] = true # sin ruta: se queda donde está
				continue
			moves.append([c, path[0]])
		var stepped: Array = [] # ids de las de economía que han andado en este paso
		for id in traces:
			var trace: Array[Vector2i] = traces[id]
			if k <= trace.size() and not _zoc_stopped.has(id):
				(state.units[id] as Unit).pos = trace[k - 1]
				walked[id] = k
				stepped.append(id)
		for m in moves:
			var c: Dictionary = m[0]
			var u: Unit = c["u"]
			u.pos = m[1]
			(c["traveled"] as Array[Vector2i]).append(u.pos)
			(c["path"] as Array[Vector2i]).remove_at(0)
		# Tras el paso: quien tiene a su objetivo a alcance apunta y se para; si no, quien ha entrado en la zona de
		# control de un soldado enemigo (su casilla o una vecina, con las posiciones de final de este paso) se para.
		var sources: Array = _zoc_sources(state, data)
		for m in moves:
			var c: Dictionary = m[0]
			var u: Unit = c["u"]
			if _chase_in_reach(state, data, c):
				_chase_aim(c)
			elif _in_zoc(sources, u.owner, u.pos):
				c["done"] = true
				_zoc_stopped[u.id] = u.pos
		for id in stepped:
			var u: Unit = state.units[id]
			if _in_zoc(sources, u.owner, u.pos):
				_zoc_stopped[id] = u.pos
		# Las quietas golpean a quien entre a su alcance en este paso.
		for c in chasers:
			if c.get("hold", false) and not c["done"]:
				_hold_aim(state, data, c, k)
		_moving_aim(state, data, runners, k)
	_sight_pos.clear()
	# Acciones de economía por prioridad, desde el inicio del turno, con lo andado en los pasos. Los perseguidores
	# vuelven a su casilla de inicio mientras tanto (como al planear) y `occupied` sigue con las de inicio.
	var chaser_pos: Dictionary = {}
	for c in chasers:
		var u: Unit = c["u"]
		chaser_pos[u.id] = u.pos
		u.pos = c["start"]
	for id in walkers:
		(state.units[id] as Unit).pos = starts[id]
	for id in walkers:
		var n: int = (traces[id] as Array).size() if traces.has(id) else 0
		var steps: int = int(walked.get(id, 0))
		# Sin nada que la haya parado, su turno entero (igual que el plan); si no, solo lo andado.
		out.append_array(_process_unit(state, data, state.units[id], occupied, -1 if steps >= n else steps))
	for c in chasers:
		(c["u"] as Unit).pos = chaser_pos[(c["u"] as Unit).id]
	_route_memo_on = false
	_route_memo.clear()
	_route_freed.clear()
	# Casillas llenas y eventos de los perseguidores.
	var settled: Dictionary = {}
	for u: Unit in state.units.values():
		if not chasing.has(u.id) and not u.dead:
			settled[u.pos] = int(settled.get(u.pos, 0)) + 1
	for id in order_ids:
		if not chasing.has(id):
			continue
		var c: Dictionary = {}
		for r in chasers:
			if (r["u"] as Unit).id == id:
				c = r
		var u: Unit = c["u"]
		var traveled: Array[Vector2i] = c["traveled"]
		var n: int = traveled.size()
		while n > 0 and _full_for(state, u, settled, traveled[n - 1]):
			n -= 1
		u.pos = traveled[n - 1] if n > 0 else c["start"]
		settled[u.pos] = int(settled.get(u.pos, 0)) + 1
		traveled.resize(n)
		u.steps_moved_this_turn += n
		u.path.clear()
		if u.attack_unit_id < 0 and u.attack_building_id < 0 and not c.get("hold", false):
			u.state = Unit.State.MOVING_TO_TARGET
		if not traveled.is_empty():
			out.append({"type": "moved", "unit_id": u.id, "from": c["start"], "to": u.pos, "path": traveled})
	occupied.clear()
	for u: Unit in state.units.values():
		if not u.dead:
			occupied[u.pos] = int(occupied.get(u.pos, 0)) + 1
	return out


## La unidad anda ya lo que le toca este turno según su orden, sin esperar a resolverlo: hasta su destino, hasta tener a
## su objetivo a alcance (golpea al resolver) o hasta que se le acaban las casillas. Usa el mismo plan que se dibuja
## (`preview_unit`), así que solo cuenta lo que sabe su dueño, y las demás unidades están donde empezaron el turno. Descubre
## el mapa a su paso y se para en la zona de control de un enemigo que no se veía. Devuelve las casillas andadas.
static func walk_now(state: GameState, data: GameData, unit_id: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var u: Unit = state.units.get(unit_id)
	if u == null or u.fallen_for(u.owner) or u.is_idle() or u.steps_left() == 0 or _delivers_first(state, u):
		return out
	var plan: Dictionary = preview_unit(state, data, unit_id)
	var enemies: Array = []
	for t: Unit in state.units.values():
		if not t.fallen_for(u.owner) and t.attack > 0 and t.owner != u.owner and data.is_military(t.kind):
			enemies.append([t.owner, t.pos_for_others()])
	var stopped: bool = plan.has("zoc_stop")
	for cell: Vector2i in plan["turn"]:
		if _at_work(state, u, out[-1] if not out.is_empty() else u.pos):
			break
		out.append(cell)
		if _in_zoc(enemies, u.owner, cell):
			stopped = stopped or u.order.type != Order.TYPE_ATTACK
			break
	if out.is_empty():
		return out
	if u.steps_used == 0:
		u.turn_pos = u.pos
	u.steps_used = u.move_per_turn if stopped else u.steps_used + out.size()
	u.pos = out[-1]
	u.path.clear()
	var vision: Vision = state.vision_of(u.owner)
	if vision != null:
		vision.discover(out, state, state.mods_of(u.owner, data).vision_radius(u.kind, data.vision_radius(u.kind)))
	return out


## La unidad da ya el golpe de este turno si su orden es atacar (o avanzar atacando) y tiene al objetivo a alcance, y el
## objetivo, si es un soldado que llega hasta ella, contesta con el suyo aunque caiga. Así cada uno pega una vez por turno,
## igual que al resolver. El daño queda apuntado (`wounds`, `backfire`) y se aplica al resolver: para el otro jugador no ha
## pasado nada todavía. Devuelve los golpes y las bajas para enseñarlos.
static func strike_now(state: GameState, data: GameData, unit_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var u: Unit = state.units.get(unit_id)
	if u == null or u.fallen_for(u.owner) or u.struck or u.attack <= 0 or u.is_idle() \
			or not u.order.type in [Order.TYPE_ATTACK, Order.TYPE_ATTACK_MOVE]:
		return out
	var plan: Dictionary = preview_unit(state, data, unit_id)
	var t: Unit = state.units.get(int(plan["aim_unit"]))
	var tb: Building = state.buildings.get(int(plan["aim_building"]))
	if not plan["turn"].is_empty() or (t == null and tb == null):
		return out
	var who: String = u.owner
	# Las de los demás, donde empezaron el turno: es lo que se ve y lo mismo que se calcula al rehacer el turno en red.
	var real: Dictionary = {}
	for o: Unit in state.units.values():
		o.steps_moved_this_turn = o.steps_used if o.owner == who else 0
		if o.owner != who:
			real[o] = o.pos
			o.pos = o.pos_for_others()
	u.struck = true
	var hits: Array[Dictionary] = []
	if t != null:
		hits.append({"a": u, "unit": t, "step": 0, "damage": state.mods_of(who, data).charged_damage(u.kind,
			u.steps_moved_this_turn, UnitTraits.damage(state, data, u, t), data.min_damage())})
		for h in UnitTraits.splash_hits(state, data, u, t):
			if not (h["unit"] as Unit).fallen_for(who):
				hits.append({"a": u, "unit": h["unit"], "step": 0, "damage": h["damage"]})
		if not t.answered and t.attack > 0 and data.is_military(t.kind) and data.can_target(t, u) \
				and _cheb(t.pos, u.pos) <= maxi(data.unit_range(t), 1):
			t.answered = true
			hits.append({"a": t, "unit": u, "step": 0, "damage": UnitTraits.damage(state, data, t, u), "counter": true})
	else:
		hits.append({"a": u, "building": tb, "step": 0, "damage": state.mods_of(who, data).charged_damage(u.kind,
			u.steps_moved_this_turn, UnitTraits.building_damage(state, data, u, tb), data.min_damage())})
	var fresh: Array[Dictionary] = [] # el primer golpe del turno puede desviarse
	for h in hits:
		if h.has("unit") and (h["unit"] as Unit).hp_for(who) == (h["unit"] as Unit).hp:
			fresh.append(h)
	UnitTraits.deflect(data, fresh)
	for h in hits:
		var a: Unit = h["a"]
		var ev: Dictionary = {"type": "attacked", "attacker_id": a.id, "damage": h["damage"], "from": a.pos, "step": 0,
			"ranged": data.unit_range(a) > 1, "seen_by": who}
		if h.has("counter"):
			ev["counter"] = true
		if h.has("unit"):
			var v: Unit = h["unit"]
			ev["victim_id"] = v.id
			ev["to"] = v.pos
			if v.owner == who:
				v.backfire += int(h["damage"])
			else:
				v.wounds += int(h["damage"])
		else:
			ev["building_id"] = tb.id
			ev["to"] = tb.origin
			tb.wounds += int(h["damage"])
		state.strikes.append(ev)
		out.append(ev)
	for h in hits:
		if h.has("unit") and (h["unit"] as Unit).fallen_for(who):
			var v: Unit = h["unit"]
			out.append({"type": "died", "victim_id": v.id, "kind": v.kind, "pos": v.pos, "owner": v.owner})
			if v.owner != who:
				_complete_attacks(state, v.id, -1, who)
	if tb != null and tb.hp_for(who) <= 0:
		_complete_attacks(state, -1, tb.id, who)
	for o: Unit in real:
		o.pos = real[o]
	return out


## Al empezar a resolver: aplica a la vez los golpes que los jugadores dieron al ordenarlos. Los eventos llevan `seen_by`,
## los bandos que ya los vieron, para no enseñárselos otra vez.
static func _apply_strikes(state: GameState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var hurt: Dictionary = {}
	var razed: Dictionary = {}
	for ev: Dictionary in state.strikes:
		ev = ev.duplicate()
		ev["seen_by"] = [ev["seen_by"]]
		if ev.has("victim_id"):
			var v: Unit = state.units.get(int(ev["victim_id"]))
			if v == null:
				continue
			if not hurt.has(v):
				hurt[v] = [Unit.OWNER_PLAYER, Unit.OWNER_RIVAL].filter(func(who: String) -> bool: return v.fallen_for(who))
			v.hp = maxi(v.hp - int(ev["damage"]), 0)
			ev["hp"] = v.hp
		else:
			var b: Building = state.buildings.get(int(ev["building_id"]))
			if b == null or b.is_ruined():
				continue
			b.hp = maxi(b.hp - int(ev["damage"]), 0)
			b.wounds = 0
			ev["hp"] = b.hp
			if b.hp <= 0:
				razed[b] = true
		out.append(ev)
	for v: Unit in hurt:
		if v.hp <= 0:
			for ev in _bury(state, v):
				ev["seen_by"] = hurt[v]
				out.append(ev)
	for v: Unit in hurt:
		v.wounds = 0
		v.backfire = 0
	for b: Building in razed:
		out.append(_ruin(state, b))
	if not razed.is_empty():
		Defensas.take_down_barriers(state)
	state.strikes.clear()
	return out


## ¿Lleva una carga que tiene que entregar antes de ponerse con su orden? Ese viaje se hace al resolver.
static func _delivers_first(state: GameState, u: Unit) -> bool:
	if u.order.type != Order.TYPE_GATHER or u.carry_amount == 0:
		return false
	return u.carry_type != u.order.resource_type or u.carry_amount >= u.carry_capacity


## ¿Está un aldeano en `cell` ya junto a su trabajo? Ahí se queda hasta que se resuelva el turno.
static func _at_work(state: GameState, u: Unit, cell: Vector2i) -> bool:
	match u.order.type:
		Order.TYPE_GATHER:
			return _unit_reach(cell, u.order.target_pos)
		Order.TYPE_BUILD:
			var site: Building = state.buildings.get(u.order.target_building_id)
			return site != null and site.is_adjacent(cell)
		Order.TYPE_FARM:
			var farm: Building = state.buildings.get(u.order.target_building_id)
			return farm != null and farm.occupies(cell)
	return false


## Quien ya anduvo hacia un objetivo que se ha ido este mismo turno (dos personas en red mueven a la vez) recupera su
## movimiento para perseguirlo: si no, dos ejércitos que se buscan se cruzarían sin luchar.
static func _renew_pursuits(state: GameState) -> void:
	for u: Unit in state.units.values():
		if u.steps_used == 0 or u.has_hit() or u.is_idle() or u.order.type != Order.TYPE_ATTACK:
			continue
		var t: Unit = state.units.get(u.order.target_unit_id)
		if t != null and t.steps_used > 0:
			u.steps_used = 0


## Previsualización de la orden de una unidad (#205): sobre una copia de lo que sabe su dueño (`_known_copy`) hace lo
## que haría la resolución con esa unidad y devuelve las casillas que andaría este turno (`turn`) y, si le queda ruta,
## las siguientes (`rest`). No modifica `state` ni usa nada que su dueño no haya visto: el plan puede no coincidir con
## el resultado si hay algo desconocido por el camino.
static func preview_unit(state: GameState, data: GameData, unit_id: int) -> Dictionary:
	var turn: Array[Vector2i] = []
	var rest: Array[Vector2i] = []
	var out: Dictionary = {"turn": turn, "rest": rest, "target": null, "aim_unit": -1, "aim_building": -1}
	if not state.units.has(unit_id) or (state.units[unit_id] as Unit).fallen_for((state.units[unit_id] as Unit).owner):
		return out
	var real: Unit = state.units[unit_id]
	var fog: Vision = state.vision_of(real.owner)
	var copy: GameState = _known_copy(state, data, real.owner)
	_capacity = data.tile_capacity()
	var unit: Unit = copy.units[unit_id]
	unit.path.clear() # la ruta guardada se calculó con el mapa real: el plan la recalcula con lo que se conoce
	var chased: int = unit.order.target_unit_id if unit.order != null and unit.order.is_active() \
			and unit.order.type == Order.TYPE_ATTACK else -1
	if fog != null and state.units.has(chased) and not copy.units.has(chased):
		# Su objetivo, donde lo vio por última vez (lo que sabe el jugador).
		var last: Unit = Unit.from_dict(state.units[chased].to_dict())
		last.pos = unit.order.target_pos
		copy.units[chased] = last
	var occupied: Dictionary = {}
	for c: Unit in copy.units.values():
		occupied[c.pos] = int(occupied.get(c.pos, 0)) + 1
	# Misma resolución por pasos que el turno, con el resto quieto donde está (#243).
	for ev: Dictionary in _move_phase(copy, data, occupied, unit_id):
		if ev.get("type", "") == "moved":
			for cell: Vector2i in ev["path"]:
				turn.append(cell)
	out["aim_unit"] = unit.attack_unit_id
	out["aim_building"] = unit.attack_building_id
	# Zona de control (#243, parte 3): dónde se parará este turno por un soldado enemigo.
	if _zoc_stopped.has(unit_id):
		out["zoc_stop"] = _zoc_stopped[unit_id]
	if unit.order != null and unit.order.is_active():
		for cell: Vector2i in unit.path:
			rest.append(cell)
	var o: Order = real.order
	if o != null and o.is_active() and o.type == Order.TYPE_ATTACK and state.units.has(o.target_unit_id):
		# Objetivo del plan (#220): su casilla (o, si no se ve, la última donde se vio) y si lo golpeará ya este turno.
		var tpos: Vector2i = state.units[o.target_unit_id].pos
		if fog != null and not fog.is_visible(tpos):
			tpos = o.target_pos
		out["target"] = {"unit_id": o.target_unit_id, "pos": tpos,
			"hits": unit.attack_unit_id == o.target_unit_id,
			"range": data.unit_range(unit)}
	return out


## Copia de lo que `who` sabe del mundo, independiente del estado real (el plan puede modificarla): el mapa que
## conoce (`Vision.known_map`), los recursos y edificios ajenos que recuerda, sus edificios y las unidades propias y
## las ajenas que ve ahora. Sin niebla (estados armados a mano) se copia todo.
static func _known_copy(state: GameState, data: GameData, who: String) -> GameState:
	var fog: Vision = state.vision_of(who)
	var c := GameState.new()
	c.turn = state.turn
	c.seed = state.seed
	c.next_id = state.next_id
	c.ai_difficulty = state.ai_difficulty
	c.ai_memory = state.ai_memory
	c.stocks = state.stocks.duplicate()
	c.rival_stocks = state.rival_stocks.duplicate()
	c.vision = state.vision
	c.rival_vision = state.rival_vision
	c.ages = state.ages # las mejoras cuentan en la visión, la carga y los bonus del plan
	c.civs = state.civs
	c.techs = state.techs
	c.dynasty_choices = state.dynasty_choices
	c.advantages = state.advantages
	c.hunt_points = state.hunt_points
	var source: GameMap = state.map if fog == null else fog.known_map(state.map, data)
	c.map = GameMap.new()
	c.map.width = source.width
	c.map.height = source.height
	c.map.terrain = source.terrain
	c.map.biome = source.biome
	c.map.blocked = source.blocked.duplicate()
	for u: Unit in state.units.values():
		if not u.dead and u.fallen_for(who):
			continue
		if fog == null or u.owner == who or fog.is_visible(u.pos_for_others()):
			var known: Unit = Unit.from_dict(u.to_dict())
			known.hp = u.hp_for(who)
			known.wounds = 0
			known.backfire = 0
			if u.owner != who:
				known.pos = u.pos_for_others()
			else:
				known.answered = false # a quién ha contestado lo sabe quien la atacó
			c.units[u.id] = known
	for b: Building in state.buildings.values():
		if fog == null or b.owner == who:
			c.buildings[b.id] = Building.from_dict(b.to_dict())
	if fog == null:
		for r: ResourceNode in state.resources.values():
			c.resources[r.id] = ResourceNode.from_dict(r.to_dict())
		return c
	for id in fog.seen_resources:
		var seen_r: Dictionary = fog.seen_resources[id]
		var r := ResourceNode.new()
		r.id = id
		r.type = seen_r["type"]
		r.pos = seen_r["pos"]
		r.remaining = seen_r["remaining"]
		c.resources[id] = r
	for id in fog.seen_buildings:
		var seen_b: Dictionary = fog.seen_buildings[id]
		if seen_b["owner"] == who:
			continue
		var b := Building.new()
		b.id = id
		b.kind = seen_b["kind"]
		b.owner = seen_b["owner"]
		b.origin = seen_b["origin"]
		b.size = seen_b["size"]
		b.complete = seen_b["complete"]
		b.progress = seen_b["progress"]
		b.effort = seen_b["effort"]
		b.monument_age = int(seen_b.get("monument_age", 0))
		b.walkable = data.is_walkable_building(b.kind)
		b.init_hp(data)
		if bool(seen_b.get("ruined", false)):
			b.hp = 0
		c.buildings[id] = b
	return c
