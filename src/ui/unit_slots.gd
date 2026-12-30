class_name UnitSlots
extends RefCounted
## Dónde se dibuja cada figura de un grupo (`Squads`) dentro de su casilla. Pura presentación: la lógica solo conoce casillas.

## Centros (px) de las 4 subcasillas de 2×2 del rombo de 64×32, en orden de fila: (0,0), (1,0), (0,1), (1,1)
## de la cuadrícula = arriba, derecha, izquierda, abajo en pantalla.
const OFFSETS: Array[Vector2] = [Vector2(0, -8), Vector2(16, 0), Vector2(-16, 0), Vector2(0, 8)]
## Formación de una escuadra de dos (jinetes).
const PAIR: Array[Vector2] = [Vector2(12, -6), Vector2(-12, 6)]


## Sitio de cada figura de una escuadra de `men`, desde el centro de su casilla. Cae primero la última.
static func formation(men: int) -> Array[Vector2]:
	if men <= 1:
		return [Vector2.ZERO]
	return PAIR if men == 2 else OFFSETS.slice(0, men)

