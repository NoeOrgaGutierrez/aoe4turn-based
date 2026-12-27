class_name RivalAI
extends RefCounted
## IA del rival (#222, partes 2 a 4: economía, militar y ataque). Es una función del estado: cada turno, antes de resolver, lee solo lo suyo
## (reservas, unidades, edificios y su niebla) y da órdenes por las mismas funciones de `GameSession` que usa la
## interfaz, así que costes, población, niebla y alcance los valida el juego. No guarda memoria: todo sale del estado
## (guardar y cargar no cambia lo que hace) y no usa azar. Desempates fijos: id menor, luego y menor, luego x menor.

## Bando que lleva esta IA.
var who: String = Unit.OWNER_RIVAL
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
## Le falta un depósito de comida o madera y aún no puede pagarlo: las demás obras esperan (las casas, solo si queda sitio).
var _needs_depot: bool = false


static func play(session: GameSession, owner: String = Unit.OWNER_RIVAL) -> void:
	if session.state == null or session.data == null or session.is_resolving:
		return
	var ai := RivalAI.new()
	ai.who = owner
	ai._s = session
	ai._state = session.state
	ai._data = session.data
	ai._vision = session.state.vision_of(owner)
	ai._run()


## Parámetro de la IA con la dificultad de la partida.
func _p(key: String) -> int:
	return _data.ai_param(key, String(_state.ai.get(who, "normal")))


## Reparto de aldeanos por recurso: el de `ai.json` y, con la dificultad, `stone_share` puntos más de piedra (los
## quita de la madera) para poder pagar torres y murallas. Del oro y la piedra que ya sobran (`hoard_limit`, o lo que
## pida la edad siguiente si es más) no recoge: esos puntos pasan a la comida y la madera, a partes iguales.
func _share() -> Dictionary:
	var out: Dictionary = _data.ai_share(_age()).duplicate()
	var stone: int = mini(_p("stone_share"), int(out["wood"]))
	if stone > 0 and not _own_buildings("barracks").is_empty(): # antes, la madera hace falta para arrancar
		out["stone"] = int(out["stone"]) + stone
		out["wood"] = int(out["wood"]) - stone
	var next: Dictionary = _data.age_cost(_age() + 1) if _age() < mini(_p("max_age"), _data.age_count()) else {}
	for type in ["gold", "stone"]:
		if _stock(type) >= maxi(_p("hoard_limit"), int(next.get(type, 0))):
			var spare: int = int(out[type])
			out[type] = 0
			out["wood"] = int(out["wood"]) + spare / 2
			out["food"] = int(out["food"]) + spare - spare / 2
	return out


func _run() -> void:
	_tc = _find_tc()
	if _tc == null:
		return
	if MilitarySchool.pending_viziers(_state, _data, who) > 0:
		_s.name_vizier(String(MilitarySchool.vizier_options(_state, _data, who)[0]["id"]), who)
	_build_depots()
	_advance_age()
	RivalAICivs.build_and_train(self)
	_train_villagers()
	_build_house()
	_help_sites()
	_build_barracks()
	_build_archery_range()
	_build_stable()
	_build_extras()
	RivalAIDefensas.run(self)
	_build_farms()
	_research()
	_train_soldiers()
	_set_rally()
	_assign_idle()
	_attack_waves()
	_military()
	RivalAICivs.place_units(self)
	_explore()


# --- Consulta del propio estado ---

func _find_tc() -> Building:
	var ids: Array = _state.buildings.keys()
	ids.sort()
	var home: Vector2i = _data.start_positions()[_state.players.find(who)]
	var best: Building = null # el más cercano a su zona de inicio: uno conquistado lejos no pasa a ser su base
	for id in ids:
		var b: Building = _state.buildings[id]
		if b.owner == who and b.kind == "town_center" and b.complete and not b.is_ruined() \
				and (best == null or _dist_to(b, home) < _dist_to(best, home)):
			best = b
	return best


