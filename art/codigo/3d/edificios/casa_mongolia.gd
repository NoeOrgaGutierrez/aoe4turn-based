extends RefCounted
## Casa de los mongoles en las seis edades: tiendas de pieles, yurta de fieltro pardo con su carro, yurta imperial, yurta sobre tarima con pabellón, casa encalada de recinto y casa con yurta en el patio.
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
	for e in range(1, 7):
		r["building/house_mongolia" + ("" if e == 1 else "_age%d" % e)] = {}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_cazadores", "_xiongnu", "_imperio", "_kanato", "_recinto", "_moderna"][E.edad - 1])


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


## Tendedero con tiras de carne o de queso.
func _secadero(a: Vector3, b: Vector3, c: Color) -> void:
	for q: Vector3 in [a, b]:
		T.viga(q + Vector3(-0.05, 0, 0.03), q + Vector3(0.02, 0.38, 0), 0.022, Piezas.TABLA)
		T.viga(q + Vector3(0.05, 0, -0.03), q + Vector3(-0.02, 0.38, 0), 0.022, Piezas.TABLA)
	T.viga(a + Y * 0.35, b + Y * 0.35, 0.018, Piezas.TABLA)
	for i in 7:
		var p := a.lerp(b, (i + 0.8) / 7.6) + Y * 0.35
		T.miembro("cuero", p, p - Y * T.rng.randf_range(0.11, 0.18), 0.018, 0.012, T.tono(c, 0.10))


## Tiendas cónicas de pieles, secadero de carne, trofeo de cuernos y hoguera.
func _cazadores() -> void:
	T.alto_muro = 0.30
	T.alto_techo = 1.2
	E.choza(Vector3(-0.18, 0, -0.22), 0.60, 1.28, 1.1)
	E.choza(Vector3(0.58, 0, -0.44), 0.34, 0.78, 1.1, false)
	T.parte("detalle")
	_secadero(Vector3(0.30, 0, 0.62), Vector3(0.78, 0, 0.36), Color(0.44, 0.14, 0.09))
	P.hoguera(Vector3(-0.06, 0, 0.72), 0.085)
	var t := Vector3(-0.66, 0, 0.60) # cuernos de íbice sobre un túmulo
	for i in 9:
		var a := i * 2.4
		T.bola("piedra", Transform3D(Basis(Y, a), t + Vector3(cos(a) * 0.08, 0.02 + 0.03 * (i % 3), sin(a) * 0.08)), Vector3(0.055, 0.040, 0.045), T.tono(Piezas.PIEDRA[i % 4], 0.08), 8)
	for s: float in [-1.0, 1.0]:
		var antes := t + Vector3(0.02 * s, 0.11, 0)
		for i in 5:
			var g := 0.5 * i
			var q := t + Vector3(s * (0.03 + 0.05 * i), 0.13 + 0.20 * sin(g), -0.02 * i)
			T.miembro("cal", antes, q, 0.022 - i * 0.003, 0.019 - i * 0.003, Color(0.60, 0.50, 0.36))
			antes = q
	P.lena(Vector3(-0.84, 0, 0.10), 3, 0.22)
	_matas([Vector2(-0.86, -0.60), Vector2(0.88, 0.0), Vector2(0.30, 0.90)])
	P.humo(Vector3(-0.18, 1.32, -0.22), 0.06)
	T.andamio(Vector3(-0.60, 0, 0.40), Vector3(0.30, 0, 0.40), Z * 0.12, 0.34)


