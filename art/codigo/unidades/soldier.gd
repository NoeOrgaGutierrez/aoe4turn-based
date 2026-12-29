extends "res://art/codigo/lib/tirador.gd"
## Soldado (edad 6, era moderna): uniforme de camuflaje verde y arena, casco con banda del color del jugador, chaleco
## táctico con cargadores, mochila y un fusil de asalto negro con cargador curvo. Dispara ráfagas (dos fogonazos).

const PIEZAS := {"casco": 10, "cara": 5, "chaleco": 14, "manga": 8, "pantalon": 10, "culata": 5, "canon": 5}
const CAMO := [Color8(46, 58, 36), Color8(86, 104, 58), Color8(158, 144, 94)]


func _id() -> String:
	return "soldier"


func _piezas() -> Dictionary:
	return PIEZAS


func _largo() -> float:
	return 26.0


func _agarre() -> Array:
	return [6.0, 12.0, 18.0]


func _fogonazo() -> Vector2:
	return Vector2(8.0, 2.8)


# Ráfaga: apunta, dos disparos seguidos (fogonazo y retroceso corto) y se levanta el humo.
func _secuencia() -> Array:
	return [
		[0.6, 0.0, 0.08, 0.0, 0.0, 0.0],
		[1.0, 1.0, 0.05, 1.0, 0.25, 0.0],
		[1.0, 1.0, 0.05, 0.9, 0.6, 0.07],
		[0.7, 0.0, 0.05, 0.0, 1.0, 0.02],
	]


## Manchas de camuflaje: casi tres tonos (suma a la luz) según la posición en la pieza.
static func _mancha(x: float, y: float) -> float:
	return clampf(2.6 * sin(x * 1.5 + 1.1 * sin(y * 0.8)) * sin(y * 0.95 - x * 0.45 + 0.7), -1.0, 1.0) * 0.36


func _materiales(l: Lienzo) -> Dictionary:
	var equipo: int = l.material(AZUL) if _fijo else l.material_equipo()
	# En los iconos pequeños las manchas se hacen más grandes para que no sean ruido.
	var k: float = 0.5 if _icono else 1.0
	var camo: int = l.material(CAMO, false, false, func(uv: Vector2) -> float: return _mancha(uv.x * k, uv.y * k))
	# Las cápsulas solo dan "u" a lo largo del miembro: bandas anchas; las esferas, coordenadas de -1 a 1.
	var camo_miembro: int = l.material(CAMO, false, false, func(uv: Vector2) -> float: return _mancha(uv.x * 9.0 * k, 2.0))
	var camo_esfera: int = l.material(CAMO, false, false, func(uv: Vector2) -> float: return _mancha(uv.x * 3.4 * k, uv.y * 3.4 * k))
	return {
		"equipo": equipo,
		"camo": camo, "camo_esfera": camo_esfera,
		"manga": camo_miembro, "pantalon": camo_miembro,
		"piel": l.material(PIEL),
		"oscuro": l.material(OSCURO),
		"polimero": l.material(OSCURO, false, false, func(_uv: Vector2) -> float: return -0.05),
		"acero": l.material(HIERRO, false, false, func(_uv: Vector2) -> float: return -0.3),
		"hierro": l.material(HIERRO),
		"liso": l.material(CAMO),
		"bota": l.material(OSCURO),
	}


func _pose(nombre: String, e: Dictionary) -> Dictionary:
	if nombre == "apunta":
		return {"c": Vector3(3.6, 2.4, 11.0), "d": Vector3(0.0, 1.0, 0.08).normalized(), "manos": 2}
	if nombre == "caida":
		# Al caer el fusil se le escapa de las manos y queda cruzado sobre el cuerpo.
		return {"c": Vector3(-1.0, 3.2, 8.0), "d": Vector3(0.9, 0.3, -0.25).normalized(), "manos": 2}
	# Bajo-listo: culata contra el costado derecho y la boca hacia delante y abajo (andando y en reposo).
	if _icono:
		# En los iconos el fusil va en vertical junto al costado para que se lea de frente sin tapar el chaleco.
		return {"c": Vector3(6.4, 3.4, 0.0), "d": Vector3(0.2, 0.1, 1.0).normalized(), "manos": 2}
	var s: float = 0.0 if nombre == "marcha" else -0.12
	return {"c": Vector3(4.2, 1.6, 6.0), "d": Vector3(-0.06, 1.0, -0.40 + s).normalized(), "manos": 2}


## Punto del marco del torso (desde la cadera).
func _t(e: Dictionary, tronco: Basis, a: float, b: float, c: float) -> Vector3:
	return (e["cadera"] as Vector3) + tronco * Vector3(a, b, c)