func _own_buildings(kind: String = "") -> Array[Building]:
	var out: Array[Building] = []
	var ids: Array = _state.buildings.keys()
	ids.sort()
	for id in ids:
		var b: Building = _state.buildings[id]
		if b.owner == who and not b.is_ruined() and (kind == "" or b.kind == kind):
			out.append(b)
	return out


func _villagers() -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = _state.units[id]
		if u.owner == who and not u.dead and _data.can_work(u.kind):
			out.append(u)
	return out


static func _idle(u: Unit) -> bool:
	return u.order == null or not u.order.is_active()


func _stock(type: String) -> int:
	return int(_state.stocks_of(who).get(type, 0))


func _can_pay(kind: String) -> bool:
	return _afford(_mods().building_cost(kind))


## Edad actual del rival (1-6) y sus efectos (civilización, mejoras y edad): los costes que paga ya los llevan aplicados.
func _age() -> int:
	return _state.age_of(who)


func _mods() -> Modifiers:
	return _state.mods_of(who, _data)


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
	return _s.lock_reason(kind, who) == ""


## Recursos conocidos de `type` que no están en terreno enemigo; con `inside`, solo donde ya puede recoger.
func _known_resources(type: String, inside: bool = false) -> Array[ResourceNode]:
	var out: Array[ResourceNode] = []
	var frontier: Frontier = Frontier.of(_state, _data, who)
	var ids: Array = _state.resources.keys()
	ids.sort()
	for id in ids:
		var r: ResourceNode = _state.resources[id]
		if r.type == type and (_vision == null or _vision.knows_resource(id)) \
				and (frontier.can_gather(who, r.pos) if inside else not frontier.hostile(_state, who, r.pos)):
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
	if _army_short() and _stock("food") < int(_unit_cost("villager").get("food", 0)) + _p("army_food"):
		return # la comida es para la tropa que falta
	_s.queue_unit(_tc.id, "villager", who)


## ¿Tiene dónde entrenar y menos tropas de las que tocan? Las que tocan son `early_military_units` o, si es más,
## `army_pct` por cada 100 aldeanos. Mientras falten, van antes que los aldeanos y que ahorrar para la edad siguiente.
func _army_short() -> bool:
	if _soldiers().size() >= mini(_p("max_soldiers"),
			maxi(_p("early_military_units"), _villagers().size() * _p("army_pct") / 100)):
		return false
	for b in _military_buildings():
		if b.complete and b.hp > 0:
			return true
	return false


## Aldeanos que quiere tener: la base de la dificultad y `villager_per_age` más por cada edad pasada de la primera.
func _villager_target() -> int:
	return _p("villager_target") + _p("villager_per_age") * (_age() - 1)


# --- 1b. Edades, edificios de desbloqueo y mejoras (docs/diseño/epocas.md) ---

## Edad a la que toca avanzar ahora (0 si no toca): la siguiente, desde el turno de su plan `age<N>_turn`, sin pasar de
## `max_age` de la dificultad y sin otro monumento en obras.
func _target_age() -> int:
	var next: int = _age() + 1
	if next > mini(_p("max_age"), _data.age_count()) or Progress.monument_in_progress(_state, who) \
			or _villagers().size() < _p("age_min_villagers") + 2 * (next - 2):
		return 0
	return next if _state.turn >= _p("age%d_turn" % next) else 0


