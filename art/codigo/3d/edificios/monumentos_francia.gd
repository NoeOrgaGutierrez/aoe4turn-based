extends RefCounted
## Monumentos franceses, uno por cada edad a la que dan paso: gran oppidum, catedral gótica, palacio de Versalles, torre Eiffel y
## Gran Arco.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const CALIZA := [Color(0.76, 0.69, 0.56), Color(0.70, 0.63, 0.50), Color(0.81, 0.74, 0.61), Color(0.67, 0.61, 0.50)]
const PLOMO := [Color(0.30, 0.34, 0.38), Color(0.34, 0.38, 0.42), Color(0.27, 0.31, 0.35)]
const VIDRIERA := Color(0.10, 0.14, 0.28)
var T: Taller
var P: Piezas
var E: Estilo


func hojas() -> Dictionary:
	var r := {}
	for e in range(2, 7):
		r["building/monument_francia_age%d" % e] = {"tamano": Vector2i(192, 288), "ancla": Vector2i(96, 240)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_oppidum", "_catedral", "_versalles", "_eiffel", "_arco"][E.edad - 2])
	T.parte("detalle")


func _matas(puntos: Array) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.08, Color(0.22, 0.36, 0.11), 42)


# --- Edad 2 ---


## Lienzo de muro galo: piedra con las cabezas de las vigas a la vista y adarve de estacas.
func _muro_galo(a: Vector3, b: Vector3, n: Vector3, h: float) -> void:
	var u := (b - a).normalized()
	var l := a.distance_to(b)
	T.parte("muro")
	var q0 := a - n * 0.20
	T.caja("piedra", Vector3(minf(q0.x, b.x), 0, minf(q0.z, b.z)), Vector3(maxf(q0.x, b.x), h, maxf(q0.z, b.z)), Piezas.PIEDRA[1] * 0.7)
	T.aparejo("piedra", a, u, n, l, h, 0.075, 0.13, Piezas.PIEDRA, 0.022)
	var k := int(l / 0.16)
	for f in 2:
		for i in k:
			E.placa("madera", a + u * l * (i + 0.5) / k + Y * (h * (0.30 + 0.36 * f)), u, n, 0.055, 0.055, 0.045, Piezas.TABLA * 1.3)
	T.parte("detalle")
	k = int(l / 0.07)
	for i in k + 1:
		var p := a + u * l * i / k - n * 0.03 + Y * h
		T.cilindro("madera", p, 0.032, 0.030, 0.13, T.tono(Piezas.TABLA * 1.2, 0.14), 6)
		T.cilindro("madera", p + Y * 0.13, 0.030, 0.002, 0.05, Piezas.TABLA * 1.6, 6)


