extends "res://art/codigo/lib/figura_antigua.gd"
## Espadachín (edad 3, acero): yelmo de acero con nasal sobre cofia de malla, cota de malla hasta medio muslo con
## sobrevesta del color del jugador, calzas de malla con rodilleras y botas de cuero, escudo triangular de su color con
## ribete y cruz de acero, y una espada de hierro con gavilanes. Quieto y andando la lleva en alto; ataca con un tajo
## desde arriba.

const PIEZAS := {"casco": 14, "cara": 5, "cota": 20, "sobrevesta": 12, "calza": 10, "escudo": 12, "espada": 10}
## Tajo: por fotograma [ángulo y codo de la mano de la espada, ángulo y codo de la mano del escudo, inclinación del
## tronco, dirección de la espada en el cuerpo (derecha, frente, arriba)].
const TAJO := [
	[1.70, 0.40, 1.00, 1.20, -0.08, Vector3(0.70, -0.45, 0.10)],
	[1.60, 0.30, 1.00, 1.20, 0.04, Vector3(-0.40, 0.80, 0.12)],
	[1.20, 0.30, 1.10, 1.10, 0.14, Vector3(-0.30, 0.85, -0.35)],
	[0.80, 0.60, 1.00, 1.10, 0.10, Vector3(-0.20, 0.65, -0.65)],
]


func id() -> String:
	return "swordsman"


func piezas() -> Dictionary:
	return PIEZAS


func _dir_reposo() -> Vector3:
	return Vector3(0.12, 0.50, 0.85)


func _brazos(e: Dictionary, c: Dictionary) -> void:
	var balanceo: float = sin(TAU * c["fase"]) * 0.14 if c["anim"] == "walk" else 0.0
	e["brazo"][c["lado"]] = brazo(e, c["lado"], 0.60 - balanceo, 0.95, 0.30)
	e["brazo"][-c["lado"]] = brazo(e, -c["lado"], 0.45 + balanceo * 0.5, 1.20, 0.22)


func _ataque(i: int, c: Dictionary) -> Dictionary:
	var f: Array = TAJO[i]
	var lado: int = c["lado"]
	var e: Dictionary = _postura(lado, f[4], 0.50, 0.40)
	e["brazo"][lado] = brazo(e, lado, f[0], f[1], 0.12)
	e["brazo"][-lado] = brazo(e, -lado, f[2], f[3], 0.22)
	c["arma"] = _mundo(Vector3(f[5].x * lado, f[5].y, f[5].z))
	return e


func _vestir(l: Lienzo, e: Dictionary, c: Dictionary) -> void:
	var equipo: int = _equipo(l, Tex.tela(0.10))
	var malla: int = _m(l, "acero", Tex.cota())
	var acero: int = _m(l, "acero")
	var cuero: int = _m(l, "cuero", Tex.cuero())
	var piel: int = _m(l, "piel")
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tr: Basis = _tronco(e)
	var lado: int = c["lado"]

	# Calzas de malla, rodilleras de acero y botas de cuero.
	_piernas(l, e, malla, malla, cuero, 2.8)
	for s: int in [1, -1]:
		var p: Array = e["pierna"][s]
		l.elipsoide(p[1] + frente * 0.9, ejes(2.5, 2.5, 2.0), acero, "calza")
		l.capsula(p[2] + (p[1] - p[2]) * 0.36, p[2], 2.3, 2.1, cuero, "pie")
		l.capsula(p[2], p[3], 2.1, 1.7, cuero, "pie")
	_brazos_ropa(l, e, malla, cuero, piel, 2.4)

	# Cota de malla hasta medio muslo y sobrevesta del color del jugador por encima.
	l.torno(cadera - arriba * 6.4, tr, [[0.0, 6.0, 5.0], [3.8, 5.7, 4.7], [6.4, 5.4, 4.4]], malla, "cota")
	l.torno(cadera - arriba * 0.6, tr, [[0.0, 5.3, 4.2], [4.0, 4.7, 3.7], [8.0, 5.0, 3.8], [12.6, 5.5, 3.8],
		[16.2, 5.0, 3.3], [17.8, 3.1, 2.7]], malla, "cota")
	l.torno(cadera - arriba * 3.4, tr, [[0.0, 5.75, 4.65], [3.0, 5.45, 4.35], [4.4, 5.3, 4.2]], equipo, "sobrevesta")
	l.torno(cadera + arriba * 0.8, tr, [[0.0, 5.55, 4.45], [3.6, 4.95, 3.95], [7.6, 5.25, 4.05], [12.2, 5.7, 4.05],
		[15.4, 5.35, 3.65]], equipo, "sobrevesta")
	l.torno(cadera + arriba * 1.2, tr, [[0.0, 5.65, 4.55], [1.4, 5.6, 4.5]], cuero, "cinto")
	l.elipsoide(cadera + arriba * 1.9 + tr.y * 4.5, ejes(1.0, 0.5, 1.0), acero, "cinto")
	l.torno(e["cuello"] - arriba * 1.2, tr, [[0.0, 4.4, 3.8], [2.6, 4.2, 3.6]], malla, "cota")

	# Cabeza: cofia de malla, yelmo de acero con nasal.
	var cab: Vector3 = _cara(l, e, piel)
	l.elipsoide(cab - frente * 0.9 - ARRIBA * 1.6, ejes(3.9, 3.7, 3.7), malla, "cota")
	for s: int in [1, -1]:
		l.elipsoide(cab + diestra * 3.1 * s - ARRIBA * 0.6, ejes(1.0, 1.9, 2.9), malla, "cota")
	l.elipsoide(cab + ARRIBA * 3.0 - frente * 0.4, ejes(3.95, 3.95, 3.1), acero, "casco")
	l.torno(cab + ARRIBA * 1.9, ejes(1, 1, 1), [[0.0, 4.05, 3.95], [1.1, 4.05, 3.95]], acero, "casco")
	l.capsula(cab + frente * 3.5 + ARRIBA * 2.3, cab + frente * 3.9 - ARRIBA * 1.2, 0.65, 0.65, acero, "casco")
	l.capsula(cab + ARRIBA * 5.6, cab + ARRIBA * 6.6 - frente * 0.4, 0.8, 0.5, acero, "casco")
	l.capsula(cab + frente * 2.2 + ARRIBA * 6.0, cab - frente * 2.6 + ARRIBA * 5.8, 1.0, 1.1, equipo, "penacho")
	l.capsula(cab - frente * 2.6 + ARRIBA * 5.8, cab - frente * 4.8 + ARRIBA * 1.4, 1.1, 0.7, equipo, "penacho")

	if not _busto:
		_escudo_triangular(l, e, -lado, equipo, acero)
		_espada(l, e, c, acero, cuero)


