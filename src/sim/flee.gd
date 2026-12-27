class_name Flee
extends RefCounted
## Aldeanos que huyen solos: con un enemigo a la vista a `work_split.danger_radius` (o que acaba de pegarles), dejan lo que hacen y
## se alejan de él, mejor hacia un centro urbano propio, sin meterse dentro (eso es `Refuge`). Es un mover automático que dura un
## turno: al acabarlo, o siguen huyendo o `WorkSplit` les da un trabajo sin peligro. Determinista y solo con lo que ve su dueño.

const FAR := 1 << 20


## Lo que da miedo a `who`: tropas enemigas a la vista y torres que conoce, como {pos | tower, reach, home, leash}. `reach` son las
## casillas a las que es peligroso; quien guarda un puesto (`home`) solo lo es hasta donde persigue (`leash`).
static func foes(state: GameState, data: GameData, who: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var vision: Vision = state.vision_of(who)
	for u: Unit in state.units.values():
		if not state.allied(u.owner, who) and not u.dead and u.attack > 0 and data.is_military(u.kind) \
				and (vision == null or vision.is_visible(u.pos)):
			out.append(_foe(data, u))
	for b in CombatForecast._known_towers(state, data, vision, who):
		out.append({"tower": b, "reach": int(data.defense(b.kind)["range"]), "home": Unit.NO_HOME, "leash": 0})
	return out


static func _foe(data: GameData, u: Unit) -> Dictionary:
	var hits: int = data.unit_range(u)
	return {"pos": u.pos, "reach": maxi(int(data.work_split_rules()["danger_radius"]), hits + 1), "home": u.home,
		"leash": int(data.raider_camps().get("leash", 0)) + hits}


## Casillas que le sobran a `cell` para estar fuera del alcance de todos (0 o menos = hay peligro; `FAR` si no hay nadie).
static func margin(from: Array[Dictionary], cell: Vector2i) -> int:
	var out: int = FAR
	for f in from:
		if f["home"] != Unit.NO_HOME and WorkSplit._apart(cell, f["home"]) > int(f["leash"]):
			continue
		var d: int = Defensas.footprint_distance(cell, f["tower"]) if f.has("tower") else WorkSplit._apart(cell, f["pos"])
		out = mini(out, d - int(f["reach"]))
	return out


## ¿Está huyendo `u`?
static func running(u: Unit) -> bool:
	return not u.is_idle() and u.order.auto and u.order.type == Order.TYPE_MOVE


## Pone a huir a los aldeanos de `who` en peligro y apunta en `changed` los que cambian. `hits`: aldeano -> quien le acaba de
## pegar, aunque no se le vea. Devuelve los que no pueden trabajar ahora (id -> true), también los que no tienen adónde ir.
static func assign(state: GameState, data: GameData, who: String, changed: Array[int], hits: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	var seen: Array[Dictionary] = foes(state, data, who)
	var home: PackedInt32Array = [] # pasos hasta un centro urbano propio sin enemigos
	var taken: Dictionary = {}
	for u in WorkSplit.villagers(state, who):
		var from: Array[Dictionary] = seen
		if hits.has(u.id):
			from = seen.duplicate()
			from.append(_foe(data, hits[u.id]))
		if margin(from, u.pos) > 0:
			if running(u):
				if u.order.status == Order.STATUS_PENDING:
					out[u.id] = true # acaba de recibir la orden (le pegó alguien a quien no ve): este turno huye
				else:
					WorkSplit._stop(u)
			continue
		out[u.id] = true
		if taken.is_empty():
			for other: Unit in state.units.values():
				if not other.dead:
					taken[other.pos] = int(taken.get(other.pos, 0)) + 1
			home = _home_field(state, data, who, seen)
		var cell: Vector2i = _best_cell(state, data, u, from, home, taken)
		taken[u.pos] = int(taken[u.pos]) - 1
		taken[cell] = int(taken.get(cell, 0)) + 1
		if running(u) and u.order.target_pos == cell:
			continue
		if not u.is_idle() and u.order.type == Order.TYPE_BUILD:
			_leave_site(state, state.buildings.get(u.order.target_building_id))
		if cell == u.pos: # acorralado
			if not u.is_idle():
				WorkSplit._stop(u)
				changed.append(u.id)
			continue
		var o := Order.new()
		o.auto = true
		o.target_pos = cell
		u.order = o
		u.path.clear()
		u.state = Unit.State.MOVING_TO_TARGET
		changed.append(u.id)
	return out


## Una obra sin número de aldeanos (los tramos de muralla) apunta los que tenía, para que vuelvan al pasar el peligro.
static func _leave_site(state: GameState, site: Building) -> void:
	if site != null and site.crew < 0:
		site.crew = WorkSplit.builders(state, site.owner, site.id).size()


static func _home_field(state: GameState, data: GameData, who: String, from: Array[Dictionary]) -> PackedInt32Array:
	var doors: Array[Vector2i] = []
	for b in Refuge.places(state, data, who):
		if margin(from, b.origin) > 0:
			doors.append_array(b.adjacent_cells())
	return Pathfinder.distance_field_from(state.map, doors, who) if not doors.is_empty() else PackedInt32Array()


## La mejor casilla con hueco a la que llega `u` este turno: lo primero, lejos de los enemigos (en línea recta, por los que disparan,
## y andando, por los que persiguen; de sobra a `flee_margin` de su alcance), y además cerca de casa. Empate: menos pasos, `y`, `x`.
static func _best_cell(state: GameState, data: GameData, u: Unit, from: Array[Dictionary], home: PackedInt32Array, taken: Dictionary) -> Vector2i:
	var map: GameMap = state.map
	var extra: int = int(data.work_split_rules()["flee_margin"])
	var chasers: Array[Vector2i] = []
	for f in from:
		if f.has("pos"):
			chasers.append(f["pos"])
	var enough: int = int(data.work_split_rules()["danger_radius"]) + extra
	var chase: PackedInt32Array = Pathfinder.distance_field_from(map, chasers)
	var walk: PackedInt32Array = Pathfinder.distance_field(map, u.pos, u.owner)
	var best: Vector2i = u.pos
	var best_score: int = -FAR
	var best_steps: int = 0
	var reach: int = u.pace()
	for y in range(maxi(u.pos.y - reach, 0), mini(u.pos.y + reach, map.height - 1) + 1):
		for x in range(maxi(u.pos.x - reach, 0), mini(u.pos.x + reach, map.width - 1) + 1):
			var c := Vector2i(x, y)
			var i: int = y * map.width + x
			var steps: int = 0 if c == u.pos else walk[i]
			if steps < 0 or steps > reach or (c != u.pos and (not map.is_walkable(c) or int(taken.get(c, 0)) >= data.tile_capacity())):
				continue
			var score: int = 2 * mini(margin(from, c), extra) + (enough if chase[i] < 0 else mini(chase[i], enough))
			if not home.is_empty() and home[i] >= 0:
				score -= home[i]
			if score > best_score or (score == best_score and steps < best_steps):
				best = c
				best_score = score
				best_steps = steps
	return best
