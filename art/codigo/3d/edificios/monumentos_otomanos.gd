extends RefCounted
## Monumentos otomanos, uno por cada edad a la que dan paso: puerta de los Leones, gran mezquita de Bursa, palacio de Topkapi, palacio de Dolmabahçe y torre de Çamlıca.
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
		r["building/monument_otomanos_age%d" % e] = {"tamano": Vector2i(192, 288), "ancla": Vector2i(96, 240)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_leones", "_bursa", "_topkapi", "_dolmabahce", "_camlica"][E.edad - 2])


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
	E.placa("equipo", c, u, n, w, h, 0.012, Piezas.EQUIPO * 0.85)
	E.placa("tela", c, u, n, w * 0.78, h * 0.80, 0.018, Color(0.76, 0.22, 0.12))
	E.placa("tela", c, u, n, w * 0.50, h * 0.54, 0.024, Color(0.90, 0.78, 0.52))
	E.placa("equipo", c, u, n, w * 0.24, h * 0.26, 0.030, Piezas.EQUIPO)


## Escalinata hacia +z: `c` es el centro del borde de arriba.
func _gradas(c: Vector3, w: float, alto: float, col: Color, k := 5, paso := 0.05) -> void:
	for i in k:
		T.caja("piedra", Vector3(c.x - w / 2, c.y - alto, c.z), Vector3(c.x + w / 2, c.y - alto * (i + 0.6) / (k + 0.2), c.z + paso * (i + 1)), T.tono(col, 0.04))



## Torre cuadrada de base de piedra y alzado de adobe, con merlones escalonados.
func _torreon(p: Vector3, r: float, h: float) -> void:
	T.parte("muro")
	T.caja("piedra", p - Vector3(r + 0.03, 0, r + 0.03), p + Vector3(r + 0.03, h * 0.34, r + 0.03), Piezas.PIEDRA[1])
	E.zocalo(p - Vector3(r + 0.03, 0, r + 0.03), p + Vector3(r + 0.03, 0.4, r + 0.03), h * 0.34)
	E.cuerpo(p + Vector3(-r, h * 0.34, -r), p + Vector3(r, h, r))
	T.parte("techo")
	T.caja("cal", p + Vector3(-r - 0.03, h, -r - 0.03), p + Vector3(r + 0.03, h + 0.05, r + 0.03), E.S.muro_c[0] * 0.92)
	_merlones(p + Vector3(-r - 0.02, h, -r - 0.02), p + Vector3(r + 0.02, h + 0.05, r + 0.02))
	T.parte("detalle")
	E.ventana(p + Vector3(0, h * 0.70, r + 0.01), X, Z, 0.11, 0.13)
	E.ventana(p + Vector3(r + 0.01, h * 0.70, 0), -Z, X, 0.11, 0.13)
	E.placa("equipo", p + Vector3(0, h * 0.90, r + 0.012), X, Z, r * 1.7, 0.050, 0.012, Piezas.EQUIPO)
	E.placa("equipo", p + Vector3(r + 0.012, h * 0.90, 0), -Z, X, r * 1.7, 0.050, 0.012, Piezas.EQUIPO)


func _merlones(a: Vector3, b: Vector3) -> void:
	var c: Color = E.S.muro_c[0] * 1.03
	for g: Array in [[Vector3(a.x, b.y, b.z - 0.03), X, b.x - a.x], [Vector3(b.x - 0.03, b.y, b.z), -Z, b.z - a.z], [Vector3(a.x, b.y, a.z + 0.03), X, b.x - a.x], [Vector3(a.x + 0.03, b.y, b.z), -Z, b.z - a.z]]:
		var k := maxi(1, int(round(float(g[2]) / 0.15)))
		for i in k:
			var p: Vector3 = g[0] + (g[1] as Vector3) * float(g[2]) * (i + 0.5) / k
			var w := float(g[2]) / k
			T.caja("cal", p - Vector3(w * 0.36, 0, w * 0.36) * ((g[1] as Vector3).abs()) - Vector3(0.025, 0, 0.025), p + Vector3(w * 0.36, 0, w * 0.36) * ((g[1] as Vector3).abs()) + Vector3(0.025, 0.055, 0.025), c)
			T.caja("cal", p - Vector3(w * 0.15, 0, w * 0.15) * ((g[1] as Vector3).abs()) - Vector3(0.025, 0, 0.025), p + Vector3(w * 0.15, 0, w * 0.15) * ((g[1] as Vector3).abs()) + Vector3(0.025, 0.115, 0.025), c)


## Puerta de los Leones: arco parabólico entre dos torres ciclópeas, leones de piedra, rampa y murallas con merlones.
func _leones() -> void:
	T.alto_muro = 1.3
	T.alto_techo = 1.9
	T.parte("cimiento")
	T.torno("tierra", Transform3D(), [[0.0, 1.40, 1.40], [0.10, 1.34, 1.34], [0.11, 0.01, 0.01]], Color(0.56, 0.48, 0.31), 36, 0.02)
	T.caja("piedra", Vector3(-0.30, 0.02, 0.30), Vector3(0.30, 0.12, 1.36), Color(0.66, 0.59, 0.48))
	for i in 5:
		for j in 3:
			T.caja("piedra", Vector3(-0.29 + j * 0.195, 0.12, 0.34 + i * 0.20), Vector3(-0.29 + j * 0.195 + 0.18, 0.13, 0.34 + i * 0.20 + 0.185), T.tono(Color(0.72, 0.65, 0.53), 0.07), 0.006)
	T.parte("muro")
	for q: Array in [[Vector3(-1.34, 0.10, -0.36), Vector3(-0.94, 0.74, 0.02)], [Vector3(0.94, 0.10, -0.36), Vector3(1.34, 0.74, 0.02)]]: # lienzos
		T.caja("piedra", q[0], Vector3(q[1].x, 0.42, q[1].z), Piezas.PIEDRA[0])
		_ciclopeo(q[0], q[1], 0.32)
		T.caja("cal", Vector3(q[0].x, 0.42, q[0].z + 0.02), q[1] - Vector3(0, 0, 0.02), E.S.muro_c[0])
		_merlones(q[0], q[1])
	for s: float in [-1.0, 1.0]: # torres
		var a := Vector3(minf(s * 0.40, s * 0.98), 0.10, -0.62)
		var b := Vector3(maxf(s * 0.40, s * 0.98), 0.84, 0.32)
		T.caja("piedra", a, b, Piezas.PIEDRA[1])
		_ciclopeo(a, b, 0.74)
		T.parte("muro")
		E.cuerpo(Vector3(a.x + 0.02, 0.84, a.z + 0.02), Vector3(b.x - 0.02, 1.38, b.z - 0.02))
		T.caja("cal", Vector3(a.x - 0.02, 1.38, a.z - 0.02), Vector3(b.x + 0.02, 1.43, b.z + 0.02), E.S.muro_c[0] * 0.92)
		_merlones(Vector3(a.x, 1.38, a.z), Vector3(b.x, 1.43, b.z))
		T.parte("detalle")
		for x: float in [-0.14, 0.14]:
			E.ventana(Vector3(s * 0.69 + x, 1.10, 0.315), X, Z, 0.11, 0.14)
		E.placa("equipo", Vector3(s * 0.69, 1.33, 0.32), X, Z, 0.55, 0.050, 0.012, Piezas.EQUIPO)
		E.tapiz(Vector3(s * 0.69, 0.76, 0.36), X, Z, 0.16, 0.42)
		T.parte("muro")
	for z: float in [-0.14, -0.42]:
		E.ventana(Vector3(0.975, 1.10, z), -Z, X, 0.11, 0.14)
	E.placa("equipo", Vector3(0.98, 1.33, -0.15), -Z, X, 0.90, 0.050, 0.012, Piezas.EQUIPO)
	# arco
	var c := Color(0.74, 0.67, 0.56)
	T.caja("piedra", Vector3(-0.42, 1.0, 0.0), Vector3(0.42, 1.12, 0.26), c * 0.94, 0.01)
	T.caja("cal", Vector3(-0.42, 1.12, 0.02), Vector3(0.42, 1.30, 0.24), E.S.muro_c[0])
	_merlones(Vector3(-0.42, 1.12, 0.02), Vector3(0.42, 1.30, 0.24))
	E.placa("vidrio", Vector3(0, 0.55, 0.02), X, Z, 0.72, 0.88, 0.02, E.NEGRO)
	for s: float in [-1.0, 1.0]:
		var antes := Vector3(s * 0.33, 0.12, 0.18)
		for i in 9:
			var k := (i + 1) / 9.0
			var q := Vector3(s * 0.33 * sqrt(1.0 - k * k * 0.98), 0.12 + 0.84 * k, 0.18)
			T.viga(antes, q, 0.13, T.tono(c, 0.05), "piedra", 0.18)
			antes = q
		T.caja("piedra", Vector3(s * 0.38 - 0.08, 0.10, 0.06), Vector3(s * 0.38 + 0.08, 1.0, 0.24), c * 0.92, 0.012)
		_leon(Vector3(s * 0.40, 0.12, 0.36), c * 1.10)
	T.parte("detalle")
	T.caja("equipo", Vector3(-0.20, 0.12, 0.06), Vector3(-0.01, 0.72, 0.09), Piezas.EQUIPO)
	T.caja("equipo", Vector3(0.01, 0.12, 0.06), Vector3(0.20, 0.72, 0.09), Piezas.EQUIPO * 0.88)
	for i in 14: # rocas
		var a := i * 0.45 + 0.3
		var p := Vector3(cos(a) * 1.24, 0.08, sin(a) * 1.24)
		if absf(p.x) > 0.42 or p.z < 0:
			T.penasco(p, Vector3(0.10, 0.08, 0.09), T.tono(Piezas.PIEDRA[i % 4], 0.10))
	E.bandera(Vector3(-0.69, 1.43, -0.10), 0.62)
	E.bandera(Vector3(0.69, 1.43, -0.10), 0.62)
	E.armero(Vector3(0.78, 0.10, 0.62), X, Z, 0.36)
	P.hoguera(Vector3(-0.72, 0.10, 0.84), 0.10)
	_olivo(Vector3(-1.10, 0.08, 0.52), 0.56)
	_olivo(Vector3(1.10, 0.08, 0.50), 0.50)
	_matas([Vector2(0.60, 1.10), Vector2(-0.50, 1.18)])
	T.andamio(Vector3(-0.98, 0.1, 0.36), Vector3(0.98, 0.1, 0.36), Z * 0.18, 1.3)


## Sillares irregulares grandes en las dos caras visibles.
func _ciclopeo(a: Vector3, b: Vector3, h: float) -> void:
	T.aparejo("piedra", Vector3(a.x, a.y, b.z), X, Z, b.x - a.x, h, 0.15, 0.26, [Color(0.66, 0.60, 0.51), Color(0.58, 0.53, 0.45), Color(0.72, 0.66, 0.56), Color(0.62, 0.57, 0.49)], 0.03, 0.5)
	T.aparejo("piedra", Vector3(b.x, a.y, b.z), -Z, X, b.z - a.z, h, 0.15, 0.26, [Color(0.66, 0.60, 0.51), Color(0.58, 0.53, 0.45), Color(0.72, 0.66, 0.56), Color(0.62, 0.57, 0.49)], 0.03, 0.5)


## León de piedra que sale del bloque de la jamba, con melena y fauces abiertas.
func _leon(p: Vector3, c: Color) -> void:
	T.parte("muro")
	T.caja("piedra", p + Vector3(-0.09, 0, -0.14), p + Vector3(0.09, 0.42, 0.0), c * 0.92, 0.01)
	T.bola("piedra", Transform3D(Basis(), p + Vector3(0, 0.22, 0.01)), Vector3(0.095, 0.15, 0.085), c, 12)
	for s: float in [-1.0, 1.0]: # patas
		T.miembro("piedra", p + Vector3(0.055 * s, 0.17, 0.05), p + Vector3(0.055 * s, 0.02, 0.09), 0.034, 0.030, c)
		T.bola("piedra", Transform3D(Basis(), p + Vector3(0.055 * s, 0.025, 0.115)), Vector3(0.036, 0.026, 0.045), c, 8)
		T.bola("piedra", Transform3D(Basis(), p + Vector3(0.062 * s, 0.475, 0.03)), Vector3(0.024, 0.028, 0.016), c, 7)
	T.bola("piedra", Transform3D(Basis(), p + Vector3(0, 0.38, 0.03)), Vector3(0.105, 0.105, 0.070), c * 0.82, 12) # melena
	T.bola("piedra", Transform3D(Basis(), p + Vector3(0, 0.385, 0.075)), Vector3(0.070, 0.075, 0.060), c * 1.05, 10)
	T.bola("piedra", Transform3D(Basis(), p + Vector3(0, 0.365, 0.125)), Vector3(0.038, 0.030, 0.034), c * 1.08, 8)
	E.placa("vidrio", p + Vector3(0, 0.335, 0.135), X, Z, 0.045, 0.022, 0.02, Color(0.16, 0.09, 0.07))
	for s: float in [-0.028, 0.028]:
		E.placa("vidrio", p + Vector3(s, 0.405, 0.128), X, Z, 0.014, 0.014, 0.012, E.NEGRO)


## Gran mezquita: sala de veinte cúpulas de plomo, muros de sillar con arcos ciegos, dos alminares y fuente de abluciones.
func _bursa() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.6
	var piedra := Color(0.80, 0.73, 0.58)
	var plomo := Color(0.42, 0.47, 0.51)
	E.S.muro_c = [piedra, piedra * 0.95, piedra * 1.05]
	E.S.marco = piedra * 0.8
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.67, 0.61, 0.50))
	E.zocalo(Vector3(-1.28, 0.03, -1.28), Vector3(1.02, 0.4, 0.54), 0.12)
	T.parte("muro")
	E.cuerpo(Vector3(-1.26, 0.03, -1.26), Vector3(1.0, 0.92, 0.52))
	T.caja("piedra", Vector3(-1.30, 0.92, -1.30), Vector3(1.04, 0.98, 0.56), piedra * 1.06)
	T.parte("techo")
	for i in 5:
		for j in 4:
			var c := Vector3(-1.04 + i * 0.455, 0.98, -1.04 + j * 0.445)
			var centro := i == 2
			T.cilindro("piedra", c, 0.205, 0.20, 0.12 if centro else 0.07, piedra, 8, true)
			E.domo(c + Y * (0.12 if centro else 0.07), 0.195, 0.20, Color(0.36, 0.56, 0.60) if centro and j == 1 else plomo, "vidrio" if centro and j == 1 else "acero", 1.0, 8, j == 3 or centro)
	T.parte("detalle")
	for i in 5: # arcos ciegos con dos órdenes de ventanas
		var x := -1.04 + i * 0.455
		if i != 2:
			E.arco(Vector3(x, 0.15, 0.525), X, Z, 0.36, 0.68, piedra * 0.86, true, "piedra", piedra * 1.12)
			E.ventana(Vector3(x, 0.34, 0.54), X, Z, 0.14, 0.24)
			E.ventana(Vector3(x, 0.64, 0.54), X, Z, 0.10, 0.17)
	for j in 4:
		var z := 0.30 - j * 0.445
		E.arco(Vector3(1.005, 0.15, z), -Z, X, 0.36, 0.68, piedra * 0.86, true, "piedra", piedra * 1.12)
		E.ventana(Vector3(1.02, 0.34, z), -Z, X, 0.14, 0.24)
		E.ventana(Vector3(1.02, 0.64, z), -Z, X, 0.10, 0.17)
	T.parte("muro") # portada
	T.caja("piedra", Vector3(-0.36, 0.03, 0.50), Vector3(0.10, 1.14, 0.66), piedra * 1.10)
	T.parte("detalle")
	E.arco(Vector3(-0.13, 0.03, 0.665), X, Z, 0.30, 0.82, Color(0.26, 0.20, 0.15), true, "piedra", Color(0.90, 0.85, 0.74))
	for i in 4:
		for k in 4 - i:
			T.caja("piedra", Vector3(-0.13 - (4 - i) * 0.029 + k * 0.058, 0.56 + i * 0.060, 0.665), Vector3(-0.13 - (4 - i) * 0.029 + k * 0.058 + 0.044, 0.60 + i * 0.060, 0.69), piedra * 1.05)
	E.puerta(Vector3(-0.13, 0.03, 0.68), X, Z, 0.20, 0.40)
	T.caja("equipo", Vector3(-0.33, 1.03, 0.66), Vector3(0.07, 1.10, 0.672), Piezas.EQUIPO)
	T.caja("equipo", Vector3(-1.30, 0.93, 0.56), Vector3(1.04, 0.97, 0.572), Piezas.EQUIPO)
	T.caja("equipo", Vector3(1.04, 0.93, -1.30), Vector3(1.052, 0.97, 0.572), Piezas.EQUIPO)
	E.minarete(Vector3(-1.16, 0.03, 0.62), 0.098, 1.70, 1, piedra * 1.10, plomo)
	E.minarete(Vector3(0.96, 0.03, 0.62), 0.098, 1.70, 1, piedra * 1.10, plomo)
	var f := Vector3(0.40, 0.03, 1.06) # fuente de abluciones
	T.cilindro("piedra", f, 0.24, 0.24, 0.05, piedra, 8)
	T.cilindro("piedra", f + Y * 0.05, 0.12, 0.12, 0.13, piedra * 1.1, 8)
	T.cilindro("vidrio", f + Y * 0.181, 0.10, 0.10, 0.003, Color(0.14, 0.46, 0.52), 8)
	for i in 8:
		var a := TAU * i / 8
		T.cilindro("cal", f + Vector3(cos(a) * 0.21, 0.05, sin(a) * 0.21), 0.015, 0.014, 0.32, Color(0.90, 0.87, 0.78), 7)
	T.parte("techo")
	T.cilindro("acero", f + Y * 0.37, 0.29, 0.13, 0.09, plomo, 8)
	E.domo(f + Y * 0.46, 0.13, 0.12, plomo, "acero", 1.0, 0)
	T.parte("detalle")
	_alfombra(Vector3(-0.13, 0.03, 1.06), X, Y, 0.30, 0.52)
	E.cipres(Vector3(-0.76, 0.03, 1.02), 0.84)
	E.cipres(Vector3(-1.18, 0.03, 1.14), 0.74)
	E.cipres(Vector3(1.22, 0.03, 1.12), 0.80)
	E.cipres(Vector3(1.26, 0.03, -0.60), 0.86)
	E.bandera(Vector3(-0.52, 0.03, 0.92), 1.0)
	_matas([Vector2(-0.50, 1.28), Vector2(0.90, 1.26)], Color(0.86, 0.22, 0.24))
	T.andamio(Vector3(-1.2, 0, 0.60), Vector3(1.0, 0, 0.60), Z * 0.16, 1.1)


