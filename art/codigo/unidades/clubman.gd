extends "res://art/codigo/lib/figura_antigua.gd"
## Garrotero (edad 1): hombre de las cavernas con una piel de animal al hombro y otra de taparrabos, el pecho al aire con
## un collar de colmillos, una cinta del color del jugador cruzada al pecho y en la frente, pelo revuelto, pies
## envueltos en tiras de cuero y un garrote de madera con nudos. Ataca con un mazazo desde arriba.

const PIEZAS := {"cara": 5, "pelo": 8, "torso": 20, "pelaje": 12, "banda": 6, "garrote": 14}
## Mazazo: por fotograma [ángulo y codo de la mano del garrote, ángulo y codo de la otra, inclinación del tronco, dirección
## del garrote en el cuerpo (derecha, frente, arriba)].
const MAZAZO := [
	[1.70, 0.30, 1.50, 0.60, -0.08, Vector3(0.70, -0.50, 0.20)],
	[1.60, 0.30, 1.30, 0.70, 0.04, Vector3(-0.40, 0.80, 0.20)],
	[1.20, 0.30, 0.90, 0.80, 0.14, Vector3(-0.30, 0.85, -0.35)],
	[0.80, 0.60, 0.70, 0.80, 0.10, Vector3(-0.20, 0.65, -0.65)],
]


func id() -> String:
	return "clubman"


func piezas() -> Dictionary:
	return PIEZAS


func _dir_reposo() -> Vector3:
	return Vector3(0.10, 0.42, 0.90)


func _brazos(e: Dictionary, c: Dictionary) -> void:
	var balanceo: float = sin(TAU * c["fase"]) * 0.16 if c["anim"] == "walk" else 0.0
	e["brazo"][c["lado"]] = brazo(e, c["lado"], 0.55 - balanceo, 0.95, 0.30)
	if c["anim"] != "walk":
		e["brazo"][-c["lado"]] = brazo(e, -c["lado"], 0.10, 0.35, 0.40)


func _ataque(i: int, c: Dictionary) -> Dictionary:
	var f: Array = MAZAZO[i]
	var lado: int = c["lado"]
	var e: Dictionary = _postura(lado, f[4], 0.50, 0.40)
	e["brazo"][lado] = brazo(e, lado, f[0], f[1], 0.12)
	e["brazo"][-lado] = brazo(e, -lado, f[2], f[3], 0.20)
	c["arma"] = _mundo(Vector3(f[5].x * lado, f[5].y, f[5].z))
	return e


