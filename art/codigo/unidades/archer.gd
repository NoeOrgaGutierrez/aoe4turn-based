extends "res://art/codigo/lib/figura_antigua.gd"
## Arquero (edad 2, cuero y bronce): capucha verde con pluma sobre un esclavina, túnica del color del jugador con cinto
## de cuero y hebilla de bronce, bandolera, muñequeras de cuero, calzas pardas y botas, carcaj a la espalda con astiles
## emplumados y un arco largo de madera con cuerda de lino. Quieto y andando lo lleva a un lado; ataca tensando,
## soltando y recogiendo, y se ve entero una vez por flecha.

const PIEZAS := {"capucha": 12, "cara": 5, "tunica": 14, "manga": 6, "calza": 10, "cinto": 4, "arco": 10, "carcaj": 6}
## Disparo: por fotograma [ángulo y codo del brazo del arco, ángulo y codo del brazo de la cuerda, separación del codo
## de la cuerda, inclinación del tronco, cuánto se estira la cuerda (px), con flecha].
const DISPARO := [
	[1.45, 0.10, 1.30, -2.50, 0.55, -0.02, 4.0, true],
	[1.52, 0.04, 1.50, -3.35, 0.75, -0.06, 8.5, true],
	[1.52, 0.04, 1.30, -2.30, 0.95, -0.02, 0.0, false],
	[1.20, 0.25, 0.90, 0.60, 0.40, 0.02, 0.0, false],
]
var _alto := 13.0 # semialtura del arco: más corto en los iconos para que quepa en su casilla


func id() -> String:
	return "archer"


func piezas() -> Dictionary:
	return PIEZAS


func _dir_reposo() -> Vector3:
	return Vector3(0.0, 1.0, 0.0)


func _brazos(e: Dictionary, c: Dictionary) -> void:
	var balanceo: float = sin(TAU * c["fase"]) * 0.16 if c["anim"] == "walk" else 0.0
	e["brazo"][c["lado"]] = brazo(e, c["lado"], 0.45 - balanceo, 0.75, 0.55)


func _ataque(i: int, c: Dictionary) -> Dictionary:
	var f: Array = DISPARO[i]
	var lado: int = c["lado"]
	# Postura de tirador: pies abiertos, pierna de atrás estirada y la de delante algo flexionada.
	var base := {
		1: {"muslo": 0.30 * lado, "rodilla": 0.30 if lado == 1 else 0.06, "brazo": 0.0, "codo": 0.0},
		-1: {"muslo": -0.30 * lado, "rodilla": 0.06 if lado == 1 else 0.30, "brazo": 0.0, "codo": 0.0},
	}
	var e: Dictionary = _montar(base, f[5], 0.0)
	e["brazo"][lado] = brazo(e, lado, f[0], f[1], 0.10)
	e["brazo"][-lado] = brazo(e, -lado, f[2], f[3], f[4])
	c["arma"] = frente
	c["adel"] = f[6]
	c["flecha"] = f[7]
	return e


func _vista(clave: String) -> Lienzo:
	_alto = 10.0
	var l: Lienzo = super._vista(clave)
	_alto = 13.0
	return l


