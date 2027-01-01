class_name RtsSession
extends GameSession
## Partida en tiempo real (`docs/diseño/tiempo_real.md`): las mismas órdenes que `GameSession`, pero el tiempo corre solo (`advance`) y nadie
## espera a nadie. Las órdenes se empiezan a hacer en el pulso siguiente. En red (`net`), las del jugador no se aplican aquí: se mandan
## (`ordered`) y vuelven a todos numeradas (`JuegoRts`), así que cada una se hace en el mismo pulso en todos los navegadores.

## Ha pasado un pulso, con lo que ha ocurrido en él.
signal ticked(events: Array[Dictionary])

## El tiempo está parado.
var paused: bool = false
## Fracción (0 a 1) del pulso siguiente que ya ha pasado: para dibujar entre pulso y pulso.
var part: float = 0.0
## Se está haciendo una orden que ha llegado por la red.
var applying: bool = false
var _brains: Dictionary = {}
## Cada cuántos segundos se avisa a la pantalla de que hay algo nuevo (`state_changed`): repintarla en cada pulso no hace falta.
const REFRESH := 0.25
var _since: float = 0.0
## Lo que ha entrado de cada recurso en cada uno de los últimos turnos de los datos: [{tipo: cuánto}], el de ahora el último.
var _income: Array[Dictionary] = [{}]
const INCOME_TURNS := 5


func _begin() -> void:
	state.rts = Rts.start(data)
	state.update_visions(data)
	_ready_to_run()
	super._begin()


func load_game(loaded: GameState) -> bool:
	if loaded == null or not _load_data():
		return false
	if loaded.rts == null:
		loaded.rts = Rts.start(data)
	_ready_to_run()
	return super.load_game(loaded)


func _ready_to_run() -> void:
	_brains = {}
	part = 0.0


## Al dejar la partida: suelta lo que se apunta entre sí, que si no se queda en memoria.
func close() -> void:
	_brains = {}
	if state != null and state.rts != null:
		state.rts.combat = null
		state.rts.state = null


## Deja pasar `delta` segundos reales: los pulsos que toquen, con un máximo por si el equipo no da abasto.
func advance(delta: float, most: int = 6) -> void:
	if state == null or net or paused or is_over():
		return
	part += delta * float(data.rts["ticks_per_second"])
	var n: int = mini(int(part), most)
	part -= int(part)
	for i in n:
		step()
		if is_over():
			return
	refresh(delta)


## Avisa a la pantalla de vez en cuando.
func refresh(delta: float) -> void:
	_since += delta
	if _since >= REFRESH:
		_since = 0.0
		state_changed.emit()


## Un pulso: piensan las máquinas y pasa el tiempo.
func step() -> void:
	if state == null or is_over():
		return
	var rts: Rts = state.rts
	if state.history.is_empty():
		_start_history()
	if rival_ai_enabled and not state.ai.is_empty():
		_think(rts)
	var turn: int = state.turn
	var events: Array[Dictionary] = rts.step(state, data)
	if state.turn != turn:
		_income.append({})
		if _income.size() > INCOME_TURNS + 1:
			_income.pop_front()
		_brains = {} # empieza de cero en cada turno: quien carga la partida aquí juega igual que quien ya estaba
		MatchHistory.record(state, data)
	if state.winner != "":
		is_resolving = true
	_count_income(events)
	ticked.emit(events)
	if state.turn != turn:
		turn_started.emit(state.turn)
	if state.winner != "":
		state_changed.emit()
		game_over.emit(state.winner)


func _count_income(events: Array[Dictionary]) -> void:
	for ev in events:
		var type: String = ev["type"]
		var got: bool = type == "deposited" or (type == "gathered" and int(ev["resource_id"]) < 0)
		if got:
			var u: Unit = state.units.get(int(ev["unit_id"]))
			got = u != null and u.owner == me
		elif type == "hunt_bounty":
			got = ev["owner"] == me
		if got:
			var now: Dictionary = _income[-1]
			now[ev["resource_type"]] = int(now.get(ev["resource_type"], 0)) + int(ev["amount"])


