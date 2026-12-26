extends RefCounted
## Centro urbano de los alemanes, uno por edad: campamento de chozas abovedadas, casa del jefe con pilar sagrado, palacio imperial
## románico, ayuntamiento de hastial escalonado, ayuntamiento de ladrillo con torre y sede de gobierno de hormigón y cristal.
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
		r["building/town_center_alemania" + ("" if e == 1 else "_age%d" % e)] = {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_campamento", "_irminsul", "_palatinado", "_concejo", "_torre_reloj", "_cancilleria"][E.edad - 1])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



func _campamento() -> void:
	T.alto_muro = 0.7
	T.alto_techo = 1.4
	E.choza(Vector3(-0.46, 0, -0.46), 0.90, 1.55, 0.78)
	E.choza(Vector3(0.92, 0, -0.80), 0.46, 0.80, 1.0, false)
	E.choza(Vector3(-0.84, 0, 0.94), 0.46, 0.80, 0.5, false)
	T.parte("detalle")
	var asta := Color(0.70, 0.60, 0.44)
	for i in 3: # postes con cráneos y cuernas de ciervo
		var p := Vector3(0.46 + i * 0.36, 0, 0.72 - i * 0.36)
		T.viga(p, p + Y * 0.78, 0.045, Piezas.TABLA)
		E.placa("equipo", p + Vector3(0.028, 0.48, 0.028), Vector3(0.707, 0, -0.707), Vector3(0.707, 0, 0.707), 0.15, 0.26, 0.016, Piezas.EQUIPO)
		T.bola("cal", Transform3D(Basis(Y, 0.785), p + Y * 0.83), Vector3(0.050, 0.055, 0.085), asta * 1.15, 9)
		for s: float in [-1.0, 1.0]:
			var u := Vector3(0.707, 0, -0.707) * s
			var antes := p + Y * 0.87
			for k in 3:
				var q := antes + u * (0.075 - k * 0.018) + Y * (0.045 + k * 0.035)
				T.miembro("cal", antes, q, 0.018, 0.014, asta)
				T.viga(q, q + Y * 0.09 - u * 0.01, 0.014, asta, "cal")
				antes = q
	P.hoguera(Vector3(0.20, 0, 1.02), 0.15)
	for i in 5:
		var a := TAU * i / 5 + 0.3
		T.bola("piedra", Transform3D(Basis(), Vector3(0.20 + cos(a) * 0.32, 0.04, 1.02 + sin(a) * 0.32)), Vector3(0.08, 0.06, 0.07), Piezas.PIEDRA[i % 4], 9)
	var c0 := Vector3(0.72, 0, 1.24) # ciervo colgado de una vara
	var c1 := Vector3(1.24, 0, 0.72)
	for q: Vector3 in [c0, c1]:
		for s: float in [-1.0, 1.0]:
			T.viga(q + Vector3(0.06, 0, 0.06) * s, q - Vector3(0.02, 0, 0.02) * s + Y * 0.44, 0.024, Piezas.TABLA)
	T.viga(c0 + Y * 0.41, c1 + Y * 0.41, 0.026, Piezas.TABLA)
	for i in 5:
		T.bloque("cuero", Transform3D(Basis(Vector3(0.707, 0, -0.707), Y, Vector3(0.707, 0, 0.707)), c0.lerp(c1, (i + 0.5) / 5) + Y * 0.30), Vector3(0.11, 0.19, 0.014), T.tono(E.S.piel_c[i % 4], 0.12), 0.012)
	P.lena(Vector3(-0.30, 0, 1.18), 3, 0.28)
	T.penasco(Vector3(0.30, 0, -1.20), Vector3(0.26, 0.40, 0.20), Color(0.42, 0.42, 0.38))
	T.penasco(Vector3(0.02, 0, -1.26), Vector3(0.18, 0.24, 0.16), Color(0.46, 0.45, 0.41))
	_matas([Vector2(-1.34, 0.42), Vector2(1.32, -0.2), Vector2(0.62, -1.3), Vector2(1.3, 1.2), Vector2(-0.1, 1.36)])
	P.humo(Vector3(-0.46, 1.15, -0.46), 0.09)
	T.andamio(Vector3(-0.9, 0, 0.5), Vector3(0.4, 0, 0.5), Z * 0.14, 0.5)


## Gran casa larga del jefe, pilar sagrado con brazos curvos, herrero y empalizada.
func _irminsul() -> void:
	T.alto_muro = 0.68
	T.alto_techo = 1.95
	T.parte("cimiento")
	T.caja("tierra", Vector3(-1.34, 0, -1.26), Vector3(1.16, 0.05, 0.46), Color(0.36, 0.27, 0.17))
	E.pabellon(Vector3(-1.22, 0.05, -1.06), Vector3(0.94, 0.70, 0.16), X)
	T.parte("varas")
	for i in 8: # puntales inclinados contra el muro
		var x := -1.14 + i * 0.285
		if absf(x + 0.30) > 0.16:
			T.viga(Vector3(x, 0.05, 0.40), Vector3(x, 0.62, 0.17), 0.048, Piezas.ROBLE * 1.7)
	T.parte("detalle")
	var g := Vector3(1.04, 1.52, -0.45)
	for s: float in [-1.0, 1.0]:
		T.viga(g + Vector3(0, -0.16, -0.19 * s), g + Vector3(0, 0.26, 0.19 * s), 0.052, Piezas.ROBLE * 1.5)
		T.viga(g + Vector3(0, 0.26, 0.19 * s), g + Vector3(0, 0.22, 0.32 * s), 0.048, Piezas.ROBLE * 1.5)
	E.puerta(Vector3(-0.30, 0.05, 0.18), X, Z, 0.32, 0.52)
	E.puerta(Vector3(0.965, 0.05, -0.45), -Z, X, 0.30, 0.50)
	E.placa("equipo", Vector3(0.965, 1.02, -0.45), -Z, X, 0.34, 0.30, 0.02, Piezas.EQUIPO)
	T.bola("oro", Transform3D(Basis(), Vector3(0.99, 1.02, -0.45)), Vector3(0.012, 0.07, 0.07), E.ORO, 10)
	for z: float in [-0.92, 0.02]:
		P.escudo(Vector3(0.98, 0.40, z), X, 0.11)
	for x: float in [-1.0, -0.71, 0.13, 0.42, 0.70]:
		E.ventana(Vector3(x, 0.44, 0.175), X, Z, 0.16, 0.16)
	# pilar sagrado
	T.parte("detalle")
	var c := Vector3(0.62, 0, 0.92)
	for i in 14:
		var a := TAU * i / 14
		T.bola("piedra", Transform3D(Basis(Y, a), c + Vector3(cos(a), 0.03, sin(a)) * Vector3(0.36, 1, 0.36)), Vector3(0.075, 0.06, 0.06), T.tono(Piezas.PIEDRA[i % 4], 0.12), 8)
	T.cilindro("madera", c, 0.085, 0.06, 1.12, Piezas.ROBLE * 1.7, 12, true)
	for y: float in [0.30, 0.62]:
		T.cilindro("equipo", c + Y * y, 0.084, 0.080, 0.09, Piezas.EQUIPO, 12)
	var d := Vector3(0.707, 0, -0.707)
	for s: float in [-1.0, 1.0]:
		var antes := c + Y * 1.06
		for i in 7:
			var t := (i + 1) / 7.0
			var q := c + d * s * (0.36 * sin(t * 2.3)) + Y * (1.10 + 0.17 * sin(t * 2.6) - 0.10 * t)
			T.miembro("madera", antes, q, 0.045 - i * 0.003, 0.042 - i * 0.003, Piezas.ROBLE * 1.7)
			antes = q
		T.bola("oro", Transform3D(Basis(), antes), Vector3.ONE * 0.034, E.ORO, 8)
	for i in 16: # empalizada
		var q := Vector3(-1.36 + i * 0.074, 0, 1.36)
		var h := T.rng.randf_range(0.30, 0.38)
		T.cilindro("madera", q, 0.037, 0.034, h, T.tono(Piezas.TABLA * 1.15, 0.15), 7)
		T.cilindro("madera", q + Y * h, 0.034, 0.002, 0.07, Piezas.TABLA * 1.6, 7)
	P.hoguera(Vector3(-0.50, 0, 0.98), 0.12)
	E.armero(Vector3(-1.20, 0, 0.72), X, Z, 0.42)
	P.barril(Vector3(-0.08, 0, 0.72), 0.085, 0.20)
	P.barril(Vector3(0.06, 0, 0.86), 0.08, 0.19)
	P.lena(Vector3(1.18, 0, 0.42), 3, 0.28)
	E.arbol(Vector3(1.20, 0, -1.14), 0.62, Color(0.18, 0.33, 0.10))
	_matas([Vector2(1.34, 0.10), Vector2(1.24, 0.96), Vector2(0.14, 1.30), Vector2(-1.36, 1.0)])
	P.humo(Vector3(-0.3, 1.62, -0.45), 0.09)
	T.andamio(Vector3(-1.2, 0, 0.18), Vector3(0.9, 0, 0.18), Z * 0.24, 0.65)


## Palacio imperial románico: gran sala de arcos, torres redondas y cuadrada, capilla y plaza.
func _palatinado() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.5
	var ped := [Color(0.66, 0.52, 0.40), Color(0.60, 0.46, 0.36), Color(0.70, 0.57, 0.45), Color(0.58, 0.50, 0.42)]
	E.S.muro = "sillar"
	E.S.muro_c = ped
	E.S.vano = "medio_punto"
	E.S.marco = Color(0.76, 0.68, 0.56)
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.38, 0, -1.34), Vector3(1.30, 0.05, 0.44), Color(0.46, 0.43, 0.38))
	var a := Vector3(-0.98, 0.05, -0.98)
	var b := Vector3(0.66, 1.06, 0.06)
	E.nave(a, b, X, 1.15)
	T.parte("muro")
	T.caja("piedra", Vector3(a.x, 0.52, b.z - 0.01), Vector3(b.x, 0.565, b.z + 0.03), E.S.marco)
	for k in 17: # arquillos ciegos bajo el alero
		E.placa("piedra", Vector3(a.x + 0.05 + k * 0.096, 1.00, b.z), X, Z, 0.045, 0.08, 0.03, E.S.marco)
	T.parte("detalle")
	for i in 6: # galería de arcos
		var x := -0.82 + i * 0.265
		E.arco(Vector3(x, 0.60, b.z + 0.012), X, Z, 0.18, 0.32, Color(0.09, 0.08, 0.08), false, "vidrio", E.S.marco)
		T.cilindro("piedra", Vector3(x, 0.60, b.z + 0.04), 0.016, 0.016, 0.24, E.S.marco, 8)
		if i != 3 and i != 2:
			E.ventana(Vector3(x, 0.30, b.z + 0.012), X, Z, 0.12, 0.22)
	E.puerta(Vector3(-0.155, 0.05, b.z + 0.02), X, Z, 0.32, 0.42)
	for k in 3:
		T.caja("piedra", Vector3(-0.42, 0, b.z), Vector3(0.11, 0.055 - k * 0.015, b.z + 0.18 + k * 0.07), T.tono(E.S.marco, 0.05))
	# torres
	T.parte("muro")
	for q: Array in [[Vector3(-1.04, 0.05, 0.02), 0.25, 1.62], [Vector3(-1.04, 0.05, -1.00), 0.25, 1.62]]:
		E.rollo(q[0], q[1], q[1], q[2], ped, "piedra", 0.095, 0.17)
		for y: float in [0.60, 1.10, 1.58]:
			T.cilindro("piedra", q[0] + Y * y, float(q[1]) + 0.02, float(q[1]) + 0.02, 0.04, E.S.marco, 22, true)
		T.parte("techo")
		T.cilindro("piedra", q[0] + Y * float(q[2]), 0.30, 0.01, 0.52, E.S.noble_c[0], 18, true)
		T.cono_paja(q[0] + Y * float(q[2]), 0.31, 0.52, E.S.noble_c, 7, Callable(), "piedra")
		T.parte("detalle")
		for g: float in [0.30, 0.95, 1.60]:
			var d := Vector3(cos(g), 0, sin(g))
			E.arco(q[0] + d * (float(q[1]) + 0.012) + Y * 1.24, Vector3(d.z, 0, -d.x), d, 0.09, 0.24, Color(0.08, 0.07, 0.07), false, "vidrio", E.S.marco)
		T.viga(q[0] + Y * (float(q[2]) + 0.48), q[0] + Y * (float(q[2]) + 0.66), 0.016, E.ORO, "oro")
		T.parte("muro")
	var c := Vector3(0.94, 0.05, -0.62) # torre cuadrada con cubierta de rombos
	E.cuerpo(c + Vector3(-0.32, 0, -0.32), c + Vector3(0.32, 2.02, 0.32))
	for y: float in [0.70, 1.34, 1.94]:
		T.caja("piedra", c + Vector3(-0.34, y, -0.34), c + Vector3(0.35, y + 0.045, 0.35), E.S.marco)
	E.piramide(c + Vector3(-0.32, 2.02, -0.32), c + Vector3(0.32, 2.02, 0.32), 0.72, 0.05, true)
	T.parte("detalle")
	for s: float in [-0.10, 0.10]:
		for f: Array in [[X, Z], [-Z, X]]:
			E.arco(c + f[0] * s + f[1] * 0.332 + Y * 1.48, f[0], f[1], 0.13, 0.32, Color(0.08, 0.07, 0.07), false, "vidrio", E.S.marco)
	for f: Array in [[X, Z], [-Z, X]]:
		E.tapiz(c + f[1] * 0.335 + Y * 1.28, f[0], f[1], 0.22, 0.52)
	T.viga(c + Y * 2.70, c + Y * 2.92, 0.018, E.ORO, "oro")
	T.bola("oro", Transform3D(Basis(), c + Y * 2.80), Vector3.ONE * 0.035, E.ORO, 8)
	# casa de entramado y mercado
	E.S = Estilo.ESTILOS.alemania[2].duplicate()
	T.parte("cimiento")
	E.zocalo(Vector3(0.70, 0, 0.10), Vector3(1.24, 0, 0.82), 0.08)
	E.nave(Vector3(0.70, 0.07, 0.10), Vector3(1.24, 0.56, 0.82), Z)
	T.parte("detalle")
	E.puerta(Vector3(0.97, 0.02, 0.83), X, Z, 0.22, 0.38)
	E.ventana(Vector3(1.25, 0.34, 0.62), -Z, X, 0.14, 0.17)
	E.ventana(Vector3(1.25, 0.34, 0.30), -Z, X, 0.14, 0.17)
	E.ventana(Vector3(0.97, 0.76, 0.83), X, Z, 0.14, 0.17)
	E.puesto(Vector3(-1.18, 0, 0.74), 0.48)
	E.puesto(Vector3(-0.50, 0, 0.98), 0.46)
	E.pozo(Vector3(0.34, 0, 0.78))
	P.barril(Vector3(0.52, 0, 1.12), 0.08, 0.19)
	P.barril(Vector3(0.68, 0, 1.18), 0.08, 0.19)
	E.saco(Vector3(-0.62, 0, 0.90))
	E.caja(Vector3(1.10, 0, 1.12))
	_matas([Vector2(-1.38, 0.5), Vector2(1.36, 0.95), Vector2(1.36, -0.15), Vector2(0.05, 1.32)])
	T.andamio(Vector3(-0.9, 0, 0.08), Vector3(0.6, 0, 0.08), Z * 0.24, 1.0)