## Yurta de fieltro pardo, carro con arcón, corral de ovejas y caldero.
func _xiongnu() -> void:
	T.alto_muro = 0.45
	T.alto_techo = 0.85
	E.ger(Vector3(-0.20, 0, -0.22), 0.60, 1.0, false, Color(0.58, 0.51, 0.41))
	T.parte("detalle")
	_carro(Vector3(0.66, 0, -0.30))
	for q: Array in [[Vector3(0.24, 0, 0.42), Vector3(0.86, 0, 0.42)], [Vector3(0.86, 0, 0.42), Vector3(0.86, 0, 0.88)], [Vector3(0.24, 0, 0.88), Vector3(0.86, 0, 0.88)]]:
		P.cerca(q[0], q[1], 0.17)
	E.oveja(Vector3(0.44, 0, 0.62), 0.4)
	E.oveja(Vector3(0.68, 0, 0.70), 2.6, Color(0.36, 0.27, 0.20))
	E.oveja(Vector3(0.62, 0, 0.54), 1.2)
	var c := Vector3(-0.42, 0, 0.72) # caldero de bronce sobre pie
	T.cilindro("oro", c, 0.05, 0.028, 0.06, Color(0.34, 0.26, 0.13), 10)
	T.torno("oro", Transform3D(Basis(), c + Y * 0.05), [[0.0, 0.04, 0.04], [0.06, 0.095, 0.095], [0.15, 0.105, 0.105]], Color(0.36, 0.28, 0.14), 14)
	T.cilindro("vidrio", c + Y * 0.201, 0.092, 0.092, 0.003, Color(0.36, 0.18, 0.09), 12)
	for s: float in [-0.09, 0.09]:
		T.caja("oro", c + Vector3(s - 0.012, 0.19, -0.03), c + Vector3(s + 0.012, 0.25, 0.03), Color(0.34, 0.26, 0.13))
	P.tinaja(Vector3(-0.72, 0, 0.56), 0.06, Color(0.42, 0.32, 0.22))
	E.saco(Vector3(-0.80, 0, 0.42), 0.06)
	_matas([Vector2(-0.86, -0.60), Vector2(-0.10, 0.90), Vector2(0.88, 0.10)])
	P.humo(Vector3(-0.20, 0.86, -0.22), 0.05)
	T.andamio(Vector3(-0.6, 0, 0.42), Vector3(0.3, 0, 0.42), Z * 0.12, 0.6)


## Yurta blanca del imperio con cenefas, yurta de la servidumbre, caballos atados y estandartes de crines.
func _imperio() -> void:
	T.alto_muro = 0.45
	T.alto_techo = 0.9
	E.ger(Vector3(-0.26, 0, -0.26), 0.58, 1.0)
	E.ger(Vector3(0.58, 0, -0.54), 0.32, 1.1, false, Color(0.80, 0.75, 0.66))
	T.parte("detalle")
	_sulde(Vector3(-0.54, 0, 0.56), 0.86)
	_sulde(Vector3(-0.80, 0, 0.40), 0.74, Color(0.12, 0.10, 0.09))
	for q: Vector3 in [Vector3(0.42, 0, 0.24), Vector3(0.90, 0, 0.24)]: # cuerda de atar caballos
		T.viga(q, q + Y * 0.46, 0.028, Piezas.TABLA)
	T.viga(Vector3(0.42, 0.43, 0.24), Vector3(0.90, 0.43, 0.24), 0.012, Color(0.60, 0.50, 0.34), "tela")
	_caballo(Vector3(0.56, 0, 0.52), 1.2, Color(0.42, 0.25, 0.13))
	_caballo(Vector3(0.84, 0, 0.56), 1.5, Color(0.70, 0.62, 0.50))
	T.caja("equipo", Vector3(-0.22, 0.004, 0.44), Vector3(0.08, 0.012, 0.86), Piezas.EQUIPO * 0.8) # alfombra
	T.caja("tela", Vector3(-0.19, 0.010, 0.48), Vector3(0.05, 0.016, 0.82), Color(0.76, 0.52, 0.16))
	T.caja("equipo", Vector3(-0.15, 0.014, 0.52), Vector3(0.01, 0.020, 0.78), Piezas.EQUIPO)
	P.tinaja(Vector3(0.14, 0, 0.44), 0.055, Color(0.42, 0.27, 0.16))
	_matas([Vector2(-0.88, 0.0), Vector2(-0.40, 0.88), Vector2(0.88, -0.14)])
	P.humo(Vector3(-0.26, 0.86, -0.26), 0.05)
	T.andamio(Vector3(-0.66, 0, 0.38), Vector3(0.24, 0, 0.38), Z * 0.12, 0.6)


