extends RefCounted
## Casa de los franceses en las seis edades: tienda de pieles magdaleniense, casa gala con granero en alto, casa medieval de
## piedra con torrecilla, palacete renacentista del Loira, edificio parisino con mansarda y villa moderna sobre pilares.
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
	for edad in range(1, 7):
		r["building/house_francia" + ("" if edad == 1 else "_age%d" % edad)] = {}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	[_tienda, _gala, _medieval, _renacentista, _parisina, _moderna][E.edad - 1].call()


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.07, Color(0.23, 0.37, 0.11), 40, flor)


## Tienda larga de pieles, losa con pinturas de animales, piel tensada a secar y hogar.
func _tienda() -> void:
	T.alto_muro = 0.55
	T.alto_techo = 1.15
	E.choza(Vector3(-0.10, 0, -0.26), 0.74, 1.34, 0.1)
	T.parte("detalle")
	T.penasco(Vector3(-0.66, 0, 0.62), Vector3(0.21, 0.52, 0.12), Color(0.60, 0.54, 0.44), "piedra", 0.35, 0.10)
	var ocre := Color(0.50, 0.16, 0.07)
	var b := Vector3(-0.66, 0.24, 0.755) # bisonte pintado
	T.bola("cal", Transform3D(Basis(), b), Vector3(0.095, 0.055, 0.016), ocre, 10)
	T.bola("cal", Transform3D(Basis(), b + Vector3(0.055, 0.03, 0.0)), Vector3(0.05, 0.05, 0.016), ocre * 0.7, 10)
	for x: float in [-0.065, -0.03, 0.035, 0.065]:
		T.viga(b + Vector3(x, -0.03, 0.006), b + Vector3(x, -0.10, 0.006), 0.016, ocre, "cal")
	var m0 := Vector3(0.16, 0, 0.74) # bastidor con una piel
	var m1 := Vector3(0.58, 0, 0.60)
	for q: Vector3 in [m0, m1]:
		T.viga(q, q + Y * 0.50, 0.03, Piezas.TABLA)
	for y: float in [0.07, 0.46]:
		T.viga(m0 + Y * y, m1 + Y * y, 0.026, Piezas.TABLA)
	var u := (m1 - m0).normalized()
	T.bloque("cuero", Transform3D(Basis(u, Y, u.cross(Y)), (m0 + m1) / 2 + Y * 0.265), Vector3(0.32, 0.31, 0.014), Color(0.72, 0.57, 0.40), 0.02)
	T.bloque("equipo", Transform3D(Basis(u, Y, u.cross(Y)), (m0 + m1) / 2 + Y * 0.265), Vector3(0.10, 0.12, 0.020), Piezas.EQUIPO, 0.008)
	P.hoguera(Vector3(0.78, 0, 0.16), 0.09)
	P.lena(Vector3(0.62, 0, -0.62), 3, 0.24)
	for s: float in [-1.0, 1.0]: # cuerna sobre la boca
		var o := Vector3(0.66, 1.06, -0.26)
		for k in 3:
			T.miembro("cal", o + Z * s * 0.06 * k + Y * 0.05 * k, o + Z * s * 0.06 * (k + 1) + Y * 0.05 * (k + 1.6), 0.014, 0.010, Color(0.82, 0.74, 0.58))
			T.viga(o + Z * s * 0.06 * (k + 1) + Y * 0.05 * (k + 1), o + Z * s * (0.06 * k + 0.02) + Y * (0.05 * k + 0.15), 0.013, Color(0.82, 0.74, 0.58), "cal")
	_matas([Vector2(-0.86, 0.32), Vector2(0.80, -0.30), Vector2(-0.30, 0.82), Vector2(0.86, 0.50)])
	P.humo(Vector3(-0.10, 1.16, -0.26), 0.06)
	T.andamio(Vector3(-0.72, 0, 0.36), Vector3(0.50, 0, 0.36), Z * 0.12, 0.42)


