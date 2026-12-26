extends RefCounted
## Centro urbano de los franceses, uno por edad: campamento magdaleniense al abrigo de una peña pintada, gran casa de un jefe galo,
## torre del homenaje con cuatro torrecillas, castillo del Loira, ayuntamiento con mansardas y centro cultural de tubos vistos.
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
		r["building/town_center_francia" + ("" if e == 1 else "_age%d" % e)] = {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_abrigo", "_jefe", "_homenaje", "_castillo", "_ayuntamiento", "_cultura"][E.edad - 1])


func _matas(puntos: Array, r := 0.08) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), r, Color(0.22, 0.36, 0.11), 42)


## Animal pintado en la roca: cuerpo, cabeza, patas y cuernos, en una pared que mira a `n`.
func _pintura(c: Vector3, u: Vector3, n: Vector3, k: float, col: Color) -> void:
	E.placa("cal", c, u, n, 0.24 * k, 0.12 * k, 0.012, col)
	E.placa("cal", c + (u * 0.13 + Y * 0.05) * k, u, n, 0.10 * k, 0.09 * k, 0.012, col * 0.8)
	for x: float in [-0.10, -0.05, 0.05, 0.10]:
		E.placa("cal", c + (u * x - Y * 0.10) * k, u, n, 0.022 * k, 0.09 * k, 0.012, col)
	E.placa("cal", c + (u * 0.17 + Y * 0.12) * k, u, n, 0.018 * k, 0.07 * k, 0.012, col * 0.5)


func _abrigo() -> void:
	T.alto_muro = 0.8
	T.alto_techo = 1.7
	T.parte("cimiento") # peña que hace de resguardo
	var roca := Color(0.62, 0.56, 0.46)
	for q: Array in [[-0.95, -1.16, 0.50, 1.35], [-0.20, -1.22, 0.52, 1.62], [0.62, -1.18, 0.50, 1.18], [-1.20, -0.62, 0.36, 0.95]]:
		T.penasco(Vector3(q[0], 0, q[1]), Vector3(q[2], q[3], 0.24 if q[1] < -1.0 else 0.34), T.tono(roca, 0.05), "piedra", 0.0, 0.12)
	T.parte("muro")
	T.aparejo("piedra", Vector3(-1.12, 0.05, -0.90), X, Z, 1.72, 0.82, 0.41, 0.58, [roca, roca * 1.06, roca * 0.95], 0.05, 0.2)
	T.parte("detalle")
	_pintura(Vector3(-0.72, 0.58, -0.82), X, Z, 1.1, Color(0.46, 0.13, 0.06))
	_pintura(Vector3(-0.22, 0.66, -0.82), X, Z, 1.3, Color(0.16, 0.10, 0.08))
	_pintura(Vector3(0.28, 0.56, -0.82), X, Z, 1.0, Color(0.56, 0.24, 0.08))
	E.choza(Vector3(-0.28, 0, -0.02), 0.94, 1.72, 0.1)
	E.choza(Vector3(1.04, 0, -0.52), 0.42, 0.98, 0.9, false)
	E.choza(Vector3(-0.92, 0, 1.04), 0.40, 0.92, 0.1, false)
	T.parte("detalle")
	var marfil := Color(0.86, 0.79, 0.64)
	for s: float in [-1.0, 1.0]: # defensas de mamut a los lados de la boca
		var antes := Vector3(0.86, 0, -0.02 + s * 0.62)
		for i in 7:
			var t := (i + 1) / 7.0
			var q := Vector3(0.86 + 0.22 * sin(t * PI), 1.02 * sin(t * PI / 2), -0.02 + s * 0.62 * cos(t * 1.35))
			T.miembro("cal", antes, q, 0.046 * (1.15 - t * 0.8), 0.046 * (1.0 - t * 0.8), marfil)
			antes = q
	P.hoguera(Vector3(0.62, 0, 0.96), 0.15)
	for i in 5: # troncos alrededor del fuego
		var a := TAU * i / 5 + 0.4
		var q := Vector3(0.62 + cos(a) * 0.32, 0.045, 0.96 + sin(a) * 0.32)
		T.viga(q - Vector3(-sin(a), 0, cos(a)) * 0.10, q + Vector3(-sin(a), 0, cos(a)) * 0.10, 0.08, Piezas.TABLA * 1.2)
	var a0 := Vector3(-0.42, 0, 1.24) # tendedero de carne
	var a1 := Vector3(0.10, 0, 1.24)
	for q: Vector3 in [a0, a1]:
		T.viga(q, q + Y * 0.46, 0.028, Piezas.TABLA)
	T.viga(a0 + Y * 0.44, a1 + Y * 0.44, 0.024, Piezas.TABLA)
	for i in 6:
		T.bloque("cuero", Transform3D(Basis(), a0.lerp(a1, (i + 0.5) / 6) + Y * 0.34), Vector3(0.05, 0.17, 0.016), T.tono(Color(0.48, 0.15, 0.10), 0.15), 0.008)
	for z: float in [0.34, 0.62]: # estandartes de piel
		var p := Vector3(1.28, 0, z)
		T.viga(p, p + Y * 0.86, 0.032, Piezas.TABLA)
		E.placa("equipo", p + Y * 0.66, Z, X, 0.17, 0.30, 0.02, Piezas.EQUIPO)
		T.bola("cal", Transform3D(Basis(), p + Y * 0.90), Vector3(0.05, 0.055, 0.06), marfil, 8)
	P.lena(Vector3(1.10, 0, 1.12), 3, 0.28)
	P.tinaja(Vector3(0.26, 0, 0.74), 0.06, Color(0.48, 0.27, 0.17))
	_matas([Vector2(-1.34, 0.4), Vector2(1.32, -1.0), Vector2(1.36, 0.95), Vector2(0.36, 1.34), Vector2(-1.3, 1.34)])
	P.humo(Vector3(-0.28, 1.45, -0.02), 0.09)
	T.andamio(Vector3(-1.0, 0, 0.82), Vector3(0.6, 0, 0.82), Z * 0.12, 0.6)


