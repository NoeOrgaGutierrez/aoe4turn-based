extends RefCounted
## Base de los tests: acumula fallos que el runner comprueba tras cada método test_*.

var failures: Array[String] = []
var _seen: Dictionary = {} # sesión -> sucesos desde el último `tick`


## Añade `count` casas terminadas al estado de prueba (cada una suma población máxima).
func add_finished_houses(state: GameState, count: int) -> void:
	for i in count:
		var h := Building.new()
		h.id = state.new_id()
		h.kind = "house"
		h.size = Vector2i(2, 2)
		h.origin = Vector2i(-10 - 3 * i, -10) # fuera del mapa: no ocupa casillas
		state.buildings[h.id] = h


## Da al estado armado a mano su visión calculada (necesaria para que guardar/cargar sea idéntico).
func ensure_vision(state: GameState) -> void:
	var data := GameData.new()
	data.load_all()
	state.vision = Vision.create(state.map.width, state.map.height)
	state.vision.update(state, data)


## Revela todo el mapa: los tests de reglas que no tratan de la niebla la ignoran con esto.
func reveal_all(state: GameState) -> void:
	if state.vision == null:
		state.vision = Vision.create(state.map.width, state.map.height)
	state.vision.explored.fill(1)
	state.vision.visible.fill(1)
	for id in state.resources:
		var r: ResourceNode = state.resources[id]
		state.vision.seen_resources[id] = {"type": r.type, "pos": r.pos, "remaining": r.remaining}
	for id in state.buildings:
		var b: Building = state.buildings[id]
		state.vision.seen_buildings[id] = {"kind": b.kind, "origin": b.origin, "size": b.size,
			"complete": b.complete, "progress": b.progress, "effort": b.effort}


## La máquina del nivel `easy` ataca siempre, le compense o no: para las pruebas que necesitan a alguien que pegue.
func reckless_ai(data: GameData) -> void:
	for key in ["focus", "attack_pct", "retreat_pct", "brave_pct", "hold_pct"]:
		data.ai["difficulties"]["easy"][key] = 0


## Aldeanos de uno en uno: para los tests que cuentan lo que hace cada persona (los grupos de 4 se prueban en `test_hand_work.gd`).
func single_villagers(data: GameData) -> void:
	data.units["villager"]["squad"] = 1


## Partida nueva que empieza con `n` grupos de aldeanos por jugador, para lo que no depende de cuántos haya.
func start_with_groups(s: GameSession, n: int) -> void:
	s._load_data()
	s.data.config["initial_villagers"] = n


## Lo que va pasando en `s`, para que lo devuelva `tick`: las órdenes de las tropas se hacen al darlas, antes de acabar el turno.
func listen(s: GameSession) -> void:
	s.rival_ai_enabled = false
	s.troops_acted.connect(func(ev: Array[Dictionary]) -> void: _seen_of(s).append_array(ev))
	s.turn_resolved.connect(func(ev: Array[Dictionary]) -> void: _seen_of(s).append_array(ev))


func _seen_of(s: GameSession) -> Array[Dictionary]:
	if not _seen.has(s.get_instance_id()):
		_seen[s.get_instance_id()] = [] as Array[Dictionary]
	return _seen[s.get_instance_id()]


## Acaba el turno y devuelve todo lo que ha pasado en él, por orden (con `listen`).
func tick(s: GameSession) -> Array[Dictionary]:
	s.end_turn()
	var out: Array[Dictionary] = _seen_of(s)
	_seen.erase(s.get_instance_id())
	return out


## Juega un turno entero sobre un estado suelto.
func play(state: GameState, data: GameData) -> Array[Dictionary]:
	var s := GameSession.new()
	s.data = data
	s.state = state
	listen(s)
	return tick(s)


## Da órdenes mientras mueven otros, como en línea: se quedan dadas y se hacen al acabar el turno.
func later(s: GameSession, orders: Callable) -> void:
	s.net = true
	orders.call()
	s.net = false


## Pone `s` en red y apunta en lo que devuelve las órdenes que manda; las del que juega se hacen al darlas, como en su turno.
func sent(s: GameSession) -> OrderLog:
	var log := OrderLog.new()
	s.net = true
	s.moving = [s.me]
	s.ordered.connect(func(f: String, args: Array) -> void: log.add(f, args))
	return log


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("assert_true falló. %s" % msg)


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if actual != expected:
		failures.append("esperado %s, obtenido %s. %s" % [str(expected), str(actual), msg])
