extends RefCounted
## Edificios militares: cuartel, campo de tiro, establo, herrería, taller de asedio, fábrica y aeródromo.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Maquinas := preload("res://art/codigo/3d/maquinas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
## Edad desde la que existe cada uno.
const DESDE := {"barracks": 1, "archery_range": 2, "stable": 2, "blacksmith": 2, "siege_workshop": 3, "factory": 6, "airfield": 6}
var T: Taller
var P: Piezas
var E: Estilo
var M: Maquinas


func hojas() -> Dictionary:
	var r := {}
	for tipo: String in DESDE:
		r.merge(Estilo.hojas(tipo, {"tamano": Vector2i(192, 208), "ancla": Vector2i(96, 160)}, DESDE[tipo]))
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	M = Maquinas.new(T, P, E.edad)
	T.alto_muro = 0.75
	T.alto_techo = 1.5
	var tipo := ""
	for t: String in DESDE:
		if clave.contains("/" + t + "_"):
			tipo = t
	call("_" + tipo)
	T.parte("detalle")


func _matas(puntos: Array) -> void:
	if E.edad == 6:
		return
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.08, Color(0.22, 0.36, 0.11), 42)


## Cuartel: nave de dormitorio, ala con torre de guardia y patio de instrucción.
func _barracks() -> void:
	E.solar(Vector3(-1.38, 0, -1.36), Vector3(1.38, 0, 1.38))
	if E.edad == 1:
		E.choza(Vector3(-0.62, 0, -0.62), 0.66, 1.25, 0.9)
		E.choza(Vector3(0.78, 0, -0.74), 0.54, 1.05, 1.0, false)
	else:
		var cum := E.pabellon(Vector3(-1.26, 0, -1.22), Vector3(0.44, 0.66, -0.30), X)
		E.pabellon(Vector3(0.44, 0, -1.22), Vector3(1.24, 0.66, 0.40), Z)
		T.parte("detalle")
		E.puerta(Vector3(-0.42, 0.05, -0.29), X, Z, 0.30, 0.44)
		for x: float in [-1.02, 0.12]:
			E.ventana(Vector3(x, 0.40, -0.29), X, Z)
		E.puerta(Vector3(0.84, 0.05, 0.41), X, Z, 0.26, 0.42)
		E.ventanas(Vector3(1.25, 0.40, 0.32), -Z, X, 1.45, 4)
		E.tapiz(Vector3(-0.76, 0.62, -0.29), X, Z, 0.12, 0.36)
		E.tapiz(Vector3(-0.09, 0.62, -0.29), X, Z, 0.12, 0.36)
		if E.edad in [3, 4]:
			E.torre(Vector3(0.46, 0, -0.28), 0.46, 1.32, "almenas" if E.edad == 3 else "chapitel", 0.5)
			T.parte("detalle")
			E.ventana(Vector3(0.46, 1.02, -0.04), X, Z, 0.13, 0.2)
		if E.edad in [3, 4, 5]:
			E.chimenea(Vector3(-0.90, cum - 0.22, -0.86), 0.42, 0.15)
			P.humo(Vector3(-0.90, cum + 0.28, -0.86), 0.05)
	T.parte("detalle")
	if E.edad < 6:
		E.muneco(Vector3(-0.72, 0, 0.16))
		E.muneco(Vector3(-0.98, 0, 0.72))
		E.muneco(Vector3(-0.50, 0, 0.78))
		E.armero(Vector3(-1.26, 0, 0.62), Z, X, 0.52)
		if E.edad > 1:
			P.cerca(Vector3(-1.32, 0, 1.28), Vector3(-0.30, 0, 1.28), 0.22)
			P.cerca(Vector3(0.26, 0, 1.28), Vector3(1.26, 0, 1.28), 0.22)
		else:
			P.hoguera(Vector3(-0.10, 0, 0.52), 0.12)
		if E.edad == 5:
			M.canon(Vector3(0.10, 0, 0.92), 0.5)
	else:
		M.blindado(Vector3(-0.82, 0.03, 0.62), 0.2)
		for i in 5:
			M.sacos(Vector3(0.0 + i * 0.24, 0.03, 1.14), 0.12)
		E.muneco(Vector3(0.10, 0.03, 0.40))
	E.caja(Vector3(0.18, 0, 0.72))
	E.caja(Vector3(0.33, 0, 0.66), 0.11)
	_matas([Vector2(-1.34, -0.1), Vector2(1.34, 0.92), Vector2(0.0, 1.32), Vector2(1.34, -0.8)])
	T.andamio(Vector3(-1.2, 0, -0.30), Vector3(0.4, 0, -0.30), Z * 0.18, 0.66)


