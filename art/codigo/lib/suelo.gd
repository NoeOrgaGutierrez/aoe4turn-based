extends RefCounted
## Utilidades de los suelos (terreno): tramado, ventana de variante y sellos de detalle. Todo determinista.
##
## Cómo encajan las losas: cada suelo tiene una BASE compartida por todas sus variantes (ruido periódico de baja frecuencia,
## que enlaza sin costura con la losa de al lado) y cada variante añade su propio relieve multiplicado por `ventana()`, que
## vale 0 en el borde del rombo y 1 dentro. Así en el borde las variantes son idénticas (casan entre sí y con los
## bordes entre terrenos) y por dentro no repiten el mismo dibujo.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

## Umbrales de tramado ordenado 4×4. Se repite cada 4 píxeles, que divide el paso de las losas (32 y 16): el patrón continúa
## sin salto de una losa a la vecina.
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


## Umbral de tramado -0.5..0.5 en el píxel.
static func umbral(x: int, y: int) -> float:
	return (BAYER[(y & 3) * 4 + (x & 3)] + 0.5) / 16.0 - 0.5


## Tono 0..k-1 de una rampa de `k` tonos a partir de n (0..1), con tramado ordenado: los degradados salen en trama fina en
## vez de en bandas.
static func tono(n: float, k: int, x: int, y: int, fuerza: float = 0.8) -> int:
	return clampi(int(floorf(n * (k - 1) + 0.5 + umbral(x, y) * fuerza)), 0, k - 1)


## 0 en el borde del rombo y 1 en el interior (a partir de `ancho`, en unidades de losa).
static func ventana(g: Vector2, ancho: float = 0.16) -> float:
	return smoothstep(0.0, ancho, minf(minf(g.x, 1.0 - g.x), minf(g.y, 1.0 - g.y)))


## Dibuja un sello de píxeles: cada letra de `filas` es una clave de `paleta` y el punto, transparente. `p` es la esquina
## superior izquierda.
static func sello(l: Losa, p: Vector2i, filas: Array, paleta: Dictionary) -> void:
	for j in filas.size():
		var fila: String = filas[j]
		for i in fila.length():
			var c: String = fila[i]
			if c != "." and paleta.has(c):
				l.poner(p.x + i, p.y + j, paleta[c])


## Lo mismo, pero el sello solo se dibuja si cabe entero en el rombo (con un píxel de margen): así ningún detalle queda
## cortado por el borde de la losa.
static func sello_entero(l: Losa, p: Vector2i, filas: Array, paleta: Dictionary) -> bool:
	for j in filas.size():
		var fila: String = filas[j]
		for i in fila.length():
			if fila[i] != "." and not (Losa.dentro(p.x + i - 1, p.y + j) and Losa.dentro(p.x + i + 1, p.y + j) \
					and Losa.dentro(p.x + i, p.y + j - 1) and Losa.dentro(p.x + i, p.y + j + 1)):
				return false
	sello(l, p, filas, paleta)
	return true


## Reparte sellos por la losa: `n` posiciones con semilla fija, separadas `sep` píxeles; devuelve cuántos cupieron.
static func esparcir(l: Losa, semilla: int, n: int, sep: float, filas: Array, paleta: Dictionary, margen: float = 0.12) -> int:
	var ancho: int = 0
	for f: String in filas:
		ancho = maxi(ancho, f.length())
	var puestos: Array[Vector2i] = []
	var k: int = 0
	while puestos.size() < n and k < 600:
		var p := Vector2i(int(Texturas.azar(k, 1, semilla) * Losa.ANCHO), int(Texturas.azar(k, 2, semilla) * Losa.ALTO))
		k += 1
		if not Losa.dentro(p.x, p.y) or Losa.al_borde(p.x, p.y) < margen:
			continue
		var libre: bool = true
		for q: Vector2i in puestos:
			if Vector2(p - q).length() < sep:
				libre = false
		if libre and sello_entero(l, p - Vector2i(ancho / 2, filas.size() / 2), filas, paleta):
			puestos.append(p)
	return puestos.size()
