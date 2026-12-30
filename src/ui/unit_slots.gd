class_name UnitSlots
extends RefCounted
## Posición de dibujo dentro de la casilla (#190): las figuras de una escuadra (`Squads`) en formación, y los civiles que comparten
## casilla, cada uno en su sitio de una cuadrícula de 2×2, en orden de id. Pura presentación: la lógica solo conoce casillas.

## Centros (px) de las 4 subcasillas de 2×2 del rombo de 64×32, en orden de fila: (0,0), (1,0), (0,1), (1,1)
## de la cuadrícula = arriba, derecha, izquierda, abajo en pantalla.
const OFFSETS: Array[Vector2] = [Vector2(0, -8), Vector2(16, 0), Vector2(-16, 0), Vector2(0, 8)]
## Lo que se aparta cada jinete de una pareja del centro de la casilla, en casillas: uno por cada columna de la formación de cuatro.
const PAIR_GAP := 0.28


## Sitio de cada figura de una escuadra de `men`, desde el centro de su casilla. Cae primero la última. Los dos jinetes van uno al
## lado del otro según hacia dónde miran (`heading`, ángulo en casillas; ver `heading_of`).
static func formation(men: int, heading: float = PI / 2.0) -> Array[Vector2]:
	if men <= 1:
		return [Vector2.ZERO]
	if men > 2:
		return OFFSETS.slice(0, men)
	var side: Vector2 = Vector2.from_angle(heading - PI / 2.0)
	side *= PAIR_GAP / maxf(absf(side.x), absf(side.y)) # en diagonal, hasta la esquina: de perfil no se tapan
	var spot := Vector2((side.x - side.y) * 32.0, (side.x + side.y) * 16.0)
	return [spot, -spot]


## Ángulo de una fila de la hoja (`SpriteAnimator.DIRECTIONS`), en casillas.
static func heading_of(row: int) -> float:
	return Vector2(SpriteAnimator.DIRECTIONS[row]).angle()


## Desplazamiento de la unidad `unit_id` en su casilla: cero para una escuadra o un civil solo; si no, el de su puesto
## según el orden de id entre los civiles de esa casilla.
static func offset_of(units: Dictionary, unit_id: int) -> Vector2:
	var u: Unit = units.get(unit_id)
	if u == null or u.squad > 0:
		return Vector2.ZERO
	var mates: Array[Unit] = []
	for other: Unit in units.values():
		if other.pos == u.pos and other.squad == 0:
			mates.append(other)
	return _spread(mates).get(unit_id, Vector2.ZERO)


## Desplazamiento de los civiles que no están solos en su casilla: id -> lo que da `offset_of`.
static func offsets(units: Dictionary) -> Dictionary:
	var by_cell: Dictionary = {}
	for u: Unit in units.values():
		if u.squad == 0:
			(by_cell.get_or_add(u.pos, [] as Array[Unit]) as Array[Unit]).append(u)
	var out: Dictionary = {}
	for mates: Array[Unit] in by_cell.values():
		out.merge(_spread(mates))
	return out


static func _spread(mates: Array[Unit]) -> Dictionary:
	var out: Dictionary = {}
	if mates.size() <= 1:
		return out
	mates.sort_custom(func(a: Unit, b: Unit) -> bool: return a.id < b.id)
	for i in mates.size():
		out[mates[i].id] = OFFSETS[mini(i, OFFSETS.size() - 1)]
	return out