## Campo de tiro: galería de tiro cubierta al fondo y calles con dianas.
func _archery_range() -> void:
	E.solar(Vector3(-1.38, 0, -1.36), Vector3(1.38, 0, 1.38))
	T.parte("cimiento")
	T.caja("hoja", Vector3(-1.22, 0.0, -0.20), Vector3(1.10, 0.035 if E.edad == 6 else 0.010, 1.22), Color(0.30, 0.43, 0.15))
	E.pabellon(Vector3(-1.24, 0, -1.22), Vector3(0.30, 0.58, -0.52), X)
	E.pabellon(Vector3(0.52, 0, -1.22), Vector3(1.24, 0.74, -0.40), Z)
	T.parte("detalle")
	E.puerta(Vector3(0.88, 0.04, -0.39), X, Z, 0.28, 0.44)
	E.ventanas(Vector3(1.25, 0.44, -0.44), -Z, X, 0.74, 2)
	for i in 4:
		E.ventana(Vector3(-1.05 + i * 0.385, 0.36, -0.51), X, Z, 0.17, 0.20)
	E.toldo(Vector3(-1.22, 0.60, -0.49), X, Z, 1.50, 0.30, 0.14)
	for i in 3: # dianas al final de cada calle
		E.diana(Vector3(1.02 - i * 0.06, 0.02, 0.06 + i * 0.46), PI * 0.62, 0.19)
	for i in 4:
		P.cerca(Vector3(-0.94, 0, -0.10 + i * 0.44), Vector3(0.62, 0, -0.10 + i * 0.44), 0.09)
	E.armero(Vector3(-1.20, 0, 0.10), Z, X, 0.50)
	P.barril(Vector3(-1.14, 0, 0.92), 0.075, 0.17)
	for i in 6: # haz de flechas o tacos en el barril
		var a := TAU * i / 6
		T.viga(Vector3(-1.14 + cos(a) * 0.03, 0.12, 0.92 + sin(a) * 0.03), Vector3(-1.14 + cos(a) * 0.06, 0.34, 0.92 + sin(a) * 0.06), 0.010, Piezas.TABLA * 1.5)
		T.bloque("equipo", Transform3D(Basis(Y, a), Vector3(-1.14 + cos(a) * 0.06, 0.34, 0.92 + sin(a) * 0.06)), Vector3(0.022, 0.05, 0.006), Piezas.EQUIPO)
	if E.edad >= 5:
		for i in 4:
			M.sacos(Vector3(-0.86, 0.02, 0.0 + i * 0.36), 0.11)
	E.caja(Vector3(0.40, 0, -0.32))
	_matas([Vector2(-1.34, -0.3), Vector2(1.34, 1.0), Vector2(-0.3, 1.32), Vector2(1.34, -0.8)])
	T.andamio(Vector3(-1.2, 0, -0.52), Vector3(0.3, 0, -0.52), Z * 0.18, 0.55)


