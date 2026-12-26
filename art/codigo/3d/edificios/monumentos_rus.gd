extends RefCounted
## Monumentos rus, uno por cada edad a la que dan paso: santuario de Perún, catedral de Santa Sofía, Kremlin, Palacio de Invierno y
## torre Ostánkino.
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
		r["building/monument_rus_age%d" % e] = {"tamano": Vector2i(192, 288), "ancla": Vector2i(96, 240)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_perun", "_sofia", "_kremlin", "_invierno", "_ostankino"][E.edad - 2])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



func _abeto(p: Vector3, alto: float) -> void:
	T.viga(p, p + Y * 0.12, 0.035, Piezas.TABLA)
	for k in 4:
		T.cilindro("hoja", p + Y * (0.09 + k * alto * 0.21), alto * 0.21 * (1.0 - k * 0.2), 0.015, alto * 0.34, T.tono(Color(0.11, 0.25, 0.12), 0.08), 11)


## Recinto redondo con foso de ocho hogueras y el gran ídolo de Perún, de cabeza de plata y bigotes de oro.
func _perun() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 2.0
	T.parte("cimiento")
	T.cilindro("tierra", Vector3.ZERO, 1.42, 1.36, 0.06, Color(0.34, 0.27, 0.17), 40, true)
	T.cilindro("hoja", Y * 0.06, 1.30, 1.30, 0.006, Color(0.28, 0.37, 0.15), 40)
	for i in 8: # foso en forma de flor, con una hoguera en cada pétalo
		var a := TAU * i / 8 + PI / 8
		var p := Vector3(cos(a), 0, sin(a)) * 0.96
		T.cilindro("tierra", p + Y * 0.062, 0.24, 0.24, 0.008, Color(0.25, 0.18, 0.12), 18)
		P.hoguera(p + Y * 0.06, 0.10)
	T.cilindro("tierra", Y * 0.06, 0.70, 0.66, 0.06, Color(0.42, 0.33, 0.22), 30, true)
	for i in 26:
		var a := TAU * i / 26
		T.bola("piedra", Transform3D(Basis(Y, a), Vector3(cos(a) * 0.68, 0.11, sin(a) * 0.68)), Vector3(0.075, 0.06, 0.07), T.tono(Piezas.PIEDRA[i % 4], 0.12), 8)
	T.parte("muro") # ídolo
	var c := Vector3(0, 0.12, -0.06)
	var n := Vector3(0.707, 0, 0.707)
	var u := Vector3(0.707, 0, -0.707)
	var mad := Color(0.44, 0.29, 0.17)
	T.cilindro("piedra", c, 0.30, 0.26, 0.14, Piezas.PIEDRA[1], 10, true)
	T.cilindro("madera", c + Y * 0.14, 0.185, 0.165, 1.36, mad, 12, true)
	T.parte("detalle")
	T.torno("equipo", Transform3D(Basis(), c + Y * 0.30), [[0.0, 0.225, 0.225], [0.30, 0.200, 0.200], [0.44, 0.186, 0.186]], Piezas.EQUIPO, 18, 0.05)
	T.cilindro("oro", c + Y * 0.74, 0.198, 0.194, 0.07, E.ORO, 14)
	for s: float in [-1.0, 1.0]: # brazos: uno en el pecho y otro con el rayo
		T.miembro("madera", c + u * s * 0.19 + Y * 1.24, c + u * s * 0.25 + n * 0.10 + Y * 0.98, 0.062, 0.050, mad * 1.1)
	T.miembro("madera", c - u * 0.25 + n * 0.10 + Y * 0.98, c - u * 0.02 + n * 0.23 + Y * 1.06, 0.050, 0.042, mad * 1.1)
	T.miembro("madera", c + u * 0.25 + n * 0.10 + Y * 0.98, c + u * 0.30 + n * 0.26 + Y * 1.10, 0.050, 0.042, mad * 1.1)
	var r := c + u * 0.30 + n * 0.28 + Y * 0.72
	for q: Array in [[Vector3(0, 0, 0), Vector3(-0.05, 0.28, 0)], [Vector3(-0.05, 0.28, 0), Vector3(0.05, 0.36, 0)], [Vector3(0.05, 0.36, 0), Vector3(0.0, 0.68, 0)]]:
		T.viga(r + u * (q[0] as Vector3).x + Y * (q[0] as Vector3).y, r + u * (q[1] as Vector3).x + Y * (q[1] as Vector3).y, 0.038, E.ORO, "oro")
	var h := c + Y * 1.66
	T.bola("acero", Transform3D(Basis(), h), Vector3(0.17, 0.21, 0.17), Color(0.72, 0.74, 0.77), 16)
	T.torno("acero", Transform3D(Basis(), h + Y * 0.10), [[0.0, 0.19, 0.19], [0.06, 0.17, 0.17], [0.20, 0.06, 0.06], [0.28, 0.01, 0.01]], Color(0.60, 0.62, 0.66), 14)
	T.cilindro("oro", h + Y * 0.09, 0.195, 0.195, 0.035, E.ORO, 14)
	for s: float in [-1.0, 1.0]:
		T.bola("vidrio", Transform3D(Basis(), h + n * 0.155 + u * 0.06 * s + Y * 0.03), Vector3.ONE * 0.026, E.NEGRO, 7)
		T.miembro("oro", h + n * 0.17 - Y * 0.04, h + n * 0.14 + u * 0.12 * s - Y * 0.13, 0.028, 0.012, E.ORO)
	T.miembro("acero", h + n * 0.16 + Y * 0.02, h + n * 0.19 - Y * 0.03, 0.018, 0.028, Color(0.72, 0.74, 0.77))
	for i in 4: # dioses menores
		var a: float = 0.785 + [-1.05, -0.42, 0.42, 1.05][i]
		var p := Vector3(cos(a), 0, sin(a)) * 0.55 + Y * 0.12
		T.cilindro("madera", p, 0.058, 0.050, 0.34, Color(0.48, 0.33, 0.20), 9, true)
		T.cilindro("equipo", p + Y * 0.18, 0.058, 0.057, 0.05, Piezas.EQUIPO, 9)
		T.bola("madera", Transform3D(Basis(), p + Y * 0.42), Vector3(0.066, 0.09, 0.066), Color(0.54, 0.39, 0.24), 9)
		for s: float in [-1.0, 1.0]:
			T.bola("vidrio", Transform3D(Basis(), p + n * 0.058 + u * 0.024 * s + Y * 0.44), Vector3.ONE * 0.012, E.NEGRO, 6)
	for q: Array in [[Vector3(-0.98, 0.06, -0.72), 1.15], [Vector3(-0.60, 0.06, -1.10), 1.35], [Vector3(0.02, 0.06, -1.22), 1.05], [Vector3(-1.22, 0.06, -0.10), 0.95]]:
		_abeto(q[0], q[1])
	P.escudo(Vector3(0.36, 0.30, 0.36), n, 0.13)
	_matas([Vector2(1.24, 0.1), Vector2(0.2, 1.26), Vector2(-0.7, 0.98), Vector2(1.0, -0.72)], Color(0.80, 0.76, 0.84))
	T.andamio(Vector3(-0.4, 0.1, 0.45), Vector3(0.4, 0.1, 0.45), Z * 0.14, 1.0)


## Catedral blanca de trece cúpulas en pirámide, con ábsides y galería.
func _sofia() -> void:
	T.alto_muro = 1.5
	T.alto_techo = 2.9
	var blanco := Color(0.84, 0.80, 0.72)
	var plomo := Color(0.36, 0.44, 0.44)
	E.S.muro = "estuco"
	E.S.muro_c = [blanco]
	E.S.marco = blanco * 1.06
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.36, 0, -1.36), Vector3(1.36, 0.05, 1.36), Color(0.52, 0.48, 0.42))
	T.parte("muro")
	E.cuerpo(Vector3(-1.10, 0.05, -1.10), Vector3(1.10, 0.62, 1.02)) # galería
	E.cuerpo(Vector3(-0.86, 0.60, -0.86), Vector3(0.86, 1.32, 0.78))
	E.cuerpo(Vector3(-0.46, 1.30, -0.46), Vector3(0.46, 1.66, 0.40))
	T.parte("techo")
	for q: Array in [[Vector3(-1.13, 0.62, -1.13), Vector3(1.13, 0.67, 1.05)], [Vector3(-0.88, 1.32, -0.88), Vector3(0.88, 1.36, 0.80)], [Vector3(-0.48, 1.66, -0.48), Vector3(0.48, 1.70, 0.42)]]:
		T.caja("acero", q[0], q[1], plomo * 0.9)
	T.parte("muro")
	for i in 5: # arcos de coronación (zakomaras) sobre pilastras
		var x := -0.688 + i * 0.344
		for f: Array in [[Vector3(x, 1.30, 0.78), X, Z], [Vector3(0.86, 1.30, x - 0.04), -Z, X]]:
			var o: Vector3 = f[0]
			for k in 8:
				var a0 := PI * k / 8
				var a1 := PI * (k + 1) / 8
				var p0 := o + (f[1] as Vector3) * cos(a0) * 0.165 + Y * sin(a0) * 0.18 + (f[2] as Vector3) * 0.012
				var p1 := o + (f[1] as Vector3) * cos(a1) * 0.165 + Y * sin(a1) * 0.18 + (f[2] as Vector3) * 0.012
				T.cara("cal", [o + (f[2] as Vector3) * 0.012, p0, p1], blanco, [X, Y, Z], 0.2)
				T.cara("cal", [o + (f[2] as Vector3) * 0.012, p1, p0], blanco, [X, Y, Z], 0.2)
				T.viga(p0, p1, 0.026, plomo, "acero")
	for i in 6:
		var x := -0.86 + i * 0.344
		E.placa("cal", Vector3(x, 0.98, 0.78), X, Z, 0.055, 0.68, 0.035, blanco * 1.06)
		E.placa("cal", Vector3(0.86, 0.98, x - 0.04), -Z, X, 0.055, 0.68, 0.035, blanco * 1.06)
	T.parte("detalle")
	for i in 5:
		var x := -0.688 + i * 0.344
		E.arco(Vector3(x, 0.84, 0.79), X, Z, 0.11, 0.42, Color(0.10, 0.11, 0.15), false, "vidrio", blanco * 0.86)
		E.arco(Vector3(0.87, 0.84, x - 0.04), -Z, X, 0.11, 0.42, Color(0.10, 0.11, 0.15), false, "vidrio", blanco * 0.86)
	for i in 7: # arquería de la galería
		var x := -0.93 + i * 0.31
		if i != 3:
			E.arco(Vector3(x, 0.09, 1.03), X, Z, 0.20, 0.42, Color(0.09, 0.08, 0.08), false, "vidrio", blanco * 0.86)
	E.arco(Vector3(0, 0.05, 1.05), X, Z, 0.32, 0.54, Piezas.EQUIPO, false, "equipo", E.ORO)
	E.placa("oro", Vector3(0, 0.33, 1.06), X, Z, 0.012, 0.44, 0.03, E.ORO)
	for z: float in [-0.72, -0.30, 0.12, 0.54]: # ábsides
		T.parte("muro")
		T.cilindro("cal", Vector3(1.08, 0.05, z), 0.20, 0.20, 0.72, blanco, 18, true)
		T.parte("techo")
		T.torno("acero", Transform3D(Basis(), Vector3(1.08, 0.77, z)), [[0.0, 0.225, 0.225], [0.08, 0.18, 0.18], [0.16, 0.08, 0.08], [0.18, 0.01, 0.01]], plomo, 18)
		T.parte("detalle")
		E.arco(Vector3(1.285, 0.22, z), -Z, X, 0.09, 0.36, Color(0.10, 0.11, 0.15), false, "vidrio", blanco * 0.86)
	for s: float in [-1.0, 1.0]:
		E.tapiz(Vector3(0.30 * s, 0.56, 1.06), X, Z, 0.10, 0.40)
	for q: Vector2 in [Vector2(-0.66, -0.66), Vector2(0, -0.70), Vector2(0.66, -0.66), Vector2(-0.70, 0), Vector2(0.66, 0.02), Vector2(-0.66, 0.58), Vector2(0, 0.60), Vector2(0.66, 0.58)]:
		E.cupulin(Vector3(q.x, 1.34, q.y), 0.115, 0.26, plomo, "acero", blanco, 1.12)
	for q: Vector2 in [Vector2(-0.30, -0.32), Vector2(0.30, -0.32), Vector2(-0.30, 0.26), Vector2(0.30, 0.26)]:
		E.cupulin(Vector3(q.x, 1.68, q.y), 0.125, 0.34, plomo, "acero", blanco, 1.12)
	E.cupulin(Vector3(0, 1.68, -0.03), 0.215, 0.58, E.ORO * 0.98, "oro", blanco, 1.15)
	E.arbol(Vector3(-1.14, 0.05, 1.20), 0.44)
	_matas([Vector2(-1.2, 0.8), Vector2(0.7, 1.24), Vector2(1.28, 1.16)])
	T.andamio(Vector3(-0.8, 0, 1.06), Vector3(0.8, 0, 1.06), Z * 0.16, 1.2)