## Palacio de Topkapi: puerta de la salutación con dos torres cónicas, murallas almenadas, consejo con cúpulas, torre y quioscos.
func _topkapi() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.6
	var piedra := Color(0.80, 0.75, 0.64)
	var plomo := Color(0.38, 0.43, 0.48)
	E.S.muro = "sillar"
	E.S.muro_c = [piedra, piedra * 0.95, piedra * 1.05]
	E.S.vano = "arco"
	E.S.marco = Color(0.68, 0.60, 0.48)
	T.parte("cimiento")
	T.caja("hoja", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.29, 0.44, 0.17))
	T.caja("piedra", Vector3(-0.50, 0.02, -0.60), Vector3(0.02, 0.036, 1.42), Color(0.72, 0.66, 0.55))
	T.caja("piedra", Vector3(-1.20, 0.02, -0.50), Vector3(1.16, 0.034, -0.20), Color(0.70, 0.64, 0.53))
	# consejo
	T.parte("muro")
	E.cuerpo(Vector3(-1.26, 0.03, -1.30), Vector3(0.30, 0.72, -0.58))
	T.parte("techo")
	T.caja("piedra", Vector3(-1.30, 0.72, -1.34), Vector3(0.34, 0.78, -0.40), piedra * 1.05)
	for i in 3:
		var c := Vector3(-1.0 + i * 0.52, 0.78, -0.92)
		T.cilindro("piedra", c, 0.24, 0.23, 0.12, piedra, 8, true)
		E.domo(c + Y * 0.12, 0.23, 0.22, plomo, "acero", 1.0, 10)
	T.parte("detalle")
	for i in 6:
		T.cilindro("cal", Vector3(-1.24 + i * 0.30, 0.03, -0.44), 0.028, 0.025, 0.69, Color(0.90, 0.88, 0.82), 9)
	for x: float in [-1.0, -0.74, -0.22, 0.04]:
		E.ventana(Vector3(x, 0.40, -0.565), X, Z, 0.14, 0.28)
	E.puerta(Vector3(-0.48, 0.03, -0.565), X, Z, 0.22, 0.42)
	T.caja("equipo", Vector3(-1.29, 0.735, -0.40), Vector3(0.33, 0.77, -0.388), Piezas.EQUIPO)
	# torre de la justicia
	T.parte("muro")
	var t := Vector3(0.70, 0.03, -1.02)
	E.cuerpo(t + Vector3(-0.22, 0, -0.22), t + Vector3(0.22, 1.30, 0.22))
	T.caja("piedra", t + Vector3(-0.27, 1.30, -0.27), t + Vector3(0.27, 1.36, 0.27), piedra * 1.06)
	T.caja("cal", t + Vector3(-0.19, 1.36, -0.19), t + Vector3(0.19, 1.76, 0.19), Color(0.93, 0.90, 0.83))
	T.caja("piedra", t + Vector3(-0.23, 1.76, -0.23), t + Vector3(0.23, 1.81, 0.23), piedra * 1.06)
	T.parte("techo")
	T.torno("acero", Transform3D(Basis(Y, PI / 4), t + Y * 1.81), [[0.0, 0.32, 0.32], [0.15, 0.19, 0.19], [0.66, 0.012, 0.012]], plomo, 4)
	T.parte("detalle")
	T.viga(t + Y * 2.44, t + Y * 2.62, 0.016, E.ORO, "oro")
	T.bola("oro", Transform3D(Basis(), t + Y * 2.50), Vector3.ONE * 0.026, E.ORO, 8)
	for s: float in [-0.09, 0.09]:
		E.arco(t + Vector3(s, 1.40, 0.195), X, Z, 0.12, 0.30, Color(0.14, 0.18, 0.24), false, "vidrio", Color(0.80, 0.62, 0.30))
		E.arco(t + Vector3(0.195, 1.40, s), -Z, X, 0.12, 0.30, Color(0.14, 0.18, 0.24), false, "vidrio", Color(0.80, 0.62, 0.30))
	E.tapiz(t + Vector3(0, 1.18, 0.23), X, Z, 0.18, 0.50)
	E.tapiz(t + Vector3(0.23, 1.18, 0), -Z, X, 0.18, 0.50)
	# muralla y puerta
	T.parte("muro")
	for q: Array in [[Vector3(-1.38, 0.03, 0.72), Vector3(-0.80, 0.50, 0.88)], [Vector3(0.32, 0.03, 0.72), Vector3(1.24, 0.50, 0.88)], [Vector3(1.10, 0.03, -1.30), Vector3(1.24, 0.50, 0.88)]]:
		E.cuerpo(q[0], q[1])
		E.almenas(Vector3(q[0].x, 0.50, q[0].z), Vector3(q[1].x, 0.50, q[1].z), 0.10, 0.0)
	T.parte("muro")
	E.cuerpo(Vector3(-0.66, 0.03, 0.62), Vector3(0.18, 0.90, 0.94))
	T.caja("piedra", Vector3(-0.68, 0.84, 0.60), Vector3(0.20, 0.90, 0.97), piedra * 1.08)
	E.almenas(Vector3(-0.66, 0.90, 0.64), Vector3(0.18, 0.90, 0.95), 0.11, 0.0)
	for x: float in [-0.74, 0.26]: # torres octogonales
		var p := Vector3(x, 0.03, 0.92)
		T.parte("muro")
		T.cilindro("piedra", p, 0.215, 0.205, 0.10, piedra * 0.9, 8)
		T.cilindro("piedra", p + Y * 0.10, 0.19, 0.18, 1.06, piedra, 8, true)
		T.cilindro("piedra", p + Y * 1.10, 0.18, 0.225, 0.06, piedra * 0.95, 8)
		T.cilindro("piedra", p + Y * 1.16, 0.225, 0.225, 0.07, piedra * 1.06, 8)
		T.parte("techo")
		T.torno("acero", Transform3D(Basis(), p + Y * 1.23), [[0.0, 0.225, 0.225], [0.10, 0.15, 0.15], [0.60, 0.010, 0.010]], plomo, 8)
		T.parte("detalle")
		T.viga(p + Y * 1.80, p + Y * 1.96, 0.014, E.ORO, "oro")
		T.bola("oro", Transform3D(Basis(), p + Y * 1.86), Vector3.ONE * 0.022, E.ORO, 7)
		for g: float in [PI / 4]:
			var n := Vector3(cos(g), 0, sin(g))
			for y: float in [0.46, 0.84]:
				E.placa("vidrio", p + n * 0.172 + Y * y, Vector3(n.z, 0, -n.x), n, 0.05, 0.13, 0.014, E.NEGRO)
		T.cilindro("equipo", p + Y * 1.0, 0.188, 0.188, 0.06, Piezas.EQUIPO, 8)
	E.arco(Vector3(-0.24, 0.03, 0.945), X, Z, 0.40, 0.62, Color(0.20, 0.15, 0.11), false, "vidrio", Color(0.92, 0.88, 0.78))
	E.puerta(Vector3(-0.24, 0.03, 0.95), X, Z, 0.28, 0.42)
	E.placa("oro", Vector3(-0.24, 0.755, 0.95), X, Z, 0.40, 0.085, 0.014, E.ORO)
	E.placa("equipo", Vector3(-0.24, 0.755, 0.962), X, Z, 0.35, 0.050, 0.014, Piezas.EQUIPO)
	# quiosco del patio
	var k := Vector3(0.66, 0.03, 0.14)
	T.parte("muro")
	T.cilindro("cal", k, 0.32, 0.32, 0.08, Color(0.88, 0.85, 0.78), 8)
	T.cilindro("cal", k + Y * 0.08, 0.21, 0.21, 0.38, Color(0.14, 0.38, 0.54), 8)
	for i in 8:
		var a := TAU * i / 8 + PI / 8
		T.cilindro("cal", k + Vector3(cos(a) * 0.28, 0.08, sin(a) * 0.28), 0.018, 0.016, 0.38, Color(0.90, 0.88, 0.82), 8)
		var n := Vector3(cos(a - PI / 8), 0, sin(a - PI / 8))
		E.placa("vidrio", k + n * 0.198 + Y * 0.26, Vector3(n.z, 0, -n.x), n, 0.08, 0.20, 0.010, Color(0.90, 0.80, 0.56))
	T.parte("techo")
	T.cilindro("acero", k + Y * 0.46, 0.39, 0.17, 0.10, plomo, 8)
	E.domo(k + Y * 0.56, 0.17, 0.16, plomo, "acero", 1.0, 8)
	T.parte("detalle")
	for q: Vector2 in [Vector2(-1.08, 0.10), Vector2(-0.78, 0.36), Vector2(-1.14, 0.46), Vector2(0.24, 0.36), Vector2(0.16, -0.16)]:
		E.cipres(Vector3(q.x, 0.03, q.y), 0.72)
	for i in 6:
		T.mata(Vector3(0.50 + i * 0.14, 0.03, 1.16), 0.065, Color(0.22, 0.42, 0.13), 20, [Color(0.86, 0.20, 0.14), Color(0.94, 0.80, 0.24)][i % 2])
		T.mata(Vector3(-1.30 + i * 0.10, 0.03, 1.16), 0.065, Color(0.22, 0.42, 0.13), 20, [Color(0.86, 0.20, 0.14), Color(0.94, 0.80, 0.24)][i % 2])
	E.bandera(Vector3(-0.24, 1.0, 0.78), 0.58)
	T.andamio(Vector3(-0.9, 0, 1.12), Vector3(0.4, 0, 1.12), Z * 0.14, 1.2)


