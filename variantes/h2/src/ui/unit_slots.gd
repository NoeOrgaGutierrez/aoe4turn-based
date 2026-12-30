class_name UnitSlots
extends RefCounted
## Dónde se dibuja cada figura de un grupo (`Squads`) dentro de su casilla. Pura presentación: la lógica solo conoce casillas.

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