## Casa gala de cubierta a cuatro aguas, granero sobre postes, tonel y cerca de mimbre.
func _gala() -> void:
	T.alto_muro = 0.52
	T.alto_techo = 1.36
	E.pabellon(Vector3(-0.80, 0, -0.74), Vector3(0.34, 0.50, 0.14), X)
	T.parte("detalle")
	E.puerta(Vector3(-0.24, 0.02, 0.17), X, Z, 0.24, 0.40)
	E.ventana(Vector3(0.12, 0.30, 0.165), X, Z, 0.15, 0.15)
	E.ventana(Vector3(0.365, 0.30, -0.30), -Z, X, 0.15, 0.15)
	for x: float in [-0.64, -0.46]:
		P.escudo(Vector3(x, 0.30, 0.18), Z, 0.085)
	for s: float in [-1.0, 1.0]: # cabezas de caballo talladas en la cumbrera
		var q := Vector3(-0.23 + s * 0.16, 1.06, -0.30)
		T.viga(q, q + Vector3(s * 0.07, 0.20, 0), 0.034, Piezas.ROBLE * 1.3)
		T.viga(q + Vector3(s * 0.07, 0.20, 0), q + Vector3(s * 0.14, 0.17, 0), 0.030, Piezas.ROBLE * 1.3)
	var g := Vector3(0.68, 0, -0.42) # granero en alto
	T.parte("varas")
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		T.viga(g + Vector3(q.x * 0.17, 0, q.y * 0.17), g + Vector3(q.x * 0.17, 0.28, q.y * 0.17), 0.05, Piezas.TABLA)
		T.cilindro("piedra", g + Vector3(q.x * 0.17, 0.24, q.y * 0.17), 0.06, 0.06, 0.025, Piezas.PIEDRA[0], 10)
	T.parte("muro")
	T.caja("madera", g + Vector3(-0.22, 0.28, -0.22), g + Vector3(0.22, 0.32, 0.22), Piezas.TABLA)
	E.cuerpo(g + Vector3(-0.19, 0.32, -0.19), g + Vector3(0.19, 0.56, 0.19))
	E.faldones(g + Vector3(-0.19, 0.56, -0.19), g + Vector3(0.19, 0.56, 0.19), 0.36, -1.0, 0.08)
	T.parte("detalle")
	E.placa("equipo", g + Vector3(0, 0.43, 0.205), X, Z, 0.15, 0.19, 0.02, Piezas.EQUIPO)
	for k in 5: # escalerilla
		T.viga(g + Vector3(-0.07, 0.05 + k * 0.055, 0.37 - k * 0.030), g + Vector3(0.07, 0.05 + k * 0.055, 0.37 - k * 0.030), 0.016, Piezas.TABLA * 1.3)
	for x: float in [-0.07, 0.07]:
		T.viga(g + Vector3(x, 0, 0.39), g + Vector3(x, 0.32, 0.22), 0.020, Piezas.TABLA)
	P.barril(Vector3(-0.66, 0, 0.36), 0.085, 0.19)
	P.barril(Vector3(-0.46, 0, 0.42), 0.075, 0.17)
	P.tinaja(Vector3(0.18, 0, 0.36), 0.06, Color(0.55, 0.30, 0.18))
	P.cerca(Vector3(-0.90, 0, 0.62), Vector3(-0.90, 0, 0.88), 0.17)
	P.cerca(Vector3(-0.90, 0, 0.90), Vector3(-0.20, 0, 0.90), 0.17)
	P.huerto(Vector3(-0.82, 0, 0.60), Vector3(-0.26, 0, 0.82), 6, 2, Color(0.55, 0.62, 0.30))
	P.lena(Vector3(0.44, 0, 0.46), 3, 0.24)
	_matas([Vector2(0.60, -0.16), Vector2(-0.88, 0.24), Vector2(0.10, 0.80)], Color(0.80, 0.70, 0.20))
	P.humo(Vector3(-0.23, 1.30, -0.30))
	T.andamio(Vector3(-0.80, 0, 0.16), Vector3(0.34, 0, 0.16), Z * 0.14, 0.46)


