extends RefCounted
## Monumentos mongoles, uno por cada edad a la que dan paso: piedras de ciervo, palacio de Karakórum con su fuente de plata, monasterio de Erdene Zuu, palacio del Bogd Kan y memorial de Zaisan.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Maquinas := preload("res://art/codigo/3d/maquinas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
var T: Taller
var P: Piezas
var E: Estilo


func hojas() -> Dictionary:
	var r := {}
	for e in range(2, 7):
		r["building/monument_mongolia_age%d" % e] = {"tamano": Vector2i(192, 288), "ancla": Vector2i(96, 240)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_ciervos", "_karakorum", "_erdene", "_bogd", "_zaisan"][E.edad - 2])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)


func _caballo(p: Vector3, ang: float, c: Color) -> void:
	Maquinas.new(T, P, E.edad).caballo(p, ang, c)


## Estandarte de crines con aro dorado.
func _sulde(p: Vector3, alto: float, crin := Color(0.92, 0.90, 0.84)) -> void:
	T.viga(p, p + Y * alto, 0.022, Color(0.40, 0.20, 0.11))
	T.cilindro("oro", p + Y * (alto - 0.10), 0.050, 0.050, 0.018, E.ORO, 12)
	for i in 12:
		var a := TAU * i / 12
		var d := Vector3(cos(a), 0, sin(a))
		T.miembro("tela", p + d * 0.046 + Y * (alto - 0.095), p + d * 0.066 + Y * (alto - 0.27), 0.017, 0.007, T.tono(crin, 0.07))
	T.miembro("oro", p + Y * alto, p + Y * (alto + 0.10), 0.016, 0.003, E.ORO)


## Carro de dos ruedas; con `carga`, lleva un arcón cubierto de fieltro.
func _carro(p: Vector3, carga := true) -> void:
	for x: float in [-0.13, 0.13]:
		Maquinas.new(T, P, E.edad).rueda(p + Vector3(x, 0.12, 0), X, 0.12)
	T.viga(p + Vector3(-0.15, 0.12, 0), p + Vector3(0.15, 0.12, 0), 0.026, Piezas.TABLA)
	T.caja("madera", p + Vector3(-0.10, 0.14, -0.18), p + Vector3(0.10, 0.17, 0.18), Piezas.TABLA * 1.3)
	for x: float in [-0.08, 0.08]:
		T.viga(p + Vector3(x, 0.15, 0.16), p + Vector3(x, 0.03, 0.46), 0.022, Piezas.TABLA)
	if carga:
		T.caja("madera", p + Vector3(-0.09, 0.17, -0.15), p + Vector3(0.09, 0.27, 0.13), E.S.marco)
		T.bloque("equipo", Transform3D(Basis(), p + Vector3(0, 0.28, -0.01)), Vector3(0.20, 0.03, 0.30), Piezas.EQUIPO, 0.01)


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


## Estupa blanca con paño del jugador y aguja dorada.
func _estupa(p: Vector3, k: float) -> void:
	T.parte("muro")
	var c := Color(0.92, 0.90, 0.85)
	for i in 3:
		var r := (0.24 - i * 0.045) * k
		T.caja("cal", p + Vector3(-r, i * 0.09 * k, -r), p + Vector3(r, (i + 1) * 0.09 * k, r), c)
	T.torno("cal", Transform3D(Basis(), p + Y * 0.27 * k), [[0.0, 0.10 * k, 0.10 * k], [0.10 * k, 0.15 * k, 0.15 * k], [0.18 * k, 0.13 * k, 0.13 * k], [0.24 * k, 0.05 * k, 0.05 * k]], c, 16)
	T.torno("oro", Transform3D(Basis(), p + Y * 0.50 * k), [[0.0, 0.05 * k, 0.05 * k], [0.20 * k, 0.018 * k, 0.018 * k], [0.21 * k, 0.05 * k, 0.05 * k], [0.23 * k, 0.012 * k, 0.012 * k], [0.30 * k, 0.004, 0.004]], E.ORO, 10)
	T.parte("detalle")
	E.placa("equipo", p + Vector3(0, 0.36, 0.145) * k, X, Z, 0.10 * k, 0.11 * k, 0.012, Piezas.EQUIPO)


## Piedras de ciervo: estelas talladas en fila, gran túmulo con cerco cuadrado, círculos de ofrendas y caballos.
func _ciervos() -> void:
	T.alto_muro = 0.8
	T.alto_techo = 1.7
	T.parte("cimiento")
	T.cilindro("tierra", Vector3.ZERO, 1.42, 1.38, 0.05, Color(0.44, 0.42, 0.22), 36)
	for i in 150: # túmulo
		var a := i * 2.4
		var r := 0.056 * sqrt(i)
		T.bola("piedra", Transform3D(Basis(Y, a), Vector3(-0.42 + cos(a) * r, 0.05 + 0.34 * (1.0 - pow(r / 0.70, 2.0)), -0.52 + sin(a) * r)), Vector3(0.085, 0.060, 0.070), T.tono(Piezas.PIEDRA[i % 4], 0.10), 8)
	for i in 44: # cerco cuadrado
		var k := i % 11
		var l := -0.88 + k * 0.176
		var q: Vector2 = [Vector2(l, 0.88), Vector2(0.88, -l), Vector2(-l, -0.88), Vector2(-0.88, l)][i / 11]
		T.bola("piedra", Transform3D(Basis(Y, i), Vector3(-0.42 + q.x, 0.08, -0.52 + q.y)), Vector3(0.080, 0.055, 0.060), T.tono(Piezas.PIEDRA[i % 4], 0.10), 8)
	T.parte("muro")
	var col := [Color(0.62, 0.50, 0.42), Color(0.58, 0.55, 0.50), Color(0.66, 0.53, 0.43)]
	for q: Array in [[Vector3(-0.62, 0.04, 0.70), 1.10, 0], [Vector3(-0.16, 0.04, 0.78), 1.45, 1], [Vector3(0.30, 0.04, 0.74), 1.25, 2], [Vector3(0.74, 0.04, 0.60), 0.95, 0], [Vector3(0.98, 0.04, 0.16), 1.30, 1], [Vector3(1.04, 0.04, -0.34), 1.0, 2]]:
		_estela(q[0], q[1], col[q[2]])
	T.parte("detalle")
	for i in 5: # círculos de ofrendas
		var c := Vector3(-1.02 + i * 0.30, 0.05, 1.10 - 0.02 * i * i)
		for k in 7:
			var a := TAU * k / 7
			T.bola("piedra", Transform3D(Basis(Y, a), c + Vector3(cos(a), 0, sin(a)) * 0.075), Vector3(0.032, 0.024, 0.026), T.tono(Piezas.PIEDRA[k % 4], 0.10), 6)
	_caballo(Vector3(0.86, 0.04, 0.98), 0.4, Color(0.42, 0.25, 0.13))
	for q: Vector3 in [Vector3(-1.14, 0.04, 0.34), Vector3(0.62, 0.04, -1.08)]:
		E.bandera(q, 1.15)
	P.hoguera(Vector3(0.44, 0.05, 1.14), 0.09)
	_matas([Vector2(-1.22, 0.70), Vector2(1.22, 0.62), Vector2(0.60, -0.70), Vector2(0.10, 1.28)])
	T.andamio(Vector3(-0.7, 0, 0.90), Vector3(0.5, 0, 0.90), Z * 0.12, 1.1)


## Estela de granito con collar, ciervos de astas largas y cinturón con los colores del jugador.
func _estela(p: Vector3, h: float, c: Color) -> void:
	T.caja("piedra", p + Vector3(-0.115, 0, -0.085), p + Vector3(0.115, h, 0.085), c, 0.016)
	T.bloque("piedra", Transform3D(Basis(Z, 0.35), p + Vector3(0.0, h, 0)), Vector3(0.19, 0.12, 0.16), c * 1.05, 0.02)
	var n := Color(0.27, 0.19, 0.15)
	for g: Array in [[p + Vector3(0, 0, 0.092), X, Z, 0.23], [p + Vector3(0.122, 0, 0), -Z, X, 0.17]]:
		var o: Vector3 = g[0]
		E.placa("equipo", o + Y * h * 0.22, g[1], g[2], g[3], 0.075, 0.012, Piezas.EQUIPO)
		E.placa("equipo", o + Y * h * 0.86, g[1], g[2], g[3], 0.040, 0.012, Piezas.EQUIPO)
		for i in int((h * 0.52) / 0.15): # ciervos: cuerpo inclinado, hocico y astas
			var q := o + Y * (h * 0.33 + i * 0.15)
			var u: Vector3 = g[1]
			T.viga(q - u * 0.055, q + u * 0.035 + Y * 0.055, 0.030, n, "piedra", 0.010)
			T.viga(q + u * 0.030 + Y * 0.05, q + u * 0.070 + Y * 0.085, 0.016, n, "piedra", 0.010)
			T.viga(q + u * 0.030 + Y * 0.065, q - u * 0.070 + Y * 0.095, 0.015, n, "piedra", 0.010)


## Palacio de Karakórum: salón de tres cuerpos sobre terraza, galerías, torres y árbol de plata del que manan bebidas.
func _karakorum() -> void:
	T.alto_muro = 1.4
	T.alto_techo = 2.7
	E.S = Estilo.ESTILOS.mongolia[3].duplicate()
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.68, 0.61, 0.49))
	T.caja("piedra", Vector3(-1.28, 0.03, -1.30), Vector3(0.94, 0.30, 0.42), Color(0.68, 0.65, 0.58))
	E.zocalo(Vector3(-1.28, 0.03, -1.30), Vector3(0.94, 0.4, 0.42), 0.24, [Color(0.70, 0.67, 0.60), Color(0.64, 0.61, 0.54), Color(0.74, 0.71, 0.64), Color(0.67, 0.64, 0.57)])
	_balaustrada(Vector3(-1.26, 0.30, 0.40), Vector3(0.92, 0.30, 0.40), Vector2(-0.46, 0.12))
	_balaustrada(Vector3(0.92, 0.30, 0.40), Vector3(0.92, 0.30, -1.28))
	_gradas(Vector3(-0.17, 0.30, 0.42), 0.54, 0.27, Color(0.74, 0.71, 0.64), 5, 0.055)
	E.nave(Vector3(-1.08, 0.30, -1.14), Vector3(0.74, 0.86, 0.12), X, 0.44)
	T.parte("muro")
	E.cuerpo(Vector3(-0.78, 1.04, -0.90), Vector3(0.44, 1.42, -0.12))
	E.cubierta(Vector3(-0.78, 1.42, -0.90), Vector3(0.44, 1.42, -0.12), X, 0.34)
	T.parte("muro")
	E.cuerpo(Vector3(-0.50, 1.62, -0.74), Vector3(0.16, 1.92, -0.28))
	E.cubierta(Vector3(-0.50, 1.92, -0.74), Vector3(0.16, 1.92, -0.28), X, 0.36, true)
	T.parte("detalle")
	for i in 7:
		var x := -0.91 + i * 0.247
		if i == 3:
			E.puerta(Vector3(x, 0.30, 0.135), X, Z, 0.24, 0.44)
		else:
			E.ventana(Vector3(x, 0.58, 0.135), X, Z, 0.17, 0.32)
	for i in 5:
		E.ventana(Vector3(-0.61 + i * 0.22, 1.23, -0.105), X, Z, 0.15, 0.20)
	for i in 3:
		E.ventana(Vector3(-0.37 + i * 0.20, 1.78, -0.265), X, Z, 0.13, 0.17)
		E.ventana(Vector3(0.755, 0.58, -0.16 - i * 0.34), -Z, X, 0.18, 0.32)
	for z: float in [-0.32, -0.62]:
		E.ventana(Vector3(0.455, 1.23, z), -Z, X, 0.16, 0.20)
	E.ventana(Vector3(0.175, 1.78, -0.51), -Z, X, 0.16, 0.17)
	for x: float in [-1.02, 0.68]:
		E.tapiz(Vector3(x, 0.80, 0.17), X, Z, 0.12, 0.42)
	# árbol de plata
	var c := Vector3(0.02, 0.03, 1.02)
	var plata := Color(0.80, 0.82, 0.84)
	T.cilindro("piedra", c, 0.34, 0.32, 0.08, Color(0.72, 0.70, 0.64), 20)
	T.cilindro("vidrio", c + Y * 0.081, 0.27, 0.27, 0.004, Color(0.70, 0.60, 0.36), 20)
	T.miembro("acero", c + Y * 0.08, c + Y * 0.58, 0.040, 0.026, plata)
	for i in 8:
		var a := TAU * i / 8
		var d := Vector3(cos(a), 0, sin(a))
		var q := c + Y * (0.48 + 0.08 * (i % 2))
		T.miembro("acero", q, q + d * 0.16 + Y * 0.12, 0.016, 0.010, plata)
		T.miembro("acero", q + d * 0.16 + Y * 0.12, q + d * 0.25 + Y * 0.04, 0.010, 0.008, plata)
		for k in 3:
			T.bola("acero", Transform3D(Basis(Y, a + k), q + d * (0.10 + k * 0.07) + Y * (0.12 - 0.03 * k)), Vector3(0.036, 0.020, 0.026), T.tono(plata, 0.06), 6)
		if i % 2 == 0:
			T.miembro("vidrio", q + d * 0.25 + Y * 0.04, c + d * 0.25 + Y * 0.09, 0.008, 0.008, Color(0.86, 0.80, 0.62))
	T.bola("oro", Transform3D(Basis(), c + Y * 0.70), Vector3(0.040, 0.050, 0.040), E.ORO, 9) # ángel con trompeta
	T.miembro("oro", c + Y * 0.58, c + Y * 0.68, 0.050, 0.030, E.ORO)
	for s: float in [-1.0, 1.0]:
		T.miembro("oro", c + Vector3(0.02 * s, 0.67, -0.01), c + Vector3(0.12 * s, 0.76, -0.04), 0.030, 0.008, E.ORO)
	T.miembro("oro", c + Vector3(0, 0.70, 0.03), c + Vector3(0.03, 0.74, 0.16), 0.008, 0.022, E.ORO)
	E.S = Estilo.ESTILOS.mongolia[2].duplicate()
	E.ger(Vector3(-1.02, 0.03, 0.94), 0.34, 0.9)
	E.ger(Vector3(1.10, 0.03, 0.80), 0.28, 1.0)
	for x: float in [-0.52, 0.52]:
		_sulde(Vector3(x, 0.03, 0.74), 1.0)
	E.bandera(Vector3(1.16, 0.03, -0.24), 1.3)
	E.bandera(Vector3(1.16, 0.03, -1.10), 1.3)
	_caballo(Vector3(0.66, 0.03, 1.18), 0.5, Color(0.86, 0.83, 0.77))
	_matas([Vector2(-0.56, 1.28), Vector2(1.26, 0.34), Vector2(1.24, 1.26)])
	T.andamio(Vector3(-1.08, 0.2, 0.2), Vector3(0.74, 0.2, 0.2), Z * 0.18, 1.3)


