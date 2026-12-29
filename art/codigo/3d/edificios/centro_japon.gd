extends RefCounted
## Centro urbano de los japoneses, uno por edad: poblado Jomon con torre de seis postes, palacio elevado Yamato, palacio Heian con
## estanque, residencia samurái, ayuntamiento Meiji con reloj y centro cívico de celosías de madera.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
var T: Taller
var P: Piezas
var E: Estilo


func hojas() -> Dictionary:
	var r := {}
	for e in range(1, 7):
		r["building/town_center_japon" + ("" if e == 1 else "_age%d" % e)] = {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_poblado", "_palacio", "_heian", "_residencia", "_reloj", "_civico"][E.edad - 1])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



## Escalinata hacia +z: `c` es el centro del borde de arriba.
func _gradas(c: Vector3, w: float, alto: float, col: Color, k := 5, paso := 0.05) -> void:
	for i in k:
		T.caja("piedra", Vector3(c.x - w / 2, c.y - alto, c.z), Vector3(c.x + w / 2, c.y - alto * (i + 0.6) / (k + 0.2), c.z + paso * (i + 1)), T.tono(col, 0.04))

func _ciruelo(p: Vector3, alto: float, flor := Color(0.90, 0.50, 0.56)) -> void:
	T.miembro("madera", p, p + Vector3(0.03, alto * 0.5, 0.02), 0.032, 0.022, Color(0.24, 0.16, 0.12))
	for i in 4:
		var a := i * 1.7
		var q := p + Vector3(cos(a) * alto * 0.26, alto * (0.66 + 0.09 * i), sin(a) * alto * 0.26)
		T.miembro("madera", p + Vector3(0.03, alto * 0.45, 0.02), q, 0.018, 0.008, Color(0.24, 0.16, 0.12))
		T.mata(q, alto * 0.22, T.tono(flor, 0.10), 46, flor * 1.12)


func _bambu(p: Vector3, alto: float) -> void:
	for i in 7:
		var q := p + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.018 * i
		var h := alto * (0.7 + 0.3 * absf(sin(i * 1.9)))
		T.miembro("hoja", q, q + Vector3(cos(i * 1.3) * 0.05, h, sin(i * 1.3) * 0.05), 0.013, 0.008, Color(0.45, 0.55, 0.20))
		for k in 3:
			T.mata(q + Vector3(cos(i * 1.3) * 0.05, h * (0.6 + k * 0.2), sin(i * 1.3) * 0.05), 0.075, T.tono(Color(0.32, 0.48, 0.14), 0.12), 18)


func _pino(p: Vector3, alto: float) -> void: # pino de copas en nubes
	var antes := p
	for i in 4:
		var q := p + Vector3(0.07 * sin(i * 2.0 + 1.0), alto * (i + 1) / 4.6, 0.05 * cos(i * 1.7))
		T.miembro("madera", antes, q, 0.034 - i * 0.006, 0.028 - i * 0.006, Color(0.30, 0.20, 0.14))
		antes = q
	for i in 5:
		var a := i * 2.2
		var q := p + Vector3(cos(a) * alto * 0.24 * (1.0 if i < 4 else 0.0), alto * (0.48 + 0.12 * i), sin(a) * alto * 0.24 * (1.0 if i < 4 else 0.0))
		for k in 3:
			T.mata(q + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * alto * 0.09, alto * 0.13, T.tono(Color(0.16, 0.32, 0.14), 0.10), 30)


func _linterna(p: Vector3, k := 1.0) -> void: # linterna de piedra
	var c := Color(0.56, 0.56, 0.53)
	T.cilindro("piedra", p, 0.055 * k, 0.045 * k, 0.03 * k, c, 6)
	T.cilindro("piedra", p + Y * 0.03 * k, 0.022 * k, 0.020 * k, 0.12 * k, c, 8)
	T.cilindro("piedra", p + Y * 0.15 * k, 0.05 * k, 0.05 * k, 0.015 * k, c, 6)
	T.cilindro("luz", p + Y * 0.165 * k, 0.030 * k, 0.030 * k, 0.05 * k, Color(0.95, 0.74, 0.36), 6)
	T.cilindro("piedra", p + Y * 0.215 * k, 0.075 * k, 0.012 * k, 0.05 * k, c * 0.9, 6)


## Portal de dos postes con doble dintel.
func _portal(p: Vector3, w: float, h: float, col: Color, u := X) -> void:
	for s: float in [-1.0, 1.0]:
		T.miembro("madera", p + u * w * 0.54 * s, p + u * w * 0.48 * s + Y * h, 0.040, 0.034, col)
		T.cilindro("piedra", p + u * w * 0.54 * s, 0.055, 0.05, 0.04, Color(0.30, 0.29, 0.28), 10)
	T.viga(p - u * w * 0.62 + Y * h * 0.78, p + u * w * 0.62 + Y * h * 0.78, 0.040, col)
	for i in 8: # dintel de puntas alzadas
		var a := -1.0 + i / 4.0
		var b := a + 0.25
		T.viga(p + u * w * 0.78 * a + Y * (h + 0.05 * a * a), p + u * w * 0.78 * b + Y * (h + 0.05 * b * b), 0.052, col)
		T.viga(p + u * w * 0.82 * a + Y * (h + 0.045 + 0.055 * a * a), p + u * w * 0.82 * b + Y * (h + 0.045 + 0.055 * b * b), 0.034, Color(0.13, 0.12, 0.13))
	T.viga(p + Y * h * 0.78, p + Y * h, 0.05, col)


## Poblado Jomon: casa comunal larga, dos casas de foso, plataforma de seis grandes postes y círculo de piedras.
func _poblado() -> void:
	T.alto_muro = 0.6
	T.alto_techo = 1.5
	E.choza(Vector3(-0.44, 0, -0.46), 0.92, 1.56, 1.2)
	E.choza(Vector3(-0.88, 0, 0.90), 0.44, 0.86, 1.2, false)
	T.parte("muro")
	var t := Vector3(0.82, 0, -0.72) # plataforma de seis postes
	for x: float in [-0.22, 0.22]:
		for z: float in [-0.36, 0.0, 0.36]:
			T.cilindro("madera", t + Vector3(x, 0, z), 0.072, 0.062, 1.42, Color(0.44, 0.30, 0.18), 10, true)
	T.parte("techo")
	for y: float in [0.46, 0.90, 1.34]:
		T.caja("madera", t + Vector3(-0.32, y, -0.46), t + Vector3(0.32, y + 0.04, 0.46), Piezas.TABLA * 1.35)
		for i in 9:
			T.viga(t + Vector3(-0.31, y + 0.045, -0.44 + i * 0.11), t + Vector3(0.31, y + 0.045, -0.44 + i * 0.11), 0.010, Piezas.TABLA * 0.7)
	T.parte("detalle")
	for i in 11: # escala
		T.viga(t + Vector3(0.34, 0.08 + i * 0.12, 0.10), t + Vector3(0.34, 0.08 + i * 0.12, 0.26), 0.018, Piezas.TABLA * 1.4)
	for z: float in [0.10, 0.26]:
		T.viga(t + Vector3(0.34, 0, z), t + Vector3(0.34, 1.42, z), 0.024, Piezas.TABLA * 1.4)
	E.bandera(t + Vector3(-0.22, 1.40, 0.36), 0.52)
	E.placa("equipo", t + Vector3(0, 1.12, 0.40), X, Z, 0.36, 0.30, 0.014, Piezas.EQUIPO)
	var c := Vector3(0.66, 0, 0.72) # círculo de piedras con piedra hincada
	for i in 14:
		var a := TAU * i / 14
		T.bola("piedra", Transform3D(Basis(Y, a), c + Vector3(cos(a), 0.02, sin(a)) * Vector3(0.32, 1, 0.32)), Vector3(0.07, 0.04, 0.045), T.tono(Piezas.PIEDRA[i % 4], 0.1), 8)
	T.penasco(c, Vector3(0.07, 0.32, 0.06), Color(0.48, 0.48, 0.46), "piedra", 0.4)
	for i in 6:
		var a := TAU * i / 6
		T.miembro("piedra", c + Vector3(cos(a), 0.05, sin(a)) * Vector3(0.12, 1, 0.12), c + Vector3(cos(a), 0.05, sin(a)) * Vector3(0.24, 1, 0.24), 0.026, 0.020, Piezas.PIEDRA[i % 4])
	P.hoguera(Vector3(-0.02, 0, 0.94), 0.13)
	for q: Array in [[Vector3(-0.32, 0, 1.06), 1.0], [Vector3(-0.20, 0, 1.24), 0.75], [Vector3(-0.42, 0, 1.26), 0.7]]:
		var k: float = q[1]
		T.torno("cal", Transform3D(Basis(), q[0]), [[0.0, 0.05 * k, 0.05 * k], [0.12 * k, 0.085 * k, 0.085 * k], [0.18 * k, 0.07 * k, 0.07 * k], [0.24 * k, 0.12 * k, 0.12 * k]], Color(0.50, 0.30, 0.19), 12, 0.02)
		T.cilindro("vidrio", q[0] + Y * 0.241 * k, 0.09 * k, 0.09 * k, 0.003, E.NEGRO, 10)
	P.lena(Vector3(1.20, 0, 0.12), 3, 0.26)
	E.arbol(Vector3(-1.24, 0, 0.30), 0.66, Color(0.38, 0.44, 0.13))
	E.arbol(Vector3(0.24, 0, -1.24), 0.74, Color(0.32, 0.42, 0.13))
	_matas([Vector2(1.32, 0.40), Vector2(0.20, 1.34), Vector2(1.16, 1.10), Vector2(-1.32, 0.66)])
	P.humo(Vector3(-0.44, 1.46, -0.46), 0.09)
	T.andamio(Vector3(-0.9, 0, 0.4), Vector3(0.2, 0, 0.4), Z * 0.14, 0.5)


## Palacio Yamato: gran salón elevado, granero, empalizada, portal y figuras de barro.
func _palacio() -> void:
	T.alto_muro = 1.1
	T.alto_techo = 2.2
	T.parte("cimiento")
	T.caja("tierra", Vector3(-1.34, 0, -1.32), Vector3(1.34, 0.05, 1.32), Color(0.62, 0.54, 0.40), 0.01)
	for x in 6:
		for z in 4:
			T.cilindro("madera", Vector3(-1.02 + x * 0.33, 0.04, -1.02 + z * 0.36), 0.046, 0.042, 0.40, E.S.marco, 9)
	T.caja("madera", Vector3(-1.14, 0.42, -1.14), Vector3(0.76, 0.48, 0.26), E.S.muro_c[1])
	E.nave(Vector3(-0.96, 0.48, -0.98), Vector3(0.58, 1.10, 0.02), X)
	T.parte("detalle")
	E.puerta(Vector3(-0.19, 0.48, 0.035), X, Z, 0.32, 0.46)
	for x: float in [-0.74, -0.48, 0.12, 0.38]:
		E.ventana(Vector3(x, 0.82, 0.035), X, Z, 0.17, 0.17)
	E.ventana(Vector3(0.60, 0.78, -0.48), -Z, X, 0.22, 0.17)
	E.placa("equipo", Vector3(0.605, 1.28, -0.48), -Z, X, 0.32, 0.30, 0.02, Piezas.EQUIPO)
	for x in 13:
		var px := -1.12 + x * 0.155
		if absf(px + 0.19) > 0.20:
			T.viga(Vector3(px, 0.48, 0.24), Vector3(px, 0.66, 0.24), 0.026, E.S.marco)
	for q: Vector2 in [Vector2(-1.14, -0.40), Vector2(0.02, 0.76)]:
		T.viga(Vector3(q.x, 0.66, 0.24), Vector3(q.y, 0.66, 0.24), 0.028, E.S.marco)
	T.viga(Vector3(0.74, 0.66, 0.24), Vector3(0.74, 0.66, -1.14), 0.028, E.S.marco)
	for z in 8:
		T.viga(Vector3(0.74, 0.48, 0.22 - z * 0.19), Vector3(0.74, 0.66, 0.22 - z * 0.19), 0.026, E.S.marco)
	for x: float in [-0.98, 0.60]:
		E.tapiz(Vector3(x, 0.44, 0.28), X, Z, 0.15, 0.36)
	for i in 6:
		T.caja("madera", Vector3(-0.36, 0.05, 0.26 + i * 0.065), Vector3(-0.02, 0.42 - i * 0.066, 0.325 + i * 0.065), T.tono(E.S.muro_c[2], 0.08))
	# granero elevado
	var c := Vector3(0.94, 0.05, 0.52)
	for q: Vector2 in [Vector2(-0.18, -0.2), Vector2(0.18, -0.2), Vector2(-0.18, 0.2), Vector2(0.18, 0.2)]:
		T.cilindro("madera", c + Vector3(q.x, 0, q.y), 0.032, 0.030, 0.30, E.S.marco, 8)
		T.cilindro("madera", c + Vector3(q.x, 0.27, q.y), 0.065, 0.065, 0.02, E.S.muro_c[0], 10) # disco contra ratones
	E.nave(c + Vector3(-0.23, 0.30, -0.26), c + Vector3(0.23, 0.58, 0.26), Z)
	T.parte("detalle")
	E.placa("vidrio", c + Vector3(0, 0.42, 0.265), X, Z, 0.15, 0.20, 0.014, E.NEGRO)
	T.viga(c + Vector3(-0.05, 0, 0.52), c + Vector3(-0.05, 0.32, 0.29), 0.022, Piezas.TABLA)
	T.viga(c + Vector3(0.05, 0, 0.52), c + Vector3(0.05, 0.32, 0.29), 0.022, Piezas.TABLA)
	# empalizada y portal
	T.parte("muro")
	for i in 38:
		var x := -1.34 + i * 0.0725
		if absf(x + 0.19) > 0.30:
			T.cilindro("madera", Vector3(x, 0, 1.34), 0.032, 0.026, T.rng.randf_range(0.26, 0.32), T.tono(E.S.muro_c[i % 3], 0.12), 7)
	T.parte("detalle")
	_portal(Vector3(-0.19, 0, 1.30), 0.50, 0.66, Color(0.58, 0.40, 0.24))
	E.tapiz(Vector3(-0.19, 0.50, 1.33), X, Z, 0.26, 0.14)
	for q: Vector2 in [Vector2(-0.86, 0.80), Vector2(-0.68, 0.92), Vector2(-1.04, 0.92)]: # figuras de barro
		var p := Vector3(q.x, 0.05, q.y)
		T.cilindro("cal", p, 0.052, 0.045, 0.16, Color(0.70, 0.40, 0.24), 10)
		T.torno("cal", Transform3D(Basis(), p), [[0.16, 0.07, 0.07], [0.26, 0.045, 0.045]], Color(0.70, 0.40, 0.24), 10)
		T.bola("cal", Transform3D(Basis(), p + Y * 0.31), Vector3(0.045, 0.055, 0.045), Color(0.74, 0.44, 0.27), 9)
		T.miembro("cal", p + Vector3(-0.045, 0.24, 0), p + Vector3(-0.10, 0.16, 0.02), 0.018, 0.014, Color(0.70, 0.40, 0.24))
		T.miembro("cal", p + Vector3(0.045, 0.24, 0), p + Vector3(0.09, 0.32, 0.02), 0.018, 0.014, Color(0.70, 0.40, 0.24))
	P.hoguera(Vector3(0.30, 0.05, 0.86), 0.11)
	E.armero(Vector3(0.34, 0.05, 0.42), X, Z, 0.36)
	E.arbol(Vector3(1.10, 0.05, -1.06), 0.76, Color(0.22, 0.40, 0.13))
	T.andamio(Vector3(-0.9, 0.1, 0.28), Vector3(0.6, 0.1, 0.28), Z * 0.14, 0.95)


## Palacio Heian: salón central de corteza de ciprés, corredor y pabellón sobre el estanque, puente rojo, cerezos y arce.
func _heian() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 2.0
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.38, 0, -1.38), Vector3(1.38, 0.03, 1.38), Color(0.74, 0.71, 0.63))
	T.caja("madera", Vector3(-1.16, 0.12, -1.20), Vector3(0.50, 0.19, 0.18), Color(0.46, 0.31, 0.20))
	for x in 6:
		T.cilindro("piedra", Vector3(-1.10 + x * 0.31, 0.03, 0.14), 0.04, 0.036, 0.10, Piezas.PIEDRA[0], 8)
	for z in 5:
		T.cilindro("piedra", Vector3(0.45, 0.03, -1.14 + z * 0.31), 0.04, 0.036, 0.10, Piezas.PIEDRA[0], 8)
	E.nave(Vector3(-0.98, 0.19, -1.04), Vector3(0.32, 0.88, -0.10), X, 1.05)
	E.galeria(Vector3(-1.06, 0.19, -0.10), X, Z, 1.46, 0.58, 6, 0.20)
	T.parte("detalle")
	for i in 7:
		var x := -0.89 + i * 0.187
		if i == 3:
			E.puerta(Vector3(x, 0.19, -0.085), X, Z, 0.18, 0.46)
		else:
			E.ventana(Vector3(x, 0.45, -0.09), X, Z, 0.145, 0.42)
	for z: float in [-0.28, -0.56, -0.84]:
		E.ventana(Vector3(0.335, 0.48, z), -Z, X, 0.19, 0.38)
	for i in 3: # cortinas
		E.tapiz(Vector3(-0.81 + i * 0.486, 0.71, 0.125), X, Z, 0.30, 0.15)
	_gradas(Vector3(-0.33, 0.19, 0.18), 0.40, 0.16, Color(0.52, 0.36, 0.23), 4, 0.055)
	# corredor hacia el pabellón
	T.parte("cimiento")
	T.caja("madera", Vector3(0.50, 0.14, -0.72), Vector3(0.96, 0.18, -0.52), Color(0.46, 0.31, 0.20))
	T.caja("madera", Vector3(0.84, 0.14, -0.72), Vector3(1.04, 0.18, 0.40), Color(0.46, 0.31, 0.20))
	T.parte("muro")
	for z: float in [-0.66, -0.36, -0.06, 0.24]:
		for x: float in [0.86, 1.02]:
			T.cilindro("madera", Vector3(x, 0.03, z), 0.022, 0.020, 0.46, E.S.marco, 8)
	E.S.forma = "dos"
	E.tejado(Vector3(0.82, 0.48, -0.76), Vector3(1.06, 0.48, 0.34), Z, 0.14, 0.05, 0.04)
	E.S.forma = "curva"
	# estanque
	T.parte("cimiento")
	T.cilindro("vidrio", Vector3(0.66, 0.031, 0.84), 0.52, 0.52, 0.006, Color(0.16, 0.34, 0.36), 30)
	T.cilindro("vidrio", Vector3(0.10, 0.031, 0.98), 0.32, 0.32, 0.006, Color(0.16, 0.34, 0.36), 26)
	T.parte("detalle")
	for i in 30:
		var a := TAU * i / 30
		var p := Vector3(0.66 + cos(a) * 0.54, 0.03, 0.84 + sin(a) * 0.54)
		if (p - Vector3(0.10, 0.03, 0.98)).length() > 0.34:
			T.bola("piedra", Transform3D(Basis(Y, a), p), Vector3(0.06, 0.04, 0.045), T.tono(Color(0.46, 0.46, 0.44), 0.12), 7)
		p = Vector3(0.10 + cos(a) * 0.34, 0.03, 0.98 + sin(a) * 0.34)
		if (p - Vector3(0.66, 0.03, 0.84)).length() > 0.54 and i % 2 == 0:
			T.bola("piedra", Transform3D(Basis(Y, a), p), Vector3(0.06, 0.04, 0.045), T.tono(Color(0.46, 0.46, 0.44), 0.12), 7)
	var k := Vector3(0.94, 0.03, 0.56) # pabellón del agua
	T.caja("madera", k + Vector3(-0.21, 0.10, -0.21), k + Vector3(0.21, 0.14, 0.21), Color(0.46, 0.31, 0.20))
	for q: Vector2 in [Vector2(-0.17, -0.17), Vector2(0.17, -0.17), Vector2(-0.17, 0.17), Vector2(0.17, 0.17)]:
		T.cilindro("madera", k + Vector3(q.x, 0, q.y), 0.024, 0.022, 0.52, E.S.marco, 8)
	E.curva(k + Vector3(-0.19, 0.52, -0.19), k + Vector3(0.19, 0.52, 0.19), 0.30, 0.11, 0.14, 0.06)
	E.piramide(k + Vector3(-0.19, 0.52, -0.19), k + Vector3(0.19, 0.52, 0.19), 0.30, 0.11)
	E.recta()
	T.parte("detalle")
	T.torno("oro", Transform3D(Basis(), k + Y * 0.80), [[0.0, 0.03, 0.03], [0.04, 0.04, 0.04], [0.10, 0.004, 0.004]], E.ORO, 8)
	var rojo := Color(0.68, 0.16, 0.08)
	for i in 9: # puente
		var g := PI * i / 8
		T.bloque("madera", Transform3D(Basis(Z, cos(g) * 0.5), Vector3(0.10 + i * 0.066, 0.05 + sin(g) * 0.13, 0.98)), Vector3(0.080, 0.03, 0.20), rojo)
		for s: float in [-0.10, 0.10]:
			T.viga(Vector3(0.10 + i * 0.066, 0.06 + sin(g) * 0.13, 0.98 + s), Vector3(0.10 + i * 0.066, 0.17 + sin(g) * 0.13, 0.98 + s), 0.016, rojo)
			if i < 8:
				var g2 := PI * (i + 1) / 8
				T.viga(Vector3(0.10 + i * 0.066, 0.17 + sin(g) * 0.13, 0.98 + s), Vector3(0.166 + i * 0.066, 0.17 + sin(g2) * 0.13, 0.98 + s), 0.018, rojo)
	_ciruelo(Vector3(-1.10, 0.03, 0.56), 0.74)
	_ciruelo(Vector3(-0.62, 0.03, 1.16), 0.62)
	_ciruelo(Vector3(1.22, 0.03, 1.22), 0.56, Color(0.68, 0.16, 0.08))
	_pino(Vector3(1.16, 0.03, -1.12), 0.86)
	_pino(Vector3(-1.18, 0.03, 1.14), 0.60)
	_linterna(Vector3(-0.72, 0.03, 0.52), 1.4)
	_linterna(Vector3(0.10, 0.03, 0.50), 1.4)
	T.andamio(Vector3(-0.98, 0, 0.12), Vector3(0.32, 0, 0.12), Z * 0.18, 0.95)


