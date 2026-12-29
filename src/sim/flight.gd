class_name Flight
extends RefCounted
## Movimiento de las unidades que vuelan (`flying` en `data/units.json`, el caza): en línea recta, sin que lo frenen el
## terreno, los edificios ni los recursos. Una casilla no transitable solo puede ocuparla si no hay otra unidad en ella.


## Casillas de la línea recta de `from` a `to` (Bresenham, pasos de 8 direcciones; sin `from`, con `to`).
static func line(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var dx: int = absi(to.x - from.x)
	var dy: int = absi(to.y - from.y)
	var sx: int = 1 if to.x > from.x else -1
	var sy: int = 1 if to.y > from.y else -1
	var err: int = dx - dy
	var p: Vector2i = from
	while p != to:
		var e2: int = 2 * err
		if e2 > -dy:
			err -= dy
			p.x += sx
		if e2 < dx:
			err += dx
			p.y += sy
		out.append(p)
	return out


## Ruta de un volador: la línea recta hasta `to` (vacía si `to` está fuera del mapa o es `from`).
static func path(map: GameMap, from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not map.in_bounds(to):
		return []
	return line(from, to)


## ¿Está `cell` sin hueco para un volador? En terreno transitable, como para cualquiera (`Squads.full`); en
## terreno no transitable (agua, montaña, edificio, recurso), en cuanto haya otra unidad. `occupied`: casilla -> unidades.
static func is_full(map: GameMap, occupied: Dictionary, cell: Vector2i, capacity: int) -> bool:
	var n: int = int(occupied.get(cell, 0))
	if map.is_walkable(cell):
		return Squads.full(n, capacity)
	return n >= 1


## Casilla donde queda un volador que recibe la orden de ir a `target`: la propia si tiene hueco; si no, la más
## cercana (Chebyshev) con hueco, por filas y columnas ascendentes. `NO_CELL` si no hay ninguna.
static func landing_cell(map: GameMap, target: Vector2i, occupied: Dictionary, capacity: int) -> Vector2i:
	for r in range(0, maxi(map.width, map.height)):
		for y in range(target.y - r, target.y + r + 1):
			for x in range(target.x - r, target.x + r + 1):
				if maxi(absi(x - target.x), absi(y - target.y)) != r:
					continue
				var c := Vector2i(x, y)
				if map.in_bounds(c) and not is_full(map, occupied, c, capacity):
					return c
	return Pathfinder.NO_CELL