func _think(rts: Rts) -> void:
	var blocked: bool = is_blocking_signals()
	set_block_signals(true)
	_ai_playing = true
	var phase: int = rts.tick % rts.turn_ticks()
	for seat in state.players.size():
		var who: String = state.players[seat]
		if not state.ai.has(who) or state.eliminated.has(who):
			continue
		if not _brains.has(who):
			_brains[who] = RtsAI.create(self, who)
		(_brains[who] as RtsAI).tick(rts.tick, phase, seat)
	_ai_playing = false
	set_block_signals(blocked)


## Un «turno» entero de los datos (`turn_ticks` pulsos).
func end_turn() -> void:
	if state == null or is_over():
		return
	for i in state.rts.turn_ticks() - state.rts.tick % state.rts.turn_ticks():
		step()
		if is_over():
			return


## Avanzar peleando: como `order_move`, pero las tropas atacan a quien se cruza y, al llegar, a los edificios que haya. Los curanderos van
## curando a los heridos que se encuentran.
func order_advance(unit_ids: Array[int], target: Vector2i, who: String = "") -> void:
	who = _who(who)
	if _send("order_advance", [unit_ids, target], who):
		return
	if state == null or is_resolving or not state.map.in_bounds(target):
		return
	_log_muted += 1
	super.order_move(unit_ids, target, who)
	_log_muted -= 1
	for id in _own_units(unit_ids, who):
		var u: Unit = state.units[id]
		if not u.is_idle() and u.order.type == Order.TYPE_MOVE \
				and ((u.attack > 0 and data.is_military(u.kind)) or Healing.is_healer(data, u.kind)):
			u.order.auto = true


## «Defenderse» para a la tropa donde esté.
func defend(unit_ids: Array[int], who: String = "") -> bool:
	who = _who(who)
	if _send("defend", [unit_ids], who):
		return true
	_log_muted += 1
	super.cancel_orders(unit_ids, who)
	var ok: bool = super.defend(unit_ids, who)
	_log_muted -= 1
	return ok


# Las órdenes se hacen en el pulso siguiente, no al darlas.
func _act_now(_ids: Array[int], _who_acts: String, _mark_before: UndoMove = null) -> void:
	pass


func act_ai(_ids: Array[int], _who_acts: String) -> void:
	pass


func _rec(_f: String, _args: Array, _who_orders: String) -> void:
	pass


## En red, manda la orden del jugador de esta pantalla en vez de hacerla. true si ya está mandada.
func _send(f: String, args: Array, who: String) -> bool:
	if not _remote(who) or state == null or is_resolving:
		return false
	ordered.emit(f, args)
	return true


func _remote(who: String) -> bool:
	return net and not applying and _who(who) == me and _log_muted == 0


## Respuesta de una orden mandada: se da por buena, y si al llegar ya no vale, no se hace.
func _sent(ids: Array[int]) -> Dictionary:
	return {"ok": true, "reason": "", "ids": ids, "gather_ids": [] as Array[int], "building_ids": [] as Array[int], "skipped": []}


## Hace en este pulso una orden que ha llegado por la red.
func apply_order(entry: Dictionary, who: String) -> void:
	applying = true
	var log: OrderLog = OrderLog.from_variant([entry])
	log.apply(self, who)
	applying = false


## La IA dice cuántos aldeanos quiere en cada cosa; repartirlos va en otro paso (`RtsAI`), para no hacerlo dos veces por turno.
func set_work_goals(goals: Dictionary, who: String = "") -> void:
	who = _who(who)
	if state != null and not is_resolving:
		state.work_split[who] = goals.duplicate()


func my_turn() -> bool:
	return not is_resolving


func mid_round() -> bool:
	return false


func open_round() -> void:
	pass


## Lo que ha entrado de cada recurso en los últimos segundos, por minuto.
func forecast_stock_delta(_who_asks: String = "") -> Dictionary:
	var out: Dictionary = {}
	var spent: float = 1.0 / 60.0
	if state != null and state.rts != null:
		var rts: Rts = state.rts
		spent = rts.seconds((_income.size() - 1) * rts.turn_ticks() + rts.tick % rts.turn_ticks()) / 60.0
	for type: String in GameData.RESOURCE_TYPES:
		var sum: int = 0
		for one in _income:
			sum += int(one.get(type, 0))
		out[type] = roundi(sum / maxf(spent, 0.1))
	return out


# --- Las órdenes del jugador en red ---
# Se mandan en vez de hacerse; quien no juega en red pasa de largo.