## Establo: cuadras con medias puertas y caballos asomados, pajar y corral; en la edad moderna, cocheras.
func _stable() -> void:
	E.solar(Vector3(-1.38, 0, -1.36), Vector3(1.38, 0, 1.38))
	var moderno := E.edad == 6
	E.pabellon(Vector3(-1.26, 0, -1.22), Vector3(1.24, 0.70, -0.42), X)
	E.pabellon(Vector3(0.50, 0, -0.42), Vector3(1.24, 0.62, 0.72), Z)
	T.parte("detalle")
	for i in 3: # cuadras
		var x := -0.98 + i * 0.52
		E.placa("vidrio", Vector3(x, 0.28, -0.41), X, Z, 0.38, 0.50, 0.02, Estilo.NEGRO)
		for s: float in [-0.21, 0.21]:
			T.viga(Vector3(x + s, 0, -0.39), Vector3(x + s, 0.56, -0.39), 0.045, E.S.marco, "acero" if moderno else "madera")
		T.viga(Vector3(x - 0.23, 0.56, -0.39), Vector3(x + 0.23, 0.56, -0.39), 0.045, E.S.marco, "acero" if moderno else "madera")
		if not moderno:
			E.placa("equipo", Vector3(x, 0.13, -0.38), X, Z, 0.36, 0.22, 0.03, Piezas.EQUIPO)
			T.viga(Vector3(x - 0.17, 0.04, -0.345), Vector3(x + 0.17, 0.22, -0.345), 0.022, E.S.marco)
			if i != 1:
				M.cabeza_caballo(Vector3(x, 0.24, -0.38), [Color(0.34, 0.19, 0.10), Color(0.60, 0.55, 0.48), Color(0.16, 0.11, 0.08)][i])
		else:
			E.placa("equipo", Vector3(x, 0.50, -0.38), X, Z, 0.38, 0.09, 0.03, Piezas.EQUIPO)
	E.puerta(Vector3(0.87, 0.02, 0.73), X, Z, 0.34, 0.46)
	E.ventanas(Vector3(1.25, 0.40, 0.62), -Z, X, 1.0, 3)
	if moderno:
		M.blindado(Vector3(-0.90, 0.03, 0.30), 0.0)
		M.blindado(Vector3(-0.10, 0.03, 0.62), 0.0, true)
		for i in 4:
			M.bidon(Vector3(-1.22 + i * 0.13, 0.03, 1.16), Color(0.22, 0.30, 0.18))
	else:
		P.cerca(Vector3(-1.30, 0, 1.24), Vector3(0.40, 0, 1.24), 0.24)
		P.cerca(Vector3(-1.30, 0, 0.0), Vector3(-1.30, 0, 1.24), 0.24)
		P.cerca(Vector3(0.40, 0, 0.78), Vector3(0.40, 0, 1.24), 0.24)
		M.caballo(Vector3(-0.78, 0, 0.62), 0.35, Color(0.36, 0.20, 0.10))
		M.caballo(Vector3(-0.12, 0, 0.86), 2.7, Color(0.62, 0.57, 0.50))
		E.heno(Vector3(0.12, 0, 0.16), 0.20)
		E.heno(Vector3(0.98, 0, 1.04), 0.17)
		T.caja("madera", Vector3(-0.70, 0, 1.02), Vector3(-0.28, 0.10, 1.16), Piezas.TABLA) # abrevadero
		T.caja("vidrio", Vector3(-0.67, 0.10, 1.05), Vector3(-0.31, 0.102, 1.13), Color(0.10, 0.24, 0.32))
	_matas([Vector2(1.34, 0.95), Vector2(0.62, 1.30), Vector2(1.34, -0.7)])
	T.andamio(Vector3(-1.2, 0, -0.42), Vector3(0.45, 0, -0.42), Z * 0.18, 0.66)


