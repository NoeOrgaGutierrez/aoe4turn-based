class_name GameSession
extends RefCounted
## Fachada entre la UI y la simulación (contracts/game-session.md).

signal state_changed
signal turn_resolved(events: Array[Dictionary])
signal turn_started(turn: int)
## La partida ha acabado (#223): "player", "rival" o "draw". Se emite al acabar la resolución del turno (tras las
## animaciones) o al instante al rendirse.
signal game_over(winner: String)

var state: GameState = null
var is_resolving: bool = false
var data: GameData = null
## Si es true (lo activa la UI), `is_resolving` sigue activo tras `end_turn` hasta que la UI
## llama a `finish_resolution()` al terminar las animaciones. Sin UI se libera al instante.
var hold_resolution: bool = false
## Si es true, el rival (#222) da sus órdenes con `RivalAI` al terminar el turno del jugador, antes de resolver.
var rival_ai_enabled: bool = true
## Multijugador (#230, parte 3): jugador cuyas órdenes se apuntan en `order_log` ("" = no se apuntan). Con él puesto,
## cada turno empieza guardando una copia del estado (`turn_start`) para resolver en red desde ahí.
var log_owner: String = ""
var order_log: OrderLog = null
var turn_start: Dictionary = {}
## >0 mientras una orden llama a otra (p. ej. avanzar atacando usa mover): solo se apunta la de fuera.
var _log_muted: int = 0


## Genera mapa, centro urbano y aldeanos; turno 1. `map_type` vacío y `map_size` 0 usan los valores por defecto.
## `difficulty`: dificultad de la IA del rival ("easy", "normal", "hard"); vacío = la de `data/ai.json`.
## `player_civ` / `rival_civ`: civilización de cada jugador (`data/civilizations.json`); vacía = la del jugador por
## defecto (`valle`) y, para el rival, una de las otras elegida por la semilla.
func new_game(seed_value: int, difficulty: String = "", player_civ: String = "", rival_civ: String = "",
		map_type: String = "", map_size: int = 0) -> void:
	if not _load_data():
		return
	data.use_options({})
	state = MapGenerator.generate(seed_value, data, map_type, map_size)
	Progress.assign_civs(state, data, player_civ, rival_civ)
	state.ai_difficulty = difficulty if data.ai_difficulties().has(difficulty) else data.ai_default_difficulty()
	_begin()


## Partida de 1 a 8 jugadores; si todos son máquinas, solo se mira (`watching`). `list`, por orden de plaza: `civ` ("" = al azar por la semilla),
## `ai` (dificultad; "" = persona), `color` (html), `name` y `team` (1 a 8; los del
## mismo número son aliados, y sin él o sin repetir ninguno van todos contra todos). `map_size` es el lado para dos: con más, crece.
## `options`: las de `GameData.use_options` (recursos, ritmo, era inicial y final).
func new_match(seed_value: int, list: Array, map_type: String = "", map_size: int = 0, options: Dictionary = {}) -> void:
	if not _load_data():
		return
	var chosen: Dictionary = data.use_options(options)
	state = MapGenerator.generate(seed_value, data, map_type, data.map_size_for(map_size, list.size()), list.size())
	state.options = chosen
	state.ai.clear()
	var used: Array = list.map(func(p: Dictionary) -> String: return String(p.get("civ", "")))
	for i in list.size():
		var who: String = state.players[i]
		var p: Dictionary = list[i]
		var civ: String = String(p.get("civ", ""))
		if not data.has_civ(civ):
			var free: Array = data.civ_ids().filter(func(id: String) -> bool: return not used.has(id))
			if free.is_empty():
				free = data.civ_ids()
			civ = free[posmod(hash([seed_value, "civ", i]), free.size())]
			used.append(civ)
		state.civs[who] = civ
		if String(p.get("ai", "")) != "":
			state.ai[who] = String(p["ai"])
		if String(p.get("color", "")) != "":
			state.colors[who] = String(p["color"])
	_set_teams(list)
	for i in list.size(): # el nombre escrito o el de su pueblo, numerado si se repite
		var who: String = state.players[i]
		var name: String = String(list[i].get("name", ""))
		if name == "":
			name = data.civ_name(state.civ_of(who))
			var same: Array = state.players.filter(func(o: String) -> bool: return state.civ_of(o) == state.civ_of(who))
			if same.size() > 1:
				name += " %d" % (same.find(who) + 1)
		state.names[who] = name
	Progress.apply_civs(state, data)
	Progress.start_at_age(state, data)
	_choose_viewer()
	_begin()


## Equipos de la partida: solo si hay aliados y alguien contra quien jugar. Los aliados se conocen las bases desde el principio.
func _set_teams(list: Array) -> void:
	var teams: Dictionary = {}
	for i in list.size():
		teams[state.players[i]] = int(list[i].get("team", 0)) if int(list[i].get("team", 0)) > 0 else -1 - i
	var count: int = _distinct(teams.values())
	if count < 2 or count == list.size():
		return
	state.teams = teams
	for b: Building in state.buildings.values():
		if b.kind != "town_center":
			continue
		for who in state.players:
			if who != b.owner and state.allied(who, b.owner):
				state.vision_of(who).discover(b.adjacent_cells(), state, data.start_explored() - 1)
	state.update_visions(data)


static func _distinct(values: Array) -> int:
	var seen: Dictionary = {}
	for v: Variant in values:
		seen[v] = true
	return seen.size()


func default_civ() -> String:
	return data.default_player_civ() if _load_data() else ""


func _load_data() -> bool:
	if data == null:
		data = GameData.new()
		if not data.load_all():
			push_error("GameSession: datos inválidos: %s" % str(data.errors))
			return false
	return true


func _begin() -> void:
	is_resolving = false
	_begin_turn_log()
	state_changed.emit()
	turn_started.emit(state.turn)


## Carga una partida guardada (#225): sustituye el estado y sigue desde ahí, idéntica. Con la partida ya acabada queda
## congelada. Devuelve false si faltan los datos del juego.
func load_game(loaded: GameState) -> bool:
	if loaded == null:
		return false
	if not _load_data():
		return false
	state = loaded
	data.use_options(state.options)
	data.use_map_size(state.map.width, state.players.size()) # las zonas de inicio salen del tamaño y de cuántos juegan
	is_resolving = loaded.winner != ""
	_choose_viewer()
	_begin_turn_log()
	state_changed.emit()
	turn_started.emit(state.turn)
	return true


## Multijugador (#230): copia del estado al empezar el turno y registro vacío para las órdenes de `log_owner`.
func _begin_turn_log() -> void:
	if log_owner == "" or state == null:
		return
	order_log = OrderLog.new()
	turn_start = state.to_dict()


## Apunta una orden de `who` si es la de `log_owner` (y no se está resolviendo, que la ignora).
func _rec(f: String, args: Array, who: String) -> void:
	if order_log != null and who == log_owner and _log_muted == 0 and state != null and not is_resolving:
		order_log.add(f, args)


## Resuelve un turno en red (#230): vuelve al estado del inicio del turno, aplica las órdenes de `player` y después las
## de `rival` (listas como las de `OrderLog.entries`, vengan de la pantalla o de la red) y resuelve, sin IA. Así los dos
## navegadores llegan al mismo estado aunque cada uno haya visto antes solo sus propias órdenes.
func resolve_with_orders(player_orders: Variant, rival_orders: Variant) -> void:
	resolve_orders({Unit.OWNER_PLAYER: player_orders, Unit.OWNER_RIVAL: rival_orders})


## Lo mismo con las órdenes de cada persona (bando -> órdenes). `gone`: bandos que se han rendido y causan baja ahora. Las
## máquinas (`state.ai`) juegan después, igual en todos los navegadores.
func resolve_orders(orders: Dictionary, gone: Array = []) -> void:
	if state == null or is_resolving or is_over():
		return
	if not turn_start.is_empty():
		var restored: GameState = GameState.from_dict(turn_start, data)
		if restored != null:
			state = restored
	var saved_owner: String = log_owner
	log_owner = "" # lo que se aplica ahora no se vuelve a apuntar
	order_log = null
	set_block_signals(true)
	for who in state.players: # siempre en el mismo orden, llegaran como llegaran
		if gone.has(who):
			TurnResolver.give_up(state, who)
		elif orders.has(who) and not state.eliminated.has(who):
			OrderLog.from_variant(orders[who]).apply(self, who)
	_play_ais()
	set_block_signals(false)
	log_owner = saved_owner
	is_resolving = true
	var events: Array[Dictionary] = TurnResolver.resolve(state, data)
	turn_resolved.emit(events)
	state_changed.emit()
	if not hold_resolution:
		finish_resolution()