## Casa del jefe galo: gran cubierta a cuatro aguas con porche, granero en alto, taller y foso con empalizada.
func _jefe() -> void:
	T.alto_muro = 0.72
	T.alto_techo = 1.95
	T.parte("cimiento")
	T.caja("tierra", Vector3(-1.34, 0, -1.30), Vector3(1.10, 0.05, 0.62), Color(0.38, 0.28, 0.17))
	E.pabellon(Vector3(-1.18, 0.05, -1.10), Vector3(0.62, 0.70, 0.12), X)
	T.parte("varas") # porche de entrada
	var c := -0.28
	for x: float in [c - 0.36, c - 0.13, c + 0.13, c + 0.36]:
		T.viga(Vector3(x, 0.05, 0.60), Vector3(x, 0.62, 0.60), 0.065, Piezas.ROBLE * 1.5)
	T.parte("muro")
	T.viga(Vector3(c - 0.46, 0.64, 0.60), Vector3(c + 0.46, 0.64, 0.60), 0.065, Piezas.ROBLE * 1.5)
	E.tejado(Vector3(c - 0.40, 0.66, -0.30), Vector3(c + 0.40, 0.66, 0.60), Z, 0.46, 0.10, 0.08)
	E.hastial(Vector3(c, 0.66, 0.61), X, Z, 0.40, 0.44)
	T.parte("detalle")
	E.placa("equipo", Vector3(c, 0.80, 0.635), X, Z, 0.22, 0.17, 0.02, Piezas.EQUIPO)
	E.puerta(Vector3(c, 0.05, 0.13), X, Z, 0.36, 0.50)
	for x: float in [-0.98, -0.78, 0.22, 0.44]:
		P.escudo(Vector3(x, 0.36, 0.16), Z, 0.11)
	for z: float in [-0.25, -0.72]:
		E.ventana(Vector3(0.645, 0.38, z), -Z, X, 0.18, 0.20)
	for s: float in [-1.0, 1.0]: # caballos tallados en la cumbrera
		var q := Vector3(-0.28 + s * 0.30, 1.50, -0.49)
		T.viga(q, q + Vector3(s * 0.10, 0.28, 0), 0.045, Piezas.ROBLE * 1.3)
		T.viga(q + Vector3(s * 0.10, 0.28, 0), q + Vector3(s * 0.21, 0.24, 0), 0.040, Piezas.ROBLE * 1.3)
	var g := Vector3(1.04, 0, -0.96) # graneros
	for q: Vector3 in [g, Vector3(1.08, 0, 0.20)]:
		T.parte("varas")
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			T.viga(q + Vector3(k.x * 0.19, 0, k.y * 0.19), q + Vector3(k.x * 0.19, 0.28, k.y * 0.19), 0.052, Piezas.TABLA)
		T.parte("muro")
		T.caja("madera", q + Vector3(-0.24, 0.28, -0.24), q + Vector3(0.24, 0.32, 0.24), Piezas.TABLA)
		E.cuerpo(q + Vector3(-0.21, 0.32, -0.21), q + Vector3(0.21, 0.58, 0.21))
		E.faldones(q + Vector3(-0.21, 0.58, -0.21), q + Vector3(0.21, 0.58, 0.21), 0.40, -1.0, 0.09)
		T.parte("detalle")
		E.placa("equipo", q + Vector3(0, 0.44, 0.222), X, Z, 0.15, 0.20, 0.02, Piezas.EQUIPO)
	T.parte("detalle")
	for i in 14: # empalizada
		for q: Vector3 in [Vector3(-1.34 + i * 0.072, 0, 1.36), Vector3(0.36 + i * 0.072, 0, 1.36)]:
			var h := T.rng.randf_range(0.30, 0.37)
			T.cilindro("madera", q, 0.036, 0.034, h, T.tono(Piezas.TABLA * 1.15, 0.15), 7)
			T.cilindro("madera", q + Y * h, 0.034, 0.002, 0.07, Piezas.TABLA * 1.6, 7)
	for s: float in [-1.0, 1.0]: # estelas con torques de oro
		var q := Vector3(-0.02 + s * 0.30, 0, 1.18)
		T.penasco(q, Vector3(0.09, 0.62, 0.075), Color(0.52, 0.49, 0.43), "piedra", 0.25, 0.07)
		P.aro(q + Y * 0.42, 0.082, 0.020, E.ORO, "oro")
	P.barril(Vector3(-0.92, 0, 0.84), 0.09, 0.21)
	P.barril(Vector3(-0.70, 0, 0.92), 0.085, 0.20)
	P.barril(Vector3(-0.84, 0, 1.06), 0.085, 0.20)
	E.armero(Vector3(0.50, 0, 0.74), X, Z, 0.42)
	P.hoguera(Vector3(-0.30, 0, 0.94), 0.11)
	P.lena(Vector3(1.10, 0, 0.74), 3, 0.28)
	P.tinaja(Vector3(0.96, 0, 1.02), 0.075, Color(0.55, 0.30, 0.18))
	P.tinaja(Vector3(1.12, 0, 1.12), 0.06, Color(0.45, 0.25, 0.16))
	_matas([Vector2(-1.36, 0.72), Vector2(1.36, -0.35), Vector2(1.36, 0.95), Vector2(0.7, -1.3)])
	P.humo(Vector3(-0.28, 1.62, -0.49), 0.09)
	T.andamio(Vector3(-1.2, 0, 0.14), Vector3(0.6, 0, 0.14), Z * 0.16, 0.65)


