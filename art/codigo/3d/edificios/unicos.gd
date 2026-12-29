extends RefCounted
## Edificios que solo tiene una civilización: cabaña de caza de los rus, ovoo mongol y escuela militar otomana.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Maquinas := preload("res://art/codigo/3d/maquinas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const CINTAS: Array[Color] = [Color(0.16, 0.36, 0.70), Color(0.92, 0.90, 0.84), Color(0.74, 0.16, 0.10), Color(0.20, 0.46, 0.20), Color(0.86, 0.66, 0.16)]
## Tipo de edificio → civilización y opciones de su hoja.
const TIPOS := {
	"hunting_lodge": ["rus", {}],
	"ovoo": ["mongolia", {}],
	"military_school": ["otomanos", {"tamano": Vector2i(192, 224), "ancla": Vector2i(96, 176)}],
}
var T: Taller
var P: Piezas
var E: Estilo
var M: Maquinas


func hojas() -> Dictionary:
	var r := {}
	for tipo: String in TIPOS:
		for e in range(1, 7):
			r["building/%s_%s%s" % [tipo, TIPOS[tipo][0], "" if e == 1 else "_age%d" % e]] = TIPOS[tipo][1]
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	M = Maquinas.new(T, P, E.edad)
	T.alto_muro = 0.7
	T.alto_techo = 1.3
	for tipo: String in TIPOS:
		if clave.contains("/" + tipo + "_"):
			call("_" + tipo)
	T.parte("detalle")


func _matas(puntos: Array) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40)


## Cornamenta de ciervo sobre un muro (`n` hacia fuera) o en lo alto de un poste.
func _astas(p: Vector3, u: Vector3, n: Vector3, k := 1.0) -> void:
	var c := Color(0.72, 0.62, 0.46)
	T.bola("cal", Transform3D(Basis(u, Y, n), p + n * 0.03 * k), Vector3(0.032, 0.055, 0.035) * k, Color(0.84, 0.78, 0.66), 9)
	for s: float in [-1.0, 1.0]:
		var a := p + n * 0.03 * k + u * 0.02 * s * k + Y * 0.04 * k
		var b := a + u * 0.10 * s * k + Y * 0.08 * k
		var d := b + u * 0.02 * s * k + Y * 0.12 * k
		T.miembro("cal", a, b, 0.017 * k, 0.014 * k, c)
		T.miembro("cal", b, d, 0.014 * k, 0.006 * k, c)
		T.miembro("cal", a.lerp(b, 0.5), a.lerp(b, 0.5) + Y * 0.10 * k + u * 0.01 * s * k, 0.011 * k, 0.005 * k, c)
		T.miembro("cal", b.lerp(d, 0.4), b.lerp(d, 0.4) + u * 0.075 * s * k + Y * 0.05 * k, 0.011 * k, 0.005 * k, c)


## Bastidor con una piel tensada, de cara a `n`.
func _bastidor(p: Vector3, u: Vector3, n: Vector3, c: Color) -> void:
	for s: float in [-1.0, 1.0]:
		T.viga(p + u * 0.17 * s, p + u * 0.17 * s + Y * 0.46, 0.024, Piezas.TABLA)
	for y: float in [0.06, 0.43]:
		T.viga(p - u * 0.19 + Y * y, p + u * 0.19 + Y * y, 0.022, Piezas.TABLA)
	E.placa("cuero", p + Y * 0.245, u, n, 0.20, 0.27, 0.014, c)
	E.placa("cuero", p + Y * 0.245, u, n, 0.27, 0.13, 0.013, c)
	for q: Vector2 in [Vector2(-0.10, 0.12), Vector2(0.10, 0.12), Vector2(-0.10, 0.37), Vector2(0.10, 0.37)]:
		T.viga(p + u * q.x + Y * q.y, p + u * signf(q.x) * 0.17 + Y * (0.43 if q.y > 0.2 else 0.06), 0.009, Color(0.70, 0.60, 0.42), "tela")


