class_name RtsCombat
extends RefCounted
## Combate del modo en tiempo real (`docs/diseño/tiempo_real.md`): cada tropa pega cada `strike_ticks` pulsos una parte (`strike_pct`) de
## lo que pega en un turno; las torres y los centros urbanos, igual con `shot_ticks` y `shot_pct`. Todos los golpes de un pulso caen a la vez.

const NONE := Pathfinder.NO_CELL
## Lado de los cuadros en que se reparten las tropas para buscarlas deprisa.
const BUCKET := 6
## Lo que «aleja» a un objetivo que no pelea o que ya está rodeado frente a uno que sí (casillas).
const HARMLESS := 3
const SURROUNDED := 4

var fallen: Array[int] = []
var _rts: Rts
var _hits: Array[Dictionary] = []
var _shots: Array[Dictionary] = []
var _grid: Dictionary = {}
var _grid_tick: int = -1


func _init(rts: Rts) -> void:
	_rts = rts


func begin() -> void:
	_hits.clear()
	_shots.clear()
	if _rts.tick % _rts.rule("parry_ticks") == 0:
		for u: Unit in _rts.state.units.values():
			u.parried = false


func fights(u: Unit) -> bool:
	return u.attack > 0 and _rts.data.is_military(u.kind)


# --- Buscar ---

## Tropas vivas enemigas de `who` a `r` casillas o menos de `at`, sin orden concreto pero siempre el mismo.
func foes_near(who: String, at: Vector2i, r: int) -> Array[Unit]:
	return near(who, at, r, false)


## Lo mismo, con las de su bando si `friends`.
func near(who: String, at: Vector2i, r: int, friends: bool) -> Array[Unit]:
	if _grid_tick != _rts.tick:
		_grid_tick = _rts.tick
		_grid.clear()
		for id: int in _rts.ids:
			var u: Unit = _rts.state.units.get(id)
			if u != null and not u.dead:
				(_grid.get_or_add(Vector2i(u.pos.x / BUCKET, u.pos.y / BUCKET), []) as Array).append(u)
	var out: Array[Unit] = []
	for y in range(maxi(at.y - r, 0) / BUCKET, (at.y + r) / BUCKET + 1):
		for x in range(maxi(at.x - r, 0) / BUCKET, (at.x + r) / BUCKET + 1):
			for u: Unit in _grid.get(Vector2i(x, y), []):
				if TurnResolver._cheb(u.pos, at) <= r and not u.dead and _rts.state.allied(u.owner, who) == friends:
					out.append(u)
	return out


func sees(who: String, cell: Vector2i) -> bool:
	var v: Vision = _rts.state.vision_of(who)
	return v == null or v.is_visible(cell)


func sight(u: Unit) -> int:
	return maxi(_rts.state.mods_of(u.owner, _rts.data).vision_radius(u.kind, _rts.data.vision_radius(u.kind)), _rts.data.unit_range(u))


## El enemigo que más le conviene a `u` de los que ve: el más cercano, mejor si pelea y si queda sitio a su lado. `r`: hasta dónde mira.
func pick(u: Unit, r: int) -> Unit:
	var best: Unit = null
	var best_score: int = 0
	var reach: int = _rts.data.unit_range(u)
	for t in foes_near(u.owner, u.pos, r):
		if not _rts.data.can_target(u, t) or not sees(u.owner, t.pos):
			continue
		var d: int = TurnResolver._cheb(u.pos, t.pos)
		var score: int = maxi(d - reach, 0) * 2 + (0 if fights(t) else HARMLESS)
		if best != null and (score > best_score or (score == best_score and t.id > best.id)):
			continue
		if d > 1 and reach <= 1 and _ring(u, t.pos, Vector2i.ONE, 1).is_empty():
			score += SURROUNDED
			if best != null and (score > best_score or (score == best_score and t.id > best.id)):
				continue
		best = t
		best_score = score
	return best


## Edificio enemigo conocido más cercano a `u`, a `r` casillas o menos (las murallas, si no hay otra cosa). `armed`: solo los que disparan.
func pick_building(u: Unit, r: int, armed: bool = false) -> Building:
	var best: Building = null
	var best_d: int = 0
	var fog: Vision = _rts.state.vision_of(u.owner)
	for id: int in GameState._sorted_ids(_rts.state.buildings):
		var b: Building = _rts.state.buildings[id]
		if b.is_ruined() or b.owner == Unit.OWNER_NEUTRAL or _rts.state.allied(b.owner, u.owner) \
				or (armed and (not b.complete or not _rts.data.is_defensive(b.kind))) or (fog != null and not fog.knows_building(id)):
			continue
		var d: int = Defensas.footprint_distance(u.pos, b)
		if d > r:
			continue
		if b.barrier != "":
			d += 100
		if best == null or d < best_d:
			best = b
			best_d = d
	return best