## Residencia samurái: muro encalado con portada, casa de dos plantas, torre del tambor y patio de armas.
func _residencia() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.4
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.03, 1.40), Color(0.66, 0.62, 0.53))
	T.caja("piedra", Vector3(-1.18, 0.03, -1.22), Vector3(0.60, 0.12, 0.24), Color(0.42, 0.42, 0.40))
	E.nave(Vector3(-1.08, 0.12, -1.12), Vector3(0.46, 0.76, 0.10), X, 0.62) # planta baja
	T.parte("muro")
	E.cuerpo(Vector3(-0.84, 0.92, -0.92), Vector3(0.20, 1.40, -0.18))
	E.cubierta(Vector3(-0.84, 1.40, -0.92), Vector3(0.20, 1.40, -0.18), X, 0.50)
	T.parte("detalle")
	for i in 5:
		E.ventana(Vector3(-0.70 + i * 0.19, 1.20, -0.165), X, Z, 0.13, 0.17)
	for z: float in [-0.38, -0.68]:
		E.ventana(Vector3(0.215, 1.20, z), -Z, X, 0.15, 0.17)
	for x: float in [-0.90, -0.68, 0.06, 0.28]:
		E.ventana(Vector3(x, 0.40, 0.115), X, Z, 0.17, 0.24)
	for z: float in [-0.14, -0.44, -0.74]:
		E.ventana(Vector3(0.475, 0.42, z), -Z, X, 0.18, 0.22)
	# zaguán con frontón curvo
	T.parte("muro")
	for x: float in [-0.52, -0.10]:
		T.cilindro("madera", Vector3(x, 0.03, 0.46), 0.034, 0.030, 0.58, E.S.marco, 9)
	T.viga(Vector3(-0.58, 0.60, 0.46), Vector3(-0.04, 0.60, 0.46), 0.046, E.S.marco)
	T.parte("techo")
	for i in 12: # arco de teja
		var a := -1.0 + i / 6.0
		var b := a + 1.0 / 6.0
		var ya := 0.66 + 0.19 * (0.5 + 0.5 * cos(a * PI)) + 0.03 * absf(a)
		var yb := 0.66 + 0.19 * (0.5 + 0.5 * cos(b * PI)) + 0.03 * absf(b)
		var pa := Vector3(-0.31 + a * 0.38, ya, 0.56)
		var pb := Vector3(-0.31 + b * 0.38, yb, 0.56)
		T.cara("teja", [pa, pb, pb - Z * 0.46, pa - Z * 0.46], E.S.techo_c[i % 2], [X, Y, Z, X], 0.3)
		T.cara("teja", [pa - Z * 0.46, pb - Z * 0.46, pb, pa], E.S.techo_c[0], [X, Y, Z, X], 0.3)
		T.viga(pa, pb, 0.036, E.S.lima_c, "teja")
		T.miembro("teja", (pa + pb) / 2.0 + Y * 0.012, (pa + pb) / 2.0 + Y * 0.012 - Z * 0.44, 0.018, 0.018, E.S.techo_c[2])
	T.parte("detalle")
	E.placa("equipo", Vector3(-0.31, 0.71, 0.52), X, Z, 0.26, 0.13, 0.014, Piezas.EQUIPO)
	T.bola("oro", Transform3D(Basis(), Vector3(-0.31, 0.71, 0.535)), Vector3(0.036, 0.036, 0.010), E.ORO, 10)
	E.puerta(Vector3(-0.31, 0.12, 0.115), X, Z, 0.30, 0.42)
	# torre del tambor
	var t := Vector3(0.98, 0.03, -0.86)
	T.parte("cimiento")
	for f in 5:
		var r := 0.34 - f * 0.018
		T.caja("piedra", t + Vector3(-r, f * 0.07, -r), t + Vector3(r, f * 0.07 + 0.07, r), Piezas.PIEDRA[1])
		T.aparejo("piedra", t + Vector3(-r, f * 0.07, r), X, Z, r * 2, 0.07, 0.07, 0.14, Piezas.PIEDRA, 0.02)
		T.aparejo("piedra", t + Vector3(r, f * 0.07, r), -Z, X, r * 2, 0.07, 0.07, 0.14, Piezas.PIEDRA, 0.02)
	T.parte("muro")
	E.cuerpo(t + Vector3(-0.24, 0.35, -0.24), t + Vector3(0.24, 1.02, 0.24))
	T.caja("madera", t + Vector3(-0.30, 1.02, -0.30), t + Vector3(0.30, 1.06, 0.30), E.S.marco)
	for q: Vector2 in [Vector2(-0.24, 0.24), Vector2(0.24, 0.24), Vector2(0.24, -0.24), Vector2(-0.24, -0.24)]:
		T.viga(t + Vector3(q.x, 1.06, q.y), t + Vector3(q.x, 1.40, q.y), 0.034, E.S.marco)
	T.torno("equipo", Transform3D(Basis(X, PI / 2), t + Vector3(0, 1.22, -0.10)), [[0.0, 0.09, 0.09], [0.10, 0.115, 0.115], [0.20, 0.09, 0.09], [0.205, 0.01, 0.01]], Piezas.EQUIPO, 14)
	for q: float in [1.10, 1.17]:
		T.viga(t + Vector3(-0.28, q, 0.28), t + Vector3(0.28, q, 0.28), 0.016, E.S.marco * 1.5)
		T.viga(t + Vector3(0.28, q, 0.28), t + Vector3(0.28, q, -0.28), 0.016, E.S.marco * 1.5)
	E.curva(t + Vector3(-0.26, 1.40, -0.26), t + Vector3(0.26, 1.40, 0.26), 0.40, 0.12, 0.14, 0.08)
	E.piramide(t + Vector3(-0.26, 1.40, -0.26), t + Vector3(0.26, 1.40, 0.26), 0.40, 0.12)
	E.recta()
	# muro y portada
	E.S.muro = "estuco"
	T.parte("muro")
	for q: Array in [[Vector3(-1.38, 0.03, 1.22), Vector3(-0.66, 0.40, 1.32)], [Vector3(0.04, 0.03, 1.22), Vector3(1.38, 0.40, 1.32)], [Vector3(1.28, 0.03, -0.34), Vector3(1.38, 0.40, 1.32)]]:
		T.caja("cal", q[0], q[1], E.S.muro_c[0])
		T.caja("piedra", (q[0] as Vector3) - Vector3(0.01, 0, 0.01), Vector3(q[1].x + 0.012, 0.13, q[1].z + 0.012), Color(0.40, 0.40, 0.38))
	T.parte("techo")
	for q: Array in [[Vector3(-1.40, 0.44, 1.27), X, 0.76], [Vector3(0.02, 0.44, 1.27), X, 1.38], [Vector3(1.33, 0.44, -0.36), Z, 1.70]]:
		for s: float in [-1.0, 1.0]:
			var v: Vector3 = X if q[1] == Z else Z
			T.faldon(q[0], q[1], (v * s - Y * 0.7).normalized(), q[2], 0.10, E.S.techo_c, 0.05, 0.045)
	T.parte("muro")
	for x: float in [-0.62, 0.0]:
		T.viga(Vector3(x, 0.03, 1.27), Vector3(x, 0.60, 1.27), 0.075, E.S.marco * 1.4)
	T.viga(Vector3(-0.72, 0.60, 1.27), Vector3(0.10, 0.60, 1.27), 0.07, E.S.marco * 1.4)
	E.tejado(Vector3(-0.70, 0.64, 1.12), Vector3(0.08, 0.64, 1.38), X, 0.17, 0.06, 0.06)
	T.parte("detalle")
	E.puerta(Vector3(-0.31, 0.03, 1.28), X, Z, 0.46, 0.50)
	for x: float in [0.36, 0.80]:
		E.bandera(Vector3(x, 0.03, 1.06), 0.90)
	E.armero(Vector3(0.74, 0.03, 0.30), X, Z, 0.40)
	E.diana(Vector3(1.10, 0.03, 0.20), 0.9, 0.15)
	_pino(Vector3(-1.12, 0.03, 0.72), 0.80)
	_pino(Vector3(1.02, 0.03, 0.80), 0.60)
	_linterna(Vector3(-0.72, 0.03, 0.70), 1.4)
	_linterna(Vector3(0.12, 0.03, 0.70), 1.4)
	for i in 4:
		T.penasco(Vector3(-0.31 + 0.05 * (i % 2), 0.03, 0.62 + i * 0.13), Vector3(0.08, 0.018, 0.06), Color(0.46, 0.46, 0.44))
	T.andamio(Vector3(-1.0, 0, 0.14), Vector3(0.46, 0, 0.14), Z * 0.18, 1.1)


