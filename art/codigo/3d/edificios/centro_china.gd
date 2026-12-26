extends RefCounted
## Centro urbano de los chinos, uno por edad: aldea del Yangshao, palacio Zhou sobre terrazas, prefectura Song, palacio Ming de doble
## alero, ayuntamiento republicano con torre del reloj y pabellón cívico de vigas rojas.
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
		r["building/town_center_china" + ("" if e == 1 else "_age%d" % e)] = {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_aldea", "_zhou", "_prefectura", "_palacio", "_republica", "_pabellon"][E.edad - 1])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



func _vasija(p: Vector3, r: float) -> void: # cerámica roja pintada de negro
	P.tinaja(p, r, Color(0.66, 0.32, 0.18))
	P.aro(p + Y * r * 1.1, r * 1.0, 0.012, Color(0.10, 0.07, 0.06), "cal")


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


## Escalinata hacia +z: `c` es el centro del borde de arriba.
func _gradas(c: Vector3, w: float, alto: float, col: Color, k := 5, paso := 0.05) -> void:
	for i in k:
		T.caja("piedra", Vector3(c.x - w / 2, c.y - alto, c.z), Vector3(c.x + w / 2, c.y - alto * (i + 0.6) / (k + 0.2), c.z + paso * (i + 1)), T.tono(col, 0.04))


func _balaustrada(a: Vector3, b: Vector3, hueco := Vector2(9, 9)) -> void:
	var blanco := Color(0.88, 0.86, 0.80)
	var l := a.distance_to(b)
	var k := int(round(l / 0.115))
	var antes := Vector3.INF
	for i in k + 1:
		var p := a.lerp(b, float(i) / k)
		if p.x > hueco.x and p.x < hueco.y:
			antes = Vector3.INF
			continue
		T.viga(p, p + Y * 0.125, 0.026, blanco, "cal")
		T.bola("cal", Transform3D(Basis(), p + Y * 0.135), Vector3.ONE * 0.016, blanco, 6)
		if antes != Vector3.INF:
			T.viga(antes + Y * 0.085, p + Y * 0.085, 0.018, blanco, "cal")
			T.viga(antes + Y * 0.035, p + Y * 0.035, 0.022, blanco * 0.94, "cal")
		antes = p


func _leon(p: Vector3, c := Color(0.74, 0.72, 0.66)) -> void:
	T.caja("piedra", p - Vector3(0.055, 0, 0.055), p + Vector3(0.055, 0.09, 0.055), c * 0.9)
	T.miembro("piedra", p + Y * 0.10, p + Vector3(0, 0.17, 0.015), 0.048, 0.038, c)
	T.bola("piedra", Transform3D(Basis(), p + Vector3(0, 0.215, 0.025)), Vector3(0.045, 0.045, 0.042), c, 9)
	for s: float in [-0.028, 0.028]:
		T.miembro("piedra", p + Vector3(s, 0.17, 0.035), p + Vector3(s, 0.095, 0.045), 0.015, 0.015, c)


## Aldea del Yangshao: gran cabaña comunal, dos menores, horno de cerámica, poste de clan y vasijas.
func _aldea() -> void:
	T.alto_muro = 0.5
	T.alto_techo = 1.5
	E.choza(Vector3(-0.40, 0, -0.42), 0.92, 1.62, 0.78)
	E.choza(Vector3(0.94, 0, -0.86), 0.42, 0.86, 0.9, false)
	E.choza(Vector3(-0.92, 0, 0.94), 0.40, 0.82, 0.5, false)
	T.parte("detalle")
	var h := Vector3(0.98, 0, 0.30) # horno
	T.torno("cal", Transform3D(Basis(), h), [[0.0, 0.25, 0.25], [0.16, 0.22, 0.22], [0.28, 0.13, 0.13], [0.36, 0.07, 0.07]], Color(0.58, 0.38, 0.24), 16)
	T.cilindro("vidrio", h + Y * 0.361, 0.05, 0.05, 0.004, E.NEGRO, 10)
	T.bola("vidrio", Transform3D(Basis(), h + Vector3(0, 0.08, 0.225)), Vector3(0.07, 0.075, 0.03), E.NEGRO, 10)
	T.bola("luz", Transform3D(Basis(), h + Vector3(0, 0.055, 0.245)), Vector3(0.045, 0.035, 0.02), Color(1.0, 0.45, 0.10), 8)
	P.humo(h + Y * 0.40, 0.05)
	for q: Array in [[Vector3(0.66, 0, 0.62), 0.10], [Vector3(0.84, 0, 0.70), 0.08], [Vector3(0.66, 0, 0.84), 0.065], [Vector3(1.02, 0, 0.66), 0.06]]:
		_vasija(q[0], q[1])
	# poste del clan con pez y cintas
	var p := Vector3(0.50, 0, 1.16)
	T.cilindro("madera", p, 0.045, 0.035, 0.92, Piezas.TABLA * 1.2, 9)
	for i in 3:
		T.cilindro("equipo", p + Y * (0.28 + i * 0.18), 0.050, 0.050, 0.07, Piezas.EQUIPO, 10)
	T.bola("madera", Transform3D(Basis(Y, 0.78), p + Y * 0.98), Vector3(0.17, 0.10, 0.035), Color(0.70, 0.34, 0.20), 12)
	for y: float in [0.89, 1.07]:
		T.miembro("madera", p + Vector3(-0.09, 0.98, 0.09), p + Vector3(-0.20, y, 0.20), 0.020, 0.030, Color(0.60, 0.28, 0.17))
	T.bola("vidrio", Transform3D(Basis(), p + Vector3(0.09, 1.0, -0.05)), Vector3.ONE * 0.018, E.NEGRO, 6)
	E.bandera(p + Y * 0.60, 0.22)
	P.hoguera(Vector3(0.12, 0, 1.06), 0.13)
	for i in 12: # mijo
		T.mata(Vector3(-0.36 + 0.13 * (i % 4), 0.02, 1.02 + 0.13 * int(i / 4.0)) + Vector3(0, 0, 0.0), 0.075, Color(0.62, 0.54, 0.20), 30, Color(0.78, 0.62, 0.22)) if i % 4 < 3 else null
	P.lena(Vector3(1.20, 0, 0.02), 3, 0.26)
	_bambu(Vector3(0.30, 0, -1.28), 0.80)
	_bambu(Vector3(-1.30, 0, 0.18), 0.66)
	_matas([Vector2(1.34, -0.30), Vector2(1.20, 1.06), Vector2(-1.34, 0.56), Vector2(0.82, 1.30)])
	P.humo(Vector3(-0.40, 1.52, -0.42), 0.09)
	T.andamio(Vector3(-0.9, 0, 0.5), Vector3(0.4, 0, 0.5), Z * 0.14, 0.5)


## Palacio Zhou: dos terrazas de tierra, salón alto con galería, torres gemelas de la puerta, campanas y trípode.
func _zhou() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 1.9
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.34, 0, -1.34), Vector3(1.34, 0.12, 0.72), Color(0.58, 0.44, 0.28))
	E.pano(Vector3(-1.34, 0, 0.72), X, Z, 2.68, 0.12)
	E.pano(Vector3(1.34, 0, 0.72), -Z, X, 2.06, 0.12)
	T.caja("cal", Vector3(-1.10, 0.12, -1.18), Vector3(0.90, 0.40, 0.22), Color(0.62, 0.47, 0.30))
	E.pano(Vector3(-1.10, 0.12, 0.22), X, Z, 2.0, 0.28)
	E.pano(Vector3(0.90, 0.12, 0.22), -Z, X, 1.40, 0.28)
	E.nave(Vector3(-0.90, 0.40, -1.02), Vector3(0.68, 0.96, -0.08), X, 1.0)
	E.galeria(Vector3(-0.90, 0.40, -0.08), X, Z, 1.58, 0.48, 6, 0.16)
	T.parte("detalle")
	_gradas(Vector3(-0.11, 0.40, 0.22), 0.46, 0.28, Piezas.PIEDRA[2], 5, 0.055)
	_gradas(Vector3(-0.11, 0.12, 0.72), 0.46, 0.12, Piezas.PIEDRA[2], 3, 0.05)
	E.puerta(Vector3(-0.11, 0.40, -0.065), X, Z, 0.32, 0.42)
	for x: float in [-0.68, -0.42, 0.20, 0.46]:
		E.ventana(Vector3(x, 0.68, -0.065), X, Z, 0.16, 0.18)
	for z: float in [-0.32, -0.76]:
		E.ventana(Vector3(0.695, 0.70, z), -Z, X, 0.18, 0.18)
	E.tapiz(Vector3(0.71, 0.88, -0.54), -Z, X, 0.15, 0.40)
	for x: float in [-0.86, 0.64]:
		E.tapiz(Vector3(x, 0.38, 0.235), X, Z, 0.13, 0.24)
	# torres de la puerta
	for x: float in [-0.98, 0.76]:
		var c := Vector3(x, 0, 1.12)
		T.parte("muro")
		E.cuerpo(c - Vector3(0.17, 0, 0.17), c + Vector3(0.17, 0.62, 0.17))
		T.caja("madera", c + Vector3(-0.21, 0.62, -0.21), c + Vector3(0.21, 0.66, 0.21), E.S.marco)
		E.piramide(c + Vector3(-0.17, 0.66, -0.17), c + Vector3(0.17, 0.66, 0.17), 0.30, 0.09)
		T.parte("detalle")
		E.tapiz(c + Vector3(0, 0.56, 0.185), X, Z, 0.13, 0.36)
	# bastidor de campanas de bronce
	var b := Vector3(0.98, 0.12, 0.44)
	for x: float in [-0.24, 0.24]:
		T.viga(b + X * x, b + Vector3(x, 0.40, 0), 0.032, E.S.marco)
	for y: float in [0.24, 0.40]:
		T.viga(b + Vector3(-0.27, y, 0), b + Vector3(0.27, y, 0), 0.028, E.S.marco)
		for i in 5:
			T.torno("oro", Transform3D(Basis(), b + Vector3(-0.18 + i * 0.09, y - 0.10, 0)), [[0.0, 0.030, 0.024], [0.075, 0.020, 0.018], [0.08, 0.004, 0.004]], Color(0.36, 0.44, 0.32), 9)
	var t := Vector3(-0.10, 0, 1.16) # trípode
	var verde := Color(0.28, 0.42, 0.34)
	for i in 3:
		T.viga(t + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.10, t + Vector3(cos(i * 2.1) * 0.09, 0.18, sin(i * 2.1) * 0.09), 0.034, verde, "oro")
	T.torno("oro", Transform3D(Basis(), t), [[0.15, 0.07, 0.07], [0.19, 0.14, 0.14], [0.29, 0.16, 0.16], [0.31, 0.175, 0.175]], verde, 16)
	T.cilindro("vidrio", t + Y * 0.311, 0.14, 0.14, 0.004, E.NEGRO, 14)
	for s: float in [-1.0, 1.0]:
		T.viga(t + Vector3(0.13 * s, 0.30, 0), t + Vector3(0.13 * s, 0.40, 0), 0.028, verde, "oro")
	E.armero(Vector3(-0.96, 0.12, 0.50), X, Z, 0.40)
	_vasija(Vector3(-0.56, 0.12, 0.44), 0.075)
	_vasija(Vector3(-0.42, 0.12, 0.52), 0.06)
	_bambu(Vector3(1.24, 0, 1.24), 0.70)
	_ciruelo(Vector3(1.12, 0.12, -1.10), 0.70, Color(0.90, 0.84, 0.80))
	_matas([Vector2(-1.32, 0.90), Vector2(-0.50, 1.34), Vector2(0.36, 1.30), Vector2(1.38, 0.86)])
	T.andamio(Vector3(-0.9, 0.4, 0.0), Vector3(0.68, 0.4, 0.0), Z * 0.18, 0.55)


