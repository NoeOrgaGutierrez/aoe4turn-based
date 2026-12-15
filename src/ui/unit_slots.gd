class_name UnitSlots
extends RefCounted
## Posición de dibujo de cada unidad dentro de su casilla (#190): hasta 4 unidades comparten casilla y
## cada una se dibuja en un desplazamiento fijo distinto (por orden de id), para verse sin taparse del
## todo. Pura presentación: la lógica solo conoce casillas.

## Desplazamientos (px) dentro del rombo de 64×32, por puesto (0..3).
const OFFSETS: Array[Vector2] = [Vector2(-11, -3), Vector2(11, -3), Vector2(-6, 5), Vector2(6, 5)]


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