## Erdene Zuu: templo de tres cuerpos con teja verde, muralla blanca coronada de estupas y portada.
func _erdene() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.4
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.60, 0.56, 0.42))
	T.caja("piedra", Vector3(-0.96, 0.03, -0.98), Vector3(0.62, 0.20, 0.30), Color(0.62, 0.60, 0.54))
	E.nave(Vector3(-0.80, 0.20, -0.84), Vector3(0.46, 0.74, 0.12), X, 0.46)
	T.parte("muro")
	E.cuerpo(Vector3(-0.54, 0.92, -0.64), Vector3(0.20, 1.26, -0.08))
	E.cubierta(Vector3(-0.54, 1.26, -0.64), Vector3(0.20, 1.26, -0.08), X, 0.40, true)
	T.parte("detalle")
	E.puerta(Vector3(-0.17, 0.20, 0.135), X, Z, 0.24, 0.40)
	for x: float in [-0.62, -0.42, 0.08, 0.28]:
		E.ventana(Vector3(x, 0.46, 0.135), X, Z, 0.15, 0.28)
	for z: float in [-0.12, -0.38, -0.64]:
		E.ventana(Vector3(0.475, 0.46, z), -Z, X, 0.16, 0.28)
	for x: float in [-0.38, -0.17, 0.04]:
		E.ventana(Vector3(x, 1.09, -0.065), X, Z, 0.14, 0.19)
	E.ventana(Vector3(0.215, 1.09, -0.36), -Z, X, 0.18, 0.19)
	T.torno("oro", Transform3D(Basis(X, PI / 2), Vector3(-0.17, 0.80, 0.24)), [[-0.01, 0.065, 0.065], [0.01, 0.065, 0.065]], E.ORO, 14)
	_gradas(Vector3(-0.17, 0.20, 0.30), 0.42, 0.17, Color(0.72, 0.70, 0.64), 4, 0.05)
	# muralla con estupas
	T.parte("muro")
	var blanco := Color(0.92, 0.90, 0.85)
	for q: Array in [[Vector3(-1.40, 0.03, 1.12), Vector3(-0.50, 0.36, 1.26)], [Vector3(0.16, 0.03, 1.12), Vector3(1.26, 0.36, 1.26)], [Vector3(1.12, 0.03, -1.40), Vector3(1.26, 0.36, 1.26)], [Vector3(-1.40, 0.03, -1.40), Vector3(-1.26, 0.36, 1.26)], [Vector3(-1.40, 0.03, -1.40), Vector3(1.26, 0.36, -1.26)]]:
		T.caja("cal", q[0], q[1], blanco * 0.97)
		T.caja("paja", Vector3(q[0].x - 0.012, 0.30, q[0].z - 0.012), Vector3(q[1].x + 0.012, 0.345, q[1].z + 0.012), Color(0.46, 0.13, 0.09))
		T.caja("cal", Vector3(q[0].x - 0.02, 0.345, q[0].z - 0.02), Vector3(q[1].x + 0.02, 0.38, q[1].z + 0.02), blanco)
	for x: float in [-1.33, -0.96, -0.60, 0.28, 0.74]:
		_estupa(Vector3(x, 0.36, 1.19), 0.62)
	for i in 6:
		_estupa(Vector3(1.19, 0.36, 1.19 - i * 0.505), 0.62)
	for i in 4:
		_estupa(Vector3(-1.33, 0.36, 0.60 - i * 0.60), 0.62)
	for i in 4:
		_estupa(Vector3(-0.80 + i * 0.50, 0.36, -1.33), 0.62)
	# portada
	T.parte("muro")
	T.caja("cal", Vector3(-0.48, 0.03, 1.02), Vector3(0.14, 0.60, 1.30), blanco)
	E.cubierta(Vector3(-0.44, 0.60, 1.04), Vector3(0.10, 0.60, 1.28), X, 0.24)
	T.parte("detalle")
	T.caja("madera", Vector3(-0.32, 0.03, 1.29), Vector3(-0.02, 0.46, 1.32), E.S.marco)
	E.puerta(Vector3(-0.17, 0.03, 1.32), X, Z, 0.24, 0.38)
	_estupa(Vector3(0.80, 0.03, 0.62), 1.05)
	for i in 4: # incensario y cintas
		T.torno("oro", Transform3D(Basis(), Vector3(-0.17, 0.03 + i * 0.09, 0.76)), [[0.0, 0.07 - i * 0.012, 0.07 - i * 0.012], [0.06, 0.09 - i * 0.016, 0.09 - i * 0.016], [0.09, 0.03, 0.03]], Color(0.50, 0.38, 0.17), 12)
	E.bandera(Vector3(-0.62, 0.03, 0.62), 1.0)
	E.bandera(Vector3(0.32, 0.03, 0.62), 1.0)
	E.arbol(Vector3(-1.04, 0.03, 0.44), 0.46)
	E.arbol(Vector3(0.84, 0.03, -0.90), 0.50)
	P.humo(Vector3(-0.17, 0.46, 0.76), 0.05)
	T.andamio(Vector3(-0.8, 0.1, 0.18), Vector3(0.46, 0.1, 0.18), Z * 0.14, 1.1)