## Prefectura Song: pabellón de dos plantas de tejados grises, galerías, tambor y estanque con puente.
func _prefectura() -> void:
	T.alto_muro = 1.35
	T.alto_techo = 2.4
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.38, 0, -1.36), Vector3(1.36, 0.035, 1.36), Color(0.50, 0.47, 0.41))
	T.caja("piedra", Vector3(-1.10, 0.03, -1.14), Vector3(0.74, 0.20, 0.30), Color(0.56, 0.53, 0.47))
	T.aparejo("piedra", Vector3(-1.10, 0.03, 0.30), X, Z, 1.84, 0.17, 0.055, 0.17, Piezas.PIEDRA, 0.012)
	T.aparejo("piedra", Vector3(0.74, 0.03, 0.30), -Z, X, 1.44, 0.17, 0.055, 0.17, Piezas.PIEDRA, 0.012)
	T.parte("muro")
	E.cuerpo(Vector3(-0.88, 0.20, -0.96), Vector3(0.50, 0.82, 0.04))
	E.S.forma = "curva"
	E.galeria(Vector3(-0.88, 0.20, 0.04), X, Z, 1.38, 0.52, 5, 0.16)
	E.curva(Vector3(-0.92, 0.80, -1.00), Vector3(0.54, 0.80, 0.10), 0.26, 0.16, 0.08, 0.09) # primer alero
	E.faldones(Vector3(-0.92, 0.80, -1.00), Vector3(0.54, 0.80, 0.10), 0.26, 0.16, 0.16)
	E.recta()
	E.S.forma = "irimoya"
	T.parte("muro")
	E.cuerpo(Vector3(-0.70, 1.00, -0.80), Vector3(0.32, 1.42, -0.10))
	T.caja("madera", Vector3(-0.76, 1.03, -0.86), Vector3(0.38, 1.07, -0.04), E.S.marco)
	E.cubierta(Vector3(-0.70, 1.42, -0.80), Vector3(0.32, 1.42, -0.10), X, 0.56)
	T.parte("detalle")
	for i in 11: # barandilla alta
		T.viga(Vector3(-0.75 + i * 0.112, 1.07, -0.05), Vector3(-0.75 + i * 0.112, 1.16, -0.05), 0.014, E.S.marco)
	T.viga(Vector3(-0.76, 1.16, -0.05), Vector3(0.38, 1.16, -0.05), 0.018, E.S.marco)
	T.viga(Vector3(0.37, 1.16, -0.05), Vector3(0.37, 1.16, -0.85), 0.018, E.S.marco)
	for x: float in [-0.52, -0.19, 0.14]:
		E.ventana(Vector3(x, 1.24, -0.09), X, Z, 0.17, 0.17)
	for z: float in [-0.30, -0.60]:
		E.ventana(Vector3(0.33, 1.24, z), -Z, X, 0.16, 0.17)
	E.puerta(Vector3(-0.19, 0.20, 0.055), X, Z, 0.32, 0.46)
	for x: float in [-0.72, -0.46, 0.08, 0.34]:
		E.ventana(Vector3(x, 0.50, 0.055), X, Z, 0.16, 0.26)
	for z: float in [-0.20, -0.48, -0.76]:
		E.ventana(Vector3(0.515, 0.50, z), -Z, X, 0.17, 0.26)
	T.bloque("equipo", Transform3D(Basis(X, 0.25), Vector3(-0.19, 1.36, -0.03)), Vector3(0.34, 0.12, 0.02), Piezas.EQUIPO) # rótulo
	for x: float in [-0.46, 0.08]:
		E.farol(Vector3(x, 0.56, 0.26), 0.05)
	_gradas(Vector3(-0.19, 0.20, 0.30), 0.44, 0.17, Color(0.64, 0.61, 0.55), 4, 0.055)
	# galería lateral
	E.S.forma = "dos"
	E.nave(Vector3(0.90, 0.04, -0.98), Vector3(1.26, 0.52, 0.34), Z, 0.85)
	T.parte("detalle")
	for z: float in [-0.76, -0.44, -0.12, 0.18]:
		E.ventana(Vector3(1.275, 0.28, z), -Z, X, 0.18, 0.20)
	E.puerta(Vector3(1.08, 0.04, 0.355), X, Z, 0.20, 0.36)
	# estanque con puente
	T.parte("detalle")
	T.caja("piedra", Vector3(0.30, 0.03, 0.72), Vector3(1.18, 0.08, 1.20), Color(0.58, 0.55, 0.49))
	T.caja("vidrio", Vector3(0.35, 0.078, 0.77), Vector3(1.13, 0.084, 1.15), Color(0.18, 0.36, 0.38))
	for i in 9:
		var g := PI * i / 8
		T.bloque("madera", Transform3D(Basis(X, 0.0), Vector3(0.72, 0.08 + sin(g) * 0.12, 0.70 + i * 0.065)), Vector3(0.17, 0.03, 0.072), E.S.marco)
		for s: float in [-0.08, 0.08]:
			T.viga(Vector3(0.72 + s, 0.09 + sin(g) * 0.12, 0.70 + i * 0.065), Vector3(0.72 + s, 0.17 + sin(g) * 0.12, 0.70 + i * 0.065), 0.014, E.S.marco)
	for i in 5:
		T.cilindro("hoja", Vector3(0.42 + (i % 2) * 0.09 + (0.50 if i > 2 else 0.0), 0.086, 0.84 + 0.07 * (i % 3)), 0.035, 0.035, 0.004, Color(0.30, 0.50, 0.18), 9)
	# tambor en su bastidor
	var d := Vector3(-0.96, 0.035, 0.74)
	for s: float in [-0.15, 0.15]:
		T.viga(d + X * s, d + Vector3(s, 0.42, 0), 0.036, E.S.marco)
	T.viga(d + Vector3(-0.19, 0.42, 0), d + Vector3(0.19, 0.42, 0), 0.036, E.S.marco)
	T.torno("equipo", Transform3D(Basis(X, PI / 2), d + Vector3(0, 0.24, -0.09)), [[0.0, 0.11, 0.11], [0.09, 0.135, 0.135], [0.18, 0.11, 0.11]], Piezas.EQUIPO, 16)
	T.torno("cuero", Transform3D(Basis(X, PI / 2), d + Vector3(0, 0.24, 0.09)), [[0.0, 0.112, 0.112], [0.012, 0.105, 0.105], [0.014, 0.002, 0.002]], Color(0.84, 0.76, 0.58), 16)
	_leon(Vector3(-0.50, 0.035, 0.66))
	_leon(Vector3(0.12, 0.035, 0.66))
	_ciruelo(Vector3(-1.16, 0.035, 1.12), 0.66)
	_ciruelo(Vector3(1.24, 0.035, 0.62), 0.52)
	_bambu(Vector3(-0.66, 0.035, 1.20), 0.60)
	E.armero(Vector3(-0.20, 0.035, 1.18), X, Z, 0.42)
	T.andamio(Vector3(-0.9, 0, 0.14), Vector3(0.5, 0, 0.14), Z * 0.20, 1.2)


