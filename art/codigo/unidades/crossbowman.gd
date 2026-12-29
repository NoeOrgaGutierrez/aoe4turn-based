extends "res://art/codigo/lib/figura_antigua.gd"
## Ballestero (edad 3, acero): sombrero de acero de ala ancha, jubón acolchado del color del jugador con mangas de lino,
## calzas de lana y botas altas de cuero, carcaj con virotes al cinto y una ballesta de caja de roble con arco de acero.
## Quieto y andando la lleva ante el pecho con el virote puesto; ataca apuntando, disparando, con el retroceso, y recarga.

const PIEZAS := {"sombrero": 14, "cara": 5, "jubon": 20, "manga": 6, "calza": 10, "ballesta": 10}
## Disparo: por fotograma [ángulo y codo de la mano del gatillo, ángulo y codo de la mano de delante, inclinación del
## tronco, dirección de la ballesta en el cuerpo (derecha, frente, arriba), cuerda tensada (1) o suelta (0), virote (1/0)].
const DISPARO := [
	[1.20, 1.00, 1.10, 0.80, 0.04, Vector3(0.10, 1.00, 0.10), 1.0, 1.0],
	[1.40, 0.85, 1.40, 0.45, 0.10, Vector3(0.00, 1.00, 0.05), 1.0, 1.0],
	[1.40, 0.85, 1.40, 0.45, 0.02, Vector3(0.00, 0.98, 0.14), 0.0, 1.0],
	[0.95, 1.20, 0.80, 1.40, -0.04, Vector3(0.35, 0.80, -0.35), 0.0, 0.0],
]


func id() -> String:
	return "crossbowman"


func piezas() -> Dictionary:
	return PIEZAS


func _dir_reposo() -> Vector3:
	return Vector3(0.35, 0.85, -0.10)


func _brazos(e: Dictionary, c: Dictionary) -> void:
	var balanceo: float = sin(TAU * c["fase"]) * 0.10 if c["anim"] == "walk" else 0.0
	e["brazo"][c["lado"]] = brazo(e, c["lado"], 0.65 - balanceo, 1.00, 0.20)
	e["brazo"][-c["lado"]] = brazo(e, -c["lado"], 0.80 + balanceo, 0.90, 0.12)


func _ataque(i: int, c: Dictionary) -> Dictionary:
	var f: Array = DISPARO[i]
	var lado: int = c["lado"]
	var e: Dictionary = _postura(lado, f[4], 0.45, 0.40)
	e["brazo"][lado] = brazo(e, lado, f[0], f[1], 0.10)
	e["brazo"][-lado] = brazo(e, -lado, f[2], f[3], 0.12)
	c["arma"] = _mundo(Vector3(f[5].x * lado, f[5].y, f[5].z))
	c["adel"] = f[6] + f[7] * 2.0
	return e


func _vestir(l: Lienzo, e: Dictionary, c: Dictionary) -> void:
	var equipo: int = _equipo(l, Tex.acolchado())
	var lino: int = _m(l, "lino", Tex.acolchado(2.4, 3.6))
	var lana: int = _m(l, "lana", Tex.tela())
	var cuero: int = _m(l, "cuero", Tex.cuero())
	var piel: int = _m(l, "piel")
	var acero: int = _m(l, "acero")
	var roble: int = _m(l, "roble", Tex.veta())
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var tr: Basis = _tronco(e)
	var lado: int = c["lado"]

	# Calzas de lana y botas altas de cuero con el borde doblado.
	_piernas(l, e, lana, lana, cuero, 2.6)
	for s: int in [1, -1]:
		var p: Array = e["pierna"][s]
		var ini: Vector3 = p[1] + (p[2] - p[1]) * 0.30
		l.capsula(ini, p[2] + (p[1] - p[2]) * 0.04, 2.4, 2.1, cuero, "pie")
		l.capsula(p[2], p[3], 2.15, 1.75, cuero, "pie")
		l.capsula(ini + (p[1] - ini) * 0.12, ini, 2.7, 2.5, lino, "pie")
	_brazos_ropa(l, e, lino, cuero, piel, 2.3)

	# Jubón acolchado del color del jugador, cinto con carcaj de virotes.
	l.torno(cadera - arriba * 4.6, tr, [[0.0, 6.0, 4.9], [3.6, 5.6, 4.5], [5.4, 5.3, 4.2]], equipo, "jubon")
	l.torno(cadera - arriba * 0.6, tr, [[0.0, 5.3, 4.2], [4.0, 4.7, 3.7], [8.0, 5.0, 3.8], [12.6, 5.5, 3.8],
		[16.2, 5.0, 3.3], [17.8, 3.1, 2.7]], equipo, "jubon")
	l.torno(cadera + arriba * 1.0, tr, [[0.0, 5.5, 4.4], [1.3, 5.4, 4.3]], cuero, "cinto")
	l.torno(e["cuello"] - arriba * 1.4, tr, [[0.0, 4.5, 3.8], [2.8, 4.1, 3.5]], lino, "jubon")
	var base: Vector3 = cadera + diestra * lado * -3.2 - tr.y * 4.2 - arriba * 1.0
	var boca: Vector3 = base + arriba * 8.5 - tr.y * 1.6
	l.capsula(base, boca, 2.1, 2.5, cuero, "carcaj")
	for k: int in 3:
		var a: Vector3 = boca + diestra * (float(k) - 1.0) * 1.1 + tr.y * float(k % 2) * 0.8
		l.capsula(boca, a + arriba * 3.4 - tr.y * 0.6, 0.5, 0.5, lino, "carcaj")

	# Cabeza: sombrero de acero de ala ancha.
	var cab: Vector3 = _cara(l, e, piel)
	l.elipsoide(cab + ARRIBA * 3.4 - frente * 0.2, ejes(3.9, 3.9, 3.2), acero, "sombrero")
	l.torno(cab + ARRIBA * 2.2, ejes(1, 1, 1), [[0.0, 5.2, 5.1], [0.7, 5.1, 5.0], [1.3, 4.0, 3.9]], acero, "sombrero")
	l.torno(cab + ARRIBA * 3.3, ejes(1, 1, 1), [[0.0, 4.1, 4.0], [1.1, 4.0, 3.9]], equipo, "sombrero")
	l.capsula(cab + ARRIBA * 6.3, cab + ARRIBA * 7.5, 0.9, 0.5, acero, "sombrero")

	if not _busto:
		_ballesta(l, e, c, roble, acero, lino, cuero)