## Palacio de Dolmabahçe: fachada blanca de mármol al agua, salón central de cubierta alta, portada ornamentada y jardín.
func _dolmabahce() -> void:
	T.alto_muro = 1.3
	T.alto_techo = 2.1
	var blanco := Color(0.93, 0.91, 0.86)
	var plomo := Color(0.46, 0.52, 0.56)
	E.S.muro_c = [blanco]
	E.S.marco = Color(0.86, 0.80, 0.68)
	E.S.techo_c = [plomo, plomo * 1.06, plomo * 0.94]
	E.S.techo = "pizarra"
	E.S.lima_c = plomo * 0.85
	T.parte("cimiento")
	T.caja("hoja", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 0.96), Color(0.30, 0.46, 0.18))
	T.caja("vidrio", Vector3(-1.42, 0, 1.06), Vector3(1.42, 0.012, 1.42), Color(0.10, 0.34, 0.42))
	T.caja("cal", Vector3(-1.42, 0, 0.94), Vector3(1.42, 0.10, 1.08), Color(0.82, 0.79, 0.72))
	T.caja("cal", Vector3(-0.40, 0.03, 0.30), Vector3(0.16, 0.036, 0.96), Color(0.80, 0.76, 0.67))
	for q: Array in [[Vector3(-1.32, 0.03, -1.06), Vector3(-0.54, 0.86, -0.16)], [Vector3(0.30, 0.03, -1.06), Vector3(1.08, 0.86, -0.16)]]: # alas
		E.zocalo(q[0], q[1], 0.10, [blanco * 0.86, blanco * 0.82, blanco * 0.90, blanco * 0.84])
		E.nave((q[0] as Vector3) + Y * 0.07, q[1], X, 0.36)
		T.parte("muro")
		for y: float in [0.45, 0.82]:
			T.caja("cal", Vector3(q[0].x - 0.02, y, q[1].z), Vector3(q[1].x + 0.04, y + 0.045, q[1].z + 0.045), E.S.marco)
			T.caja("cal", Vector3(q[1].x, y, q[0].z), Vector3(q[1].x + 0.045, y + 0.045, q[1].z + 0.045), E.S.marco)
		T.parte("detalle")
		for i in 4:
			var x: float = q[0].x + 0.12 + i * 0.18
			for y: float in [0.27, 0.65]:
				E.ventana(Vector3(x, y, -0.145), X, Z, 0.11, 0.24)
			T.cilindro("cal", Vector3(x + 0.09, 0.10, -0.13), 0.018, 0.016, 0.72, blanco, 8)
	for z: float in [-0.30, -0.52, -0.74, -0.96]:
		for y: float in [0.27, 0.65]:
			E.ventana(Vector3(1.095, y, z), -Z, X, 0.11, 0.24)
	# salón central
	E.nave(Vector3(-0.56, 0.05, -1.16), Vector3(0.32, 1.14, 0.06), X, 0.40)
	T.parte("muro")
	for y: float in [0.62, 1.10]:
		T.caja("cal", Vector3(-0.59, y, 0.06), Vector3(0.36, y + 0.055, 0.11), E.S.marco)
		T.caja("cal", Vector3(0.32, y, -1.16), Vector3(0.37, y + 0.055, 0.11), E.S.marco)
	T.caja("cal", Vector3(-0.36, 1.12, 0.02), Vector3(0.12, 1.36, 0.10), blanco) # peineta
	T.torno("cal", Transform3D(Basis(X, PI / 2), Vector3(-0.12, 1.36, 0.02)), [[0.0, 0.16, 0.16], [0.08, 0.16, 0.16], [0.081, 0.01, 0.01]], blanco, 20)
	T.parte("detalle")
	T.torno("oro", Transform3D(Basis(X, PI / 2), Vector3(-0.12, 1.36, 0.10)), [[0.0, 0.11, 0.11], [0.014, 0.10, 0.10], [0.015, 0.01, 0.01]], E.ORO, 18)
	E.placa("equipo", Vector3(-0.12, 1.36, 0.118), X, Z, 0.10, 0.10, 0.012, Piezas.EQUIPO)
	for i in 4:
		var x := -0.42 + i * 0.20
		E.ventana(Vector3(x, 0.88, 0.075), X, Z, 0.12, 0.30)
	for i in 5:
		for s: float in [-0.014, 0.014]:
			T.cilindro("cal", Vector3(-0.52 + i * 0.20 + s, 0.68, 0.10), 0.013, 0.012, 0.42, blanco, 7)
	E.arco(Vector3(-0.12, 0.05, 0.075), X, Z, 0.28, 0.50, Color(0.18, 0.22, 0.28), false, "vidrio", E.ORO)
	E.puerta(Vector3(-0.12, 0.05, 0.09), X, Z, 0.18, 0.36)
	for x: float in [-0.42, 0.18]:
		E.ventana(Vector3(x, 0.36, 0.075), X, Z, 0.12, 0.30)
	for z: float in [-0.06]:
		E.ventana(Vector3(0.335, 0.90, z), -Z, X, 0.11, 0.26)
	_gradas(Vector3(-0.12, 0.08, 0.10), 0.50, 0.05, blanco * 0.92, 3, 0.06)
	E.bandera(Vector3(-0.12, 1.34, -0.55), 0.74)
	# portada del muelle
	var g := Vector3(-0.12, 0.10, 1.0)
	T.parte("muro")
	for s: float in [-1.0, 1.0]:
		T.caja("cal", g + Vector3(s * 0.24 - 0.06, 0, -0.06), g + Vector3(s * 0.24 + 0.06, 0.62, 0.06), blanco)
		T.caja("cal", g + Vector3(s * 0.24 - 0.08, 0.62, -0.08), g + Vector3(s * 0.24 + 0.08, 0.67, 0.08), E.S.marco)
		E.domo(g + Vector3(s * 0.24, 0.67, 0), 0.06, 0.08, E.ORO, "oro", 1.0, 0, false)
		for k in 2:
			T.cilindro("cal", g + Vector3(s * 0.24 + (k * 2 - 1) * 0.035, 0.05, 0.072), 0.012, 0.011, 0.54, blanco, 7)
	T.parte("detalle")
	for i in 9: # arco calado
		var a := PI * (i + 0.5) / 9
		T.bloque("cal", Transform3D(Basis(Z, a), g + Vector3(cos(a) * 0.19, 0.48 + sin(a) * 0.16, 0)), Vector3(0.07, 0.075, 0.08), blanco)
	T.torno("oro", Transform3D(Basis(X, PI / 2), g + Vector3(0, 0.74, -0.01)), [[0.0, 0.06, 0.06], [0.03, 0.06, 0.06], [0.031, 0.01, 0.01]], E.ORO, 14)
	for i in 5: # reja
		T.viga(g + Vector3(-0.14 + i * 0.07, 0, 0), g + Vector3(-0.14 + i * 0.07, 0.42, 0), 0.014, Piezas.EQUIPO, "equipo")
	T.viga(g + Vector3(-0.17, 0.40, 0), g + Vector3(0.17, 0.40, 0), 0.020, Piezas.EQUIPO, "equipo")
	T.viga(g + Vector3(-0.17, 0.10, 0), g + Vector3(0.17, 0.10, 0), 0.020, Piezas.EQUIPO, "equipo")
	for i in 22: # balaustrada
		var x := -1.38 + i * 0.13
		if absf(x + 0.12) > 0.34:
			T.viga(Vector3(x, 0.10, 1.0), Vector3(x, 0.26, 1.0), 0.030, blanco, "cal")
	T.viga(Vector3(-1.40, 0.27, 1.0), Vector3(-0.42, 0.27, 1.0), 0.032, blanco, "cal")
	T.viga(Vector3(0.18, 0.27, 1.0), Vector3(1.40, 0.27, 1.0), 0.032, blanco, "cal")
	var f := Vector3(0.74, 0.03, 0.42) # fuente de los cisnes
	T.cilindro("cal", f, 0.24, 0.24, 0.06, blanco, 18)
	T.cilindro("vidrio", f + Y * 0.061, 0.20, 0.20, 0.003, Color(0.16, 0.46, 0.54), 18)
	T.cilindro("cal", f + Y * 0.06, 0.03, 0.02, 0.14, blanco, 8)
	T.cilindro("cal", f + Y * 0.20, 0.03, 0.09, 0.03, blanco, 12)
	T.miembro("vidrio", f + Y * 0.23, f + Y * 0.40, 0.012, 0.005, Color(0.80, 0.90, 0.94))
	for q: Vector2 in [Vector2(-1.22, 0.24), Vector2(-0.62, 0.62), Vector2(1.26, 0.20), Vector2(0.36, 0.66)]:
		E.cipres(Vector3(q.x, 0.03, q.y), 0.66)
	for i in 6:
		T.mata(Vector3(-1.16 + i * 0.09, 0.03, 0.58), 0.060, Color(0.22, 0.42, 0.13), 18, Color(0.86, 0.22, 0.30))
		T.mata(Vector3(0.52 + i * 0.09, 0.03, 0.76), 0.060, Color(0.22, 0.42, 0.13), 18, Color(0.86, 0.22, 0.30))
	E.farola(Vector3(-0.92, 0.10, 0.92))
	E.farola(Vector3(1.10, 0.10, 0.92))
	T.andamio(Vector3(-1.3, 0, 0.0), Vector3(1.08, 0, 0.0), Z * 0.20, 1.0)


