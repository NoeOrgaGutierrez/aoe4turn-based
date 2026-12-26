extends RefCounted
## Casa de los rus en las seis edades: choza de huesos de mamut, casa semienterrada de troncos con cubierta de tierra, isba, casa de
## mercader de ladrillo, casa señorial con pórtico y bloque de viviendas de paneles.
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
		r["building/house_rus" + ("" if e == 1 else "_age%d" % e)] = {}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_mamut", "_tierra", "_isba", "_mercader", "_senorial", "_paneles"][E.edad - 1])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



## Choza de huesos de mamut, carne secándose, colmillos clavados y trineo.
func _mamut() -> void:
	T.alto_muro = 0.5
	T.alto_techo = 1.0
	E.choza(Vector3(-0.12, 0, -0.18), 0.68, 1.12, 0.72)
	T.parte("detalle")
	var marfil := Color(0.84, 0.77, 0.62)
	for s: float in [-1.0, 1.0]: # colmillos hincados junto al camino
		var o := Vector3(0.62, 0, 0.42) + Vector3(-0.17, 0, 0.17) * s
		var antes := o
		for i in 6:
			var t := (i + 1) / 6.0
			var q := o + Vector3(-0.707, 0, 0.707) * s * (0.14 * sin(t * PI)) + Y * 0.60 * t
			T.miembro("cal", antes, q, 0.040 * (1.1 - t * 0.7), 0.040 * (1.0 - t * 0.75), marfil)
			antes = q
	P.hoguera(Vector3(0.10, 0, 0.72), 0.09)
	var a0 := Vector3(-0.88, 0, 0.74)
	var a1 := Vector3(-0.42, 0, 0.80)
	for q: Vector3 in [a0, a1]:
		T.viga(q, q + Y * 0.44, 0.030, Piezas.TABLA)
	T.viga(a0 + Y * 0.42, a1 + Y * 0.42, 0.024, Piezas.TABLA)
	for i in 5: # pescado y carne al aire
		T.bloque("cuero", Transform3D(Basis(), a0.lerp(a1, (i + 0.5) / 5) + Y * 0.31), Vector3(0.050, 0.19, 0.016), T.tono(Color(0.52, 0.20, 0.14), 0.15), 0.010)
	for s: float in [-0.06, 0.06]: # trineo
		T.viga(Vector3(0.40, 0.02, -0.76 + s), Vector3(0.80, 0.02, -0.66 + s), 0.022, Piezas.TABLA)
	T.bloque("cuero", Transform3D(Basis(Y, -0.24), Vector3(0.60, 0.08, -0.71)), Vector3(0.34, 0.08, 0.17), Color(0.50, 0.40, 0.31), 0.02)
	for i in 4: # huesos sueltos
		T.miembro("cal", Vector3(0.62 + i * 0.05, 0.03 + 0.03 * (i % 2), -0.18), Vector3(0.80, 0.03 + 0.03 * (i % 2), 0.02 + i * 0.05), 0.024, 0.030, T.tono(marfil, 0.08))
	T.penasco(Vector3(-0.80, 0, 0.36), Vector3(0.13, 0.15, 0.12), Color(0.46, 0.46, 0.44))
	_matas([Vector2(-0.86, 0.02), Vector2(0.86, 0.20), Vector2(0.40, 0.86), Vector2(0.28, -0.84)])
	P.humo(Vector3(-0.12, 0.88, -0.18), 0.06)
	T.andamio(Vector3(-0.70, 0, 0.46), Vector3(0.40, 0, 0.46), Z * 0.12, 0.42)