## Torre de muralla de ladrillo: cuerpo con almenas de cola, cuerpo alto con reloj y chapitel verde.
func _torre_roja(c: Vector3, lado: float, h: float, alto: float, reloj: bool, estrella := false) -> void:
	var blanco: Color = E.S.marco
	T.parte("muro")
	E.cuerpo(c + Vector3(-lado, 0, -lado), c + Vector3(lado, h, lado))
	for q: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1)]:
		T.caja("cal", c + Vector3(q.x * lado - 0.022, 0, q.y * lado - 0.022), c + Vector3(q.x * lado + 0.022, h, q.y * lado + 0.022), blanco)
	T.caja("cal", c + Vector3(-lado - 0.03, h, -lado - 0.03), c + Vector3(lado + 0.03, h + 0.05, lado + 0.03), blanco)
	_merlones(c + Vector3(-lado, h + 0.05, lado), X, lado * 2.0)
	_merlones(c + Vector3(lado, h + 0.05, lado), -Z, lado * 2.0)
	var l := lado * 0.68
	var h2 := h + alto * 0.42
	E.cuerpo(c + Vector3(-l, h, -l), c + Vector3(l, h2, l))
	T.caja("cal", c + Vector3(-l - 0.02, h2 - 0.04, -l - 0.02), c + Vector3(l + 0.02, h2, l + 0.02), blanco)
	E.piramide(c + Vector3(-l, h2, -l), c + Vector3(l, h2, l), alto * 0.72, 0.02)
	T.parte("detalle")
	for f: Array in [[X, Z], [-Z, X]]:
		if reloj:
			E.reloj(c + (f[1] as Vector3) * (l + 0.012) + Y * lerpf(h, h2, 0.55), f[0], f[1], l * 0.72)
		else:
			E.arco(c + (f[1] as Vector3) * (l + 0.012) + Y * (h + 0.10), f[0], f[1], l * 0.62, (h2 - h) * 0.62, E.NEGRO, false, "vidrio", blanco)
	var p := c + Y * (h2 + alto * 0.70)
	T.viga(p, p + Y * 0.13, 0.014, E.ORO, "oro")
	if estrella: # águila dorada
		T.bola("oro", Transform3D(Basis(), p + Y * 0.17), Vector3(0.028, 0.05, 0.028), E.ORO, 8)
		for s: float in [-1.0, 1.0]:
			T.miembro("oro", p + Y * 0.17, p + Vector3(0.085 * s, 0.24, -0.085 * s), 0.022, 0.008, E.ORO)
	else:
		T.bola("oro", Transform3D(Basis(), p + Y * 0.08), Vector3.ONE * 0.026, E.ORO, 8)


