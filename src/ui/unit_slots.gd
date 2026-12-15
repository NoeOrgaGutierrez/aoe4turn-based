class_name UnitSlots
extends RefCounted
## Posición de dibujo de cada unidad dentro de su casilla (#190): hasta 4 unidades comparten casilla y
## cada una se dibuja en su sitio de una cuadrícula de 2×2 dentro de la casilla, rellenada en orden de id. Pura presentación: la lógica solo conoce casillas.

## Centros (px) de las 4 subcasillas de 2×2 del rombo de 64×32, en orden de fila: (0,0), (1,0), (0,1), (1,1)
## de la cuadrícula = arriba, derecha, izquierda, abajo en pantalla.
const OFFSETS: Array[Vector2] = [Vector2(0, -8), Vector2(16, 0), Vector2(-16, 0), Vector2(0, 8)]


## Desplazamiento de la unidad `unit_id` en su casilla: cero si está sola; si no, el de su puesto
## según el orden de id entre las unidades de esa casilla.
static func offset_of(units: Dictionary, unit_id: int) -> Vector2:
	var u: Unit = units.get(unit_id)
	if u == null:
		return Vector2.ZERO
	var rank: int = 0
	var count: int = 0
	for other: Unit in units.values():
		if other.pos != u.pos:
			continue
		count += 1
		if other.id < u.id:
			rank += 1
	if count <= 1:
		return Vector2.ZERO
	return OFFSETS[mini(rank, OFFSETS.size() - 1)]