## Perro de caza sentado o de pie, mirando a `ang`.
func _perro(p: Vector3, ang: float, c: Color) -> void:
	var b := Basis(Y, -ang)
	T.bola("cuero", Transform3D(b, p + Y * 0.105), Vector3(0.075, 0.034, 0.030), c, 9)
	T.miembro("cuero", p + b * Vector3(0.055, 0.115, 0), p + b * Vector3(0.095, 0.165, 0), 0.024, 0.020, c)
	T.miembro("cuero", p + b * Vector3(0.09, 0.17, 0), p + b * Vector3(0.14, 0.155, 0), 0.022, 0.011, c)
	T.miembro("cuero", p + b * Vector3(-0.07, 0.12, 0), p + b * Vector3(-0.13, 0.17, 0), 0.010, 0.005, c)
	for x: float in [-0.05, 0.05]:
		for z: float in [-0.018, 0.018]:
			T.viga(p + b * Vector3(x, 0, z), p + b * Vector3(x, 0.09, z), 0.014, c * 0.9, "cuero")


## Cabaña de caza: vivienda de la edad con astas sobre la puerta, pieles a secar, pieza colgada, perros, leña y abeto.
func _hunting_lodge() -> void:
	E.solar(Vector3(-0.92, 0, -0.92), Vector3(0.92, 0, 0.92))
	if E.edad == 1:
		E.choza(Vector3(-0.26, 0, -0.26), 0.62, 1.10, 1.1)
		T.parte("detalle")
	else:
		E.pabellon(Vector3(-0.80, 0, -0.78), Vector3(0.24, 0.58, -0.08), X)
		T.parte("detalle")
		E.puerta(Vector3(-0.44, 0.05, -0.07), X, Z, 0.22, 0.38)
		E.ventana(Vector3(-0.02, 0.36, -0.07), X, Z, 0.17, 0.20)
		E.ventana(Vector3(0.25, 0.36, -0.42), -Z, X, 0.17, 0.20)
		E.chimenea(Vector3(0.06, 0.78, -0.56), 0.36, 0.13, 1) if E.edad > 2 else null
		T.parte("techo") # cobertizo de las pieles
		for x: float in [0.32, 0.80]:
			T.viga(Vector3(x, 0, -0.10), Vector3(x, 0.44, -0.10), 0.036, Piezas.TABLA)
			T.viga(Vector3(x, 0, -0.62), Vector3(x, 0.56, -0.62), 0.036, Piezas.TABLA)
		for i in 7:
			T.miembro("madera", Vector3(0.28 + i * 0.094, 0.60, -0.70), Vector3(0.28 + i * 0.094, 0.44, 0.0), 0.030, 0.030, T.tono(Color(0.46, 0.32, 0.20), 0.10))
		T.parte("detalle")
		for i in 3:
			T.bloque("cuero", Transform3D(Basis(), Vector3(0.40 + i * 0.16, 0.30, -0.10)), Vector3(0.12, 0.24, 0.016), [Color(0.50, 0.30, 0.16), Color(0.72, 0.60, 0.44), Color(0.30, 0.22, 0.17)][i], 0.012)
	T.parte("detalle")
	var t := Vector3(-0.02, 0, 0.26) # poste con la cornamenta
	T.viga(t, t + Y * 0.52, 0.045, Piezas.TABLA * 1.2)
	E.placa("equipo", t + Vector3(0, 0.30, 0.03), X, Z, 0.10, 0.16, 0.012, Piezas.EQUIPO)
	_astas(t + Y * 0.50, X, Z, 1.7)
	_bastidor(Vector3(-0.70, 0, 0.36), X, Z, Color(0.62, 0.42, 0.25))
	_bastidor(Vector3(-0.30, 0, 0.62), X, Z, Color(0.74, 0.62, 0.46))
	var g := Vector3(0.58, 0, 0.56) # horca con el ciervo
	for s: float in [-0.24, 0.24]:
		T.viga(g + Vector3(s, 0, 0.10), g + Vector3(s, 0.60, 0), 0.030, Piezas.TABLA)
		T.viga(g + Vector3(s, 0, -0.10), g + Vector3(s, 0.60, 0), 0.030, Piezas.TABLA)
	T.viga(g + Vector3(-0.30, 0.58, 0), g + Vector3(0.30, 0.58, 0), 0.030, Piezas.TABLA)
	T.torno("cuero", Transform3D(Basis(), g + Y * 0.14), [[0.0, 0.035, 0.035], [0.10, 0.075, 0.065], [0.24, 0.060, 0.055], [0.32, 0.030, 0.030]], Color(0.52, 0.32, 0.17), 11)
	for s: float in [-0.035, 0.035]:
		T.miembro("cuero", g + Vector3(s, 0.42, 0), g + Vector3(s * 1.6, 0.57, 0), 0.020, 0.012, Color(0.48, 0.29, 0.15))
		T.miembro("cuero", g + Vector3(s, 0.22, 0.03), g + Vector3(s * 1.4, 0.08, 0.06), 0.016, 0.009, Color(0.48, 0.29, 0.15))
	T.bola("cuero", Transform3D(Basis(), g + Vector3(0, 0.10, 0.02)), Vector3(0.030, 0.050, 0.030), Color(0.50, 0.30, 0.16), 8)
	for i in 2:
		T.miembro("cuero", g + Vector3(-0.16 + i * 0.32, 0.56, 0), g + Vector3(-0.16 + i * 0.32, 0.34, 0.01), 0.024, 0.030, Color(0.66, 0.58, 0.48) if i else Color(0.60, 0.34, 0.16)) # liebre y zorro
	_perro(Vector3(0.14, 0, 0.56), 0.6, Color(0.66, 0.56, 0.42))
	_perro(Vector3(0.10, 0, 0.84), 5.4, Color(0.30, 0.24, 0.20))
	if E.edad == 6:
		P.coche(Vector3(-0.44, 0, 0.36))
	P.lena(Vector3(-0.86, 0, 0.72), 4, 0.24)
	E.bandera(Vector3(-0.86, 0, 0.06), 0.96)
	for q: Array in [[Vector3(0.76, 0, -0.76), 1.0], [Vector3(-0.86, 0, -0.84), 0.9]]: # abetos
		var h: float = q[1]
		T.viga(q[0], (q[0] as Vector3) + Y * h * 0.3, 0.05, Color(0.32, 0.22, 0.15))
		for i in 5:
			T.cilindro("hoja", (q[0] as Vector3) + Y * h * (0.16 + i * 0.155), h * (0.21 - i * 0.036), h * 0.03, h * 0.26, T.tono(Color(0.12, 0.27, 0.14), 0.08), 11)
	_matas([Vector2(-0.88, 0.40), Vector2(0.34, 0.88), Vector2(0.90, 0.10)])
	T.andamio(Vector3(-0.8, 0, 0.02), Vector3(0.24, 0, 0.02), Z * 0.12, 0.6)