## Casa medieval de piedra clara con hastial a la calle, galería de madera, torrecilla de escalera y parra.
func _medieval() -> void:
	T.alto_muro = 0.92
	T.alto_techo = 1.62
	var a := Vector3(-0.80, 0, -0.66)
	var b := Vector3(0.16, 0.92, 0.26)
	E.pabellon(a, b, Z)
	E.torreon(Vector3(0.34, 0, 0.10), 0.225, 1.12, 0.58)
	T.parte("detalle")
	E.puerta(Vector3(-0.52, 0.0, 0.27), X, Z, 0.25, 0.38)
	E.arco(Vector3(-0.11, 0.0, 0.265), X, Z, 0.27, 0.36, Color(0.10, 0.08, 0.07), false)
	E.ventana(Vector3(-0.32, 1.10, 0.265), X, Z, 0.18, 0.22)
	var y := 0.52 # galería
	T.caja("madera", Vector3(-0.78, y, 0.26), Vector3(0.12, y + 0.03, 0.46), Piezas.TABLA)
	for i in 5:
		var x := -0.76 + i * 0.212
		T.viga(Vector3(x, y - 0.14, 0.27), Vector3(x, y, 0.43), 0.026, Piezas.ROBLE)
		T.viga(Vector3(x, y, 0.45), Vector3(x, y + 0.19, 0.45), 0.024, Piezas.ROBLE)
	for i in 13:
		T.viga(Vector3(-0.76 + i * 0.071, y, 0.45), Vector3(-0.76 + i * 0.071, y + 0.17, 0.45), 0.012, Piezas.TABLA)
	T.viga(Vector3(-0.78, y + 0.18, 0.45), Vector3(0.12, y + 0.18, 0.45), 0.026, Piezas.ROBLE)
	for x: float in [-0.58, -0.10]:
		E.ventana(Vector3(x, 0.72, 0.265), X, Z, 0.17, 0.24)
	E.tapiz(Vector3(-0.32, y + 0.16, 0.465), X, Z, 0.20, 0.30)
	for k in 3:
		E.placa("vidrio", Vector3(0.34 + 0.225 * 0.71, 0.30 + k * 0.32, 0.10 + 0.225 * 0.71), Vector3(0.707, 0, -0.707), Vector3(0.707, 0, 0.707), 0.045, 0.14, 0.012, E.NEGRO)
	E.ventana(Vector3(0.175, 0.70, -0.42), -Z, X, 0.15, 0.22)
	E.chimenea(Vector3(-0.62, 0.94, -0.42), 0.62, 0.17, 1)
	# parra sobre postes
	for q: Vector2 in [Vector2(0.44, 0.52), Vector2(0.86, 0.52), Vector2(0.44, 0.86), Vector2(0.86, 0.86)]:
		T.viga(Vector3(q.x, 0, q.y), Vector3(q.x, 0.36, q.y), 0.028, Piezas.TABLA)
	for i in 5:
		T.viga(Vector3(0.40 + i * 0.125, 0.37, 0.48), Vector3(0.40 + i * 0.125, 0.37, 0.90), 0.018, Piezas.TABLA)
	for i in 9:
		T.mata(Vector3(0.46 + (i % 3) * 0.19, 0.40, 0.55 + int(i / 3.0) * 0.15), 0.09, Color(0.26, 0.40, 0.12), 34, Color(0.34, 0.10, 0.28))
	P.barril(Vector3(0.62, 0, 0.66), 0.07, 0.17)
	P.barril(Vector3(-0.80, 0, 0.60), 0.08, 0.19)
	P.barril(Vector3(-0.62, 0, 0.72), 0.08, 0.19)
	P.lena(Vector3(0.40, 0, -0.52), 3, 0.24)
	_matas([Vector2(-0.86, 0.36), Vector2(0.70, 0.0), Vector2(-0.24, 0.62), Vector2(0.10, 0.80)], Color(0.62, 0.34, 0.62))
	P.humo(Vector3(-0.62, 1.60, -0.42))
	T.andamio(Vector3(-0.80, 0, 0.28), Vector3(0.16, 0, 0.28), Z * 0.20, 0.9)