## Levanta el monumento de la edad siguiente cuando toca, con una de sus dos ventajas (fija por semilla y edad). Si solo
## le faltan los recursos, los reserva (las tropas, mejoras y edificios extra esperan) salvo que haya enemigos encima
## o, desde la edad 3 (cara), le falten sus `early_military_units` tropas: entonces manda la defensa.
func _advance_age() -> void:
	_reserved = {}
	var target: int = 0 if _needs_depot else _target_age()
	if target == 0:
		return
	var r: Dictionary = _s.can_advance_age(who)
	if r["ok"]:
		var options: Array[String] = _data.monument_advantages(_state.civ_of(who), target)
		if options.is_empty():
			return
		_place("monument:" + options[posmod(_state.seed + target, options.size())], _tc.origin + _tc.size / 2, false)
	elif r["reason"] == "no_resources" and _threats().is_empty() \
			and (target == 2 or not _army_short()):
		# Solo cuando ya tiene buena parte (`age_reserve_pct`): si guardase desde cero, dejaría de crecer muchos turnos.
		# Pasados `age_patience` turnos de su plan, guarda igualmente para no quedarse atascado en la edad.
		var cost: Dictionary = _data.age_cost(target)
		var late: bool = _state.turn >= _p("age%d_turn" % target) + _p("age_patience")
		for type in cost:
			if not late and _stock(type) * 100 < int(cost[type]) * _p("age_reserve_pct"):
				return
		_reserved = cost


## Edificios de `ai.json -> extra_buildings` (herrería, taller de asedio, fábrica, aeródromo): uno por turno como mucho.
func _build_extras() -> void:
	if _needs_depot or _saving_for_house():
		return
	var extra: Dictionary = _data.ai_extra_buildings()
	for kind: String in extra:
		if not _wants_extra(kind, extra[kind]):
			continue
		if _place(kind, _tc.origin + _tc.size / 2 + _toward_enemy(int(extra[kind]["toward"])), false) >= 0:
			return


func _wants_extra(kind: String, plan: Dictionary) -> bool:
	if not _unlocked(kind) or _count_sites(kind) > 0 or _own_buildings(kind).size() >= int(plan["max"]):
		return false
	if Population.current(_state, who) < int(plan["after_pop"]):
		return false
	for b in _own_buildings():
		if b.kind != kind and _mods().roles(b.kind).has(kind):
			return false # otro edificio ya hace su trabajo
	return _afford(_mods().building_cost(kind))


## Investiga una mejora por turno como mucho (la primera de `tech_priority` que pueda y pague), hasta `max_techs` entre
## las ya hechas y las que están en cola. Con enemigos encima, las tropas van antes.
func _research() -> void:
	var done: int = _state.techs.get(who, []).size()
	for b in _own_buildings():
		for e in b.queue:
			if e.has("tech"):
				done += 1
	if done >= _p("max_techs") or not _threats().is_empty():
		return
	for tech in _data.ai_tech_priority():
		if _s.tech_state(tech, who) != "available":
			continue
		for b in _own_buildings():
			if not _mods().roles(b.kind).has(_data.tech_building(tech)):
				continue
			var r: Dictionary = _s.can_research(b.id, tech, who)
			if r["ok"] and _afford(r["cost"]):
				_s.research_tech(b.id, tech, who)
				return


# --- 2. Casas ---

## Población que aún cabe.
func _room() -> int:
	return Population.maximum(_state, _data, who) - Population.current(_state, who)


## Casi sin sitio y sin casa en obras: la madera es para la casa, porque sin ella no sale nadie más.
func _saving_for_house() -> bool:
	return _room() <= 2 and _count_sites("house") == 0 and not _at_population_cap()


## ¿Está ya en el tope de población de la partida? Más casas no servirían.
func _at_population_cap() -> bool:
	return Population.maximum(_state, _data, who) >= _data.population_cap()


func _build_house() -> void:
	if _room() > (0 if _needs_depot else _p("house_margin")) or _at_population_cap() or _count_sites("house") > 0 or not _can_pay("house"):
		return
	_place("house", _tc.origin + _tc.size / 2, false)