func _oppidum() -> void:
	T.alto_muro = 1.1
	T.alto_techo = 2.2
	T.parte("cimiento")
	T.caja("tierra", Vector3(-1.22, 0, -1.22), Vector3(1.22, 0.16, 1.22), Color(0.36, 0.33, 0.17))
	_muro_galo(Vector3(-1.32, 0, 1.30), Vector3(-0.40, 0, 1.30), Z, 0.42)
	_muro_galo(Vector3(0.40, 0, 1.30), Vector3(1.30, 0, 1.30), Z, 0.42)
	_muro_galo(Vector3(1.30, 0, 1.30), Vector3(1.30, 0, -1.30), X, 0.42)
	for s: float in [-1.0, 1.0]: # torres de la puerta
		var c := Vector3(0.52 * s, 0, 1.12)
		T.parte("varas")
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			T.viga(c + Vector3(q.x * 0.17, 0, q.y * 0.17), c + Vector3(q.x * 0.17, 1.02, q.y * 0.17), 0.06, Piezas.TABLA)
		T.parte("muro")
		T.caja("madera", c + Vector3(-0.21, 0.66, -0.21), c + Vector3(0.21, 0.71, 0.21), Piezas.TABLA)
		for f: Array in [[X, Z], [-Z, X]]:
			for i in 6:
				E.placa("madera", c + f[0] * (i - 2.5) * 0.07 + f[1] * 0.19 + Y * 0.78, f[0], f[1], 0.062, 0.16, 0.02, T.tono(Piezas.TABLA * 1.25, 0.14))
			E.placa("equipo", c + f[1] * 0.215 + Y * 0.78, f[0], f[1], 0.15, 0.15, 0.02, Piezas.EQUIPO)
		E.faldones(c + Vector3(-0.19, 1.02, -0.19), c + Vector3(0.19, 1.02, 0.19), 0.34, -1.0, 0.07)
	T.parte("muro")
	T.caja("madera", Vector3(-0.36, 0.60, 1.06), Vector3(0.36, 0.66, 1.26), Piezas.TABLA)
	T.parte("detalle")
	for s: float in [-1.0, 1.0]:
		for i in 3:
			E.placa("equipo", Vector3(s * (0.09 + i * 0.09), 0.29, 1.20), X, Z, 0.082, 0.56, 0.03, Piezas.EQUIPO * (1.0 if i % 2 else 0.88))
	# templo galo: cella alta rodeada de una galería de postes
	var c := Vector3(-0.16, 0.16, -0.24)
	T.parte("cimiento")
	T.caja("piedra", c + Vector3(-0.66, 0, -0.66), c + Vector3(0.66, 0.08, 0.66), Piezas.PIEDRA[2])
	T.parte("varas")
	for i in 6:
		for q: Vector3 in [Vector3(-0.60 + i * 0.24, 0.08, 0.60), Vector3(0.60, 0.08, -0.60 + i * 0.24)]:
			T.viga(c + q, c + q + Y * 0.42, 0.05, Piezas.ROBLE * 1.5)
	T.parte("muro")
	E.cuerpo(c + Vector3(-0.36, 0.08, -0.36), c + Vector3(0.36, 1.06, 0.36))
	E.faldones(c + Vector3(-0.60, 0.50, -0.60), c + Vector3(0.60, 0.50, 0.60), 0.26, 0.22, 0.07)
	E.faldones(c + Vector3(-0.36, 1.06, -0.36), c + Vector3(0.36, 1.06, 0.36), 0.58, -1.0, 0.09)
	T.parte("detalle")
	E.puerta(c + Vector3(0, 0.08, 0.37), X, Z, 0.24, 0.40)
	for x: float in [-0.22, 0.22]:
		E.placa("vidrio", c + Vector3(x, 0.90, 0.385), X, Z, 0.10, 0.12, 0.014, E.NEGRO)
		E.placa("vidrio", c + Vector3(0.385, 0.90, x), -Z, X, 0.10, 0.12, 0.014, E.NEGRO)
	for s: float in [-1.0, 1.0]: # jabalí de bronce sobre la cumbrera y asta de carnyx
		var p := Vector3(0.46 * s - 0.16, 0.16, 0.62)
		T.viga(p, p + Y * 0.80, 0.030, E.ORO, "oro")
		T.miembro("oro", p + Y * 0.80, p + Vector3(0, 0.92, 0.10), 0.035, 0.05, E.ORO)
	var j := c + Vector3(0, 1.72, 0)
	T.bola("oro", Transform3D(Basis(), j), Vector3(0.13, 0.065, 0.045), E.ORO, 10)
	T.miembro("oro", j + X * 0.10, j + Vector3(0.19, -0.02, 0), 0.045, 0.022, E.ORO)
	for x: float in [-0.08, 0.08]:
		T.viga(j + X * x, j + Vector3(x, -0.12, 0), 0.022, E.ORO, "oro")
	E.armero(Vector3(0.72, 0.16, 0.66), X, Z, 0.40)
	P.hoguera(Vector3(-0.90, 0.16, 0.74), 0.11)
	P.barril(Vector3(0.92, 0.16, -0.40), 0.08, 0.19)
	P.barril(Vector3(0.92, 0.16, -0.62), 0.08, 0.19)
	P.lena(Vector3(0.84, 0.16, 0.10), 3, 0.28)
	T.andamio(Vector3(-1.0, 0, 1.30), Vector3(0.9, 0, 1.30), Z * 0.10, 0.6)


# --- Edad 3 ---


## Pináculo de piedra.
func _pinaculo(p: Vector3, g: float, h: float) -> void:
	T.caja("piedra", p - Vector3(g, 0, g), p + Vector3(g, h * 0.45, g), CALIZA[2])
	T.cilindro("piedra", p + Y * h * 0.45, g * 1.25, 0.004, h * 0.55, CALIZA[0], 8)


