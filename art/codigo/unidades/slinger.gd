extends "res://art/codigo/lib/figura_antigua.gd"
## Hondero (edad 1): cazador ligero con túnica corta de ante, capelina y faja del color del jugador, botas de piel
## hasta media pierna, gorro de piel de oso, zurrón de piedras cruzado y una honda de cuerda con bolsa de cuero.
## Quieto y andando lleva la honda colgando; ataca haciéndola girar sobre la cabeza y soltando la piedra.

const PIEZAS := {"cara": 5, "gorro": 10, "tunica": 18, "banda": 10, "honda": 4}
## Giro de la honda: por fotograma [ángulo y codo del brazo de la honda, ángulo y codo del otro, inclinación del tronco,
## dirección de la cuerda en el cuerpo (derecha, frente, arriba)].
const GIRO := [
	[2.00, 0.40, 1.10, 0.50, -0.06, Vector3(0.85, -0.45, 0.15)],
	[2.45, 0.30, 1.00, 0.60, 0.00, Vector3(0.10, -0.90, 0.25)],
	[1.75, 0.30, 0.90, 0.60, 0.16, Vector3(0.10, 0.92, 0.10)],
	[1.05, 0.50, 0.70, 0.70, 0.20, Vector3(0.10, 0.50, -0.70)],
]


func id() -> String:
	return "slinger"


func piezas() -> Dictionary:
	return PIEZAS


func _dir_reposo() -> Vector3:
	return Vector3(0.0, 0.15, -0.95)


func _brazos(e: Dictionary, c: Dictionary) -> void:
	var balanceo: float = sin(TAU * c["fase"]) * 0.20 if c["anim"] == "walk" else 0.0
	e["brazo"][c["lado"]] = brazo(e, c["lado"], 0.45 - balanceo, 0.80, 0.25)


func _ataque(i: int, c: Dictionary) -> Dictionary:
	var f: Array = GIRO[i]
	var lado: int = c["lado"]
	var e: Dictionary = _postura(lado, f[4], 0.45, 0.35)
	e["brazo"][lado] = brazo(e, lado, f[0], f[1], 0.14)
	e["brazo"][-lado] = brazo(e, -lado, f[2], f[3], 0.22)
	c["arma"] = _mundo(Vector3(f[5].x * lado, f[5].y, f[5].z))
	return e


func _vestir(l: Lienzo, e: Dictionary, c: Dictionary) -> void:
	var equipo: int = _equipo(l, Tex.tela(0.10))
	var cuero: int = _m(l, "cuero", Tex.cuero())
	var ante: int = _m(l, "pelaje", Tex.cuero())
	var piel: int = _m(l, "piel")
	var botas: int = _m(l, "oso", Tex.pelaje(0.6))
	var puños: int = _m(l, "pelaje", Tex.pelaje(0.5))
	var gorro: int = _m(l, "oso", Tex.pelaje(0.5))
	var pelo: int = _m(l, "pelo")
	var hueso: int = _m(l, "hueso")
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tr: Basis = _tronco(e)
	var lado: int = c["lado"]

	# Piernas desnudas con botas de piel que llegan a media pierna.
	_piernas(l, e, piel, piel, botas, 2.5)
	for s: int in [1, -1]:
		var p: Array = e["pierna"][s]
		var ini: Vector3 = p[1] + (p[2] - p[1]) * 0.42
		l.capsula(ini, p[2] + (p[1] - p[2]) * 0.04, 2.35, 2.05, botas, "pie")
		l.capsula(p[2], p[3], 2.15, 1.75, botas, "pie")
		l.elipsoide(ini, ejes(2.8, 2.8, 1.5), puños, "pie")
	_brazos_ropa(l, e, piel, piel, piel, 2.1)
	for s: int in [1, -1]:
		var b: Array = e["brazo"][s]
		l.capsula(b[1] + (b[2] - b[1]) * 0.45, b[2] - (b[2] - b[1]) * 0.12, 1.85, 1.65, cuero, "manga")

	# Túnica corta de ante, cinto, faja y capelina del color del jugador, cuello de piel.
	l.torno(cadera - arriba * 3.6, tr, [[0.0, 5.9, 4.7], [2.8, 5.5, 4.4], [4.2, 5.2, 4.1]], ante, "tunica")
	l.torno(cadera - arriba * 0.6, tr, [[0.0, 5.2, 4.1], [4.0, 4.6, 3.6], [8.0, 4.8, 3.7], [12.6, 5.2, 3.7],
		[16.2, 4.8, 3.2], [17.8, 3.0, 2.6]], ante, "tunica")
	l.torno(cadera + arriba * 0.2, tr, [[0.0, 5.45, 4.35], [4.8, 5.25, 4.25]], equipo, "banda")
	l.torno(cadera + arriba * 4.9, tr, [[0.0, 5.3, 4.2], [0.9, 5.2, 4.1]], cuero, "cinto")
	_capa(l, e, equipo, 11.0, 0.0, 4.8)
	l.torno(e["cuello"] - arriba * 3.0, tr, [[0.0, 4.4, 3.8], [3.0, 4.2, 3.6]], equipo, "banda")

	# Zurrón de piedras cruzado al pecho.
	var bolsa: Vector3 = cadera - diestra * lado * 4.6 - arriba * 1.2
	l.capsula(e["cuello"] - arriba * 1.2 + diestra * lado * 3.6, bolsa + arriba * 1.0, 0.95, 0.95, cuero, "tunica")
	l.elipsoide(bolsa + tr.y * 1.0, ejes(2.5, 2.5, 3.3), cuero, "tunica")
	l.elipsoide(bolsa + tr.y * 2.8 + arriba * 2.6, ejes(1.3, 1.3, 1.3), _m(l, "hierro"), "tunica")

	# Cabeza: pelo suelto, cinta del color del jugador y gorro de piel de oso echado atrás.
	var cab: Vector3 = _cara(l, e, piel)
	_pelo(l, cab, pelo, 3.6)
	for s: int in [1, -1]:
		l.capsula(cab + diestra * 3.4 * s + ARRIBA * 0.8, cab + diestra * 3.5 * s - ARRIBA * 2.8, 1.2, 0.9, pelo, "pelo")
	l.elipsoide(cab + ARRIBA * 3.6 - frente * 1.0, ejes(3.8, 3.7, 2.5), gorro, "gorro")
	l.torno(cab + ARRIBA * 1.6, ejes(1, 1, 1), [[0.0, 3.95, 3.85], [2.6, 4.0, 3.9]], equipo, "banda")
	l.capsula(cab + ARRIBA * 2.4 - frente * 3.6 - diestra * 1.0, cab - ARRIBA * 4.2 - frente * 4.6 - diestra * 1.8, 1.25, 0.8, equipo, "banda")
	l.capsula(cab + ARRIBA * 5.8 - frente * 1.6, cab + ARRIBA * 7.0 - frente * 3.4, 0.8, 0.45, hueso, "gorro")

	if not _busto:
		_honda(l, e, c, cuero)


