extends RefCounted
## Niebla de guerra (`terrain/fog`): 32 losas de 64×32. Fotogramas 0..15 = casilla nunca vista (negro azulado opaco) y
## 16..31 = casilla explorada (velo oscuro semitransparente). El fotograma dentro de cada grupo es la máscara de vecinas
## menos cubiertas (la de `FogLayer.neighbor_mask`: bit 1 = sureste, 2 = suroeste, 4 = noroeste, 8 = noreste).
## Hacia cada lado marcado el velo se deshace en un borde recortado por código: tres niveles de opacidad con tramado y una
## línea ondulada de ruido periódico, para que continúe igual en la losa de al lado y no se vea la rejilla.

const Losa := preload("res://art/codigo/lib/losa.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 32)
const ANCLA := Vector2i(32, 16)
const HOJAS := {
	"terrain/fog": {"fotogramas": 32, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const NEGRO := Color8(6, 8, 18)
const VELO := Color8(8, 10, 24)
const OPACIDAD_NEGRO := 1.0
const OPACIDAD_VELO := 0.45
## Opacidad relativa de cada nivel del borde, del más fino al pleno (nunca 0: la losa llena su rombo, como pide la validación).
const NIVELES: Array[float] = [0.06, 0.3, 0.6, 1.0]
## Anchura (0..1 de la losa) de la franja donde el velo se deshace.
const FRANJA := 0.5


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, indice: int) -> Losa:
	var l := Losa.new()
	var velo: bool = indice >= 16
	var mascara: int = indice % 16
	var color: Color = VELO if velo else NEGRO
	var base: float = OPACIDAD_VELO if velo else OPACIDAD_NEGRO
	var orilla: Callable = Texturas.ruido_linea(6, 53)
	for y in Losa.ALTO:
		for x in Losa.ANCHO:
			if not Losa.dentro(x, y):
				continue
			var g := Losa.coords(x, y)
			var d: float = _distancia(g, mascara, orilla)
			var nivel := NIVELES.size() - 1
			if d < FRANJA:
				# 0 en el borde, 1 al fondo de la franja; el tramado y el ruido recortan el paso de un nivel a otro.
				var t: float = d / FRANJA + (Texturas.azar(x, y, 13) - 0.5) * 0.3 + (((x + y) % 2) - 0.5) * 0.08
				nivel = clampi(int(t * NIVELES.size()), 0, NIVELES.size() - 1)
			var a: float = base * NIVELES[nivel]
			if not velo:
				# El negro se deshace hasta el velo de lo explorado (lo que casi siempre hay al lado), no hasta la hierba pelada.
				a = maxf(a, OPACIDAD_VELO * (1.0 - NIVELES[nivel]) + a * NIVELES[nivel])
			if a > 0.0:
				l.poner(x, y, Color(color.r, color.g, color.b, a))
	# Jirones: unos pocos píxeles más claros en el negro pleno para que no sea una mancha lisa.
	if not velo:
		for p: Vector2i in Losa.puntos(83, 6, 0.3, 9.0):
			if _distancia(Losa.coords(p.x, p.y), mascara, orilla) > FRANJA:
				l.poner(p.x, p.y, Color8(14, 18, 34))
				l.poner(p.x + 1, p.y, Color8(14, 18, 34))
	return l


## Distancia al lado descubierto más cercano (1 si no hay), con el borde ondulado.
func _distancia(g: Vector2, mascara: int, orilla: Callable) -> float:
	var r := 1.0
	if mascara & 1:
		r = minf(r, 1.0 - g.x + _ola(orilla, g.y))
	if mascara & 2:
		r = minf(r, 1.0 - g.y + _ola(orilla, g.x))
	if mascara & 4:
		r = minf(r, g.x + _ola(orilla, g.y + 0.31))
	if mascara & 8:
		r = minf(r, g.y + _ola(orilla, g.x + 0.31))
	return r


static func _ola(orilla: Callable, t: float) -> float:
	return (float(orilla.call(t)) - 0.5) * 0.12
