class_name RivalAI
extends RefCounted
## IA del rival (#222, partes 2 a 4: economía, militar y ataque). Es una función del estado: cada turno, antes de resolver, lee solo lo suyo
## (reservas, unidades, edificios y su niebla) y da órdenes por las mismas funciones de `GameSession` que usa la
## interfaz, así que costes, población, niebla y alcance los valida el juego. No guarda memoria: todo sale del estado
## (guardar y cargar no cambia lo que hace) y no usa azar. Desempates fijos: id menor, luego y menor, luego x menor.

const WHO := Unit.OWNER_RIVAL
## Parámetro de `data/ai.json` con la cola máxima de cada edificio militar.
const QUEUE_PARAM := {"barracks": "barracks_queue", "archery_range": "archery_queue", "stable": "stable_queue",
	"siege_workshop": "siege_queue", "factory": "factory_queue", "airfield": "airfield_queue"}
## Edificios donde entrena tropa, en orden de prioridad (el establo va primero: ver `_military_buildings`).
const MILITARY_KINDS: Array[String] = ["stable", "barracks", "archery_range", "siege_workshop", "factory", "airfield"]

var _s: GameSession
var _state: GameState
var _data: GameData
var _vision: Vision
## Aldeanos que ya han recibido orden este turno.
var _busy: Dictionary = {}
var _tc: Building = null
## Lo que la IA no gasta en tropas, mejoras ni edificios extra este turno porque ahorra para la edad siguiente.
var _reserved: Dictionary = {}


static func play(session: GameSession) -> void:
	if session.state == null or session.data == null or session.is_resolving:
		return
	var ai := RivalAI.new()
	ai._s = session
	ai._state = session.state
	ai._data = session.data
	ai._vision = session.state.vision_of(WHO)
	ai._run()


## Parámetro de la IA con la dificultad de la partida.
func _p(key: String) -> int:
	return _data.ai_param(key, _state.ai_difficulty)


## Reparto de aldeanos por recurso: el de `ai.json` y, con la dificultad, `stone_share` puntos más de piedra (los
## quita de la madera) para poder pagar torres y murallas.
func _share() -> Dictionary:
	var out: Dictionary = _data.ai_share(_age()).duplicate()
	var stone: int = mini(_p("stone_share"), int(out["wood"]))
	if stone > 0:
		out["stone"] = int(out["stone"]) + stone
		out["wood"] = int(out["wood"]) - stone
	return out


func _run() -> void:
	_tc = _find_tc()
	if _tc == null:
		return
	_advance_age()
	_train_villagers()
	_build_house()
	_help_sites()
	_build_barracks()
	_build_archery_range()
	_build_stable()
	_build_extras()
	_build_fillers()
	RivalAIDefensas.run(self)
	_build_depots()
	_build_farms()
	_research()
	_train_soldiers()
	_set_rally()
	_assign_idle()
	_attack_waves()
	_military()
	_explore()


# --- Consulta del propio estado ---

func _find_tc() -> Building:
	var ids: Array = _state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = _state.buildings[id]
		if b.owner == WHO and b.kind == "town_center" and b.complete and not b.is_ruined():
			return b
	return null


func _own_buildings(kind: String = "") -> Array[Building]:
	var out: Array[Building] = []
	var ids: Array = _state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = _state.buildings[id]
		if b.owner == WHO and not b.is_ruined() and (kind == "" or b.kind == kind):
			out.append(b)
	return out


func _villagers() -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = _state.units[id]
		if u.owner == WHO and not u.dead and _data.can_work(u.kind):
			out.append(u)
	return out


static func _idle(u: Unit) -> bool:
	return u.order == null or not u.order.is_active()


func _stock(type: String) -> int:
	return int(_state.stocks_of(WHO).get(type, 0))


func _can_pay(kind: String) -> bool:
	return _afford(_mods().building_cost(kind))


## Edad actual del rival (1-6) y sus efectos (civilización, mejoras y edad): los costes que paga ya los llevan aplicados.
func _age() -> int:
	return _state.age_of(WHO)


func _mods() -> Modifiers:
	return _state.mods_of(WHO, _data)


func _unit_cost(kind: String) -> Dictionary:
	return _mods().unit_cost(kind)


## ¿Alcanza lo que hay, sin tocar lo reservado para la edad siguiente, para pagar `cost`?
func _afford(cost: Dictionary) -> bool:
	for t in cost:
		if _stock(t) - int(_reserved.get(t, 0)) < int(cost[t]):
			return false
	return true


## ¿Tiene el rival la edad que pide `kind` (unidad o edificio)?
func _unlocked(kind: String) -> bool:
	return _s.lock_reason(kind, WHO) == ""


func _known_resources(type: String) -> Array[ResourceNode]:
	var out: Array[ResourceNode] = []
	var ids: Array = _state.resources.keys()
	ids.sort()
	for id in ids:
		var r: ResourceNode = _state.resources[id]
		if r.type == type and (_vision == null or _vision.knows_resource(id)):
			out.append(r)
	return out


static func _dist_to(b: Building, p: Vector2i) -> int:
	var dx: int = maxi(b.origin.x - p.x, maxi(p.x - (b.origin.x + b.size.x - 1), 0))
	var dy: int = maxi(b.origin.y - p.y, maxi(p.y - (b.origin.y + b.size.y - 1), 0))
	return maxi(dx, dy)


