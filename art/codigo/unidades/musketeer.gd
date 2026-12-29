extends "res://art/codigo/lib/tirador.gd"
## Mosquetero (edad 4, pólvora): casaca del color del jugador con bandoleras blancas cruzadas, calzón claro, tricornio
## oscuro y peluca empolvada, y un mosquete largo de cañón de hierro y caja de madera. Al disparar: fogonazo y humo.

const PIEZAS := {"sombrero": 14, "cara": 5, "casaca": 24, "manga": 8, "pantalon": 10, "bandolera": 4, "culata": 6,
	"canon": 8}
const CLARA := [Color8(122, 112, 96), Color8(168, 158, 138), Color8(214, 206, 186)]


func _id() -> String:
	return "musketeer"


func _piezas() -> Dictionary:
	return PIEZAS


func _largo() -> float:
	return 38.0


func _agarre() -> Array:
	return [7.0, 13.0, 24.0]


func _materiales(l: Lienzo) -> Dictionary:
	var equipo: int = l.material(AZUL) if _fijo else l.material_equipo()
	return {
		"equipo": equipo, "manga": equipo,
		"piel": l.material(PIEL),
		"bruno": l.material(BRUNO),
		"madera": l.material(BRUNO, false, true),
		"oscuro": l.material(OSCURO),
		"hierro": l.material(HIERRO, false, false, func(_uv: Vector2) -> float: return -0.28),
		"clara": l.material(CLARA),
		"pantalon": l.material(CLARA),
		"bota": l.material(OSCURO),
	}


func _pose(nombre: String, e: Dictionary) -> Dictionary:
	match nombre:
		"apunta":
			return {"c": Vector3(3.4, 2.2, 10.8), "d": Vector3(0.0, 1.0, 0.10).normalized(), "manos": 2}
		"marcha":
			# Mosquete al hombro: la culata en la mano a la altura de la cintura y el cañón apoyado atrás.
			return {"c": Vector3(6.4, 4.0, -2.4), "d": Vector3(0.04, -0.34, 0.94).normalized(), "manos": 1}
	# Pie firme: la culata en el suelo junto al pie y la mano arriba.
	var suelo: float = -(e["cadera"] as Vector3).z + 0.7
	return {"c": Vector3(6.6, 3.6, suelo), "d": Vector3(0.0, -0.03, 1.0).normalized(), "manos": 1,
		"agarre": [25.0, 0.0, 0.0]}


## Punto del marco del torso (desde la cadera).
func _t(e: Dictionary, tronco: Basis, a: float, b: float, c: float) -> Vector3:
	return (e["cadera"] as Vector3) + tronco * Vector3(a, b, c)


func _cuerpo(l: Lienzo, e: Dictionary, m: Dictionary, tronco: Basis) -> void:
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	# Casaca con faldones hasta medio muslo y cinturón.
	l.torno(cadera - arriba * 0.6, tronco, [[-3.9, 6.2, 4.8], [0.0, 5.3, 4.2], [7.0, 4.9, 3.7], [11.6, 5.2, 3.6],
		[17.4, 4.7, 3.1]], m["equipo"], "casaca")
	l.torno(cadera + arriba * 0.9, tronco, [[0.0, 5.4, 4.3], [1.4, 5.3, 4.2]], m["bruno"], "cinto")
	# Bandoleras blancas cruzadas sobre el pecho.
	for lado: int in [1, -1]:
		var hombro: Vector3 = _t(e, tronco, -3.4 * lado, 2.3, 12.4)
		var medio: Vector3 = _t(e, tronco, 0.0, 3.9, 7.4)
		var cadera_o: Vector3 = _t(e, tronco, 3.5 * lado, 2.9, 1.8)
		l.capsula(hombro, medio, 0.8, 0.8, m["clara"], "bandolera")
		l.capsula(medio, cadera_o, 0.8, 0.8, m["clara"], "bandolera")
		# Puños claros en las mangas.
		var b: Array = e["brazo"][lado]
		l.capsula(b[2] - ((b[2] as Vector3) - (b[1] as Vector3)).normalized() * 1.6, b[2], 1.9, 1.7, m["clara"], "puno")
	# Botones de latón.
	if frente.y > 0.1:
		for k in 3:
			l.marca(_t(e, tronco, 0.0, 4.0, 5.0 + 2.3 * k), HIERRO[3])


func _cabeza(l: Lienzo, e: Dictionary, m: Dictionary) -> void:
	var c: Vector3 = e["cabeza"]
	if _busto:
		c += ARRIBA * 2.4 + frente * 0.8
	l.elipsoide(c + frente * 1.7 - ARRIBA * 1.2, ejes(2.9, 2.7, 3.0), m["piel"], "cara")
	# Peluca empolvada: rollos a los lados y coleta atada detrás.
	for lado: int in [1, -1]:
		l.elipsoide(c + diestra * 3.0 * lado - frente * 0.3 - ARRIBA * 1.0, ejes(1.5, 2.2, 1.8), m["clara"], "peluca")
	l.capsula(c - frente * 3.2 - ARRIBA * 0.2, c - frente * 3.8 - ARRIBA * 4.8, 1.2, 0.9, m["clara"], "peluca")
	# Tricornio: ala ancha, copa baja y tres picos.
	l.elipsoide(c - frente * 0.2 + ARRIBA * 2.6, ejes(5.6, 5.4, 1.2), m["oscuro"], "sombrero")
	l.elipsoide(c - frente * 0.2 + ARRIBA * 3.9, ejes(3.6, 3.6, 2.3), m["oscuro"], "sombrero")
	l.elipsoide(c + frente * 5.0 + ARRIBA * 3.0, ejes(2.0, 1.6, 1.4), m["oscuro"], "sombrero")
	for lado: int in [1, -1]:
		l.elipsoide(c + diestra * 4.9 * lado - frente * 2.2 + ARRIBA * 3.2, ejes(1.7, 2.0, 1.3), m["oscuro"], "sombrero")
	if frente.y > 0.1:
		var ojo: Vector3 = c + frente * (3.4 if _busto else 4.2) - ARRIBA * 1.2
		for lado: int in [1, -1]:
			l.marca(ojo + diestra * 1.7 * lado, Lienzo.CONTORNO)


func _arma(l: Lienzo, m: Dictionary, culata: Vector3, dir: Vector3) -> void:
	var largo: float = _largo()
	var arriba: Vector3 = ARRIBA - dir * dir.z
	arriba = (-frente if arriba.length() < 0.3 else arriba.normalized())
	# Caja de madera: culata ancha y empuñadura, y el guardamanos bajo el cañón.
	l.capsula(culata, culata + dir * largo * 0.30, 2.1, 1.4, m["madera"], "culata")
	l.capsula(culata + dir * largo * 0.30, culata + dir * largo * 0.64, 1.3, 1.15, m["madera"], "caja")
	# Cañón de hierro, con la llave (disparador) al lado.
	var base: Vector3 = culata + dir * largo * 0.28 + arriba * 0.9
	l.capsula(base, culata + dir * largo + arriba * 0.5, 1.3, 1.15, m["hierro"], "canon")
	l.elipsoide(culata + dir * largo * 0.27 + diestra * 1.3 + arriba * 0.4, ejes(0.9, 0.9, 0.9), m["hierro"], "llave")
	for f: float in [0.55, 0.85]:
		var p: Vector3 = culata + dir * largo * f + arriba * 0.5
		l.capsula(p, p + dir * 1.0, 1.5, 1.5, m["hierro"], "anillo")
