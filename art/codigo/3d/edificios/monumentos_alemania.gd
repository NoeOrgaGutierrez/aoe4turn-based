extends RefCounted
## Monumentos alemanes, uno por cada edad a la que dan paso: santuario del bosque, catedral de Aquisgrán, palacio de Sanssouci,
## Reichstag y torre de Berlín.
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
	for e in range(2, 7):
		r["building/monument_alemania_age%d" % e] = {"tamano": Vector2i(192, 288), "ancla": Vector2i(96, 240)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_bosque", "_aquisgran", "_sanssouci", "_reichstag", "_torre_tv"][E.edad - 2])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



## Bosque sagrado: robles viejos, ídolos de madera, altar de piedra y cerco de postes con cráneos.
func _bosque() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 2.6
	T.parte("cimiento")
	T.cilindro("tierra", Vector3.ZERO, 1.40, 1.34, 0.05, Color(0.33, 0.29, 0.16), 40, true)
	T.cilindro("hoja", Y * 0.05, 1.28, 1.28, 0.006, Color(0.25, 0.34, 0.14), 40)
	T.cilindro("tierra", Y * 0.056, 0.66, 0.62, 0.006, Color(0.42, 0.34, 0.22), 28)
	T.parte("varas")
	var roble := Color(0.30, 0.21, 0.14)
	for q: Array in [[Vector3(-0.66, 0.05, -0.62), 2.1, 0.17], [Vector3(0.52, 0.05, -0.92), 1.7, 0.12], [Vector3(-1.0, 0.05, 0.36), 1.45, 0.10]]: # robles
		var p: Vector3 = q[0]
		var h: float = q[1]
		var g: float = q[2]
		for k in 6: # raíces
			var a := TAU * k / 6 + 0.3
			T.miembro("madera", p + Y * 0.12, p + Vector3(cos(a), 0, sin(a)) * g * 2.2, g * 0.55, g * 0.2, roble)
		T.miembro("madera", p, p + Vector3(0.04, h * 0.5, 0.02), g, g * 0.72, roble)
		var o := p + Vector3(0.04, h * 0.48, 0.02)
		for k in 7:
			var a := TAU * k / 7 + h
			var punta := o + Vector3(cos(a) * h * 0.26, h * (0.20 + 0.10 * (k % 3)), sin(a) * h * 0.26)
			T.parte("varas")
			T.miembro("madera", o, punta, g * 0.46, g * 0.18, roble)
			T.parte("techo")
			T.mata(punta, h * 0.19, T.tono(Color(0.19, 0.33, 0.10), 0.08), 130)
			T.mata(punta + Y * h * 0.10 - Vector3(cos(a), 0, sin(a)) * h * 0.10, h * 0.17, T.tono(Color(0.25, 0.40, 0.13), 0.08), 100)
		T.mata(o + Y * h * 0.42, h * 0.22, Color(0.27, 0.42, 0.14), 150)
		T.parte("varas")
	T.parte("muro") # altar
	T.caja("piedra", Vector3(-0.24, 0.05, 0.12), Vector3(-0.10, 0.27, 0.36), Piezas.PIEDRA[1], 0.012)
	T.caja("piedra", Vector3(0.18, 0.05, 0.12), Vector3(0.32, 0.27, 0.36), Piezas.PIEDRA[0], 0.012)
	T.bloque("piedra", Transform3D(Basis(), Vector3(0.04, 0.31, 0.24)), Vector3(0.68, 0.09, 0.36), Piezas.PIEDRA[2], 0.014, 0.01)
	T.parte("detalle")
	T.cilindro("oro", Vector3(0.04, 0.355, 0.24), 0.05, 0.075, 0.07, E.ORO, 12, true)
	for x: float in [-0.16, 0.22]:
		T.bola("luz", Transform3D(Basis(), Vector3(x, 0.40, 0.24)), Vector3(0.022, 0.045, 0.022), Color(1.0, 0.62, 0.18), 6)
	for q: Array in [[Vector3(-0.42, 0.05, 0.72), 1.02], [Vector3(0.72, 0.05, 0.10), 1.16], [Vector3(0.46, 0.05, 0.72), 0.88]]: # ídolos
		var p: Vector3 = q[0]
		var h: float = q[1]
		var n := Vector3(0.707, 0, 0.707)
		var u := Vector3(0.707, 0, -0.707)
		T.cilindro("madera", p, 0.085, 0.072, h * 0.74, Color(0.44, 0.31, 0.19), 9, true)
		T.cilindro("equipo", p + Y * h * 0.40, 0.086, 0.084, 0.09, Piezas.EQUIPO, 10)
		T.bola("madera", Transform3D(Basis(), p + Y * h * 0.86), Vector3(0.10, 0.14, 0.10), Color(0.50, 0.36, 0.22), 9)
		for s: float in [-1.0, 1.0]:
			T.bola("vidrio", Transform3D(Basis(), p + n * 0.088 + u * 0.036 * s + Y * h * 0.89), Vector3.ONE * 0.017, E.NEGRO, 6)
		T.miembro("madera", p + n * 0.09 + Y * h * 0.88, p + n * 0.115 + Y * h * 0.82, 0.014, 0.022, Color(0.44, 0.31, 0.19))
		E.placa("vidrio", p + n * 0.085 + Y * h * 0.775, u, n, 0.06, 0.018, 0.014, E.NEGRO)
	for i in 13: # cerco con cuerdas y telas
		var a := 0.785 + 0.42 + (TAU - 0.84) * i / 12.0
		var p := Vector3(cos(a), 0, sin(a)) * 1.27 + Y * 0.05
		T.cilindro("madera", p, 0.036, 0.030, 0.42, T.tono(Piezas.TABLA * 1.2, 0.12), 7)
		if i % 3 == 0:
			T.bola("cal", Transform3D(Basis(), p + Y * 0.47), Vector3(0.05, 0.055, 0.06), Color(0.80, 0.73, 0.58), 8)
		if i < 12:
			var b := 0.785 + 0.42 + (TAU - 0.84) * (i + 1) / 12.0
			var q := Vector3(cos(b), 0, sin(b)) * 1.27 + Y * 0.05
			T.viga(p + Y * 0.34, (p + q) / 2 + Y * 0.28, 0.012, Color(0.68, 0.58, 0.40), "tela")
			T.viga((p + q) / 2 + Y * 0.28, q + Y * 0.34, 0.012, Color(0.68, 0.58, 0.40), "tela")
			var u := (q - p).normalized()
			E.placa("equipo", (p + q) / 2 + Y * 0.21, u, u.cross(Y), 0.10, 0.13, 0.012, Piezas.EQUIPO)
	P.hoguera(Vector3(-0.02, 0.05, 0.86), 0.10)
	for k in 3:
		P.tinaja(Vector3(0.62 + k * 0.11, 0.05, 0.42 - k * 0.03), 0.045, Color(0.45, 0.26, 0.16))
	_matas([Vector2(-1.2, 0.72), Vector2(1.16, -0.36), Vector2(0.12, -1.24), Vector2(0.98, 0.72)], Color(0.80, 0.76, 0.84))
	T.andamio(Vector3(-0.6, 0, 1.0), Vector3(0.6, 0, 1.0), Z * 0.12, 0.8)


## Ventana gótica alta con tracería.
func _ventanal(c: Vector3, u: Vector3, n: Vector3, w: float, h: float, piedra: Color) -> void:
	E.arco(c, u, n, w, h, Color(0.12, 0.16, 0.30), true, "vidrio", piedra)
	for s: float in [-0.17, 0.17]:
		E.placa("piedra", c + u * w * s + Y * h * 0.42, u, n, 0.012, h * 0.80, 0.034, piedra)


## Octógono con cúpula gallonada, coro de cristal y torre de poniente con aguja.
func _aquisgran() -> void:
	T.alto_muro = 1.7
	T.alto_techo = 3.0
	var ped := [Color(0.60, 0.57, 0.51), Color(0.54, 0.51, 0.46), Color(0.66, 0.62, 0.55), Color(0.50, 0.46, 0.41)]
	var clara := Color(0.74, 0.70, 0.62)
	var plomo := Color(0.33, 0.37, 0.40)
	E.S.muro = "sillar"
	E.S.muro_c = ped
	E.S.marco = clara
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.24, 0, -1.40), Vector3(1.24, 0.05, 1.40), Color(0.48, 0.46, 0.42))
	var c := Vector3(-0.02, 0.05, 0.02)
	T.parte("muro")
	for q: Array in [[0.80, 0.72, 16], [0.50, 1.62, 8]]: # deambulatorio de dieciséis lados y octógono
		var r: float = q[0]
		var h: float = q[1]
		var lados: int = q[2]
		var w := 2.0 * r * tan(PI / lados)
		T.cilindro("piedra", c, r / cos(PI / lados) * 0.985, r / cos(PI / lados) * 0.985, h, ped[1] * 0.75, lados)
		for i in lados:
			var a := TAU * (i + 0.5) / lados
			var n := Vector3(cos(a), 0, sin(a))
			if n.x + n.z < -0.2:
				continue
			var u := Vector3(n.z, 0, -n.x)
			T.parte("muro")
			T.aparejo("piedra", c + n * r - u * w / 2 + Y * (0.0 if lados == 16 else 0.70), u, n, w, h if lados == 16 else h - 0.70, 0.095, 0.17, ped, 0.012, 0.15)
			T.bloque("piedra", Transform3D(Basis(u, Y, u.cross(Y)), c + n * (r + 0.01) + Y * (h - 0.03)), Vector3(w + 0.02, 0.06, 0.05), clara)
			T.parte("detalle")
			if lados == 16:
				E.arco(c + n * (r + 0.014) + Y * 0.30, u, n, w * 0.42, 0.28, Color(0.10, 0.12, 0.18), false, "vidrio", clara)
			else:
				E.arco(c + n * (r + 0.014) + Y * 0.98, u, n, w * 0.40, 0.42, Color(0.12, 0.16, 0.30), false, "vidrio", clara)
				T.cara("piedra", [c + n * (r + 0.03) - u * w / 2 + Y * 1.62, c + n * (r + 0.03) + u * w / 2 + Y * 1.62, c + n * (r + 0.03) + Y * 1.92], clara, [X, Y, Z], 0.3)
				T.cara("piedra", [c + n * (r + 0.03) + u * w / 2 + Y * 1.62, c + n * (r + 0.03) - u * w / 2 + Y * 1.62, c + n * (r + 0.03) + Y * 1.92], clara, [X, Y, Z], 0.3)
				E.placa("equipo", c + n * (r + 0.03) + Y * 1.71, u, n, 0.09, 0.09, 0.014, Piezas.EQUIPO)
	T.parte("techo")
	T.torno("acero", Transform3D(Basis(), c + Y * 0.72), [[0.0, 0.84, 0.84], [0.10, 0.70, 0.70], [0.20, 0.52, 0.52]], plomo, 16)
	T.torno("acero", Transform3D(Basis(Y, PI / 8), c + Y * 1.62), [[0.0, 0.56, 0.56], [0.10, 0.55, 0.55], [0.28, 0.48, 0.48], [0.44, 0.34, 0.34], [0.54, 0.16, 0.16], [0.57, 0.12, 0.12]], plomo, 8)
	for i in 16:
		var a := TAU * i / 16
		var antes := c + Vector3(cos(a), 0, sin(a)) * 0.56 + Y * 1.63
		for k: Vector2 in [Vector2(0.55, 1.73), Vector2(0.48, 1.91), Vector2(0.34, 2.07), Vector2(0.16, 2.17)]:
			var q := c + Vector3(cos(a), 0, sin(a)) * k.x + Y * k.y
			T.viga(antes, q, 0.022, plomo * 1.25, "acero")
			antes = q
	T.parte("detalle")
	for i in 8:
		var a := TAU * i / 8
		T.viga(c + Vector3(cos(a) * 0.11, 2.18, sin(a) * 0.11), c + Vector3(cos(a) * 0.11, 2.36, sin(a) * 0.11), 0.022, plomo * 1.2, "acero")
	T.torno("acero", Transform3D(Basis(), c + Y * 2.36), [[0.0, 0.14, 0.14], [0.06, 0.10, 0.10], [0.14, 0.03, 0.03], [0.30, 0.004, 0.004]], plomo, 12)
	T.bola("oro", Transform3D(Basis(), c + Y * 2.68), Vector3.ONE * 0.03, E.ORO, 8)
	# coro gótico de cristal, hacia +x y +z del fondo
	T.parte("muro")
	E.cuerpo(Vector3(0.62, 0.05, -1.20), Vector3(1.12, 1.36, -0.42))
	T.cilindro("piedra", Vector3(0.87, 0.05, -0.42), 0.25, 0.25, 1.31, ped[2], 12, true)
	E.S.techo = "pizarra"
	E.S.techo_c = E.S.noble_c
	E.S.forma = "cuatro"
	E.faldones(Vector3(0.62, 1.36, -1.20), Vector3(1.12, 1.36, -0.24), 0.52, -1.0, 0.04)
	E.S.forma = "dos"
	T.parte("detalle")
	for z: float in [-0.58, -0.82, -1.06]:
		_ventanal(Vector3(1.125, 0.30, z), -Z, X, 0.16, 0.92, clara)
	for z: float in [-0.46, -0.70, -0.94, -1.18]:
		T.caja("piedra", Vector3(1.10, 0.05, z - 0.03), Vector3(1.20, 1.20, z + 0.03), clara)
		T.cilindro("piedra", Vector3(1.16, 1.20, z), 0.04, 0.003, 0.26, clara, 6)
	for a: float in [0.35, 1.0, 1.6]:
		var n := Vector3(cos(a), 0, sin(a))
		_ventanal(Vector3(0.87, 0.30, -0.42) + n * 0.25, Vector3(n.z, 0, -n.x), n, 0.10, 0.92, clara)
	# torre de poniente
	T.parte("muro")
	E.cuerpo(Vector3(-0.30, 0.05, 0.76), Vector3(0.26, 1.86, 1.30))
	for q: Vector2 in [Vector2(-0.30, 1.30), Vector2(0.26, 1.30), Vector2(0.26, 0.78)]:
		T.caja("piedra", Vector3(q.x - 0.05, 0.05, q.y - 0.05), Vector3(q.x + 0.05, 1.72, q.y + 0.05), clara)
		T.cilindro("piedra", Vector3(q.x, 1.72, q.y), 0.06, 0.003, 0.40, clara, 8)
	for y: float in [0.70, 1.22, 1.84]:
		T.caja("piedra", Vector3(-0.33, y, 0.74), Vector3(0.29, y + 0.04, 1.33), clara)
	T.parte("detalle")
	E.puerta(Vector3(-0.02, 0.05, 1.312), X, Z, 0.26, 0.42)
	_ventanal(Vector3(-0.02, 0.78, 1.312), X, Z, 0.24, 0.38, clara)
	for s: float in [-0.10, 0.10]:
		E.arco(Vector3(-0.02 + s, 1.32, 1.312), X, Z, 0.11, 0.40, Color(0.08, 0.08, 0.09), true, "vidrio", clara)
		E.arco(Vector3(0.272, 1.32, 1.03 + s), -Z, X, 0.11, 0.40, Color(0.08, 0.08, 0.09), true, "vidrio", clara)
	E.arco(Vector3(0.272, 0.76, 1.03), -Z, X, 0.16, 0.36, Color(0.12, 0.16, 0.30), true, "vidrio", clara)
	T.parte("techo")
	var t := Vector3(-0.02, 1.88, 1.03)
	T.cilindro("piedra", t, 0.33, 0.005, 1.14, E.S.noble_c[0], 8, true)
	T.cono_paja(t, 0.34, 1.12, E.S.noble_c, 13, Callable(), "piedra")
	T.parte("detalle")
	T.viga(t + Y * 1.10, t + Y * 1.36, 0.016, E.ORO, "oro")
	T.viga(t + Vector3(-0.05, 1.28, 0), t + Vector3(0.05, 1.28, 0), 0.014, E.ORO, "oro")
	for s: float in [-1.0, 1.0]: # capillas pequeñas
		T.parte("muro")
		E.cuerpo(Vector3(-0.02 + s * 0.62 - 0.16, 0.05, 0.86), Vector3(-0.02 + s * 0.62 + 0.16, 0.50, 1.20))
		E.piramide(Vector3(-0.02 + s * 0.62 - 0.16, 0.50, 0.86), Vector3(-0.02 + s * 0.62 + 0.16, 0.50, 1.20), 0.32, 0.05, true)
		T.parte("detalle")
		E.arco(Vector3(-0.02 + s * 0.62, 0.14, 1.212), X, Z, 0.12, 0.28, Color(0.12, 0.16, 0.30), false, "vidrio", clara)
		E.tapiz(Vector3(-0.02 + s * 0.235, 0.66, 1.34), X, Z, 0.08, 0.36)
	E.arbol(Vector3(1.06, 0.05, 0.62), 0.54)
	_matas([Vector2(-1.1, 1.24), Vector2(1.12, 1.16), Vector2(-1.14, 0.7)])
	T.andamio(Vector3(-0.8, 0, 0.90), Vector3(0.8, 0, 0.90), Z * 0.42, 1.6)