## Ayuntamiento: gran hastial escalonado con reloj, soportales, linterna y estatua del caballero en la plaza.
func _concejo() -> void:
	T.alto_muro = 1.30
	T.alto_techo = 2.5
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.38, 0, -1.34), Vector3(1.30, 0.05, 0.62), Color(0.54, 0.49, 0.42))
	var a := Vector3(-1.02, 0.05, -1.14)
	var b := Vector3(0.18, 1.26, 0.30)
	E.nave(a, b, Z, 1.55)
	var c := Vector3(0.10, 0.05, -1.10) # ala lateral
	var d := Vector3(1.16, 0.96, -0.10)
	E.nave(c, d, X, 1.25)
	T.parte("muro")
	for y: float in [0.58, 0.94]:
		T.caja("cal", Vector3(a.x - 0.01, y, b.z - 0.01), Vector3(b.x + 0.03, y + 0.035, b.z + 0.03), E.S.marco)
		T.caja("cal", Vector3(b.x - 0.01, y, -0.10), Vector3(b.x + 0.03, y + 0.035, b.z + 0.03), E.S.marco)
	T.caja("cal", Vector3(b.x, 0.54, d.z - 0.01), Vector3(d.x + 0.03, 0.575, d.z + 0.03), E.S.marco)
	T.caja("cal", Vector3(d.x - 0.01, 0.54, c.z), Vector3(d.x + 0.03, 0.575, d.z + 0.03), E.S.marco)
	T.parte("detalle")
	for i in 4: # soportales
		var x := -0.87 + i * 0.30
		E.arco(Vector3(x, 0.05, b.z + 0.012), X, Z, 0.21, 0.44, Piezas.EQUIPO if i == 1 else Color(0.08, 0.07, 0.06), false, "equipo" if i == 1 else "vidrio", E.S.marco)
		E.ventana(Vector3(x, 0.77, b.z), X, Z, 0.17, 0.22)
		E.ventana(Vector3(x, 1.12, b.z), X, Z, 0.17, 0.22)
	E.ventana(Vector3(-0.62, 1.48, b.z + 0.025), X, Z, 0.16, 0.22)
	E.ventana(Vector3(-0.22, 1.48, b.z + 0.025), X, Z, 0.16, 0.22)
	E.reloj(Vector3(-0.42, 1.80, b.z + 0.03), X, Z, 0.17)
	for z: float in [0.16, -0.02]:
		E.ventana(Vector3(b.x, 0.77, z), -Z, X, 0.11, 0.22)
	for i in 3:
		var x := 0.40 + i * 0.28
		E.ventana(Vector3(x, 0.76, d.z), X, Z, 0.16, 0.22)
		if i != 1:
			E.ventana(Vector3(x, 0.32, d.z), X, Z, 0.16, 0.22)
	E.puerta(Vector3(0.68, 0.05, d.z + 0.012), X, Z, 0.22, 0.34)
	for z: float in [-0.35, -0.62, -0.89]:
		for y: float in [0.32, 0.76]:
			E.ventana(Vector3(d.x, y, z), -Z, X, 0.15, 0.22)
	E.ventana(Vector3(d.x + 0.025, 1.18, -0.60), -Z, X, 0.15, 0.22)
	E.lucarna(Vector3(0.50, 0.98, d.z), X, Z, 0.20, 0.24)
	E.lucarna(Vector3(0.88, 0.98, d.z), X, Z, 0.20, 0.24)
	T.parte("detalle")
	E.tapiz(Vector3(-0.87, 1.42, b.z + 0.03), X, Z, 0.11, 0.34)
	E.tapiz(Vector3(0.03, 1.42, b.z + 0.03), X, Z, 0.11, 0.34)
	var l := Vector3(-0.42, 2.12, -0.62) # linterna de cobre
	T.parte("techo")
	T.caja("cal", l - Vector3(0.12, 0.10, 0.12), l + Vector3(0.12, 0.12, 0.12), E.S.marco)
	T.parte("detalle")
	for i in 8:
		var g := TAU * i / 8
		T.viga(l + Vector3(cos(g) * 0.10, 0.12, sin(g) * 0.10), l + Vector3(cos(g) * 0.10, 0.30, sin(g) * 0.10), 0.026, E.S.marco, "cal")
	E.domo(l + Y * 0.30, 0.13, 0.28, Color(0.30, 0.46, 0.40), "acero", 1.3, 8)
	E.chimenea(Vector3(0.86, 1.32, -0.74), 0.56, 0.18, 2)
	# estatua del caballero sobre pedestal
	var r := Vector3(0.50, 0, 0.56)
	T.caja("piedra", r - Vector3(0.13, 0, 0.13), r + Vector3(0.13, 0.22, 0.13), E.S.marco * 0.95)
	T.miembro("piedra", r + Y * 0.24, r + Y * 0.56, 0.055, 0.075, Color(0.62, 0.58, 0.50))
	T.bola("piedra", Transform3D(Basis(), r + Y * 0.68), Vector3(0.045, 0.055, 0.045), Color(0.62, 0.58, 0.50), 9)
	E.placa("equipo", r + Vector3(-0.03, 0.42, 0.075), X, Z, 0.12, 0.15, 0.02, Piezas.EQUIPO)
	T.viga(r + Vector3(0.10, 0.30, 0.06), r + Vector3(0.12, 0.86, 0.06), 0.020, Color(0.70, 0.71, 0.72), "acero")
	E.puesto(Vector3(-1.20, 0, 0.82), 0.48)
	E.puesto(Vector3(-0.52, 0, 0.98), 0.46)
	P.barril(Vector3(1.08, 0, 0.40), 0.085, 0.20)
	P.barril(Vector3(0.94, 0, 0.52), 0.08, 0.19)
	E.arbol(Vector3(1.08, 0, 1.02), 0.50)
	E.saco(Vector3(0.10, 0, 1.18))
	E.caja(Vector3(0.28, 0, 1.12))
	_matas([Vector2(-1.38, 0.66), Vector2(1.36, 0.10), Vector2(0.60, 1.30), Vector2(1.36, -0.9)])
	P.humo(Vector3(0.86, 1.92, -0.74), 0.06)
	T.andamio(Vector3(-1.0, 0, 0.32), Vector3(0.18, 0, 0.32), Z * 0.24, 1.2)