## Ballesta: caja de roble con arco de acero, cuerda y virote. El cabo apoya junto al hombro.
func _ballesta(l: Lienzo, e: Dictionary, c: Dictionary, roble: int, acero: int, lino: int, cuero: int) -> void:
	var cuerda: int = _m(l, "lino", Callable(), true)
	var dir: Vector3 = c["arma"]
	var mano: Vector3 = e["brazo"][c["lado"]][2]
	var tensa: bool = true
	var virote: bool = true
	if c["anim"] == "attack":
		tensa = int(c["adel"]) % 2 == 1
		virote = int(c["adel"]) >= 2
	var pie: Vector3
	if c["suelta"]:
		dir = Vector3(dir.x, dir.y, 0.0)
		dir = dir.normalized() if dir.length() > 0.2 else diestra
		pie = Vector3(mano.x, mano.y, 1.8) - dir * 8.0
	else:
		pie = mano - dir * 6.0
	var lateral: Vector3 = dir.cross(ARRIBA).normalized()
	if lateral.length() < 0.2:
		lateral = diestra
	var otro: Vector3 = lateral.cross(dir).normalized()
	var proa: Vector3 = pie + dir * 21.0
	var arco: Vector3 = pie + dir * 17.0
	l.capsula(pie, pie + dir * 8.0, 1.6, 1.9, roble, "ballesta")
	l.capsula(pie + dir * 8.0, proa, 1.9, 1.3, roble, "ballesta")
	l.elipsoide(pie + dir * 1.0 - otro * 1.2, ejes(1.5, 1.5, 2.0), roble, "ballesta")
	l.capsula(arco - lateral * 7.0 - dir * 1.8, arco, 0.85, 1.2, acero, "ballesta")
	l.capsula(arco, arco + lateral * 7.0 - dir * 1.8, 1.2, 0.85, acero, "ballesta")
	l.capsula(proa - dir * 1.0, proa - otro * 2.4 - dir * 1.0, 0.6, 0.6, acero, "ballesta")
	var nuez: Vector3 = pie + dir * (8.0 if tensa else 16.5)
	l.capsula(arco - lateral * 7.0 - dir * 1.8, nuez, 0.5, 0.5, cuerda, "ballesta")
	l.capsula(nuez, arco + lateral * 7.0 - dir * 1.8, 0.5, 0.5, cuerda, "ballesta")
	if virote:
		var vuelo: float = 3.0 if (c["anim"] == "attack" and not tensa) else 0.0
		l.capsula(pie + dir * 8.0 + otro * 1.2, proa + dir * (1.0 + vuelo) + otro * 1.0, 0.6, 0.6, lino, "ballesta")
		l.capsula(proa + dir * (1.0 + vuelo) + otro * 1.0, proa + dir * (3.5 + vuelo) + otro * 1.0, 1.0, 0.5, acero, "ballesta")