## Palacio de recreo amarillo de una planta con cúpula verde, sobre terrazas de viña y fuente.
func _sanssouci() -> void:
	T.alto_muro = 1.12
	T.alto_techo = 1.7
	var amarillo := Color(0.88, 0.70, 0.34)
	var clara := Color(0.90, 0.86, 0.76)
	E.S.muro = "estuco"
	E.S.muro_c = [amarillo]
	E.S.marco = clara
	E.S.escalon = false
	T.parte("cimiento")
	T.caja("hoja", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.25, 0.41, 0.14))
	var alturas := [0.42, 0.30, 0.18]
	for k in 3: # terrazas curvas con vides en nichos acristalados
		var z1 := 0.26 + k * 0.24
		var y: float = alturas[k]
		T.parte("cimiento")
		T.caja("cal", Vector3(-1.38 + k * 0.05, 0.02, -1.38 if k == 0 else z1 - 0.26), Vector3(1.38 - k * 0.05, y, z1), Color(0.78, 0.72, 0.58))
		T.caja("hoja", Vector3(-1.38 + k * 0.05, y, -1.38 if k == 0 else z1 - 0.26), Vector3(1.38 - k * 0.05, y + 0.006, z1), Color(0.27, 0.43, 0.15))
		T.parte("detalle")
		for i in 17:
			var x := -1.28 + k * 0.05 + i * (2.56 - k * 0.10) / 16.0
			if absf(x) < 0.20:
				continue
			E.placa("vidrio" if i % 2 else "hoja", Vector3(x, y - 0.055, z1), X, Z, 0.115, 0.085, 0.012, Color(0.30, 0.42, 0.40) if i % 2 else Color(0.20, 0.36, 0.10))
			if i % 2 == 0:
				T.mata(Vector3(x, y + 0.025, z1 - 0.05), 0.045, Color(0.18, 0.33, 0.09), 12)
		for j in 4: # escalinata
			T.caja("cal", Vector3(-0.18, 0.02, z1 - 0.02 + j * 0.055), Vector3(0.18, y - j * 0.03, z1 + 0.04 + j * 0.055), T.tono(clara * 0.92, 0.04))
	# palacio
	var y0 := 0.42
	for q: Array in [[-1.24, -0.28], [0.28, 1.24]]:
		T.parte("muro")
		var a := Vector3(q[0], y0, -0.86)
		var b := Vector3(q[1], y0 + 0.58, -0.18)
		E.cuerpo(a, b)
		T.caja("cal", Vector3(a.x - 0.02, y0 + 0.55, a.z - 0.02), Vector3(b.x + 0.03, y0 + 0.60, b.z + 0.03), clara)
		T.parte("techo")
		T.caja("cal", Vector3(a.x, y0 + 0.60, a.z), Vector3(b.x, y0 + 0.62, b.z), Color(0.44, 0.47, 0.45))
		T.parte("detalle")
		var n := 11
		for i in n: # balaustrada con jarrones
			var x := lerpf(a.x, b.x, float(i) / (n - 1))
			T.viga(Vector3(x, y0 + 0.60, b.z + 0.01), Vector3(x, y0 + 0.69, b.z + 0.01), 0.022, clara, "cal")
			if i % 5 == 0:
				T.torno("cal", Transform3D(Basis(), Vector3(x, y0 + 0.71, b.z + 0.01)), [[0.0, 0.02, 0.02], [0.05, 0.035, 0.035], [0.09, 0.015, 0.015], [0.11, 0.03, 0.03]], clara, 8)
		T.viga(Vector3(a.x, y0 + 0.70, b.z + 0.01), Vector3(b.x, y0 + 0.70, b.z + 0.01), 0.030, clara, "cal")
		if b.x > 1.0:
			for i in 8:
				var z := lerpf(b.z, a.z, i / 7.0)
				T.viga(Vector3(b.x + 0.01, y0 + 0.60, z), Vector3(b.x + 0.01, y0 + 0.69, z), 0.022, clara, "cal")
			T.viga(Vector3(b.x + 0.01, y0 + 0.70, a.z), Vector3(b.x + 0.01, y0 + 0.70, b.z), 0.030, clara, "cal")
			for i in 3:
				E.arco(Vector3(b.x, y0 + 0.04, -0.32 - i * 0.20), -Z, X, 0.12, 0.42, Color(0.16, 0.21, 0.26), false, "vidrio", clara)
		for i in 5:
			var x := lerpf(a.x, b.x, (i + 0.5) / 5)
			E.arco(Vector3(x, y0 + 0.03, b.z), X, Z, 0.090, 0.40, Color(0.16, 0.21, 0.26), false, "vidrio", clara)
		for i in 6: # atlantes entre las ventanas
			var x := lerpf(a.x, b.x, i / 5.0)
			T.miembro("cal", Vector3(x, y0 + 0.20, b.z + 0.03), Vector3(x, y0 + 0.44, b.z + 0.035), 0.012, 0.020, clara)
			T.bola("cal", Transform3D(Basis(), Vector3(x, y0 + 0.50, b.z + 0.04)), Vector3.ONE * 0.024, clara, 7)
	T.parte("muro") # rotonda
	var c := Vector3(0, y0, -0.34)
	T.cilindro("cal", c, 0.36, 0.36, 0.66, amarillo, 26, true)
	T.cilindro("cal", c + Y * 0.60, 0.39, 0.39, 0.07, clara, 26, true)
	E.domo(c + Y * 0.67, 0.35, 0.36, Color(0.30, 0.50, 0.42), "acero", 1.0, 12, false)
	T.parte("detalle")
	T.cilindro("oro", c + Y * 1.02, 0.07, 0.07, 0.03, E.ORO, 12)
	T.cilindro("cal", c + Y * 1.05, 0.05, 0.05, 0.10, clara, 10, true)
	T.torno("acero", Transform3D(Basis(), c + Y * 1.15), [[0.0, 0.07, 0.07], [0.05, 0.05, 0.05], [0.10, 0.004, 0.004]], Color(0.30, 0.50, 0.42), 10)
	for g: float in [0.62, 1.10, 1.571, 2.05]:
		var n := Vector3(cos(g), 0, sin(g))
		var u := Vector3(n.z, 0, -n.x)
		var medio := g == 1.571
		E.arco(c + n * 0.358 + Y * 0.02, u, n, 0.13, 0.46, Piezas.EQUIPO if medio else Color(0.16, 0.21, 0.26), false, "equipo" if medio else "vidrio", clara)
	for s: float in [-1.0, 1.0]:
		E.tapiz(Vector3(0.24 * s, y0 + 0.56, 0.02), X, Z, 0.07, 0.34)
	# fuente y setos
	var f := Vector3(0, 0.03, 1.16)
	T.cilindro("cal", f, 0.23, 0.23, 0.05, clara, 24)
	T.cilindro("vidrio", f + Y * 0.051, 0.20, 0.20, 0.004, Color(0.10, 0.32, 0.42), 24)
	for k in 6:
		T.bola("tela", Transform3D(Basis(), f + Y * (0.08 + k * 0.06)), Vector3(0.022, 0.04, 0.022) * (1.3 - k * 0.14), Color(0.82, 0.90, 0.94), 6)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			T.cilindro("hoja", Vector3(s * (0.44 + i * 0.28), 0.03, 0.98), 0.055, 0.008, 0.28, Color(0.12, 0.28, 0.10), 10)
		T.caja("tierra", Vector3(s * 0.84 - 0.42, 0.03, 1.12), Vector3(s * 0.84 + 0.42, 0.04, 1.34), Color(0.66, 0.56, 0.40))
		for i in 9:
			T.mata(Vector3(s * 0.84 - 0.38 + i * 0.095, 0.06, 1.23 + 0.05 * sin(i * 1.6)), 0.04, Color(0.76, 0.20, 0.30) if i % 2 else Color(0.16, 0.32, 0.10), 12)
			for z: float in [1.13, 1.33]:
				T.mata(Vector3(s * 0.84 - 0.38 + i * 0.095, 0.055, z), 0.034, Color(0.14, 0.30, 0.09), 8)
	T.andamio(Vector3(-1.2, 0.42, -0.10), Vector3(1.2, 0.42, -0.10), Z * 0.14, 0.5)


