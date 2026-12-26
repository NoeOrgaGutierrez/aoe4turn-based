extends RefCounted
## Casa de los otomanos en las seis edades: casas cúbicas de adobe, casa hitita de entramado, casa selyúcida de cúpula, casa otomana de voladizos, mansión de madera junto al agua y bloque de viviendas.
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
		r["building/house_otomanos" + ("" if e == 1 else "_age%d" % e)] = {}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_adobe", "_hitita", "_selyucida", "_konak", "_yali", "_bloque"][E.edad - 1])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)


## Olivo de copa plateada y tronco retorcido.
func _olivo(p: Vector3, alto: float) -> void:
	T.miembro("madera", p, p + Vector3(0.03, alto * 0.45, 0), 0.040, 0.028, Color(0.36, 0.30, 0.23))
	for i in 5:
		var a := i * 2.3
		T.mata(p + Vector3(cos(a) * alto * 0.20, alto * (0.62 + 0.06 * i), sin(a) * alto * 0.20), alto * 0.20, T.tono(Color(0.42, 0.48, 0.30), 0.10), 40)


## Alfombra tendida o extendida, con cenefa.
func _alfombra(c: Vector3, u: Vector3, n: Vector3, w: float, h: float) -> void:
	if n == Y: # en el suelo
		n = Z
		var capas := [[1.0, 1.0, Piezas.EQUIPO * 0.85], [0.78, 0.80, Color(0.76, 0.22, 0.12)], [0.50, 0.54, Color(0.90, 0.78, 0.52)], [0.24, 0.26, Piezas.EQUIPO]]
		for i in 4:
			var m := Vector3(w * float(capas[i][0]) / 2.0, 0, h * float(capas[i][1]) / 2.0)
			T.caja("tela" if i in [1, 2] else "equipo", c - m, c + m + Y * (0.008 + 0.006 * i), capas[i][2])
		return
	E.placa("equipo", c, u, n, w, h, 0.012, Piezas.EQUIPO * 0.85)
	E.placa("tela", c, u, n, w * 0.78, h * 0.80, 0.018, Color(0.76, 0.22, 0.12))
	E.placa("tela", c, u, n, w * 0.50, h * 0.54, 0.024, Color(0.90, 0.78, 0.52))
	E.placa("equipo", c, u, n, w * 0.24, h * 0.26, 0.030, Piezas.EQUIPO)


## Casas cúbicas de adobe apiñadas, con entrada por la azotea, horno, bucráneo y parcela de trigo.
func _adobe() -> void:
	T.alto_muro = 0.62
	T.alto_techo = 0.95
	E.cubo(Vector3(-0.32, 0, -0.34), 0.64, 1.18, 1.2)
	E.cubo(Vector3(0.52, 0, -0.46), 0.40, 0.86, 1.2, false)
	T.parte("detalle")
	var b := Vector3(-0.46, 0.50, 0.16) # bucráneo sobre la fachada
	T.bola("cal", Transform3D(Basis(), b), Vector3(0.045, 0.060, 0.030), Color(0.86, 0.80, 0.68), 9)
	for s: float in [-1.0, 1.0]:
		T.miembro("cal", b + Vector3(0.035 * s, 0.03, 0), b + Vector3(0.12 * s, 0.05, 0.01), 0.018, 0.013, Color(0.80, 0.72, 0.56))
		T.miembro("cal", b + Vector3(0.12 * s, 0.05, 0.01), b + Vector3(0.14 * s, 0.12, 0.02), 0.013, 0.004, Color(0.80, 0.72, 0.56))
	var h := Vector3(-0.62, 0, 0.62) # horno de barro
	T.torno("cal", Transform3D(Basis(), h), [[0.0, 0.16, 0.16], [0.09, 0.155, 0.155], [0.17, 0.10, 0.10], [0.20, 0.03, 0.03]], Color(0.66, 0.50, 0.35), 16)
	E.placa("luz", h + Vector3(0.02, 0.07, 0.155), X, Z, 0.10, 0.09, 0.02, Color(1.0, 0.45, 0.10))
	T.caja("tierra", Vector3(0.20, 0, 0.36), Vector3(0.86, 0.02, 0.86), Color(0.46, 0.33, 0.20), 0.01)
	for i in 7:
		for j in 5:
			T.mata(Vector3(0.26 + i * 0.09, 0.02, 0.42 + j * 0.095), 0.055, T.tono(Color(0.80, 0.66, 0.26), 0.10), 14)
	P.tinaja(Vector3(-0.20, 0, 0.44), 0.065, Color(0.60, 0.34, 0.21))
	P.tinaja(Vector3(-0.08, 0, 0.56), 0.050, Color(0.60, 0.34, 0.21))
	P.lena(Vector3(-0.84, 0, 0.36), 3, 0.20)
	E.oveja(Vector3(-0.16, 0, 0.80), 0.3, Color(0.50, 0.36, 0.24))
	_matas([Vector2(-0.88, 0.0), Vector2(0.90, 0.10), Vector2(-0.40, 0.90)])
	P.humo(h + Y * 0.22, 0.045)
	T.andamio(Vector3(-0.8, 0, 0.20), Vector3(0.2, 0, 0.20), Z * 0.12, 0.6)