func _merlones(o: Vector3, u: Vector3, l: float) -> void:
	var k := maxi(3, int(round(l / 0.095)))
	for i in k:
		var p := o + u * l * (i + 0.5) / k
		T.bloque("ladrillo", Transform3D(Basis(u, Y, u.cross(Y)), p + Y * 0.045), Vector3(l / k * 0.62, 0.09, 0.05), E.S.muro_c[i % 3])
		for s: float in [-1.0, 1.0]:
			T.bloque("ladrillo", Transform3D(Basis(u, Y, u.cross(Y)), p + Y * 0.105 + u * s * l / k * 0.20), Vector3(l / k * 0.20, 0.05, 0.05), E.S.muro_c[0])


## Fortaleza: lienzos rojos con torres y dentro la catedral de cúpulas doradas y el campanario.
func _kremlin() -> void:
	T.alto_muro = 1.1
	T.alto_techo = 2.6
	var blanco: Color = E.S.marco
	E.S.forma = "dos"
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.38, 0, -1.38), Vector3(1.38, 0.05, 1.38), Color(0.52, 0.49, 0.44))
	# catedral de dentro
	T.parte("muro")
	T.caja("cal", Vector3(-0.86, 0.05, -0.86), Vector3(0.10, 1.16, 0.04), blanco)
	T.parte("techo")
	T.caja("acero", Vector3(-0.88, 1.16, -0.88), Vector3(0.12, 1.20, 0.06), Color(0.28, 0.44, 0.34))
	T.parte("detalle")
	for i in 3:
		E.arco(Vector3(-0.70 + i * 0.32, 0.72, 0.045), X, Z, 0.10, 0.34, Color(0.10, 0.11, 0.15), false, "vidrio", blanco * 0.88)
		E.arco(Vector3(0.105, 0.72, -0.12 - i * 0.29), -Z, X, 0.10, 0.34, Color(0.10, 0.11, 0.15), false, "vidrio", blanco * 0.88)
		T.bola("cal", Transform3D(Basis(), Vector3(-0.70 + i * 0.32, 1.17, 0.04)), Vector3(0.15, 0.13, 0.02), blanco, 14)
		T.bola("cal", Transform3D(Basis(), Vector3(0.10, 1.17, -0.12 - i * 0.29)), Vector3(0.02, 0.13, 0.14), blanco, 14)
	for q: Vector2 in [Vector2(-0.66, -0.66), Vector2(-0.10, -0.66), Vector2(-0.66, -0.16), Vector2(-0.10, -0.16)]:
		E.cupulin(Vector3(q.x, 1.20, q.y), 0.125, 0.26, E.ORO * 0.95, "oro", blanco)
	E.cupulin(Vector3(-0.38, 1.20, -0.41), 0.175, 0.44, E.ORO, "oro", blanco)
	# campanario
	var c := Vector3(0.62, 0.05, -0.68)
	for q: Array in [[0.21, 0.0, 1.05], [0.17, 1.05, 0.52], [0.13, 1.57, 0.34]]:
		T.parte("muro")
		T.cilindro("cal", c + Y * float(q[1]), q[0], q[0], q[2], blanco, 8, true)
		T.cilindro("cal", c + Y * (float(q[1]) + float(q[2]) - 0.05), float(q[0]) + 0.03, float(q[0]) + 0.03, 0.05, blanco * 1.05, 8, true)
		T.parte("detalle")
		for g: float in [0.39, 1.18]:
			var n := Vector3(cos(g), 0, sin(g))
			E.arco(c + n * float(q[0]) * 0.93 + Y * (float(q[1]) + float(q[2]) * 0.45), Vector3(n.z, 0, -n.x), n, float(q[0]) * 0.52, float(q[2]) * 0.40, E.NEGRO, false, "vidrio", blanco * 0.9)
	E.cupulin(c + Y * 1.91, 0.115, 0.10, E.ORO, "oro", blanco)
	# lienzos
	T.parte("muro")
	E.cuerpo(Vector3(-1.24, 0.05, 1.06), Vector3(1.24, 0.60, 1.22))
	E.cuerpo(Vector3(1.06, 0.05, -1.24), Vector3(1.22, 0.60, 1.22))
	T.caja("cal", Vector3(-1.24, 0.56, 1.05), Vector3(1.24, 0.61, 1.24), blanco)
	T.caja("cal", Vector3(1.05, 0.56, -1.24), Vector3(1.24, 0.61, 1.24), blanco)
	_merlones(Vector3(-1.24, 0.61, 1.20), X, 2.44)
	_merlones(Vector3(1.20, 0.61, 1.24), -Z, 2.44)
	_torre_roja(Vector3(-1.16, 0.05, 1.14), 0.17, 0.86, 0.72, false)
	_torre_roja(Vector3(1.14, 0.05, 1.14), 0.19, 0.96, 0.84, false)
	_torre_roja(Vector3(1.14, 0.05, -1.16), 0.17, 0.86, 0.72, false)
	_torre_roja(Vector3(-0.08, 0.05, 1.12), 0.25, 1.10, 1.12, true, true)
	T.parte("detalle")
	E.arco(Vector3(-0.08, 0.05, 1.385), X, Z, 0.24, 0.46, Piezas.EQUIPO, false, "equipo", blanco)
	E.placa("oro", Vector3(-0.08, 0.86, 1.38), X, Z, 0.10, 0.13, 0.014, E.ORO)
	for x: float in [-0.60, 0.52]:
		E.tapiz(Vector3(x, 0.54, 1.235), X, Z, 0.13, 0.36)
	for z: float in [0.50, -0.42]:
		E.tapiz(Vector3(1.235, 0.54, z), -Z, X, 0.13, 0.36)
	for q: Vector2 in [Vector2(0.46, 0.50), Vector2(-0.80, 0.52), Vector2(0.80, 0.12)]:
		_abeto(Vector3(q.x, 0.05, q.y), 0.66)
	T.andamio(Vector3(-1.0, 0, 1.24), Vector3(1.0, 0, 1.24), Z * 0.14, 1.0)