## Ayuntamiento de ladrillo rojo: manzana cerrada de tres plantas de arcos y alta torre central con reloj.
func _torre_reloj() -> void:
	T.alto_muro = 1.16
	T.alto_techo = 1.7
	var piedra: Color = E.S.marco
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.40), Vector3(1.42, 0.04, 1.42), Color(0.50, 0.49, 0.47))
	for i in 9:
		for j in 3:
			T.caja("piedra", Vector3(-1.40 + i * 0.312, 0.04, 0.52 + j * 0.30), Vector3(-1.40 + i * 0.312 + 0.304, 0.046, 0.52 + j * 0.30 + 0.292), T.tono(Color(0.58, 0.57, 0.54), 0.05))
	var a := Vector3(-1.24, 0.04, -1.16)
	var b := Vector3(1.24, 1.12, 0.22)
	E.nave(a, b, X, 0.62)
	T.parte("muro")
	T.caja("piedra", Vector3(a.x - 0.02, 0.04, a.z), Vector3(b.x + 0.025, 0.16, b.z + 0.025), Color(0.52, 0.49, 0.45))
	for y: float in [0.46, 0.80, 1.06]:
		T.caja("cal", Vector3(a.x - 0.02, y, b.z - 0.01), Vector3(b.x + 0.035, y + 0.03, b.z + 0.035), piedra)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z - 0.02), Vector3(b.x + 0.035, y + 0.03, b.z + 0.035), piedra)
	for q: Array in [[a.x, a.x + 0.30], [b.x - 0.30, b.x]]: # resaltes de esquina con almenillas
		E.cuerpo(Vector3(q[0] - 0.02, 0.04, b.z - 0.30), Vector3(q[1] + 0.03, 1.26, b.z + 0.05))
		for k in 5:
			T.caja("ladrillo", Vector3(q[0] - 0.01 + k * 0.072, 1.26, b.z - 0.01), Vector3(q[0] + 0.03 + k * 0.072, 1.33, b.z + 0.05), E.S.muro_c[0])
	T.parte("detalle")
	for i in 7:
		var x := -0.78 + i * 0.26
		if absf(x) < 0.30:
			continue
		for y: float in [0.31, 0.64, 0.945]:
			E.ventana(Vector3(x, y, b.z + 0.003), X, Z, 0.135, 0.20)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.31, 0.64, 1.00]:
			E.ventana(Vector3(1.095 * s, y, b.z + 0.055), X, Z, 0.14, 0.21)
	for i in 5:
		for y: float in [0.31, 0.64, 0.945]:
			E.ventana(Vector3(b.x + 0.003 if i else b.x + 0.034, y, 0.10 - i * 0.27), -Z, X, 0.135, 0.20)
	# torre
	var c := Vector3(0, 0, 0.02)
	T.parte("muro")
	E.cuerpo(Vector3(-0.29, 0.04, -0.27), Vector3(0.29, 2.34, 0.31))
	for q: Vector2 in [Vector2(-0.29, 0.31), Vector2(0.29, 0.31), Vector2(0.29, -0.27)]:
		T.caja("ladrillo", Vector3(q.x - 0.045, 0.04, q.y - 0.045), Vector3(q.x + 0.045, 2.40, q.y + 0.045), E.S.muro_c[1])
	for y: float in [1.20, 1.62, 2.30]:
		T.caja("cal", Vector3(-0.35, y, -0.33), Vector3(0.36, y + 0.045, 0.38), piedra)
	T.parte("detalle")
	E.puerta(Vector3(0, 0.04, 0.325), X, Z, 0.30, 0.46)
	E.arco(Vector3(0, 0.66, 0.325), X, Z, 0.26, 0.42, Color(0.11, 0.15, 0.19), false, "vidrio", piedra)
	for f: Array in [[X, Z, 0.32], [-Z, X, 0.30]]:
		var o: Vector3 = Vector3(0, 0, 0.02) if f[1] == X else Vector3.ZERO
		E.reloj(o + f[1] * float(f[2]) + Y * 1.96, f[0], f[1], 0.18)
		for s: float in [-0.10, 0.10]:
			E.arco(o + f[0] * s + f[1] * float(f[2]) + Y * 1.28, f[0], f[1], 0.12, 0.28, Color(0.08, 0.08, 0.09), false, "vidrio", piedra)
	E.tapiz(Vector3(-0.20, 1.17, 0.33), X, Z, 0.09, 0.46)
	E.tapiz(Vector3(0.20, 1.17, 0.33), X, Z, 0.09, 0.46)
	T.parte("muro") # remate calado
	T.caja("ladrillo", Vector3(-0.22, 2.34, -0.20), Vector3(0.22, 2.62, 0.24), E.S.muro_c[0])
	T.caja("cal", Vector3(-0.25, 2.60, -0.23), Vector3(0.25, 2.65, 0.27), piedra)
	T.parte("detalle")
	for i in 4:
		for f: Array in [[X, Z, 0.24], [-Z, X, 0.22]]:
			E.placa("vidrio", Vector3(0, 0, 0.02 if f[1] == X else 0.0) + f[1] * float(f[2]) + f[0] * (i - 1.5) * 0.10 + Y * 2.48, f[0], f[1], 0.05, 0.18, 0.012, E.NEGRO)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		T.cilindro("cal", c + Vector3(q.x * 0.31, 2.34, q.y * 0.31), 0.045, 0.004, 0.26, piedra, 8)
	E.bandera(c + Y * 2.62, 0.52)
	# plaza
	var f := Vector3(-0.66, 0.04, 0.94)
	T.cilindro("piedra", f, 0.24, 0.24, 0.08, piedra * 0.9, 20)
	T.cilindro("vidrio", f + Y * 0.081, 0.20, 0.20, 0.004, Color(0.10, 0.30, 0.40), 20)
	T.cilindro("acero", f + Y * 0.08, 0.05, 0.03, 0.18, Color(0.30, 0.46, 0.40), 10)
	T.miembro("acero", f + Y * 0.26, f + Y * 0.40, 0.035, 0.028, Color(0.30, 0.46, 0.40))
	for q: Vector2 in [Vector2(-0.22, 0.74), Vector2(0.44, 0.74), Vector2(-1.22, 1.24), Vector2(1.28, 0.70)]:
		E.farola(Vector3(q.x, 0.04, q.y))
	for x: float in [0.36, 0.74, 1.12]:
		E.arbol(Vector3(x, 0.04, 1.12), 0.48)
	P.humo(Vector3(0.7, 1.62, -0.5), 0.06)
	E.chimenea(Vector3(0.7, 1.28, -0.5), 0.34, 0.15, 2)
	T.andamio(Vector3(-1.2, 0, 0.28), Vector3(1.2, 0, 0.28), Z * 0.18, 1.0)