## Ayuntamiento Meiji: tablas pintadas y molduras blancas, soportal, torre del reloj y farolas de gas.
func _reloj() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.5
	var blanco: Color = E.S.marco
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.40), Vector3(1.42, 0.035, 1.42), Color(0.54, 0.53, 0.50))
	T.caja("hoja", Vector3(-1.40, 0.03, 0.62), Vector3(-0.44, 0.045, 1.40), Color(0.28, 0.44, 0.16))
	T.caja("hoja", Vector3(0.40, 0.03, 0.62), Vector3(1.40, 0.045, 1.40), Color(0.28, 0.44, 0.16))
	var a := Vector3(-1.20, 0.04, -1.10)
	var b := Vector3(1.16, 1.12, 0.02)
	E.zocalo(a, b, 0.14)
	E.nave(a + Y * 0.12, b, X, 0.62)
	T.parte("muro")
	for y: float in [0.60, 1.07]:
		T.caja("cal", Vector3(a.x - 0.01, y, b.z), Vector3(b.x + 0.04, y + 0.05, b.z + 0.04), blanco)
		T.caja("cal", Vector3(b.x, y, a.z), Vector3(b.x + 0.04, y + 0.05, b.z + 0.04), blanco)
	T.parte("detalle")
	for i in 9:
		var x := -1.06 + i * 0.26
		if absf(x + 0.02) < 0.36:
			continue
		E.ventana(Vector3(x, 0.84, b.z + 0.02), X, Z, 0.15, 0.24)
		E.ventana(Vector3(x, 0.38, b.z + 0.02), X, Z, 0.15, 0.24)
	for z: float in [-0.16, -0.42, -0.68, -0.94]:
		E.ventana(Vector3(b.x + 0.02, 0.84, z), -Z, X, 0.15, 0.24)
		E.ventana(Vector3(b.x + 0.02, 0.38, z), -Z, X, 0.15, 0.24)
	# cuerpo central con torre
	var t := Vector3(-0.02, 0.04, 0.0)
	T.parte("muro")
	E.cuerpo(t + Vector3(-0.36, 0.0, -0.36), t + Vector3(0.36, 1.24, 0.26))
	T.caja("cal", t + Vector3(-0.40, 1.22, -0.40), t + Vector3(0.40, 1.29, 0.31), blanco)
	E.cuerpo(t + Vector3(-0.24, 1.29, -0.24), t + Vector3(0.24, 1.84, 0.20))
	T.caja("cal", t + Vector3(-0.28, 1.80, -0.28), t + Vector3(0.28, 1.86, 0.24), blanco)
	T.parte("techo")
	E.S.lima_c = Color(0.40, 0.20, 0.14)
	E.S.techo_c = [Color(0.42, 0.20, 0.14), Color(0.38, 0.18, 0.12), Color(0.52, 0.27, 0.19)]
	E.piramide(t + Vector3(-0.27, 1.86, -0.27), t + Vector3(0.27, 1.86, 0.23), 0.42, 0.05)
	T.parte("detalle")
	T.viga(t + Vector3(0, 2.26, -0.02), t + Vector3(0, 2.44, -0.02), 0.016, E.ORO, "oro")
	E.reloj(t + Vector3(0, 1.56, 0.22), X, Z, 0.155)
	E.reloj(t + Vector3(0.26, 1.56, -0.02), -Z, X, 0.155)
	for x: float in [-0.18, 0.02, 0.20]:
		E.ventana(t + Vector3(x, 0.84, 0.28), X, Z, 0.13, 0.26)
	# porche
	T.caja("cal", t + Vector3(-0.32, 0.0, 0.26), t + Vector3(0.32, 0.10, 0.52), Color(0.62, 0.60, 0.55))
	for x: float in [-0.28, -0.10, 0.10, 0.28]:
		T.cilindro("cal", t + Vector3(x, 0.10, 0.48), 0.028, 0.024, 0.44, blanco, 10)
	T.caja("cal", t + Vector3(-0.34, 0.54, 0.24), t + Vector3(0.34, 0.61, 0.55), blanco)
	E.placa("equipo", t + Vector3(0, 0.575, 0.55), X, Z, 0.62, 0.045, 0.014, Piezas.EQUIPO)
	for i in 11:
		T.viga(t + Vector3(-0.32 + i * 0.064, 0.61, 0.52), t + Vector3(-0.32 + i * 0.064, 0.70, 0.52), 0.014, blanco, "cal")
	T.viga(t + Vector3(-0.33, 0.70, 0.52), t + Vector3(0.33, 0.70, 0.52), 0.020, blanco, "cal")
	E.puerta(t + Vector3(0, 0.10, 0.28), X, Z, 0.26, 0.38)
	_gradas(t + Vector3(0, 0.10, 0.52), 0.40, 0.10, Color(0.62, 0.60, 0.55), 3, 0.05)
	for x: float in [-0.30, 0.30]:
		E.tapiz(t + Vector3(x, 1.14, 0.285), X, Z, 0.10, 0.36)
	for x: float in [-0.80, 0.76]:
		E.chimenea(Vector3(x, 1.28, -0.54), 0.30, 0.15, 2)
	E.bandera(Vector3(-0.66, 0.04, 0.84), 0.90)
	E.bandera(Vector3(0.62, 0.04, 0.84), 0.90)
	for q: Vector2 in [Vector2(-0.36, 1.20), Vector2(0.32, 1.20)]:
		E.farola(Vector3(q.x, 0.04, q.y))
	_ciruelo(Vector3(-1.10, 0.04, 0.98), 0.70)
	_ciruelo(Vector3(1.10, 0.04, 1.06), 0.64)
	_pino(Vector3(0.80, 0.04, 1.26), 0.50)
	_pino(Vector3(-0.76, 0.04, 1.26), 0.46)
	P.humo(Vector3(0.76, 1.62, -0.54), 0.06)
	T.andamio(Vector3(-1.2, 0, 0.06), Vector3(1.1, 0, 0.06), Z * 0.22, 1.1)