## Palacete renacentista: piedra blanca, impostas, torrecilla volada, buhardillas con frontón, chimeneas altas y jardín.
func _renacentista() -> void:
	T.alto_muro = 0.92
	T.alto_techo = 1.72
	var a := Vector3(-0.78, 0.0, -0.72)
	var b := Vector3(0.50, 0.92, 0.14)
	T.parte("cimiento")
	E.zocalo(a, b, 0.10, E.S.muro_c)
	E.nave(a + Y * 0.08, b, X)
	T.parte("muro")
	for y: float in [0.47, 0.87]:
		T.caja("cal", Vector3(a.x - 0.02, y, b.z - 0.01), Vector3(b.x + 0.03, y + 0.04, b.z + 0.03), E.S.marco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z - 0.02), Vector3(b.x + 0.03, y + 0.04, b.z + 0.03), E.S.marco)
	E.torreon(Vector3(b.x + 0.05, 0.52, b.z + 0.05), 0.165, 0.95, 0.56, true)
	E.lucarna(Vector3(-0.54, 0.93, b.z), X, Z, 0.23, 0.27)
	E.lucarna(Vector3(-0.02, 0.93, b.z), X, Z, 0.23, 0.27)
	E.lucarna(Vector3(b.x, 0.93, -0.36), -Z, X, 0.23, 0.27)
	T.parte("detalle")
	E.puerta(Vector3(-0.28, 0.0, 0.17), X, Z, 0.25, 0.36)
	for x: float in [-0.60, 0.06]:
		E.ventana(Vector3(x, 0.30, 0.142), X, Z, 0.17, 0.24)
	for x: float in [-0.60, -0.28, 0.06]:
		E.ventana(Vector3(x, 0.68, 0.142), X, Z, 0.17, 0.26)
	for z: float in [-0.22, -0.54]:
		E.ventana(Vector3(b.x + 0.002, 0.30, z), -Z, X, 0.16, 0.24)
		E.ventana(Vector3(b.x + 0.002, 0.68, z), -Z, X, 0.16, 0.26)
	E.placa("equipo", Vector3(-0.28, 0.455, 0.15), X, Z, 0.18, 0.13, 0.03, Piezas.EQUIPO)
	for x: float in [-0.66, 0.22]:
		T.parte("techo")
		T.caja("cal", Vector3(x - 0.075, 1.15, -0.44), Vector3(x + 0.075, 1.74, -0.30), E.S.muro_c[0])
		T.caja("cal", Vector3(x - 0.095, 1.67, -0.46), Vector3(x + 0.095, 1.72, -0.28), E.S.marco)
	# parterre con boj y rosal
	T.parte("detalle")
	for q: Array in [[-0.78, 0.44, -0.44, 0.84], [-0.12, 0.44, 0.22, 0.84]]:
		T.caja("tierra", Vector3(q[0], 0, q[1]), Vector3(q[2], 0.02, q[3]), Color(0.62, 0.52, 0.36))
		for i in 7:
			var k := i / 6.0
			for p: Vector3 in [Vector3(lerpf(q[0], q[2], k), 0.035, q[1]), Vector3(lerpf(q[0], q[2], k), 0.035, q[3]), Vector3(q[0], 0.035, lerpf(q[1], q[3], k)), Vector3(q[2], 0.035, lerpf(q[1], q[3], k))]:
				T.mata(p, 0.036, Color(0.15, 0.31, 0.10), 9)
		T.mata(Vector3((q[0] + q[2]) / 2, 0.05, (q[1] + q[3]) / 2), 0.075, Color(0.20, 0.36, 0.12), 40, Color(0.78, 0.16, 0.20))
	for z: float in [0.50, 0.78]:
		T.cilindro("hoja", Vector3(0.74, 0.0, z), 0.075, 0.012, 0.40, Color(0.13, 0.28, 0.10), 12)
	E.arbol(Vector3(0.78, 0, -0.30), 0.42)
	P.humo(Vector3(-0.66, 1.78, -0.37))
	T.andamio(Vector3(-0.78, 0, 0.18), Vector3(0.50, 0, 0.18), Z * 0.18, 0.9)


