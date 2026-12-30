class_name UnitRest
extends RefCounted
## Cómo se mueven las unidades en reposo (solo dibujo). La hoja `idle` dice en el catálogo cómo encadenar sus fotogramas (`rest`):
## - "poses": respiración y gestos, en el orden de `rest_sequence` (data/visual_states.json), cada unidad a su aire.
## - "orbit": quien vuela no se para: da vueltas sobre su casilla. La hoja es la vuelta entera, 8 filas por sus fotogramas.

## Segundos por vuelta y radio de la vuelta, en casillas.
const ORBIT_TIME := 4.5
const ORBIT_RADIUS := 0.8
## Segundos que tarda en abrirse hasta su vuelta al llegar y en volver al centro al partir.
const OPEN_TIME := 1.2
const CLOSE_TIME := 0.35
## Vueltas por segundo con las que encara su rumbo al partir.
const TURN_SPEED := 1.6

## id -> {at: reloj de la última vez, turn: rumbo en vueltas (0 = fila 0), far: 0 en el centro, 1 en su vuelta, steers: aún girando}
var _orbits: Dictionary = {}


## Fotograma de una hoja de reposo a los `t` segundos; `who` desfasa unas unidades de otras.
static func frame(e: Dictionary, sequence: Array, t: float, who: int, figure: int = 0) -> int:
	var frames: int = int(e["frames"])
	var tick: int = int((t + who * 1.37 + figure * 2.3) * float(e["fps"]))
	if e.get("rest", "") != "poses" or sequence.is_empty():
		return tick % frames
	return int(sequence[tick % sequence.size()]) % frames


## Lleva la vuelta de `id` hasta el instante `now`. `resting`: sin nada que hacer; si no, encara la fila `row` y vuelve al centro.
func advance(id: int, now: float, resting: bool, row: int) -> Dictionary:
	if not _orbits.has(id):
		# Al aparecer ya está dando vueltas; cada una por un sitio.
		_orbits[id] = {"at": now, "turn": fposmod(id * 0.37, 1.0) if resting else row / 8.0, "far": 1.0 if resting else 0.0, "steers": false}
	var o: Dictionary = _orbits[id]
	var dt: float = maxf(now - float(o["at"]), 0.0)
	o["at"] = now
	if resting:
		o["turn"] = fposmod(float(o["turn"]) + dt / ORBIT_TIME, 1.0)
		o["far"] = move_toward(float(o["far"]), 1.0, dt / OPEN_TIME)
		o["steers"] = true
	else:
		var left: float = wrapf(row / 8.0 - float(o["turn"]), -0.5, 0.5)
		var turned: float = move_toward(0.0, left, dt * TURN_SPEED)
		o["turn"] = fposmod(float(o["turn"]) + turned, 1.0)
		o["far"] = move_toward(float(o["far"]), 0.0, dt / CLOSE_TIME)
		o["steers"] = bool(o["steers"]) and absf(left - turned) > 0.001
	return o


## Lo que se aparta `id` del centro de su casilla, en casillas: con el rumbo de la fila 0 (hacia +y) está en +x, y gira como las filas.
func offset(id: int) -> Vector2:
	if not _orbits.has(id):
		return Vector2.ZERO
	var a: float = float(_orbits[id]["turn"]) * TAU
	return Vector2(cos(a), sin(a)) * ORBIT_RADIUS * smoothstep(0.0, 1.0, float(_orbits[id]["far"]))


## [columna, fila] de la hoja para el rumbo `turn`.
static func orbit_cell(turn: float, frames: int) -> Vector2i:
	var step: int = int(turn * 8.0 * frames) % (8 * frames)
	return Vector2i(step % frames, step / frames)


func clear() -> void:
	_orbits.clear()
