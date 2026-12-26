class_name CombatForecast
extends RefCounted
## Lo que va a pasar si atacas (`docs/diseño/combate.md`, «Ver el resultado antes de atacar»): pronóstico de una pelea y
## casillas a las que se llega este turno, con las que quedan a tiro del enemigo. Solo usa lo que ve o recuerda quien
## pregunta, no cambia el estado y calcula el daño con las reglas del turno (`UnitTraits`).

## Turnos que se simulan como mucho.
const MAX_TURNS := 60
## A cuántas casillas del objetivo cuenta otro soldado suyo como «cerca».
const NEARBY := 6


## Pelea de `ids` contra la unidad `target_id` o, si es -1, contra el edificio `building_id`, suponiendo que el objetivo se
## queda y se defiende y que nadie más interviene. `{}` si ninguna puede atacarlo. Campos: `damage` y `received` (por
## turno, con todas en alcance), `arrive` (turno del primer golpe), `turns` (turno en que cae; -1 si no cae), `losses`
## (tropas perdidas), `lost_turn` (turno en que cae la última tuya; -1 si queda alguna) y `others` (más soldados cerca).
static func fight(state: GameState, data: GameData, ids: Array[int], target_id: int, building_id: int, who: String) -> Dictionary:
	var c: GameState = TurnResolver._known_copy(state, data, who)
	var t: Unit = c.units.get(target_id)
	var tb: Building = c.buildings.get(building_id)
	if t == null and (tb == null or tb.is_ruined()):
		return {}
	var target_hp: int = t.hp if t != null else _known_hp(state, building_id, who)
	var men: Array[Dictionary] = _attackers(c, data, ids, t, tb, who)
	if men.is_empty():
		return {}
	var out: Dictionary = {"damage": 0, "received": 0, "arrive": -1, "turns": -1, "losses": 0, "lost_turn": -1,
		"others": _others(c, data, t, tb, who)}
	for turn in range(1, MAX_TURNS + 1):
		var hits: Array[Dictionary] = []
		var near: Dictionary = {}
		for m in men:
			var u: Unit = m["u"]
			var moved: int = mini(int(m["far"]), int(m["steps"]))
			m["far"] = int(m["far"]) - moved
			m["steps"] = u.move_per_turn
			u.steps_moved_this_turn = moved
			var ready: bool = int(m["far"]) == 0
			if ready and moved > 0:
				u.pos = m["spot"]
			u.attack_unit_id = target_id if ready and t != null else -1
			u.attack_building_id = building_id if ready and t == null else -1
			if near.is_empty() or int(m["far"]) + int(m["gap"]) < int(near["far"]) + int(near["gap"]):
				near = m
		for m in men:
			if int(m["far"]) > 0:
				continue
			var u: Unit = m["u"]
			var base: int = UnitTraits.damage(c, data, u, t) if t != null else UnitTraits.building_damage(c, data, u, tb)
			var hit: Dictionary = {"damage": state.mods_of(who, data).charged_damage(u.kind, u.steps_moved_this_turn, base,
				data.min_damage()), "step": 0}
			if t != null:
				hit["unit"] = t
			hits.append(hit)
		var back: Dictionary = _answer(c, data, t, tb, near)
		UnitTraits.deflect(data, hits)
		var dealt: int = 0
		for h in hits:
			dealt += int(h["damage"])
		if dealt > 0 and int(out["arrive"]) < 0:
			out["arrive"] = turn
		out["damage"] = maxi(int(out["damage"]), dealt)
		target_hp -= dealt
		if not back.is_empty():
			UnitTraits.deflect(data, [back])
			out["received"] = maxi(int(out["received"]), int(back["damage"]))
			var v: Unit = back["unit"]
			v.hp -= int(back["damage"])
			if v.hp <= 0:
				v.dead = true
				out["losses"] = int(out["losses"]) + 1
				men.erase(near)
		if men.is_empty():
			out["lost_turn"] = turn
		if target_hp <= 0:
			out["turns"] = turn
		if target_hp <= 0 or men.is_empty():
			break
	return out


## Las de `ids` que hacen falta para tumbar este turno a la unidad `target_id` si no se mueve: las más cercanas, contando con las
## que ya van a por ella. Todas si no basta con unas pocas, si la golpean varios turnos o si ya caía sin ellas (el jugador insiste).
static func enough(state: GameState, data: GameData, ids: Array[int], target_id: int, who: String) -> Array[int]:
	var t: Unit = state.units.get(target_id)
	var left: int = t.hp - int(planned(state, data, who)["units"].get(target_id, 0)) if t != null else 0
	if left <= 0:
		return ids
	var c: GameState = TurnResolver._known_copy(state, data, who)
	if not c.units.has(target_id):
		return ids
	var men: Array[Dictionary] = _attackers(c, data, ids, c.units[target_id], null, who)
	men.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["far"] < b["far"] if a["far"] != b["far"] else (a["u"] as Unit).id < (b["u"] as Unit).id)
	var out: Array[int] = []
	for m in men:
		var u: Unit = m["u"]
		if int(m["far"]) > int(m["steps"]):
			break
		u.steps_moved_this_turn = u.steps_used + int(m["far"])
		left -= _deflected(data, TurnResolver._blow(c, data, u, c.units[target_id]), t, out.is_empty())
		out.append(u.id)
		if left <= 0:
			return out
	return ids


