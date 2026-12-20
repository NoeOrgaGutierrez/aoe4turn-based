extends "res://art/codigo/lib/figura_antigua.gd"
## Lancero (edad 2, bronce): casco de bronce con carrilleras y cresta del color del jugador, túnica de su color sobre una
## falda de tiras de cuero, calzas de lana con grebas de bronce, brazales de cuero y una lanza de asta de madera con
## punta de hoja de bronce y banderín. Quieto y andando lleva la lanza en vertical; ataca con una estocada.

const PIEZAS := {"casco": 14, "cara": 5, "tunica": 20, "manga": 6, "calza": 10, "cinto": 4, "asta": 18, "punta": 6}
## Estocada: por fotograma [ángulo y codo de la mano de atrás, ángulo y codo de la de delante, inclinación del tronco,
## cuánto se adelanta la lanza (px)]. La de atrás sostiene el cabo; la de delante guía el asta.
const ESTOCADA := [
	[0.80, 1.20, 1.10, 0.70, -0.10, -9.0],
	[1.20, 0.60, 1.30, 0.25, 0.22, -5.0],
	[1.30, 0.30, 1.42, 0.10, 0.30, -3.0],
	[1.00, 0.90, 1.20, 0.50, 0.10, -6.0],
]


func id() -> String:
	return "spearman"


func piezas() -> Dictionary:
	return PIEZAS


func _brazos(e: Dictionary, c: Dictionary) -> void:
	var ang: float = 0.50 - (sin(TAU * c["fase"]) * 0.18 if c["anim"] == "walk" else 0.0)
	e["brazo"][c["lado"]] = brazo(e, c["lado"], ang, 0.75, 0.55)


func _ataque(i: int, c: Dictionary) -> Dictionary:
	var f: Array = ESTOCADA[i]
	var lado: int = c["lado"]
	var e: Dictionary = _postura(lado, f[4])
	e["brazo"][lado] = brazo(e, lado, f[0], f[1], 0.10)
	e["brazo"][-lado] = brazo(e, -lado, f[2], f[3], 0.30)
	c["arma"] = (frente * cos(0.05) + ARRIBA * sin(0.05)).normalized()
	c["adel"] = f[5]
	return e