## Herrería: fragua abierta con lumbre bajo un cobertizo, gran chimenea y taller.
func _blacksmith() -> void:
	E.solar(Vector3(-1.38, 0, -1.36), Vector3(1.38, 0, 1.38))
	var cum := E.pabellon(Vector3(-0.30, 0, -1.22), Vector3(1.24, 0.78, 0.10), X)
	T.parte("detalle")
	E.puerta(Vector3(0.72, 0.05, 0.11), X, Z, 0.30, 0.46)
	E.ventana(Vector3(0.20, 0.44, 0.11), X, Z, 0.20, 0.22)
	E.ventanas(Vector3(1.25, 0.46, 0.0), -Z, X, 1.1, 3)
	# fragua cubierta a la izquierda
	T.parte("muro")
	for x: float in [-1.24, -0.42]:
		for z: float in [-1.10, 0.18]:
			T.viga(Vector3(x, 0, z), Vector3(x, 0.62, z), 0.065, E.S.marco if E.edad != 5 else Piezas.TABLA, "acero" if E.edad == 6 else "madera")
	T.caja("ladrillo" if E.edad >= 4 else "piedra", Vector3(-1.22, 0, -1.10), Vector3(-0.62, 0.34, -0.62), Color(0.36, 0.22, 0.17) if E.edad >= 4 else Piezas.PIEDRA[1])
	E.tejado(Vector3(-1.32, 0.62, -1.18), Vector3(-0.30, 0.62, 0.26), Z, 0.36 if E.edad < 6 else 0.14, 0.05, 0.04)
	T.parte("detalle")
	T.bloque("luz", Transform3D(Basis(), Vector3(-0.92, 0.35, -0.80)), Vector3(0.34, 0.05, 0.24), Color(1.0, 0.36, 0.05))
	for i in 14:
		T.bola("luz" if i % 2 else "piedra", Transform3D(Basis(), Vector3(-0.92 + T.rng.randf_range(-0.16, 0.16), 0.37, -0.76 + T.rng.randf_range(-0.10, 0.10))), Vector3.ONE * 0.035, Color(1.0, 0.55, 0.12) if i % 2 else Color(0.10, 0.08, 0.08), 6)
	E.chimenea(Vector3(-1.02, 0.30, -0.98), 1.18, 0.26, 1)
	P.humo(Vector3(-1.02, 1.56, -0.98), 0.12)
	if E.edad in [3, 4, 5]:
		E.chimenea(Vector3(0.90, cum - 0.25, -0.62), 0.45, 0.16)
	M.yunque(Vector3(-0.74, 0, 0.0))
	M.yunque(Vector3(-0.10, 0, 0.62))
	E.armero(Vector3(0.62, 0, 0.62), X, Z, 0.52)
	P.barril(Vector3(-0.44, 0, 0.36), 0.08, 0.17)
	T.cilindro("vidrio", Vector3(-0.44, 0.172, 0.36), 0.062, 0.062, 0.002, Color(0.08, 0.20, 0.28), 12)
	for i in 9: # lingotes y carbón
		T.bloque("acero", Transform3D(Basis(Y, 0.1 * (i % 3)), Vector3(0.22 + (i % 3) * 0.08, 0.025 + (i / 3) * 0.04, 1.0)), Vector3(0.07, 0.035, 0.17), Color(0.45, 0.45, 0.48))
	for i in 46:
		var q := Vector2(T.rng.randfn(), T.rng.randfn()) * 0.10
		T.bloque("piedra", Transform3D(Basis.from_euler(Vector3(i, i * 2, 0)), Vector3(-0.98 + q.x, 0.03 + maxf(0.0, 0.13 - q.length()) * T.rng.randf(), 0.82 + q.y)), Vector3.ONE * 0.05, Color(0.07, 0.065, 0.07), 0.01)
	E.tapiz(Vector3(0.44, 0.72, 0.11), X, Z, 0.13, 0.40)
	E.caja(Vector3(1.08, 0, 1.02))
	_matas([Vector2(-1.34, 0.5), Vector2(1.34, 0.4), Vector2(0.52, 1.30), Vector2(-0.4, 1.28)])
	T.andamio(Vector3(-0.2, 0, 0.10), Vector3(1.2, 0, 0.10), Z * 0.18, 0.72)