## Parlamento: bloque de piedra con cuatro torres, pórtico de columnas con frontón y cúpula de cristal.
func _reichstag() -> void:
	T.alto_muro = 1.24
	T.alto_techo = 2.2
	var ped := [Color(0.66, 0.60, 0.50), Color(0.61, 0.55, 0.46), Color(0.70, 0.64, 0.54)]
	var clara := Color(0.74, 0.68, 0.58)
	E.S.muro = "sillar"
	E.S.muro_c = ped
	E.S.marco = clara
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.54, 0.52, 0.48))
	for q: Array in [[-1.36, -0.40], [0.40, 1.36]]:
		T.caja("hoja", Vector3(q[0], 0.03, 0.80), Vector3(q[1], 0.045, 1.36), Color(0.26, 0.42, 0.15))
	T.parte("muro")
	E.cuerpo(Vector3(-1.20, 0.03, -1.16), Vector3(1.20, 1.06, 0.36))
	T.caja("piedra", Vector3(-1.22, 0.03, -1.18), Vector3(1.23, 0.22, 0.39), ped[1] * 0.9)
	for y: float in [0.22, 0.98]:
		T.caja("cal", Vector3(-1.23, y, -1.18), Vector3(1.24, y + 0.045, 0.40), clara)
	E.azotea(Vector3(-1.20, 1.06, -1.16), Vector3(1.20, 1.06, 0.36), Color(0.44, 0.46, 0.46), 0.08)
	for q: Vector2 in [Vector2(-1.10, 0.24), Vector2(1.10, 0.24), Vector2(1.10, -1.06), Vector2(-1.10, -1.06)]: # torres de esquina
		T.parte("muro")
		E.cuerpo(Vector3(q.x - 0.22, 0.03, q.y - 0.22), Vector3(q.x + 0.22, 1.48, q.y + 0.22))
		T.caja("cal", Vector3(q.x - 0.25, 1.06, q.y - 0.25), Vector3(q.x + 0.25, 1.11, q.y + 0.25), clara)
		T.caja("cal", Vector3(q.x - 0.26, 1.46, q.y - 0.26), Vector3(q.x + 0.26, 1.53, q.y + 0.26), clara)
		T.parte("detalle")
		for f: Array in [[X, Z], [-Z, X]]:
			var o := Vector3(q.x, 0, q.y) + (f[1] as Vector3) * 0.232
			E.arco(o + Y * 0.32, f[0], f[1], 0.18, 0.58, Color(0.12, 0.15, 0.19), false, "vidrio", clara)
			for k in 3:
				E.placa("vidrio", o + f[0] * (k - 1) * 0.11 + Y * 1.28, f[0], f[1], 0.06, 0.20, 0.014, Color(0.12, 0.15, 0.19))
		for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			T.cilindro("cal", Vector3(q.x + k.x * 0.20, 1.53, q.y + k.y * 0.20), 0.03, 0.004, 0.13, clara, 8)
		if q.y > 0 or q.x > 0:
			E.bandera(Vector3(q.x, 1.52, q.y), 0.44)
	for i in 8: # ventanales entre medias columnas
		var x := -0.80 + i * 0.2286
		if absf(x) > 0.42:
			E.arco(Vector3(x, 0.32, 0.372), X, Z, 0.13, 0.54, Color(0.12, 0.15, 0.19), false, "vidrio", clara)
	for i in 5:
		E.arco(Vector3(1.212, 0.32, -0.08 - i * 0.165), -Z, X, 0.105, 0.54, Color(0.12, 0.15, 0.19), false, "vidrio", clara)
		T.cilindro("cal", Vector3(1.235, 0.26, -0.165 - i * 0.165), 0.022, 0.020, 0.70, clara, 8)
	# pórtico
	T.parte("muro")
	E.cuerpo(Vector3(-0.44, 0.03, 0.30), Vector3(0.44, 1.12, 0.48))
	for k in 5:
		T.caja("piedra", Vector3(-0.52 - k * 0.012, 0.03, 0.44), Vector3(0.52 + k * 0.012, 0.22 - k * 0.038, 0.72 + k * 0.055), T.tono(clara * 0.95, 0.04))
	for i in 6:
		var x := -0.40 + i * 0.16
		T.cilindro("cal", Vector3(x, 0.22, 0.66), 0.040, 0.033, 0.68, clara, 12)
		T.caja("cal", Vector3(x - 0.045, 0.88, 0.615), Vector3(x + 0.045, 0.92, 0.705), clara)
	T.caja("cal", Vector3(-0.50, 0.92, 0.36), Vector3(0.50, 1.04, 0.73), clara)
	T.parte("detalle")
	E.placa("equipo", Vector3(0, 0.98, 0.73), X, Z, 0.90, 0.06, 0.014, Piezas.EQUIPO)
	for s: float in [-1.0, 1.0]:
		T.viga(Vector3(0.53 * s, 1.05, 0.55), Vector3(0, 1.30, 0.55), 0.045, clara, "cal", 0.40)
	for q: Array in [[Vector3(-0.48, 1.04, 0.72), Vector3(0.48, 1.04, 0.72), Vector3(0, 1.27, 0.72)]]:
		T.cara("cal", q, ped[1], [X, Y, Z], 0.2)
		T.cara("cal", [q[1], q[0], q[2]], ped[1], [X, Y, Z], 0.2)
	for i in 7:
		T.miembro("cal", Vector3(-0.24 + i * 0.08, 1.06, 0.73), Vector3(-0.24 + i * 0.08, 1.10 + 0.08 * (1.0 - absf(i - 3) / 3.0), 0.735), 0.018, 0.016, clara)
	E.puerta(Vector3(0, 0.22, 0.49), X, Z, 0.22, 0.42)
	# cúpula de cristal con rampa y cono de espejos
	T.parte("techo")
	var c := Vector3(0, 1.10, -0.40)
	T.caja("piedra", c - Vector3(0.46, 0.02, 0.46), c + Vector3(0.46, 0.14, 0.46), ped[0])
	T.torno("vidrio", Transform3D(Basis(), c + Y * 0.14), [[0.0, 0.42, 0.42], [0.14, 0.415, 0.415], [0.30, 0.37, 0.37], [0.46, 0.27, 0.27], [0.56, 0.16, 0.16], [0.60, 0.07, 0.07]], Color(0.46, 0.60, 0.66), 28)
	T.parte("detalle")
	var perf := [Vector2(0.425, 0.14), Vector2(0.42, 0.28), Vector2(0.375, 0.44), Vector2(0.275, 0.60), Vector2(0.165, 0.70), Vector2(0.075, 0.74)]
	for i in 20:
		var a := TAU * i / 20
		for k in 5:
			T.viga(c + Vector3(cos(a), 0, sin(a)) * perf[k].x + Y * perf[k].y, c + Vector3(cos(a), 0, sin(a)) * perf[k + 1].x + Y * perf[k + 1].y, 0.014, Color(0.88, 0.89, 0.90), "acero")
	for k in 5:
		P.aro(c + Y * perf[k].y, perf[k].x + 0.004, 0.014, Color(0.88, 0.89, 0.90), "acero")
	T.cilindro("acero", c + Y * 0.74, 0.08, 0.08, 0.03, Color(0.80, 0.81, 0.82), 14)
	for x: float in [-1.16, -0.86, -0.56, 0.56, 0.86, 1.16]:
		E.arbol(Vector3(x, 0.04, 1.08), 0.42)
	E.farola(Vector3(-0.30, 0.03, 1.26))
	E.farola(Vector3(0.30, 0.03, 1.26))
	T.andamio(Vector3(-1.0, 0, 0.42), Vector3(1.0, 0, 0.42), Z * 0.14, 1.1)