## Palacio Ming: terraza blanca de tres gradas, salón rojo de doble alero dorado, puerta, leones e incensario.
func _palacio() -> void:
	T.alto_muro = 1.4
	T.alto_techo = 2.5
	var blanco := Color(0.84, 0.82, 0.76)
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.04, 1.40), Color(0.52, 0.51, 0.48))
	for i in 3:
		var k := i * 0.10
		T.caja("cal", Vector3(-1.24 + k, 0.04 + i * 0.10, -1.28 + k), Vector3(1.24 - k, 0.14 + i * 0.10, 0.50 - k), blanco * (0.92 + 0.04 * i))
		T.caja("cal", Vector3(-1.26 + k, 0.115 + i * 0.10, -1.30 + k), Vector3(1.26 - k, 0.14 + i * 0.10, 0.52 - k), blanco)
	T.parte("detalle")
	for i in 3:
		var k := i * 0.10
		_balaustrada(Vector3(-1.23 + k, 0.14 + i * 0.10, 0.49 - k), Vector3(1.23 - k, 0.14 + i * 0.10, 0.49 - k), Vector2(-0.26, 0.26))
		_balaustrada(Vector3(1.23 - k, 0.14 + i * 0.10, 0.49 - k), Vector3(1.23 - k, 0.14 + i * 0.10, -1.26 + k))
	_gradas(Vector3(0, 0.34, 0.28), 0.46, 0.30, blanco, 7, 0.06)
	T.parte("muro")
	E.cuerpo(Vector3(-0.80, 0.34, -0.96), Vector3(0.80, 0.98, 0.0))
	E.galeria(Vector3(-0.80, 0.34, 0.0), X, Z, 1.60, 0.56, 7, 0.14)
	E.curva(Vector3(-0.84, 0.97, -1.00), Vector3(0.84, 0.97, 0.05), 0.26, 0.17, 0.08, 0.09)
	E.faldones(Vector3(-0.84, 0.97, -1.00), Vector3(0.84, 0.97, 0.05), 0.26, 0.17, 0.17)
	E.recta()
	T.parte("muro")
	E.cuerpo(Vector3(-0.60, 1.18, -0.80), Vector3(0.60, 1.46, -0.16))
	E.cubierta(Vector3(-0.60, 1.46, -0.80), Vector3(0.60, 1.46, -0.16), X, 0.62)
	T.parte("detalle")
	for i in 7:
		var x := -0.686 + i * 0.2286
		if i == 3:
			E.puerta(Vector3(x, 0.34, 0.015), X, Z, 0.21, 0.50)
		else:
			E.ventana(Vector3(x, 0.60, 0.015), X, Z, 0.14, 0.34)
	for z: float in [-0.18, -0.48, -0.78]:
		E.ventana(Vector3(0.815, 0.60, z), -Z, X, 0.18, 0.32)
	T.bloque("equipo", Transform3D(Basis(X, 0.2), Vector3(0, 1.33, -0.13)), Vector3(0.24, 0.17, 0.02), Piezas.EQUIPO)
	for f: Array in [[-0.13, 0.12, 0.02, 0.20], [0.13, 0.12, 0.02, 0.20]]:
		T.bloque("oro", Transform3D(Basis(X, 0.2), Vector3(f[0], 1.33, -0.127)), Vector3(0.02, 0.20, 0.03), E.ORO)
	for x: float in [-0.46, 0.46]:
		E.tapiz(Vector3(x, 0.84, 0.165), X, Z, 0.12, 0.36)
	# puerta del recinto
	T.parte("muro")
	for q: Array in [[-1.36, -0.44], [0.44, 1.36]]:
		T.caja("cal", Vector3(q[0], 0.04, 1.14), Vector3(q[1], 0.38, 1.24), E.S.muro_c[0])
		T.parte("techo")
		for s: float in [-1.0, 1.0]:
			T.faldon(Vector3(q[0], 0.43, 1.19), X, (Z * s - Y * 0.7).normalized(), float(q[1]) - float(q[0]), 0.10, E.S.techo_c, 0.05, 0.045)
		T.parte("muro")
	E.S.forma = "irimoya"
	E.nave(Vector3(-0.36, 0.04, 1.02), Vector3(0.36, 0.52, 1.30), X, 1.2)
	T.parte("detalle")
	for x: float in [-0.20, 0.0, 0.20]:
		E.puerta(Vector3(x, 0.04, 1.315), X, Z, 0.14, 0.32)
	for x: float in [-0.52, 0.52]:
		_leon(Vector3(x, 0.04, 1.31), Color(0.72, 0.52, 0.20) * 0.9)
	var t := Vector3(0.62, 0.04, 0.78) # incensario
	for i in 3:
		T.viga(t + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.075, t + Vector3(cos(i * 2.1) * 0.07, 0.12, sin(i * 2.1) * 0.07), 0.028, E.ORO * 0.7, "oro")
	T.torno("oro", Transform3D(Basis(), t), [[0.11, 0.05, 0.05], [0.14, 0.11, 0.11], [0.22, 0.12, 0.12], [0.24, 0.10, 0.10], [0.32, 0.03, 0.03], [0.36, 0.01, 0.01]], E.ORO * 0.75, 14)
	P.humo(t + Y * 0.38, 0.03)
	E.arbol(Vector3(-1.12, 0.04, 0.82), 0.56, Color(0.16, 0.32, 0.14))
	E.arbol(Vector3(1.14, 0.04, 0.82), 0.50, Color(0.16, 0.32, 0.14))
	_ciruelo(Vector3(-0.72, 0.04, 0.84), 0.42, Color(0.88, 0.40, 0.46))
	T.andamio(Vector3(-0.8, 0.3, 0.12), Vector3(0.8, 0.3, 0.12), Z * 0.16, 1.0)