static func _cheb(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## Aldeano libre (sin orden este turno) más cercano a `p`; los inactivos antes que los ocupados si `idle_only` es falso.
func _nearest_worker(p: Vector2i, idle_only: bool, exclude_building_id: int = -1) -> Unit:
	var best: Unit = null
	var best_key: int = 0
	for u in _villagers():
		if _busy.has(u.id):
			continue
		var idle: bool = _idle(u)
		if idle_only and not idle:
			continue
		# Quien ya construye otra obra no se interrumpe.
		if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_BUILD \
				and u.order.target_building_id != exclude_building_id:
			continue
		var key: int = _cheb(u.pos, p) + (0 if idle else 1000)
		if best == null or key < best_key:
			best = u
			best_key = key
	return best


func _count_sites(kind: String) -> int:
	var n: int = 0
	for b in _own_buildings(kind):
		if not b.complete:
			n += 1
	return n


# --- 1. Aldeanos ---

func _train_villagers() -> void:
	var count: int = 0
	for u in _villagers():
		count += 1
	for b in _own_buildings():
		for e in b.queue:
			if e.get("unit_kind", "") == "villager":
				count += 1
	if count >= _villager_target() or not _tc.queue.is_empty() or not _afford(_unit_cost("villager")):
		return
	_s.queue_unit(_tc.id, "villager", WHO)


## Aldeanos que quiere tener: la base de la dificultad y `villager_per_age` más por cada edad pasada de la primera.
func _villager_target() -> int:
	return _p("villager_target") + _p("villager_per_age") * (_age() - 1)


# --- 1b. Edades, edificios de desbloqueo y mejoras (docs/diseño/epocas.md) ---

## Edad a la que toca avanzar ahora (0 si no toca): la siguiente, desde el turno de su plan `age<N>_turn`, sin pasar de
## `max_age` de la dificultad y sin otro avance en cola.
func _target_age() -> int:
	var next: int = _age() + 1
	if next > mini(_p("max_age"), _data.age_count()) or Progress.age_queued(_state, WHO):
		return 0
	return next if _state.turn >= _p("age%d_turn" % next) else 0


## Encarga el avance de edad cuando toca. Si solo le faltan los recursos, los reserva (las tropas, mejoras y edificios
## extra esperan) salvo que haya enemigos encima: entonces manda la defensa.
func _advance_age() -> void:
	_reserved = {}
	var target: int = _target_age()
	if target == 0:
		return
	var r: Dictionary = _s.can_advance_age(_tc.id, WHO)
	if r["ok"]:
		_s.advance_age(_tc.id, WHO)
	elif r["reason"] == "no_resources" and _threats().is_empty():
		_reserved = _data.age_cost(target)


## Edificios de `ai.json -> extra_buildings` (herrería, taller de asedio, fábrica, aeródromo): uno por turno como mucho.
func _build_extras() -> void:
	var extra: Dictionary = _data.ai_extra_buildings()
	for kind: String in extra:
		if not _wants_extra(kind, extra[kind]):
			continue
		if _place(kind, _tc.origin + _tc.size / 2 + _toward_enemy(int(extra[kind]["toward"])), false) >= 0:
			return


func _wants_extra(kind: String, plan: Dictionary) -> bool:
	if not _unlocked(kind) or _count_sites(kind) > 0 or _own_buildings(kind).size() >= int(plan["max"]):
		return false
	if Population.current(_state, WHO) < int(plan["after_pop"]):
		return false
	return _afford(_mods().building_cost(kind))


## Si el avance de edad solo se atasca porque faltan edificios de desbloqueo, levanta uno de relleno (primero de
## `requirement_fillers` que cuente para la edad, ya desbloqueado y por debajo de `max_filler`), sin pasarse de los que faltan.
func _build_fillers() -> void:
	var target: int = _target_age()
	if target == 0 or _s.can_advance_age(_tc.id, WHO)["reason"] != "requirements":
		return
	var req: Dictionary = _data.age_requirement(target)
	var excluded: Array[String] = _data.age_requirement_excluded()
	var pending: int = 0
	for b in _own_buildings():
		if not b.complete and not excluded.has(b.kind) and _data.is_buildable(b.kind) \
				and _data.kind_age(b.kind) >= int(req["min_age"]):
			pending += 1
	if Progress.requirement_count(_state, _data, WHO, target) + pending >= int(req["buildings"]):
		return
	for kind in _data.ai_requirement_fillers():
		if _data.kind_age(kind) < int(req["min_age"]) or not _unlocked(kind) \
				or _own_buildings(kind).size() >= _p("max_filler") or not _can_pay(kind):
			continue
		if _place(kind, _tc.origin + _tc.size / 2 + _toward_enemy(5), false) >= 0:
			return


## Investiga una mejora por turno como mucho (la primera de `tech_priority` que pueda y pague), hasta `max_techs` entre
## las ya hechas y las que están en cola. Con enemigos encima, las tropas van antes.
func _research() -> void:
	var done: int = _state.techs.get(WHO, []).size()
	for b in _own_buildings():
		for e in b.queue:
			if e.has("tech"):
				done += 1
	if done >= _p("max_techs") or not _threats().is_empty():
		return
	for tech in _data.ai_tech_priority():
		if _s.tech_state(tech, WHO) != "available":
			continue
		for b in _own_buildings(_data.tech_building(tech)):
			var r: Dictionary = _s.can_research(b.id, tech, WHO)
			if r["ok"] and _afford(r["cost"]):
				_s.research_tech(b.id, tech, WHO)
				return


# --- 2. Casas ---

func _build_house() -> void:
	var room: int = Population.maximum(_state, _data, WHO) - Population.current(_state, WHO)
	if room > _p("house_margin") or _count_sites("house") > 0 or not _can_pay("house"):
		return
	_place("house", _tc.origin + _tc.size / 2, false)


## Pone una obra de `kind` en la primera casilla libre (y, x) más cercana a `center`, dentro de `build_radius`, con
## un aldeano. `walkable_ok`: puede tocar otros edificios (granjas). Devuelve el id de la obra o -1.
func _place(kind: String, center: Vector2i, walkable_ok: bool) -> int:
	var worker: Unit = _nearest_worker(center, false)
	if worker == null:
		return -1
	var size: Vector2i = _data.building_size(kind)
	var radius: int = _p("build_radius")
	var cells: Array[Vector2i] = []
	for y in range(center.y - radius, center.y + radius + 1):
		for x in range(center.x - radius, center.x + radius + 1):
			cells.append(Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = _cheb(a, center)
		var db: int = _cheb(b, center)
		if da != db:
			return da < db
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	for origin in cells:
		if not _free_spot(origin, size, walkable_ok):
			continue
		var r: Dictionary = _s.order_build([worker.id] as Array[int], kind, origin, WHO)
		if r["ok"]:
			_busy[worker.id] = true
			return int(r["building_id"])
		if r["reason"] in ["not_buildable", "cannot_work", "resolving"]:
			break # no depende de la casilla (p. ej. edificio aún no disponible): no sigue probando
	return -1


## Hueco cómodo: huella dentro del mapa y libre, y (salvo granjas) con una casilla libre alrededor para pasar.
func _free_spot(origin: Vector2i, size: Vector2i, walkable_ok: bool) -> bool:
	var m: int = 0 if walkable_ok else 1
	for y in range(origin.y - m, origin.y + size.y + m):
		for x in range(origin.x - m, origin.x + size.x + m):
			var p := Vector2i(x, y)
			if not _state.map.in_bounds(p) or not _state.map.is_walkable(p):
				return false
			if _vision != null and not _vision.is_explored(p):
				return false
			var inside: bool = p.x >= origin.x and p.x < origin.x + size.x and p.y >= origin.y and p.y < origin.y + size.y
			for b: Building in _state.buildings.values():
				if b.occupies(p) and (inside or not b.walkable):
					return false
	return true


# --- 7. Obras: constructores ---

func _help_sites() -> void:
	var per_site: int = _p("builders_per_site")
	for site in _own_buildings():
		if site.complete or site.barrier != "":
			continue # los tramos de muralla los levantan encadenados los de su línea
		var have: int = 0
		for u in _villagers():
			var o: Order = u.order
			if o != null and o.is_active() and o.type == Order.TYPE_BUILD and o.target_building_id == site.id:
				have += 1
		while have < per_site:
			var w: Unit = _nearest_worker(site.origin, true)
			if w == null:
				break
			var r: Dictionary = _s.order_help_build([w.id] as Array[int], site.id, WHO)
			_busy[w.id] = true
			if not r["ok"]:
				break
			have += 1


# --- 4. Depósitos ---

func _build_depots() -> void:
	if _saving_for_barracks() or _saving_for_archery() or _saving_for_stable():
		return
	for type in ["wood", "food", "gold", "stone"]:
		if int(_share()[type]) <= 0 and type != "food":
			continue
		var res: ResourceNode = _target_resource(type)
		if res == null or (type == "food" and _farm_phase()):
			continue
		var camp: String = _camp_for(type)
		if camp == "" or _count_sites(camp) > 0 or not _can_pay(camp):
			continue
		if _depot_distance(type, res.pos) <= _p("deposit_distance"):
			continue
		_place_camp(camp, res)


func _camp_for(type: String) -> String:
	for kind in _data.buildable_kinds():
		if kind != "farm" and _data.accepts_type(kind, type) and _data.auto_work(kind) == "gather":
			return kind
	return ""


## Distancia del punto al depósito propio terminado más cercano que acepta el recurso.
func _depot_distance(type: String, p: Vector2i) -> int:
	var best: int = 1000000
	for b in _own_buildings():
		if b.complete and _data.accepts_type(b.kind, type):
			best = mini(best, _dist_to(b, p))
	return best


## Recurso conocido de `type` más cercano al centro urbano; empate por id.
func _target_resource(type: String) -> ResourceNode:
	var best: ResourceNode = null
	var best_d: int = 0
	for r in _known_resources(type):
		var d: int = _dist_to(_tc, r.pos)
		if best == null or d < best_d:
			best = r
			best_d = d
	return best


func _place_camp(kind: String, res: ResourceNode) -> void:
	var worker: Unit = _nearest_worker(res.pos, false)
	if worker == null:
		return
	var size: Vector2i = _data.building_size(kind)
	var cells: Array[Vector2i] = []
	for y in range(res.pos.y - size.y - 1, res.pos.y + 3):
		for x in range(res.pos.x - size.x - 1, res.pos.x + 3):
			cells.append(Vector2i(x, y))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: int = _cheb(a + size / 2, res.pos)
		var db: int = _cheb(b + size / 2, res.pos)
		if da != db:
			return da < db
		return a.y < b.y or (a.y == b.y and a.x < b.x))
	for origin in cells:
		if not _free_spot(origin, size, false):
			continue
		var r: Dictionary = _s.order_build([worker.id] as Array[int], kind, origin, WHO)
		if r["ok"]:
			_busy[worker.id] = true
			return


# --- 5. Granjas ---

## ¿Toca cultivar? Hace falta tener la edad de las granjas y, además, que ya no haya comida silvestre conocida o que
## haya llegado `farm_after_turn`.
func _farm_phase() -> bool:
	if not _unlocked("farm"):
		return false
	if _state.turn >= _p("farm_after_turn"):
		return true
	# Sin comida silvestre conocida: espera a que el explorador la encuentre antes de rendirse a las granjas.
	return _known_resources("food").is_empty() and _state.turn >= _p("farm_wait_turns")


func _food_workers_target() -> int:
	var total: int = _villagers().size()
	var share: int = int(_share()["food"])
	return mini(_p("max_farms"), maxi(1, int(ceil(float(total * share) / 100.0))))


func _build_farms() -> void:
	if _saving_for_barracks() or _saving_for_archery():
		return
	if not _farm_phase() or _count_sites("farm") > 0 or not _can_pay("farm"):
		return
	if _own_buildings("farm").size() >= _food_workers_target():
		return
	# Junto al molino si lo hay, si no junto al centro urbano.
	var anchor: Building = _tc
	var mills: Array[Building] = _own_buildings("mill")
	if not mills.is_empty() and mills[0].complete:
		anchor = mills[0]
	_place("farm", anchor.origin + anchor.size / 2, true)


# --- 3. Reparto de aldeanos ---

func _assign_idle() -> void:
	var share: Dictionary = _share()
	var count: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	var total: int = 0
	var idle: Array[Unit] = []
	for u in _villagers():
		var o: Order = u.order
		if _busy.has(u.id):
			continue
		if _idle(u):
			idle.append(u)
		elif o.type == Order.TYPE_GATHER and count.has(o.resource_type):
			count[o.resource_type] += 1
			total += 1
		elif o.type == Order.TYPE_FARM:
			count["food"] += 1
			total += 1
	var villagers: int = _villagers().size()
	for u in idle:
		var type: String = _pick_type(share, count, villagers, u)
		if type == "":
			continue
		if _send(u, type):
			count[type] += 1
	_rebalance_to_farms(share, count, villagers)


## Granjas libres y poca comida: pasa a un recolector del recurso que más se pasa del reparto a cultivar (uno por turno).
func _rebalance_to_farms(share: Dictionary, count: Dictionary, villagers: int) -> void:
	var farm: Building = _free_farm()
	if farm == null or float(count["food"]) >= float(villagers * int(share["food"])) / 100.0:
		return
	var over: String = ""
	var over_gap: float = 0.0
	for type in ["wood", "gold", "stone"]:
		var gap: float = float(count[type]) - float(villagers * int(share[type])) / 100.0
		if gap > over_gap:
			over = type
			over_gap = gap
	if over == "":
		return
	for u in _villagers():
		if _busy.has(u.id) or u.order == null or not u.order.is_active() or u.order.type != Order.TYPE_GATHER \
				or u.order.resource_type != over:
			continue
		if _s.order_farm([u.id] as Array[int], farm.id, WHO)["ok"]:
			_busy[u.id] = true
		return


## Recurso con más déficit respecto al reparto objetivo y que se puede conseguir; "" si ninguno.
func _pick_type(share: Dictionary, count: Dictionary, villagers: int, _u: Unit) -> String:
	var best: String = ""
	var best_gap: float = -1000000.0
	for type in ["food", "wood", "gold", "stone"]:
		var pct: int = int(share[type])
		if pct <= 0:
			continue
		if type == "gold" and villagers < _p("gold_after_villagers"):
			continue
		if not _available(type):
			continue
		var gap: float = float(villagers * pct) / 100.0 - float(count[type])
		if gap > best_gap:
			best = type
			best_gap = gap
	return best


func _available(type: String) -> bool:
	if type == "food" and (_free_farm() != null or _farm_phase()):
		return _free_farm() != null or not _known_resources("food").is_empty()
	return _target_resource(type) != null


func _free_farm() -> Building:
	for f in _own_buildings("farm"):
		if not f.complete:
			continue
		var taken: bool = false
		for u in _villagers():
			if u.order != null and u.order.is_active() and u.order.type == Order.TYPE_FARM \
					and u.order.target_building_id == f.id:
				taken = true
				break
		if not taken:
			return f
	return null


func _send(u: Unit, type: String) -> bool:
	if type == "food":
		var farm: Building = _free_farm()
		if farm != null:
			var r: Dictionary = _s.order_farm([u.id] as Array[int], farm.id, WHO)
			if r["ok"]:
				_busy[u.id] = true
				return true
	var res: ResourceNode = _target_resource(type)
	if res == null:
		return false
	var r2: Dictionary = _s.order_gather([u.id] as Array[int], res.id, WHO)
	if r2["ok"]:
		_busy[u.id] = true
	return bool(r2["ok"])


# --- 6. Explorador ---

func _explore() -> void:
	var ids: Array[int] = []
	var all: Array = _state.units.keys()
	all.sort()
	for id in all:
		var u: Unit = _state.units[id]
		if u.owner == WHO and not u.dead and _data.can_explore(u.kind) \
				and (u.order == null or u.order.type != Order.TYPE_EXPLORE or not u.order.is_active()):
			ids.append(id)
	if not ids.is_empty():
		_s.order_explore(ids, WHO)


# --- 8. Cuartel y soldados (parte 3) ---

func _soldiers() -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = _state.units[id]
		if u.owner == WHO and not u.dead and u.attack > 0 and _data.is_military(u.kind):
			out.append(u)
	return out


## Cuartel nuevo cuando la población llega a `barracks_after_pop` (el primero) o hay `second_barracks_villagers`
## aldeanos (los siguientes, hasta `max_barracks`), si hay madera y no hay otro cuartel en obra.
func _build_barracks() -> void:
	var have: int = _own_buildings("barracks").size()
	if not _wants_barracks() or not _can_pay("barracks"):
		return
	_place("barracks", _tc.origin + _tc.size / 2 + _toward_enemy(4), false)


## ¿Toca ahorrar madera para el primer cuartel? Mientras falte, los depósitos y granjas esperan (las casas no).
func _saving_for_barracks() -> bool:
	return _own_buildings("barracks").is_empty() and _wants_barracks()


## Lo mismo para el primer campo de tiro: al desbloquearse, conserva madera para construirlo antes de seguir expandiendo.
func _saving_for_archery() -> bool:
	return _own_buildings("archery_range").is_empty() and _wants_archery_range()


## Campo de tiro (#221) con la misma idea que el cuartel: al llegar a `archery_after_pop` de población, hasta
## `max_archery_ranges`, si hay madera y no hay otro en obra.
func _build_archery_range() -> void:
	if not _wants_archery_range() or not _can_pay("archery_range"):
		return
	_place("archery_range", _tc.origin + _tc.size / 2 + _toward_enemy(7), false)


func _wants_archery_range() -> bool:
	if not _unlocked("archery_range") or _own_buildings("archery_range").size() >= _p("max_archery_ranges") \
			or _count_sites("archery_range") > 0:
		return false
	return Population.current(_state, WHO) >= _p("archery_after_pop")


## Lo mismo para el primer establo (#221 parte 4): espera depósitos, pero no las granjas.
func _saving_for_stable() -> bool:
	return _own_buildings("stable").is_empty() and _wants_stable()


## Establo con la misma idea: al llegar a `stable_after_pop` de población, hasta `max_stables`, si hay madera y no hay
## otro en obra. Va junto a su centro urbano hacia la zona del jugador, a otra distancia que el cuartel y el campo de tiro.
func _build_stable() -> void:
	if not _wants_stable() or not _can_pay("stable"):
		return
	_place("stable", _tc.origin + _tc.size / 2 + _toward_enemy(10), false)


func _wants_stable() -> bool:
	if not _unlocked("stable") or _own_buildings("stable").size() >= _p("max_stables") or _count_sites("stable") > 0:
		return false
	return Population.current(_state, WHO) >= _p("stable_after_pop")


func _wants_barracks() -> bool:
	var have: int = _own_buildings("barracks").size()
	if have >= _p("max_barracks") or _count_sites("barracks") > 0:
		return false
	if have == 0:
		return Population.current(_state, WHO) >= _p("barracks_after_pop")
	return _villagers().size() >= _p("second_barracks_villagers")


## Paso de `n` casillas desde el centro urbano hacia la zona del otro jugador (por simetría del mapa, sin ver nada).
func _toward_enemy(n: int) -> Vector2i:
	var starts: Array[Vector2i] = _data.start_positions()
	var mine: int = _data.player_start(WHO)
	if mine < 0 or starts.size() < 2:
		return Vector2i.ZERO
	var d: Vector2 = Vector2(starts[0 if mine != 0 else 1] - starts[mine])
	if d == Vector2.ZERO:
		return Vector2i.ZERO
	return Vector2i((d.normalized() * float(n)).round())


## Edificios militares propios (los que entrenan tropa), en orden de `MILITARY_KINDS` y de id.
func _military_buildings() -> Array[Building]:
	var out: Array[Building] = []
	# El establo va primero: sus jinetes cuestan 80 de comida y, si antes entrenan los demás, la comida nunca llega.
	for kind in MILITARY_KINDS:
		out.append_array(_own_buildings(kind))
	return out


## Tropas que puede entrenar `b` ahora y que la IA usa con su edad (peso > 0 en `ai.json`), en el orden de datos.
func _candidates(b: Building, weights: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in _data.producible_kinds(b.kind, _age(), _state.civ_of(WHO)):
		if int(weights.get(k, 0)) > 0:
			out.append(k)
	return out


func _offers(kinds: Array[String], wanted: Array[String]) -> bool:
	for k in kinds:
		if wanted.has(k):
			return true
	return false


## Soldados propios vivos y encargados en cola, por tipo.
func _kind_counts() -> Dictionary:
	var out: Dictionary = {}
	for u in _soldiers():
		out[u.kind] = int(out.get(u.kind, 0)) + 1
	for b in _own_buildings():
		for e in b.queue:
			if e.has("unit_kind") and _data.is_military(String(e["unit_kind"])):
				out[e["unit_kind"]] = int(out.get(e["unit_kind"], 0)) + 1
	return out


## Tipo de tropa que toca entrenar entre `kinds`: el contador del enemigo si hay (y si no, todos), y entre ellos el más
## por debajo de su peso en la composición (`(cuenta + 1) / peso` menor); empate: el primero en el orden de datos.
func _pick_unit(kinds: Array[String], weights: Dictionary, counts: Dictionary, counters: Array[String]) -> String:
	var pool: Array[String] = kinds
	if _offers(kinds, counters):
		pool = []
		for k in kinds:
			if counters.has(k):
				pool.append(k)
	var best: String = ""
	var best_score: int = 0
	for k in pool:
		var score: int = (int(counts.get(k, 0)) + 1) * 1000 / int(weights[k])
		if best == "" or score < best_score:
			best = k
			best_score = score
	return best


## Entrena la tropa de cada edificio militar terminado, hasta su cola máxima (`<edificio>_queue`), sin quitar sitio a los
## aldeanos (su cola va antes en el turno, y las tropas solo gastan lo que sobra y lo que no se reserva para la edad).
## Qué entrena sale de la edad (`producible_kinds`) y de la composición de `ai.json` (pesos por edad).
func _train_soldiers() -> void:
	var dominant: String = _dominant_enemy()
	var counters: Array[String] = []
	var avoid: Array[String] = []
	if dominant != "":
		counters = _data.weak_against(dominant)
		avoid = _data.strong_against(dominant)
	var weights: Dictionary = _data.ai_unit_weights(_age())
	var cands: Dictionary = {}
	var ready: Array[Building] = []
	var counter_ready: bool = false
	for b in _military_buildings():
		if not b.complete or b.hp <= 0:
			continue
		var list: Array[String] = _candidates(b, weights)
		if list.is_empty():
			continue
		cands[b.id] = list
		ready.append(b)
		counter_ready = counter_ready or _offers(list, counters)
	var order: Array[Building] = ready
	if counter_ready:
		# Composición según lo que ve: primero los edificios que entrenan el contrario del grueso enemigo visible.
		order = []
		for b in ready:
			if _offers(cands[b.id], counters):
				order.append(b)
		for b in ready:
			if not _offers(cands[b.id], counters):
				order.append(b)
	var counts: Dictionary = _kind_counts()
	for b in order:
		var list: Array[String] = cands[b.id]
		if counter_ready:
			# No entrena lo que el grueso enemigo visible vence.
			var kept: Array[String] = []
			for k in list:
				if not avoid.has(k):
					kept.append(k)
			list = kept
		while b.queue.size() < _p(QUEUE_PARAM[b.kind]):
			var unit_kind: String = _pick_unit(list, weights, counts, counters)
			if unit_kind == "":
				break
			var cost: Dictionary = _unit_cost(unit_kind)
			# Con el establo libre, los demás esperan a que la comida llegue al jinete (si no, nunca pasa de 30-60).
			if b.kind != "stable" and _stable_waits_for_food():
				break
			# Ahorrando para el primer establo, una vez con `stable_min_soldiers` soldados, las tropas que cuestan madera esperan
			# (si no, la madera nunca llega a 200).
			if _saving_for_stable() and _soldiers().size() >= _p("stable_min_soldiers") and int(cost.get("wood", 0)) > 0:
				break
			# Mientras faltan aldeanos, deja la comida de uno para el siguiente.
			if _villagers().size() < _villager_target() and _soldiers().size() >= _p("early_military_units") \
					and _stock("food") < int(cost.get("food", 0)) + int(_unit_cost("villager").get("food", 0)):
				break
			if not _afford(cost) or not _s.queue_unit(b.id, unit_kind, WHO):
				break
			counts[unit_kind] = int(counts.get(unit_kind, 0)) + 1


## Tipo de tropa más numeroso entre las enemigas que ve ahora ("" si no ve ninguna). Empate: el tipo con la unidad de id menor.
## Solo cuenta lo que hay en su visión: lo que no ve no cambia su decisión.
func _dominant_enemy() -> String:
	var count: Dictionary = {}
	var first: Dictionary = {}
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = _state.units[id]
		if t.dead or t.owner == WHO or t.attack <= 0 or not _data.is_military(t.kind) \
				or (_vision != null and not _vision.is_visible(t.pos)):
			continue
		count[t.kind] = int(count.get(t.kind, 0)) + 1
		if not first.has(t.kind):
			first[t.kind] = id
	var best: String = ""
	for k: String in count:
		if best == "" or int(count[k]) > int(count[best]) or (int(count[k]) == int(count[best]) and int(first[k]) < int(first[best])):
			best = k
	return best


## Contraataque: de los enemigos que amenazan y que `u` puede golpear (un caza solo lo alcanzan el que tira de lejos o
## tiene bonus contra el aire), el que mejor castiga la unidad `u` (más daño por golpe) entre los que no están
## mucho más lejos que el más cercano (hasta 3 casillas más); empate: el más cercano, luego id menor. null si ninguno.
func _best_target(u: Unit, threats: Array[Unit]) -> Unit:
	var reachable: Array[Unit] = []
	for t in threats:
		if _data.can_target(u, t):
			reachable.append(t)
	var nearest: int = 1000000
	for t in reachable:
		nearest = mini(nearest, _cheb(u.pos, t.pos))
	var best: Unit = null
	var best_dmg: int = -1
	var best_d: int = 0
	for t in reachable:
		var d: int = _cheb(u.pos, t.pos)
		if d > nearest + 3:
			continue
		var dmg: int = _data.damage_vs(u.kind, u.attack, t.kind, t.armor)
		if best == null or dmg > best_dmg or (dmg == best_dmg and (d < best_d or (d == best_d and t.id < best.id))):
			best = t
			best_dmg = dmg
			best_d = d
	return best


## ¿Hay un establo terminado sin cola al que solo le falta comida para entrenar su mejor jinete (hay oro y población)?
func _stable_waits_for_food() -> bool:
	var kinds: Array[String] = _data.producible_kinds("stable", _age(), _state.civ_of(WHO))
	if kinds.is_empty():
		return false
	var cost: Dictionary = _unit_cost(kinds[0])
	if _stock("food") >= int(cost.get("food", 0)) or _stock("gold") < int(cost.get("gold", 0)):
		return false
	for b in _own_buildings("stable"):
		if b.complete and b.queue.is_empty() and b.hp > 0:
			return true
	return false


## Punto de reunión de cada cuartel: entre su centro urbano y la salida hacia la zona del jugador.
func _set_rally() -> void:
	var target: Vector2i = _tc.origin + _tc.size / 2 + _toward_enemy(_p("rally_distance"))
	for b in _military_buildings():
		if b.complete and b.rally.is_empty():
			_s.set_rally_point(b.id, target, -1, WHO)


## Enemigos visibles (del bando contrario) a `defend_radius` de algún edificio propio, el más cercano primero.
func _threats() -> Array[Unit]:
	var radius: int = _p("defend_radius")
	var found: Array = []
	var ids: Array = _state.units.keys()
	ids.sort()
	var mine: Array[Building] = _own_buildings()
	for id in ids:
		var t: Unit = _state.units[id]
		if t.dead or t.owner == WHO or (_vision != null and not _vision.is_visible(t.pos)):
			continue
		var best: int = 1000000
		for b in mine:
			best = mini(best, _dist_to(b, t.pos))
		if best <= radius:
			found.append([best, t.id])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array[Unit] = []
	for f in found:
		out.append(_state.units[f[1]])
	return out


## Defensa: los soldados libres atacan al enemigo más cercano a su base; sin amenazas, vuelven a la reunión.
func _military() -> void:
	var soldiers: Array[Unit] = _soldiers()
	if soldiers.is_empty():
		return
	var threats: Array[Unit] = _threats()
	# Retraso al reaccionar (dificultad): la amenaza debe llevar `react_delay` turnos a la vista antes de defender.
	var mem: Dictionary = _mem()
	if threats.is_empty():
		mem.erase("threat_since")
	elif not mem.has("threat_since"):
		mem["threat_since"] = _state.turn
	if not threats.is_empty() and _state.turn - int(mem["threat_since"]) < _p("react_delay"):
		return
	var rally: Vector2i = _rally_pos()
	var wave: Array = _wave_ids() if not _tc_in_danger() else []
	for u in soldiers:
		var wave_defending: bool = wave.has(u.id) and not threats.is_empty()
		if not wave_defending and (not _idle(u) or wave.has(u.id)):
			continue
		if not threats.is_empty():
			var best: Unit = _best_target(u, threats)
			if best != null:
				_s.order_attack([u.id] as Array[int], best.id, WHO)
		elif _cheb(u.pos, rally) > 3:
			_s.order_move([u.id] as Array[int], rally, WHO)


func _rally_pos() -> Vector2i:
	for b in _military_buildings():
		if not b.rally.is_empty():
			return Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1]))
	return _tc.origin + _tc.size / 2 + _toward_enemy(_p("rally_distance"))