## Torre del homenaje cuadrada con cuatro torrecillas de pizarra, salón con hastial escalonado y plaza de mercado.
func _homenaje() -> void:
	T.alto_muro = 1.5
	T.alto_techo = 2.8
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.36, 0, -1.34), Vector3(1.20, 0.05, 0.40), Color(0.50, 0.46, 0.38))
	var a := Vector3(-1.12, 0.05, -1.10)
	var b := Vector3(-0.14, 1.62, -0.12)
	E.zocalo(a, b, 0.20, E.S.muro_c)
	T.parte("muro")
	E.cuerpo(a, b)
	E.S.forma = "cuatro"
	E.faldones(Vector3(a.x + 0.05, 1.70, a.z + 0.05), Vector3(b.x - 0.05, 1.70, b.z - 0.05), 0.78, -1.0, 0.0, true)
	E.S.forma = "dos"
	E.almenas(Vector3(a.x, 1.62, a.z), b, 0.15, 0.05)
	for q: Vector2 in [Vector2(a.x, a.z), Vector2(b.x, a.z), Vector2(a.x, b.z), Vector2(b.x, b.z)]:
		E.torreon(Vector3(q.x, 0.05, q.y), 0.20, 1.84, 0.68)
	# salón
	var c := Vector3(0.02, 0.05, -0.98)
	var d := Vector3(1.10, 0.82, 0.02)
	E.zocalo(Vector3(c.x, 0.05, c.z), Vector3(d.x, 0.05, d.z), 0.12, E.S.muro_c)
	var cum := E.nave(c, d, X, 1.35)
	T.parte("detalle")
	for i in 7: # hastial escalonado
		var t := (i + 0.5) / 7.0
		for s: float in [-1.0, 1.0]:
			var z := (c.z + d.z) / 2 + s * 0.54 * (1.0 - t)
			T.caja("piedra", Vector3(d.x - 0.03, 0.80 + (cum - 0.82) * t, z - 0.045), Vector3(d.x + 0.11, 0.92 + (cum - 0.82) * t, z + 0.045), T.tono(E.S.muro_c[2], 0.06))
	for x: float in [0.34, 0.62, 0.90]:
		E.ventana(Vector3(x, 0.50, d.z + 0.012), X, Z, 0.19, 0.34)
	E.ventana(Vector3(d.x + 0.012, 0.52, -0.48), -Z, X, 0.24, 0.36)
	E.ventana(Vector3(d.x + 0.012, 1.02, -0.48), -Z, X, 0.15, 0.24)
	E.puerta(Vector3(-0.63, 0.05, b.z + 0.02), X, Z, 0.32, 0.50)
	for k in 3:
		T.caja("piedra", Vector3(-0.86, 0, b.z), Vector3(-0.40, 0.055 - k * 0.015, b.z + 0.16 + k * 0.07), T.tono(E.S.muro_c[2], 0.05))
	for y: float in [0.86, 1.28]:
		E.ventana(Vector3(-0.63, y, b.z + 0.012), X, Z, 0.18, 0.26)
	E.tapiz(Vector3(-0.86, 1.42, b.z + 0.01), X, Z, 0.15, 0.50)
	E.tapiz(Vector3(-0.40, 1.42, b.z + 0.01), X, Z, 0.15, 0.50)
	E.chimenea(Vector3(0.30, cum - 0.28, -0.62), 0.60, 0.19, 1)
	# mercado cubierto
	T.parte("varas")
	for x: float in [0.18, 0.62, 1.06]:
		for z: float in [0.50, 1.06]:
			T.viga(Vector3(x, 0, z), Vector3(x, 0.42, z), 0.055, Piezas.ROBLE * 1.4)
	E.faldones(Vector3(0.18, 0.42, 0.50), Vector3(1.06, 0.42, 1.06), 0.34, -1.0, 0.10)
	T.parte("detalle")
	for x: float in [0.24, 0.66]:
		T.caja("madera", Vector3(x, 0, 0.92), Vector3(x + 0.34, 0.17, 1.10), Piezas.TABLA * 1.1)
		E.placa("equipo", Vector3(x + 0.17, 0.10, 1.10), X, Z, 0.34, 0.12, 0.014, Piezas.EQUIPO)
		for i in 5:
			T.bola("fruta", Transform3D(Basis(), Vector3(x + 0.05 + i * 0.06, 0.19, 1.01)), Vector3.ONE * 0.032, [Color(0.70, 0.12, 0.08), Color(0.82, 0.62, 0.20), Color(0.35, 0.50, 0.14)][i % 3], 6)
	E.pozo(Vector3(-0.42, 0, 0.92))
	P.barril(Vector3(-0.94, 0, 0.44), 0.085, 0.20)
	P.barril(Vector3(-1.10, 0, 0.56), 0.08, 0.19)
	P.barril(Vector3(-0.92, 0, 0.64), 0.08, 0.19)
	E.arbol(Vector3(-1.08, 0, 1.12), 0.46)
	E.saco(Vector3(0.0, 0, 0.62))
	E.saco(Vector3(0.02, 0, 0.76), 0.05)
	_matas([Vector2(-1.36, 0.20), Vector2(1.32, 0.45), Vector2(1.34, -0.7), Vector2(-0.1, 1.34), Vector2(1.30, 1.26)])
	P.humo(Vector3(0.30, cum + 0.36, -0.62), 0.07)
	T.andamio(Vector3(-1.1, 0, -0.10), Vector3(1.0, 0, 0.02), Z * 0.22, 1.2)