func order_move(unit_ids: Array[int], target: Vector2i, who: String = "", look: Vector2i = Vector2i.ZERO) -> void:
	if _send("order_move", [unit_ids, target, look], _who(who)):
		return
	super.order_move(unit_ids, target, who, look)


func cancel_orders(unit_ids: Array[int], who: String = "") -> bool:
	if _send("cancel_orders", [unit_ids], _who(who)):
		return true
	return super.cancel_orders(unit_ids, who)


func order_next(unit_ids: Array[int], kind: String, target: Vector2i, target_id: int = -1, who: String = "", look: Vector2i = Vector2i.ZERO) -> Dictionary:
	if _send("order_next", [unit_ids, kind, target, target_id, look], _who(who)):
		return _sent(unit_ids)
	return super.order_next(unit_ids, kind, target, target_id, who, look)


func order_explore(unit_ids: Array[int], who: String = "") -> bool:
	if _send("order_explore", [unit_ids], _who(who)):
		return true
	return super.order_explore(unit_ids, who)


func merge_squads(unit_ids: Array[int], who: String = "") -> bool:
	if _send("merge_squads", [unit_ids], _who(who)):
		return true
	return super.merge_squads(unit_ids, who)


func order_gather(unit_ids: Array[int], resource_id: int, who: String = "") -> Dictionary:
	if _send("order_gather", [unit_ids, resource_id], _who(who)):
		return _sent(unit_ids)
	return super.order_gather(unit_ids, resource_id, who)


func order_attack(unit_ids: Array[int], target_id: int, who: String = "") -> Dictionary:
	if _send("order_attack", [unit_ids, target_id], _who(who)):
		return _sent(unit_ids)
	return super.order_attack(unit_ids, target_id, who)


func order_heal(unit_ids: Array[int], target_id: int, who: String = "") -> Dictionary:
	if _send("order_heal", [unit_ids, target_id], _who(who)):
		return _sent(unit_ids)
	return super.order_heal(unit_ids, target_id, who)


func order_spare(unit_id: int, target_id: int, who: String = "") -> Dictionary:
	if _send("order_spare", [unit_id, target_id], _who(who)):
		return _sent([])
	return super.order_spare(unit_id, target_id, who)


func order_attack_building(unit_ids: Array[int], building_id: int, who: String = "") -> Dictionary:
	if _send("order_attack_building", [unit_ids, building_id], _who(who)):
		return _sent(unit_ids)
	return super.order_attack_building(unit_ids, building_id, who)


func queue_unit(building_id: int, unit_kind: String, who: String = "") -> bool:
	if _send("queue_unit", [building_id, unit_kind], _who(who)):
		return true
	return super.queue_unit(building_id, unit_kind, who)


func cancel_queued(building_id: int, index: int, who: String = "") -> bool:
	if _send("cancel_queued", [building_id, index], _who(who)):
		return true
	return super.cancel_queued(building_id, index, who)


func research_tech(building_id: int, tech_id: String, who: String = "") -> bool:
	if _send("research_tech", [building_id, tech_id], _who(who)):
		return true
	return super.research_tech(building_id, tech_id, who)


func set_rally_point(building_id: int, target: Vector2i, resource_id: int = -1, who: String = "") -> bool:
	if _send("set_rally_point", [building_id, target, resource_id], _who(who)):
		return true
	return super.set_rally_point(building_id, target, resource_id, who)


func clear_rally_point(building_id: int, who: String = "") -> void:
	if _send("clear_rally_point", [building_id], _who(who)):
		return
	super.clear_rally_point(building_id, who)


func toggle_repeat(building_id: int, kind: String, who: String = "") -> bool:
	if _send("toggle_repeat", [building_id, kind], _who(who)):
		return true
	return super.toggle_repeat(building_id, kind, who)


func set_shelter(on: int, who: String = "") -> Array[int]:
	if _send("set_shelter", [on], _who(who)):
		return [] as Array[int]
	return super.set_shelter(on, who)


func order_build(unit_ids: Array[int], kind: String, origin: Vector2i, who: String = "") -> Dictionary:
	if _remote(who) and can_place(kind, origin, "", unit_ids) != "":
		return {"ok": false, "reason": can_place(kind, origin, "", unit_ids)}
	if _send("order_build", [unit_ids, kind, origin], _who(who)):
		return _sent(unit_ids)
	return super.order_build(unit_ids, kind, origin, who)