func _catedral() -> void:
	T.alto_muro = 1.9
	T.alto_techo = 2.9
	E.S.muro = "sillar"
	E.S.muro_c = CALIZA
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.86, 0, -1.42), Vector3(0.90, 0.05, 1.40), Color(0.52, 0.48, 0.40))
	T.parte("muro")
	E.cuerpo(Vector3(-0.66, 0.05, -1.10), Vector3(0.66, 0.66, 0.72)) # naves laterales
	E.cuerpo(Vector3(-0.32, 0.05, -1.10), Vector3(0.32, 1.42, 0.72))
	T.cilindro("piedra", Vector3(0, 0.05, -1.08), 0.32, 0.32, 1.37, CALIZA[1], 18, true)
	E.cuerpo(Vector3(-0.74, 0.05, -0.62), Vector3(0.74, 1.42, -0.18)) # crucero
	T.parte("techo")
	T.bloque("acero", Transform3D(Basis(Z, -0.42), Vector3(0.50, 0.74, 0.28)), Vector3(0.42, 0.03, 0.92), PLOMO[1])
	var s0: Dictionary = E.S
	E.S = s0.duplicate()
	E.S.techo = "pizarra"
	E.S.techo_c = PLOMO
	E.tejado(Vector3(-0.32, 1.42, -1.16), Vector3(0.32, 1.42, 0.74), Z, 0.56, 0.05, 0.0)
	E.tejado(Vector3(-0.74, 1.42, -0.62), Vector3(0.74, 1.42, -0.18), X, 0.50, 0.04, 0.02)
	T.parte("muro")
	E.hastial(Vector3(0.74, 1.42, -0.40), -Z, X, 0.22, 0.49)
	E.S = s0
	T.parte("detalle")
	E.arco(Vector3(0.75, 0.62, -0.40), -Z, X, 0.26, 0.72, VIDRIERA, true, "vidrio", CALIZA[2])
	for i in 4: # arbotantes con pináculos y ventanales
		var z := 0.60 - i * 0.235
		if i < 3:
			E.arco(Vector3(0.325, 0.84, z - 0.12), -Z, X, 0.12, 0.44, VIDRIERA, true, "vidrio", CALIZA[2])
			E.arco(Vector3(0.665, 0.16, z - 0.12), -Z, X, 0.12, 0.40, VIDRIERA, true, "vidrio", CALIZA[2])
		T.parte("muro")
		T.caja("piedra", Vector3(0.66, 0.05, z - 0.035), Vector3(0.82, 0.92, z + 0.035), CALIZA[i % 4], 0.004)
		T.parte("detalle")
		_pinaculo(Vector3(0.76, 0.92, z), 0.034, 0.30)
		var antes := Vector3(0.80, 0.86, z)
		for k in 4:
			var t := (k + 1) / 4.0
			var q := Vector3(lerpf(0.80, 0.32, t), 0.86 + 0.42 * sin(t * PI / 2), z)
			T.viga(antes, q, 0.045, CALIZA[2], "piedra", 0.04)
			antes = q
	# fachada: dos torres, tres portadas, galería y rosetón
	T.parte("muro")
	for s: float in [-1.0, 1.0]:
		E.cuerpo(Vector3(s * 0.48 - 0.24, 0.05, 0.72), Vector3(s * 0.48 + 0.24, 2.36, 1.20))
	E.cuerpo(Vector3(-0.26, 0.05, 0.72), Vector3(0.26, 1.66, 1.16))
	for x: float in [-0.74, -0.24, 0.24, 0.74]: # contrafuertes de la fachada
		T.caja("piedra", Vector3(x - 0.045, 0.05, 1.18), Vector3(x + 0.045, 1.72, 1.27), T.tono(CALIZA[2], 0.04), 0.004)
	T.caja("piedra", Vector3(0.70, 0.05, 1.12), Vector3(0.80, 1.72, 1.22), CALIZA[2])
	T.caja("piedra", Vector3(0.70, 0.05, 0.70), Vector3(0.80, 1.72, 0.80), CALIZA[1])
	for y: float in [0.70, 0.92, 1.66, 2.30]:
		if y < 1.7:
			T.caja("piedra", Vector3(-0.76, y, 1.15), Vector3(0.76, y + 0.035, 1.25), CALIZA[2])
			T.caja("piedra", Vector3(0.70, y, 0.70), Vector3(0.78, y + 0.035, 1.25), CALIZA[2])
		else:
			for s: float in [-1.0, 1.0]:
				T.caja("piedra", Vector3(s * 0.48 - 0.27, y, 0.69), Vector3(s * 0.48 + 0.27, y + 0.07, 1.23), CALIZA[2])
	T.parte("detalle")
	for x: float in [-0.49, 0.0, 0.49]: # portadas
		for k in 3:
			E.arco(Vector3(x, 0.05, 1.205 - k * 0.012 if x != 0.0 else 1.165 + 0.02 - k * 0.012), X, Z, 0.24 + k * 0.05, 0.42 + k * 0.05, Piezas.EQUIPO if k == 0 else CALIZA[1] * 0.7, true, "equipo" if k == 0 else "piedra", CALIZA[(k + 2) % 4])
		E.placa("vidrio", Vector3(x, 0.22, 1.236 if x != 0.0 else 1.216), X, Z, 0.012, 0.32, 0.012, E.NEGRO)
	for i in 17: # galería de estatuas
		E.placa("vidrio", Vector3(-0.70 + i * 0.0875, 0.825, 1.175 if absf(-0.70 + i * 0.0875) < 0.24 else 1.21), X, Z, 0.05, 0.14, 0.012, Color(0.18, 0.16, 0.14))
		E.placa("cal", Vector3(-0.70 + i * 0.0875, 0.81, 1.19 if absf(-0.70 + i * 0.0875) < 0.24 else 1.225), X, Z, 0.022, 0.10, 0.02, CALIZA[2])
	var ro := Vector3(0, 1.28, 1.165) # rosetón
	var tr := Transform3D(Basis(X, Z, Vector3(0, -1, 0)), ro)
	T.torno("piedra", tr, [[0.0, 0.235, 0.235], [0.03, 0.235, 0.235], [0.031, 0.20, 0.20]], CALIZA[2], 24)
	T.torno("vidrio", tr, [[0.012, 0.205, 0.205], [0.014, 0.001, 0.001]], Color(0.13, 0.15, 0.40), 24)
	for i in 8:
		var a := TAU * i / 8
		var q := Vector3(cos(a), sin(a), 0)
		T.viga(ro + Z * 0.02 + q * 0.05, ro + Z * 0.02 + q * 0.20, 0.016, CALIZA[2], "piedra")
	T.bola("cal", Transform3D(Basis(), ro + Z * 0.016), Vector3(0.05, 0.05, 0.012), CALIZA[2], 10)
	for s: float in [-1.0, 1.0]: # campanarios
		for x: float in [-0.09, 0.09]:
			E.arco(Vector3(s * 0.48 + x, 1.76, 1.205), X, Z, 0.10, 0.48, Color(0.06, 0.06, 0.07), true, "vidrio", CALIZA[2])
			if s > 0:
				E.arco(Vector3(0.725, 1.76, 0.96 + x), -Z, X, 0.10, 0.48, Color(0.06, 0.06, 0.07), true, "vidrio", CALIZA[2])
		E.arco(Vector3(s * 0.48, 1.00, 1.205), X, Z, 0.15, 0.56, VIDRIERA, true, "vidrio", CALIZA[2])
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			_pinaculo(Vector3(s * 0.48 + q.x * 0.23, 2.37, 0.96 + q.y * 0.23), 0.034, 0.24)
		for i in 5:
			for f: Array in [[X, Vector3(s * 0.48, 2.42, 1.20)], [Z, Vector3(s * 0.48 + 0.24, 2.42, 0.96)]]:
				T.viga(f[1] + f[0] * (i - 2) * 0.08 - Y * 0.05, f[1] + f[0] * (i - 2) * 0.08 + Y * 0.05, 0.018, CALIZA[2], "piedra")
	E.arco(Vector3(0.725, 1.00, 0.96), -Z, X, 0.15, 0.56, VIDRIERA, true, "vidrio", CALIZA[2])
	for s: float in [-1.0, 1.0]:
		E.tapiz(Vector3(s * 0.245, 0.68, 1.28), X, Z, 0.09, 0.36)
	# aguja del crucero
	T.parte("techo")
	var ag := Vector3(0, 1.92, -0.40)
	T.cilindro("piedra", ag, 0.10, 0.09, 0.18, PLOMO[1], 8, true)
	T.cilindro("piedra", ag + Y * 0.18, 0.12, 0.004, 1.0, PLOMO[0], 8, true)
	T.parte("detalle")
	for i in 7:
		for a in 4:
			T.bola("piedra", Transform3D(Basis(), ag + Vector3(cos(a * PI / 2) * 0.12 * (1 - i / 7.5), 0.22 + i * 0.13, sin(a * PI / 2) * 0.12 * (1 - i / 7.5))), Vector3.ONE * 0.018, PLOMO[1], 5)
	T.viga(ag + Y * 1.16, ag + Y * 1.36, 0.014, E.ORO, "oro")
	T.viga(ag + Vector3(-0.05, 1.29, 0), ag + Vector3(0.05, 1.29, 0), 0.014, E.ORO, "oro")
	E.arbol(Vector3(1.18, 0, 0.62), 0.5)
	E.arbol(Vector3(-1.18, 0, 0.90), 0.5)
	E.puesto(Vector3(0.92, 0, 1.06), 0.36)
	_matas([Vector2(1.15, -0.5), Vector2(-1.05, 1.28), Vector2(1.2, -1.1), Vector2(1.02, 0.16)])
	T.andamio(Vector3(-0.7, 0, 1.24), Vector3(0.7, 0, 1.24), Z * 0.14, 1.6)


