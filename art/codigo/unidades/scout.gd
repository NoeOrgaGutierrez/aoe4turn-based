extends "res://art/codigo/lib/unidad.gd"
## Explorador: capa azul de equipo sobre túnica de lino, capucha marrón, mochila con manta enrollada y un palo recto.
## Mismas hojas, tamaño, ancla y 8 direcciones que el aldeano.

const HOJAS := {
	"unit/scout_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true,
		"piezas": {"cara": 8, "capa": 60, "capucha": 25, "mochila": 25, "manta": 12, "palo": 8}},
	"unit/scout_walk": {"fotogramas": 6, "fps": 12.0, "bucle": true,
		"piezas": {"cara": 8, "capa": 60, "capucha": 25, "mochila": 25, "manta": 12, "palo": 8}},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	orientar(d)
	var l := Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = 0.9
	var e: Dictionary = andar(float(i) / 6.0) if clave.ends_with("walk") else reposo(float(i))

	var equipo: int = l.material_equipo()
	var lana: int = l.material([Color8(40, 31, 29), Color8(62, 48, 42), Color8(86, 68, 56)])
	var cuero: int = l.material([Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)])
	var lino: int = l.material([Color8(150, 128, 92), Color8(200, 180, 136), Color8(232, 218, 178)])
	var piel: int = l.material([Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)])
	var capucha: int = l.material([Color8(70, 46, 30), Color8(104, 70, 44), Color8(138, 96, 60), Color8(164, 120, 78)])
	var manta: int = l.material([Color8(110, 52, 40), Color8(160, 82, 58), Color8(196, 114, 78)])
	var palo: int = l.material([Color8(78, 49, 31), Color8(112, 73, 45), Color8(150, 104, 62)], false, true)

	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tronco := Basis(diestra, diestra.cross(arriba).normalized(), arriba)

	# Brazo derecho adelantado y separado: lleva el palo apoyado en el suelo, lejos de la cara.
	var brazo_palo: Array = brazo(e, 1, 0.45, 0.55, 0.28)
	e["brazo"][1] = brazo_palo
	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		l.capsula(p[0], p[1], 2.7, 2.1, lana, "pierna%d" % lado)
		l.capsula(p[1], p[2], 2.0, 1.6, cuero, "pierna%d" % lado)
		l.capsula(p[2], p[3], 1.7, 1.4, cuero, "pierna%d" % lado)
		var b: Array = e["brazo"][lado]
		l.capsula(b[0], b[1], 2.2, 1.8, lino, "brazo%d" % lado)
		l.capsula(b[1], b[2], 1.7, 1.4, lino, "brazo%d" % lado)
		l.elipsoide(b[2], ejes(1.6, 1.6, 1.6), piel, "brazo%d" % lado)

	# Túnica de lino bajo la capa, a la altura de las rodillas.
	l.torno(cadera - arriba * 6.4, tronco, [[0.0, 5.6, 4.8], [6.0, 4.4, 3.5], [11.5, 4.3, 3.2]], lino, "tunica")
	# Capa de equipo: hombros anchos y faldón que cae hasta medio muslo.
	l.torno(cadera - arriba * 4.8, tronco, [[0.0, 6.4, 5.6], [5.0, 5.2, 4.2], [10.4, 5.0, 3.9], [15.6, 5.8, 3.9],
		[18.4, 3.2, 2.8]], equipo, "capa")
	l.torno(cadera + arriba * 0.2, tronco, [[0.0, 5.2, 4.3], [1.6, 5.1, 4.2]], cuero, "cinturon")

	# Mochila a la espalda con la manta enrollada encima y atravesada.
	var atras: Vector3 = -frente
	var cm: Vector3 = cadera + arriba * 9.0 + atras * 5.6
	l.caja(cm, Basis(diestra * 3.4, atras * 2.2, arriba * 4.2), cuero, "mochila")
	var mc: Vector3 = cadera + arriba * 15.4 + atras * 5.4
	l.capsula(mc - diestra * 4.6, mc + diestra * 4.6, 2.2, 2.2, manta, "manta")

	# Cara pequeña y capucha marrón que la enmarca por detrás y por los lados.
	var c: Vector3 = e["cabeza"]
	l.elipsoide(c + frente * 0.4, ejes(3.0, 3.1, 3.7), piel, "cara")
	l.torno(c - ARRIBA * 3.0 + atras * 2.0, ejes(1, 1, 1), [[0.0, 4.3, 3.6], [1.6, 4.9, 4.0], [4.4, 4.7, 4.0],
		[6.8, 3.6, 3.2], [8.2, 1.4, 1.4]], capucha, "capucha")
	if frente.y > 0.1:
		for lado: int in [1, -1]:
			l.marca(c + punto(1.5 * lado, 3.3, -0.4), Color8(40, 31, 29))

	# Un solo palo recto, vertical, desde el suelo hasta la altura del hombro, a la derecha del cuerpo.
	var m: Vector3 = brazo_palo[2]
	var pie: Vector3 = l.encajar(Vector3(m.x, m.y, 0.0))
	var punta: Vector3 = l.encajar(Vector3(m.x, m.y, m.z + 8.0))
	l.capsula(pie, punta, 0.9, 0.9, palo, "palo")
	l.elipsoide(m, ejes(1.6, 1.6, 1.6), piel, "brazo1")
	return l
