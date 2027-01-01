class_name GameSession
extends RefCounted
## Fachada entre la UI y la simulación (contracts/game-session.md).

signal state_changed
signal turn_resolved(events: Array[Dictionary])
signal turn_started(turn: int)
## En red: le toca a un equipo con personas (`moving`), que mueven sus tropas a la vez hasta que todas terminan.
signal phase_opened
## Un equipo ha jugado sin hacer nada que enseñar. Quien dibuja llama luego a `finish_resolution`, para que la pantalla se mueva entre un
## cálculo y el siguiente; si nadie escucha, se sigue al momento.
signal phase_empty
## En red: orden que acaba de dar el jugador de esta pantalla (función de `OrderLog.FUNCS` y argumentos), para mandarla.
signal ordered(f: String, args: Array)
## Con las tropas por orden: lo que acaban de hacer las tropas a las que se ha dado una orden (`TroopTurns.act`).
signal troops_acted(events: Array[Dictionary])
## Ha cambiado lo que se puede deshacer (`undo_refusal`) sin que nadie haya andado.
signal undo_changed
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
## Lo que ya han hecho las tropas de la máquina que está jugando (`act_ai`).
var _ai_events: Array[Dictionary] = []
## >0 mientras una orden llama a otra: solo se apunta la de fuera.
var _log_muted: int = 0


## Genera mapa, centro urbano y aldeanos; turno 1. `map_type` vacío y `map_size` 0 usan los valores por defecto.
## `difficulty`: dificultad de la IA del rival ("easy", "normal", "hard", "devil"); vacío = la de `data/ai.json`.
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
	_reset_phases()
	is_resolving = false
	state_changed.emit()
	turn_started.emit(state.turn)


func _reset_phases() -> void:
	moving = []
	_phases = []
	_undo = {}
	_troop_events = []
	lost_orders = []


## Carga una partida guardada (#225): sustituye el estado y sigue desde ahí, idéntica. Con la partida ya acabada queda
## congelada. Devuelve false si faltan los datos del juego.
func load_game(loaded: GameState) -> bool:
	if loaded == null:
		return false
	if not _load_data():
		return false
	state = loaded
	data.use_options(state.options)
	data.use_map_size(state.map.width, state.players.size())
	if not state.starts.is_empty(): # un guardado antiguo se queda con las de su tamaño
		data.use_starts(state.starts.map(func(p: Vector2i) -> Array: return [p.x, p.y]), state.start_radius)
	_reset_phases()
	is_resolving = loaded.winner != ""
	_choose_viewer()
	state_changed.emit()
	turn_started.emit(state.turn)
	return true


## En red, anuncia una orden de esta pantalla para mandarla (si no se está resolviendo, que la ignora).
func _rec(f: String, args: Array, who: String) -> void:
	if net and who == me and not replaying and _log_muted == 0 and state != null and not is_resolving:
		ordered.emit(f, args)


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


## Partida que se enseña entera porque ya ha acabado.
var _revealed: GameState = null


## Visión con la que se dibuja la pantalla: la del jugador, o null (se ve todo) si solo mira o si ya se ha destapado el mapa.
func screen_vision() -> Vision:
	return null if state == null or state == _revealed else state.vision_of(me)


## Partida acabada: destapa todo el mapa en esta pantalla. El estado no cambia: la niebla de cada uno se queda como estaba.
func reveal_map() -> void:
	if not is_over() or state == _revealed:
		return
	_revealed = state
	state_changed.emit()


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
## en el destino cabe una unidad (`Squads`) y el resto del grupo va a las siguientes. Ignorada
## durante la resolución. `look`: hacia dónde miran al llegar (una de las 8 direcciones): las tropas se ponen en formación hacia ese lado (`Ranks`).
func order_move(unit_ids: Array[int], target: Vector2i, who: String = "", look: Vector2i = Vector2i.ZERO) -> void:
	who = _who(who)
	look = look.sign()
	_rec("order_move", [unit_ids, target] if look == Vector2i.ZERO else [unit_ids, target, look], who)
	if state == null or is_resolving or not state.map.in_bounds(target):
		return
	var ids: Array[int] = _own_units(unit_ids, who)
	var mark: UndoMove = _mark(ids, who)
	# El reparto de destinos solo usa lo que `who` sabe (terreno, recursos y edificios recordados y unidades que ve).
	var known: GameMap = _known_map(who)
	var taken: Dictionary = _visible_counts(who, ids)
	var changed: bool = false
	var spots: Dictionary = _places(ids, target, known, taken, look)
	for id: int in spots:
		taken[spots[id]] = int(taken.get(spots[id], 0)) + 1
	for id in ids:
		if not state.units.has(id):
			continue
		var unit: Unit = state.units[id]
		var cell: Vector2i
		if spots.has(id):
			cell = spots[id]
			taken[cell] = int(taken[cell]) - 1
		elif unit.flying:
			cell = Flight.landing_cell(known, target, taken)
		else:
			cell = Pathfinder.nearest_with_room(known, target, taken, who)
		if cell == Pathfinder.NO_CELL:
			continue
		taken[cell] = int(taken.get(cell, 0)) + 1
		var order := Order.new()
		order.type = Order.TYPE_MOVE
		order.target_pos = cell
		order.look = look
		unit.queue.clear()
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
		changed = true
	if changed:
		state_changed.emit()
		_act_now(ids, who, mark)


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