## Torre de Çamlıca: fuste curvado que se ensancha en dos bulbos de cristal, con antena, sobre una colina ajardinada.
func _camlica() -> void:
	T.alto_muro = 1.8
	T.alto_techo = 3.4
	var claro := Color(0.86, 0.88, 0.90)
	T.parte("cimiento")
	T.torno("hoja", Transform3D(), [[0.0, 1.40, 1.40], [0.14, 1.28, 1.28], [0.24, 0.90, 0.90], [0.26, 0.01, 0.01]], Color(0.28, 0.44, 0.17), 34, 0.02)
	T.cilindro("cal", Y * 0.22, 0.86, 0.84, 0.05, Color(0.70, 0.69, 0.66), 34)
	for i in 6: # escalinata
		T.caja("cal", Vector3(-0.22, 0.0, 0.80 + i * 0.085), Vector3(0.22, 0.27 - i * 0.040, 0.885 + i * 0.085), T.tono(Color(0.80, 0.78, 0.73), 0.03))
	T.parte("muro")
	T.torno("cal", Transform3D(Basis(), Y * 0.26), [[0.0, 0.62, 0.62], [0.05, 0.60, 0.60], [0.16, 0.44, 0.44], [0.20, 0.30, 0.30]], claro, 30)
	T.torno("vidrio", Transform3D(Basis(), Y * 0.31), [[0.0, 0.615, 0.615], [0.07, 0.575, 0.575]], Color(0.14, 0.30, 0.38), 30)
	# perfil: cuello, bulbo grande, cintura, bulbo pequeño
	var perfil := func(k: float) -> float:
		return 0.17 + 0.13 * exp(-pow((k - 0.60) / 0.16, 2.0)) + 0.07 * exp(-pow((k - 0.0) / 0.13, 2.0)) - 0.10 * smoothstep(0.72, 1.0, k) + 0.075 * exp(-pow((k - 0.86) / 0.07, 2.0))
	var h := 2.05
	var n := 41
	for i in n: # plantas de cristal con cornisas claras
		var k0 := float(i) / n
		var k1 := float(i + 1) / n
		var r0: float = perfil.call(k0)
		var r1: float = perfil.call(k1)
		T.cilindro("vidrio", Y * (0.42 + h * k0), r0, r1, h / n + 0.002, Color(0.10, 0.28, 0.38), 26)
		if i % 2 == 0 and k0 > 0.34:
			T.cilindro("cal", Y * (0.42 + h * k0), r0 + 0.014, r0 + 0.014, 0.018, claro, 26)
	T.parte("detalle")
	for i in 5: # costillas en espiral
		var antes := Vector3.INF
		for j in 32:
			var k := j / 31.0
			var a := TAU * i / 5 + k * 2.3
			var r: float = float(perfil.call(k)) + 0.012
			var q := Vector3(cos(a) * r, 0.42 + h * k, sin(a) * r)
			if antes != Vector3.INF:
				T.viga(antes, q, 0.044, claro, "cal")
			antes = q
	for k: float in [0.52, 0.68]:
		var r: float = perfil.call(k)
		T.cilindro("equipo", Y * (0.42 + h * k), r + 0.028, r + 0.028, 0.040, Piezas.EQUIPO, 28)
	T.cilindro("cal", Y * (0.42 + h), 0.085, 0.05, 0.08, claro, 14)
	for i in 6: # antena roja y blanca
		T.cilindro("acero", Y * (0.50 + h + i * 0.075), 0.032 - i * 0.004, 0.028 - i * 0.004, 0.075, Color(0.80, 0.14, 0.10) if i % 2 == 0 else Color(0.92, 0.92, 0.92), 8)
	E.puerta(Vector3(0, 0.28, 0.60), X, Z, 0.24, 0.24)
	T.caja("equipo", Vector3(-0.24, 0.50, 0.44), Vector3(0.24, 0.54, 0.74), Piezas.EQUIPO)
	for i in 5:
		var a := 0.35 + i * 0.22 if i < 2 else 2.1 + (i - 2) * 0.24
		E.bandera(Vector3(cos(a) * 0.80, 0.27, sin(a) * 0.80), 0.62)
	for q: Vector3 in [Vector3(-1.04, 0.17, 0.36), Vector3(-0.92, 0.18, 0.72), Vector3(1.08, 0.17, 0.10), Vector3(0.98, 0.18, -0.42), Vector3(0.56, 0.17, 0.98)]:
		E.cipres(q, 0.56)
	for q: Vector3 in [Vector3(-1.18, 0.14, -0.10), Vector3(0.98, 0.17, 0.62)]:
		E.arbol(q, 0.40)
	P.coche(Vector3(-0.62, 0.12, 1.08))
	T.andamio(Vector3(-0.4, 0.26, 0.5), Vector3(0.4, 0.26, 0.5), Z * 0.14, 1.8)
