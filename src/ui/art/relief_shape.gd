class_name ReliefShape
extends RefCounted
## Geometría del relieve en pantalla (#210, parte 3): cuánto sube cada altura, qué casillas dan la cara a un desnivel y
## qué píxeles ocupa la pared de una casilla. Solo cuentas, sin nodos: la usan la vista, la niebla y los tests.
##
## Una casilla de altura `h` se dibuja `h × LEVEL_PX` píxeles más arriba. Donde la casilla de delante (+x o +y, abajo a la
## derecha o abajo a la izquierda en pantalla) es más baja, la casilla enseña una pared por ese lado. Una pared es una losa
## de 64×32 colocada 16 píxeles por debajo del rombo (`WALL_SHIFT`), que cubre la banda de 16 píxeles bajo sus dos aristas
## inferiores; un desnivel de 2 usa dos losas, una bajo la otra.

const LEVEL_PX: int = 16
## Altura máxima (meseta).
const MAX_LEVEL: int = 2
const TILE: Vector2i = Vector2i(64, 32)
## La losa de pared se coloca este número de píxeles por debajo del rombo de la casilla.
const WALL_SHIFT: int = 16
## Caras: bit 1 = hacia +y (abajo a la izquierda), bit 2 = hacia +x (abajo a la derecha).
const FACE_SW: int = 1
const FACE_SE: int = 2
## Tipo de pared de una cara en un fotograma: 0 nada, 1 ladera (desnivel 1), 2 acantilado parte alta, 3 acantilado base.
const KIND_NONE: int = 0
const KIND_SLOPE: int = 1
const KIND_CLIFF_TOP: int = 2
const KIND_CLIFF_BASE: int = 3
## Fotogramas por hoja de pared: combinaciones (cara SW, cara SE) de 4 tipos, menos la vacía.
const FRAMES: int = 15
## Fotogramas por hoja de rampa: uno por dirección de subida (`GameMap.RAMP_DIRS`), de 64×64 con el centro del rombo en la fila 32.
const RAMP_FRAMES: int = 4
const RAMP_TILE: Vector2i = Vector2i(64, 64)


## Desplazamiento en pantalla (hacia arriba) de una casilla de altura `h`.
static func lift(h: int) -> Vector2:
	return Vector2(0, -float(h * LEVEL_PX))


## Lo mismo para una altura continua (la de un punto de una rampa, ver `GameMap.height_at`).
static func lift_f(h: float) -> Vector2:
	return Vector2(0, -h * float(LEVEL_PX))


## Tipo de pared de una cara con un desnivel `drop` (altura propia menos la de delante) en el tramo `segment` (1 = el de arriba,
## 2 = el de abajo). Sin desnivel, nada.
static func face_kind(drop: int, segment: int) -> int:
	if drop <= 0:
		return KIND_NONE
	if drop == 1:
		return KIND_SLOPE if segment == 1 else KIND_NONE
	if segment == 1:
		return KIND_CLIFF_TOP
	return KIND_CLIFF_BASE if segment == 2 else KIND_NONE


## Fotograma de una losa de pared con esos tipos en la cara SW y en la SE (0 si no hay pared: no se coloca).
static func frame_of(kind_sw: int, kind_se: int) -> int:
	return kind_sw * 4 + kind_se - 1


## Desnivel de la casilla `p` hacia la cara `face` (0 si la de delante es igual o más alta o está fuera del mapa).
static func drop_of(m: GameMap, p: Vector2i, face: int) -> int:
	var q: Vector2i = p + (Vector2i(0, 1) if face == FACE_SW else Vector2i(1, 0))
	if not m.in_bounds(q):
		return 0
	# Una rampa que sube hacia `p` enlaza con su suelo: sin pared entre las dos.
	var r: int = m.get_ramp(q)
	if r > 0 and q + GameMap.RAMP_DIRS[r - 1] == p:
		return 0
	return maxi(m.get_elevation(p) - m.get_elevation(q), 0)


## Fotograma (o -1 si no hay pared) de la losa de pared de `p` en el tramo `segment`.
static func wall_frame(m: GameMap, p: Vector2i, segment: int) -> int:
	var sw: int = face_kind(drop_of(m, p, FACE_SW), segment)
	var se: int = face_kind(drop_of(m, p, FACE_SE), segment)
	if sw == KIND_NONE and se == KIND_NONE:
		return -1
	return frame_of(sw, se)


## Fila más baja del rombo de la casilla en la columna `x` de la losa (-1 si la columna no toca el rombo).
static func diamond_bottom(x: int) -> int:
	var rows: int = -1
	for y in TILE.y:
		if absf(x + 0.5 - TILE.x / 2.0) / (TILE.x / 2.0) + absf(y + 0.5 - TILE.y / 2.0) / (TILE.y / 2.0) <= 1.0:
			rows = y
	return rows


## Fila del borde del rombo en la columna `x` para colocar la pared: en las columnas que no tocan el rombo, la de su extremo.
static func edge_row(x: int) -> int:
	var b: int = diamond_bottom(x)
	return b if b >= 0 else TILE.y / 2 - 1


## ¿Cae el píxel (x, y) de una losa de pared dentro de la banda de la cara `face`? La banda es la de 16 píxeles bajo la arista
## inferior del rombo (las coordenadas de la losa de pared empiezan `WALL_SHIFT` píxeles más abajo que las del rombo).
static func wall_pixel(face: int, x: int, y: int) -> bool:
	if (face == FACE_SW) != (x < TILE.x / 2):
		return false
	var b: int = edge_row(x) - WALL_SHIFT
	return y > b and y <= b + LEVEL_PX


## Profundidad (0..15) bajo el borde superior de la pared del píxel (x, y), para texturas.
static func wall_depth(x: int, y: int) -> int:
	return y - (edge_row(x) - WALL_SHIFT) - 1


## ¿Tapa el relieve a una unidad de la casilla `p`? Pasa cuando la casilla de delante (+1, +1, justo debajo en pantalla) es 2 alturas
## más alta (un acantilado): su cara de arriba sube 32 píxeles y cubre los pies de la unidad. Con una sola altura de diferencia la
## casilla de delante apenas toca los pies, así que no tapa.
static func covers(m: GameMap, p: Vector2i) -> bool:
	return m.elevation_or_flat(p + Vector2i(1, 1)) - m.elevation_or_flat(p) >= 2