## Ovoo: túmulo de piedras con mástil y cintas. Cada edad añade cráneos, gradas, estandartes, altar y cerco, y en las dos
## últimas la base encalada. Al lado, la piedra que se saca de la veta.
func _ovoo() -> void:
	var e := E.edad
	E.solar(Vector3(-0.92, 0, -0.92), Vector3(0.92, 0, 0.92))
	var c := Vector3(-0.16, 0, -0.16)
	var y := 0.0
	var r := 0.46 + 0.02 * e
	T.parte("cimiento")
	if e >= 3: # gradas redondas
		for i in 1 + int(e >= 4):
			var g := r + 0.16 - i * 0.12
			if e >= 5:
				T.cilindro("cal", c + Y * y, g, g, 0.13, Color(0.90, 0.88, 0.82), 28)
				T.cilindro("paja", c + Y * (y + 0.055), g + 0.010, g + 0.010, 0.040, Color(0.50, 0.14, 0.09), 28)
			else:
				E.rollo(c + Y * y, g, g, 0.13, Piezas.PIEDRA)
				T.cilindro("piedra", c + Y * y, g - 0.02, g - 0.02, 0.13, Piezas.PIEDRA[1], 24)
			y += 0.13
		r -= 0.10
	T.parte("muro")
	var alto := 0.52 + 0.03 * e
	T.torno("piedra", Transform3D(Basis(), c + Y * y), [[0.0, r * 0.95, r * 0.95], [alto * 0.5, r * 0.55, r * 0.55], [alto, r * 0.10, r * 0.10]], Piezas.PIEDRA[0], 18)
	var n := 170
	for i in n: # piedras del túmulo, de fuera adentro
		var k := float(i) / n
		var a := i * 2.39996
		var rr := r * sqrt(1.0 - k)
		var p := c + Vector3(cos(a) * rr, y + alto * pow(1.0 - rr / r, 0.85) + 0.02, sin(a) * rr)
		T.bola("piedra", Transform3D(Basis(Y, a) * Basis(X, 0.3), p), Vector3(0.070, 0.048, 0.058) * T.rng.randf_range(0.75, 1.15), T.tono(Piezas.PIEDRA[i % Piezas.PIEDRA.size()], 0.12), 8)
	T.parte("techo")
	var s := c + Y * (y + alto - 0.06)
	T.viga(s, s + Y * 0.62, 0.032, Color(0.44, 0.28, 0.17))
	for i in 7: # ramas hincadas
		var a := TAU * i / 7
		T.miembro("madera", s + Vector3(cos(a), 0, sin(a)) * 0.05, s + Vector3(cos(a) * 0.17, 0.36 + 0.06 * (i % 2), sin(a) * 0.17), 0.014, 0.006, Color(0.44, 0.31, 0.20))
	T.parte("detalle")
	for i in 14: # paños anudados
		var a := TAU * i / 14
		var d := Vector3(cos(a), 0, sin(a))
		var q := s + d * 0.045 + Y * (0.16 + 0.10 * (i % 3))
		var tela: Color = CINTAS[(i * 2) % 5] if e >= 3 else CINTAS[i % 2]
		if i % 3 == 0:
			T.miembro("equipo", q, q + d * 0.075 - Y * 0.20, 0.022, 0.030, Piezas.EQUIPO)
		else:
			T.miembro("tela", q, q + d * 0.070 - Y * 0.17, 0.020, 0.024, tela)
	if e >= 3:
		T.torno("oro", Transform3D(Basis(), s + Y * 0.60), [[0.0, 0.03, 0.03], [0.03, 0.045, 0.045], [0.07, 0.02, 0.02], [0.13, 0.003, 0.003]], E.ORO, 9)
	E.bandera(s + Y * 0.10, 0.50) if e < 3 else null
	var palos := 4 if e >= 4 else 2 # cuerdas con cintas hasta los postes del cerco
	for i in palos:
		var a: float = [2.05, -0.45, 3.4, -1.9][i]
		var p := c + Vector3(cos(a), 0, sin(a)) * 0.80
		T.viga(p, p + Y * 0.46, 0.026, Color(0.58, 0.18, 0.10) if e >= 3 else Piezas.TABLA)
		var u := (p + Y * 0.44) - (s + Y * 0.50)
		var lado := Vector3(u.x, 0, u.z).normalized()
		for j in 8:
			var k := (j + 0.5) / 8.0
			var q := s + Y * 0.50 + u * k - Y * 0.12 * sin(PI * k)
			T.bloque("equipo" if j % 3 == 1 else "tela", Transform3D(Basis(lado, Y, lado.cross(Y)), q - Y * 0.035), Vector3(0.060, 0.075, 0.008), Piezas.EQUIPO if j % 3 == 1 else CINTAS[j % 5])
			var q2 := s + Y * 0.50 + u * (j + 1) / 8.0 - Y * 0.12 * sin(PI * (j + 1) / 8.0)
			var q1 := s + Y * 0.50 + u * j / 8.0 - Y * 0.12 * sin(PI * j / 8.0)
			T.viga(q1, q2, 0.008, Color(0.66, 0.58, 0.42), "tela")
	if e >= 2: # cráneos de caballo como ofrenda
		for i in 2:
			var p := c + Vector3(0.10 + i * 0.22, y + 0.10, r * 0.90 - i * 0.10)
			T.miembro("cal", p, p + Vector3(0.01, -0.05, 0.12), 0.034, 0.018, Color(0.88, 0.84, 0.74))
			for z: float in [-0.020, 0.020]:
				T.bola("vidrio", Transform3D(Basis(), p + Vector3(z, 0.025, 0.03)), Vector3.ONE * 0.010, E.NEGRO, 6)
	if e >= 4: # incensario y altar
		var p := Vector3(0.02, 0, 0.66)
		T.caja("piedra", p + Vector3(-0.16, 0, -0.07), p + Vector3(0.16, 0.12, 0.07), Color(0.62, 0.59, 0.53))
		T.torno("oro", Transform3D(Basis(), p + Y * 0.12), [[0.0, 0.03, 0.03], [0.03, 0.06, 0.06], [0.08, 0.065, 0.065], [0.09, 0.02, 0.02]], Color(0.52, 0.39, 0.17), 11)
		P.humo(p + Y * 0.24, 0.035)
	if e == 6:
		for i in 12: # vallado
			var a := TAU * i / 12
			T.viga(c + Vector3(cos(a), 0, sin(a)) * 0.74, c + Vector3(cos(a), 0, sin(a)) * 0.74 + Y * 0.16, 0.018, Color(0.80, 0.80, 0.80), "acero")
	# piedra sacada de la veta
	for i in 9:
		var a := i * 2.4
		T.penasco(Vector3(0.66 + cos(a) * 0.05 * sqrt(i), 0.05 * (i % 3), 0.42 + sin(a) * 0.05 * sqrt(i)), Vector3(0.085, 0.075, 0.075), T.tono(Piezas.PIEDRA[i % 4], 0.10))
	if e >= 2:
		for x: float in [-0.13, 0.13]:
			M.rueda(Vector3(0.66 + x, 0.12, -0.34), X, 0.12)
		T.caja("madera", Vector3(0.56, 0.14, -0.52), Vector3(0.76, 0.17, -0.16), Piezas.TABLA * 1.3)
		for x: float in [0.555, 0.765]:
			T.caja("madera", Vector3(x - 0.01, 0.17, -0.52), Vector3(x + 0.01, 0.26, -0.16), Piezas.TABLA * 1.2)
		for i in 4:
			T.penasco(Vector3(0.62 + 0.08 * (i % 2), 0.17, -0.42 + 0.07 * i), Vector3(0.055, 0.075, 0.055), T.tono(Piezas.PIEDRA[i], 0.10))
		for x: float in [0.58, 0.74]:
			T.viga(Vector3(x, 0.15, -0.18), Vector3(x, 0.03, 0.10), 0.022, Piezas.TABLA)
	T.miembro("madera", Vector3(0.84, 0, 0.62), Vector3(0.74, 0.30, 0.52), 0.014, 0.014, Piezas.TABLA * 1.4) # pico
	T.miembro("acero" if e > 1 else "piedra", Vector3(0.69, 0.26, 0.58), Vector3(0.80, 0.33, 0.46), 0.010, 0.016, Color(0.50, 0.51, 0.53))
	_matas([Vector2(-0.88, 0.62), Vector2(0.36, 0.88), Vector2(0.88, -0.74), Vector2(-0.84, -0.80)])
	T.andamio(c + Vector3(-0.4, 0, 0.6), c + Vector3(0.4, 0, 0.6), Z * 0.10, 0.6)