## Pone una obra de `kind` en la primera casilla libre (y, x) más cercana a `center`, dentro de `build_radius`, con
## un aldeano. `walkable_ok`: puede tocar otros edificios (granjas). Devuelve el id de la obra o -1.
func _place(kind: String, center: Vector2i, walkable_ok: bool) -> int:
	var worker: Unit = _nearest_worker(center, false)
	if worker == null:
		return -1
	var size: Vector2i = _data.building_size(GameData.base_kind(kind))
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
		var r: Dictionary = _s.order_build([worker.id] as Array[int], kind, origin, who)
		if r["ok"]:
			_busy[worker.id] = true
			return int(r["building_id"])
		if r["reason"] in ["not_buildable", "cannot_work", "resolving", "age", "no_resources"]:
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
	for site in _own_buildings():
		if site.complete or site.barrier != "":
			continue # los tramos de muralla los levantan encadenados los de su línea
		var per_site: int = _p("monument_builders" if site.monument_age > 0 else "builders_per_site")
		var have: int = 0
		for u in _villagers():
			var o: Order = u.order
			if o != null and o.is_active() and o.type == Order.TYPE_BUILD and o.target_building_id == site.id:
				have += 1
		while have < per_site:
			# Las casas urgentes también las ayuda a levantar quien está recogiendo.
			var w: Unit = _nearest_worker(site.origin, site.kind != "house" or _room() > 2)
			if w == null:
				break
			var r: Dictionary = _s.order_help_build([w.id] as Array[int], site.id, who)
			_busy[w.id] = true
			if not r["ok"]:
				break
			have += 1


# --- 4. Depósitos ---

func _build_depots() -> void:
	# La comida y la madera no esperan a nada: sin un depósito cerca, cada viaje largo frena todo lo demás.
	var saving: bool = _saving_for_barracks() or _saving_for_archery() or _saving_for_stable() \
		or _villagers().size() < _p("gold_after_villagers")
	for type in ["food", "wood", "gold", "stone"]:
		if saving and type in ["gold", "stone"]:
			continue
		if int(_share()[type]) <= 0 and type != "food":
			continue
		var res: ResourceNode = _target_resource(type)
		if res == null and type in ["food", "wood"] and _state.turn < _p("farm_wait_turns"):
			_needs_depot = true # aún no lo ha encontrado: guarda la madera para el depósito
		if res == null:
			continue
		var camp: String = _camp_for(type)
		if camp == "" or _count_sites(camp) > 0 or (_saving_for_house() and not _own_buildings(camp).is_empty()) \
				or (_depot_distance(type, res.pos) <= _p("deposit_distance") and Frontier.of(_state, _data, who).can_gather(who, res.pos)):
			continue
		if not _can_pay(camp):
			_needs_depot = _needs_depot or type in ["food", "wood"]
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
		if b.complete and _mods().accepts_type(b.kind, type):
			best = mini(best, _dist_to(b, p))
	return best


## Recurso conocido de `type` más cercano al centro urbano; empate por id. Cuando ya puede cultivar, no va a por comida
## a más de `mill_max_distance`. Con `inside`, solo dentro de su frontera; sin él, también donde podría poner un depósito.
func _target_resource(type: String, inside: bool = false) -> ResourceNode:
	var best: ResourceNode = null
	var best_d: int = 0
	for r in _known_resources(type, inside):
		var d: int = _dist_to(_tc, r.pos)
		if best == null or d < best_d:
			best = r
			best_d = d
	if best != null and type == "food" and best_d > _p("mill_max_distance") and _farm_phase():
		return null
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
		var r: Dictionary = _s.order_build([worker.id] as Array[int], kind, origin, who)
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
	if _needs_depot or _saving_for_house() or _saving_for_barracks() or _saving_for_archery():
		return
	if not _farm_phase() or _count_sites("farm") > 0 or not _can_pay("farm"):
		return
	if _own_buildings("farm").size() >= _food_workers_target():
		return
	# Junto al molino si lo hay, si no (o si su centro urbano mejora las granjas) junto al centro urbano.
	var anchor: Building = _tc
	var mills: Array[Building] = _own_buildings("mill")
	if not mills.is_empty() and mills[0].complete and _mods().farm_ring().is_empty():
		anchor = mills[0]
	_place("farm", anchor.origin + anchor.size / 2, true)