func _vestir(l: Lienzo, e: Dictionary, c: Dictionary) -> void:
	var equipo: int = _equipo(l, Tex.tela(0.10))
	var cuero: int = _m(l, "cuero", Tex.cuero())
	var lana: int = _m(l, "lana", Tex.tela())
	var verde: int = _m(l, "verde", Tex.tela(0.12))
	var bronce: int = _m(l, "bronce")
	var piel: int = _m(l, "piel")
	var lino: int = _m(l, "lino")
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tr: Basis = _tronco(e)
	var lado: int = c["lado"]

	# Carcaj a la espalda con los astiles emplumados asomando sobre el hombro (el emplumado, del color del jugador).
	if not _busto:
		var base: Vector3 = cadera + arriba * 3.0 - frente * 5.0 + diestra * 1.4 * -lado
		var tope: Vector3 = e["cuello"] - frente * 4.4 - diestra * 1.8 * lado
		l.capsula(base, tope, 2.2, 2.1, cuero, "carcaj")
		l.capsula(tope - (tope - base).normalized() * 1.6, tope - (tope - base).normalized() * 0.2, 2.4, 2.4, bronce, "carcaj")
		for k: int in 3:
			var d: Vector3 = diestra * (float(k) - 1.0) * 1.1 + frente * float(k % 2) * 0.7
			l.capsula(tope + d, tope + d + arriba * 4.2, 0.55, 0.55, lino, "carcaj")
			l.capsula(tope + d + arriba * 3.0, tope + d + arriba * 5.4, 1.0, 0.6, equipo, "carcaj")

	# Calzas pardas y botas con el borde doblado.
	_piernas(l, e, lana, lana, cuero, 2.5)
	for s: int in [1, -1]:
		var p: Array = e["pierna"][s]
		var ini: Vector3 = p[1] + (p[2] - p[1]) * 0.34
		l.capsula(ini, p[2] + (p[1] - p[2]) * 0.04, 2.3, 2.0, cuero, "pie")
		l.capsula(p[2], p[3], 2.1, 1.7, cuero, "pie")
		l.elipsoide(ini, ejes(2.7, 2.7, 1.3), cuero, "pie")
	_brazos_ropa(l, e, lino, cuero, piel, 2.1)
	for s: int in [1, -1]:
		var b: Array = e["brazo"][s]
		l.capsula(b[1] + (b[2] - b[1]) * 0.35, b[2] - (b[2] - b[1]) * 0.10, 1.7, 1.55, cuero, "manga")
		l.marca(b[1] + (b[2] - b[1]) * 0.5, RAMPAS["bronce"][3])

	# Túnica corta del color del jugador, cinto con hebilla de bronce, bandolera y esclavina verde.
	l.torno(cadera - arriba * 3.8, tr, [[0.0, 5.7, 4.6], [2.6, 5.3, 4.3], [4.0, 5.0, 4.0]], equipo, "tunica")
	l.torno(cadera - arriba * 0.6, tr, [[0.0, 5.0, 4.0], [4.0, 4.5, 3.5], [8.0, 4.7, 3.6], [12.6, 5.1, 3.6],
		[16.2, 4.7, 3.1], [17.8, 3.0, 2.6]], equipo, "tunica")
	l.torno(cadera + arriba * 0.6, tr, [[0.0, 5.2, 4.2], [1.3, 5.1, 4.1]], cuero, "cinto")
	l.elipsoide(cadera + arriba * 1.2 + tr.y * 4.2, ejes(1.5, 0.9, 1.4), bronce, "cinto")
	l.capsula(e["cuello"] - arriba * 1.6 + diestra * lado * 3.4 + tr.y * 2.8,
		cadera + arriba * 1.4 - diestra * lado * 3.6 + tr.y * 3.2, 0.9, 0.9, cuero, "cinto")
	l.torno(e["cuello"] - arriba * 2.0, tr, [[0.0, 4.7, 3.8], [1.8, 4.1, 3.4]], verde, "capucha")

	# Cabeza: capucha verde echada atrás con la cara asomando, la punta cae por detrás y una pluma del color del jugador.
	var cab: Vector3 = _cara(l, e, piel)
	l.elipsoide(cab + ARRIBA * 2.6 - frente * 1.7, ejes(4.3, 4.4, 3.5), verde, "capucha")
	for s: int in [1, -1]:
		l.elipsoide(cab + diestra * 3.5 * s - frente * 0.6 - ARRIBA * 0.2, ejes(1.3, 2.6, 3.5), verde, "capucha")
	l.capsula(cab - frente * 3.2 + ARRIBA * 3.4, cab - frente * 6.2 + ARRIBA * 1.0, 1.9, 1.0, verde, "capucha")
	l.capsula(cab - frente * 6.0 + ARRIBA * 1.2, cab - frente * 7.4 - ARRIBA * 1.4, 1.0, 0.6, verde, "capucha")
	l.capsula(cab + diestra * 2.6 * lado - frente * 1.2 + ARRIBA * 4.0, cab + diestra * 3.4 * lado - frente * 4.4 + ARRIBA * 7.0,
		0.9, 0.6, equipo, "capucha")

	if not _busto:
		_arco(l, e, c, cuero, lino, bronce)