## Taller de asedio: gran cobertizo abierto con una máquina a medio montar y piezas delante.
func _siege_workshop() -> void:
	E.solar(Vector3(-1.38, 0, -1.36), Vector3(1.38, 0, 1.38))
	T.alto_muro = 0.95
	T.alto_techo = 1.7
	var cum := E.pabellon(Vector3(-1.26, 0, -1.24), Vector3(0.66, 0.92, -0.14), X)
	E.pabellon(Vector3(0.66, 0, -1.10), Vector3(1.26, 0.58, 0.10), Z)
	T.parte("detalle")
	E.placa("vidrio", Vector3(-0.62, 0.37, -0.13 if E.edad > 3 else -0.095), X, Z, 0.92, 0.74, 0.02, Estilo.NEGRO) # portón
	for s: float in [-1.0, 1.0]:
		var c := Vector3(-0.62 + 0.70 * s, 0.37, -0.10)
		E.placa("equipo", c, X, Z, 0.42, 0.74, 0.03, Piezas.EQUIPO)
		for y: float in [0.12, 0.62]:
			T.viga(Vector3(c.x - 0.20, y, -0.055), Vector3(c.x + 0.20, y, -0.055), 0.03, E.S.marco if E.edad <= 4 else Estilo.HIERRO, "madera" if E.edad <= 4 else "acero")
	T.viga(Vector3(-1.12, 0.77, -0.10), Vector3(-0.12, 0.77, -0.10), 0.06, E.S.marco, "madera" if E.edad <= 4 else "acero")
	E.ventana(Vector3(0.44, 0.46, -0.13), X, Z, 0.2, 0.24)
	E.puerta(Vector3(0.96, 0.04, 0.11), X, Z, 0.24, 0.40)
	E.ventanas(Vector3(1.27, 0.34, 0.0), -Z, X, 1.0, 3)
	E.chimenea(Vector3(0.34, cum - 0.30, -0.78), 0.56, 0.19)
	P.humo(Vector3(0.34, cum + 0.34, -0.78), 0.08)
	if E.edad == 6:
		M.blindado(Vector3(-0.64, 0.03, 0.44), 0.0, true)
	elif E.edad == 3:
		_catapulta(Vector3(-0.68, 0.03, 0.42), 0.5)
	else:
		M.canon(Vector3(-0.72, 0, 0.42), 0.4, 1.35)
	if E.edad > 3:
		M.canon(Vector3(0.36, 0, 0.72), 0.25, 1.1)
	else: # un brazo a medio hacer sobre caballetes
		for x: float in [0.06, 0.48]:
			for s: float in [-1.0, 1.0]:
				T.viga(Vector3(x, 0.03, 0.72 + 0.10 * s), Vector3(x, 0.24, 0.72), 0.035, Piezas.TABLA)
		T.viga(Vector3(-0.06, 0.27, 0.72), Vector3(0.62, 0.27, 0.72), 0.060, Piezas.TABLA * 1.35)
		T.torno("madera", Transform3D(Basis(), Vector3(0.70, 0.27, 0.72)), [[-0.04, 0.05, 0.05], [0.0, 0.095, 0.095], [0.035, 0.10, 0.10], [0.0, 0.07, 0.07]], Piezas.TABLA * 1.35, 14)
	for i in 3: # ruedas apoyadas y madera
		M.rueda(Vector3(1.10 - i * 0.05, 0.15, 0.62 + i * 0.05), Z, 0.15)
	for i in 5:
		T.viga(Vector3(-1.22, 0.04 + (i / 3) * 0.07, 0.96 + (i % 3) * 0.085), Vector3(-0.42, 0.04 + (i / 3) * 0.07, 0.96 + (i % 3) * 0.085), 0.07, Color(0.44, 0.30, 0.17))
	for i in 10: # balas apiladas
		T.bola("acero" if E.edad > 3 else "piedra", Transform3D(Basis(), Vector3(0.90 + (i % 4) * 0.075 + (0.037 if i > 7 else 0.0), 0.04 + (0.055 if i > 7 else 0.0), 0.98 + ((i / 4) % 2) * 0.075)), Vector3.ONE * (0.038 if E.edad > 3 else 0.046), Color(0.13, 0.13, 0.14) if E.edad > 3 else Color(0.60, 0.58, 0.54), 8)
	P.barril(Vector3(0.10, 0, 0.10), 0.075, 0.18)
	P.barril(Vector3(0.26, 0, 0.06), 0.07, 0.17)
	_matas([Vector2(1.34, 0.40), Vector2(-1.34, 0.3), Vector2(0.2, 1.32)])
	T.andamio(Vector3(-1.2, 0, -0.14), Vector3(0.6, 0, -0.14), Z * 0.18, 0.85)


