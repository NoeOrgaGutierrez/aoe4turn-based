extends RefCounted
## Cursores del juego (#182, parte 4): flecha normal (`ui/cursor`) y reloj de arena de espera (`ui/cursor_wait`), de 32×32.
## Dorado con contorno oscuro de 1 píxel, como el resto de la interfaz. La punta de la flecha es el punto activo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")

const TAMANO := Vector2i(32, 32)
const HOJA := {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": Vector2i(16, 16)}
const CLAVES := ["ui/cursor", "ui/cursor_wait"]

const ORO := [Color8(150, 98, 10), Color8(222, 164, 24), Color8(255, 226, 96)]
const MADERA := [Color8(46, 29, 21), Color8(92, 60, 36), Color8(140, 96, 56)]
const ROCA := [Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)]


func hojas() -> Dictionary:
	var r := {}
	for c: String in CLAVES:
		r[c] = HOJA
	return r


func fotograma(clave: String, _d: int, _i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(16, 16))
	var oro: int = l.material(ORO)
	if clave == "ui/cursor":
		_flecha(l, oro)
	else:
		_reloj(l, oro, l.material(ROCA), l.material(MADERA))
	return l


## Flecha con la punta arriba a la izquierda y cola corta hacia abajo a la derecha.
func _flecha(l: Lienzo, oro: int) -> void:
	l.cara([Vector3(-10.0, 0, 14.0), Vector3(-10.0, 0, -6.0), Vector3(-1.0, 0, 1.0)], oro, "cuerpo")
	l.capsula(Vector3(-5.0, 0, -1.0), Vector3(1.0, 0, -10.0), 1.5, 1.5, oro, "cola")


## Dos triángulos de cristal unidos por la cintura, arena abajo y tapas de madera.
func _reloj(l: Lienzo, oro: int, roca: int, madera: int) -> void:
	l.cara([Vector3(-8.0, 0, 11.0), Vector3(8.0, 0, 11.0), Vector3(0.0, 0, 0.0)], roca, "cristal")
	l.cara([Vector3(0.0, 0, 0.0), Vector3(-8.0, 0, -11.0), Vector3(8.0, 0, -11.0)], roca, "cristal")
	l.cara([Vector3(-4.5, 0, -11.0), Vector3(4.5, 0, -11.0), Vector3(0.0, 0, -5.0)], oro, "arena")
	l.capsula(Vector3(-9.5, 0, 12.0), Vector3(9.5, 0, 12.0), 1.8, 1.8, madera, "tapa")
	l.capsula(Vector3(-9.5, 0, -12.0), Vector3(9.5, 0, -12.0), 1.8, 1.8, madera, "tapa")
