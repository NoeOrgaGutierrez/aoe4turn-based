class_name TurnResolver
extends RefCounted
## Resolución determinista del turno (research.md, Resolución de turno simultánea).
## No usa azar: el resultado depende solo del estado y de las órdenes.
## Movimiento (US2) y recolección (US3): ir al recurso, extraer, volver al centro urbano,
## depositar y repetir. Se procesa por id ascendente; cada aldeano gasta hasta
## `move_per_turn` pasos y puede extraer una vez por turno.


## Una granja no se agota: se recoge todo lo que da el turno.
const NO_LIMIT: int = 1 << 30

## Civiles por casilla al terminar el turno; tropas, una escuadra (`Squads`) (`tile_capacity` de `data/game_config.json`); se fija en `resolve`.
static var _capacity: int = 4


## Casilla sin hueco para quien pide `room` (`Unit.room`; por defecto, un civil). `occupied` es casilla -> suma de `Unit.load`.
static func _full(occupied: Dictionary, cell: Vector2i, room: int = -1) -> bool:
	return Squads.full(int(occupied.get(cell, 0)), _capacity if room < 0 else room)


## Como `_full` para la unidad `u`: un volador solo comparte una casilla no transitable con nadie (`Flight.is_full`).
static func _full_for(state: GameState, u: Unit, occupied: Dictionary, cell: Vector2i) -> bool:
	if u.flying:
		return Flight.is_full(state.map, occupied, cell, u.room(_capacity))
	return _full(occupied, cell, u.room(_capacity))


## Cambia de casilla a una unidad en el recuento `occupied`.
static func _relocate(occupied: Dictionary, u: Unit, to: Vector2i) -> void:
	occupied[u.pos] = int(occupied.get(u.pos, 0)) - u.load()
	_occupy(occupied, u, to)


static func _occupy(occupied: Dictionary, u: Unit, cell: Vector2i) -> void:
	occupied[cell] = int(occupied.get(cell, 0)) + u.load()