## Casa de troncos medio enterrada, con la hierba en la cubierta, almacén sobre patas y pieles.
func _tierra() -> void:
	T.alto_muro = 0.40
	T.alto_techo = 0.90
	T.parte("cimiento")
	T.caja("tierra", Vector3(-0.86, 0, -0.78), Vector3(0.44, 0.09, 0.30), Color(0.34, 0.27, 0.18), 0.02)
	E.nave(Vector3(-0.74, 0.04, -0.66), Vector3(0.32, 0.42, 0.16), X)
	T.parte("techo")
	for i in 26: # hierba y flores en la cubierta
		var t := T.rng.randf_range(-0.76, 0.34)
		var k := T.rng.randf_range(0.08, 0.92)
		T.mata(Vector3(t, 0.80 - k * 0.38, -0.25 + k * 0.45), 0.055, T.tono(Color(0.28, 0.40, 0.13), 0.12), 14, Color(0.80, 0.74, 0.40) if i % 6 == 0 else Color(0, 0, 0, 0))
	T.parte("detalle")
	E.puerta(Vector3(-0.16, 0.03, 0.18), X, Z, 0.24, 0.34)
	for x: float in [-0.54, 0.16]:
		E.ventana(Vector3(x, 0.27, 0.19), X, Z, 0.13, 0.12)
	E.placa("equipo", Vector3(0.35, 0.52, -0.25), -Z, X, 0.20, 0.17, 0.02, Piezas.EQUIPO)
	E.ventana(Vector3(0.35, 0.25, -0.25), -Z, X, 0.16, 0.12)
	# almacén sobre patas
	var c := Vector3(0.70, 0, 0.62)
	for q: Vector2 in [Vector2(-0.15, -0.15), Vector2(0.15, -0.15), Vector2(-0.15, 0.15), Vector2(0.15, 0.15)]:
		T.viga(c + Vector3(q.x, 0, q.y), c + Vector3(q.x, 0.32, q.y), 0.048, Piezas.TABLA)
	E.nave(c + Vector3(-0.19, 0.32, -0.19), c + Vector3(0.19, 0.58, 0.19), Z)
	T.parte("detalle")
	E.placa("vidrio", c + Vector3(0, 0.44, 0.20), X, Z, 0.13, 0.17, 0.014, E.NEGRO)
	T.viga(c + Vector3(-0.04, 0, 0.42), c + Vector3(-0.04, 0.33, 0.22), 0.022, Piezas.TABLA)
	T.viga(c + Vector3(0.05, 0, 0.42), c + Vector3(0.05, 0.33, 0.22), 0.022, Piezas.TABLA)
	for i in 4:
		T.viga(c + Vector3(-0.05, 0.06 + i * 0.07, 0.385 - i * 0.042), c + Vector3(0.06, 0.06 + i * 0.07, 0.385 - i * 0.042), 0.016, Piezas.TABLA)
	for i in 2: # pieles en bastidor
		var p := Vector3(-0.72 + i * 0.32, 0, 0.62)
		for s: float in [-0.11, 0.11]:
			T.viga(p + X * s, p + Vector3(s, 0.36, -0.06), 0.022, Piezas.TABLA)
		T.bloque("cuero", Transform3D(Basis(X, -0.16), p + Vector3(0, 0.20, -0.03)), Vector3(0.18, 0.24, 0.014), [Color(0.55, 0.33, 0.17), Color(0.62, 0.56, 0.50)][i], 0.02)
	P.hoguera(Vector3(-0.02, 0, 0.66), 0.08)
	P.lena(Vector3(0.66, 0, -0.34), 3, 0.26)
	P.tinaja(Vector3(0.10, 0, 0.32), 0.055, Color(0.32, 0.26, 0.22))
	_matas([Vector2(-0.88, 0.40), Vector2(0.84, 0.10), Vector2(0.28, 0.84)], Color(0.80, 0.76, 0.86))
	P.humo(Vector3(-0.40, 0.84, -0.25))
	T.andamio(Vector3(-0.74, 0, 0.16), Vector3(0.32, 0, 0.16), Z * 0.14, 0.40)