## Casa hitita de zócalo de piedra, entramado y dos alturas de azotea, con patio, tinajas y parra.
func _hitita() -> void:
	T.alto_muro = 0.75
	T.alto_techo = 1.15
	E.zocalo(Vector3(-0.80, 0, -0.80), Vector3(0.30, 0.4, 0.10), 0.20)
	E.nave(Vector3(-0.78, 0.10, -0.78), Vector3(0.28, 0.60, 0.08), X)
	E.nave(Vector3(-0.78, 0.60, -0.78), Vector3(-0.18, 1.00, -0.10), Z)
	E.nave(Vector3(0.28, 0.0, -0.70), Vector3(0.78, 0.44, -0.10), X)
	T.parte("detalle")
	for q: Array in [[Vector3(-0.78, 0.10, 0.095), X, Z, 1.06, 0.40], [Vector3(0.295, 0.10, 0.08), -Z, X, 0.20, 0.40]]: # pies derechos
		for i in 6 if float(q[3]) > 0.5 else 1:
			var p: Vector3 = q[0] + (q[1] as Vector3) * float(q[3]) * i / 5.0
			T.viga(p, p + Y * float(q[4]), 0.034, E.S.marco * 1.5)
		T.viga(q[0] + Y * 0.26, q[0] + (q[1] as Vector3) * float(q[3]) + Y * 0.26, 0.030, E.S.marco * 1.5)
	E.puerta(Vector3(-0.25, 0.04, 0.10), X, Z, 0.22, 0.38)
	E.ventana(Vector3(0.10, 0.44, 0.10), X, Z, 0.13, 0.12)
	E.ventana(Vector3(-0.60, 0.44, 0.10), X, Z, 0.13, 0.12)
	E.ventana(Vector3(-0.60, 0.84, -0.09), X, Z, 0.13, 0.13)
	E.ventana(Vector3(-0.36, 0.84, -0.09), X, Z, 0.13, 0.13)
	E.placa("equipo", Vector3(-0.17, 0.84, -0.44), -Z, X, 0.26, 0.22, 0.016, Piezas.EQUIPO)
	E.puerta(Vector3(0.54, 0.0, -0.09), X, Z, 0.17, 0.32)
	for i in 11: # cenefa pintada
		E.placa("equipo", Vector3(-0.73 + i * 0.096, 0.555, 0.095), X, Z, 0.055, 0.040, 0.012, Piezas.EQUIPO)
	for i in 6: # escalera exterior
		T.caja("piedra", Vector3(0.30 + i * 0.075, 0, -0.10), Vector3(0.375 + i * 0.075, 0.44 - i * 0.075, 0.08), T.tono(Piezas.PIEDRA[1], 0.05))
	for i in 4: # tinajas hundidas de almacén
		P.tinaja(Vector3(0.42 + (i % 2) * 0.16, 0, 0.42 + (i / 2) * 0.16), 0.075, Color(0.58, 0.33, 0.20))
	for q: Vector2 in [Vector2(-0.74, 0.40), Vector2(-0.34, 0.40), Vector2(-0.74, 0.74), Vector2(-0.34, 0.74)]: # parra
		T.viga(Vector3(q.x, 0, q.y), Vector3(q.x, 0.40, q.y), 0.024, Piezas.TABLA)
	for i in 6:
		T.viga(Vector3(-0.78, 0.40, 0.38 + i * 0.075), Vector3(-0.30, 0.40, 0.38 + i * 0.075), 0.014, Piezas.TABLA)
		T.mata(Vector3(-0.74 + i * 0.085, 0.42, 0.50 + 0.12 * (i % 2)), 0.085, Color(0.30, 0.46, 0.14), 34, Color(0.32, 0.12, 0.30))
	_olivo(Vector3(0.74, 0, 0.72), 0.50)
	_matas([Vector2(-0.90, 0.20), Vector2(0.10, 0.84)])
	T.andamio(Vector3(-0.78, 0, 0.14), Vector3(0.28, 0, 0.14), Z * 0.12, 0.7)