## Casilla -> lo que suman las unidades vivas que hay en ella (`Unit.load`).
static func _loads(units: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for u: Unit in units.values():
		if not u.dead:
			_occupy(out, u, u.pos)
	return out


## Resuelve un turno sobre `state`, lo avanza (+1) y devuelve los eventos para animar.
static func resolve(state: GameState, data: GameData) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if state.winner != "":
		return events # partida acabada (#223): congelada
	_capacity = data.tile_capacity()
	_remove_dead(state)
	for u: Unit in state.units.values():
		u.steps_moved_this_turn = 0
		u.sprung = false
		if u.guard == Unit.REST or not u.is_idle():
			u.guard = "" # el descanso dura un turno; la guardia, hasta que haya otra orden
	var occupied: Dictionary = _loads(state.units)
	events.append_array(Refuge.leave(state, occupied))
	for who in state.work_split:
		if events.any(func(ev: Dictionary) -> bool: return (state.units[ev["unit_id"]] as Unit).owner == who):
			WorkSplit.assign(state, data, who) # los que acaban de salir se ponen en marcha ya
	events.append_array(_move_phase(state, data, occupied))
	for ev in events:
		if ev["type"] == "moved":
			Treasures.claim(state, (state.units[ev["unit_id"]] as Unit).owner, ev["path"])
	events.append_array(_combat(state, data))
	events.append_array(Refuge.leave(state, occupied)) # los de un centro urbano que acaba de caer
	events.append_array(Refuge.enter(state, data, occupied))
	events.append_array(_build(state, data))
	events.append_array(_produce(state, data, occupied))
	events.append_array(_relocate_buildings(state, data))
	events.append_array(_trade_route_income(state, data))
	events.append_array(MilitarySchool.advance(state, data, occupied))
	events.append_array(UnitTraits.end_turn(state, data))
	events.append_array(Rares.update(state, data))
	events.append_array(CivIncome.collect(state, data))
	events.append_array(Treasures.collect(state))
	Exchange.recover(state, data)
	WorldProgression.apply(state, data)
	# Visión con las posiciones ya resueltas (spec 007, FR-003/FR-004/FR-007).
	state.update_visions(data)
	_advance_queues(state, data)
	events.append_array(Territory.apply(state, data))
	var hits: Dictionary = {} # unidad -> quien le ha pegado y sigue vivo
	for ev in events:
		if ev.has("attacker_id") and ev.has("victim_id"):
			var foe: Unit = state.units.get(int(ev["attacker_id"]))
			if foe != null and not foe.dead:
				hits[int(ev["victim_id"])] = foe
	for who in state.work_split:
		var places := WorkSplit.Places.new(state, data, who)
		WorkSplit.assign(state, data, who, hits, places)
		WorkSplit.improve(state, data, who, places)
		WorkSplit.staff(state, data, who)
	events.append_array(Retreat.apply(state, data, events))
	_count_stats(state, events)
	FastMarch.update(state, data)
	state.turn += 1
	events.append_array(_check_victory(state, data))
	return events


## Suma a `state.stats` lo que cuentan los eventos del turno (#223): recogido, producido, perdido y matado.
static func _count_stats(state: GameState, events: Array[Dictionary]) -> void:
	var last_hit: Dictionary = {} # unidad -> bando del último que le pegó
	for ev in events:
		if ev.has("attacker_id") and ev.has("victim_id") and state.units.has(int(ev["attacker_id"])):
			last_hit[int(ev["victim_id"])] = state.units[int(ev["attacker_id"])].owner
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
					state.stats[u.owner]["produced"] += u.men()
			"killed":
				var v: Unit = state.units.get(int(ev["victim_id"]))
				if v != null and state.stats.has(v.owner):
					state.stats[v.owner]["lost"] += v.men()
					var other: String = String(last_hit.get(v.id, ""))
					if state.players.size() == 2:
						other = state.players[1] if v.owner == state.players[0] else state.players[0]
					if state.stats.has(other):
						state.stats[other]["killed"] += v.men()


## Eliminado (#223): sin centro urbano en pie (ni las ruinas ni las obras cuentan) y sin aldeanos vivos, aunque queden soldados.
static func is_eliminated(state: GameState, owner: String) -> bool:
	for b: Building in state.buildings.values():
		if b.owner == owner and b.kind == "town_center" and b.complete and not b.is_ruined():
			return false
	for u: Unit in state.units.values():
		if u.owner == owner and u.kind == "villager" and not u.dead:
			return false
	return true


## true si es una partida entre varios: cada uno tiene o tuvo un centro urbano (también en ruinas, o ya sin ellas). Los estados
## armados a mano para probar otras reglas no la tienen, y así no acaban sin querer. Tampoco acaba la de un solo jugador.
static func _is_match(state: GameState) -> bool:
	var seen: Dictionary = state.lost_center.duplicate()
	for b: Building in state.buildings.values():
		if b.kind == "town_center":
			seen[b.owner] = true
	return state.active_sides().size() > 1 and state.active_players().all(func(who: String) -> bool: return seen.has(who))


## ¿Se rinde la máquina `who`? Lo decide `RivalAIApuros.surrender`.
static func resigns(state: GameState, who: String) -> bool:
	return state.ai.has(who) and bool(state.memory_of(who).get("resigns", false))


## Comprobación de victoria al final del turno (#223): quién cae y, si la partida acaba, evento game_over.
static func _check_victory(state: GameState, data: GameData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _is_match(state):
		return out
	out.append_array(Capital.update(state, data))
	var fallen: Array[String] = state.active_players().filter(func(who: String) -> bool:
		return is_eliminated(state, who) or Capital.expired(state, data, who) or resigns(state, who))
	if fallen.is_empty():
		return out
	state.eliminated.append_array(fallen)
	_decide(state)
	if state.winner != "":
		out.append({"type": "game_over", "winner": state.winner})
		return out
	for who in fallen:
		out.append_array(_disband(state, who))
	return out


## `who` se rinde o se va: cae ya, y la partida acaba si queda un solo equipo o ninguna persona.
static func give_up(state: GameState, who: String) -> void:
	if state.eliminated.has(who):
		return
	state.eliminated.append(who)
	_decide(state)
	if state.winner == "":
		_disband(state, who)


## Gana el último equipo en pie (`winner` es el primero de los suyos que queda). Si ya no queda ninguna persona, la partida acaba
## y gana, de los equipos sin personas, el que más tiene.
static func _decide(state: GameState) -> void:
	var alive: Array[String] = state.active_players()
	if alive.is_empty():
		state.winner = "draw"
	elif state.active_sides().size() == 1:
		state.winner = alive[0]
	elif state.players.any(func(who: String) -> bool: return not state.ai.has(who)) \
			and alive.all(func(who: String) -> bool: return state.ai.has(who)):
		var best: int = -1
		# Con las personas fuera pierden también sus equipos, mientras haya otro: rendirse con un aliado en pie no es ganar.
		var rest: Array[String] = state.active_sides()
		var without_people: Array[String] = rest.filter(func(side: String) -> bool:
			return state.players.all(func(o: String) -> bool: return state.ai.has(o) or not state.allied(o, side)))
		for who in without_people if not without_people.is_empty() else rest:
			var n: int = 0
			for e in state.units.values() + state.buildings.values():
				if e.hp > 0 and state.allied(e.owner, who):
					n += 1
			if n > best:
				best = n
				state.winner = alive.filter(func(o: String) -> bool: return state.allied(o, who))[0]


## Lo que le queda a un jugador eliminado desaparece: sus tropas caen y sus edificios quedan en ruinas.
static func _disband(state: GameState, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"type": "eliminated", "owner": who}]
	for u: Unit in state.units.values():
		if u.owner == who and not u.dead:
			u.hp = 0
			_bury(state, u)
	for b: Building in state.buildings.values():
		if b.owner == who and not b.is_ruined():
			b.hp = 0
			_ruin(state, b)
			b.inside.clear()
	state.work_split.erase(who)
	state.sheltering.erase(who)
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


## ¿Ve el bando `owner` la casilla `cell`? Alguna unidad viva o edificio suyo o de un aliado la tiene dentro de su visión, con las
## posiciones de `_sight_pos` (en los pasos 1..N, las del final del paso anterior) o, sin ellas, las actuales. No usa la
## niebla guardada, que se recalcula al acabar el turno.
static func _sees(state: GameState, data: GameData, owner: String, cell: Vector2i) -> bool:
	for u: Unit in state.units.values():
		if u.dead or not state.allied(u.owner, owner):
			continue
		var r: int = state.mods_of(u.owner, data).vision_radius(u.kind, data.vision_radius(u.kind))
		var d: Vector2i = cell - (_sight_pos.get(u.id, u.pos) as Vector2i)
		if d.x * d.x + d.y * d.y <= r * r:
			return true
	for b: Building in state.buildings.values():
		if not state.allied(b.owner, owner):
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
static func _firing_cells(state: GameState, center: Vector2i, size: Vector2i, r: int, occupied: Dictionary,
		room: int = -1) -> Array[Vector2i]:
	for ring in range(r, 0, -1):
		var out: Array[Vector2i] = []
		for y in range(center.y - ring, center.y + size.y + ring):
			for x in range(center.x - ring, center.x + size.x + ring):
				var c := Vector2i(x, y)
				var dx: int = maxi(maxi(center.x - x, 0), x - (center.x + size.x - 1))
				var dy: int = maxi(maxi(center.y - y, 0), y - (center.y + size.y - 1))
				if maxi(dx, dy) == ring and state.map.is_walkable(c) and not _full(occupied, c, room):
					out.append(c)
		if not out.is_empty():
			return out
	return []


## Ataque automático (#220): una unidad militar inactiva elige al enemigo más cercano por ruta (empate: id
## menor) dentro de su visión y lo persigue; los edificios solo se atacan con una orden. Devuelve su registro de persecución
## (`_chase`) o `{}` si no hay objetivo (entonces vuelve a casa). No cambia sus órdenes.
static func _auto_target(state: GameState, data: GameData, u: Unit) -> Dictionary:
	var anchor: Vector2i = _anchor(u)
	var leash: int = data.ambush_radius() if u.stance == Unit.STANCE_AMBUSH and u.is_idle() else data.defensive_leash()
	var radius: int = state.mods_of(u.owner, data).vision_radius(u.kind, data.vision_radius(u.kind))
	var r2: int = radius * radius
	u.state = Unit.State.IDLE
	var best_unit: Unit = null
	var best_len: int = 0
	var covered: Unit = null # enemigo que ya van a tumbar los que tienen orden: solo si no hay otra cosa
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = state.units[id]
		if t.dead or state.allied(t.owner, u.owner) or not data.can_target(u, t):
			continue
		var d: Vector2i = t.pos - u.pos
		if d.x * d.x + d.y * d.y > r2:
			continue
		if anchor != Unit.NO_POST and _cheb(t.pos, anchor) > leash:
			continue # una defensiva no persigue más allá de su correa
		if (_covered.get(u.owner, {}) as Dictionary).has(id):
			if covered == null or _cheb(u.pos, t.pos) < _cheb(u.pos, covered.pos):
				covered = t
			continue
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
	if best_unit == null:
		best_unit = covered
	return {} if best_unit == null else _chase(u, best_unit, null)


## Punto del que no se aleja una unidad inactiva: el puesto de una defensiva (#243, parte 5) o donde está emboscada. NO_POST = sin correa (agresiva).
static func _anchor(u: Unit) -> Vector2i:
	if u.stance == Unit.STANCE_AMBUSH and u.is_idle():
		return u.pos
	return u.post if u.stance == Unit.STANCE_DEFENSIVE else Unit.NO_POST


## Una unidad inactiva sin enemigos a la vista (o que se ha pasado de su correa) vuelve a su puesto (defensiva)
## y queda quieta.
static func _return_home(state: GameState, u: Unit, occupied: Dictionary, steps: int) -> Array[Dictionary]:
	var anchor: Vector2i = _anchor(u)
	if anchor == Unit.NO_POST or u.pos == anchor:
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
	var blows: Dictionary = _spread_blows(state, data, ids)
	for id in ids:
		var a: Unit = state.units[id]
		if a.dead or a.attack <= 0:
			continue
		# El golpe lo apuntó el movimiento en el paso en que el objetivo entró a alcance (#243): se aplica
		# aunque el objetivo se haya alejado después.
		var parts: Array = blows.get(id, [])
		if parts.is_empty() and a.attack_building_id >= 0:
			parts = [{"building": a.attack_building_id, "men": a.figures()}]
		for part: Dictionary in parts:
			var men: int = part["men"]
			var t: Unit = state.units.get(part.get("unit", -1))
			var tb: Building = state.buildings.get(part.get("building", -1))
			if t != null and not t.dead and not state.allied(t.owner, a.owner):
				hits.append({"a": a, "unit": t, "damage": _share(a, _blow(state, data, a, t), men), "men": men,
					"from": _aimed_from(a), "to": t.pos, "step": _aimed_step(a)})
				for s in UnitTraits.splash_hits(state, data, a, t):
					hits.append({"a": a, "unit": s["unit"], "damage": maxi(_share(a, s["damage"], men), data.min_damage()), "men": men, "splash": true,
						"from": _aimed_from(a), "to": (s["unit"] as Unit).pos, "step": _aimed_step(a)})
			elif tb != null and not tb.is_ruined():
				hits.append({"a": a, "building": tb, "damage": _share(a, _building_blow(state, data, a, tb), men), "men": men,
					"from": _aimed_from(a), "to": tb.origin, "step": _aimed_step(a)})
	UnitTraits.deflect(data, hits)
	for h in hits:
		var a: Unit = h["a"]
		if h.has("unit"):
			var t: Unit = h["unit"]
			out.append({"type": "attacked", "attacker_id": a.id, "victim_id": t.id, "damage": h["damage"], "was": t.hp, "fell": hurt(t, h["damage"]),
				"from": h["from"], "to": t.pos, "hp": t.hp, "ranged": data.unit_range(a) > 1,
				"step": h["step"], "men": h["men"]})
			if h.has("splash"):
				out[-1]["splash"] = true
		else:
			var tb: Building = h["building"]
			var was_standing: bool = tb.hp > 0
			tb.hp = maxi(tb.hp - int(h["damage"]), 0)
			out.append({"type": "attacked", "attacker_id": a.id, "building_id": tb.id, "damage": h["damage"],
				"from": h["from"], "to": tb.origin, "hp": tb.hp, "ranged": data.unit_range(a) > 1,
				"step": h["step"], "men": h["men"]})
			if was_standing and tb.hp <= 0:
				out.append(_ruin(state, tb))
	out.append_array(_counterattack(state, data, hits))
	out.append_array(Defensas.apply_shots(shots))
	Defensas.take_down_barriers(state) # los muros y puertas caídos desaparecen y dejan el paso libre
	for id in ids:
		var u: Unit = state.units[id]
		if u.hp <= 0 and not u.dead:
			out.append_array(_bury(state, u))
			out[-1]["counted"] = true # sus figuras van en el `fell` de los golpes
		u.attack_unit_id = -1
		u.attack_building_id = -1
	return out


## Quita `damage` a `u` y devuelve cuántas figuras caen.
static func hurt(u: Unit, damage: int) -> int:
	var before: int = u.figures()
	u.hp = maxi(u.hp - damage, 0)
	return before - u.figures()


## Lo que pegan `men` figuras de `a` cuando todas juntas harían `damage`.
static func _share(a: Unit, damage: int, men: int) -> int:
	return damage * men / maxi(a.figures(), 1)


## Daño del golpe de `a` a `t` este turno, con todas sus figuras en pie y su carga.
static func _blow(state: GameState, data: GameData, a: Unit, t: Unit) -> int:
	return state.mods_of(a.owner, data).charged_damage(a.kind, a.steps_moved_this_turn, UnitTraits.damage(state, data, a, t),
		data.min_damage())


## Los golpes no se desperdician: cada figura da el suyo. De la primera escuadra que llega (empate: id menor) solo pegan a su
## objetivo las que hacen falta para tumbarlo; las demás, y las de las que llegan después, a quien haya elegido su dueño
## (`Order.spare`) y, si no ha elegido o no llegan, a otro enemigo que tengan a su alcance y al que aún le quede vida: el que menos
## (empate: id menor). Sin otro, a un edificio enemigo a su alcance; y sin él, al suyo.
## Devuelve atacante -> [{"unit" o "building": id, "men": figuras}] y deja apuntado el primero en `attack_unit_id`. En `over`, si se
## da: atacante -> {need: figuras que bastan, men: las que sobran y nadie ha repartido, targets: a quién podrían ir -> daño}.
static func _spread_blows(state: GameState, data: GameData, ids: Array, over: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	var aimed: Dictionary = {} # víctima -> atacantes
	for id in ids:
		var a: Unit = state.units[id]
		if not a.dead and a.attack > 0 and a.attack_unit_id >= 0 and state.units.has(a.attack_unit_id):
			(aimed.get_or_add(a.attack_unit_id, []) as Array).append(a)
			out[id] = []
	var left: Dictionary = {} # unidad -> vida tras los golpes repartidos
	var spare: Array[Dictionary] = []
	for victim_id: int in aimed:
		var t: Unit = state.units[victim_id]
		left[victim_id] = t.hp
		var attackers: Array = aimed[victim_id]
		attackers.sort_custom(func(a: Unit, b: Unit) -> bool:
			return _aimed_step(a) < _aimed_step(b) if _aimed_step(a) != _aimed_step(b) else a.id < b.id)
		for a: Unit in attackers:
			var men: int = a.figures()
			if not data.units[t.kind].has("deflect"):
				men = _needed(state, data, a, t, left[victim_id], men)
			if men > 0:
				left[victim_id] -= _share(a, _blow(state, data, a, t), men)
				out[a.id].append({"unit": victim_id, "men": men})
			if men < a.figures():
				spare.append({"a": a, "men": a.figures() - men})
	for s in spare: # primero, lo que ha elegido cada jugador
		var a: Unit = s["a"]
		if a.is_idle() or a.order.type != Order.TYPE_ATTACK or a.order.target_unit_id < 0:
			continue
		var need: int = a.figures() - int(s["men"])
		for id in a.order.spare:
			var part: int = 0
			var t: Unit = state.units.get(id)
			var b: Building = state.buildings.get(id)
			if id == a.attack_unit_id:
				part = s["men"]
				_add_part(out[a.id], "unit", id, part)
			elif t != null and _may_hit(state, data, a, t, left):
				part = _needed(state, data, a, t, int(left.get(id, t.hp)), s["men"])
				left[id] = int(left.get(id, t.hp)) - _share(a, _blow(state, data, a, t), part)
				_add_part(out[a.id], "unit", id, part)
			elif b != null and not b.is_ruined() and not state.allied(b.owner, a.owner) and _can_hit_building(state, data, a, b):
				part = s["men"]
				_add_part(out[a.id], "building", id, part)
			s["men"] -= part
			if s["men"] <= 0:
				break
		over[a.id] = {"need": need, "men": s["men"]}
	for s in spare:
		if over.has((s["a"] as Unit).id):
			over[s["a"].id]["targets"] = _spare_targets(state, data, s["a"], s["men"], ids, left)
	for s in spare:
		var a: Unit = s["a"]
		var men: int = s["men"]
		while men > 0:
			var best: Unit = null
			for id in ids:
				var t: Unit = state.units[id]
				if not _may_hit(state, data, a, t, left):
					continue
				if best == null or int(left.get(id, t.hp)) < int(left.get(best.id, best.hp)):
					best = t
			if best == null:
				break
			var part: int = _needed(state, data, a, best, int(left.get(best.id, best.hp)), men)
			left[best.id] = int(left.get(best.id, best.hp)) - _share(a, _blow(state, data, a, best), part)
			out[a.id].append({"unit": best.id, "men": part})
			men -= part
		if men == 0:
			continue
		var tb: int = _building_in_reach(state, data, a)
		if tb >= 0:
			out[a.id].append({"building": tb, "men": men})
		elif out[a.id].is_empty():
			out[a.id].append({"unit": a.attack_unit_id, "men": men})
		else:
			out[a.id][0]["men"] += men
	for id in out:
		var first: Dictionary = out[id][0]
		state.units[id].attack_unit_id = int(first.get("unit", -1))
		state.units[id].attack_building_id = int(first.get("building", -1))
	return out


static func _add_part(parts: Array, what: String, id: int, men: int) -> void:
	for p: Dictionary in parts:
		if int(p.get(what, -1)) == id:
			p["men"] += men
			return
	parts.append({what: id, "men": men})


## ¿Puede ir a `t` un golpe sobrante de `a`? `left`: vida que le queda a cada uno tras los golpes ya repartidos.
static func _may_hit(state: GameState, data: GameData, a: Unit, t: Unit, left: Dictionary) -> bool:
	return not t.dead and not state.allied(t.owner, a.owner) and int(left.get(t.id, t.hp)) > 0 and data.can_target(a, t) \
		and _can_hit(state, data, a, t.pos)


## A quién podrían ir `men` golpes sobrantes de `a`: id de unidad o de edificio -> lo que le quitarían.
static func _spare_targets(state: GameState, data: GameData, a: Unit, men: int, ids: Array, left: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	if men <= 0:
		return out
	for id in ids:
		var t: Unit = state.units[id]
		if _may_hit(state, data, a, t, left):
			out[id] = _share(a, _blow(state, data, a, t), _needed(state, data, a, t, int(left.get(id, t.hp)), men))
	for b: Building in state.buildings.values():
		if not state.allied(b.owner, a.owner) and b.owner != Unit.OWNER_NEUTRAL and not b.is_ruined() and _can_hit_building(state, data, a, b):
			out[b.id] = _share(a, _building_blow(state, data, a, b), men)
	return out


## Daño del golpe de `a` al edificio `b` este turno, con todas sus figuras en pie y su carga.
static func _building_blow(state: GameState, data: GameData, a: Unit, b: Building) -> int:
	return state.mods_of(a.owner, data).charged_damage(a.kind, a.steps_moved_this_turn, UnitTraits.building_damage(state, data, a, b),
		data.min_damage())


## De `men` figuras de `a`, las que bastan para quitarle a `t` los `hp` puntos que le quedan (todas si no llegan).
static func _needed(state: GameState, data: GameData, a: Unit, t: Unit, hp: int, men: int) -> int:
	if hp <= 0:
		return 0
	var all: int = _blow(state, data, a, t)
	for n in range(1, men):
		if _share(a, all, n) >= hp:
			return n
	return men


## El edificio enemigo de id menor que `a` puede golpear sin moverse; -1 si no hay.
static func _building_in_reach(state: GameState, data: GameData, a: Unit) -> int:
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if not state.allied(b.owner, a.owner) and b.owner != Unit.OWNER_NEUTRAL and not b.is_ruined() \
				and _can_hit_building(state, data, a, b):
			return id
	return -1


## Marca muerta a `u` (vida 0): suelta su carga y su orden, y quien la atacaba da la suya por cumplida.
static func _bury(state: GameState, u: Unit) -> Array[Dictionary]:
	u.dead = true
	u.carry_amount = 0
	u.carry_type = ""
	u.cargo_to = ""
	u.path.clear()
	u.queue.clear()
	u.state = Unit.State.IDLE
	if u.order != null and u.order.is_active():
		u.order.status = Order.STATUS_CANCELLED
	_complete_attacks(state, u.id, -1)
	return [{"type": "killed", "victim_id": u.id, "pos": u.pos},
		{"type": "died", "victim_id": u.id, "kind": u.kind, "pos": u.pos, "owner": u.owner}]


## Deja en ruinas un edificio sin vida: pierde la cola y quien lo atacaba da su orden por cumplida.
static func _ruin(state: GameState, b: Building) -> Dictionary:
	b.queue.clear()
	Trade.close(state, b)
	Building.release_builders(state, b.id)
	if b.repairing:
		Ruins.stop_repair(b)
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
		if v.attack_unit_id >= 0 or v.attack_building_id >= 0:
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
			counters.append({"a": v, "unit": best, "damage": UnitTraits.damage(state, data, v, best), "men": v.figures()})
	for h in counters:
		var a: Unit = h["a"]
		var t: Unit = h["unit"]
		out.append({"type": "attacked", "attacker_id": a.id, "victim_id": t.id, "damage": h["damage"], "was": t.hp, "fell": hurt(t, h["damage"]),
			"from": a.pos, "to": t.pos, "hp": t.hp, "ranged": data.unit_range(a) > 1, "counter": true, "men": h["men"]})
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


## Orden de ponerse a salvo: camina hasta la puerta; entra tras los golpes (`Refuge.enter`).
static func _shelter_walk(state: GameState, u: Unit, occupied: Dictionary, steps: int) -> Array[Dictionary]:
	var b: Building = state.buildings.get(u.order.target_building_id)
	if b == null or b.is_ruined():
		_cancel(u)
		return []
	u.order.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	if b.is_adjacent(u.pos):
		return []
	u.state = Unit.State.MOVING_TO_TARGET
	var start: Vector2i = u.pos
	var traveled: Array[Vector2i] = []
	_walk(state, u, b.adjacent_cells(), occupied, steps, traveled)
	if traveled.is_empty():
		return []
	return [{"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled}]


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
		var before: int = b.progress
		b.progress = mini(b.progress + contributors, b.effort)
		if b.repairing:
			Ruins.gain_hp(b, before)
		if b.progress < b.effort:
			continue
		b.complete = true
		b.repairing = false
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
	elif mode == "gather" and state.work_split.has(b.owner):
		WorkSplit.start_at(state, data, b, builders)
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
	var cell: Vector2i = _spawn_cell(state, b, occupied, Squads.room_of(data, kind))
	if cell == Pathfinder.NO_CELL:
		return {}
	var u: Unit = Unit.create(state.new_id(), kind, cell, data)
	u.owner = b.owner
	state.mods_of(b.owner, data).apply_to_unit(u)
	state.units[u.id] = u
	_occupy(occupied, u, cell)
	u.order = _rally_order(state, data, b, u, occupied)
	if Trade.is_trader(data, kind):
		Trade.start(u, b.id)
	if data.is_military(kind):
		if int(b.rally.get("army", 0)) != 0 and state.units.values().any(func(o: Unit) -> bool:
				return o.army == int(b.rally["army"]) and o.owner == b.owner and not o.dead):
			u.army = int(b.rally["army"])
		state.troops_made[b.owner] = int(state.troops_made.get(b.owner, 0)) + u.men()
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
	for owner in state.players:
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
		villagers += Refuge.count_inside(state, owner)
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
		if not state.resources.has(o.target_resource_id) and _next_resource(state, data, o, u.owner) == null:
			return null
		u.state = Unit.State.GATHERING
		return o
	var taken: Dictionary = occupied.duplicate()
	taken[u.pos] = int(taken.get(u.pos, 0)) - u.load()
	var cell: Vector2i = Pathfinder.nearest_with_room(state.map, pos, taken, u.room(_capacity), u.owner)
	if cell == Pathfinder.NO_CELL or cell == u.pos:
		return null
	o.type = Order.TYPE_MOVE
	o.target_pos = cell
	u.state = Unit.State.MOVING_TO_TARGET
	return o


## Casilla adyacente con hueco y transitable más cercana (Chebyshev) al punto de reunión; sin él,
## menor y y luego menor x. Empate: menor y, luego menor x. NO_CELL si no hay ninguna.
static func _spawn_cell(state: GameState, b: Building, occupied: Dictionary, room: int = -1) -> Vector2i:
	if room < 0:
		room = _capacity
	var has_ref: bool = not b.rally.is_empty()
	var ref := Vector2i.ZERO
	if has_ref:
		ref = Building.rally_cell(state, b)
	var best: Vector2i = Pathfinder.NO_CELL
	var best_d: int = 0
	for p in b.adjacent_cells():
		if not state.map.is_walkable(p) or _full(occupied, p, room):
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
		var q: Vector2i = Pathfinder.nearest_with_room(state.map, p, occupied, room, b.owner)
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
		steps = u.pace()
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
	if o.type == Order.TYPE_SHELTER:
		return _shelter_walk(state, u, occupied, steps)
	if o.type == Order.TYPE_EXPLORE:
		return _explore_unit(state, data, u, occupied, steps)
	if o.type == Order.TYPE_TRADE:
		return Trade.step(state, data, u, occupied, steps)
	if o.type == Order.TYPE_ATTACK:
		return out # la persecución se resuelve por pasos (`_move_phase`)
	var ev: Dictionary = _move_unit(state, u, occupied, steps)
	# Con otro destino encolado, lo que le quede de movimiento lo gasta en ir hacia él: no se para en cada punto.
	while not u.order.is_active() and not u.queue.is_empty() and u.queue[0].type in [Order.TYPE_MOVE, Order.TYPE_ATTACK_MOVE]:
		var done: int = ev["path"].size() if not ev.is_empty() else 0
		var left: int = mini(steps, u.pace()) - done
		if left <= 0:
			break
		_start_next(state, u)
		var more: Dictionary = _move_unit(state, u, occupied, mini(left, u.pace()))
		if ev.is_empty():
			ev = more
		elif not more.is_empty():
			(ev["path"] as Array[Vector2i]).append_array(more["path"])
			ev["to"] = more["to"]
	if not ev.is_empty():
		out.append(ev)
	return out


## Pasa a la siguiente orden encolada que aún se pueda hacer (un objetivo que ya ha caído se salta).
static func _start_next(state: GameState, u: Unit) -> void:
	while not u.queue.is_empty():
		var o: Order = u.queue.pop_front()
		if o.type == Order.TYPE_ATTACK:
			var foe: Unit = state.units.get(o.target_unit_id)
			var b: Building = state.buildings.get(o.target_building_id)
			if (foe == null or foe.dead or state.allied(foe.owner, u.owner)) \
					and (b == null or b.is_ruined() or state.allied(b.owner, u.owner)):
				continue
		u.order = o
		u.path.clear()
		u.state = Unit.State.MOVING_TO_TARGET
		return


## Al acabar el turno, quien ha terminado su orden empieza la siguiente. Los objetivos encolados que se ven se siguen, para ir
## después a donde se vieron por última vez.
static func _advance_queues(state: GameState, data: GameData) -> void:
	for u: Unit in state.units.values():
		if u.dead or u.queue.is_empty():
			continue
		for o in u.queue:
			var foe: Unit = state.units.get(o.target_unit_id)
			if foe != null and not foe.dead and _sees(state, data, u.owner, foe.pos):
				o.target_pos = foe.pos
		if u.is_idle():
			_start_next(state, u)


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
		steps = u.pace()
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
					if Squads.full(int(occupied[cell]) - (u.load() if cell == u.pos else 0), u.room(_capacity)):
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
			_relocate(occupied, u, traveled[n - 1])
			u.pos = traveled[n - 1]
			u.path = u.path.slice(n)
		if u.path.is_empty() and u.pos != o.target_pos and not u.flying \
				and not map.is_walkable_for(o.target_pos, u.owner):
			o.target_pos = u.pos
		if u.pos == o.target_pos and (Squads.full(int(occupied.get(u.pos, 0)) - u.load(), u.room(_capacity)) \
				or (u.flying and not map.is_walkable(u.pos) and int(occupied.get(u.pos, 0)) > u.load())):
			_settle_full_target(state, u, occupied, traveled)
	if o.status == Order.STATUS_COMPLETED or (o.is_active() and u.pos == o.target_pos):
		o.status = Order.STATUS_COMPLETED
		u.path.clear()
		u.state = Unit.State.IDLE
	if traveled.is_empty():
		return {}
	u.steps_moved_this_turn += traveled.size()
	return {"type": "moved", "unit_id": u.id, "from": start, "to": u.pos, "path": traveled}


## Destino sin hueco (la unidad ya cuenta en `occupied`): pasa a la casilla con hueco más cercana por
## ruta (desempate: menor y, menor x) y se da por llegada; los pasos de más se suman a la ruta del evento.
static func _settle_full_target(state: GameState, u: Unit, occupied: Dictionary, traveled: Array[Vector2i]) -> void:
	var counts: Dictionary = occupied.duplicate()
	counts[u.pos] = int(counts[u.pos]) - u.load()
	var cell: Vector2i = Flight.landing_cell(state.map, u.pos, counts, u.room(_capacity)) if u.flying \
		else Pathfinder.nearest_with_room(state.map, u.pos, counts, u.room(_capacity), u.owner)
	if cell == Pathfinder.NO_CELL or cell == u.pos:
		return
	traveled.append_array(_route(state.map, u.pos, cell, u.flying, u.owner))
	_relocate(occupied, u, cell)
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
		steps = u.pace()
	var gathered: bool = false
	o.status = Order.STATUS_IN_PROGRESS
	u.path.clear()
	for _i in 64:
		var res: ResourceNode = state.resources.get(o.target_resource_id)
		if res == null:
			if o.auto and state.work_split.has(u.owner):
				res = WorkSplit.next_resource(state, data, u, o.resource_type)
				if res != null:
					o.target_resource_id = res.id
					o.target_pos = res.pos
			else:
				res = _next_resource(state, data, o, u.owner)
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
		# El turno que llena la carga se recoge entero, aunque pase de `carry_capacity`: si no, las mejoras de recogida se perderían.
		var rate: int = int(u.gather_rate.get(res.type, 0))
		if state.ai.has(u.owner):
			rate = data.ai_gather(rate, state.ai[u.owner])
		var amount: int = Progress.gather_amount(state, data, u.owner, res.type, rate,
			res.remaining, UnitTraits.gather_permille(state, data, u))
		if amount <= 0:
			break
		u.carry_type = res.type
		u.carry_amount += amount
		if not data.is_endless(res.type, res.kind):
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


## Viaje de depósito: camina al depósito más cercano por ruta que acepte la carga y deposita. Devuelve
## los pasos usados, o -1 si no hay depósito válido o no llega este turno (carga y orden intactas).
static func _deposit_trip(state: GameState, data: GameData, u: Unit, occupied: Dictionary,
		steps: int, traveled: Array[Vector2i], rest: Array[Dictionary]) -> int:
	u.state = Unit.State.RETURNING
	var depots: Array[Building] = _depots(state, data, u.carry_type, u.owner)
	var there := func() -> bool: return depots.any(func(b: Building) -> bool: return b.is_adjacent(u.pos))
	var used: int = 0
	if not there.call():
		var goals: Array[Vector2i] = []
		for b in depots:
			goals.append_array(b.adjacent_cells())
		used = _walk(state, u, goals, occupied, steps, traveled)
		if not there.call():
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
		steps = u.pace()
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
		if state.ai.has(u.owner):
			food = data.ai_gather(food, state.ai[u.owner])
		var amount: int = Progress.gather_amount(state, data, u.owner, "food", food, NO_LIMIT,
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
				if state.map.is_walkable_for(cell, u.owner) and (u.flying or Pathfinder.reaches(state.map, u.pos, cell, u.owner)):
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
static func _next_resource(state: GameState, data: GameData, o: Order, owner: String = Unit.OWNER_PLAYER) -> ResourceNode:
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


## Edificios terminados de `owner` que aceptan `type`, por id.
static func _depots(state: GameState, data: GameData, type: String, owner: String) -> Array[Building]:
	var out: Array[Building] = []
	var ids: Array = state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = state.buildings[id]
		if b.owner == owner and b.complete and not b.is_ruined() and state.mods_of(owner, data).accepts_type(b.kind, type):
			out.append(b)
	return out


## Casillas a las que ir para golpear a la unidad en `at`: las vecinas (cuerpo a cuerpo) o las del anillo de su
## alcance. Si está en alcance pero no la ve (niebla), se acerca como un cuerpo a cuerpo hasta verla.
static func _goals_for_unit(state: GameState, data: GameData, u: Unit, at: Vector2i, occupied: Dictionary) -> Array[Vector2i]:
	var r: int = data.unit_range(u)
	if r > 1 and u.squad > 0 and _cheb(u.pos, at) <= r and _full(occupied, u.pos, Squads.LOAD) and _sees(state, data, u.owner, at):
		var near: Array[Vector2i] = [] # a tiro, pero en la casilla de otra escuadra: a la libre más cercana desde la que llegue
		for y in range(at.y - r, at.y + r + 1):
			for x in range(at.x - r, at.x + r + 1):
				var c := Vector2i(x, y)
				if c != at and state.map.is_walkable(c) and not _full(occupied, c, Squads.LOAD):
					near.append(c)
		if not near.is_empty():
			return near
	if r > 1 and _cheb(u.pos, at) > r:
		var cells: Array[Vector2i] = _firing_cells(state, at, Vector2i.ONE, r, occupied, u.room(_capacity))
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


## Desde esta distancia, `_walk` mide los pasos a todos sus destinos de una vez.
const FIELD_FROM := 6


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
		if not _full(occupied, goals[i], u.room(_capacity)) and goals[i] != u.pos:
			near.append([_cheb(u.pos, goals[i]), i])
	near.sort()
	var best: Array[Vector2i] = []
	var best_i: int = -1
	if near.size() > 1 and int(near[0][0]) >= FIELD_FROM and not u.flying:
		# Lejos, medir los pasos a todas de una vez cuesta menos que una ruta a cada una; sale la misma.
		var field: PackedInt32Array = Pathfinder.distance_field(state.map, u.pos, u.owner)
		var closest: Array = []
		for n: Array in near:
			var g: Vector2i = goals[n[1]]
			var d: int = field[g.y * state.map.width + g.x] if state.map.is_walkable_for(g, u.owner) else -1
			if d > 0 and (closest.is_empty() or d < closest[0] or (d == closest[0] and n[1] < closest[1])):
				closest = [d, n[1]]
		near = [] if closest.is_empty() else [closest]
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
		_relocate(occupied, u, best[n - 1])
		u.pos = best[n - 1]
		u.steps_moved_this_turn += n
	return n


## Casilla desde la que cada unidad apuntó su golpe este turno (id -> casilla), para el evento `attacked`.
static var _aim_from: Dictionary = {}
## Unidades paradas por zona de control este turno (id -> casilla), para el plan del turno (#243, parte 3).
static var _zoc_stopped: Dictionary = {}


## Bando -> enemigos que este turno ya tumban los suyos con orden de atacarles, si no se mueven: las tropas sin orden buscan antes a
## otros enemigos.
static var _covered: Dictionary = {}


static func _find_covered(state: GameState, data: GameData) -> void:
	_covered.clear()
	var left: Dictionary = {} # [bando, enemigo] -> vida que le queda
	for a: Unit in state.units.values():
		if a.dead or a.attack <= 0 or a.is_idle() or a.order.type != Order.TYPE_ATTACK:
			continue
		var t: Unit = state.units.get(a.order.target_unit_id)
		if t == null or t.dead or data.units[t.kind].has("deflect") or not data.can_target(a, t) \
				or _cheb(a.pos, t.pos) - data.unit_range(a) > a.pace():
			continue
		var key: Array = [a.owner, t.id]
		left[key] = int(left.get(key, t.hp)) - _blow(state, data, a, t)
		if left[key] <= 0:
			(_covered.get_or_add(a.owner, {}) as Dictionary)[t.id] = true


## Soldados que crean zona de control (#243): unidades vivas, militares y con ataque. Lista de [equipo (`side_of`), casilla].
static func _zoc_sources(state: GameState, data: GameData) -> Array:
	var out: Array = []
	for t: Unit in state.units.values():
		if not t.dead and t.attack > 0 and data.is_military(t.kind):
			out.append([state.side_of(t.owner), t.pos])
	return out


## ¿Está `cell` en la zona de control de un soldado enemigo de `side` (su casilla o una de las 8 vecinas)?
static func _in_zoc(sources: Array, side: String, cell: Vector2i) -> bool:
	for src in sources:
		if src[0] != side and _cheb(src[1], cell) <= 1:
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
	return {"u": u, "tu": tu, "tb": tb, "start": u.pos, "traveled": [] as Array[Vector2i], "done": false, "queue": false,
		"left": u.pace(),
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
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = state.units[id]
		if not t.dead and not state.allied(t.owner, u.owner) and data.can_target(u, t) and _can_hit(state, data, u, t.pos):
			c["tu"] = t
			_chase_aim(c)
			_aim_step[u.id] = step
			return


## Emboscada: si un enemigo a la vista ha llegado a `ambush.radius` casillas de `c` en este paso, salta sobre el más cercano (empate: id
## menor). Le pega ya si lo tiene a alcance; si no, le quedan los pasos justos para llegar.
static func _spring(state: GameState, data: GameData, c: Dictionary, step: int) -> void:
	var u: Unit = c["u"]
	var best: Unit = null
	var ids: Array = state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = state.units[id]
		if not t.dead and not state.allied(t.owner, u.owner) and data.can_target(u, t) and _cheb(u.pos, t.pos) <= data.ambush_radius() \
				and (best == null or _cheb(u.pos, t.pos) < _cheb(u.pos, best.pos)) and _sees(state, data, u.owner, t.pos):
			best = t
	if best == null:
		return
	c["ambush"] = false
	c["hold"] = false
	c["tu"] = best
	c["seen"] = best.pos
	c["left"] = step + data.ambush_radius()
	u.sprung = true
	if _chase_in_reach(state, data, c):
		_chase_aim(c)
		_aim_step[u.id] = step


static func _has_aim(u: Unit) -> bool:
	return u.attack_unit_id >= 0 or u.attack_building_id >= 0


## Unidades que disparan sin pararse (`shoots_moving`, mangudai) y van con la orden de mover: la que aún no ha apuntado
## este turno apunta al enemigo más cercano a su alcance (empate: id menor) y sigue su camino.
static func _moving_aim(state: GameState, data: GameData, runners: Array[Unit], step: int) -> void:
	var ids: Array = state.units.keys()
	ids.sort()
	for u in runners:
		if u.attack_unit_id >= 0:
			continue
		var best: Unit = null
		for id in ids:
			var t: Unit = state.units[id]
			if not t.dead and not state.allied(t.owner, u.owner) and data.can_target(u, t) and _can_hit(state, data, u, t.pos) \
					and (best == null or _cheb(u.pos, t.pos) < _cheb(u.pos, best.pos)):
				best = t
		if best != null:
			u.attack_unit_id = best.id
			_aim_from[u.id] = u.pos
			_aim_step[u.id] = step


## Apunta el golpe de `c` (se aplicará en la fase de golpes) y la detiene este turno.
static func _chase_aim(c: Dictionary) -> void:
	var u: Unit = c["u"]
	if c["tu"] != null:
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
		goals = _firing_cells(state, b.origin, b.size, data.unit_range(u), occupied, u.room(_capacity))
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
			if u.stance == Unit.STANCE_DEFENSIVE and u.post == Unit.NO_POST:
				u.post = u.pos
			var found: Dictionary = _auto_target(state, data, u)
			if found.is_empty() and u.stance == Unit.STANCE_AMBUSH: # espera; `_spring` la suelta si alguien se acerca en algún paso
				found = _chase(u, null, null)
				found["hold"] = true
				found["ambush"] = true
			return found
		return {}
	if u.stance == Unit.STANCE_DEFENSIVE:
		u.post = Unit.NO_POST # con una orden, el puesto será donde vuelva a quedar inactiva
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
		valid = valid and tb != null and not tb.is_ruined() and not state.allied(tb.owner, u.owner)
	else:
		tu = state.units.get(o.target_unit_id)
		valid = valid and tu != null and not tu.dead and not state.allied(tu.owner, u.owner)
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


## Camino más corto desde `from` a la más cercana de las casillas `goals` con hueco (sin ellas, vacío). A igual distancia, fuera del vado.
static func _best_path(state: GameState, from: Vector2i, goals: Array[Vector2i], counts: Dictionary,
		flying: bool = false, who: String = "", room: int = -1) -> Array[Vector2i]:
	if flying or goals.size() <= 1:
		var best: Array[Vector2i] = []
		for g in goals:
			if _full(counts, g, room) and g != from:
				continue
			var p: Array[Vector2i] = _route(state.map, from, g, flying, who)
			if not p.is_empty() and (best.is_empty() or p.size() < best.size()):
				best = p
		return best
	var distances: PackedInt32Array = Pathfinder.distance_field(state.map, from, who)
	var best_goal: Vector2i = Pathfinder.NO_CELL
	var best_distance: int = -1
	for g in goals:
		if g == from or not state.map.in_bounds(g) or _full(counts, g, room):
			continue
		var distance: int = distances[g.y * state.map.width + g.x]
		if distance > 0 and (best_distance < 0 or distance < best_distance or (distance == best_distance \
				and state.map.get_terrain(best_goal) == GameMap.TERRAIN_FORD and state.map.get_terrain(g) != GameMap.TERRAIN_FORD)):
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
	c.map = GameMap.new()
	c.map.width = state.map.width
	c.map.height = state.map.height
	c.map.terrain = state.map.terrain
	c.map.biome = state.map.biome
	c.map.blocked = state.map.blocked.duplicate()
	c.map.gates = state.map.gates
	c.map.sides = state.sides
	c.map.version = state.map.version
	state.copy_progress_to(c)
	for u: Unit in state.units.values():
		var copy: Unit = Unit.from_dict(u.to_dict())
		copy.path_version = u.path_version
		c.units[u.id] = copy
	for r: ResourceNode in state.resources.values():
		c.resources[r.id] = ResourceNode.from_dict(r.to_dict())
	c.buildings = state.buildings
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
## 5. Casillas llenas: el perseguidor que acaba en una sin hueco retrocede por su recorrido (`_settle`).
## Con `only` (plan del turno), solo se mueven esas unidades; el resto queda quieto donde está.
static func _move_phase(state: GameState, data: GameData, occupied: Dictionary, only: Array[int] = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	_aim_from.clear()
	_aim_step.clear()
	_zoc_stopped.clear()
	_sight_pos.clear()
	_route_memo.clear()
	_route_freed.clear()
	_route_memo_on = true
	var order_ids: Array = _priority_ids(state)
	_find_covered(state, data)
	# Paso 0 (posiciones de inicio): registros de persecución y golpes ya a alcance.
	var chasers: Array[Dictionary] = []
	var chasing: Dictionary = {}
	var walkers: Array = []
	for id in order_ids:
		var u: Unit = state.units[id]
		if u.dead or (not only.is_empty() and not only.has(id)):
			continue
		var c: Dictionary = _chase_of(state, data, u)
		if c.is_empty():
			walkers.append(id)
			continue
		chasers.append(c)
		chasing[id] = true
	for c in chasers:
		if c.get("hold", false):
			if not c.get("ambush", false):
				_hold_aim(state, data, c)
		elif _chase_in_reach(state, data, c):
			_chase_aim(c)
	_front_first(state, walkers)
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
	var starts: Dictionary = {} # id -> casilla al empezar los pasos
	for id in walkers:
		starts[id] = (state.units[id] as Unit).pos
	# Pasos 1..N.
	var max_steps: int = 0
	for c in chasers:
		if not c["done"] and not c.get("hold", false):
			max_steps = maxi(max_steps, int(c["left"]))
	for id in traces:
		max_steps = maxi(max_steps, (traces[id] as Array).size())
	if max_steps > 0 and chasers.any(func(c: Dictionary) -> bool: return c.get("ambush", false)):
		max_steps += data.ambush_radius() # quien salta en el último paso aún llega
	for k in range(1, max_steps + 1):
		# Todos deciden con las posiciones del final del paso anterior (también la visión para disparar).
		_sight_pos.clear()
		var running: Dictionary = {} # quienes siguen andando: su casilla no está cogida
		for c in chasers:
			if not c["done"] and k <= int(c["left"]) and not c.get("hold", false):
				running[(c["u"] as Unit).id] = true
		for id in traces:
			if k <= (traces[id] as Array).size() and not _zoc_stopped.has(id):
				running[id] = true
		var counts: Dictionary = {}
		for u: Unit in state.units.values():
			_sight_pos[u.id] = u.pos
			if not u.dead and not (u.squad > 0 and running.has(u.id)):
				_occupy(counts, u, u.pos)
		for c in chasers: # y cada escuadra guarda la casilla a la que va
			if (c["u"] as Unit).squad > 0 and running.has((c["u"] as Unit).id) and not (c["path"] as Array).is_empty() and not c["queue"]:
				_occupy(counts, c["u"], (c["path"] as Array).back())
		var foes: Array = _zoc_sources(state, data)
		var moves: Array = [] # [registro, casilla]
		for c in chasers:
			var u: Unit = c["u"]
			if c["done"] or k > int(c["left"]) or c.get("hold", false):
				continue
			var tpos: Vector2i = _chase_goal(state, data, c) if c["tu"] != null else Vector2i(-1, -1)
			var path: Array[Vector2i] = c["path"]
			if not path.is_empty() and not c["queue"] and u.squad > 0:
				counts[path.back()] = int(counts[path.back()]) - u.load()
				if _full(counts, path.back(), Squads.LOAD) or _through_line(state, u, path, counts, foes):
					path = []
				else:
					_occupy(counts, u, path.back())
			if path.is_empty() or c["path_for"] != tpos:
				if not path.is_empty() and not c["queue"] and u.squad > 0:
					counts[path.back()] = int(counts[path.back()]) - u.load()
				var goals: Array[Vector2i]
				if c["tu"] != null:
					goals = _goals_for_unit(state, data, u, tpos, counts)
				else:
					goals = _goals_for_building(state, data, u, c["tb"], counts)
				path = _best_path(state, u.pos, goals, counts, u.flying, u.owner, u.room(_capacity))
				c["queue"] = false
				if u.squad > 0 and not u.flying:
					if _through_line(state, u, path, counts, foes):
						path = _around(state, u, goals, counts, foes, path.size() + DETOUR)
					if path.is_empty(): # todo cogido: se acerca lo que pueda y espera su turno detrás
						path = _best_path(state, u.pos, goals, {}, false, u.owner)
						c["queue"] = true
				if c["tu"] != null:
					var behind: Array[Vector2i] = _flank_path(state, data, c, tpos, chasers, running, counts, foes, int(c["left"]) - k + 1)
					if not behind.is_empty():
						path = behind
						c["queue"] = false
				if u.squad > 0 and not path.is_empty() and not c["queue"]:
					_occupy(counts, u, path.back())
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
		var held: Dictionary = {}
		for u: Unit in state.units.values():
			if u.squad > 0 and not u.dead and not running.has(u.id):
				_occupy(held, u, u.pos)
		for m in moves:
			var c: Dictionary = m[0]
			var u: Unit = c["u"]
			if _chase_in_reach(state, data, c) and _claim(state, held, u):
				_chase_aim(c)
			elif _in_zoc(sources, state.side_of(u.owner), u.pos):
				c["done"] = true
				_zoc_stopped[u.id] = u.pos
				_claim(state, held, u)
		# Al que ya se ha parado sin pegar y le llega su objetivo, le pega.
		for c in chasers:
			var u: Unit = c["u"]
			if not c.get("hold", false) and not _has_aim(u) and (c["done"] or k >= int(c["left"])) and _chase_in_reach(state, data, c) \
					and (not running.has(u.id) or _claim(state, held, u)):
				_chase_aim(c)
				_aim_step[u.id] = k
		for id in stepped:
			var u: Unit = state.units[id]
			if _in_zoc(sources, state.side_of(u.owner), u.pos):
				_zoc_stopped[id] = u.pos
		# Las quietas golpean a quien entre a su alcance en este paso.
		for c in chasers:
			if c.get("ambush", false):
				_spring(state, data, c, k)
			elif c.get("hold", false) and not c["done"]:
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
		var u: Unit = state.units[id]
		# Sin nada que la haya parado, su turno entero (igual que el plan); si no, solo lo andado.
		out.append_array(_process_unit(state, data, u, occupied, -1 if steps >= n else steps))
	for c in chasers:
		(c["u"] as Unit).pos = chaser_pos[(c["u"] as Unit).id]
	_route_memo_on = false
	_route_memo.clear()
	_route_freed.clear()
	# Casillas llenas y eventos de los perseguidores.
	var settled: Dictionary = {}
	for u: Unit in state.units.values():
		if not chasing.has(u.id) and not u.dead:
			_occupy(settled, u, u.pos)
	_settle(state, chasers, settled)
	for c in chasers:
		var u: Unit = c["u"]
		var traveled: Array[Vector2i] = c["traveled"]
		var n: int = traveled.size()
		u.steps_moved_this_turn += n
		u.path.clear()
		if u.attack_unit_id < 0 and u.attack_building_id < 0 and not c.get("hold", false):
			u.state = Unit.State.MOVING_TO_TARGET
		if not traveled.is_empty():
			out.append({"type": "moved", "unit_id": u.id, "from": c["start"], "to": u.pos, "path": traveled})
	# Quien iba a atacar y no ha alcanzado a su objetivo pega al enemigo que tenga a su alcance (el que le ha cortado el paso).
	if only.is_empty():
		for c in chasers:
			if c["tu"] != null and not c.get("hold", false) and not _has_aim(c["u"]):
				_hold_aim(state, data, c, max_steps)
	occupied.clear()
	occupied.merge(_loads(state.units))
	return out


## Rodeo máximo, en pasos de más, para llegar a un hueco de la línea sin pasar por el de otra escuadra.
const DETOUR := 6


## Las escuadras que andan, cada una después de la suya que está en la casilla a la que llegará: la de delante deja el sitio a la que
## va detrás.
static func _front_first(state: GameState, walkers: Array) -> void:
	var slots: Array[int] = [] # puestos en `walkers`
	var ends: Dictionary = {} # escuadra -> casilla a la que llega este turno
	var starts: Dictionary = {} # [bando, casilla] -> escuadra
	for i in walkers.size():
		var u: Unit = state.units[walkers[i]]
		if u.squad == 0 or u.order == null or not u.order.is_active() \
				or not (u.order.type == Order.TYPE_MOVE or u.order.type == Order.TYPE_ATTACK_MOVE):
			continue
		var path: Array[Vector2i] = u.path if not u.path.is_empty() else _route(state.map, u.pos, u.order.target_pos, u.flying, u.owner)
		if not path.is_empty():
			slots.append(i)
			ends[u.id] = path[mini(u.pace(), path.size()) - 1]
			starts[[u.owner, u.pos]] = u.id
	var ids: Array = slots.map(func(i: int) -> int: return walkers[i])
	var out: Array[int] = []
	for id in ids:
		var line: Array[int] = [] # de atrás adelante
		while id >= 0 and not out.has(id) and not line.has(id):
			line.append(id)
			var next: Variant = starts.get([state.units[id].owner, ends[id]])
			id = next if next != null else -1
		line.reverse()
		out.append_array(line)
	for n in slots.size():
		walkers[slots[n]] = out[n]


## ¿La primera casilla de `path` en la zona de control de un enemigo, donde tendría que pararse, es de otra escuadra?
static func _through_line(state: GameState, u: Unit, path: Array[Vector2i], held: Dictionary, foes: Array) -> bool:
	for p in path:
		if _in_zoc(foes, state.side_of(u.owner), p):
			return p != path.back() and _full(held, p, Squads.LOAD)
	return false


## Camino más corto a una de `goals` sin pararse en la casilla de otra escuadra, de `limit` pasos como mucho (vacío si no hay).
## `clear`: sin pasar por la zona de control de nadie hasta la última casilla.
static func _around(state: GameState, u: Unit, goals: Array[Vector2i], held: Dictionary, foes: Array, limit: int,
		clear: bool = false) -> Array[Vector2i]:
	var side: String = state.side_of(u.owner)
	var from: Dictionary = {u.pos: u.pos}
	var line: Array[Vector2i] = [u.pos]
	for n in limit:
		var next: Array[Vector2i] = []
		for p in line:
			for d in Pathfinder.NEIGHBORS:
				var q: Vector2i = p + d
				if from.has(q) or not state.map.is_walkable_for(q, u.owner) or (d.x != 0 and d.y != 0 and not (
						state.map.is_walkable_for(p + Vector2i(d.x, 0), u.owner) and state.map.is_walkable_for(p + Vector2i(0, d.y), u.owner))):
					continue
				if _full(held, q, Squads.LOAD) and _in_zoc(foes, side, q):
					continue
				from[q] = p
				if goals.has(q) and not _full(held, q, Squads.LOAD):
					var out: Array[Vector2i] = []
					while q != u.pos:
						out.push_front(q)
						q = from[q]
					return out
				if not clear or not _in_zoc(foes, side, q):
					next.append(q)
		line = next
	return []


## Rodear: si otra tropa de su equipo está pegada al objetivo de `c`, o va a estarlo, el camino hasta el lado de enfrente cuando llega este
## turno sin que nadie le corte el paso. Vacío si no puede, si dispara o si ya está rodeado.
static func _flank_path(state: GameState, data: GameData, c: Dictionary, at: Vector2i, chasers: Array[Dictionary], running: Dictionary,
		held: Dictionary, foes: Array, limit: int) -> Array[Vector2i]:
	var u: Unit = c["u"]
	if not Battleground.holds(data, u) or data.unit_range(u) > 1 or (c["tu"] as Unit).flying or _cheb(u.pos, at) > limit + 1:
		return []
	var side: String = state.side_of(u.owner)
	var posts: Array[Vector2i] = []
	for o: Unit in state.units.values():
		if o.id != u.id and not running.has(o.id) and _touching(o.pos, at) and Battleground.holds(data, o) and state.side_of(o.owner) == side:
			posts.append(o.pos)
	for r in chasers:
		var o: Unit = r["u"]
		if o.id != u.id and running.has(o.id) and not r["queue"] and not (r["path"] as Array).is_empty() and Battleground.holds(data, o) \
				and state.side_of(o.owner) == side and _touching((r["path"] as Array).back(), at):
			posts.append((r["path"] as Array).back())
	if posts.is_empty() or posts.any(func(p: Vector2i) -> bool: return posts.any(func(q: Vector2i) -> bool: return Battleground.opposite(p - at, q - at))):
		return []
	var goals: Array[Vector2i] = Battleground.closing(_free_neighbors(state.map, at), at, posts)
	if goals.is_empty(): # en una sola línea con `if ... else`, la lista vacía pierde su tipo y el turno se corta
		return []
	return _around(state, u, goals, held, foes, limit, true)


## Una escuadra solo se para a pegar en una casilla que no sea de otra: la coge si está libre. Los civiles, siempre.
static func _claim(state: GameState, held: Dictionary, u: Unit) -> bool:
	if u.squad <= 0:
		return true
	if _full_for(state, u, held, u.pos):
		return false
	_occupy(held, u, u.pos)
	return true


## Dónde acaba cada perseguidor: donde se paró o, si no cabe, más atrás en su recorrido. Quien cede puede quitarle el sitio a
## otro, así que se repite hasta que caben todos (su casilla de salida siempre es suya). Deja `traveled` recortado.
static func _settle(state: GameState, chasers: Array[Dictionary], settled: Dictionary) -> void:
	var changed: bool = true
	while changed:
		changed = false
		var taken: Dictionary = settled.duplicate()
		for c in chasers:
			if (c["traveled"] as Array).is_empty():
				_occupy(taken, c["u"], c["start"])
		for c in chasers:
			var u: Unit = c["u"]
			var traveled: Array[Vector2i] = c["traveled"]
			if traveled.is_empty():
				continue
			while not traveled.is_empty() and _full_for(state, u, taken, traveled.back()):
				traveled.pop_back()
				changed = true
			if not traveled.is_empty():
				_occupy(taken, u, traveled.back())
			elif changed:
				break # vuelve a su casilla de salida: se reparte otra vez contando con ella
	for c in chasers:
		(c["u"] as Unit).pos = (c["traveled"] as Array).back() if not (c["traveled"] as Array).is_empty() else c["start"]


## Previsualización de la orden de una unidad (#205): sobre una copia de lo que sabe su dueño (`_known_copy`) hace lo
## que haría la resolución con esa unidad y devuelve las casillas que andaría este turno (`turn`) y, si le queda ruta,
## las siguientes (`rest`). No modifica `state` ni usa nada que su dueño no haya visto: el plan puede no coincidir con
## el resultado si hay algo desconocido por el camino.
static func preview_unit(state: GameState, data: GameData, unit_id: int) -> Dictionary:
	var turn: Array[Vector2i] = []
	var rest: Array[Vector2i] = []
	var out: Dictionary = {"turn": turn, "rest": rest, "target": null, "aim_unit": -1, "aim_building": -1}
	if not state.units.has(unit_id) or (state.units[unit_id] as Unit).dead:
		return out
	var real: Unit = state.units[unit_id]
	var fog: Vision = state.vision_of(real.owner)
	var copy: GameState = _known_copy(state, data, real.owner)
	_capacity = data.tile_capacity()
	_ready_to_plan(state, copy, unit_id)
	var unit: Unit = copy.units[unit_id]
	var occupied: Dictionary = _loads(copy.units)
	# Misma resolución por pasos que el turno, con el resto quieto donde está (#243).
	for ev: Dictionary in _move_phase(copy, data, occupied, [unit_id]):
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


## Lo que harán este turno todas las órdenes de `who`, como `preview_unit` pero juntas (una sola copia): `ends`, id -> casilla en la
## que acaba cada tropa que se mueve, y el daño a quien atacan si se queda donde está, `units` y `buildings`, id -> daño.
## `flanked`: enemigos que quedan rodeados.
## `spare`: tropas a las que les sobran golpes, como el `over` de `_spread_blows`.
## `events`: id -> lo que hará cada una (`moved` y `attacked`, como los de `resolve`), para enseñarlo.
static func preview_side(state: GameState, data: GameData, who: String) -> Dictionary:
	var ends: Dictionary = {}
	var units: Dictionary = {}
	var buildings: Dictionary = {}
	var events: Dictionary = {}
	var spare: Dictionary = {}
	var flanked: Dictionary = {}
	var out: Dictionary = {"ends": ends, "units": units, "buildings": buildings, "events": events, "spare": spare, "flanked": flanked}
	var ids: Array[int] = []
	for u: Unit in state.units.values():
		if u.owner == who and not u.dead and not u.is_idle() and u.kind != "villager" and u.order.type != Order.TYPE_TRADE:
			ids.append(u.id)
	if ids.is_empty():
		return out
	ids.sort()
	var copy: GameState = _known_copy(state, data, who)
	_capacity = data.tile_capacity()
	for id in ids:
		_ready_to_plan(state, copy, id)
	for c: Unit in copy.units.values():
		c.steps_moved_this_turn = 0
		c.attack_unit_id = -1
		c.attack_building_id = -1
	var occupied: Dictionary = _loads(copy.units)
	for ev in _move_phase(copy, data, occupied, ids):
		if String(ev["type"]) == "moved":
			(events.get_or_add(int(ev["unit_id"]), [] as Array[Dictionary]) as Array[Dictionary]).append(ev)
	var everyone: Array = copy.units.keys()
	everyone.sort()
	var blows: Dictionary = _spread_blows(copy, data, everyone, spare)
	for id in ids:
		var u: Unit = copy.units[id]
		if u.pos != (state.units[id] as Unit).pos:
			ends[id] = u.pos
		if u.attack <= 0:
			continue
		var parts: Array = blows.get(id, [])
		if parts.is_empty() and u.attack_building_id >= 0:
			parts = [{"building": u.attack_building_id, "men": u.figures()}]
		for part: Dictionary in parts:
			var men: int = part["men"]
			var t: Unit = copy.units.get(part.get("unit", -1))
			var b: Building = copy.buildings.get(part.get("building", -1))
			if t == null and b == null:
				continue
			(events.get_or_add(id, [] as Array[Dictionary]) as Array[Dictionary]).append({"type": "attacked", "attacker_id": id,
				"victim_id" if t != null else "building_id": t.id if t != null else b.id,
				"from": u.pos, "to": t.pos if t != null else b.origin + b.size / 2, "ranged": data.unit_range(u) > 1, "men": men})
			if t != null and state.units[id].order.type == Order.TYPE_ATTACK:
				var damage: int = _share(u, _blow(copy, data, u, t), men)
				units[t.id] = int(units.get(t.id, 0)) + (damage if units.has(t.id) else floori(damage * float(data.units[t.kind].get("deflect", 1.0))))
				if Battleground.surrounded(copy, data, t):
					flanked[t.id] = true
			elif b != null:
				buildings[b.id] = int(buildings.get(b.id, 0)) + _share(u, _building_blow(copy, data, u, b), men)
	return out


## Prepara en `copy` (lo que sabe su dueño) a la unidad `id` para planear su orden.
static func _ready_to_plan(state: GameState, copy: GameState, id: int) -> void:
	var unit: Unit = copy.units[id]
	unit.path.clear() # la ruta guardada se calculó con el mapa real: el plan la recalcula con lo que se conoce
	var chased: int = unit.order.target_unit_id if unit.order != null and unit.order.is_active() \
			and unit.order.type == Order.TYPE_ATTACK else -1
	if state.units.has(chased) and not copy.units.has(chased):
		# Su objetivo, donde lo vio por última vez (lo que sabe el jugador).
		var last: Unit = Unit.from_dict(state.units[chased].to_dict())
		last.pos = unit.order.target_pos
		copy.units[chased] = last


## Copia de lo que `who` sabe del mundo, independiente del estado real (el plan puede modificarla): el mapa que
## conoce (`Vision.known_map`), los recursos y edificios ajenos que recuerda, sus edificios y las unidades propias y
## las ajenas que ve ahora. Sin niebla (estados armados a mano) se copia todo.
static func _known_copy(state: GameState, data: GameData, who: String) -> GameState:
	var fog: Vision = state.vision_of(who)
	var c := GameState.new()
	c.turn = state.turn
	c.seed = state.seed
	c.next_id = state.next_id
	state.copy_players_to(c)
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
		if fog == null or u.owner == who or fog.is_visible(u.pos):
			c.units[u.id] = Unit.from_dict(u.to_dict())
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
