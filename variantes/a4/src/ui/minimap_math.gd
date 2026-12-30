class_name MinimapMath
extends RefCounted
## Conversión minimapa ↔ mapa (sin nodos). El mapa (casillas cuadradas) se dibuja como un rombo
## que ocupa el rectángulo del minimapa, igual que se ve en la vista isométrica.
## "Punto" = coordenadas continuas del mapa en casillas, de (0,0) a (ancho, alto).


## Posición dentro de `rect` (en píxeles del minimapa) de un punto del mapa.
static func point_to_minimap(p: Vector2, map_size: Vector2i, rect: Rect2) -> Vector2:
	var u: float = p.x / float(map_size.x)
	var v: float = p.y / float(map_size.y)
	var c: Vector2 = rect.get_center()
	return c + Vector2((u - v) * rect.size.x * 0.5, (u + v - 1.0) * rect.size.y * 0.5)


## Punto del mapa bajo una posición del minimapa. Fuera del rombo se queda en su borde (límites).
static func minimap_to_point(m: Vector2, map_size: Vector2i, rect: Rect2) -> Vector2:
	var c: Vector2 = rect.get_center()
	var a: float = (m.x - c.x) / (rect.size.x * 0.5) # u - v
	var b: float = (m.y - c.y) / (rect.size.y * 0.5) # u + v - 1
	var u: float = (a + b + 1.0) * 0.5
	var v: float = (b + 1.0 - a) * 0.5
	return Vector2(clampf(u, 0.0, 1.0) * map_size.x, clampf(v, 0.0, 1.0) * map_size.y)


## True si la posición cae dentro del rombo del mapa.
static func inside_diamond(m: Vector2, rect: Rect2) -> bool:
	var c: Vector2 = rect.get_center()
	return absf(m.x - c.x) / (rect.size.x * 0.5) + absf(m.y - c.y) / (rect.size.y * 0.5) <= 1.0


## Rectángulo (polígono de 4 esquinas) de la vista de la cámara en el minimapa.
## `corners` son las esquinas de la pantalla ya convertidas a puntos del mapa; pueden salir
## del mapa y se recortan al borde para que el rectángulo no se salga del rombo.
static func camera_polygon(corners: Array[Vector2], map_size: Vector2i, rect: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in corners:
		var q := Vector2(clampf(p.x, 0.0, map_size.x), clampf(p.y, 0.0, map_size.y))
		out.append(point_to_minimap(q, map_size, rect))
	return out
