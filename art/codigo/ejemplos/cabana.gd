extends RefCounted
## Ejemplo de edificio: cabaña de 2×2 casillas con zócalo de piedra, entramado, tejado de tejas y estandarte.
## El detalle (alero en sombra, chimenea, barril, matas) es lo que hace que no parezca una caja: no te quedes corto.
## En los edificios se piensa en casillas: `Lienzo.casilla(gx, gy, altura)`, contadas desde el centro de la huella.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const HOJAS := {
	"building/cabana": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(128, 160),
		"ancla": Vector2i(64, 112)},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, _i: int) -> Lienzo:
	var l := Lienzo.new(128, 160, Vector2(64, 112))
	var tierra: int = l.material([Color8(96, 66, 40), Color8(128, 92, 56), Color8(156, 116, 72)], false, false, Texturas.ruido(0.16))
	var piedra: int = l.material([Color8(70, 66, 66), Color8(104, 100, 98), Color8(140, 136, 130), Color8(176, 172, 162)],
		false, false, Texturas.silleria(8.0, 5.0))
	var cal: int = l.material([Color8(150, 124, 88), Color8(188, 162, 118), Color8(216, 194, 150), Color8(234, 218, 180)],
		false, false, Texturas.ruido(0.05))
	var viga: int = l.material([Color8(58, 36, 24), Color8(88, 56, 34), Color8(120, 78, 46)])
	var teja: int = l.material([Color8(98, 34, 28), Color8(142, 50, 38), Color8(182, 70, 50), Color8(212, 98, 68)],
		false, false, Texturas.tejas(6.0, 5.0))
	var puerta: int = l.material([Color8(58, 36, 24), Color8(96, 62, 38), Color8(130, 88, 52)], false, false, Texturas.tablas(4.0))
	var vano: int = l.material([Color8(34, 26, 30), Color8(52, 40, 42)])
	var equipo: int = l.material_equipo()
	var mata: int = l.material([Color8(34, 62, 30), Color8(52, 92, 38), Color8(80, 126, 48), Color8(116, 160, 62)],
		false, false, Texturas.ruido(0.30, 0.25))

	_bloque(l, -0.92, 0.92, 0.0, 2.0, tierra, "suelo")
	_bloque(l, -0.70, 0.70, 2.0, 16.0, piedra, "zocalo")
	_bloque(l, -0.68, 0.68, 16.0, 38.0, cal, "muro")
	# Entramado en las dos caras que se ven: la de gy = 0.70 (izquierda) y la de gx = 0.70 (derecha).
	for h: float in [17.0, 37.0]:
		l.capsula(Lienzo.casilla(-0.70, 0.70, h), Lienzo.casilla(0.70, 0.70, h), 1.5, 1.5, viga, "entramado")
		l.capsula(Lienzo.casilla(0.70, -0.70, h), Lienzo.casilla(0.70, 0.70, h), 1.5, 1.5, viga, "entramado")
	for g: float in [-0.70, -0.24, 0.24, 0.70]:
		l.capsula(Lienzo.casilla(g, 0.70, 16), Lienzo.casilla(g, 0.70, 38), 1.4, 1.4, viga, "entramado")
		l.capsula(Lienzo.casilla(0.70, g, 16), Lienzo.casilla(0.70, g, 38), 1.4, 1.4, viga, "entramado")
	_hueco(l, true, 0.0, 0.17, 2.0, 25.0, puerta, "puerta")
	_hueco(l, false, 0.0, 0.11, 22.0, 32.0, vano, "ventana")
	# Tejado a dos aguas con la cumbrera a lo largo de gx; el piñón mira a la derecha.
	var alero := 0.84
	var cumbre := 66.0
	l.cara([Lienzo.casilla(0.68, 0.68, 38), Lienzo.casilla(0.68, -0.68, 38), Lienzo.casilla(0.68, 0.0, 63)], cal, "muro")
	l.cara([Lienzo.casilla(-alero, alero, 34), Lienzo.casilla(alero, alero, 34), Lienzo.casilla(alero, 0, cumbre),
		Lienzo.casilla(-alero, 0, cumbre)], teja, "tejado")
	l.cara([Lienzo.casilla(-alero, -alero, 34), Lienzo.casilla(alero, -alero, 34), Lienzo.casilla(alero, 0, cumbre),
		Lienzo.casilla(-alero, 0, cumbre)], teja, "tejado")
	l.capsula(Lienzo.casilla(-alero, 0, cumbre), Lienzo.casilla(alero, 0, cumbre), 1.6, 1.6, viga, "cumbrera")
	l.capsula(Lienzo.casilla(alero, alero, 34), Lienzo.casilla(alero, 0, cumbre), 1.6, 1.6, viga, "cumbrera")
	l.capsula(Lienzo.casilla(alero, -alero, 34), Lienzo.casilla(alero, 0, cumbre), 1.6, 1.6, viga, "cumbrera")
	_bloque_en(l, -0.30, -0.42, 0.13, 44.0, 82.0, piedra, "chimenea")
	_bloque_en(l, -0.30, -0.42, 0.17, 80.0, 84.0, piedra, "chimenea")
	# Sombra del alero sobre el muro, barril y matas.
	l.cara([Lienzo.casilla(-0.70, 0.725, 33), Lienzo.casilla(0.70, 0.725, 33), Lienzo.casilla(0.70, 0.725, 38),
		Lienzo.casilla(-0.70, 0.725, 38)], viga, "muro")
	l.torno(Lienzo.casilla(0.84, 0.46, 2), Basis.IDENTITY, [[0.0, 3.6, 3.6], [5.0, 4.6, 4.6], [10.0, 3.8, 3.8]], puerta, "barril")
	l.elipsoide(Lienzo.casilla(0.84, 0.46, 11), Basis(Vector3(3.6, 0, 0), Vector3(0, 3.6, 0), Vector3(0, 0, 0.6)), vano, "barril")
	for m: Array in [[-0.62, 0.84, 3.6], [-0.46, 0.86, 2.6], [0.30, 0.86, 2.8], [0.85, -0.50, 3.4], [0.86, -0.34, 2.6]]:
		var r: float = m[2]
		l.elipsoide(Lienzo.casilla(m[0], m[1], 2.0 + r * 0.6), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r)),
			mata, "mata%s" % m[0])
	# Estandarte del jugador, junto a la puerta.
	l.cara([Lienzo.casilla(0.36, 0.74, 14), Lienzo.casilla(0.58, 0.74, 14), Lienzo.casilla(0.58, 0.74, 34),
		Lienzo.casilla(0.36, 0.74, 34)], equipo, "estandarte")
	return l