## Casa selyúcida de sillar con cúpula turquesa, portada de azulejos, iwan y fuente en el patio.
func _selyucida() -> void:
	T.alto_muro = 0.70
	T.alto_techo = 1.4
	E.zocalo(Vector3(-0.80, 0, -0.78), Vector3(0.10, 0.4, 0.02), 0.10)
	E.nave(Vector3(-0.78, 0.06, -0.76), Vector3(0.08, 0.68, 0.0), X)
	E.S.forma = "azotea"
	E.nave(Vector3(0.08, 0.0, -0.66), Vector3(0.78, 0.48, -0.10), X)
	T.parte("muro")
	T.caja("piedra", Vector3(-0.54, 0.06, -0.02), Vector3(-0.16, 0.84, 0.08), E.S.muro_c[2] * 1.06) # portada
	T.parte("detalle")
	E.placa("equipo", Vector3(-0.35, 0.755, 0.08), X, Z, 0.32, 0.085, 0.012, Piezas.EQUIPO)
	for i in 10: # azulejos
		E.placa("cal", Vector3(-0.505 + i * 0.0345, 0.685, 0.08), X, Z, 0.026, 0.040, 0.012, E.S.friso if i % 2 else Color(0.90, 0.86, 0.74))
	E.arco(Vector3(-0.35, 0.06, 0.085), X, Z, 0.26, 0.54, Color(0.16, 0.12, 0.10), true, "vidrio", E.S.friso)
	E.puerta(Vector3(-0.35, 0.06, 0.09), X, Z, 0.17, 0.32)
	E.ventana(Vector3(-0.66, 0.40, 0.01), X, Z, 0.12, 0.20)
	E.ventana(Vector3(-0.04, 0.40, 0.01), X, Z, 0.12, 0.20)
	for x: float in [0.24, 0.43, 0.62]:
		E.arco(Vector3(x, 0.0, -0.095), X, Z, 0.15, 0.34, Color(0.13, 0.10, 0.09), true, "vidrio", E.S.muro_c[2])
	_alfombra(Vector3(0.785, 0.28, -0.38), -Z, X, 0.24, 0.32)
	E.S.muro = "adobe"
	T.parte("detalle")
	var f := Vector3(0.36, 0, 0.44) # fuente octogonal
	T.cilindro("piedra", f, 0.20, 0.19, 0.10, E.S.muro_c[2], 8)
	T.cilindro("vidrio", f + Y * 0.101, 0.155, 0.155, 0.003, Color(0.14, 0.46, 0.52), 8)
	T.cilindro("piedra", f + Y * 0.10, 0.025, 0.02, 0.10, E.S.muro_c[2], 8)
	T.cilindro("piedra", f + Y * 0.20, 0.03, 0.075, 0.025, E.S.muro_c[2], 10)
	E.cipres(Vector3(-0.72, 0, 0.36), 0.74)
	E.cipres(Vector3(0.76, 0, 0.18), 0.62)
	for i in 3:
		P.tinaja(Vector3(-0.06 - i * 0.12, 0, 0.24 + 0.03 * i), 0.050, [Color(0.14, 0.42, 0.46), Color(0.62, 0.36, 0.22), Color(0.80, 0.70, 0.52)][i])
	_alfombra(Vector3(-0.42, 0.008, 0.62), X, Y, 0.40, 0.26)
	E.farol(Vector3(-0.10, 0.52, 0.10), 0.035, Color(0.95, 0.74, 0.36))
	_matas([Vector2(0.72, 0.74), Vector2(-0.86, 0.72), Vector2(0.06, 0.82)])
	T.andamio(Vector3(-0.78, 0, 0.10), Vector3(0.08, 0, 0.10), Z * 0.14, 0.7)