# --- Edad 4 ---


## Cuerpo de palacio: dos plantas, balaustrada dorada y cubierta baja.
func _ala(a: Vector3, b: Vector3, nx: int, nz: int) -> void:
	T.parte("muro")
	E.cuerpo(a, b)
	for y: float in [a.y + 0.36, b.y - 0.05]:
		T.caja("cal", Vector3(a.x - 0.015, y, a.z - 0.015), Vector3(b.x + 0.03, y + 0.035, b.z + 0.03), E.S.marco)
	E.faldones(Vector3(a.x, b.y, a.z), b, 0.24, 0.16, 0.0)
	var c := Vector3((a.x + b.x) / 2, b.y + 0.24, (a.z + b.z) / 2)
	var m := Vector3((b.x - a.x) / 2 - 0.16, 0, (b.z - a.z) / 2 - 0.16)
	T.caja("piedra", c - m, c + m + Y * 0.02, E.S.techo_c[1])
	T.parte("detalle")
	for f: Array in [[c - m + Z * m.z * 2, c + m], [c + m, c + m - Z * m.z * 2]]: # crestería dorada
		T.viga(f[0] + Y * 0.03, f[1] + Y * 0.03, 0.026, E.ORO, "oro")
		T.viga(Vector3(f[0].x, b.y + 0.02, f[0].z), Vector3(f[1].x, b.y + 0.02, f[1].z), 0.02, E.ORO, "oro")
	for i in nx:
		var x := lerpf(a.x, b.x, (i + 0.5) / nx)
		E.arco(Vector3(x, a.y + 0.06, b.z), X, Z, 0.105, 0.26, Color(0.12, 0.16, 0.21), false, "vidrio", E.S.marco)
		E.placa("vidrio", Vector3(x, a.y + 0.52, b.z), X, Z, 0.10, 0.20, 0.024, Color(0.12, 0.16, 0.21))
		E.placa("cal", Vector3(x, a.y + 0.52, b.z), X, Z, 0.012, 0.20, 0.03, E.S.marco)
	for i in nz:
		var z := lerpf(b.z, a.z, (i + 0.5) / nz)
		E.arco(Vector3(b.x, a.y + 0.06, z), -Z, X, 0.105, 0.26, Color(0.12, 0.16, 0.21), false, "vidrio", E.S.marco)
		E.placa("vidrio", Vector3(b.x, a.y + 0.52, z), -Z, X, 0.10, 0.20, 0.024, Color(0.12, 0.16, 0.21))
		E.placa("cal", Vector3(b.x, a.y + 0.52, z), -Z, X, 0.012, 0.20, 0.03, E.S.marco)