## Suma de control del estado actual (#230): igual en los dos navegadores si la partida va sincronizada.
func checksum() -> String:
	return OrderLog.checksum(state)


## Jugador que da las órdenes por defecto: el humano. La IA del rival (#222) pasa `Unit.OWNER_RIVAL` en `who`: las
## órdenes solo valen sobre lo propio y pasan por las mismas validaciones.
const HUMAN := Unit.OWNER_PLAYER

## Jugador de esta pantalla (#230, parte 4): `player` contra la IA; en red, el invitado es `rival`. Las órdenes sin
## `who` (las de la pantalla) son suyas, y la pantalla se dibuja desde él (niebla, recursos, selección...).
var me: String = HUMAN

## `me` de quien solo mira una partida entre máquinas: no es ningún bando, así que lo ve todo (no tiene niebla) y sus órdenes no
## valen sobre nada.
const WATCHER := "espectador"

## ¿Se está mirando una partida en la que no juega ninguna persona?
var watching: bool:
	get: return me == WATCHER


## Pone a mirar si todos los bandos los lleva la máquina; si no, deja de mirar.
func _choose_viewer() -> void:
	if state.players.size() > 1 and state.players.all(func(who: String) -> bool: return state.ai.has(who)):
		me = WATCHER
	elif watching:
		me = HUMAN


## `who` vacío = el jugador de esta pantalla.
func _who(who: String) -> String:
	return me if who == "" else who


## Un contrario de `who` que siga en juego (con dos, el otro).
func opponent_of(who: String) -> String:
	for other in state.active_players():
		if other != who:
			return other
	return Unit.OWNER_RIVAL if who == Unit.OWNER_PLAYER else Unit.OWNER_PLAYER


## Orden de mover. Cada unidad (por id) recibe la casilla con hueco más cercana (por ruta) al destino:
## en el destino cabe una escuadra o `tile_capacity` civiles (`Squads`) y el resto del grupo va a las siguientes. Ignorada
## durante la resolución.
func order_move(unit_ids: Array[int], target: Vector2i, who: String = "") -> void:
	who = _who(who)
	_rec("order_move", [unit_ids, target], who)
	if state == null or is_resolving or not state.map.in_bounds(target):
		return
	var ids: Array[int] = _own_units(unit_ids, who)
	# El reparto de destinos solo usa lo que `who` sabe (terreno, recursos y edificios recordados y unidades que ve).
	var known: GameMap = _known_map(who)
	var taken: Dictionary = _visible_counts(who, ids)
	var changed: bool = false
	# El campo de distancias desde el destino es el mismo para todas: se calcula una vez.
	var walk: PackedByteArray = known.walkable_grid()
	var field: PackedInt32Array = Pathfinder.distance_field(known, target, who)
	for id in ids:
		if not state.units.has(id):
			continue
		var unit: Unit = state.units[id]
		var cell: Vector2i
		if unit.flying:
			cell = Flight.landing_cell(known, target, taken, unit.room(data.tile_capacity()))
		else:
			cell = Pathfinder.nearest_with_room_in(known, walk, field, taken, unit.room(data.tile_capacity()))
		if cell == Pathfinder.NO_CELL:
			continue
		taken[cell] = int(taken.get(cell, 0)) + unit.load()
		var order := Order.new()
		order.type = Order.TYPE_MOVE
		order.target_pos = cell
		order.pace = _army_pace(unit, ids)
		unit.queue.clear()
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
		changed = true
	if changed:
		state_changed.emit()


## Cancela las órdenes actuales de las unidades propias seleccionadas (atajo Supr).
func cancel_orders(unit_ids: Array[int], who: String = "") -> bool:
	who = _who(who)
	_rec("cancel_orders", [unit_ids], who)
	if state == null or is_resolving:
		return false
	var changed: bool = false
	for id in _own_units(unit_ids, who):
		var unit: Unit = state.units.get(id)
		if unit == null or (unit.order == null and unit.path.is_empty()):
			continue
		unit.queue.clear()
		unit.order = null
		unit.path.clear()
		unit.state = Unit.State.IDLE
		changed = true
	if changed:
		state_changed.emit()
	return changed