func build_next(unit_ids: Array[int], kind: String, origin: Vector2i, who: String = "") -> Dictionary:
	if _remote(who) and can_place(kind, origin, "", unit_ids) != "":
		return {"ok": false, "reason": can_place(kind, origin, "", unit_ids)}
	if _send("build_next", [unit_ids, kind, origin], _who(who)):
		return _sent(unit_ids)
	return super.build_next(unit_ids, kind, origin, who)


func build_wall_line(unit_ids: Array[int], desde: Vector2i, hasta: Vector2i, who: String = "") -> Dictionary:
	if _send("build_wall_line", [unit_ids, desde, hasta], _who(who)):
		return _sent(unit_ids)
	return super.build_wall_line(unit_ids, desde, hasta, who)


func order_help_build(unit_ids: Array[int], building_id: int, who: String = "") -> Dictionary:
	if _send("order_help_build", [unit_ids, building_id], _who(who)):
		return _sent(unit_ids)
	return super.order_help_build(unit_ids, building_id, who)


func order_farm(unit_ids: Array[int], building_id: int, who: String = "") -> Dictionary:
	if _send("order_farm", [unit_ids, building_id], _who(who)):
		return _sent(unit_ids)
	return super.order_farm(unit_ids, building_id, who)


func cancel_construction(building_id: int, who: String = "") -> bool:
	if _send("cancel_construction", [building_id], _who(who)):
		return true
	return super.cancel_construction(building_id, who)


func repair_building(building_id: int, who: String = "") -> Dictionary:
	if _send("repair_building", [building_id], _who(who)):
		return _sent([])
	return super.repair_building(building_id, who)


func clear_ruins(building_id: int, who: String = "") -> bool:
	if _send("clear_ruins", [building_id], _who(who)):
		return true
	return super.clear_ruins(building_id, who)


func demolish_building(building_id: int, who: String = "") -> bool:
	if _send("demolish_building", [building_id], _who(who)):
		return true
	return super.demolish_building(building_id, who)


func relocate_building(building_id: int, target: Vector2i, who: String = "") -> bool:
	if _send("relocate_building", [building_id, target], _who(who)):
		return true
	return super.relocate_building(building_id, target, who)


func toggle_double(building_id: int, who: String = "") -> bool:
	if _send("toggle_double", [building_id], _who(who)):
		return true
	return super.toggle_double(building_id, who)


func set_school(building_id: int, kind: String, who: String = "") -> bool:
	if _send("set_school", [building_id, kind], _who(who)):
		return true
	return super.set_school(building_id, kind, who)


func name_vizier(id: String, who: String = "") -> bool:
	if _send("name_vizier", [id], _who(who)):
		return true
	return super.name_vizier(id, who)


func choose_dynasty(choice_id: String, who: String = "") -> bool:
	if _send("choose_dynasty", [choice_id], _who(who)):
		return true
	return super.choose_dynasty(choice_id, who)


func set_trade_route(building_id: int, target_id: int, who: String = "") -> bool:
	if _send("set_trade_route", [building_id, target_id], _who(who)):
		return true
	return super.set_trade_route(building_id, target_id, who)


func set_trader_route(unit_ids: Array[int], target_id: int, who: String = "") -> bool:
	if _send("set_trader_route", [unit_ids, target_id], _who(who)):
		return true
	return super.set_trader_route(unit_ids, target_id, who)


func set_trade_paused(building_id: int, paused: int, who: String = "") -> bool:
	if _send("set_trade_paused", [building_id, paused], _who(who)):
		return true
	return super.set_trade_paused(building_id, paused, who)


func exchange(type: String, lots: int, who: String = "") -> String:
	if _send("exchange", [type, lots], _who(who)):
		return ""
	return super.exchange(type, lots, who)


func order_trade(unit_ids: Array[int], who: String = "") -> bool:
	if _send("order_trade", [unit_ids], _who(who)):
		return true
	return super.order_trade(unit_ids, who)


func send_resources(building_id: int, ally: String, type: String, amount: int, who: String = "") -> String:
	if _send("send_resources", [building_id, ally, type, amount], _who(who)):
		return ""
	return super.send_resources(building_id, ally, type, amount, who)


func cancel_shipment(building_id: int, ally: String, type: String, who: String = "") -> bool:
	if _send("cancel_shipment", [building_id, ally, type], _who(who)):
		return true
	return super.cancel_shipment(building_id, ally, type, who)