## Edificio parisino: comercios con toldo, tres pisos de balcones corridos, mansarda de pizarra y quiosco.
func _parisina() -> void:
	T.alto_muro = 1.22
	T.alto_techo = 1.78
	var a := Vector3(-0.80, 0.0, -0.78)
	var b := Vector3(0.58, 1.22, 0.20)
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.90, 0, -0.86), Vector3(0.90, 0.03, 0.90), Color(0.46, 0.45, 0.43))
	for i in 7:
		T.caja("piedra", Vector3(-0.90 + i * 0.257, 0.03, 0.32), Vector3(-0.90 + i * 0.257 + 0.25, 0.036, 0.58), T.tono(Color(0.60, 0.58, 0.54), 0.05))
	E.nave(a, b, X)
	T.parte("muro")
	for y: float in [0.36, 0.76, 1.17]:
		T.caja("cal", Vector3(a.x - 0.02, y, b.z - 0.01), Vector3(b.x + 0.04, y + 0.035, b.z + 0.04), E.S.marco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z - 0.02), Vector3(b.x + 0.04, y + 0.035, b.z + 0.04), E.S.marco)
	for i in 4:
		E.lucarna(Vector3(-0.63 + i * 0.35, 1.25, b.z + 0.02), X, Z, 0.17, 0.20, 0.24)
	for i in 2:
		E.lucarna(Vector3(b.x + 0.02, 1.25, -0.08 - i * 0.40), -Z, X, 0.17, 0.20, 0.24)
	T.parte("detalle")
	E.placa("madera", Vector3(-0.11, 0.18, b.z), X, Z, 1.34, 0.36, 0.02, Color(0.12, 0.22, 0.19)) # comercios
	for x: float in [-0.60, 0.36]:
		E.placa("vidrio", Vector3(x, 0.19, b.z + 0.015), X, Z, 0.34, 0.25, 0.014, Color(0.34, 0.33, 0.25))
		E.toldo(Vector3(x - 0.21, 0.36, b.z + 0.03), X, Z, 0.42, 0.20, 0.10)
	E.puerta(Vector3(-0.12, 0.03, b.z + 0.01), X, Z, 0.20, 0.27)
	E.placa("vidrio", Vector3(b.x, 0.19, -0.30), -Z, X, 0.46, 0.25, 0.016, Color(0.34, 0.33, 0.25))
	E.toldo(Vector3(b.x + 0.01, 0.36, -0.06), -Z, X, 0.50, 0.18, 0.10)
	for y: float in [0.565, 0.96]:
		for i in 4:
			E.ventana(Vector3(-0.63 + i * 0.35, y, b.z + 0.002), X, Z, 0.125, 0.26)
		for i in 2:
			E.ventana(Vector3(b.x + 0.002, y, -0.08 - i * 0.40), -Z, X, 0.125, 0.26)
	for x: float in [-0.70, 0.40]:
		T.parte("techo")
		T.caja("ladrillo", Vector3(x - 0.06, 1.55, -0.62), Vector3(x + 0.06, 1.86, -0.10), Color(0.56, 0.36, 0.25))
		for k in 5:
			T.cilindro("teja", Vector3(x, 1.86, -0.57 + k * 0.105), 0.026, 0.020, 0.07, Color(0.60, 0.30, 0.18), 8)
	T.parte("detalle")
	var q := Vector3(-0.66, 0.03, 0.68) # columna de anuncios
	T.cilindro("madera", q, 0.085, 0.085, 0.05, Color(0.10, 0.20, 0.16), 14)
	T.cilindro("equipo", q + Y * 0.05, 0.075, 0.075, 0.27, Piezas.EQUIPO, 14, true)
	T.torno("madera", Transform3D(Basis(), q + Y * 0.32), [[0.0, 0.105, 0.105], [0.03, 0.10, 0.10], [0.08, 0.045, 0.045], [0.13, 0.004, 0.004]], Color(0.10, 0.20, 0.16), 14)
	E.farola(Vector3(-0.14, 0.03, 0.66))
	E.arbol(Vector3(0.66, 0.03, 0.62), 0.50)
	for x: float in [0.16, 0.36]: # velador de café
		T.cilindro("piedra", Vector3(x, 0.14, 0.50), 0.055, 0.055, 0.012, Color(0.82, 0.80, 0.76), 10)
		T.viga(Vector3(x, 0.03, 0.50), Vector3(x, 0.14, 0.50), 0.014, E.HIERRO, "acero")
	P.humo(Vector3(-0.70, 1.95, -0.30), 0.06)
	T.andamio(Vector3(-0.80, 0, 0.22), Vector3(0.58, 0, 0.22), Z * 0.20, 1.1)