## Arco largo: madera curvada hacia delante, agarrado por el centro, con la cuerda y, al tensar, la flecha puesta.
func _arco(l: Lienzo, e: Dictionary, c: Dictionary, cuero: int, lino: int, bronce: int) -> void:
	var madera: int = _m(l, "madera", Tex.veta(), true)
	var cuerda: int = _m(l, "lino", Callable(), true)
	var acero: int = _m(l, "hierro")
	var lado: int = c["lado"]
	var mano: Vector3 = e["brazo"][lado][2]
	var tira: float = c["adel"] if c["anim"] == "attack" else 0.0
	var eje := ARRIBA
	var vientre: Vector3 = (frente + diestra * float(lado) * 0.8).normalized() * 3.4
	var agarre: Vector3
	var tumbado: bool = c["suelta"] and c["i"] >= 3
	if tumbado:
		eje = diestra
		agarre = Vector3(mano.x, mano.y, 1.2) + diestra * float(lado) * 1.0
		vientre = frente * -1.6
	else:
		var rot: Basis = c["rot"]
		eje = rot * ARRIBA
		vientre = rot * vientre
		agarre = l.encajar(Vector3(mano.x, mano.y, maxf(mano.z, _alto + 2.0)))
	var punta_a: Vector3 = agarre + eje * _alto - vientre * 0.4
	var punta_b: Vector3 = agarre - eje * _alto - vientre * 0.4
	var medio_a: Vector3 = agarre + eje * (_alto * 0.5) + vientre
	var medio_b: Vector3 = agarre - eje * (_alto * 0.5) + vientre
	l.capsula(agarre, medio_a, 1.3, 1.1, madera, "arco")
	l.capsula(agarre, medio_b, 1.3, 1.1, madera, "arco")
	l.capsula(medio_a, punta_a, 1.1, 0.8, madera, "arco")
	l.capsula(medio_b, punta_b, 1.1, 0.8, madera, "arco")
	l.capsula(agarre + eje * 1.6, agarre - eje * 1.6, 1.7, 1.7, cuero, "arco")
	if tira > 0.0 and not c["suelta"]:
		var atras: Vector3 = e["brazo"][-lado][2]
		var nudo: Vector3 = (punta_a + punta_b) * 0.5 - frente * tira
		nudo = nudo.lerp(atras, 0.5)
		l.capsula(punta_a, nudo, 0.45, 0.45, cuerda, "cuerda")
		l.capsula(nudo, punta_b, 0.45, 0.45, cuerda, "cuerda")
		if c["flecha"]:
			var punta: Vector3 = agarre + frente * 5.0
			l.capsula(nudo, punta, 0.6, 0.6, madera, "flecha")
			l.capsula(punta, punta + frente * 3.0, 1.0, 0.25, acero, "flecha")
			l.capsula(nudo, nudo + (punta - nudo).normalized() * 2.4, 0.9, 0.9, lino, "flecha")
	else:
		l.capsula(punta_a, punta_b, 0.45, 0.45, cuerda, "cuerda")
	if not c["suelta"]:
		l.capsula(punta_a, punta_a + eje * 0.6, 0.9, 0.9, bronce, "arco")
		l.capsula(punta_b, punta_b - eje * 0.6, 0.9, 0.9, bronce, "arco")