## Isba: casa de troncos sobre semisótano, escalera cubierta, ventanas de marcos labrados y remates calados.
func _isba() -> void:
	T.alto_muro = 0.86
	T.alto_techo = 1.62
	var a := Vector3(-0.66, 0, -0.72)
	var b := Vector3(0.34, 0.86, 0.22)
	T.parte("cimiento")
	E.zocalo(a, b, 0.10)
	E.nave(a + Y * 0.08, b, Z)
	E.calado(Vector3(-0.16, 0.86, 0.22), X, Z, 0.50, 0.625)
	T.parte("detalle")
	for x: float in [-0.44, -0.16, 0.12]:
		E.ventana(Vector3(x, 0.60, 0.25), X, Z, 0.14, 0.19)
		E.placa("cal", Vector3(x, 0.735, 0.25), X, Z, 0.20, 0.05, 0.05, E.S.marco * 1.08)
		E.placa("cal", Vector3(x, 0.77, 0.25), X, Z, 0.10, 0.04, 0.05, E.S.marco * 1.08)
	E.ventana(Vector3(-0.16, 1.08, 0.24), X, Z, 0.15, 0.18)
	for x: float in [-0.36, 0.04]:
		E.placa("vidrio", Vector3(x, 0.24, 0.27), X, Z, 0.11, 0.07, 0.012, E.NEGRO)
	E.ventana(Vector3(0.37, 0.60, 0.0), -Z, X, 0.14, 0.19)
	# porche con escalera en la cara derecha
	var p := Vector3(0.52, 0.42, -0.42)
	T.parte("muro")
	T.caja("madera", Vector3(0.34, 0, -0.62), Vector3(0.70, 0.42, -0.22), (E.S.muro_c[0] as Color) * 0.75)
	E.pano(Vector3(0.34, 0, -0.22), X, Z, 0.36, 0.42)
	E.pano(Vector3(0.70, 0, -0.22), -Z, X, 0.40, 0.42)
	for i in 5:
		T.caja("madera", Vector3(0.44, 0, -0.22 + i * 0.085), Vector3(0.68, 0.36 - i * 0.075, -0.135 + i * 0.085), T.tono(Piezas.TABLA * 1.2, 0.08))
	T.parte("detalle")
	for q: Vector2 in [Vector2(0.39, -0.24), Vector2(0.68, -0.24), Vector2(0.68, -0.60)]:
		T.cilindro("madera", Vector3(q.x, 0.42, q.y), 0.030, 0.024, 0.42, E.S.marco * 0.9, 8)
	T.viga(Vector3(0.68, 0.58, -0.24), Vector3(0.68, 0.58, -0.60), 0.024, E.S.marco)
	for i in 4:
		T.viga(Vector3(0.68, 0.43, -0.30 - i * 0.075), Vector3(0.68, 0.58, -0.30 - i * 0.075), 0.018, E.S.marco)
	E.tejado(Vector3(0.34, 0.84, -0.63), Vector3(0.70, 0.84, -0.21), Z, 0.27, 0.05, 0.05)
	E.puerta(Vector3(0.36, 0.42, -0.42), -Z, X, 0.18, 0.32)
	E.placa("equipo", Vector3(-0.16, 0.90, 0.25), X, Z, 0.92, 0.055, 0.03, Piezas.EQUIPO)
	E.chimenea(Vector3(-0.38, 1.10, -0.44), 0.46, 0.16, 1)
	P.lena(Vector3(-0.70, 0, 0.44), 4, 0.34)
	P.cerca(Vector3(-0.22, 0, 0.84), Vector3(0.50, 0, 0.84), 0.18)
	P.huerto(Vector3(-0.20, 0, 0.48), Vector3(0.34, 0, 0.78), 6, 3, Color(0.70, 0.62, 0.30))
	E.pozo(Vector3(0.70, 0, 0.50))
	for q: Array in [[Vector3(-0.74, 0, 0.76), 0.62], [Vector3(0.84, 0, -0.80), 0.7]]: # abetos
		T.viga(q[0], q[0] + Y * 0.12, 0.030, Piezas.TABLA)
		for k in 4:
			T.cilindro("hoja", q[0] + Y * (0.09 + k * float(q[1]) * 0.21), 0.13 * (1.0 - k * 0.2), 0.015, float(q[1]) * 0.34, T.tono(Color(0.11, 0.25, 0.12), 0.08), 11)
	_matas([Vector2(-0.86, 0.16), Vector2(0.86, 0.10), Vector2(0.10, 0.88)], Color(0.78, 0.30, 0.34))
	P.humo(Vector3(-0.38, 1.60, -0.44))
	T.andamio(Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z), Z * 0.18, 0.9)