## Ayuntamiento de la república: ladrillo gris con franjas rojas, soportal de arcos y torre del reloj con tejadillo chino.
func _republica() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.5
	var piedra: Color = E.S.marco
	var rojo := [Color(0.56, 0.24, 0.16), Color(0.50, 0.21, 0.14)]
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.40), Vector3(1.42, 0.035, 1.42), Color(0.50, 0.49, 0.46))
	for i in 9:
		for j in 2:
			T.caja("piedra", Vector3(-1.40 + i * 0.312, 0.035, 0.78 + j * 0.31), Vector3(-1.40 + i * 0.312 + 0.304, 0.042, 0.78 + j * 0.31 + 0.30), T.tono(Color(0.58, 0.57, 0.53), 0.05))
	var a := Vector3(-1.20, 0.04, -1.10)
	var b := Vector3(1.16, 1.12, 0.02)
	E.zocalo(a, b, 0.12)
	E.nave(a + Y * 0.10, b, X, 0.80)
	T.parte("muro")
	for y: float in [0.58, 1.03]:
		T.aparejo("ladrillo", Vector3(a.x, y, b.z + 0.006), X, Z, b.x - a.x, 0.08, 0.040, 0.095, rojo, 0.014)
		T.aparejo("ladrillo", Vector3(b.x + 0.006, y, b.z), -Z, X, b.z - a.z, 0.08, 0.040, 0.095, rojo, 0.014)
	# soportal
	T.caja("cal", Vector3(-1.20, 0.04, 0.02), Vector3(1.16, 0.12, 0.40), piedra * 0.86)
	T.caja("cal", Vector3(-1.22, 0.54, 0.02), Vector3(1.18, 0.62, 0.42), piedra)
	for i in 9:
		var x := -1.17 + i * 0.2875
		T.caja("cal", Vector3(x - 0.03, 0.12, 0.33), Vector3(x + 0.03, 0.54, 0.39), piedra)
		if i < 8:
			for k in 6:
				var g0 := PI * k / 6
				var g1 := PI * (k + 1) / 6
				T.viga(Vector3(x + 0.144 - cos(g0) * 0.115, 0.42 + sin(g0) * 0.09, 0.36), Vector3(x + 0.144 - cos(g1) * 0.115, 0.42 + sin(g1) * 0.09, 0.36), 0.040, piedra * 0.94, "cal")
	T.parte("detalle")
	_balaustrada(Vector3(-1.18, 0.62, 0.39), Vector3(1.14, 0.62, 0.39), Vector2(-0.34, 0.30))
	for i in 8:
		var x := -1.026 + i * 0.2875
		if absf(x + 0.02) < 0.30:
			continue
		E.ventana(Vector3(x, 0.82, b.z + 0.003), X, Z, 0.15, 0.24)
		E.placa("vidrio", Vector3(x, 0.32, b.z), X, Z, 0.16, 0.38, 0.012, Color(0.12, 0.14, 0.16))
	for z: float in [-0.16, -0.42, -0.68, -0.94]:
		E.ventana(Vector3(b.x + 0.003, 0.82, z), -Z, X, 0.14, 0.24)
		E.ventana(Vector3(b.x + 0.003, 0.34, z), -Z, X, 0.14, 0.24)
	# torre
	var t := Vector3(-0.02, 0.04, 0.12)
	T.parte("muro")
	E.cuerpo(t + Vector3(-0.31, 0, -0.33), t + Vector3(0.31, 1.62, 0.32))
	for y: float in [0.60, 1.10, 1.52]:
		T.caja("cal", t + Vector3(-0.34, y, -0.36), t + Vector3(0.34, y + 0.055, 0.35), piedra)
	for q: Vector2 in [Vector2(-0.31, 0.32), Vector2(0.31, 0.32), Vector2(0.31, -0.32)]:
		T.caja("cal", t + Vector3(q.x - 0.03, 0, q.y - 0.03), t + Vector3(q.x + 0.03, 1.60, q.y + 0.03), piedra)
	T.caja("madera", t + Vector3(-0.24, 1.62, -0.25), t + Vector3(0.24, 1.86, 0.24), Color(0.48, 0.12, 0.08))
	E.S.marco = Color(0.52, 0.13, 0.08)
	E.galeria(t + Vector3(-0.26, 1.60, 0.24), X, Z, 0.52, 0.24, 3, 0.04)
	E.curva(t + Vector3(-0.28, 1.88, -0.29), t + Vector3(0.28, 1.88, 0.28), 0.42, 0.10, 0.14, 0.09)
	E.piramide(t + Vector3(-0.28, 1.88, -0.29), t + Vector3(0.28, 1.88, 0.28), 0.42, 0.10)
	E.recta()
	E.S.marco = piedra
	T.parte("detalle")
	T.bola("oro", Transform3D(Basis(), t + Y * 2.30), Vector3(0.035, 0.05, 0.035), E.ORO, 9)
	E.reloj(t + Vector3(0, 1.33, 0.335), X, Z, 0.14)
	E.reloj(t + Vector3(0.325, 1.33, 0), -Z, X, 0.14)
	for x: float in [-0.11, 0.11]:
		E.ventana(t + Vector3(x, 0.86, 0.325), X, Z, 0.13, 0.26)
	E.ventana(t + Vector3(0.315, 0.86, 0), -Z, X, 0.14, 0.26)
	E.puerta(t + Vector3(0, 0.08, 0.335), X, Z, 0.26, 0.42)
	E.tapiz(t + Vector3(-0.225, 1.05, 0.34), X, Z, 0.09, 0.42)
	E.tapiz(t + Vector3(0.225, 1.05, 0.34), X, Z, 0.09, 0.42)
	_gradas(Vector3(-0.02, 0.12, 0.45), 0.40, 0.08, piedra * 0.9, 3, 0.05)
	E.chimenea(Vector3(0.78, 1.40, -0.54), 0.34, 0.16, 2)
	_leon(Vector3(-0.44, 0.04, 0.62))
	_leon(Vector3(0.40, 0.04, 0.62))
	E.bandera(Vector3(-0.90, 0.04, 0.92), 0.86)
	E.bandera(Vector3(0.80, 0.04, 0.92), 0.86)
	for q: Vector2 in [Vector2(-1.26, 0.66), Vector2(1.24, 0.66), Vector2(-0.42, 1.28)]:
		E.farola(Vector3(q.x, 0.04, q.y))
	E.arbol(Vector3(-1.18, 0.04, 1.14), 0.50, Color(0.30, 0.44, 0.15))
	E.arbol(Vector3(1.18, 0.04, 1.14), 0.50, Color(0.30, 0.44, 0.15))
	_ciruelo(Vector3(0.52, 0.04, 1.20), 0.42)
	P.humo(Vector3(0.78, 1.78, -0.54), 0.06)
	T.andamio(Vector3(-1.2, 0, 0.42), Vector3(1.1, 0, 0.42), Z * 0.16, 1.0)