## Daño que harán este turno los ataques ya ordenados por `who` a quien tienen a alcance, si se queda donde está:
## `{units: {id: daño}, buildings: {id: daño}}`.
static func planned(state: GameState, data: GameData, who: String) -> Dictionary:
	var units: Dictionary = {}
	var buildings: Dictionary = {}
	for u: Unit in state.units.values():
		if u.owner != who or u.dead or u.attack <= 0 or u.is_idle() or u.order.type != Order.TYPE_ATTACK:
			continue
		var before: int = u.steps_moved_this_turn
		u.steps_moved_this_turn = u.steps_used
		var t: Unit = state.units.get(u.order.target_unit_id)
		var b: Building = state.buildings.get(u.order.target_building_id)
		if t != null:
			if not t.dead and data.can_target(u, t) and TurnResolver._cheb(u.pos, t.pos_for_others()) <= maxi(data.unit_range(u), 1):
				units[t.id] = int(units.get(t.id, 0)) + _deflected(data, TurnResolver._blow(state, data, u, t), t, not units.has(t.id))
		elif b != null and not b.is_ruined() and Defensas.footprint_distance(u.pos, b) <= maxi(data.unit_range(u), 1):
			buildings[b.id] = int(buildings.get(b.id, 0)) + state.mods_of(who, data).charged_damage(u.kind, u.steps_used,
				UnitTraits.building_damage(state, data, u, b), data.min_damage())
		u.steps_moved_this_turn = before
	return {"units": units, "buildings": buildings}


static func _deflected(data: GameData, damage: int, t: Unit, first: bool) -> int:
	return floori(damage * float(data.units[t.kind].get("deflect", 1.0))) if first else damage