## Casa otomana: bajo de piedra, planta alta volada sobre tornapuntas con mirador de celosías, tejado de gran alero y patio.
func _konak() -> void:
	T.alto_muro = 0.95
	T.alto_techo = 1.5
	T.parte("muro")
	E.zocalo(Vector3(-0.74, 0, -0.74), Vector3(0.22, 0.4, 0.0), 0.42)
	T.caja("piedra", Vector3(-0.73, 0, -0.73), Vector3(0.21, 0.42, -0.01), Piezas.PIEDRA[1])
	T.caja("madera", Vector3(-0.84, 0.42, -0.84), Vector3(0.32, 0.47, 0.12), E.S.marco)
	E.nave(Vector3(-0.82, 0.47, -0.82), Vector3(0.30, 0.94, 0.10), X, 0.42)
	T.parte("muro") # mirador
	T.caja("cal", Vector3(-0.46, 0.47, 0.10), Vector3(-0.06, 0.90, 0.26), E.S.muro_c[0])
	T.caja("madera", Vector3(-0.48, 0.42, 0.10), Vector3(-0.04, 0.47, 0.28), E.S.marco)
	E.cubierta(Vector3(-0.46, 0.92, 0.06), Vector3(-0.06, 0.92, 0.24), X, 0.12)
	T.parte("detalle")
	for x: float in [-0.74, -0.44, -0.08, 0.20]: # tornapuntas
		T.viga(Vector3(x, 0.24, 0.0), Vector3(x, 0.42, 0.10 if absf(x + 0.26) > 0.2 else 0.24), 0.030, E.S.marco)
	for z: float in [-0.66, -0.36, -0.06]:
		T.viga(Vector3(0.22, 0.24, z), Vector3(0.31, 0.42, z), 0.030, E.S.marco)
	for q: Array in [[Vector3(-0.82, 0.47, 0.115), X, 1.12], [Vector3(0.315, 0.47, 0.10), -Z, 0.92]]: # maderas vistas
		for i in 5:
			var p: Vector3 = q[0] + (q[1] as Vector3) * float(q[2]) * i / 4.0
			T.viga(p, p + Y * 0.46, 0.026, E.S.marco)
	for x: float in [-0.66, 0.10]:
		E.ventana(Vector3(x, 0.70, 0.12), X, Z, 0.13, 0.24)
	for x: float in [-0.35, -0.17]: # celosías
		E.placa("vidrio", Vector3(x, 0.69, 0.262), X, Z, 0.13, 0.27, 0.010, Color(0.16, 0.10, 0.07))
		for i in 5:
			T.viga(Vector3(x - 0.06 + i * 0.030, 0.56, 0.275), Vector3(x - 0.06 + i * 0.030, 0.82, 0.275), 0.010, E.S.marco * 1.5)
			T.viga(Vector3(x - 0.06, 0.58 + i * 0.055, 0.278), Vector3(x + 0.06, 0.58 + i * 0.055, 0.278), 0.010, E.S.marco * 1.5)
	for z: float in [-0.14, -0.40, -0.66]:
		E.ventana(Vector3(0.32, 0.70, z), -Z, X, 0.13, 0.24)
	E.puerta(Vector3(-0.26, 0.0, 0.01), X, Z, 0.22, 0.36)
	E.ventana(Vector3(-0.60, 0.22, 0.01), X, Z, 0.12, 0.13)
	E.chimenea(Vector3(0.02, 1.02, -0.52), 0.32, 0.13, 1)
	E.placa("equipo", Vector3(-0.26, 0.50, 0.262), X, Z, 0.40, 0.055, 0.016, Piezas.EQUIPO)
	T.parte("muro") # tapia del patio
	for q: Array in [[Vector3(0.22, 0, 0.78), Vector3(0.88, 0.26, 0.86)], [Vector3(0.80, 0, -0.70), Vector3(0.88, 0.26, 0.86)]]:
		T.caja("cal", q[0], q[1], E.S.muro_c[0])
	T.parte("techo")
	T.caja("teja", Vector3(0.20, 0.26, 0.76), Vector3(0.90, 0.30, 0.88), E.S.techo_c[0])
	T.caja("teja", Vector3(0.78, 0.26, -0.72), Vector3(0.90, 0.30, 0.88), E.S.techo_c[1])
	T.parte("detalle")
	E.pozo(Vector3(0.56, 0, 0.08))
	_olivo(Vector3(0.58, 0, -0.44), 0.62)
	E.cipres(Vector3(-0.74, 0, 0.52), 0.80)
	for i in 4: # macetas
		T.cilindro("cal", Vector3(0.34 + i * 0.12, 0.30, 0.82), 0.026, 0.034, 0.05, Color(0.70, 0.36, 0.22), 8)
		T.mata(Vector3(0.34 + i * 0.12, 0.37, 0.82), 0.045, Color(0.24, 0.42, 0.14), 20, Color(0.84, 0.20, 0.20))
	_matas([Vector2(-0.40, 0.70), Vector2(-0.88, 0.20), Vector2(0.0, 0.62)], Color(0.86, 0.24, 0.28))
	P.humo(Vector3(0.02, 1.36, -0.52), 0.05)
	T.andamio(Vector3(-0.80, 0, 0.14), Vector3(0.28, 0, 0.14), Z * 0.18, 0.95)