## Villa moderna: caja blanca sobre pilares, ventana corrida, solario de muros curvos y jardín.
func _moderna() -> void:
	T.alto_muro = 0.98
	T.alto_techo = 1.02
	var blanco: Color = E.S.muro_c[0]
	T.parte("cimiento")
	T.caja("hoja", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.022, 0.90), Color(0.24, 0.38, 0.13))
	T.caja("cal", Vector3(-0.78, 0.0, -0.76), Vector3(0.56, 0.034, 0.34), Color(0.62, 0.61, 0.58))
	T.caja("cal", Vector3(0.10, 0.0, 0.34), Vector3(0.50, 0.030, 0.90), Color(0.56, 0.55, 0.53))
	T.parte("muro")
	T.caja("cal", Vector3(-0.58, 0.03, -0.66), Vector3(0.10, 0.44, 0.0), Color(0.20, 0.34, 0.27)) # planta baja retranqueada
	T.cilindro("vidrio", Vector3(0.10, 0.03, -0.33), 0.33, 0.33, 0.41, Color(0.17, 0.25, 0.30), 28, true)
	for i in 12:
		var g := -PI / 2 + PI * i / 11
		var p := Vector3(0.10 + cos(g) * 0.335, 0.03, -0.33 + sin(g) * 0.335)
		T.viga(p, p + Y * 0.41, 0.016, blanco, "cal")
	for x in 4:
		for z in 3:
			var p := Vector3(-0.70 + x * 0.40, 0.03, -0.70 + z * 0.48)
			T.cilindro("cal", p, 0.028, 0.028, 0.42, blanco, 10, true)
	T.caja("cal", Vector3(-0.78, 0.44, -0.78), Vector3(0.58, 0.98, 0.34), blanco)
	T.parte("detalle")
	P.cristal(Vector3(-0.10, 0.73, 0.345), X, Z, 1.24, 0.19, 8)
	P.cristal(Vector3(0.585, 0.73, -0.22), -Z, X, 1.00, 0.19, 6)
	E.placa("equipo", Vector3(-0.10, 0.60, 0.342), X, Z, 1.24, 0.035, 0.016, Piezas.EQUIPO)
	E.placa("equipo", Vector3(0.582, 0.60, -0.22), -Z, X, 1.00, 0.035, 0.016, Piezas.EQUIPO)
	E.puerta(Vector3(-0.40, 0.03, 0.003), X, Z, 0.22, 0.34)
	E.azotea(Vector3(-0.78, 0.98, -0.78), Vector3(0.58, 0.98, 0.34), Color(0.60, 0.58, 0.54), 0.06)
	T.parte("techo") # solario: muros curvos
	for i in 22:
		var g := PI * 0.62 + PI * 1.25 * i / 21
		var p := Vector3(-0.30 + cos(g) * 0.33, 1.14, -0.42 + sin(g) * 0.27)
		T.bloque("cal", Transform3D(Basis(Y, -g), p), Vector3(0.035, 0.32, 0.068), blanco if i % 9 else blanco * 0.97)
	T.caja("cal", Vector3(-0.28, 1.0, -0.72), Vector3(0.30, 1.30, -0.66), blanco)
	T.caja("cal", Vector3(0.10, 1.0, -0.34), Vector3(0.34, 1.20, -0.14), Color(0.70, 0.58, 0.36))
	T.parte("detalle")
	for q: Vector3 in [Vector3(-0.60, 1.0, 0.14), Vector3(-0.20, 1.0, 0.20), Vector3(0.40, 1.0, -0.58)]:
		T.caja("cal", q - Vector3(0.08, 0, 0.05), q + Vector3(0.08, 0.05, 0.05), Color(0.50, 0.49, 0.46))
		T.mata(q + Y * 0.07, 0.07, Color(0.20, 0.38, 0.12), 36, Color(0.75, 0.30, 0.35))
	P.coche(Vector3(0.30, 0.03, 0.58))
	E.arbol(Vector3(-0.62, 0.02, 0.62), 0.52, Color(0.24, 0.42, 0.13))
	E.arbol(Vector3(0.76, 0.02, -0.60), 0.46, Color(0.21, 0.39, 0.12))
	for i in 7:
		T.mata(Vector3(-0.86 + i * 0.13, 0.05, 0.86), 0.055, Color(0.16, 0.31, 0.09), 24)
	T.andamio(Vector3(-0.78, 0, 0.36), Vector3(0.58, 0, 0.36), Z * 0.20, 0.9)