## Escuela militar: crujías en torno al patio de armas con pórtico, sala de los visires, tambor, tiendas y dianas.
func _military_school() -> void:
	var e := E.edad
	E.solar(Vector3(-1.38, 0, -1.38), Vector3(1.38, 0, 1.38))
	if e < 6:
		T.parte("cimiento")
		T.caja("tierra", Vector3(-1.00, 0.005, -0.16), Vector3(0.62, 0.02, 1.16), Color(0.72, 0.62, 0.45), 0.01)
	if e == 1:
		E.cubo(Vector3(-0.74, 0, -0.74), 0.62, 1.20, 1.2)
		E.cubo(Vector3(0.20, 0, -0.84), 0.50, 1.02, 1.2, false)
		E.cubo(Vector3(0.98, 0, -0.40), 0.44, 0.92, 1.2, false)
	else:
		E.pabellon(Vector3(-1.28, 0, -1.26), Vector3(0.42, 0.66, -0.50), X)
		E.pabellon(Vector3(0.66, 0, -0.42), Vector3(1.28, 0.62, 1.10), Z)
		T.parte("muro") # sala de los visires, más alta, en la esquina
		E.nave(Vector3(0.42, 0.0, -1.28), Vector3(1.28, 0.98, -0.42), X)
		T.parte("detalle")
		for x: float in [-1.06, -0.78, -0.08, 0.18]:
			E.ventana(Vector3(x, 0.40, -0.49), X, Z, 0.15, 0.24)
		E.puerta(Vector3(-0.42, 0.05, -0.49), X, Z, 0.26, 0.44)
		E.tapiz(Vector3(0.62, 0.86, -0.40), X, Z, 0.15, 0.40)
		E.tapiz(Vector3(0.90, 0.86, -0.40), X, Z, 0.15, 0.40) if e != 4 else null
		for z: float in [0.86, 0.50, 0.14, -0.20]:
			E.ventana(Vector3(1.29, 0.38, z), -Z, X, 0.15, 0.24)
		for z: float in [-0.68, -1.0]:
			E.ventana(Vector3(1.29, 0.66, z), -Z, X, 0.16, 0.24)
		E.puerta(Vector3(0.96, 0.05, 1.11), X, Z, 0.24, 0.42)
		if e in [3, 4, 5]: # pórtico del patio
			var claro := Color(0.88, 0.84, 0.75)
			T.parte("muro")
			for i in 6:
				T.cilindro("cal", Vector3(-1.22 + i * 0.32, 0, -0.26), 0.030, 0.026, 0.46, claro, 9)
			T.caja("cal", Vector3(-1.27, 0.46, -0.31), Vector3(0.42, 0.52, -0.21), claro)
			T.caja("equipo", Vector3(-1.26, 0.47, -0.21), Vector3(0.41, 0.51, -0.20), Piezas.EQUIPO)
			T.parte("techo")
			T.faldon(Vector3(-1.29, 0.64, -0.50), X, (Z * 0.34 - Y * 0.12).normalized(), 1.72, 0.36, E.S.techo_c, 0.06, 0.06)
	T.parte("detalle")
	for i in 3: # reclutas de paja y dianas
		E.muneco(Vector3(-0.72 + i * 0.32, 0, 0.30))
	E.diana(Vector3(-1.14, 0, 0.26), 0.4, 0.17)
	E.diana(Vector3(-1.14, 0, 0.74), 0.4, 0.17)
	E.armero(Vector3(0.30, 0, 0.06), X, Z, 0.40)
	var d := Vector3(-0.22, 0, 0.82) # gran tambor
	for q: Vector2 in [Vector2(-0.09, -0.05), Vector2(0.09, -0.05), Vector2(-0.09, 0.07), Vector2(0.09, 0.07)]:
		T.viga(d + Vector3(q.x, 0, q.y), d + Vector3(q.x * 0.7, 0.16, q.y * 0.7), 0.022, Piezas.TABLA)
	T.cilindro("equipo", d + Y * 0.14, 0.115, 0.135, 0.15, Piezas.EQUIPO, 16)
	T.cilindro("cuero", d + Y * 0.29, 0.135, 0.130, 0.012, Color(0.88, 0.80, 0.64), 16)
	for i in 8:
		var a := TAU * i / 8
		T.viga(d + Vector3(cos(a) * 0.118, 0.15, sin(a) * 0.118), d + Vector3(cos(a + 0.4) * 0.137, 0.29, sin(a + 0.4) * 0.137), 0.010, Color(0.88, 0.80, 0.64), "tela")
	for i in 2: # estandartes de crines con media luna
		var p := Vector3(-0.56 + i * 0.68, 0, 1.12)
		T.viga(p, p + Y * 0.86, 0.022, Color(0.58, 0.18, 0.10))
		T.bola("oro", Transform3D(Basis(), p + Y * 0.88), Vector3.ONE * 0.030, E.ORO, 9)
		for k in 9:
			var v := Vector3(cos(k * 0.7), 0, sin(k * 0.7))
			T.miembro("equipo" if k % 3 else "tela", p + v * 0.024 + Y * 0.82, p + v * 0.050 + Y * 0.60, 0.016, 0.008, Piezas.EQUIPO if k % 3 else Color(0.90, 0.88, 0.82))
	E.bandera(Vector3(-1.26, 0, -0.10), 1.10)
	E.bandera(Vector3(0.54, 0, 1.22), 1.10)
	if e in [4, 5]:
		M.canon(Vector3(-0.84, 0, 1.00), 0.0) if M.has_method("canon") else null
	if e < 6:
		P.hoguera(Vector3(-0.72, 0, 1.06), 0.10) if e < 4 else P.barril(Vector3(-0.72, 0, 1.06), 0.08, 0.20)
		E.cipres(Vector3(-1.22, 0, 1.18), 0.72) if e > 2 else E.arbol(Vector3(-1.20, 0, 1.16), 0.50, Color(0.42, 0.48, 0.28))
	else:
		E.cipres(Vector3(-1.22, 0, 1.18), 0.66)
	T.andamio(Vector3(-1.2, 0, -0.36), Vector3(0.4, 0, -0.36), Z * 0.14, 0.8)
