class_name ReliefShape
extends RefCounted
## Geometría del relieve en pantalla (#210, parte 3): cuánto sube cada altura y qué píxeles ocupa una rampa. Solo cuentas, sin
## nodos: la usan la vista, la niebla y los tests.
##
## Una casilla de altura `h` se dibuja `h × LEVEL_PX` píxeles más arriba. No hay paredes: la colina se une al llano con rampas
## (`GameMap.ramp`), un suelo inclinado cuyas esquinas altas están `LEVEL_PX` píxeles más arriba.

const LEVEL_PX: int = 16
## Altura máxima (colina).
const MAX_LEVEL: int = 1
const TILE: Vector2i = Vector2i(64, 32)
## Fotogramas por hoja de rampa: uno por máscara de esquinas altas (1..14, ver `GameMap.ramp`), de 64×64 con el centro del rombo en
## la fila 32.
const RAMP_FRAMES: int = 14
const RAMP_TILE: Vector2i = Vector2i(64, 64)


## Desplazamiento en pantalla (hacia arriba) de una casilla de altura `h`.
static func lift(h: int) -> Vector2:
	return Vector2(0, -float(h * LEVEL_PX))


## Lo mismo para una altura continua (la de un punto de una rampa, ver `GameMap.height_at`).
static func lift_f(h: float) -> Vector2:
	return Vector2(0, -h * float(LEVEL_PX))


## Fila más baja del rombo de la casilla en la columna `x` de la losa (-1 si la columna no toca el rombo).
static func diamond_bottom(x: int) -> int:
	var rows: int = -1
	for y in TILE.y:
		if absf(x + 0.5 - TILE.x / 2.0) / (TILE.x / 2.0) + absf(y + 0.5 - TILE.y / 2.0) / (TILE.y / 2.0) <= 1.0:
			rows = y
	return rows


## Fila del borde de abajo del rombo en la columna `x`: en las columnas que no tocan el rombo, la de su extremo.
static func edge_row(x: int) -> int:
	var b: int = diamond_bottom(x)
	return b if b >= 0 else TILE.y / 2 - 1