# --- 3. Reparto de aldeanos ---

func _assign_idle() -> void:
	var share: Dictionary = _share()
	var count: Dictionary = {"food": 0, "wood": 0, "gold": 0, "stone": 0}
	var total: int = 0
	var idle: Array[Unit] = []
	var frontier: Frontier = Frontier.of(_state, _data, who)
	for u in _villagers():
		var o: Order = u.order
		if _busy.has(u.id):
			continue
		if _idle(u) or (o.type == Order.TYPE_GATHER and not frontier.can_gather(who, o.target_pos)):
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
	_rebalance(share, count, villagers)


## Pasa a un recolector del recurso que más se pasa del reparto al que más falta, si la diferencia es de un aldeano o
## más en los dos (uno por turno, y solo sin carga, para no perder el viaje).
func _rebalance(share: Dictionary, count: Dictionary, villagers: int) -> void:
	var over: String = ""
	var under: String = ""
	var most: float = 1.0
	var least: float = -1.0
	for type in ["food", "wood", "gold", "stone"]:
		var gap: float = float(count[type]) - float(villagers * int(share[type])) / 100.0
		if gap >= most:
			over = type
			most = gap
		elif gap <= least and _available(type) and (type != "gold" or villagers >= _p("gold_after_villagers")):
			under = type
			least = gap
	if over == "" or under == "":
		return
	for u in _villagers():
		if not _busy.has(u.id) and u.carry_amount == 0 and u.order != null and u.order.is_active() \
				and u.order.type == Order.TYPE_GATHER and u.order.resource_type == over:
			_send(u, under)
			return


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
		if _s.order_farm([u.id] as Array[int], farm.id, who)["ok"]:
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
		return _free_farm() != null or _target_resource("food", true) != null
	return _target_resource(type, true) != null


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
			var r: Dictionary = _s.order_farm([u.id] as Array[int], farm.id, who)
			if r["ok"]:
				_busy[u.id] = true
				return true
	var res: ResourceNode = _target_resource(type, true)
	if res == null:
		return false
	var r2: Dictionary = _s.order_gather([u.id] as Array[int], res.id, who)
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
		if u.owner == who and not u.dead and _data.can_explore(u.kind) \
				and (u.order == null or u.order.type != Order.TYPE_EXPLORE or not u.order.is_active()):
			ids.append(id)
	if not ids.is_empty():
		_s.order_explore(ids, who)


# --- 8. Cuartel y soldados (parte 3) ---

func _soldiers() -> Array[Unit]:
	var out: Array[Unit] = []
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var u: Unit = _state.units[id]
		if u.owner == who and not u.dead and u.attack > 0 and _data.is_military(u.kind):
			out.append(u)
	return out


## Cuartel nuevo cuando la población llega a `barracks_after_pop` (el primero) o hay `second_barracks_villagers`
## aldeanos (los siguientes, hasta `max_barracks`), si hay madera y no hay otro cuartel en obra.
func _build_barracks() -> void:
	var have: int = _own_buildings("barracks").size()
	if _needs_depot or _saving_for_house() or not _wants_barracks() or not _can_pay("barracks"):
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
	if _needs_depot or _saving_for_house() or not _wants_archery_range() or not _can_pay("archery_range"):
		return
	_place("archery_range", _tc.origin + _tc.size / 2 + _toward_enemy(7), false)


func _wants_archery_range() -> bool:
	if not _unlocked("archery_range") or _own_buildings("archery_range").size() >= _p("max_archery_ranges") \
			or _count_sites("archery_range") > 0:
		return false
	return Population.current(_state, who) >= _p("archery_after_pop")


## Lo mismo para el primer establo (#221 parte 4): espera depósitos, pero no las granjas.
func _saving_for_stable() -> bool:
	return _own_buildings("stable").is_empty() and _wants_stable()