## Escudo triangular (escudo de caballero) con ribete y cruz de acero, embrazado en el brazo `lado`.
func _escudo_triangular(l: Lienzo, e: Dictionary, lado: int, cara: int, acero: int) -> void:
	var b: Array = e["brazo"][lado]
	var centro: Vector3 = (b[1] + b[2]) * 0.5 + frente * 2.0 + diestra * lado * 1.4
	var normal: Vector3 = (frente * 0.85 + diestra * lado * 0.55).normalized()
	var lateral: Vector3 = normal.cross(ARRIBA).normalized()
	var arriba_e: Vector3 = ARRIBA
	l.elipsoide(centro + arriba_e * 1.8, Basis(normal * 1.1, lateral * 5.0, arriba_e * 4.2), acero, "escudo")
	l.elipsoide(centro - arriba_e * 2.2, Basis(normal * 1.1, lateral * 3.2, arriba_e * 4.6), acero, "escudo")
	l.elipsoide(centro + normal * 0.5 + arriba_e * 1.8, Basis(normal * 1.0, lateral * 4.0, arriba_e * 3.2), cara, "escudo")
	l.elipsoide(centro + normal * 0.5 - arriba_e * 2.2, Basis(normal * 1.0, lateral * 2.3, arriba_e * 3.9), cara, "escudo")
	l.capsula(centro + normal * 1.3 + arriba_e * 4.2, centro + normal * 1.3 - arriba_e * 5.6, 0.7, 0.7, acero, "escudo")
	l.capsula(centro + normal * 1.3 + lateral * 3.4 + arriba_e * 1.0, centro + normal * 1.3 - lateral * 3.4 + arriba_e * 1.0,
		0.7, 0.7, acero, "escudo")
	l.elipsoide(centro + normal * 1.4 + arriba_e * 1.0, ejes(1.2, 1.5, 1.5), acero, "escudo")


## Espada de hierro con empuñadura de cuero, gavilanes y pomo.
func _espada(l: Lienzo, e: Dictionary, c: Dictionary, acero: int, cuero: int) -> void:
	var dir: Vector3 = c["arma"]
	var mano: Vector3 = e["brazo"][c["lado"]][2]
	var pie: Vector3
	if c["suelta"]:
		pie = Vector3(mano.x, mano.y, 1.6) - Vector3(dir.x, dir.y, 0.0) * 12.0
	else:
		pie = mano - dir * 2.5
	var guarda: Vector3 = pie + dir * 5.0
	var punta: Vector3 = guarda + dir * (18.0 if c["anim"] == "attack" else 21.0)
	var lateral: Vector3 = dir.cross(ARRIBA).normalized()
	if lateral.length() < 0.2:
		lateral = diestra
	l.capsula(pie, guarda, 0.9, 0.9, cuero, "espada")
	l.elipsoide(pie - dir * 0.4, ejes(1.3, 1.3, 1.3), acero, "espada")
	l.capsula(guarda + lateral * 3.2, guarda - lateral * 3.2, 0.8, 0.8, acero, "espada")
	l.capsula(guarda, punta - dir * 3.0, 1.4, 1.1, acero, "espada")
	l.capsula(punta - dir * 3.0, punta, 0.95, 0.2, acero, "espada")