## Encola una orden: cada unidad la hará al acabar las que ya tiene (la que no tiene ninguna, ya). `kind`: `Order.TYPE_MOVE`
## (a `target`), `TYPE_ATTACK` (a la unidad o edificio `target_id`), `TYPE_HEAL` (a la unidad `target_id`), `TYPE_EXPLORE` o, para los aldeanos, `TYPE_GATHER` (recurso
## `target_id`), `TYPE_FARM` y `TYPE_BUILD` (granja y obra `target_id`). Valen las mismas comprobaciones que al darla sin encolar.
## Detrás de recoger o cultivar, que no acaban, no se encola: una obra se hace antes y luego se vuelve.
## `look`: hacia dónde miran al llegar, como en `order_move`.
func order_next(unit_ids: Array[int], kind: String, target: Vector2i, target_id: int = -1, who: String = "",
		look: Vector2i = Vector2i.ZERO) -> Dictionary:
	who = _who(who)
	look = look.sign()
	_rec("order_next", [unit_ids, kind, target, target_id] if look == Vector2i.ZERO else [unit_ids, kind, target, target_id, look], who)
	if state == null or data == null or is_resolving:
		return {"ok": false, "reason": "not_found"}
	var ids: Array[int] = []
	var before: Dictionary = {} # id -> lo que ya tenía que hacer
	var full: bool = false
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units[id]
		var queue: Array[Order] = u.queue.duplicate()
		var last: Order = null # el trabajo al que vuelve al final sigue al final
		if not queue.is_empty() and queue.back().is_endless():
			last = queue.pop_back()
			if kind != Order.TYPE_BUILD or not HandWork.WORK.has(last.type):
				last = null
		if queue.size() >= Unit.QUEUE_MAX:
			full = true
			continue
		ids.append(id)
		before[id] = {"order": u.order, "path": u.path.duplicate(), "state": u.state, "queue": queue, "last": last}
	if ids.is_empty():
		return {"ok": false, "reason": "queue_full" if full else "not_found"}
	var mark: UndoMove = _mark(ids, who)
	# Se da como una orden normal y, a quien ya tenía otra, se le devuelve la suya y la nueva pasa a la cola.
	var result: Dictionary = {"ok": true, "reason": ""}
	var was_blocked: bool = is_blocking_signals()
	set_block_signals(true)
	_log_muted += 1
	match kind:
		Order.TYPE_MOVE:
			order_move(ids, target, who, look)
		Order.TYPE_EXPLORE:
			order_explore(ids, who)
		Order.TYPE_ATTACK:
			result = order_attack(ids, target_id, who) if state.units.has(target_id) else order_attack_building(ids, target_id, who)
		Order.TYPE_HEAL:
			result = order_heal(ids, target_id, who)
		Order.TYPE_GATHER:
			result = order_gather(ids, target_id, who)
		Order.TYPE_FARM:
			result = order_farm(ids, target_id, who)
		Order.TYPE_BUILD:
			result = order_help_build(ids, target_id, who)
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
		if had["last"] != null:
			u.queue.append(had["last"])
	if changed:
		state_changed.emit()
		_act_now(ids, who, mark)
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
	var mark: UndoMove = _mark(ids, who)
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
		_act_now(ids, who, mark)
	return changed


## «Defenderse»: deja quietas a propósito a las unidades sin órdenes hasta que reciban una. Las que ya tienen algo que hacer no cambian.
## Devuelve si cambió alguna.
func defend(unit_ids: Array[int], who: String = "") -> bool:
	who = _who(who)
	_rec("defend", [unit_ids], who)
	if state == null or is_resolving:
		return false
	var changed: bool = false
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units.get(id)
		if u == null or not u.is_idle() or u.guard:
			continue
		u.guard = true
		changed = true
	if changed:
		state_changed.emit()
	return changed


## «Juntar»: las escuadras a medias de la misma tropa que están cerca pasan a ser una (`Squads.merge`). false si no hay ninguna que se pueda.
func merge_squads(unit_ids: Array[int], who: String = "") -> bool:
	who = _who(who)
	_rec("merge_squads", [unit_ids], who)
	if state == null or data == null or is_resolving:
		return false
	var men: Array[Unit] = []
	for id in _own_units(unit_ids, who):
		if state.units.has(id):
			men.append(state.units[id])
	if Squads.merge(state, data, men) == 0:
		return false
	state_changed.emit()
	return true


## Puesto de cada tropa de `ids` al mandarlas juntas a `target` mirando a `look` (`Ranks`): id -> casilla. Vacío si no se ha dicho hacia
## dónde, o si es una sola.
func _places(ids: Array[int], target: Vector2i, known: GameMap, taken: Dictionary, look: Vector2i) -> Dictionary:
	if look == Vector2i.ZERO or data == null:
		return {}
	var men: Array[Unit] = []
	for id in ids:
		var u: Unit = state.units.get(id)
		if u != null and not u.dead and not u.flying and data.is_military(u.kind):
			men.append(u)
	return Ranks.final_places(data, known, men, target, taken, look) if men.size() > 1 else {}