## Palacio del Bogd Kan: arco de paz de tres vanos sin clavos, templo de verano y palacio blanco de invierno.
func _bogd() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.3
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.66, 0.62, 0.52))
	T.caja("piedra", Vector3(-0.52, 0.03, -0.50), Vector3(0.16, 0.036, 1.42), Color(0.70, 0.67, 0.60))
	# palacio de invierno, blanco y de dos plantas
	E.S.muro = "estuco"
	E.S.muro_c = [Color(0.93, 0.92, 0.88)]
	E.S.forma = "cuatro"
	E.S.techo = "chapa"
	E.S.techo_c = [Color(0.14, 0.42, 0.34), Color(0.17, 0.46, 0.37)]
	E.S.pend = 0.5
	E.zocalo(Vector3(0.36, 0.03, -1.26), Vector3(1.30, 0.4, 0.14), 0.10)
	E.nave(Vector3(0.38, 0.08, -1.24), Vector3(1.28, 1.02, 0.12), Z)
	T.parte("detalle")
	T.caja("cal", Vector3(0.36, 0.53, -1.26), Vector3(1.31, 0.57, 0.15), Color(0.16, 0.40, 0.33))
	for y: float in [0.31, 0.78]:
		for x: float in [0.56, 1.10]:
			P.ventana(Vector3(x, y, 0.13), X, Z, 0.15, 0.25, 2)
		for i in 4:
			P.ventana(Vector3(1.29, y, -0.10 - i * 0.32), -Z, X, 0.16, 0.25, 2)
	P.ventana(Vector3(0.83, 0.78, 0.13), X, Z, 0.15, 0.25, 2)
	E.puerta(Vector3(0.83, 0.08, 0.135), X, Z, 0.20, 0.36)
	E.chimenea(Vector3(1.0, 1.14, -0.78), 0.32, 0.13, 1)
	E.bandera(Vector3(0.83, 1.24, -0.20), 0.60)
	# templo de verano
	E.S = Estilo.ESTILOS.mongolia[3].duplicate()
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.26, 0.03, -1.26), Vector3(0.14, 0.18, -0.24), Color(0.62, 0.60, 0.54))
	E.nave(Vector3(-1.10, 0.18, -1.14), Vector3(0.0, 0.64, -0.40), X, 0.55)
	T.parte("muro")
	E.cuerpo(Vector3(-0.86, 0.84, -0.96), Vector3(-0.24, 1.14, -0.54))
	E.cubierta(Vector3(-0.86, 1.14, -0.96), Vector3(-0.24, 1.14, -0.54), X, 0.34, true)
	T.parte("detalle")
	E.puerta(Vector3(-0.55, 0.18, -0.385), X, Z, 0.22, 0.38)
	for x: float in [-0.94, -0.76, -0.34, -0.16]:
		E.ventana(Vector3(x, 0.43, -0.385), X, Z, 0.13, 0.26)
	for x: float in [-0.70, -0.40]:
		E.ventana(Vector3(x, 1.0, -0.525), X, Z, 0.14, 0.16)
	# arco de paz
	E.S.techo_c = [Color(0.12, 0.33, 0.28), Color(0.10, 0.29, 0.25), Color(0.22, 0.48, 0.40)]
	T.parte("muro")
	for q: Array in [[-0.90, 0.62], [-0.50, 0.86], [0.10, 0.86], [0.50, 0.62]]:
		T.viga(Vector3(q[0], 0.03, 0.72), Vector3(q[0], q[1], 0.72), 0.062, E.S.marco)
		T.viga(Vector3(q[0], 0.03, 0.88), Vector3(q[0], q[1], 0.88), 0.062, E.S.marco)
		T.caja("piedra", Vector3(q[0] - 0.05, 0.03, 0.66), Vector3(q[0] + 0.05, 0.13, 0.94), Color(0.66, 0.64, 0.58))
	for q: Array in [[-0.94, -0.46, 0.50], [-0.54, 0.14, 0.72], [0.06, 0.54, 0.50]]:
		T.caja("oro", Vector3(q[0], q[2], 0.70), Vector3(q[1], q[2] + 0.06, 0.90), Color(0.18, 0.40, 0.50))
		T.caja("equipo", Vector3(q[0] + 0.03, q[2] + 0.06, 0.74), Vector3(q[1] - 0.03, q[2] + 0.15, 0.89), Piezas.EQUIPO)
		for i in int((float(q[1]) - float(q[0])) / 0.075):
			T.caja("oro", Vector3(float(q[0]) + 0.02 + i * 0.075, q[2] + 0.02, 0.90), Vector3(float(q[0]) + 0.05 + i * 0.075, q[2] + 0.05, 0.91), E.ORO)
	E.cubierta(Vector3(-0.94, 0.65, 0.68), Vector3(-0.50, 0.65, 0.92), X, 0.18)
	E.cubierta(Vector3(0.10, 0.65, 0.68), Vector3(0.54, 0.65, 0.92), X, 0.18)
	E.cubierta(Vector3(-0.56, 0.87, 0.64), Vector3(0.16, 0.87, 0.96), X, 0.26, true)
	T.parte("detalle")
	E.S.marco = Color(0.70, 0.26, 0.11)
	E.ger(Vector3(1.02, 0.03, 0.84), 0.32, 1.0)
	T.parte("detalle")
	for q: Vector3 in [Vector3(-1.16, 0.03, 0.40), Vector3(0.24, 0.03, 0.34)]:
		_sulde(q, 0.96)
	for x: float in [-0.80, 0.40]: # leones de piedra
		var p := Vector3(x, 0.03, 1.16)
		T.caja("piedra", p + Vector3(-0.07, 0, -0.07), p + Vector3(0.07, 0.10, 0.07), Color(0.64, 0.62, 0.57))
		T.bola("piedra", Transform3D(Basis(), p + Y * 0.17), Vector3(0.055, 0.075, 0.060), Color(0.72, 0.70, 0.64), 9)
		T.bola("piedra", Transform3D(Basis(), p + Vector3(0, 0.27, 0.03)), Vector3(0.050, 0.050, 0.050), Color(0.72, 0.70, 0.64), 9)
	E.arbol(Vector3(-1.18, 0.03, -0.02), 0.50)
	E.arbol(Vector3(-1.16, 0.03, 1.14), 0.46)
	T.andamio(Vector3(-0.9, 0, 0.94), Vector3(0.5, 0, 0.94), Z * 0.14, 0.9)


