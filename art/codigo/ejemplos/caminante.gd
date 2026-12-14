extends "res://art/codigo/lib/unidad.gd"
## Ejemplo de unidad: una persona andando con jubón del color del jugador y sombrero. Cópialo para empezar una nueva.

const HOJAS := {
	"unit/caminante_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": {"cara": 8, "jubon": 40}},
	"unit/caminante_walk": {"fotogramas": 6, "fps": 12.0, "bucle": true, "piezas": {"cara": 8, "jubon": 40}},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	orientar(d)
	var l := Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = 0.9
	var e: Dictionary = andar(float(i) / 6.0) if clave.ends_with("walk") else reposo(float(i))

	# Materiales: rampas de oscuro a claro. Como mucho 32 colores entre todas las hojas del personaje.
	var equipo: int = l.material_equipo()
	var lana: int = l.material([Color8(40, 31, 29), Color8(62, 48, 42), Color8(86, 68, 56)])
	var cuero: int = l.material([Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)])
	var lino: int = l.material([Color8(150, 128, 92), Color8(200, 180, 136), Color8(232, 218, 178)])
	var piel: int = l.material([Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)])
	var paja: int = l.material([Color8(128, 88, 36), Color8(180, 134, 60), Color8(220, 180, 92), Color8(244, 214, 132)])

	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tronco := Basis(diestra, diestra.cross(arriba).normalized(), arriba)
	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado] # cadera, rodilla, tobillo, punta del pie
		l.capsula(p[0], p[1], 2.7, 2.1, lana, "pierna%d" % lado)
		l.capsula(p[1], p[2], 2.0, 1.6, cuero, "pierna%d" % lado)
		l.capsula(p[2], p[3], 1.7, 1.4, cuero, "pierna%d" % lado)
		var b: Array = e["brazo"][lado] # hombro, codo, mano
		l.capsula(b[0], b[1], 2.2, 1.8, lino, "brazo%d" % lado)
		l.capsula(b[1], b[2], 1.7, 1.4, lino, "brazo%d" % lado)
		l.elipsoide(b[2], ejes(1.6, 1.6, 1.6), piel, "brazo%d" % lado)
	# Jubón con faldón hasta medio muslo: [altura, medio ancho, medio fondo] de abajo arriba.
	l.torno(cadera - arriba * 5.6, tronco, [[0.0, 6.0, 5.2], [5.6, 4.6, 3.7], [10.9, 4.5, 3.4], [16.0, 5.0, 3.4],
		[18.6, 2.4, 2.2]], equipo, "jubon")
	l.torno(cadera + arriba * 0.2, tronco, [[0.0, 4.9, 4.0], [1.8, 4.8, 3.9]], cuero, "cinturon")

	var c: Vector3 = e["cabeza"]
	l.elipsoide(c, ejes(3.3, 3.5, 4.0), piel, "cara")
	l.torno(c + ARRIBA * 2.2, ejes(1, 1, 1), [[0.0, 5.0, 4.6], [0.8, 4.8, 4.4], [1.4, 3.5, 3.5], [4.0, 2.6, 2.6],
		[4.4, 0.1, 0.1]], paja, "sombrero")
	if frente.y > 0.1:
		for lado: int in [1, -1]:
			l.marca(c + punto(1.6 * lado, 3.2, -0.6), Color8(40, 31, 29))
	return l