## Avanzar atacando (#243, parte 6): las unidades militares van hacia `target` (repartidas como con Mover) atacando
## por el camino a los enemigos que vean. Las que no atacan se ignoran, salvo los carros de suministros,
## que van con ellas; si no queda ninguna, `cannot_attack`.
func order_attack_move(unit_ids: Array[int], target: Vector2i, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_attack_move", [unit_ids, target], who)
	if state == null or data == null or is_resolving or not state.map.in_bounds(target):
		return {"ok": false, "reason": "not_found"}
	var ids: Array[int] = []
	var baggage: Array[int] = [] # los carros de suministros van con los demás, pero solo andan
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units.get(id)
		if u != null and data.is_military(u.kind):
			(ids if u.attack > 0 else baggage).append(id)
	if ids.is_empty():
		return {"ok": false, "reason": "cannot_attack"}
	_log_muted += 1
	order_move(ids + baggage, target, who)
	_log_muted -= 1
	for id in ids:
		var o: Order = state.units[id].order
		if o != null and o.type == Order.TYPE_MOVE:
			o.type = Order.TYPE_ATTACK_MOVE
	state_changed.emit()
	return {"ok": true, "reason": ""}


## Encola una orden: cada unidad la hará al acabar las que ya tiene (la que no tiene ninguna, ya). `kind`: `Order.TYPE_MOVE` o
## `TYPE_ATTACK_MOVE` (a `target`), `TYPE_ATTACK` (a la unidad o edificio `target_id`) o `TYPE_EXPLORE`. Valen las mismas
## comprobaciones que al darla sin encolar. Los aldeanos no encolan: van solos.
func order_next(unit_ids: Array[int], kind: String, target: Vector2i, target_id: int = -1, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_next", [unit_ids, kind, target, target_id], who)
	if state == null or data == null or is_resolving:
		return {"ok": false, "reason": "not_found"}
	var ids: Array[int] = []
	var before: Dictionary = {} # id -> lo que ya tenía que hacer
	var full: bool = false
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units[id]
		if data.can_work(u.kind):
			continue
		var queue: Array[Order] = u.queue.duplicate()
		if not queue.is_empty() and queue.back().is_endless():
			queue.pop_back()
		if queue.size() >= Unit.QUEUE_MAX:
			full = true
			continue
		ids.append(id)
		before[id] = {"order": u.order, "path": u.path.duplicate(), "state": u.state, "queue": queue}
	if ids.is_empty():
		return {"ok": false, "reason": "queue_full" if full else "not_found"}
	# Se da como una orden normal y, a quien ya tenía otra, se le devuelve la suya y la nueva pasa a la cola.
	var result: Dictionary = {"ok": true, "reason": ""}
	var was_blocked: bool = is_blocking_signals()
	set_block_signals(true)
	_log_muted += 1
	match kind:
		Order.TYPE_MOVE:
			order_move(ids, target, who)
		Order.TYPE_ATTACK_MOVE:
			result = order_attack_move(ids, target, who)
		Order.TYPE_EXPLORE:
			order_explore(ids, who)
		Order.TYPE_ATTACK:
			result = order_attack(ids, target_id, who) if state.units.has(target_id) else order_attack_building(ids, target_id, who)
	_log_muted -= 1
	set_block_signals(was_blocked)
	var changed: bool = false
	for id in ids:
		var u: Unit = state.units[id]
		var had: Dictionary = before[id]
		var old: Order = had["order"]
		if u.order == old:
			continue # no puede hacer esta orden: sigue con lo suyo
		changed = true
		if old == null or not old.is_active() or old.is_endless():
			continue
		var next: Order = u.order
		u.order = old
		u.path = had["path"]
		u.state = had["state"]
		u.queue = had["queue"]
		u.queue.append(next)
	if changed:
		state_changed.emit()
	elif result["ok"]:
		result = {"ok": false, "reason": "not_found"}
	return result


## Orden de exploración automática (#187): solo para exploradores (los demás se ignoran). El destino lo
## elige el resolutor cada turno. Ignorada durante la resolución.
func order_explore(unit_ids: Array[int], who: String = "") -> bool:
	who = _who(who)
	_rec("order_explore", [unit_ids], who)
	if state == null or data == null or is_resolving:
		return false
	var ids: Array[int] = _own_units(unit_ids, who)
	var changed: bool = false
	for id in ids:
		if not state.units.has(id) or not data.can_explore(state.units[id].kind):
			continue
		var unit: Unit = state.units[id]
		var order := Order.new()
		order.type = Order.TYPE_EXPLORE
		order.target_pos = unit.pos
		unit.queue.clear()
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
		changed = true
	if changed:
		state_changed.emit()
	return changed


## Postura de las unidades militares seleccionadas (#243, parte 5): agresiva, defensiva o quieta. No es una orden:
## no cambia lo que estén haciendo; manda sobre lo que hacen cuando quedan inactivas. Devuelve si cambió alguna.
func set_stance(unit_ids: Array[int], stance: String, who: String = "") -> bool:
	who = _who(who)
	_rec("set_stance", [unit_ids, stance], who)
	if state == null or data == null or is_resolving or not Unit.STANCES.has(stance):
		return false
	var changed: bool = false
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units.get(id)
		if u == null or u.attack <= 0 or not data.is_military(u.kind) or u.stance == stance:
			continue
		u.stance = stance
		u.post = Unit.NO_POST # la defensiva toma como puesto donde esté al quedar inactiva
		changed = true
	if changed:
		state_changed.emit()
	return changed


## Tropas que se retiran solas al bajar del `pct` por ciento de su vida (0 = nunca; `Retreat`). Devuelve si cambió alguna.
func set_retreat(unit_ids: Array[int], pct: int, who: String = "") -> bool:
	who = _who(who)
	_rec("set_retreat", [unit_ids, pct], who)
	if state == null or data == null or is_resolving or (pct != 0 and not data.retreat_steps().has(pct)):
		return false
	var changed: bool = false
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units.get(id)
		if u != null and data.is_military(u.kind) and u.retreat != pct:
			u.retreat = pct
			changed = true
	if changed:
		state_changed.emit()
	return changed


## Deja quietas a propósito a las unidades sin órdenes: `Unit.GUARD` hasta que reciban otra orden o `Unit.REST` solo este
## turno. Las que ya tienen algo que hacer no cambian. No toca la postura: siguen defendiéndose. Devuelve si cambió alguna.
func set_guard(unit_ids: Array[int], mode: String, who: String = "") -> bool:
	who = _who(who)
	_rec("set_guard", [unit_ids, mode], who)
	if state == null or is_resolving or not Unit.GUARDS.has(mode):
		return false
	var changed: bool = false
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units.get(id)
		if u == null or not u.is_idle() or u.guard == mode:
			continue
		u.guard = mode
		changed = true
	if changed:
		state_changed.emit()
	return changed


## Junta tropas en un ejército (`on` 1) o las saca del suyo (0). Los aldeanos y exploradores no cuentan. Un ejército se
## selecciona entero y, al moverse, va al paso del más lento. Devuelve si cambió algo.
func set_army(unit_ids: Array[int], on: int, who: String = "") -> bool:
	who = _who(who)
	_rec("set_army", [unit_ids, on], who)
	if state == null or data == null or is_resolving:
		return false
	var troops: Array[Unit] = []
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units.get(id)
		if u != null and not u.dead and data.is_military(u.kind) and (on != 0 or u.army != 0):
			troops.append(u)
	if troops.is_empty() or (on != 0 and troops.size() < 2):
		return false
	var army: int = state.new_id() if on != 0 else 0
	var before: Dictionary = {}
	for u in troops:
		before[u.army] = true
		u.army = army
	if on != 0: # los edificios que mandaban tropas a un ejército que ahora es este siguen haciéndolo
		for u: Unit in state.units.values():
			before.erase(u.army)
		for b: Building in state.buildings.values():
			if b.owner == who and before.has(int(b.rally.get("army", 0))) and int(b.rally.get("army", 0)) != 0:
				b.rally["army"] = army
	state_changed.emit()
	return true


## Paso de `unit` al moverse con `ids`: el del más lento de los que van con ella y son de su ejército; 0 si va por libre.
func _army_pace(unit: Unit, ids: Array[int]) -> int:
	if unit.army == 0:
		return 0
	var slowest: int = unit.move_per_turn
	for id in ids:
		var other: Unit = state.units.get(id)
		if other != null and other.army == unit.army:
			slowest = mini(slowest, other.move_per_turn)
	return slowest


## Enciende (1) o apaga (0) el reparto automático de aldeanos de `who`. Al encenderlo, los que están libres se ponen a
## trabajar ya; al apagarlo, cada uno sigue con lo que hace. Devuelve los que cambian de trabajo.
func set_work_split(on: int, who: String = "") -> Array[int]:
	who = _who(who)
	_rec("set_work_split", [on], who)
	var changed: Array[int] = []
	if state == null or data == null or is_resolving or (on != 0) == state.work_split.has(who):
		return changed
	if on == 0:
		state.work_split.erase(who)
	else:
		WorkSplit.start(state, data, who)
		changed = WorkSplit.assign(state, data, who)
	state_changed.emit()
	return changed


## El jugador quiere un aldeano más (`delta` 1) o menos (-1) en `type`: si falta gente se encarga. Devuelve los que cambian.
func shift_work(type: String, delta: int, who: String = "") -> Array[int]:
	who = _who(who)
	_rec("shift_work", [type, delta], who)
	var changed: Array[int] = []
	if state == null or data == null or is_resolving:
		return changed
	changed = WorkSplit.shift(state, data, who, type, delta)
	state_changed.emit()
	return changed


## Fija de una vez cuántos aldeanos quiere `who` en cada recurso y encarga los que falten: lo mismo que pulsar − y + varias veces.
## Lo usa la IA, que juega igual en todas las máquinas: no va en el registro de órdenes de la partida en red.
func set_work_goals(goals: Dictionary, who: String = "") -> void:
	who = _who(who)
	if state == null or data == null or is_resolving:
		return
	if state.work_split.get(who, {}) != goals:
		state.work_split[who] = goals.duplicate()
		WorkSplit.assign(state, data, who)
	WorkSplit.staff(state, data, who)
	state_changed.emit()


## Pone a salvo a los aldeanos (`on` 1: van al centro urbano más cercano y se meten dentro) o los devuelve al trabajo (0: los de
## camino ya; los de dentro salen al resolver el turno). Devuelve los que cambian de orden.
func set_shelter(on: int, who: String = "") -> Array[int]:
	who = _who(who)
	_rec("set_shelter", [on], who)
	var changed: Array[int] = []
	if state == null or data == null or is_resolving or (on != 0) == state.sheltering.has(who) \
			or (on != 0 and Refuge.places(state, data, who).is_empty()):
		return changed
	if not state.work_split.has(who):
		WorkSplit.start(state, data, who)
	if on != 0:
		state.sheltering[who] = true
	else:
		state.sheltering.erase(who)
		Refuge.cancel(state, who)
	changed = WorkSplit.assign(state, data, who)
	state_changed.emit()
	return changed


## Para (1) o reanuda (0) la producción de aldeanos de `who`. Al pararla se anulan los encargados y se devuelve lo que
## costaron; al reanudarla se encargan los que falten.
func stop_villagers(on: int, who: String = "") -> void:
	who = _who(who)
	_rec("stop_villagers", [on], who)
	if state == null or data == null or is_resolving or (on != 0) == state.villagers_stopped.has(who):
		return
	if on == 0:
		state.villagers_stopped.erase(who)
	else:
		state.villagers_stopped[who] = true
	WorkSplit.staff(state, data, who)
	state_changed.emit()


## Coloca una obra de `kind` con `crew` aldeanos, que se eligen solos (`WorkSplit`). Devuelve `{ok, reason, building_id, ids}`.
func order_site(kind: String, origin: Vector2i, crew: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_site", [kind, origin, crew], who)
	var out: Dictionary = {"ok": false, "reason": "not_buildable", "building_id": -1, "ids": [] as Array[int]}
	if state == null or data == null or crew < 1:
		return out
	out["reason"] = can_place(kind, origin, who)
	if out["reason"] != "":
		return out
	var site: Building = Building.place_site(state, data, _builder_near(origin, who), kind, origin, is_resolving)
	site.crew = mini(crew, WorkSplit.max_crew(state, data, who, kind))
	if not state.work_split.has(who):
		WorkSplit.start(state, data, who)
	out["ids"] = WorkSplit.assign(state, data, who)
	out["ok"] = true
	out["building_id"] = site.id
	state_changed.emit()
	return out


## Línea de muralla con `crew` aldeanos, que se eligen solos. Lo mismo que devuelve `build_wall_line`, con sus `ids`.
func order_wall(desde: Vector2i, hasta: Vector2i, crew: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_wall", [desde, hasta, crew], who)
	var out: Dictionary = {"ok": false, "reason": "cannot_work", "building_ids": [] as Array[int], "skipped": [] as Array[Vector2i],
		"ids": [] as Array[int]}
	if state == null or data == null:
		return out
	if state.sheltering.has(who):
		out["reason"] = "sheltering"
		return out
	var ids: Array[int] = WorkSplit.pick_builders(state, who, desde, maxi(crew, 1))
	if ids.is_empty():
		return out
	out = WallBuilder.place_line(state, data, ids, desde, hasta, is_resolving)
	out["ids"] = ids
	if out["ok"]:
		state_changed.emit()
	return out


## Un aldeano más o menos en una obra propia. Devuelve los que cambian de trabajo.
func shift_crew(building_id: int, delta: int, who: String = "") -> Array[int]:
	who = _who(who)
	_rec("shift_crew", [building_id, delta], who)
	var changed: Array[int] = []
	if state == null or data == null or is_resolving or absi(delta) != 1 or not _own_building(building_id, who):
		return changed
	var site: Building = state.buildings[building_id]
	if site.complete:
		return changed
	var now: int = site.crew if site.crew >= 0 else WorkSplit.builders(state, who, building_id).size()
	site.crew = clampi(now + delta, 0, WorkSplit.max_site_crew(state, data, who, site))
	changed = WorkSplit.assign(state, data, who)
	state_changed.emit()
	return changed


## Repara unas ruinas propias (`Ruins`): paga y manda a un aldeano, como en cualquier obra (a varios si es la capital). Devuelve `{ok, reason, ids}`.
func repair_building(building_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("repair_building", [building_id], who)
	var out: Dictionary = {"ok": false, "reason": "not_found", "ids": [] as Array[int]}
	if state == null or data == null or not _own_building(building_id, who):
		return out
	var b: Building = state.buildings[building_id]
	out["reason"] = Ruins.can_repair(state, data, b, is_resolving)
	if not Ruins.repair(state, data, b, is_resolving):
		return out
	b.crew = 1
	if Capital.is_capital(state, b): # con uno solo no da tiempo: los que la acaban en la mitad del plazo
		b.crew = clampi(ceili(b.effort * 2.0 / data.capital_turns()), 1, WorkSplit.max_site_crew(state, data, who, b))
	if not state.work_split.has(who):
		WorkSplit.start(state, data, who)
	out["ids"] = WorkSplit.assign(state, data, who)
	out["ok"] = true
	state_changed.emit()
	return out


## Quita unas ruinas propias y deja libre su terreno. false si no lo son.
func clear_ruins(building_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("clear_ruins", [building_id], who)
	if state == null or data == null or not _own_building(building_id, who) \
			or not Ruins.clear(state, state.buildings[building_id], is_resolving):
		return false
	state_changed.emit()
	return true


## Elimina un edificio propio terminado (`Demolition`) y da otro trabajo a los que tenía. false si no se puede.
func demolish_building(building_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("demolish_building", [building_id], who)
	if state == null or data == null or not _own_building(building_id, who) \
			or not Demolition.demolish(state, data, state.buildings[building_id], is_resolving):
		return false
	WorkSplit.assign(state, data, who)
	state_changed.emit()
	return true


## Motivo por el que no se puede colocar una obra ahí con los aldeanos que hay ("" = se puede).
func can_place(kind: String, origin: Vector2i, who: String = "") -> String:
	who = _who(who)
	if state.sheltering.has(who):
		return "sheltering"
	var id: int = _builder_near(origin, who)
	return "cannot_work" if id < 0 else Building.can_build(state, data, id, kind, origin, is_resolving)


## Aldeano libre de obras más cercano a `cell`, o cualquiera si todos construyen (-1 = no hay).
func _builder_near(cell: Vector2i, who: String) -> int:
	var ids: Array[int] = WorkSplit.pick_builders(state, who, cell, 1)
	if not ids.is_empty():
		return ids[0]
	var busy: Array[Unit] = WorkSplit.villagers(state, who)
	return busy[0].id if not busy.is_empty() else -1


## Orden de recolectar. Conserva la carga; si es de otro tipo, el resolutor la deposita primero
## en el centro urbano. Ignorada durante la resolución o si el recurso no existe.
func order_gather(unit_ids: Array[int], resource_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_gather", [unit_ids, resource_id], who)
	if state == null or data == null or is_resolving or not state.resources.has(resource_id):
		return {"ok": false, "reason": "not_found"}
	if not _knows_resource(resource_id, who):
		return {"ok": false, "reason": "unexplored"}
	var res: ResourceNode = state.resources[resource_id]
	var ids: Array[int] = _workers(_own_units(unit_ids, who))
	if ids.is_empty():
		return {"ok": false, "reason": "cannot_work"}
	var changed: bool = false
	for id in ids:
		var unit: Unit = state.units[id]
		var order := Order.new()
		order.type = Order.TYPE_GATHER
		order.target_resource_id = res.id
		order.target_pos = res.pos
		order.resource_type = res.type
		unit.order = order
		unit.path.clear()
		var other: bool = unit.carry_amount > 0 and unit.carry_type != res.type
		unit.state = Unit.State.RETURNING if other else Unit.State.GATHERING
		changed = true
	if changed:
		state_changed.emit()
	return {"ok": true, "reason": ""}


## Orden de atacar (#220): las unidades con ataque (`attack` > 0) persiguen y golpean a la unidad enemiga
## `target_id` hasta matarla o recibir otra orden. Los que no atacan (explorador) se ignoran; si ninguno puede,
## se rechaza con motivo y el estado no cambia. Solo se puede atacar lo que se ve ahora.
func order_attack(unit_ids: Array[int], target_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_attack", [unit_ids, target_id], who)
	if state == null or data == null or is_resolving or not state.units.has(target_id):
		return {"ok": false, "reason": "not_found"}
	var target: Unit = state.units[target_id]
	if target.dead or state.allied(target.owner, who):
		return {"ok": false, "reason": "not_enemy"}
	var vision: Vision = state.vision_of(who)
	if vision != null and not vision.is_visible(target.pos):
		return {"ok": false, "reason": "unexplored"}
	var ids: Array[int] = _own_units(unit_ids, who)
	var changed: bool = false
	for id in ids:
		var unit: Unit = state.units.get(id)
		if unit == null or unit.dead or unit.attack <= 0 or state.allied(unit.owner, target.owner) \
				or not data.can_target(unit, target):
			continue
		var order := Order.new()
		order.type = Order.TYPE_ATTACK
		order.target_unit_id = target_id
		order.target_pos = target.pos
		unit.queue.clear()
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
		changed = true
	if not changed:
		return {"ok": false, "reason": "cannot_attack"}
	state_changed.emit()
	return {"ok": true, "reason": ""}


## Manda a `target_id` (unidad o edificio enemigo) los golpes de la tropa `unit_id` que no hacen falta para tumbar a la que ataca.
## Elegir a la misma que ya ataca es que le peguen todos. Lo que quede sin repartir se reparte solo.
func order_spare(unit_id: int, target_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_spare", [unit_id, target_id], who)
	if state == null or data == null or is_resolving or _own_units([unit_id] as Array[int], who).is_empty():
		return {"ok": false, "reason": "not_found"}
	var u: Unit = state.units[unit_id]
	if u.is_idle() or u.order.type != Order.TYPE_ATTACK or u.order.target_unit_id < 0 or u.order.spare.has(target_id) \
			or u.order.spare.size() >= u.men():
		return {"ok": false, "reason": "cannot_attack"}
	if state.units.has(target_id):
		var t: Unit = state.units[target_id]
		var vision: Vision = state.vision_of(who)
		if t.dead or state.allied(t.owner, who):
			return {"ok": false, "reason": "not_enemy"}
		if vision != null and not vision.is_visible(t.pos):
			return {"ok": false, "reason": "unexplored"}
		if not data.can_target(u, t):
			return {"ok": false, "reason": "cannot_attack"}
	elif state.buildings.has(target_id):
		var b: Building = state.buildings[target_id]
		if b.hp <= 0 or state.allied(b.owner, who) or b.owner == Unit.OWNER_NEUTRAL:
			return {"ok": false, "reason": "not_enemy"}
		if not _knows_building(target_id, who):
			return {"ok": false, "reason": "unexplored"}
	else:
		return {"ok": false, "reason": "not_found"}
	u.order.spare.append(target_id)
	state_changed.emit()
	return {"ok": true, "reason": ""}


## Orden de atacar un edificio enemigo (#222, parte 4): como `order_attack`, pero contra un edificio que el que
## ordena ve o recuerda (su niebla) y que no está en ruinas. Las unidades persiguen hasta una casilla adyacente.
func order_attack_building(unit_ids: Array[int], building_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_attack_building", [unit_ids, building_id], who)
	if state == null or data == null or is_resolving or not state.buildings.has(building_id):
		return {"ok": false, "reason": "not_found"}
	var target: Building = state.buildings[building_id]
	if target.hp <= 0 or state.allied(target.owner, who) or target.owner == Unit.OWNER_NEUTRAL:
		return {"ok": false, "reason": "not_enemy"}
	if not _knows_building(building_id, who):
		return {"ok": false, "reason": "unexplored"}
	var changed: bool = false
	for id in _own_units(unit_ids, who):
		var unit: Unit = state.units.get(id)
		if unit == null or unit.dead or unit.attack <= 0:
			continue
		var order := Order.new()
		order.type = Order.TYPE_ATTACK
		order.target_building_id = building_id
		order.target_pos = target.origin
		unit.queue.clear()
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
		changed = true
	if not changed:
		return {"ok": false, "reason": "cannot_attack"}
	state_changed.emit()
	return {"ok": true, "reason": ""}


## Sin niebla (vision nula) todo se conoce.
func _knows_resource(id: int, who: String) -> bool:
	var v: Vision = state.vision_of(who)
	return v == null or v.knows_resource(id)


func _knows_building(id: int, who: String) -> bool:
	var v: Vision = state.vision_of(who)
	return v == null or v.knows_building(id)


## Ids ordenados de `ids` que existen y son de `who` (una orden solo vale sobre lo propio).
func _own_units(ids: Array[int], who: String) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		if state.units.has(id) and state.units[id].owner == who and not state.units[id].dead:
			out.append(id)
	out.sort()
	return out


## ¿Es el edificio de `who`? Producir, rally, cancelar solo valen sobre lo propio.
func _own_building(building_id: int, who: String) -> bool:
	return state.buildings.has(building_id) and state.buildings[building_id].owner == who


## Ids existentes de `ids` cuya unidad puede trabajar (no exploradores), en orden.
func _workers(ids: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		if state.units.has(id) and data.can_work(state.units[id].kind):
			out.append(id)
	return out


## Comprueba si se puede encargar `unit_kind` en el edificio, sin cambiar el estado.
## Población actual y máxima: {current, max}.
func population(who: String = "") -> Dictionary:
	who = _who(who)
	if state == null or data == null:
		return {"current": 0, "max": 0}
	return {"current": Population.current(state, who), "max": Population.maximum(state, data, who)}


func can_queue(building_id: int, unit_kind: String, who: String = "") -> Dictionary:
	who = _who(who)
	if state == null or not _own_building(building_id, who):
		return {"ok": false, "reason": "not_producible"}
	var reason: String = Building.can_queue(state, data, state.buildings[building_id], unit_kind, is_resolving)
	return {"ok": reason == "", "reason": reason}


## Destino de los comerciantes del mercado `building_id`: un puesto comercial o el mercado de un aliado. false si no vale.
func set_trade_route(building_id: int, target_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("set_trade_route", [building_id, target_id], who)
	if state == null or data == null or is_resolving or not _own_building(building_id, who) \
			or not Trade.is_market(data, state.buildings[building_id]) \
			or not Trade.destinations(state, data, who).any(func(b: Building) -> bool: return b.id == target_id):
		return false
	(state.buildings[building_id] as Building).trade_route = target_id
	Trade.redirect(state, data, who)
	state_changed.emit()
	return true


## Destino propio de los comerciantes de `unit_ids`, distinto del de su mercado: una ruta o un recurso raro, donde se instalan (-1: otra vez el de su mercado). false si no vale.
func set_trader_route(unit_ids: Array[int], target_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("set_trader_route", [unit_ids, target_id], who)
	if state == null or data == null or is_resolving \
			or (target_id >= 0 and not (Trade.destinations(state, data, who) + Rares.known(state, data, who)).any(func(b: Building) -> bool: return b.id == target_id)):
		return false
	var changed: bool = false
	for id in _own_units(unit_ids, who):
		if Trade.is_trader(data, state.units[id].kind):
			state.units[id].route = maxi(target_id, -1)
			changed = true
	if changed:
		Trade.redirect(state, data, who)
		state_changed.emit()
	return changed


## Para el comercio del mercado `building_id` (`paused` = 1: sus comerciantes vuelven y esperan en él) o lo reanuda (0).
func set_trade_paused(building_id: int, paused: int, who: String = "") -> bool:
	who = _who(who)
	_rec("set_trade_paused", [building_id, paused], who)
	if state == null or data == null or is_resolving or not _own_building(building_id, who) \
			or not Trade.is_market(data, state.buildings[building_id]):
		return false
	(state.buildings[building_id] as Building).trade_paused = paused == 1
	Trade.redirect(state, data, who)
	state_changed.emit()
	return true


## Los comerciantes de `unit_ids` vuelven a su ruta. false si ninguno puede.
func order_trade(unit_ids: Array[int], who: String = "") -> bool:
	who = _who(who)
	_rec("order_trade", [unit_ids], who)
	if state == null or data == null or is_resolving:
		return false
	var changed: bool = false
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units[id]
		if not Trade.is_trader(data, u.kind):
			continue
		var home: Building = Trade.home_of(state, data, u)
		if u.cargo_to != "" or home != null:
			u.queue.clear()
			Trade.start(u, home.id if home != null else -1)
			changed = true
	if changed:
		state_changed.emit()
	return changed


## Manda recursos a un aliado desde un mercado propio: se apartan ya y los llevan los comerciantes. Devuelve el motivo si no se
## puede ("" = hecho).
func send_resources(building_id: int, ally: String, type: String, amount: int, who: String = "") -> String:
	who = _who(who)
	_rec("send_resources", [building_id, ally, type, amount], who)
	if state == null or data == null or is_resolving:
		return "resolving"
	var reason: String = Trade.can_send(state, data, who, building_id, ally, type, amount)
	if reason == "":
		Trade.send(state, building_id, ally, type, amount)
		state_changed.emit()
	return reason


## Compra con oro `lots` lotes de `type` o los vende (negativo) en su mercado. Devuelve el motivo si no se puede ("" = hecho).
func exchange(type: String, lots: int, who: String = "") -> String:
	who = _who(who)
	_rec("exchange", [type, lots], who)
	if state == null or data == null or is_resolving:
		return "resolving"
	var reason: String = Exchange.can_exchange(state, data, who, type, lots)
	if reason == "":
		Exchange.apply(state, data, who, type, lots)
		state_changed.emit()
	return reason


## Recupera lo que aún espera en el mercado de un envío.
func cancel_shipment(building_id: int, ally: String, type: String, who: String = "") -> bool:
	who = _who(who)
	_rec("cancel_shipment", [building_id, ally, type], who)
	if state == null or is_resolving or not Trade.cancel(state, who, building_id, ally, type):
		return false
	state_changed.emit()
	return true


## Encarga una unidad (paga al instante). false y sin cambios si no se puede.
func queue_unit(building_id: int, unit_kind: String, who: String = "") -> bool:
	who = _who(who)
	_rec("queue_unit", [building_id, unit_kind], who)
	if state == null or not _own_building(building_id, who):
		return false
	if not Building.queue_unit(state, data, state.buildings[building_id], unit_kind, is_resolving):
		return false
	state_changed.emit()
	return true


## Enciende o apaga la producción doble del edificio. false si su dueño no la tiene.
func toggle_double(building_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("toggle_double", [building_id], who)
	if state == null or data == null or is_resolving or not _own_building(building_id, who):
		return false
	var b: Building = state.buildings[building_id]
	if not Building.can_double(state, data, b):
		return false
	b.double = not b.double
	state_changed.emit()
	return true


## Enciende o apaga «Repetir» en el edificio: cada unidad que salga se vuelve a encargar.
func toggle_repeat(building_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("toggle_repeat", [building_id], who)
	if state == null or data == null or is_resolving or not _own_building(building_id, who):
		return false
	var b: Building = state.buildings[building_id]
	if (data.buildings[b.kind].get("produces", []) as Array).is_empty():
		return false
	b.repeat = not b.repeat
	b.waiting.clear()
	state_changed.emit()
	return true


## Elige la tropa que entrega la escuela militar. false si no la puede enseñar.
func set_school(building_id: int, kind: String, who: String = "") -> bool:
	who = _who(who)
	_rec("set_school", [building_id, kind], who)
	if state == null or data == null or is_resolving or not _own_building(building_id, who):
		return false
	var b: Building = state.buildings[building_id]
	if not MilitarySchool.kinds(state, data, b).has(kind):
		return false
	b.school_kind = kind
	state_changed.emit()
	return true


## Nombra un visir. false si no ha producido bastantes tropas o ya lo tiene.
func name_vizier(id: String, who: String = "") -> bool:
	who = _who(who)
	_rec("name_vizier", [id], who)
	if state == null or data == null or is_resolving or not MilitarySchool.name_vizier(state, data, who, id):
		return false
	state_changed.emit()
	return true


func queue_capacity(building_id: int, who: String = "") -> int:
	who = _who(who)
	if state == null or data == null or not _own_building(building_id, who):
		return 0
	var b: Building = state.buildings[building_id]
	return state.mods_of(who, data).queue_capacity(b.kind, data.queue_capacity(b.kind))


func can_relocate(building_id: int, target: Vector2i, who: String = "") -> Dictionary:
	who = _who(who)
	var result: Dictionary = {"ok": false, "reason": "not_found", "cost": {}, "turns": 0}
	if state == null or data == null or not _own_building(building_id, who):
		return result
	var b: Building = state.buildings[building_id]
	var mods: Modifiers = state.mods_of(who, data)
	var multiplier: float = mods.relocation_cost_mult(b.kind)
	if is_resolving:
		result["reason"] = "resolving"
	elif multiplier >= 1.0 or mods.relocation_turns(b.kind) <= 0:
		result["reason"] = "not_relocatable"
	elif not b.complete or b.is_ruined():
		result["reason"] = "unavailable"
	elif b.relocate_remaining > 0 or not b.queue.is_empty():
		result["reason"] = "busy"
	elif not Building.relocation_target_valid(state, data, b, target):
		result["reason"] = "blocked"
	else:
		var cost: Dictionary = _relocation_cost(b, mods)
		result["cost"] = cost
		result["turns"] = mods.relocation_turns(b.kind)
		var stocks: Dictionary = state.stocks_of(who)
		for resource in cost:
			if int(stocks.get(resource, 0)) < int(cost[resource]):
				result["reason"] = "no_resources"
				return result
		result["ok"] = true
		result["reason"] = ""
	return result


func relocate_building(building_id: int, target: Vector2i, who: String = "") -> bool:
	who = _who(who)
	_rec("relocate_building", [building_id, target], who)
	var check: Dictionary = can_relocate(building_id, target, who)
	if not bool(check["ok"]):
		return false
	var b: Building = state.buildings[building_id]
	for resource in check["cost"]:
		var stocks: Dictionary = state.stocks_of(who)
		stocks[resource] = int(stocks[resource]) - int(check["cost"][resource])
	b.relocate_paid = check["cost"].duplicate()
	b.relocate_target = target
	b.relocate_remaining = int(check["turns"])
	state_changed.emit()
	return true


func _relocation_cost(b: Building, mods: Modifiers) -> Dictionary:
	var cost: Dictionary = mods.building_cost(b.kind)
	var multiplier: float = mods.relocation_cost_mult(b.kind)
	for resource in cost:
		cost[resource] = maxi(int(round(float(cost[resource]) * multiplier)), 1)
	return cost


## Cancela el encargo `index` con reembolso íntegro.
func cancel_queued(building_id: int, index: int, who: String = "") -> bool:
	who = _who(who)
	_rec("cancel_queued", [building_id, index], who)
	if state == null or not _own_building(building_id, who):
		return false
	if not Building.cancel(state, state.buildings[building_id], index, is_resolving):
		return false
	state_changed.emit()
	return true


# --- Edades, civilizaciones y mejoras (docs/diseño/epocas.md) ---

## Edad (1-6) del jugador (`who` vacío = el de esta pantalla).
func age_of(who: String = "") -> int:
	return state.age_of(_who(who)) if state != null else 1


## Nombre de la edad `age` ("Edad de Piedra").
func age_name(age: int) -> String:
	return data.age_name(age) if data != null else ""


## Id de la civilización del jugador (`data/civilizations.json`; "" si no tiene).
func civ_of(who: String = "") -> String:
	return state.civ_of(_who(who)) if state != null else ""


## Edad que se alcanzaría con el próximo avance (0 si ya está en la última).
func next_age(who: String = "") -> int:
	if state == null or data == null:
		return 0
	return Progress.next_age(state, data, _who(who))


## ¿Puede el jugador empezar el monumento de la edad siguiente? {ok, reason, age, cost, effort}: `age` es la edad
## objetivo y `effort` los aldeano-turnos de la obra. `reason`: ver `Progress.can_advance`. El monumento se encarga con
## `order_build` y el tipo `monument:<ventaja>`.
func can_advance_age(who: String = "") -> Dictionary:
	who = _who(who)
	if state == null or data == null:
		return {"ok": false, "reason": "resolving", "age": 0, "cost": {}, "effort": 0}
	var target: int = Progress.next_age(state, data, who)
	var reason: String = "resolving" if is_resolving else Progress.can_advance(state, data, who)
	return {"ok": reason == "", "reason": reason, "age": target,
		"cost": data.age_cost(target) if target > 0 else {},
		"effort": state.mods_of(who, data).age_effort(target) if target > 0 else 0}


func choose_dynasty(choice_id: String, who: String = "") -> bool:
	who = _who(who)
	_rec("choose_dynasty", [choice_id], who)
	if state == null or data == null or is_resolving:
		return false
	if not Progress.select_dynasty(state, data, who, choice_id):
		return false
	state_changed.emit()
	return true


## Mejoras que el edificio puede investigar y el dueño aún no tiene (ids, en orden de datos).
func available_techs(building_id: int) -> Array[String]:
	if state == null or data == null or not state.buildings.has(building_id):
		return [] as Array[String]
	return Progress.available_techs(state, data, state.buildings[building_id])


## Estado de una mejora para el jugador: "researched", "researching", "locked_age", "locked_requires" o "available".
func tech_state(tech_id: String, who: String = "") -> String:
	if state == null or data == null:
		return "locked_age"
	return Progress.tech_state(state, data, _who(who), tech_id)


## ¿Puede el edificio investigar la mejora? {ok, reason, cost, turns}; `reason`: ver `Progress.can_research`.
func can_research(building_id: int, tech_id: String, who: String = "") -> Dictionary:
	who = _who(who)
	if state == null or data == null or not _own_building(building_id, who) or not data.has_tech(tech_id):
		return {"ok": false, "reason": "unknown_tech", "cost": {}, "turns": 0}
	var reason: String = Progress.can_research(state, data, state.buildings[building_id], tech_id, is_resolving)
	return {"ok": reason == "", "reason": reason, "cost": data.tech_cost(tech_id), "turns": data.tech_turns(tech_id)}


## Encarga la mejora en la cola del edificio (paga al instante). false si no se puede.
func research_tech(building_id: int, tech_id: String, who: String = "") -> bool:
	who = _who(who)
	_rec("research_tech", [building_id, tech_id], who)
	if state == null or data == null or not _own_building(building_id, who):
		return false
	if not Progress.research(state, data, state.buildings[building_id], tech_id, is_resolving):
		return false
	state_changed.emit()
	return true


## Unidades que el edificio ofrece ahora (según la edad de su dueño y sin las ya sustituidas por otra mejor).
func producible_kinds(building_id: int) -> Array[String]:
	if state == null or data == null or not state.buildings.has(building_id):
		return [] as Array[String]
	var b: Building = state.buildings[building_id]
	return data.producible_kinds(b.kind, state.age_of(b.owner), state.civ_of(b.owner), state.techs_of(b.owner))


## Edad que exige usar una unidad o un edificio (1 si no exige ninguna).
func kind_age(kind: String) -> int:
	return data.kind_age(kind) if data != null else 1


## "" si el tipo (unidad o edificio) está desbloqueado para el jugador; si no, el texto «Requiere Edad del X».
func lock_reason(kind: String, who: String = "") -> String:
	if state == null or data == null:
		return ""
	var needed: int = data.kind_age(kind)
	return data.lock_text(needed) if needed > state.age_of(_who(who)) else ""


## Coste efectivo de una unidad para el jugador (civilización, edad y mejoras aplicadas).
func unit_cost_of(kind: String, who: String = "") -> Dictionary:
	if state == null or data == null:
		return {}
	return state.mods_of(_who(who), data).unit_cost(kind)


## Coste efectivo de un edificio para el jugador.
func building_cost_of(kind: String, who: String = "") -> Dictionary:
	if state == null or data == null:
		return {}
	return state.mods_of(_who(who), data).building_cost(kind)


## Datos de la entrada `index` de la cola de un edificio: {kind: "unit"|"tech", id, remaining, total, cost}
## (`id` = tipo de unidad o id de mejora). Vacío si no existe.
func queue_entry_info(building_id: int, index: int) -> Dictionary:
	if state == null or data == null or not state.buildings.has(building_id):
		return {}
	var b: Building = state.buildings[building_id]
	if index < 0 or index >= b.queue.size():
		return {}
	var e: Dictionary = b.queue[index]
	var mods: Modifiers = state.mods_of(b.owner, data)
	var out: Dictionary = {"remaining": int(e.get("remaining", 0)), "cost": e.get("cost", {})}
	if e.has("unit_kind"):
		out["kind"] = "unit"
		out["id"] = String(e["unit_kind"])
		out["total"] = mods.train_turns(String(e["unit_kind"]))
	else:
		out["kind"] = "tech"
		out["id"] = String(e["tech"])
		out["total"] = data.tech_turns(String(e["tech"]))
	return out


## Fija el punto de reunión del edificio. Con `resource_id` existente apunta al recurso; si no,
## a una casilla (no transitable -> la libre más cercana). Falso si no es posible.
func set_rally_point(building_id: int, target: Vector2i, resource_id: int = -1, who: String = "") -> bool:
	who = _who(who)
	_rec("set_rally_point", [building_id, target, resource_id], who)
	if state == null or is_resolving or not _own_building(building_id, who) \
			or not state.map.in_bounds(target):
		return false
	var b: Building = state.buildings[building_id]
	if resource_id >= 0 and state.resources.has(resource_id) and _knows_resource(resource_id, who):
		var res: ResourceNode = state.resources[resource_id]
		b.rally = {"pos": [res.pos.x, res.pos.y], "resource_id": res.id, "resource_type": res.type}
	else:
		var cell: Vector2i = Pathfinder.nearest_free(state.map, target)
		if cell == Pathfinder.NO_CELL:
			return false
		b.rally = {"pos": [cell.x, cell.y], "resource_id": -1, "resource_type": ""}
	state_changed.emit()
	return true


## Las tropas nuevas del edificio van al ejército de la unidad `unit_id` y se unen a él. false si no es una tropa propia
## con ejército.
func set_rally_army(building_id: int, unit_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("set_rally_army", [building_id, unit_id], who)
	var u: Unit = state.units.get(unit_id) if state != null else null
	if u == null or is_resolving or not _own_building(building_id, who) or u.owner != who or u.dead or u.army == 0:
		return false
	state.buildings[building_id].rally = {"pos": [u.pos.x, u.pos.y], "resource_id": -1, "resource_type": "", "army": u.army}
	state_changed.emit()
	return true


## Elimina el punto de reunión del edificio.
func clear_rally_point(building_id: int, who: String = "") -> void:
	who = _who(who)
	_rec("clear_rally_point", [building_id], who)
	if state == null or is_resolving or not _own_building(building_id, who):
		return
	var b: Building = state.buildings[building_id]
	if b.rally.is_empty():
		return
	b.rally = {}
	state_changed.emit()


## Ruta prevista y turnos estimados, sin cambiar el estado. Solo usa lo que el jugador sabe (`_known_map`): lo que no
## ha explorado no estorba ni delata edificios, recursos o unidades ocultos. `ids`: con quién iría, para ir al paso de su
## ejército. `stops`: cuántas casillas de la ruta lleva andadas al acabar cada turno (se para junto a un soldado enemigo).
func preview_path(unit_id: int, target: Vector2i, ids: Array[int] = []) -> Dictionary:
	var stops: Array[int] = []
	var result: Dictionary = {"path": [] as Array[Vector2i], "turns": 0, "stops": stops}
	if state == null or not state.units.has(unit_id) or not state.map.in_bounds(target):
		return result
	var unit: Unit = state.units[unit_id]
	var known: GameMap = _known_map(unit.owner)
	var others: Dictionary = _visible_counts(unit.owner, [unit_id] as Array[int])
	var cell: Vector2i
	var path: Array[Vector2i]
	if unit.flying:
		cell = Flight.landing_cell(known, target, others, unit.room(data.tile_capacity()))
		path = Flight.path(known, unit.pos, cell) if cell != Pathfinder.NO_CELL else ([] as Array[Vector2i])
	else:
		cell = Pathfinder.nearest_with_room(known, target, others, unit.room(data.tile_capacity()), unit.owner)
		path = Pathfinder.find_path(known, unit.pos, cell, {}, unit.owner) \
			if cell != Pathfinder.NO_CELL else ([] as Array[Vector2i])
	if cell == Pathfinder.NO_CELL:
		return result
	result["path"] = path
	var pace: int = _army_pace(unit, ids)
	if pace == 0:
		pace = unit.move_per_turn if not ids.is_empty() or unit.order == null or unit.order.pace == 0 else mini(unit.order.pace, unit.move_per_turn)
	var foes: Array = []
	var fog: Vision = state.vision_of(unit.owner)
	for t: Unit in state.units.values():
		if not state.allied(t.owner, unit.owner) and not t.dead and t.attack > 0 and data.is_military(t.kind) \
				and (fog == null or fog.is_visible(t.pos)):
			foes.append([state.side_of(t.owner), t.pos])
	var left: int = unit.hurried(pace) # la marcha rápida solo se sabe de este turno
	for i in path.size():
		left -= 1
		if left <= 0 or i == path.size() - 1 or TurnResolver._in_zoc(foes, state.side_of(unit.owner), path[i]):
			stops.append(i + 1)
			left = pace
	result["turns"] = stops.size()
	return result


## Ruta de `ids` hasta `target`: la de la unidad que más tarda (`unit_id`), que dice cuándo están todas.
func preview_group(ids: Array[int], target: Vector2i) -> Dictionary:
	var last: int = -1
	var most: float = -1.0
	if state != null and state.map.in_bounds(target):
		for id in ids:
			var u: Unit = state.units.get(id)
			if u == null or u.dead:
				continue
			var pace: int = _army_pace(u, ids)
			var turns: float = maxf(float(TurnResolver._cheb(u.pos, target)) / float(maxi(pace if pace > 0 else u.move_per_turn, 1)) - (1.0 if u.fast else 0.0), 0.0)
			if turns > most:
				most = turns
				last = id
	var out: Dictionary = preview_path(last, target, ids)
	out["unit_id"] = last
	return out


## El mapa que conoce `who` (el real si no tiene niebla): ver `Vision.known_map`. De solo lectura.
func _known_map(who: String) -> GameMap:
	var v: Vision = state.vision_of(who)
	return state.map if v == null else v.known_map(state.map, data)


## Unidades por casilla que `who` conoce, sin las de `skip`: las suyas y las demás solo donde ve ahora.
func _visible_counts(who: String, skip: Array[int]) -> Dictionary:
	var v: Vision = state.vision_of(who)
	var counts: Dictionary = {}
	for u: Unit in state.units.values():
		if skip.has(u.id) or (v != null and u.owner != who and not v.is_visible(u.pos)):
			continue
		counts[u.pos] = int(counts.get(u.pos, 0)) + u.load()
	return counts


## Tipos construibles en orden estable (solo lectura).
func buildable_kinds() -> Array[String]:
	if data == null:
		return [] as Array[String]
	return data.buildable_kinds()


## Comprueba si el aldeano puede construir `kind` con esquina superior izquierda `origin`.
func can_build(unit_id: int, kind: String, origin: Vector2i, who: String = "") -> Dictionary:
	who = _who(who)
	if state == null or data == null or not state.units.has(unit_id) or state.units[unit_id].owner != who:
		return {"ok": false, "reason": "not_buildable"}
	var reason: String = Building.can_build(state, data, unit_id, kind, origin, is_resolving)
	return {"ok": reason == "", "reason": reason}


## Ordena construir: valida con el primer aldeano, paga, crea la obra y da orden build a todos. Un monumento se pide
## con su ventaja: `monument:<ventaja>`.
func order_build(unit_ids: Array[int], kind: String, origin: Vector2i, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_build", [unit_ids, kind, origin], who)
	if state == null or data == null:
		return {"ok": false, "reason": "not_buildable", "building_id": -1}
	var ids: Array[int] = _own_units(unit_ids, who)
	if ids.is_empty():
		return {"ok": false, "reason": "not_buildable", "building_id": -1}
	ids = _workers(ids)
	if ids.is_empty():
		return {"ok": false, "reason": "cannot_work", "building_id": -1}
	var reason: String = Building.can_build(state, data, ids[0], kind, origin, is_resolving)
	if reason != "":
		return {"ok": false, "reason": reason, "building_id": -1}
	var site: Building = Building.place_site(state, data, ids[0], kind, origin, is_resolving)
	for id in ids:
		var unit: Unit = state.units[id]
		var order := Order.new()
		order.type = Order.TYPE_BUILD
		order.target_building_id = site.id
		order.target_pos = site.origin
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
	state_changed.emit()
	return {"ok": true, "reason": "", "building_id": site.id}


## Línea de muralla con un arrastre (#227): crea una obra de `wall` en cada casilla de `WallBuilder.line(desde, hasta)`
## (paga cada tramo; salta las casillas que no se pueden levantar y se detiene si faltan recursos) y reparte a los
## aldeanos a lo largo de la línea; al acabar un tramo pasan solos al siguiente. Devuelve
## `{ok, reason, building_ids, skipped}`: `ok` si hay al menos un tramo (`reason` "" entonces); si no, el motivo de
## `can_build`, "cannot_work" o "not_buildable".
func build_wall_line(unit_ids: Array[int], desde: Vector2i, hasta: Vector2i, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("build_wall_line", [unit_ids, desde, hasta], who)
	var none: Dictionary = {"ok": false, "reason": "not_buildable", "building_ids": [] as Array[int],
		"skipped": [] as Array[Vector2i]}
	if state == null or data == null:
		return none
	var ids: Array[int] = _own_units(unit_ids, who)
	if ids.is_empty():
		return none
	ids = _workers(ids)
	if ids.is_empty():
		none["reason"] = "cannot_work"
		return none
	var result: Dictionary = WallBuilder.place_line(state, data, ids, desde, hasta, is_resolving)
	if result["ok"]:
		state_changed.emit()
	return result


## Previsión de la línea de muralla que dibujaría el arrastre (sin cambiar el estado): ver `WallBuilder.preview`.
func preview_wall_line(unit_id: int, desde: Vector2i, hasta: Vector2i) -> Dictionary:
	if state == null or data == null:
		return {"cells": WallBuilder.line(desde, hasta), "reasons": [] as Array[String], "cost": {}}
	return WallBuilder.preview(state, data, unit_id, desde, hasta)


## Ordena a los aldeanos ayudar en una obra existente. `site_full` si ya hay `max_builders`
## aldeanos con orden activa sobre ella (sin contar los que reciben ahora la orden).
func order_help_build(unit_ids: Array[int], building_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_help_build", [unit_ids, building_id], who)
	if state == null or data == null or is_resolving or not state.buildings.has(building_id):
		return {"ok": false, "reason": "not_a_site"}
	if not _knows_building(building_id, who):
		return {"ok": false, "reason": "unexplored"}
	var site: Building = state.buildings[building_id]
	if site.complete or site.owner != who:
		return {"ok": false, "reason": "not_a_site"}
	var ids: Array[int] = _own_units(unit_ids, who)
	if ids.is_empty():
		return {"ok": false, "reason": "not_a_site"}
	ids = _workers(ids)
	if ids.is_empty():
		return {"ok": false, "reason": "cannot_work"}
	var active: int = 0
	for u: Unit in state.units.values():
		var o: Order = u.order
		if o != null and o.is_active() and o.type == Order.TYPE_BUILD \
				and o.target_building_id == building_id and not ids.has(u.id):
			active += 1
	if active >= data.max_builders(site.kind):
		return {"ok": false, "reason": "site_full"}
	for id in ids:
		var unit: Unit = state.units[id]
		var order := Order.new()
		order.type = Order.TYPE_BUILD
		order.target_building_id = site.id
		order.target_pos = site.origin
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
	state_changed.emit()
	return {"ok": true, "reason": ""}


## Asigna un aldeano a una granja terminada (005). Con varios, solo el de menor id; los demás
## conservan su orden. Una granja solo admite un cultivador: farm_taken si otro ya la trabaja.
## Razones: resolving, not_a_farm, farm_taken, unreachable.
func order_farm(unit_ids: Array[int], building_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_farm", [unit_ids, building_id], who)
	if state == null or data == null or is_resolving:
		return {"ok": false, "reason": "resolving", "assigned_id": -1}
	if state.buildings.has(building_id) and not _knows_building(building_id, who):
		return {"ok": false, "reason": "unexplored", "assigned_id": -1}
	var farm: Building = state.buildings.get(building_id)
	if farm == null or farm.owner != who or not farm.complete or not data.is_farm(farm.kind):
		return {"ok": false, "reason": "not_a_farm", "assigned_id": -1}
	var ids: Array[int] = _own_units(unit_ids, who)
	if ids.is_empty():
		return {"ok": false, "reason": "not_a_farm", "assigned_id": -1}
	ids = _workers(ids)
	if ids.is_empty():
		return {"ok": false, "reason": "cannot_work", "assigned_id": -1}
	var unit: Unit = state.units[ids[0]]
	var workers: int = 0
	for other: Unit in state.units.values():
		if other.id != unit.id and other.order != null and other.order.is_active() \
				and other.order.type == Order.TYPE_FARM and other.order.target_building_id == farm.id:
			workers += 1
	if workers >= data.workers(farm.kind):
		return {"ok": false, "reason": "farm_taken", "assigned_id": -1}
	if not farm.occupies(unit.pos):
		var blocked: Dictionary = {}
		for u: Unit in state.units.values():
			if u.id != unit.id:
				blocked[u.pos] = true
		var reachable: bool = false
		for g in farm.cells():
			if not blocked.has(g) and not Pathfinder.find_path(state.map, unit.pos, g, blocked, who).is_empty():
				reachable = true
				break
		if not reachable:
			return {"ok": false, "reason": "unreachable", "assigned_id": -1}
	var order := Order.new()
	order.type = Order.TYPE_FARM
	order.target_building_id = farm.id
	order.target_pos = farm.origin
	unit.order = order
	unit.path.clear()
	unit.state = Unit.State.GATHERING
	state_changed.emit()
	return {"ok": true, "reason": "", "assigned_id": unit.id}


## Cancela una obra (reembolso íntegro solo sin progreso). false si no es una obra.
func cancel_construction(building_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("cancel_construction", [building_id], who)
	if state == null or data == null or not _own_building(building_id, who):
		return false
	if not Building.cancel_site(state, data, building_id, is_resolving):
		return false
	state_changed.emit()
	return true


## Las órdenes de cada máquina que sigue en juego.
func _play_ais() -> void:
	if not rival_ai_enabled:
		return
	for who in state.active_players():
		if state.ai.has(who):
			RivalAI.play(self, who)


## Resuelve el turno. Ignorada durante la resolución.
func end_turn() -> void:
	if state == null or is_resolving or is_over():
		return
	set_block_signals(true) # la pantalla se pone al día una vez, al resolver, no con cada orden del rival
	_play_ais()
	set_block_signals(false)
	is_resolving = true
	var events: Array[Dictionary] = TurnResolver.resolve(state, data)
	turn_resolved.emit(events)
	state_changed.emit()
	if not hold_resolution:
		finish_resolution()


## Variación neta de reservas que produciría la próxima resolución con las órdenes actuales, sin tocar la partida. Resuelve una
## copia solo con los aldeanos y edificios de `who`: ni el rival ni las tropas cambian lo que se recoge.
func forecast_stock_delta(who: String = "") -> Dictionary:
	var owner: String = _who(who)
	if state == null or data == null:
		return {}
	var preview_state: GameState = GameState.from_dict(state.to_dict(), data)
	if preview_state == null:
		push_error("No se pudo copiar el estado para estimar las reservas del próximo turno")
		return {}
	for id: int in preview_state.units.keys():
		var u: Unit = preview_state.units[id]
		if u.owner != owner or not (u.kind == "villager" or Trade.is_trader(data, u.kind)):
			preview_state.units.erase(id)
	for other in preview_state.work_split.keys():
		if other != owner:
			preview_state.work_split.erase(other)
	var before: Dictionary = preview_state.stocks_of(owner).duplicate()
	TurnResolver.resolve(preview_state, data)
	var after: Dictionary = preview_state.stocks_of(owner)
	var delta: Dictionary = {}
	for resource_type: String in GameData.RESOURCE_TYPES:
		delta[resource_type] = int(after[resource_type]) - int(before[resource_type])
	return delta


## La UI la llama al terminar las animaciones; reabre las órdenes e inicia el turno.
func finish_resolution() -> void:
	if not is_resolving:
		return
	if state.winner != "":
		game_over.emit(state.winner) # `is_resolving` se queda activo: congelada, sin más órdenes
		return
	is_resolving = false
	_begin_turn_log()
	turn_started.emit(state.turn)


## true si la partida ya tiene resultado (#223): no se aceptan más turnos.
func is_over() -> bool:
	return state != null and state.winner != ""


## El jugador se rinde (#223): el rival gana sin pasar por la resolución. Ignorado si la partida ya acabó o si se
## está resolviendo un turno.
func surrender() -> void:
	if state == null or is_resolving or is_over():
		return
	concede(me)


## `who` se rinde (#230: en red llega del servidor, también mientras se espera a los demás). Con dos gana el otro; con más,
## la partida sigue mientras quede alguna persona y más de un jugador.
func concede(who: String) -> void:
	if state == null or is_over() or not state.players.has(who):
		return
	TurnResolver.give_up(state, who)
	if state.players.size() == 1:
		state.winner = "draw" # nadie contra quien perder
	if state.winner != "":
		is_resolving = true # congelada: sin más órdenes
	state_changed.emit()
	if state.winner != "":
		game_over.emit(state.winner)