## Catapulta terminada, como la que sale al mapa pero sin sirvientes.
func _catapulta(p: Vector3, giro: float) -> void:
	var t := Transform3D(Basis(Y, giro) * 1.35, p)
	var c := Piezas.TABLA * 1.1
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.30, 0.30]:
			M.rueda(t * Vector3(0.21 * s, 0.10, z), t.basis.x.normalized(), 0.13)
		T.viga(t * Vector3(0.155 * s, 0.16, -0.46), t * Vector3(0.155 * s, 0.16, 0.44), 0.080, c)
		T.viga(t * Vector3(0.155 * s, 0.17, 0.12), t * Vector3(0.155 * s, 0.60, 0.12), 0.070, c * 1.08)
		T.viga(t * Vector3(0.155 * s, 0.18, 0.40), t * Vector3(0.155 * s, 0.54, 0.13), 0.050, c * 0.95)
		T.viga(t * Vector3(0.155 * s, 0.18, -0.22), t * Vector3(0.155 * s, 0.44, 0.08), 0.045, c * 0.95)
	for z: float in [-0.45, -0.18, 0.42]:
		T.viga(t * Vector3(-0.17, 0.16, z), t * Vector3(0.17, 0.16, z), 0.065, c)
	T.viga(t * Vector3(-0.21, 0.60, 0.12), t * Vector3(0.21, 0.60, 0.12), 0.085, c * 1.1)
	T.viga(t * Vector3(0, 0.24, -0.02), t * Vector3(0, 0.44, -0.58), 0.065, c * 1.35)
	T.torno("madera", Transform3D(Basis(X, 0.0), t * Vector3(0, 0.46, -0.64)), [[-0.05, 0.06, 0.06], [0.0, 0.12, 0.12], [0.045, 0.13, 0.13], [0.0, 0.085, 0.085]], c * 1.35, 14)
	T.bola("piedra", Transform3D(Basis(), t * Vector3(0, 0.50, -0.64)), Vector3.ONE * 0.085, Color(0.62, 0.60, 0.56), 10)


## Fábrica de vehículos: naves con cubierta en dientes de sierra, chimeneas, depósitos y vehículos terminados.
func _factory() -> void:
	E.solar(Vector3(-1.42, 0, -1.40), Vector3(1.42, 0, 1.42))
	T.alto_muro = 0.92
	T.alto_techo = 1.3
	T.parte("muro")
	var a := Vector3(-1.28, 0.03, -1.26)
	var b := Vector3(0.70, 0.86, 0.18)
	E.S.muro_c = [Color(0.66, 0.62, 0.55)]
	E.cuerpo(a, b)
	var paso := (b.x - a.x) / 4.0
	for i in 4: # dientes de sierra: cristal a un lado y chapa al otro
		var x := a.x + paso * i
		T.parte("muro")
		var p := [Vector3(x, b.y, b.z), Vector3(x + paso, b.y, b.z), Vector3(x + paso, b.y + 0.30, b.z)]
		T.cara("cal", p, E.S.muro_c[0], [Vector3.ZERO, X, Y], 0.2)
		T.cara("cal", [p[1], p[0], p[2]], E.S.muro_c[0], [Vector3.ZERO, X, Y], 0.2)
		T.parte("techo")
		var d := Vector3(-paso, -0.30, 0).normalized()
		E._faldon("chapa", E.S.techo_c, Vector3(x + paso, b.y + 0.30, a.z - 0.02), Z, d, b.z - a.z + 0.06, Vector2(paso, 0.30).length())
		T.parte("detalle")
		for k in 6:
			E.placa("vidrio", Vector3(x + paso, b.y + 0.15, lerpf(b.z - 0.12, a.z + 0.12, k / 5.0)), -Z, X, 0.21, 0.23, 0.014, T.tono(Color(0.30, 0.44, 0.52), 0.2))
	T.parte("detalle")
	for i in 2: # portones con persiana
		var x := -0.88 + i * 0.80
		E.placa("equipo", Vector3(x, 0.32, b.z + 0.012), X, Z, 0.58, 0.58, 0.02, Piezas.EQUIPO)
		for k in 7:
			E.placa("equipo", Vector3(x, 0.08 + k * 0.08, b.z + 0.03), X, Z, 0.56, 0.012, 0.012, Piezas.EQUIPO * 0.6)
		E.placa("luz", Vector3(x, 0.68, b.z + 0.012), X, Z, 0.10, 0.04, 0.05, Color(1.0, 0.92, 0.70))
	P.cristal(Vector3(b.x + 0.016, 0.58, -0.54), -Z, X, 1.1, 0.24, 6)
	# oficinas
	T.parte("muro")
	E.S.muro_c = [Color(0.80, 0.79, 0.76)]
	E.cuerpo(Vector3(0.70, 0.03, -1.10), Vector3(1.26, 0.66, 0.02))
	E.azotea(Vector3(0.70, 0.66, -1.10), Vector3(1.26, 0.66, 0.02))
	T.parte("detalle")
	E.ventanas(Vector3(1.27, 0.40, -0.04), -Z, X, 1.0, 3)
	E.puerta(Vector3(0.98, 0.03, 0.03), X, Z, 0.26, 0.40)
	for i in 2: # chimeneas
		var c := Vector3(-0.96 + i * 0.42, 0.80, -1.02)
		T.cilindro("ladrillo", c, 0.095, 0.070, 1.25, Color(0.56, 0.30, 0.22), 16, true)
		for y: float in [0.90, 1.10]:
			T.cilindro("equipo" if y < 1.0 else "cal", c + Y * y, 0.080, 0.076, 0.10, Piezas.EQUIPO if y < 1.0 else Color(0.85, 0.84, 0.80), 16)
		P.humo(c + Y * 1.26, 0.12)
	for i in 2: # depósitos
		T.cilindro("acero", Vector3(1.10, 0.03, 0.36 + i * 0.36), 0.15, 0.15, 0.42, Color(0.62, 0.64, 0.66), 18)
		T.torno("acero", Transform3D(Basis(), Vector3(1.10, 0.45, 0.36 + i * 0.36)), [[0.0, 0.15, 0.15], [0.04, 0.12, 0.12], [0.06, 0.001, 0.001]], Color(0.70, 0.72, 0.74), 18)
		T.cilindro("equipo", Vector3(1.10, 0.30, 0.36 + i * 0.36), 0.152, 0.152, 0.05, Piezas.EQUIPO, 18)
	M.blindado(Vector3(-0.92, 0.03, 0.72), 0.0, true)
	M.blindado(Vector3(-0.16, 0.03, 0.80), 0.0)
	for i in 3:
		E.caja(Vector3(0.52 + i * 0.15, 0.03, 1.20), 0.13, Color(0.36, 0.38, 0.26))
	for i in 5: # línea amarilla del patio
		T.caja("tela", Vector3(-1.32 + i * 0.36, 0.035, 1.30), Vector3(-1.12 + i * 0.36, 0.038, 1.33), Color(0.86, 0.66, 0.12))
	T.andamio(Vector3(-1.2, 0, 0.18), Vector3(0.7, 0, 0.18), Z * 0.2, 0.85)