## Castillo del Loira: cuerpo central con linterna, dos torres redondas, buhardillas, terraza y parterre.
func _castillo() -> void:
	T.alto_muro = 1.12
	T.alto_techo = 2.4
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.40, 0, -1.36), Vector3(1.40, 0.05, 0.62), Color(0.66, 0.61, 0.52))
	var a := Vector3(-1.02, 0.05, -1.02)
	var b := Vector3(1.02, 1.04, 0.02)
	E.nave(a, b, X, 1.45)
	T.parte("muro")
	for y: float in [0.50, 0.99]:
		T.caja("cal", Vector3(a.x - 0.02, y, b.z - 0.01), Vector3(b.x + 0.03, y + 0.04, b.z + 0.03), E.S.marco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z - 0.02), Vector3(b.x + 0.03, y + 0.04, b.z + 0.03), E.S.marco)
	for q: Vector2 in [Vector2(a.x, b.z), Vector2(b.x, b.z), Vector2(b.x, a.z)]:
		E.torreon(Vector3(q.x, 0.05, q.y), 0.29, 1.14, 0.92)
		T.parte("detalle")
		for y: float in [0.34, 0.82]:
			E.ventana(Vector3(q.x, y, q.y + 0.285), X, Z, 0.12, 0.22)
			if q.x > 0:
				E.ventana(Vector3(q.x + 0.285, y, q.y), -Z, X, 0.12, 0.22)
	# pabellón central con linterna
	T.parte("muro")
	E.cuerpo(Vector3(-0.30, 0.05, -0.30), Vector3(0.30, 1.34, 0.16))
	T.caja("cal", Vector3(-0.33, 1.30, -0.30), Vector3(0.33, 1.36, 0.20), E.S.marco)
	E.faldones(Vector3(-0.30, 1.36, -0.30), Vector3(0.30, 1.36, 0.16), 0.52, 0.12, 0.04)
	T.parte("detalle")
	var l := Vector3(0, 1.88, -0.07)
	T.caja("cal", l - Vector3(0.20, 0, 0.13), l + Vector3(0.20, 0.03, 0.13), E.S.marco)
	for i in 8:
		var g := TAU * i / 8
		T.viga(l + Vector3(cos(g) * 0.10, 0.03, sin(g) * 0.10), l + Vector3(cos(g) * 0.10, 0.27, sin(g) * 0.10), 0.030, E.S.marco, "cal")
	T.cilindro("cal", l + Y * 0.26, 0.13, 0.13, 0.03, E.S.marco, 14)
	T.torno("piedra", Transform3D(Basis(), l + Y * 0.29), [[0.0, 0.12, 0.12], [0.07, 0.10, 0.10], [0.13, 0.04, 0.04], [0.20, 0.012, 0.012]], E.S.techo_c[0], 14)
	T.viga(l + Y * 0.47, l + Y * 0.66, 0.016, E.ORO, "oro")
	T.bola("oro", Transform3D(Basis(), l + Y * 0.54), Vector3.ONE * 0.026, E.ORO, 8)
	E.reloj(Vector3(0, 1.17, 0.17), X, Z, 0.10)
	E.ventana(Vector3(0, 0.78, 0.162), X, Z, 0.26, 0.32)
	E.puerta(Vector3(0, 0.05, 0.18), X, Z, 0.30, 0.42)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.29, 0.76]:
			E.ventana(Vector3(s * 0.52, y, b.z), X, Z, 0.19, 0.27)
		E.lucarna(Vector3(s * 0.52, 1.05, b.z), X, Z, 0.26, 0.32)
		T.parte("detalle")
		E.tapiz(Vector3(s * 0.225, 0.98, 0.165), X, Z, 0.09, 0.42)
	for z: float in [-0.40, -0.64]:
		for y: float in [0.29, 0.76]:
			E.ventana(Vector3(b.x + 0.002, y, z), -Z, X, 0.16, 0.27)
	E.lucarna(Vector3(b.x, 1.05, -0.52), -Z, X, 0.26, 0.32)
	for x: float in [-0.78, -0.44, 0.44, 0.78]: # chimeneas labradas
		T.parte("techo")
		T.caja("cal", Vector3(x - 0.07, 1.35, -0.66), Vector3(x + 0.07, 2.02, -0.52), E.S.muro_c[0])
		T.caja("cal", Vector3(x - 0.09, 1.94, -0.68), Vector3(x + 0.09, 1.99, -0.50), E.S.marco)
	# escalinata, terraza con balaustres y parterre
	T.parte("detalle")
	for k in 4:
		T.caja("cal", Vector3(-0.24 - k * 0.04, 0, 0.18), Vector3(0.24 + k * 0.04, 0.10 - k * 0.022, 0.34 + k * 0.07), T.tono(E.S.marco, 0.03))
	for i in 38:
		var x := -1.36 + i * 0.0735
		if absf(x) > 0.36:
			T.viga(Vector3(x, 0.05, 0.60), Vector3(x, 0.15, 0.60), 0.022, E.S.marco, "cal")
	for s: float in [-1.0, 1.0]:
		T.viga(Vector3(0.36 * s, 0.17, 0.60), Vector3(1.38 * s, 0.17, 0.60), 0.034, E.S.marco, "cal")
		var x0 := 0.26 if s > 0 else -1.34
		T.caja("tierra", Vector3(x0, 0, 0.72), Vector3(x0 + 1.08, 0.02, 1.34), Color(0.64, 0.54, 0.38))
		for i in 12:
			var t := i / 11.0
			for z: float in [0.74, 1.03, 1.32]:
				T.mata(Vector3(x0 + 0.02 + t * 1.04, 0.045, z), 0.045, Color(0.14, 0.30, 0.09), 9)
			if i < 7:
				for x: float in [0.02, 0.54, 1.06]:
					T.mata(Vector3(x0 + x, 0.045, 0.74 + t * 0.92), 0.045, Color(0.14, 0.30, 0.09), 9)
		for q: Vector2 in [Vector2(0.28, 0.885), Vector2(0.80, 0.885), Vector2(0.28, 1.175), Vector2(0.80, 1.175)]:
			T.mata(Vector3(x0 + q.x, 0.05, q.y), 0.10, Color(0.20, 0.36, 0.12), 44, Color(0.78, 0.16, 0.22) if (q.x > 0.5) == (q.y > 1.0) else Color(0.85, 0.78, 0.50))
		T.cilindro("hoja", Vector3(0.17 * s, 0, 1.30), 0.07, 0.01, 0.38, Color(0.13, 0.28, 0.10), 12)
	P.humo(Vector3(0.44, 2.06, -0.59), 0.06)
	T.andamio(Vector3(-1.0, 0, 0.04), Vector3(1.0, 0, 0.04), Z * 0.30, 1.0)