## Casillas libres a `ring` casillas de `size` en `center` en las que `u` se puede quedar.
func _ring(u: Unit, center: Vector2i, size: Vector2i, ring: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var taken: Dictionary = _rts.cells_of(u)
	var body: RtsBody = _rts.bodies.get(u.id)
	var mine: Vector2i = body.claim if body != null else NONE
	for y in range(center.y - ring, center.y + size.y + ring):
		var edge: bool = y == center.y - ring or y == center.y + size.y + ring - 1
		var x: int = center.x - ring
		while x < center.x + size.x + ring:
			var c := Vector2i(x, y)
			if (not taken.has(c) or c == mine) and (_rts.state.map.is_walkable_for(c, u.owner) if not u.flying else _rts.state.map.in_bounds(c)):
				out.append(c)
			x += 1 if edge else size.x + ring * 2 - 1
	return out


## Adónde ir para pegar a quien ocupa `size` en `center`: lo más lejos que alcance. Si está rodeado, cerca, a esperar hueco.
func _places(u: Unit, center: Vector2i, size: Vector2i) -> Array[Vector2i]:
	var reach: int = maxi(_rts.data.unit_range(u), 1)
	for ring in range(reach, 0, -1):
		var out: Array[Vector2i] = _ring(u, center, size, ring)
		if not out.is_empty():
			return out
	for ring in [reach + 1, reach + 2]:
		var out: Array[Vector2i] = _ring(u, center, size, ring)
		if not out.is_empty():
			return out
	return []


# --- Órdenes ---

## Sin órdenes: se defiende de quien vea y vuelve a su sitio. Con «Defenderse» (`Unit.guard`) no se mueve.
func idle(u: Unit, b: RtsBody) -> void:
	if u.guard:
		if not _rts.settle(u, b) or _rts.tick < b.strike or (_rts.tick + u.id) % _rts.rule("spot_ticks") != 0:
			return
		var near: Unit = pick(u, _rts.data.unit_range(u))
		if near != null:
			_strike(u, b, near, null)
		return
	if _hunt(u, b, b.home):
		return
	if b.razing and _raze(u, b):
		return
	b.razing = false
	go_home(u, b)


## Vuelve al sitio del que salió (`home`) y se queda quieta.
func go_home(u: Unit, b: RtsBody) -> void:
	if b.home != NONE and u.pos != b.home and _rts.tick >= b.until:
		if _rts.on_way(u, b, b.home, true):
			return
		if _rts.tick < b.think:
			_rts.settle(u, b)
			return
		var spot: Vector2i = Flight.landing_cell(_rts.state.map, b.home, _rts.air) if u.flying \
			else Pathfinder.nearest_with_room(_rts.state.map, b.home, _rts.ground, u.owner)
		if spot == NONE or _rts.go(u, b, [spot] as Array[Vector2i], b.home, true) != Rts.GOING:
			b.home = NONE
		return
	b.home = NONE
	u.state = Unit.State.IDLE
	_rts.settle(u, b)


## Va a su destino y pelea con lo que se cruza (la orden de moverse con `Order.auto`).
func advance(u: Unit, b: RtsBody) -> void:
	if _hunt(u, b, NONE):
		return
	if b.foe_building >= 0:
		var wall: Building = _rts.state.buildings.get(b.foe_building)
		if wall != null and not wall.is_ruined() and not _rts.state.allied(wall.owner, u.owner):
			engage(u, b, null, wall)
			return
		b.foe_building = -1
		b.key = NONE
	elif (_rts.tick + u.id) % (_rts.rule("spot_ticks") * 2) == 0:
		var tower: Building = pick_building(u, 5, true)
		if tower != null:
			b.foe_building = tower.id
			return
	_rts.move(u, b)
	if not u.order.is_active():
		b.razing = true # ha llegado: si hay edificios enemigos, a por ellos


## Persigue al enemigo que ha elegido, o elige uno. true si está en ello. `home`: de dónde no se aleja más de la cuenta.
func _hunt(u: Unit, b: RtsBody, home: Vector2i) -> bool:
	var t: Unit = _rts.state.units.get(b.foe) if b.foe >= 0 else null
	var leash: int = _rts.rule("leash")
	if t != null and (t.dead or _rts.state.allied(t.owner, u.owner) or not sees(u.owner, t.pos)
			or (home != NONE and TurnResolver._cheb(t.pos, home) > leash + _rts.data.unit_range(u))
			or TurnResolver._cheb(t.pos, u.pos) > sight(u) + 3):
		t = null
	if t == null:
		if b.foe >= 0:
			b.foe = -1
			b.key = NONE
			u.path.clear()
	var look: bool = _rts.tick >= b.think and (_rts.tick + u.id) % _rts.rule("spot_ticks") == 0
	if t == null and look or (t != null and (_rts.tick + u.id) % _rts.rule("respot_ticks") == 0 and not can_hit(u, t)):
		var next: Unit = pick(u, sight(u))
		if next != null and (home == NONE or TurnResolver._cheb(next.pos, home) <= leash + _rts.data.unit_range(u)):
			if next != t:
				b.key = NONE
			t = next
	if t == null:
		return false
	b.foe = t.id
	if b.home == NONE and u.is_idle():
		b.home = u.pos
	if not engage(u, b, t, null):
		b.foe = -1
		b.think = _rts.tick + Rts.SLOW * 2
	return true


## Tras tirar un edificio, sigue con el siguiente de alrededor.
func _raze(u: Unit, b: RtsBody) -> bool:
	var target: Building = _rts.state.buildings.get(b.foe_building) if b.foe_building >= 0 else null
	if target == null or target.is_ruined() or _rts.state.allied(target.owner, u.owner):
		if (_rts.tick + u.id) % _rts.rule("spot_ticks") != 0:
			_rts.settle(u, b)
			return true
		target = pick_building(u, _rts.rule("raze_radius"))
		b.key = NONE
	if target == null:
		b.foe_building = -1
		b.home = NONE
		return false
	b.foe_building = target.id
	b.home = NONE
	return engage(u, b, null, target)


## La orden de atacar a una tropa o a un edificio.
func attack(u: Unit, b: RtsBody) -> void:
	var o: Order = u.order
	var tb: Building = null
	var tu: Unit = null
	if o.target_unit_id < 0 and o.target_building_id >= 0:
		tb = _rts.state.buildings.get(o.target_building_id)
	else:
		tu = _rts.state.units.get(o.target_unit_id)
	if u.attack <= 0 or (tb == null and tu == null) or (tb != null and (tb.is_ruined() or _rts.state.allied(tb.owner, u.owner))) \
			or (tu != null and (tu.dead or _rts.state.allied(tu.owner, u.owner))):
		_rts.done(u, b)
		return
	if tu != null:
		if sees(u.owner, tu.pos):
			o.target_pos = tu.pos
		elif TurnResolver._cheb(u.pos, o.target_pos) <= 1:
			_rts.done(u, b) # donde lo vio por última vez ya no está
			return
		else:
			if not _rts.on_way(u, b, o.target_pos, false) \
					and _rts.go(u, b, [o.target_pos] as Array[Vector2i], o.target_pos, false) == Rts.BLOCKED:
				_rts.done(u, b)
			return
	if b.foe_building >= 0: # un muro le cerraba el paso
		var wall: Building = _rts.state.buildings.get(b.foe_building)
		if wall != null and not wall.is_ruined():
			engage(u, b, null, wall)
			return
		b.foe_building = -1
		b.key = NONE
	if not engage(u, b, tu, tb) and _rts.tick >= b.think - Rts.SLOW:
		var goals: Array[Vector2i] = TurnResolver._goals_for_building(_rts.state, _rts.data, u, tb, {}) if tb != null \
			else TurnResolver._free_neighbors(_rts.state.map, tu.pos)
		if not break_wall(u, b, goals):
			b.think = _rts.tick + Rts.SLOW * 3


## Sin camino hasta `goals` por una muralla enemiga: a por el tramo que lo cierra.
func break_wall(u: Unit, b: RtsBody, goals: Array[Vector2i]) -> bool:
	if u.flying or not Defensas.has_enemy_barrier(_rts.state, u.owner):
		return false
	var wall: Building = Defensas.blocking_barrier_to(_rts.state, u, goals)
	if wall == null:
		return false
	b.foe_building = wall.id
	b.key = NONE
	return true


# --- Pelear ---

func can_hit(u: Unit, t: Unit) -> bool:
	return TurnResolver._cheb(u.pos, t.pos) <= maxi(_rts.data.unit_range(u), 1)


## Pega a `t` o a `tb` si llega y, si no, se acerca. false si no hay manera de llegar.
func engage(u: Unit, b: RtsBody, t: Unit, tb: Building) -> bool:
	var reach: int = maxi(_rts.data.unit_range(u), 1)
	var far: int = TurnResolver._cheb(u.pos, t.pos) if t != null else Defensas.footprint_distance(u.pos, tb)
	if far <= reach and _rts.take(u, b, u.pos):
		u.path.clear()
		u.state = Unit.State.IDLE
		b.key = NONE
		_strike(u, b, t, tb)
		return true
	u.state = Unit.State.MOVING_TO_TARGET
	var goal: Vector2i = t.pos if t != null else Vector2i(-15, tb.id)
	if t != null and b.key != goal and not u.path.is_empty() and b.claim == u.path.back() \
			and (TurnResolver._cheb(b.claim, t.pos) <= reach or _rts.tick < b.think):
		return _rts.walk(u, b) or true # se ha movido, pero su sitio sigue valiendo
	if _rts.on_way(u, b, goal, true):
		return true
	if _rts.tick < b.think or _rts.paths_left <= 0:
		return true
	var places: Array[Vector2i] = _places(u, t.pos, Vector2i.ONE) if t != null else _places(u, tb.origin, tb.size)
	if far <= reach + 2 and not places.is_empty() and TurnResolver._cheb(places[0], t.pos if t != null else TurnResolver._nearest_cell(places[0], tb)) > reach:
		b.think = _rts.tick + Rts.SLOW # rodeado y ya está al lado: espera su hueco
		if b.claim != NONE or _rts.take_here(u, b):
			return true
	var how: int = _rts.go(u, b, places, goal, true)
	if how == Rts.GOING:
		b.think = _rts.tick + _rts.rule("spot_ticks")
	return how != Rts.BLOCKED


func shoot_on_the_move(u: Unit, b: RtsBody) -> void:
	if _rts.tick < b.strike or (_rts.tick + u.id) % 2 != 0:
		return
	var t: Unit = _rts.state.units.get(b.foe) if b.foe >= 0 else null
	if t == null or t.dead or not can_hit(u, t) or not sees(u.owner, t.pos):
		t = pick(u, _rts.data.unit_range(u))
	if t != null:
		_strike(u, b, t, null)


func _strike(u: Unit, b: RtsBody, t: Unit, tb: Building) -> void:
	u.attack_unit_id = t.id if t != null else -1
	u.attack_building_id = tb.id if tb != null else -1
	b.aim = t.pos if t != null else TurnResolver._nearest_cell(u.pos, tb)
	if _rts.tick < b.strike:
		return
	b.strike = _rts.tick + _rts.rule("strike_ticks")
	b.hit = _rts.tick
	_hits.append({"a": u, "unit": t, "step": 0} if t != null else {"a": u, "building": tb, "step": 0})


## Casillas que cuenta que acaba de andar `u`, para su carga y para lo que gana estando quieta.
func _set_steps(u: Unit) -> void:
	var b: RtsBody = _rts.bodies.get(u.id)
	if b == null:
		return
	if _rts.tick - b.until > Rts.SLOW:
		b.moved = 0
	u.steps_moved_this_turn = b.moved


## Disparos de las torres y los centros urbanos.
func towers() -> void:
	if _rts.tick % 5 != 0:
		return
	for id: int in GameState._sorted_ids(_rts.state.buildings):
		var b: Building = _rts.state.buildings[id]
		if not _rts.data.is_defensive(b.kind) or _rts.tick < int(_rts.reload.get(id, 0)):
			continue
		var shot: Dictionary = Defensas.shot_of(_rts.state, _rts.data, b)
		if shot.is_empty():
			continue
		var best: Unit = null
		var best_d: int = 0
		for u in foes_near(b.owner, b.origin + b.size / 2, int(shot["range"]) + maxi(b.size.x, b.size.y)):
			var d: int = Defensas.footprint_distance(u.pos, b) * 2 + (0 if fights(u) else 1)
			if d / 2 <= int(shot["range"]) and (best == null or d < best_d or (d == best_d and u.id < best.id)):
				best = u
				best_d = d
		if best == null:
			continue
		_rts.reload[id] = _rts.tick + _rts.rule("shot_ticks")
		_shots.append({"b": b, "unit": best, "extra": int(shot["extra"])})


## Aplica a la vez todos los golpes y disparos del pulso.
func land() -> void:
	if _hits.is_empty() and _shots.is_empty():
		return
	var state: GameState = _rts.state
	var data: GameData = _rts.data
	var all: Array[Dictionary] = []
	var ready: Dictionary = {}
	for h in _hits:
		for u: Unit in [h["a"], h.get("unit")]:
			if u != null and not ready.has(u.id):
				ready[u.id] = true
				_set_steps(u)
	for h in _hits:
		var a: Unit = h["a"]
		h["men"] = a.figures()
		if h.has("unit"):
			var t: Unit = h["unit"]
			h["damage"] = _part(TurnResolver._blow(state, data, a, t), "strike_pct")
			all.append(h)
			for s in UnitTraits.splash_hits(state, data, a, t):
				all.append({"a": a, "unit": s["unit"], "damage": _part(s["damage"], "strike_pct"), "men": h["men"], "splash": true, "step": 1})
		else:
			h["damage"] = _part(TurnResolver._building_blow(state, data, a, h["building"]), "building_pct")
			all.append(h)
	UnitTraits.deflect(data, all)
	var shots: Array[Dictionary] = []
	for s in _shots:
		var b: Building = s["b"]
		var t: Unit = s["unit"]
		_set_steps(t)
		s["damage"] = _part(UnitTraits.braced(state, data, data.defense_damage(b.kind, t.kind) + int(s["extra"]), t), "shot_pct")
		shots.append(s)
	var out: Array[Dictionary] = _rts.events
	var victims: Array[Unit] = []
	for h in all:
		var a: Unit = h["a"]
		if h.has("unit"):
			var t: Unit = h["unit"]
			out.append({"type": "attacked", "attacker_id": a.id, "victim_id": t.id, "damage": h["damage"], "was": t.hp,
				"fell": TurnResolver.hurt(t, h["damage"]), "from": a.pos, "to": t.pos, "hp": t.hp, "ranged": data.unit_range(a) > 1,
				"step": 0, "men": h["men"]})
			if h.has("splash"):
				out[-1]["splash"] = true
			victims.append(t)
			(_rts.bodies[t.id] as RtsBody).struck = _rts.tick
			_react(t, a)
			(_rts.bodies[a.id] as RtsBody).moved = 0
		else:
			_hit_building(a, h, out)
	out.append_array(Defensas.apply_shots(state, data, shots))
	for s in shots:
		victims.append(s["unit"])
		(_rts.bodies[(s["unit"] as Unit).id] as RtsBody).struck = _rts.tick
	for t in victims:
		if t.hp <= 0 and not t.dead:
			out.append_array(TurnResolver._bury(state, t))
			out[-1]["counted"] = true
			fallen.append(t.id)


func _part(damage: int, pct: String) -> int:
	return maxi(roundi(damage * _rts.rule(pct) / 100.0), 1)


func _hit_building(a: Unit, h: Dictionary, out: Array[Dictionary]) -> void:
	var tb: Building = h["building"]
	var standing: bool = tb.hp > 0
	tb.hp = maxi(tb.hp - int(h["damage"]), 0)
	out.append({"type": "attacked", "attacker_id": a.id, "building_id": tb.id, "damage": h["damage"], "from": a.pos, "to": tb.origin,
		"hp": tb.hp, "ranged": _rts.data.unit_range(a) > 1, "step": 0, "men": h["men"]})
	(_rts.bodies[a.id] as RtsBody).moved = 0
	if not standing or tb.hp > 0:
		return
	for u: Unit in _rts.state.units.values(): # quien lo estaba tirando sigue con el de al lado
		if u.attack_building_id == tb.id and _rts.bodies.has(u.id) and (u.order == null or u.order.type != Order.TYPE_MOVE):
			(_rts.bodies[u.id] as RtsBody).razing = true
	out.append(TurnResolver._ruin(_rts.state, tb))
	if tb.barrier != "":
		Defensas.take_down_barriers(_rts.state)


## A quien le pegan estando a lo suyo sin pelear, responde; los aldeanos de la máquina, lo apuntan.
func _react(t: Unit, by: Unit) -> void:
	if not fights(t):
		if _rts.state.ai.has(t.owner):
			_rts.hurt_by[t.id] = by.id
		return
	var b: RtsBody = _rts.bodies.get(t.id)
	if b == null or t.guard or b.foe >= 0 or not _rts.data.can_target(t, by):
		return
	if t.is_idle() or (t.order.type == Order.TYPE_MOVE and t.order.auto):
		b.foe = by.id