## Palacio de Invierno: largas fachadas turquesa de columnas blancas y capiteles dorados, estatuas en la cornisa y plaza con columna.
func _invierno() -> void:
	T.alto_muro = 1.14
	T.alto_techo = 1.7
	var blanco: Color = E.S.marco
	var azul := Color(0.26, 0.55, 0.52)
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.035, 1.42), Color(0.55, 0.53, 0.49))
	for i in 9:
		for j in 3:
			T.caja("piedra", Vector3(-1.40 + i * 0.312, 0.035, 0.52 + j * 0.30), Vector3(-1.40 + i * 0.312 + 0.304, 0.042, 0.52 + j * 0.30 + 0.292), T.tono(Color(0.62, 0.59, 0.54), 0.05))
	T.parte("muro")
	T.caja("cal", Vector3(-1.32, 0.04, -1.30), Vector3(1.30, 1.10, 0.10), azul)
	T.caja("cal", Vector3(-0.40, 0.04, 0.0), Vector3(0.40, 1.16, 0.22), azul)
	for s: float in [-1.0, 1.0]:
		T.caja("cal", Vector3(1.12 * s - 0.20, 0.04, 0.0), Vector3(1.12 * s + 0.20, 1.12, 0.20), azul)
	for q: Array in [[0.04, 0.14], [0.52, 0.56], [1.02, 1.12]]:
		T.caja("cal", Vector3(-1.34, q[0], -1.32), Vector3(1.33, q[1], 0.13), blanco)
		T.caja("cal", Vector3(-0.42, q[0], 0.0), Vector3(0.42, q[1], 0.25), blanco)
		for s: float in [-1.0, 1.0]:
			T.caja("cal", Vector3(1.12 * s - 0.22, q[0], 0.0), Vector3(1.12 * s + 0.22, q[1], 0.23), blanco)
	T.parte("techo")
	T.caja("acero", Vector3(-1.26, 1.12, -1.24), Vector3(1.24, 1.16, 0.06), Color(0.40, 0.50, 0.45))
	T.caja("piedra", Vector3(-0.62, 1.15, -0.92), Vector3(0.60, 1.17, -0.42), Color(0.30, 0.34, 0.33))
	T.parte("detalle")
	var filas: Array = [] # [punto, u, n]
	for i in 19:
		var x := -1.26 + i * 0.14
		var z := 0.10
		if absf(x) < 0.41:
			z = 0.22
		elif absf(x) > 0.92:
			z = 0.20
		filas.append([Vector3(x, 0, z), X, Z])
	for i in 10:
		filas.append([Vector3(1.30, 0, 0.02 - i * 0.14), -Z, X])
	for i in filas.size():
		var p: Vector3 = filas[i][0]
		var u: Vector3 = filas[i][1]
		var n: Vector3 = filas[i][2]
		if i % 2 == 0: # columnas en dos órdenes
			for y: float in [0.14, 0.56]:
				T.cilindro("cal", p + n * 0.018 + Y * y, 0.024, 0.021, 0.36 if y < 0.3 else 0.42, blanco, 9)
				T.cilindro("oro", p + n * 0.018 + Y * (y + (0.35 if y < 0.3 else 0.41)), 0.024, 0.032, 0.035, E.ORO, 9)
			var e := p + n * 0.01 + Y * 1.16
			T.viga(e - Y * 0.04, e + Y * 0.02, 0.040, blanco, "cal") # estatuas
			T.miembro("oro", e + Y * 0.02, e + Y * 0.11, 0.022, 0.018, Color(0.42, 0.34, 0.20))
			T.bola("oro", Transform3D(Basis(), e + Y * 0.135), Vector3.ONE * 0.016, Color(0.42, 0.34, 0.20), 7)
		else:
			for q: Array in [[0.20, 0.26], [0.64, 0.30]]:
				E.placa("cal", p + Y * (float(q[0]) + float(q[1]) / 2), u, n, 0.098, float(q[1]) + 0.05, 0.012, blanco)
				E.placa("vidrio", p + Y * (float(q[0]) + float(q[1]) / 2), u, n, 0.066, q[1], 0.018, Color(0.12, 0.17, 0.22))
				E.placa("oro", p + Y * (float(q[0]) + float(q[1]) + 0.035), u, n, 0.050, 0.022, 0.026, E.ORO)
	for x: float in [-0.21, 0.0, 0.21]: # tres arcos de entrada
		E.arco(Vector3(x, 0.04, 0.26), X, Z, 0.15, 0.40, Piezas.EQUIPO if x == 0.0 else Color(0.10, 0.10, 0.12), false, "equipo" if x == 0.0 else "vidrio", blanco)
	for q: Array in [[Vector3(-0.40, 1.16, 0.23), Vector3(0.40, 1.16, 0.23), Vector3(0, 1.36, 0.23)]]: # frontón
		T.cara("cal", q, azul, [X, Y, Z], 0.2)
		T.cara("cal", [q[1], q[0], q[2]], azul, [X, Y, Z], 0.2)
	for s: float in [-1.0, 1.0]:
		T.viga(Vector3(0.43 * s, 1.16, 0.18), Vector3(0, 1.38, 0.18), 0.045, blanco, "cal", 0.16)
	T.bola("oro", Transform3D(Basis(), Vector3(0, 1.24, 0.24)), Vector3(0.07, 0.055, 0.014), E.ORO, 12)
	E.tapiz(Vector3(-0.33, 1.0, 0.27), X, Z, 0.08, 0.40)
	E.tapiz(Vector3(0.33, 1.0, 0.27), X, Z, 0.08, 0.40)
	E.bandera(Vector3(0, 1.36, 0.10), 0.56)
	E.cupulin(Vector3(-0.92, 1.14, -0.84), 0.16, 0.24, E.ORO, "oro", blanco, 1.12)
	for q: Vector2 in [Vector2(0.86, -0.90), Vector2(0.86, -0.40), Vector2(-0.52, -0.30)]:
		E.chimenea(Vector3(q.x, 1.14, q.y), 0.24, 0.13, 2)
	var c := Vector3(0.04, 0.04, 0.98) # columna de granito con ángel
	T.caja("piedra", c - Vector3(0.14, 0, 0.14), c + Vector3(0.14, 0.18, 0.14), Color(0.50, 0.28, 0.24))
	T.cilindro("piedra", c + Y * 0.18, 0.055, 0.044, 0.94, Color(0.58, 0.30, 0.25), 14)
	T.cilindro("oro", c + Y * 1.12, 0.050, 0.066, 0.05, Color(0.34, 0.38, 0.30), 12)
	T.miembro("oro", c + Y * 1.17, c + Y * 1.32, 0.030, 0.026, Color(0.34, 0.38, 0.30))
	T.bola("oro", Transform3D(Basis(), c + Y * 1.37), Vector3.ONE * 0.022, Color(0.34, 0.38, 0.30), 8)
	for s: float in [-1.0, 1.0]:
		T.miembro("oro", c + Y * 1.29, c + Vector3(0.09 * s, 1.36, -0.05), 0.020, 0.006, Color(0.34, 0.38, 0.30))
	for q: Vector2 in [Vector2(-0.86, 0.70), Vector2(0.92, 0.70), Vector2(-0.60, 1.26), Vector2(0.72, 1.26)]:
		E.farola(Vector3(q.x, 0.04, q.y))
	for q: Vector2 in [Vector2(-1.22, 0.66), Vector2(-1.22, 1.14), Vector2(1.24, 1.14)]:
		E.arbol(Vector3(q.x, 0.04, q.y), 0.42, Color(0.30, 0.44, 0.15))
	T.andamio(Vector3(-1.2, 0, 0.24), Vector3(1.2, 0, 0.24), Z * 0.12, 1.0)