## Cuerda de varios tramos desde `ini`; la combadura `caida` la hace colgar.
func _cuerda(l: Lienzo, mat: int, ini: Vector3, fin: Vector3, caida: float) -> void:
	var prev: Vector3 = ini
	for k: int in range(1, 4):
		var t: float = k / 3.0
		var p: Vector3 = ini.lerp(fin, t) - ARRIBA * (caida * sin(PI * t))
		l.capsula(prev, p, 0.5, 0.5, mat, "honda")
		prev = p


## Honda: cuerda desde la mano hasta una bolsa de cuero con la piedra. En el giro dibuja el círculo que recorre.
func _honda(l: Lienzo, e: Dictionary, c: Dictionary, cuero: int) -> void:
	var cuerda: int = _m(l, "cuero", Callable(), true)
	var piedra: int = _m(l, "hierro")
	var dir: Vector3 = c["arma"]
	var mano: Vector3 = e["brazo"][c["lado"]][2]
	var ataque: bool = c["anim"] == "attack"
	var i: int = c["i"] if ataque else -1
	var fin: Vector3 = mano + dir * (13.0 if ataque else 9.5)
	if i == 3:
		fin = mano + dir * 10.5
	var caida: float = 2.6 if i != 3 else 1.0
	if i == 1:
		var radio: float = 9.0
		var centro: Vector3 = mano
		var previo: Vector3 = centro + diestra * radio
		for k: int in range(1, 9):
			var t: float = k / 12.0 * TAU
			var p: Vector3 = centro + (diestra * cos(t) + frente * sin(t)) * radio
			l.capsula(previo, p, 0.5, 0.5, cuerda, "honda")
			previo = p
		fin = previo
		l.capsula(mano, centro + diestra * radio * 0.35 + frente * radio * 0.2, 0.5, 0.5, cuerda, "honda")
		l.capsula(mano, fin, 0.5, 0.5, cuerda, "honda")
	else:
		_cuerda(l, cuerda, mano, fin, caida)
	var lateral: Vector3 = dir.cross(ARRIBA).normalized()
	if lateral.length() < 0.2:
		lateral = diestra
	var eje: Vector3 = dir if i != 1 else (fin - mano).normalized()
	l.elipsoide(fin, Basis(eje * 2.4, lateral * 2.0, eje.cross(lateral).normalized() * 1.5), cuero, "honda")
	if i != 3:
		l.elipsoide(fin + eje * 0.4, ejes(1.4, 1.4, 1.4), piedra, "honda")