## Yurta sobre tarima con barandilla pintada, junto a un pabellón de teja verde.
func _kanato() -> void:
	T.alto_muro = 0.6
	T.alto_techo = 1.3
	E.nave(Vector3(0.06, 0.06, -0.80), Vector3(0.74, 0.60, -0.30), X)
	E.zocalo(Vector3(0.02, 0, -0.84), Vector3(0.78, 0.4, -0.26), 0.08)
	T.parte("detalle")
	E.puerta(Vector3(0.52, 0.06, -0.285), X, Z, 0.18, 0.34)
	E.ventana(Vector3(0.24, 0.36, -0.285), X, Z, 0.15, 0.20)
	E.ventana(Vector3(0.755, 0.38, -0.55), -Z, X, 0.18, 0.20)
	var c := Vector3(-0.32, 0.12, 0.04)
	T.parte("cimiento")
	T.caja("madera", Vector3(-0.88, 0, -0.52), Vector3(0.24, 0.12, 0.62), Color(0.42, 0.27, 0.17))
	for i in 12:
		T.viga(Vector3(-0.86 + i * 0.099, 0.122, -0.52), Vector3(-0.86 + i * 0.099, 0.122, 0.62), 0.008, Color(0.24, 0.15, 0.09))
	E.ger(c, 0.46, 1.1)
	T.parte("detalle")
	for i in 11: # barandilla
		var x := -0.86 + i * 0.109
		if absf(x + 0.12) > 0.14:
			T.viga(Vector3(x, 0.12, 0.60), Vector3(x, 0.27, 0.60), 0.022, E.S.marco)
	T.viga(Vector3(-0.88, 0.27, 0.60), Vector3(-0.28, 0.27, 0.60), 0.024, E.S.friso)
	T.viga(Vector3(0.04, 0.27, 0.60), Vector3(0.24, 0.27, 0.60), 0.024, E.S.friso)
	for i in 5:
		T.viga(Vector3(0.22, 0.12, 0.58 - i * 0.16), Vector3(0.22, 0.27, 0.58 - i * 0.16), 0.022, E.S.marco)
	T.viga(Vector3(0.22, 0.27, 0.60), Vector3(0.22, 0.27, -0.10), 0.024, E.S.friso)
	for i in 2:
		T.caja("madera", Vector3(-0.26, 0, 0.62 + i * 0.07), Vector3(0.02, 0.09 - i * 0.045, 0.69 + i * 0.07), Color(0.42, 0.27, 0.17))
	_sulde(Vector3(0.44, 0, 0.44), 0.90)
	_caballo(Vector3(0.68, 0, 0.20), 1.3, Color(0.30, 0.18, 0.11))
	T.cilindro("oro", Vector3(0.62, 0, 0.72), 0.03, 0.03, 0.05, Color(0.44, 0.33, 0.15), 8) # incensario
	T.torno("oro", Transform3D(Basis(), Vector3(0.62, 0.05, 0.72)), [[0.0, 0.05, 0.05], [0.07, 0.085, 0.085], [0.11, 0.07, 0.07], [0.16, 0.05, 0.05], [0.21, 0.008, 0.008]], Color(0.50, 0.38, 0.17), 12)
	_matas([Vector2(-0.88, 0.80), Vector2(0.88, 0.50), Vector2(0.30, 0.88)])
	P.humo(Vector3(-0.32, 0.78, 0.04), 0.045)
	T.andamio(Vector3(-0.6, 0.1, 0.56), Vector3(0.2, 0.1, 0.56), Z * 0.14, 0.6)


