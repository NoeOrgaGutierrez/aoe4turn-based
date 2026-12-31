class_name RtsSession
extends GameSession
## Partida en tiempo real (`docs/diseño/tiempo_real.md`): las mismas órdenes que `GameSession`, pero el tiempo corre solo (`advance`) y nadie
## espera a nadie. Las órdenes se empiezan a hacer en el pulso siguiente. En red (`net`), las del jugador no se aplican aquí: se mandan
## (`ordered`) y vuelven a todos numeradas (`JuegoRts`), así que cada una se hace en el mismo pulso en todos los navegadores.

## Ha pasado un pulso, con lo que ha ocurrido en él.
signal ticked(events: Array[Dictionary])

## Tiempo de juego por segundo real, y parado.
var speed: float = 1.0
var paused: bool = false
## Fracción (0 a 1) del pulso siguiente que ya ha pasado: para dibujar entre pulso y pulso.
var part: float = 0.0
var _brains: Dictionary = {}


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


## Deja pasar `delta` segundos reales: los pulsos que toquen, con un máximo por si el equipo no da abasto.
func advance(delta: float, most: int = 6) -> void:
	if state == null or paused or is_over():
		return
	part += delta * speed * float(data.rts["ticks_per_second"])
	var n: int = mini(int(part), most)
	part -= int(part)
	for i in n:
		step()
		if is_over():
			return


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
		_brains = {} # empieza de cero en cada turno: quien carga la partida aquí juega igual que quien ya estaba
		MatchHistory.record(state, data)
	if state.winner != "":
		is_resolving = true
	ticked.emit(events)
	if state.turn != turn:
		turn_started.emit(state.turn)
	if state.winner != "":
		state_changed.emit()
		game_over.emit(state.winner)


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


## Avanzar peleando: como `order_move`, pero las tropas atacan a quien se cruza y, al llegar, a los edificios que haya.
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
		if not u.is_idle() and u.order.type == Order.TYPE_MOVE and u.attack > 0 and data.is_military(u.kind):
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
func _act_now(_ids: Array[int], _who_acts: String) -> void:
	pass


func act_ai(_ids: Array[int], _who_acts: String) -> void:
	pass


func _rec(_f: String, _args: Array, _who_orders: String) -> void:
	pass


## En red, manda la orden del jugador de esta pantalla en vez de hacerla. true si ya está mandada.
func _send(f: String, args: Array, who: String) -> bool:
	if not net or who != me or replaying or _log_muted > 0 or state == null or is_resolving:
		return false
	ordered.emit(f, args)
	return true


func my_turn() -> bool:
	return not is_resolving


func mid_round() -> bool:
	return false


func open_round() -> void:
	pass


## La cuenta de lo que se recogerá (por turnos) aquí no se usa: la pantalla enseña lo que entra por minuto.
func forecast_stock_delta(_who_asks: String = "") -> Dictionary:
	return {}