func _versalles() -> void:
	T.alto_muro = 0.95
	T.alto_techo = 1.7
	E.S.muro = "ladrillo"
	E.S.muro_c = [Color(0.66, 0.38, 0.26), Color(0.62, 0.34, 0.23), Color(0.70, 0.44, 0.31)]
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.56, 0.53, 0.47))
	for i in 8: # patio ajedrezado
		for j in 7:
			T.caja("piedra", Vector3(-0.66 + i * 0.165, 0.03, -0.50 + j * 0.165), Vector3(-0.66 + i * 0.165 + 0.16, 0.036, -0.50 + j * 0.165 + 0.16), Color(0.84, 0.81, 0.74) if (i + j) % 2 else Color(0.36, 0.35, 0.35))
	_ala(Vector3(-1.32, 0.03, -1.30), Vector3(1.32, 0.78, -0.62), 0, 4)
	_ala(Vector3(-1.32, 0.03, -0.66), Vector3(-0.74, 0.78, 0.56), 3, 7)
	_ala(Vector3(0.74, 0.03, -0.66), Vector3(1.32, 0.78, 0.56), 3, 7)
	# pabellón central con cúpula truncada
	T.parte("muro")
	E.S.muro = "sillar"
	E.S.muro_c = CALIZA
	E.cuerpo(Vector3(-0.42, 0.03, -1.22), Vector3(0.42, 1.10, -0.50))
	T.caja("cal", Vector3(-0.45, 1.07, -1.24), Vector3(0.46, 1.12, -0.46), E.S.marco)
	E.faldones(Vector3(-0.42, 1.12, -1.22), Vector3(0.42, 1.12, -0.50), 0.52, 0.15, 0.03)
	T.caja("oro", Vector3(-0.28, 1.63, -1.08), Vector3(0.28, 1.67, -0.64), E.ORO)
	T.caja("piedra", Vector3(-0.245, 1.67, -1.045), Vector3(0.245, 1.68, -0.675), E.S.techo_c[1])
	T.parte("detalle")
	for i in 3:
		var x := -0.25 + i * 0.25
		E.arco(Vector3(x, 0.03, -0.50), X, Z, 0.16, 0.40, Piezas.EQUIPO if i == 1 else Color(0.12, 0.16, 0.21), false, "equipo" if i == 1 else "vidrio", E.S.marco)
		E.arco(Vector3(x, 0.52, -0.50), X, Z, 0.14, 0.40, Color(0.12, 0.16, 0.21), false, "vidrio", E.S.marco)
	for x: float in [-0.375, -0.125, 0.125, 0.375]:
		T.cilindro("cal", Vector3(x, 0.03, -0.42), 0.032, 0.028, 0.44, Color(0.72, 0.42, 0.38), 10)
	T.caja("cal", Vector3(-0.42, 0.47, -0.48), Vector3(0.42, 0.51, -0.36), E.S.marco)
	for i in 13:
		T.viga(Vector3(-0.40 + i * 0.066, 0.51, -0.375), Vector3(-0.40 + i * 0.066, 0.59, -0.375), 0.012, E.ORO, "oro")
	T.viga(Vector3(-0.41, 0.60, -0.375), Vector3(0.41, 0.60, -0.375), 0.018, E.ORO, "oro")
	E.reloj(Vector3(0, 1.24, -0.42), X, Z, 0.12)
	for x: float in [-0.74 - 0.29, 0.74 + 0.29]: # frontón de los pabellones, con columnas
		for k in 4:
			T.cilindro("cal", Vector3(x - 0.21 + k * 0.14, 0.06, 0.62), 0.024, 0.021, 0.62, E.S.marco, 10)
		T.caja("cal", Vector3(x - 0.27, 0.68, 0.55), Vector3(x + 0.27, 0.75, 0.68), E.S.marco)
		for s: float in [-1.0, 1.0]:
			T.viga(Vector3(x + 0.29 * s, 0.76, 0.61), Vector3(x, 0.94, 0.61), 0.034, E.S.marco, "cal", 0.14)
		for q: Array in [[Vector3(x - 0.26, 0.75, 0.66), Vector3(x + 0.26, 0.75, 0.66), Vector3(x, 0.92, 0.66)]]:
			T.cara("equipo", q, Piezas.EQUIPO, [X, Y, Z], 0.2)
			T.cara("equipo", [q[1], q[0], q[2]], Piezas.EQUIPO, [X, Y, Z], 0.2)
		T.bola("oro", Transform3D(Basis(), Vector3(x, 0.81, 0.665)), Vector3(0.045, 0.045, 0.012), E.ORO, 10)
	# verja dorada y parterres
	for i in 40:
		var x := -1.34 + i * 0.0687
		if absf(x) > 0.17:
			T.viga(Vector3(x, 0.05, 1.34), Vector3(x, 0.32, 1.34), 0.012, E.ORO, "oro")
			T.cilindro("oro", Vector3(x, 0.32, 1.34), 0.012, 0.002, 0.035, E.ORO, 5)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.10, 0.27]:
			T.viga(Vector3(0.18 * s, y, 1.34), Vector3(1.36 * s, y, 1.34), 0.014, E.ORO, "oro")
		T.caja("cal", Vector3(0.20 * s - 0.045, 0.03, 1.295), Vector3(0.20 * s + 0.045, 0.40, 1.385), E.S.marco)
		T.bola("oro", Transform3D(Basis(), Vector3(0.20 * s, 0.45, 1.34)), Vector3.ONE * 0.045, E.ORO, 8)
		T.caja("hoja", Vector3(0.32 * s if s > 0 else -1.24, 0.03, 0.82), Vector3(1.24 if s > 0 else -0.32, 0.045, 1.22), Color(0.26, 0.42, 0.14))
		for i in 13: # broderie de boj y flores
			var t := i / 12.0
			for z: float in [0.84, 1.20]:
				T.mata(Vector3(lerpf(0.33, 1.23, t) * s, 0.06, z), 0.034, Color(0.14, 0.30, 0.09), 8)
			T.mata(Vector3(lerpf(0.42, 1.14, t) * s, 0.06, 1.02 + sin(t * TAU) * 0.10), 0.034, Color(0.72, 0.20, 0.26) if i % 2 else Color(0.85, 0.75, 0.40), 8)
			T.mata(Vector3(lerpf(0.42, 1.14, t) * s, 0.06, 1.02 - sin(t * TAU) * 0.10), 0.034, Color(0.14, 0.30, 0.09), 8)
	T.cilindro("cal", Vector3(0, 0.03, 0.90), 0.19, 0.19, 0.06, E.S.marco, 20)
	T.cilindro("vidrio", Vector3(0, 0.091, 0.90), 0.16, 0.16, 0.004, Color(0.12, 0.34, 0.44), 20)
	T.cilindro("oro", Vector3(0, 0.09, 0.90), 0.05, 0.03, 0.10, E.ORO, 10)
	T.bola("tela", Transform3D(Basis(), Vector3(0, 0.26, 0.90)), Vector3(0.03, 0.09, 0.03), Color(0.80, 0.88, 0.92), 8)
	T.andamio(Vector3(-0.7, 0, -0.44), Vector3(0.7, 0, -0.44), Z * 0.20, 0.9)