## Casa de mercader de ladrillo rojo con marcos blancos, escalinata cubierta de chapitel y cubierta verde.
func _mercader() -> void:
	T.alto_muro = 0.96
	T.alto_techo = 1.62
	var a := Vector3(-0.78, 0, -0.74)
	var b := Vector3(0.40, 0.94, 0.16)
	var blanco: Color = E.S.marco
	T.parte("cimiento")
	E.zocalo(a, b, 0.10, [blanco, blanco * 0.92])
	E.nave(a + Y * 0.08, b, X)
	T.parte("muro")
	for y: float in [0.46, 0.88]:
		T.caja("cal", Vector3(a.x - 0.01, y, b.z - 0.01), Vector3(b.x + 0.03, y + 0.045, b.z + 0.03), blanco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z), Vector3(b.x + 0.03, y + 0.045, b.z + 0.03), blanco)
	for x: float in [a.x + 0.02, -0.20, b.x - 0.02]: # medias columnas
		T.cilindro("cal", Vector3(x, 0.10, b.z + 0.01), 0.034, 0.034, 0.80, blanco, 10)
	T.cilindro("cal", Vector3(b.x + 0.01, 0.10, a.z + 0.02), 0.034, 0.034, 0.80, blanco, 10)
	T.parte("detalle")
	for i in 9: # arquillos en punta bajo el alero
		var x := a.x + 0.07 + i * 0.131
		T.bola("cal", Transform3D(Basis(), Vector3(x, 0.94, b.z + 0.02)), Vector3(0.058, 0.065, 0.022), blanco, 10)
		if i < 7:
			T.bola("cal", Transform3D(Basis(), Vector3(b.x + 0.02, 0.94, b.z - 0.07 - i * 0.128)), Vector3(0.022, 0.065, 0.056), blanco, 10)
	for x: float in [-0.60, -0.38, 0.0, 0.22]:
		E.ventana(Vector3(x, 0.68, b.z + 0.003), X, Z, 0.13, 0.22)
		E.placa("cal", Vector3(x, 0.835, b.z), X, Z, 0.17, 0.03, 0.05, blanco)
	for x: float in [-0.60, -0.38, 0.22]:
		E.ventana(Vector3(x, 0.28, b.z + 0.003), X, Z, 0.12, 0.17)
	for z: float in [-0.10, -0.52]:
		E.ventana(Vector3(b.x + 0.003, 0.68, z), -Z, X, 0.13, 0.22)
	E.ventana(Vector3(b.x + 0.003, 0.28, -0.52), -Z, X, 0.12, 0.17)
	# escalinata cubierta
	T.parte("muro")
	T.caja("ladrillo", Vector3(0.40, 0, -0.28), Vector3(0.76, 0.46, 0.08), (E.S.muro_c[0] as Color) * 0.8)
	E.pano(Vector3(0.40, 0, 0.08), X, Z, 0.36, 0.46)
	E.pano(Vector3(0.76, 0, 0.08), -Z, X, 0.36, 0.46)
	for i in 5:
		T.caja("piedra", Vector3(0.46, 0, 0.08 + i * 0.085), Vector3(0.72, 0.40 - i * 0.082, 0.165 + i * 0.085), T.tono(blanco * 0.92, 0.04))
	for q: Vector2 in [Vector2(0.44, 0.04), Vector2(0.72, 0.04), Vector2(0.72, -0.24)]: # columnas panzudas
		T.torno("cal", Transform3D(Basis(), Vector3(q.x, 0.46, q.y)), [[0.0, 0.028, 0.028], [0.10, 0.046, 0.046], [0.20, 0.028, 0.028], [0.36, 0.030, 0.030]], blanco, 10)
	T.caja("cal", Vector3(0.40, 0.82, -0.29), Vector3(0.77, 0.88, 0.09), blanco)
	E.piramide(Vector3(0.40, 0.88, -0.29), Vector3(0.77, 0.88, 0.09), 0.46, 0.03)
	T.parte("detalle")
	T.viga(Vector3(0.585, 1.30, -0.10), Vector3(0.585, 1.46, -0.10), 0.014, E.ORO, "oro")
	E.puerta(Vector3(0.41, 0.46, -0.10), -Z, X, 0.18, 0.30)
	E.puerta(Vector3(0.0, 0.02, b.z + 0.012), X, Z, 0.20, 0.32)
	E.tapiz(Vector3(-0.20, 0.86, b.z + 0.045), X, Z, 0.09, 0.34)
	E.chimenea(Vector3(-0.42, 1.18, -0.40), 0.48, 0.17, 1)
	E.puesto(Vector3(-0.62, 0, 0.62), 0.42)
	P.barril(Vector3(0.0, 0, 0.62), 0.08, 0.19)
	P.barril(Vector3(0.16, 0, 0.70), 0.08, 0.19)
	E.saco(Vector3(-0.24, 0, 0.66))
	E.arbol(Vector3(0.72, 0, -0.62), 0.44)
	_matas([Vector2(-0.86, 0.30), Vector2(0.86, 0.36), Vector2(0.30, 0.84)], Color(0.82, 0.74, 0.32))
	P.humo(Vector3(-0.42, 1.70, -0.40))
	T.andamio(Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z), Z * 0.20, 0.95)