## Sede de gobierno: dos alas bajas, cubo central con grandes huecos en arco de círculo, columnas exentas y explanada.
func _cancilleria() -> void:
	T.alto_muro = 1.9
	T.alto_techo = 2.0
	var claro := Color(0.86, 0.87, 0.86)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.60, 0.60, 0.58))
	for i in 10:
		T.caja("piedra", Vector3(-1.40 + i * 0.281, 0.03, 0.36), Vector3(-1.40 + i * 0.281 + 0.27, 0.036, 1.40), T.tono(Color(0.66, 0.66, 0.63), 0.03))
	T.parte("muro") # alas de oficinas
	for q: Array in [[-1.32, -0.74], [0.74, 1.32]]:
		T.caja("cal", Vector3(q[0], 0.03, -1.30), Vector3(q[1], 0.84, 0.24), claro)
	T.caja("vidrio", Vector3(-0.76, 0.03, -1.18), Vector3(0.76, 1.86, 0.10), Color(0.16, 0.24, 0.29))
	T.caja("cal", Vector3(-0.78, 1.72, -1.20), Vector3(0.78, 1.92, 0.24), claro)
	T.caja("cal", Vector3(0.70, 0.03, -1.20), Vector3(0.78, 1.80, 0.12), claro)
	T.parte("detalle")
	for q: float in [-1.03, 1.03]:
		for f in 3:
			P.cristal(Vector3(q, 0.20 + f * 0.25, 0.255), X, Z, 0.48, 0.17, 5)
	for f in 3:
		P.cristal(Vector3(1.335, 0.20 + f * 0.25, -0.53), -Z, X, 1.42, 0.17, 12)
	# hueco de medio círculo en la cara lateral del cubo
	var o := Vector3(0.785, 0.96, -0.54)
	for i in 9:
		var t := (i + 0.5) / 9.0
		E.placa("vidrio", o + Y * t * 0.68, -Z, X, 0.98 * sqrt(1.0 - t * t), 0.078, 0.012, Color(0.26, 0.40, 0.47))
	for i in 7:
		var x := -0.42 + i * 0.14
		T.viga(o + Vector3(0.012, 0, x), o + Vector3(0.012, 0.68 * sqrt(1.0 - pow(x / 0.49, 2.0)), x), 0.012, E.S.marco, "acero")
	# frente: vidriera por plantas y columnas exentas con copa de arbusto
	for f in 5:
		var y := 0.10 + f * 0.33
		for i in 9:
			E.placa("vidrio", Vector3(-0.64 + i * 0.16, y + 0.13, 0.10), X, Z, 0.145, 0.27, 0.012, T.tono(Color(0.26, 0.40, 0.48) if (i * 5 + f * 3) % 4 else Color(0.44, 0.58, 0.65), 0.12))
		E.placa("cal", Vector3(0, y + 0.29, 0.10), X, Z, 1.44, 0.035, 0.06, claro)
	for x: float in [-0.62, -0.30, 0.30, 0.62]:
		T.cilindro("cal", Vector3(x, 0.03, 0.20 + absf(x) * 0.12), 0.038, 0.038, 1.70, claro, 14)
	for x: float in [-0.46, 0.46]:
		T.cilindro("cal", Vector3(x, 0.03, 0.50), 0.045, 0.045, 0.92, claro, 14)
		T.cilindro("cal", Vector3(x, 0.95, 0.50), 0.05, 0.11, 0.07, claro, 14)
		T.mata(Vector3(x, 1.06, 0.50), 0.11, Color(0.22, 0.40, 0.13), 60)
	E.placa("equipo", Vector3(0, 1.82, 0.24), X, Z, 1.52, 0.09, 0.016, Piezas.EQUIPO)
	E.placa("equipo", Vector3(0.78, 1.82, -0.48), -Z, X, 1.40, 0.09, 0.016, Piezas.EQUIPO)
	T.caja("equipo", Vector3(-0.24, 0.44, 0.10), Vector3(0.24, 0.47, 0.54), Piezas.EQUIPO)
	E.puerta(Vector3(0, 0.03, 0.112), X, Z, 0.30, 0.34)
	E.azotea(Vector3(-0.78, 1.92, -1.20), Vector3(0.78, 1.92, 0.24), Color(0.52, 0.53, 0.52), 0.05)
	E.azotea(Vector3(0.74, 0.84, -1.30), Vector3(1.32, 0.84, 0.24), Color(0.30, 0.44, 0.20), 0.04)
	E.azotea(Vector3(-1.32, 0.84, -1.30), Vector3(-0.74, 0.84, 0.24), Color(0.30, 0.44, 0.20), 0.04)
	T.parte("detalle")
	for i in 4:
		for j in 2:
			T.bloque("vidrio", Transform3D(Basis(X, 0.40), Vector3(-0.50 + i * 0.22, 2.0, -0.88 + j * 0.32)), Vector3(0.19, 0.012, 0.24), T.tono(Color(0.07, 0.12, 0.28), 0.12))
	T.caja("cal", Vector3(0.36, 1.94, -0.94), Vector3(0.62, 2.10, -0.62), claro * 0.92)
	# explanada: escultura de acero, banderas y árboles
	var s := Vector3(-0.02, 0.036, 0.96)
	for k in 2:
		var antes := s + X * (-0.16 + 0.32 * k)
		for i in 6:
			var t := (i + 1) / 6.0
			var p := s + X * (-0.16 + 0.32 * k) * (1.0 - t * 0.85) + Vector3(0.06 * sin(t * PI) * (1 - 2 * k), 0.62 * sin(t * 1.35), 0.08 * sin(t * PI) * (2 * k - 1))
			T.miembro("cuero", antes, p, 0.040, 0.036, Color(0.45, 0.23, 0.12))
			antes = p
	for i in 3:
		E.bandera(Vector3(0.74 + i * 0.22, 0.036, 0.62), 0.66)
	for x: float in [-1.24, -0.88]:
		E.arbol(Vector3(x, 0.036, 0.62), 0.50, Color(0.22, 0.41, 0.13))
		E.arbol(Vector3(x, 0.036, 1.18), 0.50, Color(0.22, 0.41, 0.13))
	E.farola(Vector3(0.62, 0.036, 1.26))
	P.coche(Vector3(1.12, 0.036, 1.12))
	T.andamio(Vector3(-0.7, 0, 0.26), Vector3(0.7, 0, 0.26), Z * 0.20, 1.5)