func _vestir(l: Lienzo, e: Dictionary, c: Dictionary) -> void:
	var equipo: int = _equipo(l, Tex.tela(0.10))
	var cuero: int = _m(l, "cuero", Tex.cuero())
	var tiras: int = _m(l, "cuero", Tex.tiras(2.0, 0.35))
	var piel: int = _m(l, "piel")
	var manto: int = _m(l, "oso", Tex.pelaje(0.5))
	var falda: int = _m(l, "pelaje", Tex.manchas())
	var pelo: int = _m(l, "pelo", Tex.pelaje(0.5))
	var hueso: int = _m(l, "hueso")
	var madera: int = _m(l, "roble", Tex.veta())
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tr: Basis = _tronco(e)
	var lado: int = c["lado"]

	_piernas(l, e, piel, piel, piel, 2.8)
	for s: int in [1, -1]:
		var p: Array = e["pierna"][s]
		l.capsula(p[1] + (p[2] - p[1]) * 0.35, p[2] + (p[1] - p[2]) * 0.10, 2.3, 2.0, tiras, "envoltura")
		l.capsula(p[2], p[3], 2.1, 1.7, tiras, "pie")
	_brazos_ropa(l, e, piel, tiras, piel, 2.4)

	# Pecho al aire, taparrabos de piel con el borde desflecado y cinturón de cuero con un colmillo.
	l.torno(cadera - arriba * 0.6, tr, [[0.0, 5.0, 4.0], [4.0, 4.6, 3.6], [8.0, 5.0, 3.8], [12.6, 5.6, 3.9],
		[16.2, 5.1, 3.4], [17.8, 3.0, 2.6]], piel, "torso")
	l.torno(cadera - arriba * 5.2, tr, [[0.0, 5.8, 4.6], [3.0, 5.4, 4.2], [5.2, 5.2, 4.0]], falda, "pelaje")
	l.torno(cadera - arriba * 0.6, tr, [[0.0, 5.6, 4.5], [5.0, 5.5, 4.4]], equipo, "banda")
	l.torno(cadera + arriba * 3.8, tr, [[0.0, 5.4, 4.2], [0.9, 5.3, 4.1]], cuero, "cinto")
	l.elipsoide(cadera + arriba * 1.6 + tr.y * 4.5, ejes(0.7, 0.8, 1.8), hueso, "cinto")
	# Dos faldones de tela del color del jugador cuelgan de la faja por delante y por detrás.
	var lado_f: Vector3 = tr.x * lado * 2.8
	l.cara([cadera + arriba * 3.0 + tr.y * 4.6 + lado_f - tr.x * 1.6, cadera + arriba * 3.0 + tr.y * 4.6 + lado_f + tr.x * 1.6,
		cadera - arriba * 4.6 + tr.y * 5.0 + lado_f + tr.x * 1.2, cadera - arriba * 4.6 + tr.y * 5.0 + lado_f - tr.x * 1.2],
		equipo, "banda")
	l.cara([cadera + arriba * 3.0 - tr.y * 4.2 - tr.x * 2.8, cadera + arriba * 3.0 - tr.y * 4.2 + tr.x * 2.8,
		cadera - arriba * 6.4 - tr.y * 4.6 + tr.x * 2.2, cadera - arriba * 6.4 - tr.y * 4.6 - tr.x * 2.2], equipo, "banda")

	# Piel al hombro del lado libre y cinta del color del jugador cruzada al pecho.
	var hombro: Vector3 = e["brazo"][-lado][0]
	l.elipsoide(hombro + arriba * 0.8, ejes(3.9, 3.6, 3.3), manto, "pelaje")
	l.capsula(hombro + arriba * 0.5, hombro - arriba * 8.0 - tr.y * 0.8, 3.1, 2.4, manto, "pelaje")
	l.capsula(e["cuello"] - arriba * 1.0 + diestra * lado * 3.5 + tr.y * 2.2,
		cadera + arriba * 2.0 - diestra * lado * 3.6 + tr.y * 3.6, 1.9, 1.9, equipo, "banda")

	# Cabeza: pelo revuelto, cinta del color del jugador y collar de colmillos.
	var cab: Vector3 = _cara(l, e, piel)
	_pelo(l, cab, pelo, 3.2)
	l.torno(cab + ARRIBA * 1.6, ejes(1, 1, 1), [[0.0, 3.9, 3.8], [2.2, 3.9, 3.8]], equipo, "banda")
	for k: int in 4:
		var a: float = -0.9 + 0.6 * float(k)
		l.capsula(cab + ARRIBA * 4.2 + diestra * a * 1.6 - frente * 1.2, cab + ARRIBA * 6.4 + diestra * a * 2.4 - frente * 1.6,
			1.2, 0.3, pelo, "pelo")
	l.torno(e["cuello"] - arriba * 1.6, tr, [[0.0, 3.4, 3.0], [0.9, 3.5, 3.1]], cuero, "collar")
	for k: int in 3:
		var a: float = -1.0 + float(k)
		l.capsula(e["cuello"] - arriba * 1.8 + tr.x * a * 1.4 + tr.y * 2.6, e["cuello"] - arriba * 3.6 + tr.x * a * 1.1 + tr.y * 3.0,
			0.9, 0.3, hueso, "collar")

	if not _busto:
		_garrote(l, e, c, madera, cuero)


## Garrote: mango fino con cinta de cuero y cabeza gruesa con nudos.
func _garrote(l: Lienzo, e: Dictionary, c: Dictionary, madera: int, cuero: int) -> void:
	var dir: Vector3 = c["arma"]
	var mano: Vector3 = e["brazo"][c["lado"]][2]
	var pie: Vector3
	if c["suelta"]:
		pie = Vector3(mano.x, mano.y, 1.6) - Vector3(dir.x, dir.y, 0.0) * 9.0
	else:
		pie = mano - dir * 5.0
	var cabeza: Vector3 = pie + dir * 22.0
	var lateral: Vector3 = dir.cross(ARRIBA).normalized()
	if lateral.length() < 0.2:
		lateral = diestra
	var otro: Vector3 = dir.cross(lateral).normalized()
	l.capsula(pie, pie + dir * 11.0, 1.3, 1.6, madera, "garrote")
	l.capsula(pie + dir * 11.0, cabeza, 1.6, 3.5, madera, "garrote")
	l.elipsoide(cabeza, Basis(dir * 3.4, lateral * 3.5, otro * 3.5), madera, "garrote")
	for n: int in 5:
		var a: float = TAU * float(n) / 5.0 + 0.6
		var fuera: Vector3 = lateral * cos(a) + otro * sin(a)
		l.elipsoide(cabeza - dir * (0.5 + float(n % 3) * 2.6) + fuera * 3.4, ejes(1.1, 1.1, 1.1), madera, "garrote")
	l.capsula(pie + dir * 2.5, pie + dir * 6.5, 1.7, 1.7, cuero, "garrote")