## Casa señorial turquesa con pórtico blanco de columnas, frontón y mirador en la cubierta.
func _senorial() -> void:
	T.alto_muro = 0.98
	T.alto_techo = 1.6
	var blanco: Color = E.S.marco
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.90, 0, -0.86), Vector3(0.90, 0.025, 0.90), Color(0.52, 0.50, 0.46))
	var a := Vector3(-0.80, 0.02, -0.76)
	var b := Vector3(0.62, 0.96, 0.10)
	E.zocalo(a, b, 0.12, [blanco * 0.8, blanco * 0.74])
	E.nave(a + Y * 0.10, b, X)
	T.parte("muro")
	for y: float in [0.51, 0.91]:
		T.caja("cal", Vector3(a.x - 0.02, y, b.z - 0.01), Vector3(b.x + 0.035, y + 0.045, b.z + 0.035), blanco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z - 0.02), Vector3(b.x + 0.035, y + 0.045, b.z + 0.035), blanco)
	for q: Vector2 in [Vector2(a.x + 0.03, 0), Vector2(b.x - 0.03, 0)]:
		E.placa("cal", Vector3(q.x, 0.53, b.z), X, Z, 0.06, 0.80, 0.02, blanco)
	for z: float in [b.z - 0.03, a.z + 0.03, -0.33]:
		E.placa("cal", Vector3(b.x, 0.53, z), -Z, X, 0.06, 0.80, 0.02, blanco)
	# pórtico
	var m := -0.09
	T.caja("cal", Vector3(m - 0.32, 0.02, b.z), Vector3(m + 0.32, 0.12, b.z + 0.28), blanco * 0.9)
	for k in 3:
		T.caja("piedra", Vector3(m - 0.20, 0.02, b.z + 0.28), Vector3(m + 0.20, 0.10 - k * 0.026, b.z + 0.33 + k * 0.045), T.tono(blanco * 0.86, 0.03))
	for i in 4:
		var x := m - 0.27 + i * 0.18
		T.cilindro("cal", Vector3(x, 0.12, b.z + 0.22), 0.032, 0.026, 0.76, blanco, 12)
		T.caja("cal", Vector3(x - 0.04, 0.87, b.z + 0.18), Vector3(x + 0.04, 0.90, b.z + 0.26), blanco)
	T.caja("cal", Vector3(m - 0.34, 0.90, b.z - 0.02), Vector3(m + 0.34, 0.99, b.z + 0.28), blanco)
	E.tejado(Vector3(m - 0.34, 0.99, b.z - 0.34), Vector3(m + 0.34, 0.99, b.z + 0.26), Z, 0.20, 0.03, 0.03)
	T.parte("muro")
	for q: Array in [[Vector3(m - 0.33, 0.99, b.z + 0.27), Vector3(m + 0.33, 0.99, b.z + 0.27), Vector3(m, 1.17, b.z + 0.27)]]:
		T.cara("cal", q, E.S.muro_c[0], [X, Y, Z], 0.2)
		T.cara("cal", [q[1], q[0], q[2]], E.S.muro_c[0], [X, Y, Z], 0.2)
	T.parte("detalle")
	E.placa("equipo", Vector3(m, 1.06, b.z + 0.275), X, Z, 0.10, 0.10, 0.014, Piezas.EQUIPO)
	E.placa("equipo", Vector3(m, 0.945, b.z + 0.28), X, Z, 0.62, 0.05, 0.014, Piezas.EQUIPO)
	E.puerta(Vector3(m, 0.12, b.z + 0.012), X, Z, 0.20, 0.34)
	for x: float in [-0.59, 0.41]:
		E.ventana(Vector3(x, 0.72, b.z + 0.003), X, Z, 0.085, 0.21)
		E.ventana(Vector3(x, 0.32, b.z + 0.003), X, Z, 0.085, 0.18)
	for x: float in [-0.18, 0.0]:
		E.ventana(Vector3(x, 0.72, b.z + 0.003), X, Z, 0.085, 0.21)
	for z: float in [-0.12, -0.54]:
		E.ventana(Vector3(b.x + 0.003, 0.72, z), -Z, X, 0.085, 0.21)
		E.ventana(Vector3(b.x + 0.003, 0.32, z), -Z, X, 0.085, 0.18)
	var t := Vector3(-0.09, 1.12, -0.33) # mirador
	T.parte("muro")
	T.caja("cal", t - Vector3(0.15, 0, 0.15), t + Vector3(0.15, 0.24, 0.15), E.S.muro_c[0])
	for f: Array in [[X, Z], [-Z, X]]:
		for s: float in [-0.065, 0.065]:
			E.placa("vidrio", t + f[1] * 0.15 + f[0] * s + Y * 0.12, f[0], f[1], 0.07, 0.13, 0.014, Color(0.10, 0.14, 0.19))
		E.placa("cal", t + f[1] * 0.15 + Y * 0.225, f[0], f[1], 0.33, 0.035, 0.03, blanco)
	E.piramide(t + Vector3(-0.15, 0.24, -0.15), t + Vector3(0.15, 0.24, 0.15), 0.15, 0.03)
	T.parte("detalle")
	T.viga(t + Y * 0.37, t + Y * 0.52, 0.012, E.ORO, "oro")
	for x: float in [-0.56, 0.36]:
		E.chimenea(Vector3(x, 1.06, -0.40), 0.34, 0.15, 2)
	for i in 6: # verja
		T.caja("cal", Vector3(-0.90 + i * 0.36 - 0.02, 0.02, 0.84), Vector3(-0.90 + i * 0.36 + 0.02, 0.24, 0.88), blanco)
	for i in 24:
		var x := -0.88 + i * 0.076
		if absf(x - m) > 0.17:
			T.viga(Vector3(x, 0.02, 0.86), Vector3(x, 0.19, 0.86), 0.011, E.HIERRO, "acero")
	E.arbol(Vector3(-0.64, 0.02, 0.56), 0.46, Color(0.30, 0.44, 0.15))
	E.arbol(Vector3(0.52, 0.02, 0.56), 0.46, Color(0.30, 0.44, 0.15))
	P.humo(Vector3(0.36, 1.44, -0.40), 0.06)
	T.andamio(Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z), Z * 0.36, 0.95)