## Bloque cuadrado centrado, de `a` a `b` casillas y entre dos alturas.
func _bloque(l: Lienzo, a: float, b: float, z0: float, z1: float, mat: int, grupo: String) -> void:
	_bloque_en(l, (a + b) / 2, (a + b) / 2, (b - a) / 2, z0, z1, mat, grupo)


## Bloque cuadrado de medio lado `m` centrado en la casilla (gx, gy).
func _bloque_en(l: Lienzo, gx: float, gy: float, m: float, z0: float, z1: float, mat: int, grupo: String) -> void:
	var c := Lienzo.casilla(gx, gy, (z0 + z1) / 2)
	l.caja(c, Basis(Lienzo.casilla(m, 0), Lienzo.casilla(0, m), Lienzo.casilla(0, 0, (z1 - z0) / 2)), mat, grupo)


## Puerta o ventana en la cara izquierda o derecha, centrada en `g` y con medio ancho `m`.
func _hueco(l: Lienzo, izquierda: bool, g: float, m: float, z0: float, z1: float, mat: int, grupo: String) -> void:
	var p := func(u: float, z: float) -> Vector3:
		return Lienzo.casilla(u, 0.73, z) if izquierda else Lienzo.casilla(0.73, u, z)
	l.cara([p.call(g - m, z0), p.call(g + m, z0), p.call(g + m, z1), p.call(g - m, z1)], mat, grupo)