# --- 9. Oleadas (parte 4) ---

func _mem() -> Dictionary:
	return _state.ai_memory


func _wave_ids() -> Array:
	return _mem().get("wave_ids", []) if _mem().get("wave_active", false) else []


## El centro urbano está dañado por debajo de `recall_hp_pct`: la oleada en marcha vuelve a defender.
func _tc_in_danger() -> bool:
	return _tc.hp * 100 < _tc.max_hp * _p("recall_hp_pct")


## Edificios del jugador que el rival ha visto y no sabe en ruinas, del más cercano a su centro urbano al más lejano.
## Las murallas y puertas solo cuentan si no conoce otra cosa: si le cierran el paso, las ataca al ir a por lo demás.
func _known_enemy_buildings() -> Array[int]:
	var found: Array = []
	var barriers: Array = []
	if _vision != null:
		for id in _vision.seen_buildings:
			var s: Dictionary = _vision.seen_buildings[id]
			if s["owner"] == WHO or s.get("ruined", false):
				continue
			var entry: Array = [_cheb(_tc.origin, s["origin"]), int(id)]
			if _data.is_barrier(String(s["kind"])):
				barriers.append(entry)
			else:
				found.append(entry)
	if found.is_empty():
		found = barriers
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out: Array[int] = []
	for f in found:
		out.append(f[1])
	return out