## Fija cuántos grupos de aldeanos quiere `who` en cada recurso (`WorkSplit`) y encarga los que falten. Solo lo usa la IA, que juega igual
## en todas las máquinas: no va en el registro de órdenes de la partida en red.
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
	if on != 0:
		state.sheltering[who] = true
	else:
		state.sheltering.erase(who)
		Refuge.cancel(state, who)
		if HandWork.by_hand(state, who):
			HandWork.resume(state, data, who)
	if not HandWork.by_hand(state, who):
		changed = WorkSplit.assign(state, data, who)
	elif on != 0:
		Refuge.assign(state, data, who, changed)
	state_changed.emit()
	return changed


## Coloca una obra de `kind` con `crew` grupos de aldeanos, que elige el reparto automático. Solo lo usa la IA; el jugador, `order_build`.
## Devuelve `{ok, reason, building_id, ids}`.
func order_site(kind: String, origin: Vector2i, crew: int, who: String = "") -> Dictionary:
	who = _who(who)
	var out: Dictionary = {"ok": false, "reason": "not_buildable", "building_id": -1, "ids": [] as Array[int]}
	if state == null or data == null or crew < 1:
		return out
	out["reason"] = can_place(kind, origin, who)
	if out["reason"] != "":
		return out
	var site: Building = Building.place_site(state, data, HandWork.nearest(state, who, origin), kind, origin, is_resolving)
	site.crew = mini(crew, WorkSplit.max_crew(state, data, who, kind))
	out["ids"] = WorkSplit.assign(state, data, who)
	out["ok"] = true
	out["building_id"] = site.id
	state_changed.emit()
	return out


## Un grupo más o menos en una obra propia de la IA. Devuelve los que cambian de trabajo.
func shift_crew(building_id: int, delta: int, who: String = "") -> Array[int]:
	who = _who(who)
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


## Repara unas ruinas propias (`Ruins`): paga y manda al grupo de aldeanos más a mano. Devuelve `{ok, reason, ids}`.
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
	if HandWork.by_hand(state, who):
		out["ids"] = _send_to_site(_crew_for([] as Array[int], b.origin, who), b)
	else:
		b.crew = 1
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


## Motivo por el que no se puede colocar una obra ahí con los aldeanos que hay ("" = se puede). `ids`: los que irían; sin ninguno, los
## más a mano (`HandWork.nearest`).
func can_place(kind: String, origin: Vector2i, who: String = "", ids: Array[int] = []) -> String:
	who = _who(who)
	if state.sheltering.has(who):
		return "sheltering"
	var crew: Array[int] = _crew_for(ids, origin, who)
	return "cannot_work" if crew.is_empty() else Building.can_build(state, data, crew[0], kind, origin, is_resolving)


## Los grupos de `ids` que pueden construir en `cell`, el más cercano primero; sin ninguno dado, el que esté más a mano.
func _crew_for(ids: Array[int], cell: Vector2i, who: String) -> Array[int]:
	var out: Array[int] = _workers(_own_units(ids, who))
	if ids.is_empty():
		var id: int = HandWork.nearest(state, who, cell)
		if id >= 0:
			out.append(id)
	out.sort_custom(func(a: int, b: int) -> bool:
		var da: int = WorkSplit._apart(state.units[a].pos, cell)
		var db: int = WorkSplit._apart(state.units[b].pos, cell)
		return da < db if da != db else a < b)
	return out


## Manda a la obra `site` a los primeros de `ids`, sin pasar de los que caben: los demás siguen con lo suyo. Devuelve los que van.
func _send_to_site(ids: Array[int], site: Building) -> Array[int]:
	var there: int = 0
	for u: Unit in state.units.values():
		var o: Order = u.order
		if o != null and o.is_active() and o.type == Order.TYPE_BUILD and o.target_building_id == site.id and not ids.has(u.id):
			there += 1
	var out: Array[int] = []
	for id in ids.slice(0, maxi(data.max_builders(site.kind) - there, 0)):
		var order := Order.new()
		order.type = Order.TYPE_BUILD
		order.target_building_id = site.id
		order.target_pos = site.origin
		HandWork.give(state.units[id], order, true)
		out.append(id)
	return out


