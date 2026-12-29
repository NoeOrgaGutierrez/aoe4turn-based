extends "res://art/codigo/lib/tirador.gd"
## Fusilero (edad 5, pólvora moderna): guerrera del color del jugador, pantalón gris azulado, quepis oscuro con visera,
## correaje claro con cartuchera en la cadera y un fusil de cerrojo con bayoneta calada. Al disparar: fogonazo y humo.

const PIEZAS := {"quepis": 10, "cara": 5, "guerrera": 24, "manga": 8, "pantalon": 10, "cartuchera": 4, "culata": 6,
	"canon": 8}
const AZULADO := [Color8(70, 84, 112), Color8(104, 120, 150), Color8(144, 160, 186)]


func _id() -> String:
	return "rifleman"


func _piezas() -> Dictionary:
	return PIEZAS


func _largo() -> float:
	return 34.0


func _agarre() -> Array:
	return [8.0, 14.0, 24.0]


func _fogonazo() -> Vector2:
	return Vector2(10.0, 3.4)


func _materiales(l: Lienzo) -> Dictionary:
	var equipo: int = l.material(AZUL) if _fijo else l.material_equipo()
	return {
		"equipo": equipo, "manga": equipo,
		"piel": l.material(PIEL),
		"bruno": l.material(BRUNO),
		"madera": l.material(BRUNO, false, true),
		"oscuro": l.material(OSCURO),
		"acero": l.material(HIERRO, false, false, func(_uv: Vector2) -> float: return -0.28),
		"hierro": l.material(HIERRO),
		"correaje": l.material(HIERRO, false, false, func(_uv: Vector2) -> float: return 0.3),
		"pantalon": l.material(AZULADO),
		"bota": l.material(OSCURO),
	}


func _pose(nombre: String, e: Dictionary) -> Dictionary:
	match nombre:
		"apunta":
			return {"c": Vector3(3.4, 2.2, 10.8), "d": Vector3(0.0, 1.0, 0.10).normalized(), "manos": 2}
		"marcha":
			# Fusil en vertical delante del pecho, agarrado a dos manos (presentar armas).
			return {"c": Vector3(5.2, 5.0, -6.0), "d": Vector3(-0.02, 0.0, 1.0).normalized(), "manos": 2,
				"agarre": [12.0, 20.0, 24.0]}
	# Descanso: la culata en el suelo junto al pie y la mano en la boca del cañón.
	var suelo: float = -(e["cadera"] as Vector3).z + 0.7
	return {"c": Vector3(6.6, 3.6, suelo), "d": Vector3(0.0, -0.03, 1.0).normalized(), "manos": 1,
		"agarre": [26.0, 0.0, 0.0]}


## Punto del marco del torso (desde la cadera).
func _t(e: Dictionary, tronco: Basis, a: float, b: float, c: float) -> Vector3:
	return (e["cadera"] as Vector3) + tronco * Vector3(a, b, c)


func _cuerpo(l: Lienzo, e: Dictionary, m: Dictionary, tronco: Basis) -> void:
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	# Guerrera hasta medio muslo, con cuello alto y cinturón.
	l.torno(cadera - arriba * 0.6, tronco, [[-3.6, 6.0, 4.6], [0.0, 5.3, 4.2], [7.0, 4.9, 3.7], [11.8, 5.2, 3.6],
		[16.6, 4.4, 3.0], [18.4, 2.8, 2.6]], m["equipo"], "guerrera")
	l.torno(cadera + arriba * 0.9, tronco, [[0.0, 5.4, 4.3], [1.4, 5.3, 4.2]], m["bruno"], "cinto")
	# Correaje claro en diagonal y cartuchera (caja de cuero) en la cadera derecha.
	var hombro: Vector3 = _t(e, tronco, -3.4, 2.3, 12.4)
	var medio: Vector3 = _t(e, tronco, 0.0, 3.9, 7.4)
	var cadera_o: Vector3 = _t(e, tronco, 3.5, 2.9, 1.8)
	l.capsula(hombro, medio, 0.8, 0.8, m["correaje"], "correaje")
	l.capsula(medio, cadera_o, 0.8, 0.8, m["correaje"], "correaje")
	l.elipsoide(_t(e, tronco, 4.4, 3.6, 0.3), ejes(1.7, 1.2, 2.4), m["bruno"], "cartuchera")
	l.elipsoide(_t(e, tronco, -4.4, 3.0, 0.3), ejes(1.3, 1.1, 2.1), m["bruno"], "cartuchera")
	# Botones.
	if frente.y > 0.1:
		for k in 3:
			l.marca(_t(e, tronco, 0.0, 4.1, 6.2 + 2.1 * k), HIERRO[3])
	# Puños de la guerrera, algo más oscuros.
	for lado: int in [1, -1]:
		var b: Array = e["brazo"][lado]
		l.capsula(b[2] - ((b[2] as Vector3) - (b[1] as Vector3)).normalized() * 1.5, b[2], 1.85, 1.7, m["oscuro"], "puno")