## Ayuntamiento: planta de arcos, pabellones con mansarda, reloj, campanil y plaza con fuente.
func _ayuntamiento() -> void:
	T.alto_muro = 1.22
	T.alto_techo = 2.3
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.40), Vector3(1.42, 0.04, 1.42), Color(0.52, 0.50, 0.46))
	for i in 9:
		for j in 3:
			T.caja("piedra", Vector3(-1.40 + i * 0.312, 0.04, 0.52 + j * 0.30), Vector3(-1.40 + i * 0.312 + 0.304, 0.046, 0.52 + j * 0.30 + 0.292), T.tono(Color(0.62, 0.59, 0.54), 0.05))
	var clara: Color = E.S.marco
	E.nave(Vector3(-1.10, 0.04, -1.02), Vector3(1.10, 1.02, 0.12), X)
	for q: Array in [[-1.30, -0.78, 1.16, 0.24], [0.78, 1.30, 1.16, 0.24], [-0.34, 0.34, 1.34, 0.30]]: # pabellones
		T.parte("muro")
		var a := Vector3(q[0], 0.04, -1.14)
		var b := Vector3(q[1], q[2], q[3])
		E.cuerpo(a, b)
		for y: float in [0.46, b.y - 0.05]:
			T.caja("cal", Vector3(a.x - 0.02, y, b.z - 0.02), Vector3(b.x + 0.03, y + 0.04, b.z + 0.04), clara)
			T.caja("cal", Vector3(b.x - 0.02, y, a.z - 0.02), Vector3(b.x + 0.04, y + 0.04, b.z + 0.04), clara)
		var r := E.faldones(Vector3(a.x, b.y, a.z), b, 0.46, 0.13, 0.04)
		T.caja("piedra", r[0], r[1] + Y * 0.03, E.S.alto_c[0])
		T.parte("detalle")
		for f: Array in [[Vector3(r[0].x, r[1].y, r[1].z), r[1]], [r[1], Vector3(r[1].x, r[1].y, r[0].z)]]: # crestería
			T.viga(f[0] + Y * 0.06, f[1] + Y * 0.06, 0.020, E.HIERRO, "acero")
			for i in 7:
				var p: Vector3 = (f[0] as Vector3).lerp(f[1], i / 6.0)
				T.viga(p, p + Y * 0.10, 0.014, E.HIERRO, "acero")
	T.parte("muro")
	T.caja("cal", Vector3(-1.10, 0.46, 0.10), Vector3(1.10, 0.50, 0.16), clara)
	T.parte("detalle")
	for x: float in [-0.68, -0.46, 0.46, 0.68]: # soportales y balcones
		E.arco(Vector3(x, 0.04, 0.12), X, Z, 0.15, 0.36, Color(0.10, 0.11, 0.13), false, "vidrio", clara)
		E.ventana(Vector3(x, 0.74, 0.122), X, Z, 0.115, 0.28)
		E.lucarna(Vector3(x, 1.06, 0.14), X, Z, 0.15, 0.18, 0.22)
	T.parte("detalle")
	for x: float in [-1.17, -0.91, 0.91, 1.17]:
		E.arco(Vector3(x, 0.04, 0.24), X, Z, 0.14, 0.36, Color(0.10, 0.11, 0.13), false, "vidrio", clara)
		E.ventana(Vector3(x, 0.78, 0.242), X, Z, 0.115, 0.30)
	for z: float in [0.06, -0.22, -0.50, -0.78, -1.02]:
		E.arco(Vector3(1.30, 0.04, z), -Z, X, 0.13, 0.34, Color(0.10, 0.11, 0.13), false, "vidrio", clara)
		E.ventana(Vector3(1.302, 0.78, z), -Z, X, 0.115, 0.30)
	E.lucarna(Vector3(-1.04, 1.18, 0.24), X, Z, 0.19, 0.22, 0.24)
	E.lucarna(Vector3(1.04, 1.18, 0.24), X, Z, 0.19, 0.22, 0.24)
	for z: float in [-0.12, -0.72]:
		E.lucarna(Vector3(1.30, 1.18, z), -Z, X, 0.19, 0.22, 0.24)
	T.parte("detalle") # cuerpo central: puerta, balcón, columnas, reloj y campanil
	E.puerta(Vector3(0, 0.04, 0.31), X, Z, 0.24, 0.34)
	for x: float in [-0.27, 0.27, -0.17, 0.17]:
		T.cilindro("cal", Vector3(x, 0.50, 0.345), 0.026, 0.022, 0.70, clara, 10)
	E.ventana(Vector3(0, 0.80, 0.302), X, Z, 0.16, 0.34)
	T.caja("cal", Vector3(-0.34, 0.46, 0.30), Vector3(0.34, 0.50, 0.42), clara)
	for i in 11:
		T.viga(Vector3(-0.32 + i * 0.064, 0.50, 0.405), Vector3(-0.32 + i * 0.064, 0.59, 0.405), 0.012, E.HIERRO, "acero")
	E.placa("equipo", Vector3(0, 0.475, 0.42), X, Z, 0.66, 0.06, 0.014, Piezas.EQUIPO)
	T.caja("cal", Vector3(-0.17, 1.34, 0.18), Vector3(0.17, 1.68, 0.34), clara)
	E.reloj(Vector3(0, 1.52, 0.35), X, Z, 0.13)
	for s: float in [-1.0, 1.0]:
		T.viga(Vector3(0.19 * s, 1.68, 0.27), Vector3(0, 1.80, 0.27), 0.03, clara, "cal", 0.16)
		E.tapiz(Vector3(0.22 * s, 1.16, 0.33), X, Z, 0.08, 0.56)
	var c := Vector3(0, 1.83, -0.42)
	T.caja("cal", c - Vector3(0.14, 0, 0.14), c + Vector3(0.14, 0.10, 0.14), clara)
	for i in 8:
		var g := TAU * i / 8
		T.viga(c + Vector3(cos(g) * 0.10, 0.10, sin(g) * 0.10), c + Vector3(cos(g) * 0.10, 0.34, sin(g) * 0.10), 0.026, clara, "cal")
	T.torno("piedra", Transform3D(Basis(), c + Y * 0.33), [[0.0, 0.14, 0.14], [0.03, 0.14, 0.14], [0.10, 0.10, 0.10], [0.16, 0.035, 0.035], [0.42, 0.004, 0.004]], E.S.techo_c[0], 14)
	T.bola("oro", Transform3D(Basis(), c + Y * 0.66), Vector3.ONE * 0.025, E.ORO, 8)
	for x: float in [-0.58, 0.58]:
		T.parte("techo")
		T.caja("cal", Vector3(x - 0.055, 1.30, -0.78), Vector3(x + 0.055, 1.78, -0.44), E.S.muro_c[0])
		for k in 4:
			T.cilindro("teja", Vector3(x, 1.78, -0.74 + k * 0.09), 0.024, 0.018, 0.07, Color(0.60, 0.30, 0.18), 8)
	# plaza
	T.parte("detalle")
	T.cilindro("cal", Vector3(0, 0.04, 0.98), 0.27, 0.27, 0.07, clara, 22)
	T.cilindro("vidrio", Vector3(0, 0.111, 0.98), 0.23, 0.23, 0.004, Color(0.12, 0.34, 0.44), 22)
	T.cilindro("cal", Vector3(0, 0.10, 0.98), 0.05, 0.035, 0.16, clara, 10)
	T.cilindro("cal", Vector3(0, 0.26, 0.98), 0.03, 0.11, 0.03, clara, 14)
	T.bola("tela", Transform3D(Basis(), Vector3(0, 0.35, 0.98)), Vector3(0.028, 0.09, 0.028), Color(0.80, 0.88, 0.92), 8)
	for q: Vector2 in [Vector2(-0.46, 0.74), Vector2(0.46, 0.74), Vector2(-0.46, 1.24), Vector2(0.46, 1.24)]:
		E.farola(Vector3(q.x, 0.04, q.y))
	for x: float in [-1.16, -0.80, 0.80, 1.16]:
		T.caja("tierra", Vector3(x - 0.08, 0.04, 0.92), Vector3(x + 0.08, 0.05, 1.08), Color(0.30, 0.22, 0.14))
		E.arbol(Vector3(x, 0.04, 1.0), 0.50)
	P.humo(Vector3(0.58, 1.88, -0.6), 0.06)
	T.andamio(Vector3(-1.2, 0, 0.26), Vector3(1.2, 0, 0.26), Z * 0.20, 1.1)