## Mansión de madera del Bósforo: tablas rosadas, cuerpo central curvo, molduras blancas, embarcadero y barca.
func _yali() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 1.6
	var blanco: Color = E.S.marco
	T.parte("cimiento")
	T.caja("hoja", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.022, 0.52), Color(0.29, 0.43, 0.16))
	T.caja("vidrio", Vector3(-0.90, 0, 0.56), Vector3(0.90, 0.012, 0.90), Color(0.10, 0.34, 0.42))
	T.caja("piedra", Vector3(-0.90, 0, 0.44), Vector3(0.90, 0.07, 0.56), Color(0.72, 0.69, 0.62))
	var a := Vector3(-0.72, 0.02, -0.76)
	var b := Vector3(0.50, 1.0, 0.0)
	E.zocalo(a, b, 0.10)
	E.nave(a + Y * 0.08, b, X, 0.42)
	T.parte("muro")
	E.S.muro_c = [Color(0.80, 0.45, 0.34)]
	T.cilindro("cal", Vector3(-0.11, 0.02, -0.02), 0.30, 0.30, 1.02, E.S.muro_c[0], 24)
	for y: float in [0.52, 0.96]:
		T.caja("cal", Vector3(a.x - 0.01, y, b.z), Vector3(b.x + 0.035, y + 0.045, b.z + 0.035), blanco)
		T.caja("cal", Vector3(b.x, y, a.z), Vector3(b.x + 0.035, y + 0.045, b.z + 0.035), blanco)
		T.cilindro("cal", Vector3(-0.11, y, -0.02), 0.335, 0.335, 0.045, blanco, 24)
	for q: Vector2 in [Vector2(a.x, b.z), Vector2(b.x, b.z), Vector2(b.x, a.z)]:
		T.viga(Vector3(q.x, 0.10, q.y), Vector3(q.x, 0.98, q.y), 0.050, blanco, "cal")
	T.parte("techo")
	T.torno("teja", Transform3D(Basis(), Vector3(-0.11, 1.03, -0.02)), [[0.0, 0.37, 0.37], [0.02, 0.36, 0.36], [0.20, 0.01, 0.01]], E.S.techo_c[0], 24)
	T.parte("detalle")
	T.viga(Vector3(-0.11, 1.20, -0.02), Vector3(-0.11, 1.36, -0.02), 0.014, E.ORO, "oro")
	for i in 3:
		var g := PI / 2 + (i - 1) * 0.86
		var n := Vector3(cos(g), 0, sin(g))
		var u := Vector3(n.z, 0, -n.x)
		var c := Vector3(-0.11, 0, -0.02) + n * 0.30
		E.ventana(c + Y * 0.77, u, n, 0.10, 0.27)
		if i != 1:
			E.ventana(c + Y * 0.33, u, n, 0.10, 0.27)
	E.puerta(Vector3(-0.11, 0.06, 0.285), X, Z, 0.17, 0.36)
	for x: float in [-0.60, 0.36]:
		for y: float in [0.33, 0.77]:
			E.ventana(Vector3(x, y, 0.02), X, Z, 0.12, 0.27)
	for z: float in [-0.22, -0.54]:
		for y: float in [0.33, 0.77]:
			E.ventana(Vector3(b.x + 0.02, y, z), -Z, X, 0.12, 0.27)
	E.placa("equipo", Vector3(-0.11, 0.545, 0.305), X, Z, 0.24, 0.050, 0.016, Piezas.EQUIPO)
	E.bandera(Vector3(-0.68, 0.07, 0.36), 0.92)
	E.chimenea(Vector3(0.24, 1.08, -0.46), 0.32, 0.13, 2)
	for x in 13: # balaustrada del muelle
		var px := -0.88 + x * 0.147
		if absf(px + 0.11) > 0.14:
			T.viga(Vector3(px, 0.07, 0.53), Vector3(px, 0.18, 0.53), 0.024, blanco, "cal")
	T.viga(Vector3(-0.90, 0.18, 0.53), Vector3(-0.26, 0.18, 0.53), 0.022, blanco, "cal")
	T.viga(Vector3(0.04, 0.18, 0.53), Vector3(0.90, 0.18, 0.53), 0.022, blanco, "cal")
	var bo := Vector3(0.30, 0.01, 0.72) # caique
	for i in 9:
		var t := (i - 4) / 4.0
		T.bola("madera", Transform3D(Basis(), bo + Vector3(t * 0.27, 0.028 + 0.035 * t * t, 0)), Vector3(0.045, 0.030, 0.060 * sqrt(1.05 - t * t)), Color(0.52, 0.32, 0.18), 8)
	T.caja("equipo", bo + Vector3(-0.09, 0.050, -0.030), bo + Vector3(0.07, 0.066, 0.030), Piezas.EQUIPO)
	T.viga(bo + Vector3(0.10, 0.06, -0.14), bo + Vector3(0.06, 0.06, 0.15), 0.012, Color(0.72, 0.58, 0.38))
	E.cipres(Vector3(0.74, 0.02, -0.10), 0.86)
	E.cipres(Vector3(0.74, 0.02, -0.56), 0.76)
	E.farola(Vector3(0.62, 0.07, 0.48))
	_matas([Vector2(0.60, 0.26), Vector2(-0.56, 0.24), Vector2(0.34, 0.20)], Color(0.80, 0.30, 0.50))
	P.humo(Vector3(0.24, 1.44, -0.46), 0.05)
	T.andamio(Vector3(a.x, 0, 0.04), Vector3(b.x, 0, 0.04), Z * 0.34, 0.95)