func _cabeza(l: Lienzo, e: Dictionary, m: Dictionary) -> void:
	var c: Vector3 = e["cabeza"]
	if _busto:
		c += ARRIBA * 2.4 + frente * 0.8
	l.elipsoide(c + frente * 1.7 - ARRIBA * 1.2, ejes(2.9, 2.7, 3.0), m["piel"], "cara")
	# Patillas y bigote.
	for lado: int in [1, -1]:
		l.elipsoide(c + diestra * 2.8 * lado - frente * 0.4 - ARRIBA * 1.0, ejes(0.9, 1.6, 1.8), m["bruno"], "pelo")
	l.elipsoide(c - frente * 1.8 - ARRIBA * 0.6, ejes(3.0, 1.6, 2.2), m["bruno"], "pelo")
	# Quepis: copa recta algo inclinada hacia delante y visera corta.
	var eje := Basis(diestra, frente, ARRIBA)
	l.torno(c - ARRIBA * 0.2 - frente * 0.3, eje, [[0.0, 3.3, 3.3], [2.2, 3.4, 3.4], [3.6, 3.3, 3.3], [3.9, 2.5, 2.5]],
		m["pantalon"], "quepis")
	l.elipsoide(c + frente * 3.6 + ARRIBA * 1.4, ejes(2.4, 1.6, 0.6), m["oscuro"], "visera")
	l.torno(c - ARRIBA * 0.2 - frente * 0.3, eje, [[0.0, 3.4, 3.4], [1.1, 3.5, 3.5]], m["equipo"], "quepis")
	if frente.y > 0.1:
		var ojo: Vector3 = c + frente * (3.4 if _busto else 4.2) - ARRIBA * 1.4
		for lado: int in [1, -1]:
			l.marca(ojo + diestra * 1.7 * lado, Lienzo.CONTORNO)


func _arma(l: Lienzo, m: Dictionary, culata: Vector3, dir: Vector3) -> void:
	var largo: float = _largo()
	var arriba: Vector3 = ARRIBA - dir * dir.z
	arriba = (-frente if arriba.length() < 0.3 else arriba.normalized())
	# Caja de madera con culata ancha y guardamanos, cañón de acero y cerrojo con su palanca.
	l.capsula(culata, culata + dir * largo * 0.32, 2.0, 1.4, m["madera"], "culata")
	l.capsula(culata + dir * largo * 0.32, culata + dir * largo * 0.70, 1.3, 1.2, m["madera"], "caja")
	l.capsula(culata + dir * largo * 0.30 + arriba * 0.9, culata + dir * largo + arriba * 0.6, 1.3, 1.1, m["acero"], "canon")
	var palanca: Vector3 = culata + dir * largo * 0.33 + arriba * 1.2
	l.capsula(palanca, palanca + diestra * 3.0 + arriba * 0.8, 0.55, 0.75, m["hierro"], "cerrojo")
	l.elipsoide(palanca + diestra * 3.2 + arriba * 0.8, ejes(0.9, 0.9, 0.9), m["hierro"], "cerrojo")
	# Anillo de la bayoneta y bayoneta de hoja clara.
	var punta: Vector3 = culata + dir * largo + arriba * 0.6
	l.capsula(punta - dir * 1.5, punta - dir * 0.5, 1.6, 1.6, m["hierro"], "anillo")
	l.capsula(punta, punta + dir * 7.0, 0.8, 0.35, m["correaje"], "bayoneta")