## Centro cívico: cuerpo de cristal con celosía de vigas de madera, torre de oficinas, gran alero y plaza con cerezos.
func _civico() -> void:
	T.alto_muro = 1.5
	T.alto_techo = 2.2
	var madera: Color = E.S.marco * 1.3
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.60, 0.60, 0.58))
	for i in 10:
		for j in 4:
			T.caja("piedra", Vector3(-1.40 + i * 0.281, 0.03, 0.30 + j * 0.277), Vector3(-1.40 + i * 0.281 + 0.274, 0.036, 0.30 + j * 0.277 + 0.27), T.tono(Color(0.66, 0.66, 0.64), 0.04))
	T.parte("muro")
	T.caja("vidrio", Vector3(0.34, 0.03, -1.22), Vector3(1.18, 2.02, -0.42), Color(0.20, 0.32, 0.40)) # torre
	for f in 11:
		T.caja("cal", Vector3(0.32, 0.03 + f * 0.198, -1.24), Vector3(1.20, 0.09 + f * 0.198, -0.40), Color(0.90, 0.90, 0.88))
	for i in 7:
		T.viga(Vector3(0.36 + i * 0.137, 0.05, -0.40), Vector3(0.36 + i * 0.137, 2.05, -0.40), 0.018, madera)
		T.viga(Vector3(1.20, 0.05, -0.44 - i * 0.127), Vector3(1.20, 2.05, -0.44 - i * 0.127), 0.018, madera)
	T.caja("vidrio", Vector3(-1.20, 0.03, -1.12), Vector3(0.62, 0.84, 0.02), Color(0.22, 0.36, 0.43)) # sala
	T.caja("cal", Vector3(-1.22, 0.38, -1.14), Vector3(0.64, 0.44, 0.04), Color(0.90, 0.90, 0.88))
	T.parte("detalle")
	for i in 14: # celosía de vigas cruzadas
		var x := -1.20 + i * 0.13
		T.viga(Vector3(x, 0.05, 0.10), Vector3(minf(x + 0.26, 0.62), 0.84 if x + 0.26 <= 0.62 else 0.05 + 0.79 * (0.62 - x) / 0.26, 0.10), 0.022, madera)
		T.viga(Vector3(x + 0.13, 0.05, 0.12), Vector3(maxf(x - 0.13, -1.20), 0.84 if x - 0.13 >= -1.20 else 0.05 + 0.79 * (x + 1.33) / 0.26, 0.12), 0.022, madera * 0.85) if absf(x + 0.29) > 0.24 else null
	for i in 9:
		var z := 0.02 - i * 0.05
		T.viga(Vector3(0.68, 0.05, z), Vector3(0.68, 0.84, z), 0.018, madera) if z > -0.40 else null
	T.parte("techo")
	T.caja("cal", Vector3(-1.32, 0.84, -1.22), Vector3(0.78, 0.92, 0.36), Color(0.90, 0.90, 0.88))
	T.caja("madera", Vector3(-1.30, 0.825, -1.20), Vector3(0.76, 0.84, 0.34), madera)
	T.caja("equipo", Vector3(-1.335, 0.855, 0.355), Vector3(0.795, 0.905, 0.372), Piezas.EQUIPO)
	T.caja("equipo", Vector3(0.775, 0.855, -0.40), Vector3(0.795, 0.905, 0.372), Piezas.EQUIPO)
	T.caja("hoja", Vector3(-1.22, 0.92, -1.12), Vector3(-0.44, 0.94, 0.22), Color(0.30, 0.46, 0.18))
	for i in 5:
		for j in 2:
			T.bloque("vidrio", Transform3D(Basis(X, 0.35), Vector3(-0.28 + j * 0.30, 0.98, -0.96 + i * 0.26)), Vector3(0.27, 0.014, 0.20), Color(0.08, 0.14, 0.30))
	T.caja("equipo", Vector3(0.31, 1.96, -1.25), Vector3(1.21, 2.09, -0.39), Piezas.EQUIPO)
	E.azotea(Vector3(0.32, 2.09, -1.24), Vector3(1.20, 2.09, -0.40), Color(0.46, 0.46, 0.46), 0.04)
	T.parte("detalle")
	T.cilindro("cal", Vector3(0.76, 2.10, -0.82), 0.24, 0.24, 0.012, Color(0.30, 0.44, 0.32), 24) # helipuerto
	P.aro(Vector3(0.76, 2.115, -0.82), 0.19, 0.022, Color(0.94, 0.94, 0.90), "cal")
	T.viga(Vector3(1.08, 2.10, -1.12), Vector3(1.08, 2.46, -1.12), 0.016, Color(0.80, 0.20, 0.14), "acero")
	for x: float in [-1.22, -0.70, 0.12, 0.66]: # pilares del alero
		T.viga(Vector3(x, 0.03, 0.30), Vector3(x, 0.84, 0.30), 0.034, madera)
	for x: float in [-0.38, -0.20]:
		E.puerta(Vector3(x, 0.03, 0.03), X, Z, 0.16, 0.30)
	_portal(Vector3(-0.29, 0.036, 0.98), 0.46, 0.58, Color(0.70, 0.16, 0.09))
	for i in 5:
		E.bandera(Vector3(0.22 + i * 0.13, 0.036, 0.62), 0.64)
	T.caja("cal", Vector3(0.56, 0.036, 0.88), Vector3(1.26, 0.08, 1.24), Color(0.80, 0.80, 0.78)) # estanque
	T.caja("vidrio", Vector3(0.60, 0.078, 0.92), Vector3(1.22, 0.086, 1.20), Color(0.18, 0.40, 0.46))
	T.penasco(Vector3(0.80, 0.08, 1.06), Vector3(0.08, 0.10, 0.06), Color(0.42, 0.44, 0.43))
	T.penasco(Vector3(1.04, 0.08, 1.02), Vector3(0.06, 0.06, 0.05), Color(0.46, 0.48, 0.46))
	_ciruelo(Vector3(-1.16, 0.036, 0.72), 0.58)
	_ciruelo(Vector3(-0.86, 0.036, 1.16), 0.52)
	_ciruelo(Vector3(1.22, 0.036, 0.50), 0.50)
	_bambu(Vector3(-1.24, 0.036, 1.22), 0.46)
	P.coche(Vector3(0.24, 0.036, 1.24))
	E.farola(Vector3(-0.60, 0.036, 0.62))
	T.andamio(Vector3(-1.2, 0, 0.14), Vector3(0.62, 0, 0.14), Z * 0.14, 0.8)
