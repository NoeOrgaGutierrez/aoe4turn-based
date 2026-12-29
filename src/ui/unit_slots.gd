class_name UnitSlots
extends RefCounted
## Posición de dibujo de cada unidad dentro de su casilla (#190): hasta 4 huecos por casilla (el jinete ocupa 2) y
## cada una se dibuja en su sitio de una cuadrícula de 2×2 dentro de la casilla, rellenada en orden de id. Pura presentación: la lógica solo conoce casillas.

## Centros (px) de las 4 subcasillas de 2×2 del rombo de 64×32, en orden de fila: (0,0), (1,0), (0,1), (1,1)
## de la cuadrícula = arriba, derecha, izquierda, abajo en pantalla.
const OFFSETS: Array[Vector2] = [Vector2(0, -8), Vector2(16, 0), Vector2(-16, 0), Vector2(0, 8)]


## Huecos que ocupa cada tipo de unidad (por defecto 1). El jinete es largo: ocupa 2 huecos seguidos (#221).
const SPAN: Dictionary = {"horseman": 2}


## Desplazamiento de la unidad `unit_id` en su casilla: cero si está sola; si no, el de su puesto
## según el orden de id entre las unidades de esa casilla. Un jinete ocupa 2 huecos y se dibuja entre ellos
## (empieza siempre en hueco par: arriba+derecha o izquierda+abajo).
static func offset_of(units: Dictionary, unit_id: int) -> Vector2:
	var u: Unit = units.get(unit_id)
	if u == null:
		return Vector2.ZERO
	var mates: Array[Unit] = []
	for other: Unit in units.values():
		if other.pos == u.pos:
			mates.append(other)
	if mates.size() <= 1:
		return Vector2.ZERO
	return _spread(mates).get(unit_id, Vector2.ZERO)


## Desplazamiento de todas las unidades que no están solas en su casilla: id -> lo que da `offset_of`.
static func offsets(units: Dictionary) -> Dictionary:
	var by_cell: Dictionary = {}
	for u: Unit in units.values():
		(by_cell.get_or_add(u.pos, [] as Array[Unit]) as Array[Unit]).append(u)
	var out: Dictionary = {}
	for mates: Array[Unit] in by_cell.values():
		if mates.size() > 1:
			out.merge(_spread(mates))
	return out


static func _spread(mates: Array[Unit]) -> Dictionary:
	var out: Dictionary = {}
	mates.sort_custom(func(a: Unit, b: Unit) -> bool: return a.id < b.id)
	var cursor: int = 0
	for m: Unit in mates:
		var span: int = int(SPAN.get(m.kind, 1))
		if span > 1 and cursor % 2 == 1:
			cursor += 1
		var first: int = mini(cursor, OFFSETS.size() - span)
		var sum := Vector2.ZERO
		for k in span:
			sum += OFFSETS[first + k]
		out[m.id] = sum / span
		cursor += span
	return out