func _cuerpo(l: Lienzo, e: Dictionary, m: Dictionary, tronco: Basis) -> void:
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	# Guerrera de camuflaje hasta la cadera y cinturón oscuro.
	l.torno(cadera - arriba * 0.8, tronco, [[-2.4, 5.6, 4.4], [0.0, 5.3, 4.2], [7.0, 4.9, 3.7], [11.8, 5.2, 3.6],
		[16.6, 4.4, 3.0], [18.4, 2.8, 2.6]], m["camo"], "guerrera")
	l.torno(cadera + arriba * 0.6, tronco, [[0.0, 5.45, 4.35], [1.6, 5.35, 4.25]], m["oscuro"], "cinto")
	# Chaleco táctico del color del jugador: delante y detrás, con tirantes.
	l.torno(cadera + arriba * 4.0, tronco, [[0.0, 5.5, 4.4], [3.8, 5.6, 4.3], [7.8, 5.65, 4.1], [10.2, 5.15, 3.65]],
		m["equipo"], "chaleco")
	for lado: int in [1, -1]:
		l.capsula(_t(e, tronco, 3.2 * lado, 0.4, 17.0), _t(e, tronco, 3.6 * lado, 2.4, 12.4), 1.0, 1.0, m["equipo"], "chaleco")
	if not _icono:
		# Cargadores en el pecho y mochila a la espalda.
		for k in 3:
			l.elipsoide(_t(e, tronco, 2.7 * (k - 1), 4.4, 8.0), ejes(1.2, 0.9, 1.6), m["polimero"], "cargador")
		l.elipsoide(_t(e, tronco, 0.0, -4.7, 10.2), ejes(3.8, 2.5, 5.2), m["liso"], "mochila")
		l.elipsoide(_t(e, tronco, 0.0, -5.4, 5.6), ejes(2.0, 1.4, 1.6), m["oscuro"], "mochila")
	# Puños oscuros (guantes).
	for lado: int in [1, -1]:
		var b: Array = e["brazo"][lado]
		l.capsula(b[2] - ((b[2] as Vector3) - (b[1] as Vector3)).normalized() * 1.4, b[2], 1.8, 1.6, m["oscuro"], "guante")


func _cabeza(l: Lienzo, e: Dictionary, m: Dictionary) -> void:
	var c: Vector3 = e["cabeza"]
	if _busto:
		c += ARRIBA * 2.4 + frente * 0.8
	l.elipsoide(c + frente * 1.7 - ARRIBA * 1.2, ejes(2.9, 2.7, 3.0), m["piel"], "cara")
	# Casco: cúpula de camuflaje con visera corta, banda del jugador en la base y barboquejo.
	var eje := Basis(diestra, frente, ARRIBA)
	l.elipsoide(c + ARRIBA * 0.5 - frente * 0.3, ejes(3.9, 4.0, 3.3), m["camo_esfera"], "casco")
	l.torno(c - ARRIBA * 1.6 - frente * 0.3, eje, [[0.0, 3.75, 3.85], [1.2, 3.85, 3.95]], m["equipo"], "casco")
	l.elipsoide(c + frente * 3.3 - ARRIBA * 0.9, ejes(2.5, 1.5, 0.6), m["camo_esfera"], "casco")
	for lado: int in [1, -1]:
		l.capsula(c + diestra * 3.2 * lado - ARRIBA * 1.6, c + diestra * 2.2 * lado - ARRIBA * 4.8 + frente * 0.8, 0.5, 0.5,
			m["oscuro"], "barboquejo")
	if frente.y > 0.1:
		var ojo: Vector3 = c + frente * (3.4 if _busto else 4.2) - ARRIBA * 1.7
		for lado: int in [1, -1]:
			l.marca(ojo + diestra * 1.7 * lado, Lienzo.CONTORNO)


func _arma(l: Lienzo, m: Dictionary, culata: Vector3, dir: Vector3) -> void:
	var largo: float = _largo()
	var arriba: Vector3 = ARRIBA - dir * dir.z
	arriba = (-frente if arriba.length() < 0.3 else arriba.normalized())
	# Culata, receptor con carril superior, guardamanos, cañón con freno de boca, cargador curvo y empuñadura.
	l.capsula(culata, culata + dir * 5.0, 1.7, 1.4, m["polimero"], "culata")
	l.capsula(culata + dir * 4.0, culata + dir * 13.0, 1.6, 1.6, m["polimero"], "culata")
	l.capsula(culata + dir * 4.0 + arriba * 1.5, culata + dir * 12.0 + arriba * 1.5, 0.7, 0.7, m["hierro"], "carril")
	l.capsula(culata + dir * 12.0, culata + dir * 19.0, 1.5, 1.4, m["oscuro"], "canon")
	l.capsula(culata + dir * 17.0 + arriba * 0.2, culata + dir * largo, 0.9, 0.75, m["acero"], "canon")
	l.capsula(culata + dir * (largo - 1.8), culata + dir * largo, 1.1, 1.1, m["hierro"], "canon")
	var base: Vector3 = culata + dir * 10.5 - arriba * 1.2
	l.capsula(base, base + dir * 0.8 - arriba * 4.0, 1.2, 1.2, m["polimero"], "cargador")
	l.capsula(base + dir * 0.8 - arriba * 4.0, base + dir * 2.4 - arriba * 7.0, 1.2, 1.2, m["polimero"], "cargador")
	l.capsula(culata + dir * 6.0 - arriba * 1.0, culata + dir * 5.0 - arriba * 4.0, 0.9, 0.9, m["polimero"], "empunadura")
	l.elipsoide(culata + dir * 7.0 + arriba * 2.4, ejes(0.9, 1.5, 0.9), m["hierro"], "mira")