## Establo con la misma idea: al llegar a `stable_after_pop` de población, hasta `max_stables`, si hay madera y no hay
## otro en obra. Va junto a su centro urbano hacia la zona del jugador, a otra distancia que el cuartel y el campo de tiro.
func _build_stable() -> void:
	if _needs_depot or _saving_for_house() or not _wants_stable() or not _can_pay("stable"):
		return
	_place("stable", _tc.origin + _tc.size / 2 + _toward_enemy(10), false)


func _wants_stable() -> bool:
	if not _unlocked("stable") or _own_buildings("stable").size() >= _p("max_stables") or _count_sites("stable") > 0:
		return false
	return Population.current(_state, who) >= _p("stable_after_pop")


func _wants_barracks() -> bool:
	var have: int = _own_buildings("barracks").size()
	if have >= _p("max_barracks") or _count_sites("barracks") > 0:
		return false
	if have == 0:
		return Population.current(_state, who) >= _p("barracks_after_pop")
	return _villagers().size() >= _p("second_barracks_villagers")


## Paso de `n` casillas desde el centro urbano hacia la zona del otro jugador (por simetría del mapa, sin ver nada).
func _toward_enemy(n: int) -> Vector2i:
	var enemy: Vector2i = _enemy_start()
	if enemy == Pathfinder.NO_CELL:
		return Vector2i.ZERO
	var d: Vector2 = Vector2(enemy - _data.start_positions()[_state.players.find(who)])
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
	for k in _data.producible_kinds(b.kind, _age(), _state.civ_of(who)):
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
	var total: int = 0
	for k in counts:
		total += int(counts[k])
	for b in order:
		var list: Array[String] = cands[b.id]
		if counter_ready:
			# No entrena lo que el grueso enemigo visible vence.
			var kept: Array[String] = []
			for k in list:
				if not avoid.has(k):
					kept.append(k)
			list = kept
		while b.queue.size() < _p(QUEUE_PARAM[b.kind]) and total < _p("max_soldiers"):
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
			if _villagers().size() < _villager_target() and not _army_short() \
					and _stock("food") < int(cost.get("food", 0)) + int(_unit_cost("villager").get("food", 0)):
				break
			if not _afford(cost) or not _s.queue_unit(b.id, unit_kind, who):
				break
			counts[unit_kind] = int(counts.get(unit_kind, 0)) + 1
			total += 1


## Tipo de tropa más numeroso entre las enemigas que ve ahora ("" si no ve ninguna). Empate: el tipo con la unidad de id menor.
## Solo cuenta lo que hay en su visión: lo que no ve no cambia su decisión.
func _dominant_enemy() -> String:
	var count: Dictionary = {}
	var first: Dictionary = {}
	var ids: Array = _state.units.keys()
	ids.sort()
	for id in ids:
		var t: Unit = _state.units[id]
		if t.dead or _state.allied(t.owner, who) or t.attack <= 0 or not _data.is_military(t.kind) \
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
	var kinds: Array[String] = _data.producible_kinds("stable", _age(), _state.civ_of(who))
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
			_s.set_rally_point(b.id, target, -1, who)


## Enemigos visibles (del bando contrario) a `defend_radius` de algún edificio propio, el más cercano primero.
func _threats() -> Array[Unit]:
	var radius: int = _p("defend_radius")
	var found: Array = []
	var ids: Array = _state.units.keys()
	ids.sort()
	var mine: Array[Building] = _own_buildings()
	for id in ids:
		var t: Unit = _state.units[id]
		if t.dead or _state.allied(t.owner, who) or (_vision != null and not _vision.is_visible(t.pos)):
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
	if not _mem().get("wave_active", false) and RivalAICivs.escort_relic(self, soldiers):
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
				_s.order_attack([u.id] as Array[int], best.id, who)
		elif _cheb(u.pos, rally) > 3:
			_s.order_move([u.id] as Array[int], rally, who)