## Torre de Ostánkino: base cónica con contrafuertes huecos, fuste de hormigón, anillos, miradores de cristal y antena escalonada.
func _ostankino() -> void:
	T.alto_muro = 2.4
	T.alto_techo = 3.3
	var gris := Color(0.72, 0.71, 0.68)
	T.parte("cimiento")
	T.caja("hoja", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.26, 0.40, 0.15))
	T.cilindro("cal", Y * 0.03, 1.08, 1.08, 0.012, Color(0.60, 0.59, 0.56), 36)
	T.caja("cal", Vector3(-0.22, 0.03, 0.60), Vector3(0.22, 0.045, 1.42), Color(0.60, 0.59, 0.56))
	T.parte("muro")
	var c := Vector3(0, 0.04, -0.10)
	T.torno("cal", Transform3D(Basis(), c), [[0.0, 0.66, 0.66], [0.10, 0.62, 0.62], [0.46, 0.34, 0.34], [0.80, 0.215, 0.215], [1.10, 0.165, 0.165], [2.30, 0.105, 0.105]], gris, 30)
	T.parte("detalle")
	for i in 10: # patas con huecos en arco entre ellas
		var a := TAU * (i + 0.5) / 10
		var n := Vector3(cos(a), 0, sin(a))
		if n.x + n.z > -0.5:
			var inc := Basis(Vector3(n.z, 0, -n.x), Y, n) * Basis(X, -0.66)
			T.bola("vidrio", Transform3D(inc, c + n * 0.52 + Y * 0.22), Vector3(0.095, 0.17, 0.022), Color(0.10, 0.12, 0.14), 14)
	for y: float in [0.62, 0.86, 1.04]:
		for i in 14:
			var a := TAU * i / 14
			var r := 0.285 if y < 0.7 else (0.208 if y < 0.9 else 0.178)
			T.bola("vidrio", Transform3D(Basis(), c + Vector3(cos(a) * r, y, sin(a) * r)), Vector3.ONE * 0.020, Color(0.12, 0.16, 0.20), 6)
	for q: Array in [[1.50, 0.185], [1.64, 0.175], [1.78, 0.165]]: # plataformas de antenas
		T.cilindro("cal", c + Y * float(q[0]), q[1], q[1], 0.035, gris * 0.9, 24, true)
		for i in 10:
			var a := TAU * i / 10
			T.bola("tela", Transform3D(Basis(), c + Vector3(cos(a), 0, sin(a)) * float(q[1]) + Y * (float(q[0]) + 0.065)), Vector3(0.026, 0.030, 0.026), Color(0.90, 0.90, 0.88), 7)
	T.parte("techo") # miradores
	var s := c + Y * 2.26
	T.torno("cal", Transform3D(Basis(), s), [[0.0, 0.11, 0.11], [0.08, 0.22, 0.22], [0.12, 0.235, 0.235]], gris, 26)
	for k in 5:
		T.cilindro("vidrio", s + Y * (0.12 + k * 0.085), 0.225, 0.225, 0.055, Color(0.18, 0.30, 0.38), 26)
		T.cilindro("equipo" if k == 2 else "cal", s + Y * (0.175 + k * 0.085), 0.238, 0.238, 0.030, Piezas.EQUIPO if k == 2 else Color(0.88, 0.88, 0.86), 26)
	T.torno("cal", Transform3D(Basis(), s + Y * 0.55), [[0.0, 0.225, 0.225], [0.06, 0.14, 0.14], [0.12, 0.085, 0.085]], gris, 24)
	T.parte("detalle")
	T.cilindro("equipo", s + Y * 0.02, 0.150, 0.180, 0.035, Piezas.EQUIPO, 24)
	var y := 0.66
	for q: Array in [[0.070, 0.30, gris], [0.090, 0.04, gris * 0.8], [0.050, 0.26, Color(0.74, 0.15, 0.10)], [0.066, 0.03, gris * 0.8], [0.036, 0.26, Color(0.90, 0.89, 0.86)], [0.024, 0.26, Color(0.74, 0.15, 0.10)], [0.013, 0.24, Color(0.90, 0.89, 0.86)]]:
		T.cilindro("cal", s + Y * y, q[0], float(q[0]) * 0.86, q[1], q[2], 12)
		y += float(q[1])
	T.bloque("luz", Transform3D(Basis(), s + Y * (y + 0.01)), Vector3.ONE * 0.032, Color(1.0, 0.15, 0.08))
	# pabellón, antenas y parque
	T.parte("muro")
	T.caja("cal", Vector3(-0.30, 0.04, 0.44), Vector3(0.30, 0.26, 0.78), Color(0.86, 0.86, 0.84))
	T.caja("cal", Vector3(0.76, 0.03, -1.24), Vector3(1.32, 0.42, -0.62), Color(0.80, 0.79, 0.76))
	T.parte("detalle")
	P.cristal(Vector3(0, 0.15, 0.79), X, Z, 0.52, 0.16, 6)
	T.caja("equipo", Vector3(-0.34, 0.26, 0.40), Vector3(0.34, 0.29, 0.86), Piezas.EQUIPO)
	for f in 2:
		P.cristal(Vector3(1.04, 0.14 + f * 0.18, -0.61), X, Z, 0.48, 0.11, 5)
		P.cristal(Vector3(1.33, 0.14 + f * 0.18, -0.93), -Z, X, 0.52, 0.11, 5)
	E.placa("equipo", Vector3(1.04, 0.40, -0.62), X, Z, 0.56, 0.05, 0.014, Piezas.EQUIPO)
	for q: Array in [[Vector3(0.92, 0.42, -1.04), 0.13], [Vector3(1.18, 0.42, -0.80), 0.10]]: # parabólicas
		T.viga(q[0], q[0] + Y * 0.10, 0.022, E.HIERRO, "acero")
		T.torno("cal", Transform3D(Basis(Vector3(0.707, 0, -0.707), 0.9), q[0] + Y * 0.14), [[0.0, 0.01, 0.01], [0.02, float(q[1]) * 0.6, float(q[1]) * 0.6], [0.06, q[1], q[1]]], Color(0.90, 0.90, 0.88), 16)
	for q: Vector2 in [Vector2(-1.20, 0.30), Vector2(-1.10, 0.80), Vector2(-0.72, 1.16), Vector2(0.62, 1.12), Vector2(1.10, 0.80), Vector2(1.24, 0.24)]:
		_abeto(Vector3(q.x, 0.03, q.y), 0.56)
	E.farola(Vector3(-0.32, 0.04, 1.10))
	E.farola(Vector3(0.32, 0.04, 1.30))
	P.coche(Vector3(-0.02, 0.045, 1.14))
	T.andamio(Vector3(-0.5, 0, 0.8), Vector3(0.5, 0, 0.8), Z * 0.14, 0.5)