## Aeródromo: hangar abovedado, torre de control, pista y avión.
func _airfield() -> void:
	T.alto_muro = 0.9
	T.alto_techo = 1.25
	E.solar(Vector3(-1.42, 0, -1.40), Vector3(1.42, 0, 1.42))
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0.03, 0.44), Vector3(1.42, 0.038, 1.30), Color(0.20, 0.20, 0.21))
	for i in 8:
		T.caja("cal", Vector3(-1.34 + i * 0.36, 0.038, 0.855), Vector3(-1.14 + i * 0.36, 0.041, 0.885), Color(0.88, 0.87, 0.82))
	for q: float in [0.48, 1.26]:
		T.caja("cal", Vector3(-1.42, 0.038, q - 0.010), Vector3(1.42, 0.041, q + 0.010), Color(0.86, 0.68, 0.16))
	# hangar: bóveda a lo largo de z
	var c := Vector3(-0.58, 0.03, -1.26)
	var r := 0.72
	var fondo := 1.42
	T.parte("cimiento")
	T.caja("cal", c + Vector3(-r, 0, 0), c + Vector3(r, 0.02, fondo), Color(0.30, 0.30, 0.31))
	T.parte("muro")
	T.caja("cal", c + Vector3(-r + 0.02, 0, 0), c + Vector3(r - 0.02, 0.42, 0.05), Color(0.42, 0.44, 0.46))
	T.parte("techo")
	var n := 18
	for i in n:
		var a0 := PI * i / n
		var a1 := PI * (i + 1) / n
		for k in 10:
			var z0 := fondo * k / 10.0
			var p0 := c + Vector3(-cos(a0) * r, sin(a0) * r * 1.12, z0)
			var p1 := c + Vector3(-cos(a1) * r, sin(a1) * r * 1.12, z0)
			var m := (p0 + p1) / 2.0 + Z * fondo / 20.0
			var u := (p1 - p0).normalized()
			T.bloque("equipo" if k == 7 else "acero", Transform3D(Basis(u, Z.cross(u), Z), m), Vector3(p0.distance_to(p1) * 1.04, 0.03, fondo / 10.0 * 0.98), T.tono(Piezas.EQUIPO if k == 7 else Color(0.50, 0.54, 0.57), 0.05))
	T.parte("detalle")
	for i in 9: # interior oscuro del hangar
		var y := r * 1.06 * (i + 0.5) / 9
		var w := r * 0.96 * sqrt(1.0 - pow((i + 0.5) / 9, 2.0))
		E.placa("vidrio", c + Vector3(0, y, fondo - 0.16), X, Z, w * 2, r * 1.06 / 9 + 0.004, 0.02, Color(0.05, 0.055, 0.06))
	M.avion(Vector3(-0.58, 0.05, 0.12), 0.0, 0.62)
	# terminal y torre de control
	T.parte("muro")
	E.cuerpo(Vector3(0.36, 0.03, -1.20), Vector3(1.26, 0.52, -0.42))
	E.azotea(Vector3(0.36, 0.52, -1.20), Vector3(1.26, 0.52, -0.42))
	T.parte("muro")
	E.cuerpo(Vector3(0.52, 0.52, -1.04), Vector3(0.86, 1.36, -0.70))
	T.parte("detalle")
	T.caja("cal", Vector3(0.42, 1.36, -1.14), Vector3(0.96, 1.40, -0.60), Color(0.80, 0.79, 0.76))
	T.caja("vidrio", Vector3(0.45, 1.40, -1.11), Vector3(0.93, 1.60, -0.63), Color(0.14, 0.24, 0.30))
	for i in 5:
		E.placa("vidrio", Vector3(0.50 + i * 0.095, 1.50, -0.63), X, Z, 0.080, 0.17, 0.008, T.tono(Color(0.42, 0.58, 0.66), 0.15))
		E.placa("vidrio", Vector3(0.93, 1.50, -0.68 - i * 0.095), -Z, X, 0.080, 0.17, 0.008, T.tono(Color(0.34, 0.48, 0.56), 0.15))
	T.caja("equipo", Vector3(0.40, 1.60, -1.16), Vector3(0.98, 1.66, -0.58), Piezas.EQUIPO)
	T.viga(Vector3(0.60, 1.66, -0.95), Vector3(0.60, 1.98, -0.95), 0.016, Color(0.8, 0.8, 0.8), "acero")
	T.bloque("luz", Transform3D(Basis(), Vector3(0.60, 1.99, -0.95)), Vector3.ONE * 0.03, Color(1.0, 0.15, 0.08))
	T.torno("acero", Transform3D(Basis(Vector3(1, 0, 1).normalized(), 1.0), Vector3(0.80, 1.74, -0.76)), [[0.0, 0.02, 0.02], [0.02, 0.09, 0.09], [0.05, 0.13, 0.13]], Color(0.80, 0.80, 0.80), 14)
	E.ventanas(Vector3(1.27, 0.30, -0.46), -Z, X, 0.7, 2)
	P.cristal(Vector3(0.62, 0.28, -0.404), X, Z, 0.44, 0.32, 3)
	E.puerta(Vector3(1.04, 0.03, -0.41), X, Z, 0.26, 0.40)
	M.avion(Vector3(0.62, 0.05, 0.88), PI / 2, 0.72)
	for i in 3:
		M.bidon(Vector3(0.36 + i * 0.13, 0.03, -0.16), Color(0.62, 0.16, 0.10))
	T.viga(Vector3(1.28, 0.03, 0.20), Vector3(1.28, 0.52, 0.20), 0.02, Color(0.85, 0.85, 0.85), "acero") # manga de viento
	T.torno("equipo", Transform3D(Basis(Z, -1.35), Vector3(1.27, 0.49, 0.20)), [[0.0, 0.045, 0.045], [0.11, 0.035, 0.035], [0.22, 0.022, 0.022]], Piezas.EQUIPO, 10)
	T.andamio(Vector3(0.36, 0, -0.42), Vector3(1.26, 0, -0.42), Z * 0.2, 0.7)