func _rally_pos() -> Vector2i:
	for b in _military_buildings():
		if not b.rally.is_empty():
			return Vector2i(int(b.rally["pos"][0]), int(b.rally["pos"][1]))
	return _tc.origin + _tc.size / 2 + _toward_enemy(_p("rally_distance"))


# --- 9. Oleadas (parte 4) ---

func _mem() -> Dictionary:
	return _state.memory_of(who)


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
			if _state.allied(String(s["owner"]), who) or s["owner"] == Unit.OWNER_NEUTRAL or s.get("ruined", false):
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
		if t.dead or _state.allied(t.owner, who) or (_vision != null and not _vision.is_visible(t.pos)) \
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
	var enemy: Vector2i = _enemy_start()
	return (enemy if enemy != Pathfinder.NO_CELL else _tc.origin) - _toward_enemy(3)


## Zona de inicio del contrario más cercano que sigue en juego (empate: la primera plaza); NO_CELL si no queda ninguno.
func _enemy_start() -> Vector2i:
	var starts: Array[Vector2i] = _data.start_positions()
	var mine: int = _state.players.find(who)
	var best: Vector2i = Pathfinder.NO_CELL
	for other in _state.active_players():
		var i: int = _state.players.find(other)
		if not _state.allied(other, who) and i < starts.size() and mine < starts.size() \
				and (best == Pathfinder.NO_CELL or starts[i].distance_squared_to(starts[mine]) < best.distance_squared_to(starts[mine])):
			best = starts[i]
	return best


func _attack_waves() -> void:
	var mem: Dictionary = _mem()
	var soldiers: Array[Unit] = _soldiers()
	if not mem.get("wave_active", false):
		var need: int = mini(_p("max_soldiers"), _p("wave_size") + _p("wave_growth") * int(mem.get("wave_number", 0)))
		if _state.turn < _p("first_attack_turn") or soldiers.size() < need or RivalAICivs.relic_target(self).x >= 0:
			return
		var ids: Array = []
		for u in soldiers:
			ids.append(u.id)
		mem["wave_active"] = true
		mem["wave_ids"] = ids
		mem["wave_start"] = ids.size()
		mem["wave_number"] = int(mem.get("wave_number", 0))
	var members: Array[Unit] = []
	var waiting: Array[Unit] = []
	for u in soldiers:
		if _wave_ids().has(u.id):
			members.append(u)
		else:
			waiting.append(u)
	# Refuerzos: cuando los que esperan en la base son tantos como la primera oleada, salen a unirse a la que está en marcha.
	if waiting.size() >= _p("wave_size") and not _tc_in_danger() and _threats().is_empty():
		members.append_array(waiting)
		mem["wave_start"] = members.size()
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
				_s.order_attack([u.id] as Array[int], foe.id, who)
			elif not active or (marching and _cheb(o.target_pos, zone) > 4):
				# Avanzar atacando (#243, parte 6): por el camino atacan a lo que vean.
				_s.order_attack_move([u.id] as Array[int], zone, who)
		return
	for u in members:
		var foe: Unit = _visible_enemy_near(u.pos, _p("engage_radius"), u)
		var o: Order = u.order
		var active: bool = o != null and o.is_active()
		if foe != null and (not active or (o.type == Order.TYPE_ATTACK and o.target_unit_id < 0
				and _cheb(u.pos, foe.pos) <= 3)):
			_s.order_attack([u.id] as Array[int], foe.id, who)
		elif not active or o.type == Order.TYPE_MOVE:
			_s.order_attack_building([u.id] as Array[int], _nearest_target(u.pos, targets), who)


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
		_s.order_move([u.id] as Array[int], rally, who)
	var mem: Dictionary = _mem()
	mem["wave_active"] = false
	mem["wave_ids"] = []
	mem["wave_start"] = 0
	mem["wave_number"] = int(mem.get("wave_number", 0)) + 1