func _vestir(l: Lienzo, e: Dictionary, c: Dictionary) -> void:
	var equipo: int = _equipo(l, Tex.tela(0.10))
	var tunica: int = _tunica(l, equipo)
	var cuero: int = _m(l, "cuero", Tex.cuero())
	var falda: int = _m(l, "cuero", Tex.tiras(2.0))
	var lana: int = _m(l, "lana", Tex.tela())
	var lino: int = _m(l, "lino", Tex.tela())
	var piel: int = _m(l, "piel")
	var bronce: int = _casco(l, _m(l, "bronce"))
	var madera: int = _m(l, "madera", Callable(), true)
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tr: Basis = _tronco(e)

	_piernas(l, e, lana, lana, cuero)
	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		l.capsula(p[1] + (p[2] - p[1]) * 0.30, p[1] + (p[2] - p[1]) * 0.72, 2.3, 2.1, bronce, "greba")
		l.capsula(p[2], p[2] + (p[1] - p[2]) * 0.34, 2.0, 2.15, cuero, "pie")
	_brazos_ropa(l, e, lino, cuero, piel)

	l.torno(cadera - arriba * 5.8, tr, [[0.0, 6.0, 5.0], [3.8, 5.5, 4.5], [5.8, 5.2, 4.2]], falda, "falda")
	l.torno(cadera - arriba * 0.6, tr, [[0.0, 5.2, 4.1], [4.0, 4.6, 3.6], [8.0, 4.9, 3.7], [12.6, 5.4, 3.7],
		[16.2, 4.9, 3.2], [17.8, 3.0, 2.6]], tunica, "tunica")
	l.torno(cadera + arriba * 0.5, tr, [[0.0, 5.3, 4.2], [1.5, 5.2, 4.1]], cuero, "cinto")
	l.elipsoide(cadera + arriba * 1.3 + tr.y * 4.1, ejes(1.0, 0.5, 1.0), bronce, "cinto")
	# Correaje cruzado sobre el pecho.
	l.capsula(e["cuello"] - arriba * 0.8 + diestra * 3.6, cadera + arriba * 2.6 - diestra * 3.4 + tr.y * 3.2, 0.9, 0.9,
		cuero, "cinto")
	_detalle_equipo(l, e, equipo)

	# Cabeza: casco de bronce con carrilleras y cresta de equipo; la cara asoma por delante.
	var cab: Vector3 = _cara(l, e, piel)
	l.elipsoide(cab + ARRIBA * 3.0 - frente * 0.4, ejes(3.9, 3.9, 3.0), bronce, "casco")
	l.torno(cab + ARRIBA * 2.0, ejes(1, 1, 1), [[0.0, 4.0, 3.9], [0.9, 4.0, 3.9]], bronce, "casco")
	for lado: int in [1, -1]:
		l.elipsoide(cab + diestra * 3.3 * lado - ARRIBA * 0.9, ejes(0.9, 1.7, 1.9), bronce, "casco")
	l.capsula(cab + frente * 3.3 + ARRIBA * 2.2, cab + frente * 3.5 + ARRIBA * 0.2, 0.55, 0.55, bronce, "casco")
	l.capsula(cab + frente * 2.4 + ARRIBA * 5.6, cab - frente * 2.4 + ARRIBA * 6.2, 1.1, 1.3, equipo, "cresta")
	l.capsula(cab - frente * 2.4 + ARRIBA * 6.2, cab - frente * 4.6 + ARRIBA * 2.6, 1.3, 0.9, equipo, "cresta")

	if not _busto:
		_lanza(l, e, c, madera, bronce, equipo)


func _detalle_equipo(_l: Lienzo, _e: Dictionary, _equipo: int) -> void:
	pass


func _tunica(l: Lienzo, equipo: int) -> int:
	return equipo


func _casco(_l: Lienzo, bronce: int) -> int:
	return bronce


## Lanza: asta de madera con punta de hoja de bronce y banderín del color del jugador.
func _lanza(l: Lienzo, e: Dictionary, c: Dictionary, madera: int, bronce: int, equipo: int) -> void:
	var largo: float = 30.0
	if c["anim"] == "idle" or c["anim"] == "walk":
		largo = 52.0
	elif c["anim"] == "vista":
		largo = 40.0
	elif c["anim"] == "attack":
		largo = 30.0
	var dir: Vector3 = c["arma"]
	var mano: Vector3 = e["brazo"][c["lado"]][2]
	var pie: Vector3
	if c["suelta"]:
		pie = Vector3(mano.x, mano.y, 1.2) - Vector3(dir.x, dir.y, 0.0) * 12.0 # en el suelo, junto al cuerpo
	elif c["anim"] == "attack":
		pie = mano - dir * 20.0 + dir * c["adel"] # el cabo queda tras la mano de atrás
	else:
		pie = l.encajar(Vector3(mano.x, mano.y, 0.6))
	var punta: Vector3 = pie + dir * largo
	l.capsula(pie, punta, 1.05, 1.05, madera, "asta")
	l.capsula(punta - dir * 1.0, punta + dir * 3.0, 1.0, 1.9, bronce, "punta")
	l.capsula(punta + dir * 3.0, punta + dir * 9.5, 1.9, 0.25, bronce, "punta")
	var lado_b: Vector3 = (-frente) if absf(dir.z) > 0.9 else diestra
	l.cara([punta - dir * 3.0, punta - dir * 5.0 + lado_b * 7.0, punta - dir * 10.0 + lado_b * 2.0], equipo, "banderin")