## Torre de televisión: fuste blanco afilado, esfera de acero facetada y antena, con pabellón de cubiertas plegadas.
func _torre_tv() -> void:
	T.alto_muro = 2.6
	T.alto_techo = 3.4
	var blanco := Color(0.86, 0.86, 0.84)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.60, 0.60, 0.58))
	for i in 9:
		for j in 9:
			T.caja("piedra", Vector3(-1.40 + i * 0.312, 0.03, -1.40 + j * 0.312), Vector3(-1.40 + i * 0.312 + 0.300, 0.036, -1.40 + j * 0.312 + 0.300), T.tono(Color(0.66, 0.65, 0.62), 0.04))
	T.parte("muro") # pabellón hexagonal de cristal
	var c := Vector3(-0.06, 0.03, -0.06)
	T.cilindro("vidrio", c, 0.92, 0.92, 0.36, Color(0.18, 0.27, 0.33), 12, true)
	T.parte("detalle")
	for i in 36:
		var a := TAU * i / 36
		var k := cos(PI / 12) / cos(fposmod(a, TAU / 12) - PI / 12)
		var p := c + Vector3(cos(a), 0, sin(a)) * 0.92 * k
		T.viga(p, p + Y * 0.36, 0.018, blanco, "cal")
	T.parte("techo") # cubierta de pliegues puntiagudos
	for i in 12:
		var a0 := TAU * i / 12
		var a1 := TAU * (i + 1) / 12
		var am := (a0 + a1) / 2
		var dentro := c + Vector3(cos(am), 0, sin(am)) * 0.20 + Y * 0.62
		var punta := c + Vector3(cos(am), 0, sin(am)) * 1.22 + Y * (0.60 if i % 2 else 0.44)
		var e0 := c + Vector3(cos(a0), 0, sin(a0)) * 0.94 + Y * 0.35
		var e1 := c + Vector3(cos(a1), 0, sin(a1)) * 0.94 + Y * 0.35
		var b0 := c + Vector3(cos(a0), 0, sin(a0)) * 0.20 + Y * 0.42
		var b1 := c + Vector3(cos(a1), 0, sin(a1)) * 0.20 + Y * 0.42
		for q: Array in [[e0, punta, dentro], [e0, dentro, b0], [punta, e1, dentro], [dentro, e1, b1]]:
			T.cara("cal", q, blanco, [X, Y, Z], 0.2)
			T.cara("cal", [q[1], q[0], q[2]], blanco * 0.95, [X, Y, Z], 0.2)
		T.viga(e0, punta, 0.026, Piezas.EQUIPO, "equipo")
		T.viga(punta, e1, 0.026, Piezas.EQUIPO, "equipo")
	T.parte("muro") # fuste
	T.torno("cal", Transform3D(Basis(), c), [[0.0, 0.30, 0.30], [0.30, 0.215, 0.215], [0.80, 0.150, 0.150], [1.40, 0.115, 0.115], [2.55, 0.088, 0.088]], blanco, 26)
	T.parte("detalle")
	for i in 11:
		T.viga(c + Vector3(0.707, 0, 0.707) * (0.135 - i * 0.0045) + Y * (0.92 + i * 0.145), c + Vector3(0.707, 0, 0.707) * (0.135 - i * 0.0045) + Y * (0.97 + i * 0.145), 0.026, Color(0.20, 0.25, 0.30), "vidrio")
	T.parte("techo") # esfera
	var s := c + Y * 2.86
	T.bola("acero", Transform3D(Basis(), s), Vector3.ONE * 0.36, Color(0.64, 0.66, 0.69), 28)
	T.parte("detalle")
	for f in 6: # facetas en punta de diamante
		var lat := -0.95 + f * 0.36
		var n := int(round(30 * cos(lat)))
		for i in n:
			var a := TAU * (i + 0.5 * (f % 2)) / n
			var d := Vector3(cos(a) * cos(lat), sin(lat), sin(a) * cos(lat))
			if d.x + d.z < -0.3 or f in [3]:
				continue
			var u := Vector3(-sin(a), 0, cos(a))
			T.bloque("acero", Transform3D(Basis(u, d, u.cross(d)), s + d * 0.362), Vector3(0.062, 0.022, 0.080), T.tono(Color(0.72, 0.74, 0.77), 0.10), 0.0, 0.018)
	T.torno("vidrio", Transform3D(Basis(), s + Y * 0.035), [[0.0, 0.372, 0.372], [0.075, 0.366, 0.366]], Color(0.12, 0.17, 0.22), 30)
	T.torno("equipo", Transform3D(Basis(), s + Y * 0.115), [[0.0, 0.366, 0.366], [0.055, 0.352, 0.352]], Piezas.EQUIPO, 30)
	T.torno("cal", Transform3D(Basis(), s + Y * 0.34), [[0.0, 0.14, 0.14], [0.06, 0.13, 0.13], [0.10, 0.07, 0.07], [0.16, 0.05, 0.05]], blanco, 16)
	for k in 7: # antena a franjas rojas y blancas
		T.cilindro("cal", s + Y * (0.48 + k * 0.17), 0.040 - k * 0.0045, 0.036 - k * 0.0045, 0.17, Color(0.72, 0.12, 0.08) if k % 2 == 0 else Color(0.92, 0.91, 0.88), 10)
	T.bloque("luz", Transform3D(Basis(), s + Y * 1.69), Vector3.ONE * 0.035, Color(1.0, 0.15, 0.08))
	# plaza: estanque, árboles, tranvía
	T.caja("piedra", Vector3(-1.26, 0.03, 1.00), Vector3(-0.50, 0.08, 1.30), Color(0.72, 0.71, 0.68))
	T.caja("vidrio", Vector3(-1.22, 0.08, 1.04), Vector3(-0.54, 0.084, 1.26), Color(0.10, 0.32, 0.42))
	for i in 4:
		T.bola("tela", Transform3D(Basis(), Vector3(-1.10 + i * 0.15, 0.14, 1.15)), Vector3(0.022, 0.06, 0.022), Color(0.82, 0.90, 0.94), 6)
	for x: float in [1.14, 1.20]: # vías
		T.viga(Vector3(x, 0.04, -1.38), Vector3(x, 0.04, 1.38), 0.012, Color(0.36, 0.35, 0.35), "acero")
	T.caja("equipo", Vector3(1.08, 0.07, 0.10), Vector3(1.26, 0.26, 0.92), Piezas.EQUIPO)
	T.caja("vidrio", Vector3(1.075, 0.16, 0.13), Vector3(1.265, 0.235, 0.89), Color(0.14, 0.19, 0.24))
	T.caja("cal", Vector3(1.09, 0.26, 0.12), Vector3(1.25, 0.285, 0.90), blanco)
	for q: Vector2 in [Vector2(-0.20, 1.16), Vector2(0.16, 1.24), Vector2(0.52, 1.12)]:
		E.arbol(Vector3(q.x, 0.036, q.y), 0.42, Color(0.22, 0.41, 0.13))
	E.farola(Vector3(0.86, 0.036, 1.22))
	T.andamio(Vector3(-0.8, 0, 0.9), Vector3(0.7, 0, 0.9), Z * 0.14, 0.5)