## Bloque de viviendas con balcones cerrados, toldos, depósitos solares y tienda en el bajo.
func _bloque() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 1.55
	T.parte("cimiento")
	T.caja("cal", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.025, 0.90), Color(0.60, 0.59, 0.56))
	var ocre := Color(0.88, 0.70, 0.48)
	T.parte("muro")
	T.caja("cal", Vector3(-0.72, 0.02, -0.76), Vector3(0.44, 1.30, 0.04), E.S.muro_c[0])
	T.caja("cal", Vector3(-0.30, 0.36, 0.04), Vector3(0.10, 1.30, 0.16), ocre)
	T.caja("cal", Vector3(0.44, 0.36, -0.56), Vector3(0.54, 1.30, -0.14), ocre)
	T.parte("detalle")
	for f in 3:
		var y := 0.36 + f * 0.315
		T.caja("cal", Vector3(-0.73, y - 0.025, -0.77), Vector3(0.45, y + 0.01, 0.055), E.S.marco)
		P.cristal(Vector3(-0.10, y + 0.17, 0.17), X, Z, 0.28, 0.17, 3)
		P.cristal(Vector3(0.555, y + 0.17, -0.35), -Z, X, 0.28, 0.17, 3)
		for x: float in [-0.52, 0.27]:
			P.cristal(Vector3(x, y + 0.17, 0.05), X, Z, 0.16, 0.22, 2)
			T.caja("cal", Vector3(x - 0.13, y - 0.02, 0.05), Vector3(x + 0.13, y + 0.01, 0.20), E.S.muro_c[0] * 0.95)
			T.caja("equipo" if (f + int(x > 0)) % 2 else "cal", Vector3(x - 0.13, y + 0.01, 0.185), Vector3(x + 0.13, y + 0.10, 0.20), Piezas.EQUIPO if (f + int(x > 0)) % 2 else E.S.marco)
		P.cristal(Vector3(0.45, y + 0.17, -0.06), -Z, X, 0.10, 0.17, 1)
		P.cristal(Vector3(0.45, y + 0.17, -0.66), -Z, X, 0.12, 0.17, 1)
	P.cristal(Vector3(-0.44, 0.19, 0.05), X, Z, 0.44, 0.24, 3)
	E.toldo(Vector3(-0.70, 0.36, 0.05), X, Z, 0.52, 0.22, 0.09)
	E.puerta(Vector3(0.20, 0.025, 0.05), X, Z, 0.17, 0.28)
	E.puesto(Vector3(-0.44, 0.025, 0.42), 0.42)
	T.parte("techo")
	E.azotea(Vector3(-0.74, 1.30, -0.78), Vector3(0.46, 1.30, 0.06), Color(0.70, 0.42, 0.30), 0.06)
	T.parte("detalle")
	for i in 3: # depósitos con placa solar
		var p := Vector3(-0.52 + i * 0.34, 1.30, -0.46)
		T.bloque("vidrio", Transform3D(Basis(X, 0.75), p + Vector3(0, 0.12, 0.10)), Vector3(0.20, 0.014, 0.24), Color(0.08, 0.14, 0.32))
		T.miembro("acero", p + Vector3(-0.10, 0.24, 0.0), p + Vector3(0.10, 0.24, 0.0), 0.050, 0.050, Color(0.86, 0.87, 0.88))
	for i in 2:
		var d := Vector3(0.30, 1.32, -0.14 - i * 0.26)
		T.viga(d, d + Y * 0.12, 0.012, Color(0.6, 0.6, 0.6), "acero")
		T.torno("cal", Transform3D(Basis(Vector3(1, 0, -1).normalized(), 0.9), d + Y * 0.13), [[0.0, 0.01, 0.01], [0.012, 0.045, 0.045], [0.035, 0.075, 0.075]], Color(0.90, 0.90, 0.90), 14)
	E.bandera(Vector3(-0.64, 1.30, -0.02), 0.52)
	P.coche(Vector3(0.44, 0.025, 0.60))
	E.farola(Vector3(-0.08, 0.025, 0.80))
	E.cipres(Vector3(0.76, 0.025, -0.36), 0.74)
	E.arbol(Vector3(-0.78, 0.025, 0.70), 0.42)
	T.andamio(Vector3(-0.72, 0, 0.20), Vector3(0.44, 0, 0.20), Z * 0.14, 1.2)