## Los de `ids` que no caben en la obra `site` (no están en `sent`), si es de un campamento o un molino, van al recurso más cercano a ella de
## los que se dejan ahí. Quien ya recoge uno de esos al lado sigue con él, y sin ninguno cerca cada uno sigue con lo suyo. Con `later`, van
## detrás de lo que ya tengan mandado. Devuelve los que van.
func _spare_to_resource(ids: Array[int], sent: Array[int], site: Building, later: bool, who: String) -> Array[int]:
	var out: Array[int] = []
	if not HandWork.by_hand(state, who):
		return out
	var was_blocked: bool = is_blocking_signals()
	set_block_signals(true)
	_log_muted += 1
	for id in ids:
		if sent.has(id) or HandWork.works_beside(state, data, state.units[id], site):
			continue
		var res: ResourceNode = HandWork.resource_beside(state, data, state.units[id], site)
		if res == null:
			continue
		var one: Array[int] = [id]
		var done: Dictionary = order_next(one, Order.TYPE_GATHER, res.pos, res.id, who) if later else order_gather(one, res.id, who)
		if done["ok"]:
			out.append(id)
	_log_muted -= 1
	set_block_signals(was_blocked)
	return out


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
	var mark: UndoMove = _mark(ids, who)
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
		HandWork.give(unit, order)
		var other: bool = unit.carry_amount > 0 and unit.carry_type != res.type
		unit.state = Unit.State.RETURNING if other else Unit.State.GATHERING
		changed = true
	if changed:
		state_changed.emit()
		_act_now(ids, who, mark)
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
	var mark: UndoMove = _mark(ids, who)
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
	_act_now(ids, who, mark)
	return {"ok": true, "reason": ""}