## Casa encalada de franja granate y yurta azul dentro de un recinto de tablas con portón.
func _recinto() -> void:
	T.alto_muro = 0.66
	T.alto_techo = 1.1
	E.zocalo(Vector3(-0.80, 0, -0.80), Vector3(0.24, 0.4, -0.16), 0.08)
	E.nave(Vector3(-0.78, 0.06, -0.78), Vector3(0.22, 0.74, -0.18), X)
	T.parte("detalle")
	E.puerta(Vector3(-0.28, 0.06, -0.165), X, Z, 0.20, 0.38)
	for x: float in [-0.60, 0.04]:
		E.ventana(Vector3(x, 0.40, -0.165), X, Z, 0.15, 0.24)
	for z: float in [-0.34, -0.60]:
		E.ventana(Vector3(0.235, 0.40, z), -Z, X, 0.14, 0.24)
	T.torno("oro", Transform3D(Basis(), Vector3(-0.28, 0.83, -0.20)), [[0.0, 0.04, 0.04], [0.05, 0.05, 0.05], [0.10, 0.02, 0.02], [0.16, 0.004, 0.004]], E.ORO, 10)
	E.S.marco = Color(0.70, 0.26, 0.11)
	E.S.friso = Color(0.76, 0.52, 0.16)
	E.ger(Vector3(0.44, 0, 0.14), 0.40, 1.1)
	E.S.marco = Color(0.34, 0.12, 0.08)
	T.parte("muro")
	for q: Array in [[Vector3(-0.88, 0, 0.86), Vector3(-0.42, 0, 0.86)], [Vector3(0.0, 0, 0.86), Vector3(0.88, 0, 0.86)], [Vector3(0.88, 0, 0.86), Vector3(0.88, 0, -0.50)]]:
		var l := (q[1] as Vector3) - (q[0] as Vector3)
		var k := int(l.length() / 0.066)
		for i in k:
			T.viga(q[0] + l * (i + 0.5) / k, q[0] + l * (i + 0.5) / k + Y * T.rng.randf_range(0.22, 0.27), 0.060, T.tono(Color(0.46, 0.35, 0.24), 0.10), "madera", 0.020)
	for x: float in [-0.42, 0.0]: # portón pintado
		T.viga(Vector3(x, 0, 0.86), Vector3(x, 0.46, 0.86), 0.050, E.S.friso * 0.8)
	T.viga(Vector3(-0.50, 0.46, 0.86), Vector3(0.08, 0.46, 0.86), 0.06, E.S.marco)
	T.parte("techo")
	for s: float in [-1.0, 1.0]:
		T.faldon(Vector3(-0.52, 0.56, 0.86), X, (Z * s - Y * 0.7).normalized(), 0.62, 0.12, E.S.techo_c, 0.05, 0.045)
	T.parte("detalle")
	T.caja("equipo", Vector3(-0.39, 0.02, 0.85), Vector3(-0.22, 0.36, 0.87), Piezas.EQUIPO)
	T.caja("equipo", Vector3(-0.20, 0.02, 0.85), Vector3(-0.03, 0.36, 0.87), Piezas.EQUIPO * 0.88)
	for i in 5: # cintas de rezo
		T.bloque("tela", Transform3D(Basis(), Vector3(-0.70 + i * 0.10, 0.50 - 0.02 * sin(i * 0.8), 0.30)), Vector3(0.07, 0.10, 0.008), [Color(0.16, 0.34, 0.66), Color(0.92, 0.90, 0.84), Color(0.74, 0.16, 0.10), Color(0.20, 0.46, 0.20), Color(0.86, 0.66, 0.16)][i])
	T.viga(Vector3(-0.78, 0.56, 0.30), Vector3(-0.22, 0.56, 0.30), 0.010, Color(0.6, 0.5, 0.4), "tela")
	for x: float in [-0.78, -0.22]:
		T.viga(Vector3(x, 0, 0.30), Vector3(x, 0.58, 0.30), 0.022, Piezas.TABLA)
	_carro(Vector3(-0.62, 0, 0.52), false)
	P.lena(Vector3(0.10, 0, 0.66), 4, 0.22)
	_matas([Vector2(-0.88, 0.10), Vector2(0.72, 0.72)])
	P.humo(Vector3(0.44, 0.60, 0.14), 0.045)
	T.andamio(Vector3(-0.78, 0, -0.12), Vector3(0.22, 0, -0.12), Z * 0.14, 0.7)