## Memorial de Zaisan: cerro con escalinata, anillo de hormigón pintado sobre pilares, llama y gran pilón con bandera.
func _zaisan() -> void:
	T.alto_muro = 1.7
	T.alto_techo = 2.7
	var gris := Color(0.80, 0.78, 0.74)
	T.parte("cimiento")
	T.torno("hoja", Transform3D(Basis(), Vector3(0, 0, 0)), [[0.0, 1.40, 1.40], [0.20, 1.26, 1.26], [0.52, 1.06, 1.06], [0.70, 0.96, 0.96], [0.72, 0.01, 0.01]], Color(0.42, 0.44, 0.22), 30, 0.03)
	for i in 26:
		var a := i * 2.4
		var r := 1.06 + 0.22 * fposmod(i * 0.37, 1.0)
		T.penasco(Vector3(cos(a) * r, 0.70 - (r - 0.96) * 1.7, sin(a) * r), Vector3(0.09, 0.07, 0.08), T.tono(Color(0.50, 0.47, 0.42), 0.10))
	T.cilindro("piedra", Vector3(0, 0.68, 0), 0.98, 0.98, 0.06, Color(0.70, 0.67, 0.62), 34)
	for i in 14: # escalinata
		T.caja("cal", Vector3(-0.20, 0, 0.88 + i * 0.038), Vector3(0.20, 0.77 - i * 0.052, 0.92 + i * 0.038), T.tono(Color(0.78, 0.76, 0.71), 0.03))
	for s: float in [-0.22, 0.22]:
		T.caja("equipo", Vector3(s - 0.022, 0.0, 1.37), Vector3(s + 0.022, 0.10, 1.41), Piezas.EQUIPO)
	T.parte("muro")
	var y := 1.26
	for i in 10: # pilares
		var a := TAU * i / 10 + 0.31
		var p := Vector3(cos(a) * 0.80, 0.74, sin(a) * 0.80)
		T.viga(p, p + Y * (y - 0.74), 0.075, gris, "cal")
	var n := 44
	for i in n: # anillo: por dentro, mosaico de colores; por fuera, hormigón
		var a := TAU * (i + 0.5) / n
		var d := Vector3(cos(a), 0, sin(a))
		var u := Vector3(d.z, 0, -d.x)
		var b := Basis(u, Y, d)
		var w := TAU * 0.86 / n * 1.06
		T.bloque("cal", Transform3D(b, d * 0.86 + Y * (y + 0.15)), Vector3(w, 0.32, 0.05), gris)
		T.bloque("equipo", Transform3D(b, d * 0.888 + Y * (y + 0.27)), Vector3(w, 0.055, 0.016), Piezas.EQUIPO)
		var m: Color = [Color(0.80, 0.24, 0.14), Color(0.88, 0.62, 0.18), Color(0.18, 0.44, 0.62), Color(0.84, 0.76, 0.60), Color(0.24, 0.52, 0.36)][(i * 7 / 3) % 5]
		T.bloque("cal", Transform3D(b, d * 0.830 + Y * (y + 0.17)), Vector3(w, 0.20, 0.014), m)
		T.bloque("cal", Transform3D(b, d * 0.820 + Y * (y + 0.15 + 0.04 * sin(i * 1.9))), Vector3(w * 0.4, 0.13, 0.014), Color(0.86, 0.68, 0.50) if i % 2 else Color(0.40, 0.20, 0.14))
	var t := Vector3(-0.34, 0.74, -0.34) # pilón con soldado
	T.bloque("cal", Transform3D(Basis(Y, PI / 4), t + Y * 0.72), Vector3(0.30, 1.44, 0.14), gris)
	T.bloque("cal", Transform3D(Basis(Y, PI / 4), t + Y * 0.80 + Vector3(0.10, 0, 0.10)), Vector3(0.15, 1.60, 0.10), gris * 0.92)
	T.parte("detalle")
	T.torno("equipo", Transform3D(Basis(Vector3(1, 0, -1).normalized(), PI / 2), t + Vector3(0.13, 1.28, 0.13)), [[0.0, 0.10, 0.10], [0.06, 0.09, 0.09], [0.065, 0.01, 0.01]], Piezas.EQUIPO, 18)
	T.viga(t + Y * 1.44, t + Y * 1.86, 0.018, Color(0.80, 0.80, 0.80), "acero")
	E.bandera(t + Y * 1.40, 0.62)
	T.cilindro("piedra", Vector3(0.16, 0.74, 0.16), 0.20, 0.17, 0.10, Color(0.40, 0.36, 0.34), 16)
	P.hoguera(Vector3(0.16, 0.84, 0.16), 0.08)
	P.coche(Vector3(0.76, 0.02, 1.16))
	E.arbol(Vector3(-0.96, 0.12, 0.92), 0.42, Color(0.16, 0.34, 0.14))
	E.arbol(Vector3(-1.20, 0.08, 0.50), 0.38, Color(0.16, 0.34, 0.14))
	E.arbol(Vector3(1.18, 0.10, -0.50), 0.42, Color(0.16, 0.34, 0.14))
	T.andamio(Vector3(-0.5, 0.7, 0.72), Vector3(0.5, 0.7, 0.72), Z * 0.14, 0.9)
