class_name RivalAIDefensas
extends RefCounted
## Defensas de la IA del rival (#227): torres a los lados de la salida de su base y una muralla corta con puerta en el
## lado del otro jugador (por simetría del mapa, sin ver nada). Es una parte de `RivalAI` (mismas reglas: lee solo lo suyo,
## da órdenes por `GameSession` y no usa azar). Todo sale de `data/ai.json`: `max_towers`, `tower_after_pop`,
## `wall_half_length` (0 = sin muralla), `wall_after_pop`, `wall_distance`. Espera a tener su primer cuartel y la piedra
## de torres y muralla. La edad que pida cada edificio la comprueba la orden de construir, no la IA.

const TOWER := "tower"
const WALL := "wall"
const GATE := "gate"
## Motivos de fallo que no dependen de la casilla: no merece la pena probar otras.
const GLOBAL_REASONS := ["not_buildable", "cannot_work", "resolving", "age", "no_resources"]


static func run(ai: RivalAI) -> void:
	_build_towers(ai)
	_build_wall(ai)


## ¿Toca pensar en defensas? Con el primer cuartel en pie, sin estar ahorrando para el campo de tiro o el establo
## (la madera de esos manda) y con la población de `after_key`.
static func _ready(ai: RivalAI, after_key: String) -> bool:
	if ai._own_buildings("barracks").is_empty() or ai._saving_for_archery() or ai._saving_for_stable():
		return false
	return Population.current(ai._state, ai.who) >= ai._p(after_key)


## Paso que va a lo ancho de la salida (perpendicular a la dirección hacia el otro jugador): recto o en diagonal.
static func _across(ai: RivalAI) -> Vector2i:
	var d: Vector2i = ai._toward_enemy(10)
	if absi(d.x) >= 2 * absi(d.y):
		return Vector2i(0, 1)
	if absi(d.y) >= 2 * absi(d.x):
		return Vector2i(1, 0)
	return Vector2i(signi(d.y), -signi(d.x))


## Centro de la muralla: `wall_distance` casillas desde su centro urbano hacia el otro jugador.
static func _wall_center(ai: RivalAI) -> Vector2i:
	return ai._tc.origin + ai._tc.size / 2 + ai._toward_enemy(ai._p("wall_distance"))


## Una torre cada vez (hasta `max_towers`), a los lados de la puerta: primero a un lado, luego al otro y luego más fuera.
static func _build_towers(ai: RivalAI) -> void:
	var have: int = ai._own_buildings(TOWER).size()
	if have >= ai._p("max_towers") or ai._count_sites(TOWER) > 0 or not _ready(ai, "tower_after_pop") \
			or not ai._can_pay(TOWER):
		return
	var side: int = (floori(have / 2.0) + 1) * (-1 if have % 2 == 0 else 1)
	var spread: int = ai._p("wall_half_length") + 2
	ai._place(TOWER, _wall_center(ai) + _across(ai) * spread * side, false)


## Muralla corta de `2 × wall_half_length + 1` casillas con la puerta en medio, una sola vez, cuando ya tiene su primera
## torre (si quiere torres) y piedra para todo. La puerta la levanta un aldeano y a cada lado otro con una línea
## (`build_wall_line`); al acabar un tramo siguen solos con el de al lado.
static func _build_wall(ai: RivalAI) -> void:
	var half: int = ai._p("wall_half_length")
	var mem: Dictionary = ai._mem()
	if half <= 0 or mem.get("wall_placed", false) or not _ready(ai, "wall_after_pop"):
		return
	if ai._own_buildings(TOWER).size() < mini(ai._p("max_towers"), 1) or not _can_pay_wall(ai, half):
		return
	var step: Vector2i = _across(ai)
	var center: Vector2i = _wall_center(ai)
	var builder: Unit = ai._nearest_worker(center, false)
	if builder == null:
		return
	var gate: Vector2i = center
	var placed: bool = false
	for k in [0, 1, -1, 2, -2]:
		gate = center + step * k
		var r: Dictionary = ai._s.order_build([builder.id] as Array[int], GATE, gate, ai.who)
		if r["ok"]:
			placed = true
			break
		if r["reason"] in GLOBAL_REASONS:
			return
	mem["wall_placed"] = true # si no cabe en ningún sitio, no lo vuelve a intentar
	if not placed:
		return
	ai._busy[builder.id] = true
	for side in [-1, 1]:
		var helper: Unit = ai._nearest_worker(gate + step * side, false)
		if helper == null:
			continue
		var r: Dictionary = ai._s.build_wall_line([helper.id] as Array[int], gate + step * side,
			gate + step * side * half, ai.who)
		if r["ok"]:
			ai._busy[helper.id] = true


## ¿Hay recursos para la puerta y los `2 × half` tramos?
static func _can_pay_wall(ai: RivalAI, half: int) -> bool:
	var total: Dictionary = {}
	for part in [[GATE, 1], [WALL, 2 * half]]:
		var cost: Dictionary = ai._data.building_cost(part[0])
		for t in cost:
			total[t] = int(total.get(t, 0)) + int(cost[t]) * int(part[1])
	for t in total:
		if ai._stock(t) < int(total[t]):
			return false
	return true