# --- Edad 5 ---


## Media anchura de la torre a la altura `y`.
func _perfil(y: float) -> float:
	return 0.045 + 1.10 * exp(-y * 1.02) + 0.05 * clampf(1.0 - y / 4.2, 0.0, 1.0)


func _eiffel() -> void:
	T.alto_muro = 1.9
	T.alto_techo = 4.6
	var h := Color(0.34, 0.235, 0.165)
	var claro := Color(0.43, 0.31, 0.22)
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.025, 1.42), Color(0.60, 0.55, 0.45))
	for q: Array in [[-1.38, -0.42, -0.36, 0.42], [0.36, -0.42, 1.38, 0.42], [-0.36, -1.38, 0.36, -0.40], [-0.36, 0.44, 0.36, 1.38]]:
		T.caja("hoja", Vector3(q[0], 0.025, q[1]), Vector3(q[2], 0.035, q[3]), Color(0.27, 0.42, 0.15))
	var y1 := 0.86
	var y2 := 1.72
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			T.parte("cimiento")
			var b := Vector3(sx, 0, sz) * 0.97
			T.caja("piedra", b - Vector3(0.24, 0, 0.24), b + Vector3(0.24, 0.12, 0.24), Color(0.74, 0.68, 0.56))
			T.caja("piedra", b - Vector3(0.20, -0.12, 0.20), b + Vector3(0.20, 0.17, 0.20), Color(0.68, 0.62, 0.50))
			T.parte("varas")
			var antes: Array = []
			var pasos := 13
			for i in pasos: # cada pata es una viga de celosía
				var y := lerpf(0.16, 1.94, float(i) / (pasos - 1))
				var f := _perfil(y)
				var g := 0.34 * (0.35 + 0.65 * f)
				var ahora: Array = []
				for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
					ahora.append(Vector3(sx * maxf(f - g * q.x, 0.012), y, sz * maxf(f - g * q.y, 0.012)))
				if not antes.is_empty():
					for k in 4:
						T.viga(antes[k], ahora[k], 0.034 - 0.008 * i / pasos, h, "cal")
						T.viga(antes[k], ahora[(k + 1) % 4], 0.014, claro, "cal")
						T.viga(antes[(k + 1) % 4], ahora[k], 0.014, claro, "cal")
						T.viga(ahora[k], ahora[(k + 1) % 4], 0.018, h, "cal")
				antes = ahora
	# arcos entre las patas
	T.parte("detalle")
	for f: Array in [[X, Z], [Z, X], [X, -Z], [Z, -X]]:
		var antes := Vector3.ZERO
		for i in 15:
			var t := PI * i / 14
			var y := 0.26 + 0.50 * sin(t)
			var p: Vector3 = f[0] * cos(t) * 0.62 + Y * y + f[1] * (_perfil(y) - 0.01)
			if i > 0:
				T.viga(antes, p, 0.034, claro, "cal")
				if absf(cos(t)) < 0.72:
					T.viga(p, p * Vector3(1, 0, 1) + Y * 0.86, 0.012, h, "cal")
			antes = p
	# plataformas
	for e: Array in [[y1, 0.10, 0.07], [y2, 0.07, 0.05], [3.92, 0.075, 0.04]]:
		T.parte("techo" if e[0] > 1.0 else "muro")
		var w: float = _perfil(e[0]) + e[1]
		T.caja("cal", Vector3(-w, e[0], -w), Vector3(w, e[0] + e[2], w), h)
		T.parte("detalle")
		for f: Array in [[X, Z], [-Z, X]]:
			E.placa("equipo", f[1] * w + Y * (e[0] + e[2] * 0.5), f[0], f[1], w * 2.0, e[2] * 0.62, 0.012, Piezas.EQUIPO)
			var k := int(w * 2 / 0.075)
			for i in k + 1:
				T.viga(f[1] * w + f[0] * (w * 2.0 * i / k - w) + Y * (e[0] + e[2]), f[1] * w + f[0] * (w * 2.0 * i / k - w) + Y * (e[0] + e[2] + 0.06), 0.010, claro, "cal")
			T.viga(f[1] * w - f[0] * w + Y * (e[0] + e[2] + 0.06), f[1] * w + f[0] * w + Y * (e[0] + e[2] + 0.06), 0.014, claro, "cal")
	# fuste
	T.parte("techo")
	var n := 20
	for i in n:
		var y0 := lerpf(y2 + 0.05, 3.94, float(i) / n)
		var yb := lerpf(y2 + 0.05, 3.94, float(i + 1) / n)
		var a := _perfil(y0)
		var b := _perfil(yb)
		var esq := [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]
		for k in 4:
			var p: Vector2 = esq[k]
			var q: Vector2 = esq[(k + 1) % 4]
			T.viga(Vector3(p.x * a, y0, p.y * a), Vector3(p.x * b, yb, p.y * b), 0.030, h, "cal")
			T.viga(Vector3(p.x * a, y0, p.y * a), Vector3(q.x * b, yb, q.y * b), 0.014, claro, "cal")
			T.viga(Vector3(q.x * a, y0, q.y * a), Vector3(p.x * b, yb, p.y * b), 0.014, claro, "cal")
			T.viga(Vector3(p.x * b, yb, p.y * b), Vector3(q.x * b, yb, q.y * b), 0.014, h, "cal")
	T.parte("detalle")
	T.caja("cal", Vector3(-0.07, 3.96, -0.07), Vector3(0.07, 4.12, 0.07), h)
	T.torno("cal", Transform3D(Basis(), Y * 4.12), [[0.0, 0.09, 0.09], [0.06, 0.07, 0.07], [0.10, 0.02, 0.02], [0.11, 0.01, 0.01]], claro, 12)
	T.viga(Y * 4.2, Y * 4.62, 0.020, h, "cal")
	T.bloque("luz", Transform3D(Basis(), Y * 4.24), Vector3.ONE * 0.05, Color(1.0, 0.86, 0.5))
	for x: float in [-1.0, -0.6, 0.6, 1.0]:
		E.arbol(Vector3(x, 0.03, 0.30 if absf(x) < 0.8 else -0.2), 0.36)
	E.arbol(Vector3(0.24, 0.03, 1.22), 0.34)
	E.arbol(Vector3(-0.24, 0.03, 1.22), 0.34)
	E.farola(Vector3(0.44, 0.03, 0.62))
	E.farola(Vector3(-0.44, 0.03, 1.30))
	for i in 10:
		T.mata(Vector3(-0.16 + (i % 5) * 0.08, 0.05, 0.62 + int(i / 5.0) * 0.30), 0.04, Color(0.75, 0.20, 0.24) if i % 2 else Color(0.86, 0.76, 0.35), 10)
	T.andamio(Vector3(-0.8, 0, 1.12), Vector3(0.8, 0, 1.12), Z * 0.16, 0.7)


