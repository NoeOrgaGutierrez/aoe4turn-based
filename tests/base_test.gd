extends RefCounted
## Base de los tests: acumula fallos que el runner comprueba tras cada método test_*.

var failures: Array[String] = []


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


## Aldeanos de uno en uno: para los tests que cuentan lo que hace cada persona (los grupos de 4 se prueban en `test_hand_work.gd`).
func single_villagers(data: GameData) -> void:
	data.units["villager"]["squad"] = 1


func assert_true(cond: bool, msg: String = "") -> void:
	if not cond:
		failures.append("assert_true falló. %s" % msg)


func assert_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if actual != expected:
		failures.append("esperado %s, obtenido %s. %s" % [str(expected), str(actual), msg])