## Enemigos visibles (unidades del otro bando) a `radius` o menos de `p` que `attacker` puede golpear; el más cercano primero.
func _visible_enemy_near(p: Vector2i, radius: int, attacker: Unit = null) -> Unit:
	var best: Unit = null
	var best_d: int = radius + 1
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = _state.units[id]
		if t.dead or t.owner == WHO or (_vision != null and not _vision.is_visible(t.pos)) \
				or (attacker != null and not _data.can_target(attacker, t)):
			continue
		var d: int = _cheb(p, t.pos)
		if d < best_d:
			best = t
			best_d = d
	return best


## Casilla a la que marcha una oleada que aún no ha visto la base: junto a la zona del otro lado, lo bastante cerca
## para descubrir el centro urbano al llegar.
func _zone_target() -> Vector2i:
	var starts: Array[Vector2i] = _data.start_positions()
	var mine: int = _data.player_start(WHO)
	return starts[0 if mine != 0 else 1] - _toward_enemy(3)


func _attack_waves() -> void:
	var mem: Dictionary = _mem()
	var soldiers: Array[Unit] = _soldiers()
	if not mem.get("wave_active", false):
		var need: int = _p("wave_size") + _p("wave_growth") * int(mem.get("wave_number", 0))
		if _state.turn < _p("first_attack_turn") or soldiers.size() < need:
			return
		var ids: Array = []
		for u in soldiers:
			ids.append(u.id)
		mem["wave_active"] = true
		mem["wave_ids"] = ids
		mem["wave_start"] = ids.size()
		mem["wave_number"] = int(mem.get("wave_number", 0))
	var members: Array[Unit] = []
	for u in soldiers:
		if _wave_ids().has(u.id):
			members.append(u)
	var alive: Array = []
	for u in members:
		alive.append(u.id)
	mem["wave_ids"] = alive
	# Retirada: menos de la mitad de los que salieron (o ninguno) vuelve a la reunión y espera otra oleada.
	if members.size() * 2 < int(mem["wave_start"]):
		_end_wave(members)
		return
	if _tc_in_danger():
		return # la defensa los usa
	var targets: Array[int] = _known_enemy_buildings()
	if targets.is_empty():
		# Sin base conocida: marchan hacia la zona del otro lado; si llegan y no hay nada, vuelven.
		var zone: Vector2i = _zone_target()
		var arrived: int = 0
		for u in members:
			if _cheb(u.pos, zone) <= 1:
				arrived += 1
		if arrived * 2 >= members.size():
			_end_wave(members)
			return
		for u in members:
			var foe: Unit = _visible_enemy_near(u.pos, _p("engage_radius"), u)
			var o: Order = u.order
			var active: bool = o != null and o.is_active()
			var marching: bool = active and (o.type == Order.TYPE_MOVE or o.type == Order.TYPE_ATTACK_MOVE)
			if foe != null and (not active or marching):
				_s.order_attack([u.id] as Array[int], foe.id, WHO)
			elif not active or (marching and _cheb(o.target_pos, zone) > 4):
				# Avanzar atacando (#243, parte 6): por el camino atacan a lo que vean.
				_s.order_attack_move([u.id] as Array[int], zone, WHO)
		return
	for u in members:
		var foe: Unit = _visible_enemy_near(u.pos, _p("engage_radius"), u)
		var o: Order = u.order
		var active: bool = o != null and o.is_active()
		if foe != null and (not active or (o.type == Order.TYPE_ATTACK and o.target_unit_id < 0
				and _cheb(u.pos, foe.pos) <= 3)):
			_s.order_attack([u.id] as Array[int], foe.id, WHO)
		elif not active or o.type == Order.TYPE_MOVE:
			_s.order_attack_building([u.id] as Array[int], _nearest_target(u.pos, targets), WHO)


## Del edificio objetivo más cercano a la unidad (entre los conocidos; empate por id).
func _nearest_target(p: Vector2i, targets: Array[int]) -> int:
	var best: int = targets[0]
	var best_d: int = 1000000
	for id in targets:
		var s: Dictionary = _vision.seen_buildings[id]
		var d: int = _cheb(p, s["origin"])
		if d < best_d:
			best = id
			best_d = d
	return best


func _end_wave(members: Array[Unit]) -> void:
	var rally: Vector2i = _rally_pos()
	for u in members:
		_s.order_move([u.id] as Array[int], rally, WHO)
	var mem: Dictionary = _mem()
	mem["wave_active"] = false
	mem["wave_ids"] = []
	mem["wave_start"] = 0
	mem["wave_number"] = int(mem.get("wave_number", 0)) + 1