## Bloque de viviendas de paneles: balcones acristalados desiguales, portal, antenas y patio con columpio.
func _paneles() -> void:
	T.alto_muro = 1.42
	T.alto_techo = 1.5
	var panel: Color = E.S.muro_c[0]
	var a := Vector3(-0.78, 0.03, -0.74)
	var b := Vector3(0.56, 1.42, -0.06)
	T.parte("cimiento")
	T.caja("hoja", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.022, 0.90), Color(0.25, 0.38, 0.14))
	T.caja("cal", Vector3(-0.90, 0, 0.02), Vector3(0.90, 0.030, 0.26), Color(0.42, 0.42, 0.42))
	T.parte("muro")
	T.caja("cal", a, b, panel)
	for f in 5: # juntas de los paneles
		var y := 0.03 + f * 0.278
		T.caja("cal", Vector3(a.x, y, b.z), Vector3(b.x + 0.008, y + 0.012, b.z + 0.008), panel * 0.62)
		T.caja("cal", Vector3(b.x, y, a.z), Vector3(b.x + 0.008, y + 0.012, b.z + 0.008), panel * 0.62)
		for x in 6:
			E.placa("cal", Vector3(a.x + x * 0.268, y + 0.139, b.z), X, Z, 0.010, 0.278, 0.008, panel * 0.62)
	T.parte("detalle")
	for f in 5:
		var y := 0.17 + f * 0.278
		for i in 5:
			var x := a.x + 0.134 + i * 0.268
			if i == 2:
				E.placa("vidrio", Vector3(x, y + 0.13, b.z), X, Z, 0.13, 0.13, 0.012, Color(0.20, 0.28, 0.33)) if f < 4 else null
				continue
			if i in [1, 4] and f > 0: # balcones
				var c: Color = [Color(0.72, 0.62, 0.44), Color(0.46, 0.58, 0.62), Color(0.78, 0.76, 0.70), Color(0.58, 0.44, 0.34)][(f * 3 + i) % 4]
				T.caja("cal", Vector3(x - 0.115, y - 0.115, b.z), Vector3(x + 0.115, y - 0.01, b.z + 0.11), c)
				if (f + i) % 3:
					T.caja("vidrio", Vector3(x - 0.108, y - 0.01, b.z), Vector3(x + 0.108, y + 0.115, b.z + 0.10), Color(0.24, 0.35, 0.42))
					for k in 4:
						T.viga(Vector3(x - 0.108 + k * 0.072, y - 0.01, b.z + 0.104), Vector3(x - 0.108 + k * 0.072, y + 0.118, b.z + 0.104), 0.011, E.S.marco, "cal")
				else:
					E.placa("vidrio", Vector3(x, y + 0.05, b.z), X, Z, 0.15, 0.13, 0.012, Color(0.20, 0.28, 0.33))
					T.bloque("tela", Transform3D(Basis(), Vector3(x + 0.02, y + 0.005, b.z + 0.118)), Vector3(0.10, 0.09, 0.008), Color(0.86, 0.84, 0.80))
			else:
				P.cristal(Vector3(x, y, b.z + 0.012), X, Z, 0.14, 0.14, 2)
		for z: float in [-0.23, -0.57]:
			P.cristal(Vector3(b.x + 0.012, y, z), -Z, X, 0.14, 0.14, 2)
	var px := a.x + 0.134 + 2 * 0.268
	E.puerta(Vector3(px, 0.03, b.z + 0.012), X, Z, 0.15, 0.24)
	T.caja("equipo", Vector3(px - 0.13, 0.30, b.z), Vector3(px + 0.13, 0.325, b.z + 0.20), Piezas.EQUIPO)
	T.caja("equipo", Vector3(a.x - 0.012, 1.36, a.z), Vector3(b.x + 0.016, 1.42, b.z + 0.016), Piezas.EQUIPO)
	E.placa("equipo", Vector3(b.x, 0.72, -0.40), -Z, X, 0.10, 1.26, 0.014, Piezas.EQUIPO) # franja pintada
	E.azotea(Vector3(a.x, 1.42, a.z), b, Color(0.32, 0.32, 0.33), 0.04)
	T.parte("detalle")
	T.caja("cal", Vector3(-0.20, 1.43, -0.52), Vector3(0.02, 1.56, -0.30), panel * 0.9)
	for q: Vector2 in [Vector2(-0.56, -0.30), Vector2(0.30, -0.50)]: # antenas
		T.viga(Vector3(q.x, 1.42, q.y), Vector3(q.x, 1.70, q.y), 0.012, E.HIERRO, "acero")
		for k in 3:
			T.viga(Vector3(q.x - 0.07 + k * 0.015, 1.60 + k * 0.04, q.y), Vector3(q.x + 0.07 - k * 0.015, 1.60 + k * 0.04, q.y), 0.009, E.HIERRO, "acero")
	P.coche(Vector3(-0.62, 0.03, 0.14))
	var s := Vector3(0.10, 0.022, 0.62) # columpio
	for x: float in [-0.18, 0.18]:
		T.viga(s + Vector3(x, 0, -0.09), s + Vector3(x, 0.32, 0), 0.018, Color(0.75, 0.22, 0.14), "acero")
		T.viga(s + Vector3(x, 0, 0.09), s + Vector3(x, 0.32, 0), 0.018, Color(0.75, 0.22, 0.14), "acero")
	T.viga(s + Vector3(-0.18, 0.32, 0), s + Vector3(0.18, 0.32, 0), 0.018, Color(0.86, 0.68, 0.18), "acero")
	T.viga(s + Vector3(-0.05, 0.32, 0), s + Vector3(-0.05, 0.10, 0.03), 0.008, E.HIERRO, "acero")
	T.viga(s + Vector3(0.05, 0.32, 0), s + Vector3(0.05, 0.10, 0.03), 0.008, E.HIERRO, "acero")
	T.caja("madera", s + Vector3(-0.07, 0.09, 0.0), s + Vector3(0.07, 0.105, 0.07), Piezas.TABLA * 1.3)
	for q: Array in [[Vector3(-0.62, 0.02, 0.66), 0.62], [Vector3(0.66, 0.02, 0.62), 0.66], [Vector3(-0.30, 0.02, 0.80), 0.48]]: # abedules
		T.miembro("cal", q[0], q[0] + Y * float(q[1]) * 0.8, 0.022, 0.012, Color(0.86, 0.85, 0.80))
		for k in 4:
			T.mata(q[0] + Vector3(0.05 * sin(k * 2.1), float(q[1]) * (0.45 + k * 0.16), 0.05 * cos(k * 2.1)), 0.12 - k * 0.012, T.tono(Color(0.38, 0.50, 0.17), 0.1), 34)
	E.farola(Vector3(0.80, 0.02, 0.26))
	T.andamio(Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z), Z * 0.24, 1.2)