## Las de `ids` que pueden golpear al objetivo: `far` son los pasos que le faltan para tenerlo a alcance, `gap` a cuánto
## se queda de él y `spot` dónde acaba (para los bonus por cercanía).
static func _attackers(c: GameState, data: GameData, ids: Array[int], t: Unit, tb: Building, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var field := PackedInt32Array()
	for id in ids:
		var u: Unit = c.units.get(id)
		if u == null or u.dead or u.owner != who or u.attack <= 0 or (t != null and not data.can_target(u, t)):
			continue
		var reach: int = data.unit_range(u)
		var spot: Vector2i = t.pos if t != null else Defensas.footprint_cell_toward(u.pos, tb)
		var straight: int = TurnResolver._cheb(u.pos, spot)
		var far: int = maxi(straight - reach, 0)
		if far > 0 and t != null and not u.flying and not t.flying:
			if field.is_empty():
				field = Pathfinder.distance_field(c.map, t.pos, who)
			var steps: int = field[u.pos.y * c.map.width + u.pos.x]
			if steps < 0:
				continue
			far = maxi(steps - reach, 1)
		out.append({"u": u, "far": far, "steps": u.steps_left(), "gap": mini(straight, reach), "spot": spot})
	return out


## Golpe con el que contesta el objetivo al más cercano: un soldado se acerca si hace falta; una torre dispara a su
## alcance; los demás no se defienden.
static func _answer(c: GameState, data: GameData, t: Unit, tb: Building, near: Dictionary) -> Dictionary:
	var v: Unit = near["u"]
	var gap: int = int(near["far"]) + int(near["gap"])
	if t != null:
		if t.attack <= 0 or not data.is_military(t.kind) or not data.can_target(t, v) \
				or gap - t.move_per_turn > data.unit_range(t):
			return {}
		return {"unit": v, "damage": UnitTraits.damage(c, data, t, v), "step": 0}
	if not tb.complete or not data.is_defensive(tb.kind) or gap > int(data.defense(tb.kind)["range"]):
		return {}
	return {"unit": v, "damage": data.defense_damage(tb.kind, v.kind, UnitTraits.armor_of(c, data, v)), "step": 0}


static func _others(c: GameState, data: GameData, t: Unit, tb: Building, who: String) -> int:
	var n: int = 0
	for u: Unit in c.units.values():
		if u != t and u.owner != who and not u.dead and u.attack > 0 and data.is_military(u.kind) \
				and (TurnResolver._cheb(u.pos, t.pos) if t != null else Defensas.footprint_distance(u.pos, tb)) <= NEARBY:
			n += 1
	return n


## Vida de un edificio ajeno: la real si se ve; si no, la que tenía al verlo.
static func _known_hp(state: GameState, building_id: int, who: String) -> int:
	var fog: Vision = state.vision_of(who)
	var b: Building = state.buildings.get(building_id)
	if b != null and (fog == null or fog._any_visible(b.origin, b.size)):
		return b.hp
	return int(fog.seen_buildings.get(building_id, {}).get("hp", 1)) if fog != null else 1


## Casillas a las que llegan este turno `ids` (juntas, al paso de la más lenta, desde la primera): `safe` y `danger` (allí
## les puede pegar un enemigo que se ve, o una torre conocida, el turno siguiente), y `targets`, los enemigos que ya tienen a tiro.
static func reach(state: GameState, data: GameData, ids: Array[int], who: String) -> Dictionary:
	var safe: Array[Vector2i] = []
	var danger: Array[Vector2i] = []
	var targets: Array[int] = []
	var out: Dictionary = {"safe": safe, "danger": danger, "targets": targets}
	var lead: Unit = null
	var steps: int = 0
	var hit_range: int = 0
	for id in ids:
		var u: Unit = state.units.get(id)
		if u == null or u.owner != who or u.dead:
			continue
		steps = u.steps_left() if lead == null else mini(steps, u.steps_left())
		hit_range = maxi(hit_range, data.unit_range(u) if u.attack > 0 else 0)
		if lead == null:
			lead = u
	if lead == null:
		return out
	var fog: Vision = state.vision_of(who)
	var map: GameMap = state.map if fog == null else fog.known_map(state.map, data)
	var foes: Array[Unit] = []
	var stops: Dictionary = {} # casillas de zona de control: se entra, pero no se sigue
	for u: Unit in state.units.values():
		if u.owner == who or u.dead or (fog != null and not fog.is_visible(u.pos_for_others())):
			continue
		foes.append(u)
		if u.attack > 0 and data.is_military(u.kind):
			for y in range(-1, 2):
				for x in range(-1, 2):
					stops[u.pos_for_others() + Vector2i(x, y)] = true
	var cells: Dictionary = _steps_from(map, lead.pos, steps, who, lead.flying, stops)
	var threat: Dictionary = {}
	for f in foes:
		var at: Vector2i = f.pos_for_others()
		if hit_range > 0 and data.can_target(lead, f) and cells.keys().any(func(p: Vector2i) -> bool:
				return TurnResolver._cheb(p, at) <= hit_range):
			targets.append(f.id)
		var r: int = data.unit_range(f)
		if f.attack <= 0 or not data.is_military(f.kind) or not data.can_target(f, lead) \
				or TurnResolver._cheb(at, lead.pos) > steps + f.move_per_turn + r:
			continue
		var hit: Dictionary = _steps_from(map, at, f.move_per_turn, f.owner, f.flying, {})
		_grow(hit, r)
		for p: Vector2i in hit:
			if f.home == Unit.NO_HOME or TurnResolver._cheb(p, f.home) <= int(data.raider_camps().get("leash", 0)):
				threat[p] = true
	var towers: Array[Building] = _known_towers(state, data, fog, who)
	for p: Vector2i in cells:
		if threat.has(p) or towers.any(func(b: Building) -> bool:
				return Defensas.footprint_distance(p, b) <= int(data.defense(b.kind)["range"])):
			danger.append(p)
		else:
			safe.append(p)
	return out


static func _known_towers(state: GameState, data: GameData, fog: Vision, who: String) -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in state.buildings.values():
		if b.owner == who or b.owner == Unit.OWNER_NEUTRAL or not data.is_defensive(b.kind):
			continue
		var known: Dictionary = {"complete": b.complete, "ruined": b.is_ruined()} if fog == null else fog.seen_buildings.get(b.id, {})
		if bool(known.get("complete", false)) and not bool(known.get("ruined", false)):
			out.append(b)
	return out


## Casillas a `steps` pasos o menos de `from` (con las reglas de `Pathfinder`), con lo que cuesta llegar a cada una.
static func _steps_from(map: GameMap, from: Vector2i, steps: int, who: String, flying: bool, stops: Dictionary) -> Dictionary:
	var out: Dictionary = {from: 0}
	var line: Array[Vector2i] = [from]
	for n in range(1, steps + 1):
		var next: Array[Vector2i] = []
		for p in line:
			if p != from and stops.has(p):
				continue
			for d in Pathfinder.NEIGHBORS:
				var q: Vector2i = p + d
				if out.has(q) or not map.in_bounds(q):
					continue
				if not flying and (not map.is_walkable_for(q, who) or (d.x != 0 and d.y != 0 and not (
						map.is_walkable_for(p + Vector2i(d.x, 0), who) and map.is_walkable_for(p + Vector2i(0, d.y), who)))):
					continue
				out[q] = n
				next.append(q)
		line = next
	return out


## Añade a `cells` las casillas que quedan a `r` o menos de alguna, sin mirar obstáculos (un disparo pasa por encima).
static func _grow(cells: Dictionary, r: int) -> void:
	var line: Array = cells.keys()
	for n in r:
		var next: Array = []
		for p: Vector2i in line:
			for d in Pathfinder.NEIGHBORS:
				if not cells.has(p + d):
					cells[p + d] = true
					next.append(p + d)
		line = next