## Pabellón cívico: corona de vigas rojas que se abre hacia arriba sobre cuatro pilares, zócalo de cristal y plaza.
func _pabellon() -> void:
	T.alto_muro = 1.3
	T.alto_techo = 1.9
	var rojo := Color(0.66, 0.13, 0.09)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.56, 0.55, 0.53))
	for i in 10:
		for j in 3:
			T.caja("piedra", Vector3(-1.40 + i * 0.281, 0.03, 0.56 + j * 0.28), Vector3(-1.40 + i * 0.281 + 0.273, 0.036, 0.56 + j * 0.28 + 0.272), T.tono(Color(0.64, 0.63, 0.60), 0.04))
	var c := Vector3(0, 0.03, -0.42)
	T.parte("muro")
	T.caja("cal", c + Vector3(-1.22, 0, -0.86), c + Vector3(1.22, 0.30, 0.86), Color(0.84, 0.82, 0.77))
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.42, 0.42]:
			T.caja("cal", c + Vector3(0.42 * s - 0.12, 0.30, z - 0.12), c + Vector3(0.42 * s + 0.12, 0.92, z + 0.12), rojo)
	T.caja("vidrio", c + Vector3(-0.30, 0.30, -0.30), c + Vector3(0.30, 0.92, 0.30), Color(0.24, 0.36, 0.42))
	T.parte("techo")
	for f in 6: # vigas cruzadas, cada piso más ancho
		var y := 0.90 + f * 0.135
		var r := 0.50 + f * 0.078
		T.caja("cal", c + Vector3(-r + 0.05, y, -r + 0.05), c + Vector3(r - 0.05, y + 0.135, r - 0.05), rojo * 0.55)
		var k := 5 + f
		for i in k + 1:
			var t := lerpf(-r + 0.06, r - 0.06, float(i) / k)
			if f % 2 == 0:
				T.caja("cal", c + Vector3(t - 0.032, y + 0.02, r - 0.12), c + Vector3(t + 0.032, y + 0.100, r + 0.03), rojo)
				T.caja("cal", c + Vector3(r - 0.12, y + 0.02, t - 0.032), c + Vector3(r + 0.03, y + 0.100, t + 0.032), rojo)
		T.caja("cal", c + Vector3(-r, y + 0.105, r - 0.05), c + Vector3(r, y + 0.135, r), rojo * 1.12)
		T.caja("cal", c + Vector3(r - 0.05, y + 0.105, -r), c + Vector3(r, y + 0.135, r), rojo * 1.12)
	var h := 0.90 + 6 * 0.135
	T.caja("equipo", c + Vector3(-0.92, h, -0.92), c + Vector3(0.92, h + 0.09, 0.92), Piezas.EQUIPO)
	T.caja("cal", c + Vector3(-0.94, h + 0.09, -0.94), c + Vector3(0.94, h + 0.13, 0.94), rojo)
	T.caja("cal", c + Vector3(-0.86, h + 0.13, -0.86), c + Vector3(0.86, h + 0.135, 0.86), Color(0.50, 0.50, 0.49))
	T.caja("hoja", c + Vector3(-0.74, h + 0.135, -0.74), c + Vector3(-0.08, h + 0.15, 0.74), Color(0.28, 0.44, 0.17))
	T.caja("vidrio", c + Vector3(0.12, h + 0.135, -0.70), c + Vector3(0.68, h + 0.19, 0.70), Color(0.24, 0.40, 0.48))
	for i in 5:
		T.viga(c + Vector3(0.12, h + 0.195, -0.70 + i * 0.35), c + Vector3(0.68, h + 0.195, -0.70 + i * 0.35), 0.018, Color(0.85, 0.85, 0.83), "cal")
	T.parte("detalle")
	for i in 6: # escaparates del zócalo
		var x := -1.02 + i * 0.408
		if absf(x) > 0.25:
			P.cristal(c + Vector3(x, 0.15, 0.872), X, Z, 0.32, 0.19, 3)
	for i in 4:
		P.cristal(c + Vector3(1.232, 0.15, 0.62 - i * 0.41), -Z, X, 0.32, 0.19, 3)
	for x: float in [-0.11, 0.11]:
		E.puerta(c + Vector3(x, 0.0, 0.875), X, Z, 0.18, 0.25)
	T.caja("equipo", c + Vector3(-0.30, 0.27, 0.86), c + Vector3(0.30, 0.31, 1.06), Piezas.EQUIPO)
	_balaustrada(c + Vector3(-1.20, 0.30, 0.84), c + Vector3(1.20, 0.30, 0.84))
	_balaustrada(c + Vector3(1.20, 0.30, 0.84), c + Vector3(1.20, 0.30, -0.84))
	var e := Vector3(0.0, 0.036, 1.02) # estanque con chorros
	T.caja("cal", e + Vector3(-0.46, 0, -0.17), e + Vector3(0.46, 0.05, 0.17), Color(0.78, 0.77, 0.73))
	T.caja("vidrio", e + Vector3(-0.42, 0.045, -0.13), e + Vector3(0.42, 0.054, 0.13), Color(0.18, 0.40, 0.48))
	for i in 5:
		T.miembro("tela", e + Vector3(-0.32 + i * 0.16, 0.05, 0), e + Vector3(-0.32 + i * 0.16, 0.16 + 0.05 * (i % 2), 0), 0.012, 0.004, Color(0.82, 0.90, 0.94))
	for x: float in [-1.16, -0.98, 0.98, 1.16]:
		E.bandera(Vector3(x, 0.036, 0.70), 0.62)
	_ciruelo(Vector3(-1.10, 0.036, 1.18), 0.46)
	_ciruelo(Vector3(-0.72, 0.036, 1.26), 0.40)
	_bambu(Vector3(1.24, 0.036, 1.24), 0.46)
	P.coche(Vector3(0.80, 0.036, 1.18))
	E.farola(Vector3(-0.62, 0.036, 0.72))
	E.farola(Vector3(0.62, 0.036, 0.72))
	T.andamio(Vector3(-1.1, 0, 0.46), Vector3(1.1, 0, 0.46), Z * 0.14, 0.5)