## Orden de curar: los curanderos van hasta la tropa `target_id`, propia o de un aliado, y la curan hasta que está sana. Los demás se ignoran.
func order_heal(unit_ids: Array[int], target_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_heal", [unit_ids, target_id], who)
	if state == null or data == null or is_resolving or not state.units.has(target_id):
		return {"ok": false, "reason": "not_found"}
	var target: Unit = state.units[target_id]
	var reason: String = "cannot_heal"
	var ids: Array[int] = []
	var mark: UndoMove = _mark(_own_units(unit_ids, who), who)
	for id in _own_units(unit_ids, who):
		var unit: Unit = state.units.get(id)
		if unit == null or unit.dead or not Healing.is_healer(data, unit.kind):
			continue
		var why: String = Healing.refusal(state, data, unit, target)
		if why != "":
			reason = why if why != "not_found" else reason
			continue
		var order := Order.new()
		order.type = Order.TYPE_HEAL
		order.target_unit_id = target_id
		order.target_pos = target.pos
		unit.queue.clear()
		unit.order = order
		unit.path.clear()
		unit.state = Unit.State.MOVING_TO_TARGET
		ids.append(id)
	if ids.is_empty():
		return {"ok": false, "reason": reason}
	state_changed.emit()
	_act_now(ids, who, mark)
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
	var mark: UndoMove = _mark(_own_units(unit_ids, who), who)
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
	_act_now(_own_units(unit_ids, who), who, mark)
	return {"ok": true, "reason": ""}


## Sin niebla (vision nula) todo se conoce.
func _knows_resource(id: int, who: String) -> bool:
	var v: Vision = state.vision_of(who)
	return v == null or v.knows_resource(id)


func _knows_building(id: int, who: String) -> bool:
	var v: Vision = state.vision_of(who)
	return v == null or v.knows_building(id) or _own_building(id, who)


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
## Población actual y máxima: {current, max, soon}. `soon`: lo que darán las casas que se acaban al cerrar este turno.
func population(who: String = "") -> Dictionary:
	who = _who(who)
	if state == null or data == null:
		return {"current": 0, "max": 0, "soon": 0}
	var most: int = Population.maximum(state, data, who)
	return {"current": Population.current(state, who), "max": most, "soon": Population.maximum(state, data, who, true) - most}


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


## Destino propio de los comerciantes de `unit_ids`, distinto del de su mercado (-1: otra vez el de su mercado). false si no vale.
func set_trader_route(unit_ids: Array[int], target_id: int, who: String = "") -> bool:
	who = _who(who)
	_rec("set_trader_route", [unit_ids, target_id], who)
	if state == null or data == null or is_resolving \
			or (target_id >= 0 and not Trade.destinations(state, data, who).any(func(b: Building) -> bool: return b.id == target_id)):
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


## Enciende o apaga «Crear sin parar» con esa tropa: se encarga ya, si se puede, y otra vez cada vez que sale. Solo una por
## edificio: al encenderlo en otra, cambia.
func toggle_repeat(building_id: int, kind: String, who: String = "") -> bool:
	who = _who(who)
	_rec("toggle_repeat", [building_id, kind], who)
	if state == null or data == null or is_resolving or not _own_building(building_id, who):
		return false
	var b: Building = state.buildings[building_id]
	if b.repeat == kind:
		b.repeat = ""
	elif Building.can_queue(state, data, b, kind) in Building.CANNOT_REPEAT:
		return false
	else:
		b.repeat = kind
		Building.queue_repeat(state, data, b)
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
	var b: Building = state.buildings[building_id]
	var repeated: bool = b.repeat != "" and b.has_queued(b.repeat)
	if not Building.cancel(state, b, index, is_resolving):
		return false
	if repeated and not b.has_queued(b.repeat):
		b.repeat = "" # cancelar la última deja de crearla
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
## ha explorado no estorba ni delata edificios, recursos o unidades ocultos. `stops`: cuántas casillas de la ruta lleva andadas al acabar cada turno (se para junto a un soldado enemigo).
func preview_path(unit_id: int, target: Vector2i) -> Dictionary:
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
		cell = Flight.landing_cell(known, target, others)
		path = Flight.path(known, unit.pos, cell) if cell != Pathfinder.NO_CELL else ([] as Array[Vector2i])
	else:
		cell = Pathfinder.nearest_with_room(known, target, others, unit.owner)
		path = Pathfinder.find_path(known, unit.pos, cell, {}, unit.owner) \
			if cell != Pathfinder.NO_CELL else ([] as Array[Vector2i])
	if cell == Pathfinder.NO_CELL:
		return result
	result["path"] = path
	var foes: Array = []
	var fog: Vision = state.vision_of(unit.owner)
	for t: Unit in state.units.values():
		if not state.allied(t.owner, unit.owner) and not t.dead and t.attack > 0 and data.is_military(t.kind) \
				and (fog == null or fog.is_visible(t.pos)):
			foes.append([state.side_of(t.owner), t.pos])
	var left: int = unit.steps_left()
	if left <= 0 and not path.is_empty():
		stops.append(0) # con las tropas por orden: ya ha andado lo suyo este turno
		left = unit.move_per_turn
	for i in path.size():
		left -= 1
		if left <= 0 or i == path.size() - 1 or TurnResolver._in_zoc(foes, state.side_of(unit.owner), path[i]):
			stops.append(i + 1)
			left = unit.move_per_turn
	result["turns"] = stops.size()
	return result


## Ruta de `ids` hasta `target`: la de la unidad que más tarda (`unit_id`), que dice cuándo están todas. `places`: el puesto de cada una
## en la formación, id -> casilla (solo al apuntar hacia dónde miran).
func preview_group(ids: Array[int], target: Vector2i, look: Vector2i = Vector2i.ZERO) -> Dictionary:
	var last: int = -1
	var most: float = -1.0
	if state != null and state.map.in_bounds(target):
		for id in ids:
			var u: Unit = state.units.get(id)
			if u == null or u.dead:
				continue
			var turns: float = float(TurnResolver._cheb(u.pos, target)) / float(maxi(u.move_per_turn, 1))
			if turns > most:
				most = turns
				last = id
	var out: Dictionary = preview_path(last, target)
	out["unit_id"] = last
	out["places"] = {}
	if last >= 0:
		var who: String = (state.units[last] as Unit).owner
		out["places"] = _places(ids, target, _known_map(who), _visible_counts(who, ids), look)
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
		counts[u.pos] = int(counts.get(u.pos, 0)) + 1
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


## Ordena construir: paga, crea la obra y manda a los grupos de `unit_ids`, los más cercanos primero y sin pasar de los que caben; sin
## ninguno, va el que esté más a mano. Al acabar vuelven a lo suyo. Un monumento se pide con su ventaja: `monument:<ventaja>`.
## Devuelve `{ok, reason, building_id, ids}`.
func order_build(unit_ids: Array[int], kind: String, origin: Vector2i, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_build", [unit_ids, kind, origin], who)
	return _build(unit_ids, kind, origin, who, false)


## Lo mismo, pero cada uno va a la obra cuando acabe lo que ya tiene mandado: varias obras seguidas.
func build_next(unit_ids: Array[int], kind: String, origin: Vector2i, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("build_next", [unit_ids, kind, origin], who)
	return _build(unit_ids, kind, origin, who, true)


func _build(unit_ids: Array[int], kind: String, origin: Vector2i, who: String, later: bool) -> Dictionary:
	var out: Dictionary = {"ok": false, "reason": "not_buildable", "building_id": -1, "ids": [] as Array[int], "gather_ids": [] as Array[int]}
	if state == null or data == null:
		return out
	var crew: Array[int] = _crew_for(unit_ids, origin, who)
	out["reason"] = "cannot_work" if crew.is_empty() else "sheltering" if state.sheltering.has(who) \
		else Building.can_build(state, data, crew[0], kind, origin, is_resolving)
	if out["reason"] == "" and later:
		crew = crew.filter(func(id: int) -> bool: return state.units[id].queue.size() < Unit.QUEUE_MAX)
		out["reason"] = "queue_full" if crew.is_empty() else ""
	if out["reason"] != "":
		return out
	var site: Building = Building.place_site(state, data, crew[0], kind, origin, is_resolving)
	if later:
		_log_muted += 1
		out["ids"] = crew.slice(0, data.max_builders(site.kind))
		order_next(out["ids"], Order.TYPE_BUILD, origin, site.id, who)
		_log_muted -= 1
	else:
		out["ids"] = _send_to_site(crew, site)
	out["gather_ids"] = _spare_to_resource(crew, out["ids"], site, later, who)
	out["ok"] = true
	out["building_id"] = site.id
	state_changed.emit()
	_act_now(out["ids"] + out["gather_ids"], who)
	return out


## Línea de muralla con un arrastre (#227): crea una obra de `wall` en cada casilla de `WallBuilder.line(desde, hasta)`
## (paga cada tramo; salta las casillas que no se pueden levantar y se detiene si faltan recursos) y reparte a los
## aldeanos a lo largo de la línea; al acabar un tramo pasan solos al siguiente. Devuelve
## `{ok, reason, building_ids, skipped}`: `ok` si hay al menos un tramo (`reason` "" entonces); si no, el motivo de
## `can_build`, "cannot_work" o "not_buildable".
func build_wall_line(unit_ids: Array[int], desde: Vector2i, hasta: Vector2i, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("build_wall_line", [unit_ids, desde, hasta], who)
	var none: Dictionary = {"ok": false, "reason": "not_buildable", "building_ids": [] as Array[int],
		"skipped": [] as Array[Vector2i], "ids": [] as Array[int]}
	if state == null or data == null:
		return none
	var ids: Array[int] = _crew_for(unit_ids, desde, who)
	if ids.is_empty() or state.sheltering.has(who):
		none["reason"] = "cannot_work" if ids.is_empty() else "sheltering"
		return none
	var result: Dictionary = WallBuilder.place_line(state, data, ids, desde, hasta, is_resolving)
	result["ids"] = ids
	if result["ok"]:
		state_changed.emit()
		_act_now(ids, who)
	return result


## Previsión de la línea de muralla que dibujaría el arrastre (sin cambiar el estado): ver `WallBuilder.preview`.
func preview_wall_line(unit_id: int, desde: Vector2i, hasta: Vector2i) -> Dictionary:
	if state == null or data == null:
		return {"cells": WallBuilder.line(desde, hasta), "reasons": [] as Array[String], "cost": {}}
	return WallBuilder.preview(state, data, unit_id, desde, hasta)


## Ordena a los aldeanos ayudar en una obra existente. `site_full` si ya hay `max_builders`
## aldeanos con orden activa sobre ella (sin contar los que reciben ahora la orden) y los que sobran no tienen un recurso al lado al que ir.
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
	var crew: Array[int] = _crew_for(ids, site.origin, who)
	var mark: UndoMove = _mark(crew, who)
	var sent: Array[int] = _send_to_site(crew, site)
	sent.append_array(_spare_to_resource(crew, sent, site, false, who))
	if sent.is_empty():
		return {"ok": false, "reason": "site_full"}
	state_changed.emit()
	_act_now(sent, who, mark)
	return {"ok": true, "reason": ""}


## Manda cultivar una granja terminada, en la que cabe un grupo: va el más cercano y los demás de `unit_ids`, a otras granjas propias
## sin nadie, las más cercanas a esa. A quien no le toque ninguna sigue con lo suyo.
## Razones: resolving, not_a_farm, farm_taken, unreachable. `assigned_id`: el que va a la granja pedida.
func order_farm(unit_ids: Array[int], building_id: int, who: String = "") -> Dictionary:
	who = _who(who)
	_rec("order_farm", [unit_ids, building_id], who)
	var out: Dictionary = {"ok": false, "reason": "resolving", "assigned_id": -1}
	if state == null or data == null or is_resolving:
		return out
	var farm: Building = state.buildings.get(building_id)
	if farm != null and not _knows_building(building_id, who):
		out["reason"] = "unexplored"
	elif farm == null or farm.owner != who or not farm.complete or farm.is_ruined() or not data.is_farm(farm.kind) or _own_units(unit_ids, who).is_empty():
		out["reason"] = "not_a_farm"
	elif _workers(_own_units(unit_ids, who)).is_empty():
		out["reason"] = "cannot_work"
	else:
		var ids: Array[int] = _crew_for(unit_ids, farm.origin, who)
		var mark: UndoMove = _mark(ids, who)
		var there: Unit = _farmer_of(farm)
		if there != null and ids.has(there.id): # ya la cultiva uno de los elegidos: los demás, a las otras
			ids.erase(there.id)
			ids.push_front(there.id)
		out["reason"] = _farm_with(state.units[ids[0]], farm, who)
		if out["reason"] == "":
			out["ok"] = true
			out["assigned_id"] = ids.pop_front()
			for other in _free_farms(farm, who):
				for id in ids:
					if _farm_with(state.units[id], other, who) == "":
						ids.erase(id)
						break
			state_changed.emit()
			_act_now(_own_units(unit_ids, who), who, mark)
	return out


## Quien cultiva `farm` o va hacia ella (null = nadie).
func _farmer_of(farm: Building) -> Unit:
	for u: Unit in state.units.values():
		if not u.dead and u.order != null and u.order.is_active() and u.order.type == Order.TYPE_FARM and u.order.target_building_id == farm.id:
			return u
	return null


## Las demás granjas de `who` sin nadie, las más cercanas a `farm` primero.
func _free_farms(farm: Building, who: String) -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in state.buildings.values():
		if b != farm and b.owner == who and b.complete and not b.is_ruined() and data.is_farm(b.kind) and _farmer_of(b) == null:
			out.append(b)
	out.sort_custom(func(a: Building, b: Building) -> bool:
		var da: int = WorkSplit._apart(a.origin, farm.origin)
		var db: int = WorkSplit._apart(b.origin, farm.origin)
		return da < db if da != db else a.id < b.id)
	return out


## Pone a `unit` a cultivar `farm`. Devuelve por qué no puede, o "".
func _farm_with(unit: Unit, farm: Building, who: String) -> String:
	var there: Unit = _farmer_of(farm)
	if there != null and there != unit:
		return "farm_taken"
	if not farm.occupies(unit.pos):
		var blocked: Dictionary = {}
		for u: Unit in state.units.values():
			if u.id != unit.id and farm.occupies(u.pos) and u.is_idle():
				blocked[u.pos] = true
		if not farm.cells().any(func(g: Vector2i) -> bool:
				return not blocked.has(g) and not Pathfinder.find_path(state.map, unit.pos, g, {}, who).is_empty()):
			return "unreachable"
	var order := Order.new()
	order.type = Order.TYPE_FARM
	order.target_building_id = farm.id
	order.target_pos = farm.origin
	HandWork.give(unit, order)
	unit.state = Unit.State.GATHERING
	return ""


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


## Con las tropas por orden, al acabar la ronda: los bandos cuyas tropas se están moviendo; vacío mientras se cierra la base de todos.
var moving: Array = []
## Lo que falta para acabar la ronda: equipos (listas de bandos) y, al final, la base de todos (lista vacía).
var _phases: Array[Array] = []
## Lo que han hecho las tropas en la ronda.
var _troop_events: Array[Dictionary] = []
var _ai_playing: bool = false
## Órdenes de turnos anteriores que ya no se podían hacer y se han quitado al empezar este (`StaleOrders.review`).
var lost_orders: Array[Dictionary] = []


## Al empezar a mover `team`: quita las órdenes que ya no se pueden hacer.
func _review_orders(team: Array) -> void:
	lost_orders = []
	for who: String in team:
		if not state.eliminated.has(who) and not state.ai.has(who):
			lost_orders.append_array(StaleOrders.review(state, data, who))


## Partida en red (`JuegoRed`): los equipos van siempre en el mismo orden, sea quien sea `me`, y la ronda se para en cada equipo con
## personas (`phase_opened`) hasta que `close_phase` dice que han terminado. Cada orden, propia o ajena, se hace al llegar.
var net: bool = false
## Se están aplicando órdenes que ya están mandadas: no se anuncian (`ordered`).
var replaying: bool = false
var _point: Dictionary = {}
var _point_events: int = 0


## ¿Puede mover ahora sus tropas el jugador de esta pantalla?
func my_turn() -> bool:
	return not is_resolving and (not net or moving.has(me))


## En red: empieza la ronda por el primer equipo.
func open_round() -> void:
	_start_history()
	_phases = _team_order()
	_phases.append([])
	_troop_events = []
	_open_phase()


func _open_phase() -> void:
	var team: Array = _phases[0]
	if team.any(func(who: String) -> bool: return not state.ai.has(who) and not state.eliminated.has(who)):
		moving = team
		is_resolving = false
		_review_orders(team)
		_point = state.to_dict()
		_point_events = _troop_events.size()
		rewind() # todos los navegadores siguen desde el mismo estado releído, tengan que volver a él o no
		phase_opened.emit()
	else:
		is_resolving = true
		_next_phase()


## En red: las personas del equipo que mueve han terminado.
func close_phase() -> void:
	is_resolving = true
	_next_phase()


## Estado al empezar a mover el equipo de ahora, como `GameState.to_dict`.
func phase_start() -> Dictionary:
	return _point


## Vuelve al momento en que empezó a mover el equipo de ahora.
func rewind() -> void:
	_undo = {}
	state = GameState.from_dict(_point.duplicate(true), data)
	_troop_events.resize(_point_events)


## Hace ya las órdenes que se acaban de dar a `ids`. La IA da todas las suyas y se hacen después.
## `mark`: lo apuntado antes de darlas, si son de las que se pueden deshacer.
func _act_now(ids: Array[int], who: String, mark: UndoMove = null) -> void:
	var events: Array[Dictionary] = []
	if _acts_now(who):
		events = TroopTurns.act(state, data, ids)
	if mark != null:
		mark.close(state, data, events)
		_undo[who] = mark
	_show_acts(events)
	if mark != null and who == me:
		undo_changed.emit()


## El último movimiento de cada persona en este turno: bando -> `UndoMove`.
var _undo: Dictionary = {}


## Apunta cómo están `ids` antes de una orden que solo los hace andar. null si no toca: la máquina no deshace, en tiempo real no hay
## marcha atrás y de una orden que llama a otra solo cuenta la de fuera.
func _mark(ids: Array[int], who: String) -> UndoMove:
	if _log_muted > 0 or _ai_playing or state.rts != null or state.ai.has(who) or who != me and not net:
		return null
	return UndoMove.take(state, who, ids)


## Por qué no se puede deshacer el último movimiento (clave de `UndoMove.REASONS`), o "" si se puede.
func undo_refusal(who: String = "") -> String:
	who = _who(who)
	return "nothing" if state == null or is_resolving or not _undo.has(who) else (_undo[who] as UndoMove).refusal(state)


## Deshace el último movimiento de la pantalla. Devuelve las unidades que han vuelto; vacío si no se puede.
func undo_last() -> Array[int]:
	if undo_refusal() != "":
		return []
	var last: UndoMove = _undo[me]
	return last.ids.duplicate() if undo_move(last.ids, last.from) else [] as Array[int]


## Deshace el último movimiento de `who`, si es el de `unit_ids` desde `from`.
func undo_move(unit_ids: Array[int], from: Vector2i, who: String = "") -> bool:
	who = _who(who)
	_rec("undo_move", [unit_ids, from], who)
	if undo_refusal(who) != "":
		return false
	var last: UndoMove = _undo[who]
	if last.ids != unit_ids or last.from != from:
		return false
	_undo.erase(who)
	for ev in last.events:
		for i in range(_troop_events.size() - 1, -1, -1):
			if is_same(_troop_events[i], ev):
				_troop_events.remove_at(i)
				break
	last.apply(state, data)
	state_changed.emit()
	return true


## Hace ya las órdenes de `ids`, que lleva la máquina a la que le toca jugar: así elige cada golpe viendo cómo ha salido el anterior
## (`RivalAITactica`), igual que una persona.
func act_ai(ids: Array[int], who: String) -> void:
	_add_events(_ai_events, TroopTurns.act(state, data, ids, who))


## Añade `more` detrás de `events`, con los golpes numerados a continuación.
static func _add_events(events: Array[Dictionary], more: Array[Dictionary]) -> void:
	var base: int = events.size()
	for ev in more:
		if ev.has("order"):
			ev["order"] = int(ev["order"]) + base
		events.append(ev)


## ¿Se hacen al momento las órdenes que da ahora `who`?
func _acts_now(who: String) -> bool:
	return _log_muted == 0 and not _ai_playing and (moving.has(who) if net else who == me)


func _show_acts(events: Array[Dictionary]) -> void:
	if events.is_empty():
		return
	_troop_events.append_array(events)
	troops_acted.emit(events)
	state_changed.emit()


## ¿Queda algún equipo, o la base de todos, por jugar en la ronda que se está resolviendo?
func mid_round() -> bool:
	return is_resolving and not net and not _phases.is_empty()


## Los equipos en el orden en que juegan: primero el del jugador, y dentro de él, él antes que sus aliados. En red, por orden de bando.
func _team_order() -> Array[Array]:
	var out: Array[Array] = []
	var at: Dictionary = {} # equipo -> puesto
	var players: Array = state.active_players().duplicate()
	if players.has(me) and not net:
		players.erase(me)
		players.push_front(me)
	for who: String in players:
		var side: String = state.side_of(who)
		if not at.has(side):
			at[side] = out.size()
			out.append([])
		out[at[side]].append(who)
	return out


## Apunta de dónde parte cada jugador, antes del primer turno (o del primero tras cargar un guardado sin historial).
func _start_history() -> void:
	if state.history.is_empty():
		MatchHistory.record(state, data)


## Juega el siguiente equipo o, si ya han jugado todos, cierra la ronda.
func _next_phase() -> void:
	_undo = {}
	var team: Array = _phases.pop_front()
	moving = team
	var events: Array[Dictionary] = []
	for who: String in team:
		if state.ai.has(who) and rival_ai_enabled:
			var blocked: bool = is_blocking_signals()
			set_block_signals(true)
			is_resolving = false
			_ai_playing = true
			_ai_events = []
			RivalAI.play(self, who)
			_ai_playing = false
			is_resolving = true
			set_block_signals(blocked)
		if not _ai_events.is_empty():
			_add_events(events, _ai_events)
			_ai_events = []
			state.update_visions(data)
		if not state.eliminated.has(who):
			_add_events(events, TroopTurns.finish(state, data, who))
	if team.is_empty():
		events = TurnResolver.resolve(state, data, _troop_events)
		MatchHistory.record(state, data)
		_troop_events = []
		if not net and not is_over():
			_review_orders([me])
	else:
		_troop_events.append_array(events)
		if events.is_empty():
			if hold_resolution and not net and phase_empty.has_connections():
				phase_empty.emit()
			else:
				_continue()
			return
	turn_resolved.emit(events)
	state_changed.emit()
	if not hold_resolution:
		finish_resolution()


## Acaba el turno: juegan los demás equipos y se cierra la ronda. Ignorada durante la resolución.
func end_turn() -> void:
	if state == null or is_resolving or is_over():
		return
	is_resolving = true
	_start_history()
	_phases = _team_order()
	_phases.append([])
	_next_phase()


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
		if u.owner != owner or not (data.can_work(u.kind) or Trade.is_trader(data, u.kind)):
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
	if not _phases.is_empty() and state.winner == "":
		_continue()
		return
	if state.winner != "":
		game_over.emit(state.winner) # `is_resolving` se queda activo: congelada, sin más órdenes
		return
	is_resolving = false
	turn_started.emit(state.turn)
	if net and not is_over():
		open_round()


func _continue() -> void:
	if net:
		_open_phase()
	else:
		_next_phase()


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