# --- Edad 6 ---


## Cubo hueco de mármol blanco con ascensor panorámico, nube de lona tensada y escalinata.
func _arco() -> void:
	T.alto_muro = 2.4
	T.alto_techo = 2.7
	var blanco := Color(0.90, 0.89, 0.86)
	var cristal := Color(0.17, 0.25, 0.31)
	var w := 1.06
	var g := 0.30 # grueso de los pilares
	var alto := 2.34
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.62, 0.61, 0.58))
	for k in 5:
		T.caja("cal", Vector3(-w - 0.10 + k * 0.012, 0.03 + k * 0.03, -1.10), Vector3(w + 0.10 - k * 0.012, 0.06 + k * 0.03, 1.14 - k * 0.055), Color(0.78, 0.77, 0.73) * (1.0 - 0.03 * (k % 2)))
	var y0 := 0.18
	T.parte("muro")
	for s: float in [-1.0, 1.0]:
		var x0 := minf(s * w, s * (w - g))
		T.caja("cal", Vector3(x0, y0, -0.94), Vector3(x0 + g, y0 + alto, 0.86), blanco)
		for f in 12: # oficinas: retícula de cristal en la cara de fuera y en la que mira al hueco
			var y := y0 + 0.13 + f * 0.17
			if s > 0:
				for i in 11:
					E.placa("vidrio", Vector3(w, y, 0.74 - i * 0.156), -Z, X, 0.125, 0.125, 0.008, T.tono(cristal if (i * 5 + f * 3) % 7 else Color(0.46, 0.58, 0.64), 0.12))
			else:
				for i in 9:
					E.placa("vidrio", Vector3(-(w - g), y, 0.60 - i * 0.156), -Z, X, 0.125, 0.125, 0.008, T.tono(cristal if (i * 3 + f * 5) % 6 else Color(0.40, 0.52, 0.58), 0.12))
	T.parte("techo")
	T.caja("cal", Vector3(-w, y0 + alto - 0.02, -0.94), Vector3(w, y0 + alto + 0.28, 0.86), blanco)
	var yt := y0 + alto + 0.28 # azotea con patios, mirador y jardín
	T.caja("piedra", Vector3(-w + 0.07, yt, -0.87), Vector3(w - 0.07, yt + 0.006, 0.79), Color(0.58, 0.57, 0.54))
	for i in 4:
		for j in 3:
			var q := Vector3(-0.72 + i * 0.48, yt, -0.58 + j * 0.54)
			var claro := (i + j) % 2 == 0
			T.caja("vidrio" if claro else "hoja", q - Vector3(0.16, 0, 0.18), q + Vector3(0.16, 0.02, 0.18), Color(0.20, 0.30, 0.37) if claro else Color(0.25, 0.39, 0.15))
	for q: Array in [[-w, w, 0.80, 0.86], [-w, w, -0.94, -0.88], [w - 0.06, w, -0.94, 0.86], [-w, -w + 0.06, -0.94, 0.86]]:
		T.caja("cal", Vector3(q[0], yt, q[2]), Vector3(q[1], yt + 0.05, q[3]), blanco)
	T.parte("detalle")
	for f: Array in [[Vector3(0, y0 + alto + 0.13, 0.86), X, Z, w * 2 - 0.10, 13], [Vector3(w, y0 + alto + 0.13, -0.04), -Z, X, 1.70, 11]]: # planta alta
		for i in int(f[4]):
			for j in 2:
				E.placa("vidrio", f[0] + f[1] * float(f[3]) * ((i + 0.5) / int(f[4]) - 0.5) + Y * (j * 0.12 - 0.06), f[1], f[2], float(f[3]) / int(f[4]) - 0.03, 0.095, 0.008, T.tono(cristal, 0.12))
	for s: float in [-1.0, 1.0]: # canto biselado hacia la plaza
		E.placa("cal", Vector3(s * (w - g / 2), y0 + alto / 2, 0.862), X, Z, g - 0.05, alto - 0.1, 0.012, blanco * 1.02)
		for f in 8:
			E.placa("piedra", Vector3(s * (w - g / 2), y0 + 0.14 + f * 0.29, 0.874), X, Z, g - 0.05, 0.010, 0.006, Color(0.62, 0.61, 0.58))
		E.placa("equipo", Vector3(s * (w - g / 2), y0 + alto * 0.62, 0.874), X, Z, 0.13, alto * 0.42, 0.016, Piezas.EQUIPO)
	E.placa("equipo", Vector3(w + 0.004, y0 + alto + 0.255, -0.04), -Z, X, 1.76, 0.035, 0.012, Piezas.EQUIPO)
	E.placa("equipo", Vector3(0, y0 + alto + 0.255, 0.864), X, Z, w * 2 - 0.04, 0.035, 0.012, Piezas.EQUIPO)
	# torre de ascensores
	var c := Vector3(0.30, y0, 0.10)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		T.viga(c + Vector3(q.x * 0.10, 0, q.y * 0.10), c + Vector3(q.x * 0.10, alto, q.y * 0.10), 0.020, Color(0.80, 0.81, 0.82), "acero")
	for i in 10:
		var y := alto * i / 10.0
		for f: Array in [[X, Z], [Z, X]]:
			T.viga(c + f[1] * 0.10 - f[0] * 0.10 + Y * y, c + f[1] * 0.10 + f[0] * 0.10 + Y * (y + alto / 10), 0.010, Color(0.74, 0.75, 0.76), "acero")
			T.viga(c + f[1] * 0.10 - f[0] * 0.10 + Y * y, c + f[1] * 0.10 + f[0] * 0.10 + Y * y, 0.012, Color(0.74, 0.75, 0.76), "acero")
	T.caja("vidrio", c + Vector3(-0.07, 0.72, -0.07), c + Vector3(0.07, 0.92, 0.07), Color(0.45, 0.60, 0.68))
	# nube: lona tensada
	for i in 5:
		for j in 4:
			var q := Vector3(-0.50 + i * 0.20, 0.62 + 0.09 * sin(i * 1.7 + j * 1.1), 0.18 + j * 0.16)
			var v: Array = []
			for k: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				v.append(Vector3(q.x + k.x * 0.20, 0.62 + 0.09 * sin((i + k.x) * 1.7 + (j + k.y) * 1.1), q.z + k.y * 0.16))
			T.cara("tela", v, Color(0.95, 0.95, 0.93), [X, Y, Z, X], 0.2)
			v.reverse()
			T.cara("tela", v, Color(0.80, 0.80, 0.80), [X, Y, Z, X], 0.2)
	for q: Vector2 in [Vector2(-0.48, 0.80), Vector2(0.46, 0.80), Vector2(-0.48, 0.20)]:
		T.viga(Vector3(q.x, y0, q.y), Vector3(q.x, 0.92, q.y), 0.014, Color(0.85, 0.85, 0.85), "acero")
	for x: float in [-1.26, -0.78, 0.78, 1.26]:
		E.arbol(Vector3(x, 0.03, 1.26), 0.40, Color(0.24, 0.43, 0.13))
	E.farola(Vector3(-0.36, 0.03, 1.30))
	E.farola(Vector3(0.40, 0.03, 1.30))
	for i in 9:
		T.mata(Vector3(1.32, 0.06, 0.90 - i * 0.22), 0.07, Color(0.16, 0.31, 0.09), 24)
	T.andamio(Vector3(-1.0, 0, 0.92), Vector3(1.0, 0, 0.92), Z * 0.22, 1.6)