## Centro cultural: caja de cristal colgada de una estructura vista, tubos de colores y escalera mecánica en zigzag.
func _cultura() -> void:
	T.alto_muro = 1.9
	T.alto_techo = 2.1
	var blanco := Color(0.88, 0.88, 0.86)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.58, 0.56, 0.52))
	for i in 9:
		for j in 9:
			if j > 5 or i > 7:
				T.caja("piedra", Vector3(-1.40 + i * 0.312, 0.03, -1.40 + j * 0.312), Vector3(-1.40 + i * 0.312 + 0.304, 0.036, -1.40 + j * 0.312 + 0.304), T.tono(Color(0.64, 0.62, 0.57), 0.04))
	var a := Vector3(-1.24, 0.03, -1.20)
	var b := Vector3(0.94, 1.90, 0.10)
	var pisos := 5
	var h := (b.y - a.y) / pisos
	T.parte("muro")
	for f in pisos:
		var y := a.y + f * h
		T.caja("vidrio", Vector3(a.x, y, a.z), Vector3(b.x, y + h - 0.05, b.z), Color(0.14, 0.21, 0.26))
		T.caja("cal", Vector3(a.x - 0.03, y + h - 0.05, a.z), Vector3(b.x + 0.05, y + h, b.z + 0.05), blanco)
		for i in 13:
			E.placa("vidrio", Vector3(lerpf(a.x, b.x, (i + 0.5) / 13), y + (h - 0.05) / 2, b.z), X, Z, (b.x - a.x) / 13 - 0.02, h - 0.10, 0.012, T.tono(Color(0.24, 0.37, 0.45) if (i * 7 + f * 3) % 4 else Color(0.46, 0.60, 0.66), 0.12))
	# estructura exterior: montantes, travesaños y tirantes en cruz
	T.parte("detalle")
	for i in 8:
		var x := lerpf(a.x, b.x, i / 7.0)
		T.viga(Vector3(x, a.y, b.z + 0.15), Vector3(x, b.y + 0.05, b.z + 0.15), 0.030, blanco, "acero")
		for f in pisos + 1:
			T.viga(Vector3(x, a.y + f * h, b.z), Vector3(x, a.y + f * h, b.z + 0.15), 0.022, blanco, "acero")
	for f in range(1, pisos + 1):
		T.viga(Vector3(a.x, a.y + f * h, b.z + 0.15), Vector3(b.x, a.y + f * h, b.z + 0.15), 0.022, blanco, "acero")
	for f in range(1, pisos):
		for i in 7:
			var x0 := lerpf(a.x, b.x, i / 7.0)
			var x1 := lerpf(a.x, b.x, (i + 1) / 7.0)
			T.viga(Vector3(x0, a.y + f * h, b.z + 0.15), Vector3(x1, a.y + (f + 1) * h, b.z + 0.15), 0.009, blanco, "acero")
			T.viga(Vector3(x1, a.y + f * h, b.z + 0.15), Vector3(x0, a.y + (f + 1) * h, b.z + 0.15), 0.009, blanco, "acero")
	# escalera mecánica: tubo del color del jugador
	for f in pisos - 1:
		var x0 := lerpf(-1.14, 0.62, f / 4.0)
		var x1 := lerpf(-1.14, 0.62, (f + 1) / 4.0)
		var p0 := Vector3(x0, a.y + f * h + 0.10, b.z + 0.25)
		var p1 := Vector3(x0 + (x1 - x0) * 0.72, a.y + (f + 1) * h + 0.10, b.z + 0.25)
		var p2 := Vector3(x1, a.y + (f + 1) * h + 0.10, b.z + 0.25)
		T.miembro("equipo", p0, p1, 0.070, 0.070, Piezas.EQUIPO)
		T.miembro("equipo", p1, p2, 0.070, 0.070, Piezas.EQUIPO)
		for k in 6: # ventanas del tubo
			var q := p0.lerp(p1, (k + 0.5) / 6.0) + Vector3(0, 0.022, 0.062)
			T.bloque("vidrio", Transform3D(Basis(), q), Vector3(0.036, 0.040, 0.016), Color(0.60, 0.74, 0.80))
	T.miembro("equipo", Vector3(0.62, a.y + 4 * h + 0.10, b.z + 0.25), Vector3(1.0, a.y + 4 * h + 0.10, b.z + 0.25), 0.070, 0.070, Piezas.EQUIPO)
	# fachada de instalaciones hacia +x: los tubos grandes llevan el color del jugador
	var col := [Piezas.EQUIPO, Color(0.10, 0.45, 0.24), Color(0.86, 0.66, 0.08), Color(0.62, 0.63, 0.64)]
	for i in 9:
		var z := b.z - 0.08 - i * 0.142
		var c: Color = col[[0, 0, 1, 2, 0, 3, 2, 0, 1][i]]
		var g := [0.060, 0.060, 0.034, 0.026, 0.060, 0.046, 0.026, 0.060, 0.034][i] as float
		var sube := 0.22 if g > 0.05 else 0.05
		var mat := "equipo" if g > 0.05 else "cal"
		T.cilindro(mat, Vector3(b.x + 0.10, 0.03, z), g, g, b.y + sube - 0.03, c, 12, true)
		if g > 0.05: # codos en la azotea
			T.miembro(mat, Vector3(b.x + 0.10, b.y + sube, z), Vector3(b.x - 0.10, b.y + sube, z), g, g, c)
			T.cilindro("vidrio", Vector3(b.x + 0.10, b.y + sube - 0.02, z), g * 0.8, g * 0.8, 0.0, E.NEGRO, 10)
	for f in range(1, pisos + 1):
		T.viga(Vector3(b.x + 0.17, a.y + f * h - 0.04, a.z), Vector3(b.x + 0.17, a.y + f * h - 0.04, b.z), 0.020, blanco, "acero")
	E.azotea(Vector3(a.x, b.y, a.z), b, Color(0.48, 0.48, 0.46), 0.06)
	T.parte("detalle") # maquinaria de la azotea
	for q: Array in [[-0.90, -0.86, 0], [-0.40, -0.86, 1], [0.14, -0.86, 0]]:
		T.caja("cal", Vector3(q[0], b.y + 0.02, q[1]), Vector3(q[0] + 0.30, b.y + 0.18, q[1] + 0.28), blanco * 0.92)
		T.cilindro("cal", Vector3(q[0] + 0.15, b.y + 0.18, q[1] + 0.14), 0.10, 0.10, 0.06, col[1] if q[2] == 0 else col[2], 16, true)
	for x: float in [-1.0, -0.6]:
		T.cilindro("cal", Vector3(x, b.y + 0.02, -0.22), 0.05, 0.05, 0.22, blanco, 12)
		T.miembro("cal", Vector3(x, b.y + 0.24, -0.22), Vector3(x + 0.03, b.y + 0.26, -0.08), 0.05, 0.062, blanco)
	E.placa("equipo", Vector3(-0.15, 0.24, b.z + 0.012), X, Z, 0.66, 0.34, 0.016, Piezas.EQUIPO)
	P.cristal(Vector3(-0.15, 0.20, b.z + 0.03), X, Z, 0.56, 0.28, 4)
	# plaza en pendiente: chimeneas blancas, estanque con esculturas y árboles
	for q: Vector2 in [Vector2(1.18, 0.86), Vector2(1.18, 1.14)]:
		T.cilindro("cal", Vector3(q.x, 0.03, q.y), 0.055, 0.055, 0.34, blanco, 12)
		T.miembro("cal", Vector3(q.x, 0.37, q.y), Vector3(q.x - 0.10, 0.42, q.y + 0.05), 0.055, 0.075, blanco)
	T.caja("piedra", Vector3(-0.30, 0.03, 0.76), Vector3(0.66, 0.08, 1.26), Color(0.42, 0.41, 0.40))
	T.caja("vidrio", Vector3(-0.26, 0.08, 0.80), Vector3(0.62, 0.084, 1.22), Color(0.10, 0.30, 0.38))
	T.bola("cal", Transform3D(Basis(), Vector3(0.02, 0.17, 0.98)), Vector3(0.10, 0.09, 0.08), Color(0.80, 0.14, 0.10), 12)
	T.torno("cal", Transform3D(Basis(Z, 0.5), Vector3(0.34, 0.12, 0.94)), [[0.0, 0.02, 0.02], [0.08, 0.10, 0.06], [0.16, 0.05, 0.10], [0.24, 0.01, 0.01]], Color(0.88, 0.68, 0.10), 10)
	T.cilindro("cal", Vector3(0.52, 0.08, 1.12), 0.05, 0.01, 0.20, col[1], 10)
	E.arbol(Vector3(-1.16, 0.03, 0.78), 0.52, Color(0.24, 0.43, 0.13))
	E.arbol(Vector3(-0.72, 0.03, 1.18), 0.48, Color(0.24, 0.43, 0.13))
	E.farola(Vector3(-1.20, 0.03, 1.28))
	E.farola(Vector3(0.90, 0.03, 0.62))
	T.andamio(Vector3(-1.2, 0, 0.30), Vector3(0.9, 0, 0.30), Z * 0.20, 1.5)