## Casa de ladrillo con cubierta azul, yurta en el patio, placa solar, antena y motocicleta.
func _moderna() -> void:
	T.alto_muro = 0.75
	T.alto_techo = 1.2
	T.parte("cimiento")
	T.caja("tierra", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.02, 0.90), Color(0.60, 0.53, 0.40), 0.01)
	E.S.muro = "estuco"
	E.S.muro_c = [Color(0.80, 0.62, 0.42)]
	E.S.forma = "dos"
	E.S.pend = 0.85
	E.nave(Vector3(-0.78, 0.02, -0.76), Vector3(0.26, 0.66, -0.12), X)
	E.zocalo(Vector3(-0.80, 0.02, -0.78), Vector3(0.28, 0.4, -0.10), 0.09)
	T.parte("detalle")
	E.puerta(Vector3(-0.26, 0.02, -0.105), X, Z, 0.18, 0.36)
	for x: float in [-0.58, 0.06]:
		P.cristal(Vector3(x, 0.38, -0.11), X, Z, 0.22, 0.22, 2)
	P.cristal(Vector3(0.265, 0.38, -0.44), -Z, X, 0.24, 0.22, 2)
	T.caja("equipo", Vector3(-0.42, 0.44, -0.12), Vector3(-0.10, 0.47, 0.06), Piezas.EQUIPO)
	E.chimenea(Vector3(0.02, 0.80, -0.56), 0.30, 0.10, 1)
	E.S.marco = Color(0.74, 0.30, 0.12)
	E.S.friso = Color(0.16, 0.34, 0.62)
	E.ger(Vector3(0.44, 0.02, 0.22), 0.38, 1.1, true, Color(0.93, 0.92, 0.89))
	T.parte("detalle")
	T.bloque("vidrio", Transform3D(Basis(X, 0.7), Vector3(-0.66, 0.22, 0.30)), Vector3(0.28, 0.014, 0.20), Color(0.08, 0.14, 0.32)) # placa solar
	T.viga(Vector3(-0.66, 0.02, 0.26), Vector3(-0.66, 0.21, 0.29), 0.018, Color(0.60, 0.60, 0.60), "acero")
	var d := Vector3(-0.34, 0.02, 0.34) # antena parabólica
	T.viga(d, d + Y * 0.20, 0.014, Color(0.60, 0.60, 0.60), "acero")
	T.torno("cal", Transform3D(Basis(Vector3(1, 0, -1).normalized(), 0.9), d + Y * 0.22), [[0.0, 0.01, 0.01], [0.015, 0.06, 0.06], [0.045, 0.10, 0.10]], Color(0.90, 0.90, 0.90), 16)
	var m := Vector3(-0.10, 0.02, 0.62) # motocicleta
	for x: float in [-0.11, 0.11]:
		Maquinas.new(T, P, 6).rueda(m + Vector3(x, 0.055, 0), Z, 0.055)
	T.miembro("acero", m + Vector3(-0.09, 0.09, 0), m + Vector3(0.05, 0.13, 0), 0.026, 0.034, Color(0.66, 0.12, 0.09))
	T.viga(m + Vector3(0.11, 0.06, 0), m + Vector3(0.06, 0.20, 0), 0.014, Color(0.7, 0.7, 0.7), "acero")
	T.viga(m + Vector3(0.05, 0.20, -0.05), m + Vector3(0.05, 0.20, 0.05), 0.012, Color(0.1, 0.1, 0.1), "acero")
	T.caja("cuero", m + Vector3(-0.12, 0.13, -0.022), m + Vector3(0.0, 0.155, 0.022), Color(0.08, 0.08, 0.08))
	T.parte("muro")
	for q: Array in [[Vector3(-0.88, 0.02, 0.86), 13, X], [Vector3(0.12, 0.02, 0.86), 13, X], [Vector3(0.88, 0.02, 0.86), 18, -Z]]:
		for i in int(q[1]):
			if (q[2] as Vector3) == X and i * 0.066 > (0.50 if (q[0] as Vector3).x < 0 else 0.74):
				continue
			var p: Vector3 = q[0] + (q[2] as Vector3) * (0.03 + i * 0.066)
			T.viga(p, p + Y * 0.22, 0.058, T.tono(Color(0.22, 0.48, 0.40), 0.06), "madera", 0.018)
	E.bandera(Vector3(-0.80, 0.02, 0.0), 0.90)
	_matas([Vector2(-0.80, 0.66), Vector2(0.76, 0.70)])
	T.andamio(Vector3(-0.78, 0, -0.06), Vector3(0.26, 0, -0.06), Z * 0.14, 0.7)
