extends RefCounted
## Casa de los japoneses en las seis edades: casa de foso Jomon, casa elevada Yamato, casa señorial de madera y papel, casa de
## mercader de Edo, casa Meiji de tablas pintadas y vivienda moderna.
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
		r["building/house_japon" + ("" if e == 1 else "_age%d" % e)] = {}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_jomon", "_yamato", "_shoin", "_machiya", "_meiji", "_moderna"][E.edad - 1])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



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


func _pino(p: Vector3, alto: float) -> void: # pino de copas en nubes
	var antes := p
	for i in 4:
		var q := p + Vector3(0.07 * sin(i * 2.0 + 1.0), alto * (i + 1) / 4.6, 0.05 * cos(i * 1.7))
		T.miembro("madera", antes, q, 0.034 - i * 0.006, 0.028 - i * 0.006, Color(0.30, 0.20, 0.14))
		antes = q
	for i in 5:
		var a := i * 2.2
		var q := p + Vector3(cos(a) * alto * 0.24 * (1.0 if i < 4 else 0.0), alto * (0.48 + 0.12 * i), sin(a) * alto * 0.24 * (1.0 if i < 4 else 0.0))
		for k in 3:
			T.mata(q + Vector3(cos(k * 2.1), 0, sin(k * 2.1)) * alto * 0.09, alto * 0.13, T.tono(Color(0.16, 0.32, 0.14), 0.10), 30)


func _linterna(p: Vector3, k := 1.0) -> void: # linterna de piedra
	var c := Color(0.56, 0.56, 0.53)
	T.cilindro("piedra", p, 0.055 * k, 0.045 * k, 0.03 * k, c, 6)
	T.cilindro("piedra", p + Y * 0.03 * k, 0.022 * k, 0.020 * k, 0.12 * k, c, 8)
	T.cilindro("piedra", p + Y * 0.15 * k, 0.05 * k, 0.05 * k, 0.015 * k, c, 6)
	T.cilindro("luz", p + Y * 0.165 * k, 0.030 * k, 0.030 * k, 0.05 * k, Color(0.95, 0.74, 0.36), 6)
	T.cilindro("piedra", p + Y * 0.215 * k, 0.075 * k, 0.012 * k, 0.05 * k, c * 0.9, 6)


## Casa de foso con paja hasta el suelo, vasijas de cuerda, percha de pescado, mortero y montón de conchas.
func _jomon() -> void:
	T.alto_muro = 0.30
	T.alto_techo = 1.0
	E.choza(Vector3(-0.14, 0, -0.18), 0.68, 1.16, 1.2)
	T.parte("detalle")
	for q: Array in [[Vector3(0.62, 0, 0.36), 0.8], [Vector3(0.76, 0, 0.24), 0.6]]: # vasijas de borde llameante
		var k: float = q[1]
		T.torno("cal", Transform3D(Basis(), q[0]), [[0.0, 0.05 * k, 0.05 * k], [0.12 * k, 0.085 * k, 0.085 * k], [0.18 * k, 0.07 * k, 0.07 * k], [0.24 * k, 0.12 * k, 0.12 * k]], Color(0.50, 0.30, 0.19), 12, 0.02)
		T.cilindro("vidrio", q[0] + Y * 0.241 * k, 0.09 * k, 0.09 * k, 0.003, E.NEGRO, 10)
		for i in 4:
			var a := TAU * i / 4 + 0.4
			T.bola("cal", Transform3D(Basis(), q[0] + Vector3(cos(a) * 0.11 * k, 0.27 * k, sin(a) * 0.11 * k)), Vector3(0.028, 0.045, 0.028) * k, Color(0.56, 0.34, 0.21), 7)
	var a0 := Vector3(0.24, 0, 0.84)
	var a1 := Vector3(0.74, 0, 0.62)
	for q: Vector3 in [a0, a1]:
		T.viga(q, q + Y * 0.40, 0.028, Piezas.TABLA)
	T.viga(a0 + Y * 0.38, a1 + Y * 0.38, 0.022, Piezas.TABLA)
	for i in 6: # pescado
		var p := a0.lerp(a1, (i + 0.5) / 6) + Y * 0.28
		T.bola("acero", Transform3D(Basis(Y, 0.4), p), Vector3(0.022, 0.065, 0.012), Color(0.62, 0.60, 0.56), 8)
		T.miembro("acero", p - Y * 0.06, p - Y * 0.095, 0.006, 0.020, Color(0.52, 0.50, 0.47))
	P.hoguera(Vector3(0.02, 0, 0.78), 0.08)
	for i in 26: # conchas
		var g := i * 2.4
		var rr := 0.022 * sqrt(i)
		T.bola("cal", Transform3D(Basis(Y, g), Vector3(-0.66 + cos(g) * rr, 0.045 - rr * 0.25, 0.68 + sin(g) * rr)), Vector3(0.026, 0.014, 0.020), T.tono(Color(0.86, 0.82, 0.74), 0.10), 6)
	var m := Vector3(-0.36, 0, 0.80) # mortero
	T.cilindro("madera", m, 0.06, 0.07, 0.11, Piezas.TABLA * 1.2, 10, true)
	T.viga(m + Y * 0.08, m + Vector3(0.07, 0.34, 0.03), 0.024, Piezas.TABLA * 1.4)
	E.arbol(Vector3(0.70, 0, -0.64), 0.60, Color(0.38, 0.44, 0.13)) # castaño
	P.lena(Vector3(-0.84, 0, 0.36), 3, 0.24)
	_matas([Vector2(-0.88, 0.06), Vector2(0.88, 0.0), Vector2(0.20, -0.88)])
	P.humo(Vector3(-0.14, 1.06, -0.18), 0.06)
	T.andamio(Vector3(-0.70, 0, 0.40), Vector3(0.40, 0, 0.40), Z * 0.12, 0.34)


## Casa elevada sobre postes, con tablas cruzadas en la cumbrera, escala, arrozal y portal de madera.
func _yamato() -> void:
	T.alto_muro = 0.78
	T.alto_techo = 1.5
	T.parte("cimiento")
	for x in 4:
		for z in 3:
			T.cilindro("madera", Vector3(-0.70 + x * 0.34, 0, -0.68 + z * 0.38), 0.038, 0.034, 0.32, E.S.marco, 9)
	T.caja("madera", Vector3(-0.80, 0.30, -0.78), Vector3(0.42, 0.35, 0.28), E.S.muro_c[1])
	E.nave(Vector3(-0.68, 0.35, -0.68), Vector3(0.30, 0.80, 0.06), X)
	T.parte("detalle")
	E.puerta(Vector3(-0.19, 0.35, 0.075), X, Z, 0.24, 0.36)
	for x: float in [-0.50, 0.12]:
		E.ventana(Vector3(x, 0.58, 0.075), X, Z, 0.14, 0.14)
	E.placa("equipo", Vector3(0.325, 0.86, -0.31), -Z, X, 0.24, 0.24, 0.02, Piezas.EQUIPO)
	for x in 7: # barandilla
		var px := -0.78 + x * 0.196
		if absf(px + 0.19) > 0.14:
			T.viga(Vector3(px, 0.35, 0.26), Vector3(px, 0.50, 0.26), 0.022, E.S.marco)
	T.viga(Vector3(-0.80, 0.50, 0.26), Vector3(-0.34, 0.50, 0.26), 0.022, E.S.marco)
	T.viga(Vector3(-0.04, 0.50, 0.26), Vector3(0.42, 0.50, 0.26), 0.022, E.S.marco)
	T.viga(Vector3(0.40, 0.50, 0.26), Vector3(0.40, 0.50, -0.78), 0.022, E.S.marco)
	for z in 5:
		T.viga(Vector3(0.40, 0.35, 0.22 - z * 0.24), Vector3(0.40, 0.50, 0.22 - z * 0.24), 0.022, E.S.marco)
	for i in 5: # escala
		T.caja("madera", Vector3(-0.29, 0.0, 0.28 + i * 0.055), Vector3(-0.09, 0.30 - i * 0.06, 0.335 + i * 0.055), T.tono(E.S.muro_c[2], 0.08))
	# arrozal
	T.caja("tierra", Vector3(0.22, 0, 0.46), Vector3(0.88, 0.035, 0.88), Color(0.36, 0.27, 0.17), 0.01)
	T.caja("vidrio", Vector3(0.27, 0.034, 0.51), Vector3(0.83, 0.038, 0.83), Color(0.26, 0.38, 0.36))
	for i in 6:
		for j in 4:
			T.mata(Vector3(0.32 + i * 0.092, 0.035, 0.55 + j * 0.080), 0.045, T.tono(Color(0.42, 0.60, 0.18), 0.10), 12)
	# portal
	var t := Vector3(-0.62, 0, 0.72)
	for s: float in [-0.15, 0.15]:
		T.cilindro("madera", t + X * s, 0.026, 0.023, 0.50, E.S.marco * 1.2, 9)
	T.miembro("madera", t + Vector3(-0.23, 0.50, 0), t + Vector3(0.23, 0.50, 0), 0.026, 0.026, E.S.marco * 1.2)
	T.viga(t + Vector3(-0.16, 0.40, 0), t + Vector3(0.16, 0.40, 0), 0.024, E.S.marco * 1.2)
	E.tapiz(t + Vector3(0, 0.38, 0.02), X, Z, 0.17, 0.12)
	P.tinaja(Vector3(0.62, 0, 0.26), 0.07, Color(0.54, 0.32, 0.20))
	P.tinaja(Vector3(0.76, 0, 0.16), 0.055, Color(0.54, 0.32, 0.20))
	E.arbol(Vector3(0.70, 0, -0.58), 0.62, Color(0.24, 0.42, 0.13))
	_matas([Vector2(-0.86, 0.46), Vector2(0.86, -0.14), Vector2(0.0, 0.84)])
	T.andamio(Vector3(-0.68, 0, 0.30), Vector3(0.30, 0, 0.30), Z * 0.14, 0.7)


## Casa señorial de madera oscura y papel, con galería, jardín de grava, estanque y arce rojo.
func _shoin() -> void:
	T.alto_muro = 0.66
	T.alto_techo = 1.35
	T.parte("cimiento")
	for x in 5:
		for z in 4:
			T.cilindro("piedra", Vector3(-0.78 + x * 0.30, 0, -0.80 + z * 0.33), 0.035, 0.030, 0.10, Piezas.PIEDRA[0], 8)
	T.caja("madera", Vector3(-0.88, 0.09, -0.86), Vector3(0.50, 0.14, 0.26), Color(0.44, 0.30, 0.19))
	for i in 17:
		T.viga(Vector3(-0.86 + i * 0.084, 0.142, 0.08), Vector3(-0.86 + i * 0.084, 0.142, 0.25), 0.010, Color(0.24, 0.16, 0.10))
	E.nave(Vector3(-0.74, 0.14, -0.74), Vector3(0.36, 0.66, 0.06), X)
	E.galeria(Vector3(-0.80, 0.14, 0.06), X, Z, 1.24, 0.46, 4, 0.16)
	T.parte("detalle")
	for i in 5: # puertas correderas de papel
		var x := -0.63 + i * 0.22
		if i == 2:
			E.puerta(Vector3(x, 0.14, 0.075), X, Z, 0.19, 0.38)
		else:
			E.ventana(Vector3(x, 0.35, 0.07), X, Z, 0.17, 0.36)
	for z: float in [-0.14, -0.38, -0.62]:
		E.ventana(Vector3(0.375, 0.37, z), -Z, X, 0.17, 0.30)
	T.caja("piedra", Vector3(-0.32, 0, 0.27), Vector3(-0.06, 0.06, 0.37), Piezas.PIEDRA[2])
	E.tapiz(Vector3(-0.47, 0.58, 0.225), X, Z, 0.22, 0.13) # cortinilla
	E.tapiz(Vector3(0.12, 0.58, 0.225), X, Z, 0.22, 0.13)
	# jardín
	T.cilindro("cal", Vector3(0.28, 0, 0.62), 0.28, 0.27, 0.014, Color(0.80, 0.78, 0.71), 26)
	for r: float in [0.13, 0.18, 0.23]:
		P.aro(Vector3(0.28, 0.014, 0.62), r, 0.008, Color(0.64, 0.62, 0.56), "cal")
	T.penasco(Vector3(0.28, 0, 0.60), Vector3(0.09, 0.15, 0.07), Color(0.40, 0.42, 0.41), "piedra", 0.3)
	T.penasco(Vector3(0.37, 0, 0.66), Vector3(0.05, 0.07, 0.05), Color(0.46, 0.47, 0.45))
	_ciruelo(Vector3(0.68, 0, -0.20), 0.62, Color(0.68, 0.16, 0.08)) # arce
	_pino(Vector3(-0.68, 0, 0.60), 0.60)
	_linterna(Vector3(-0.24, 0, 0.66), 1.1)
	for i in 6: # cerca de bambú
		T.viga(Vector3(0.84, 0, 0.84 - i * 0.12), Vector3(0.84, 0.22, 0.84 - i * 0.12), 0.022, Color(0.62, 0.54, 0.28))
	for y: float in [0.08, 0.17]:
		T.viga(Vector3(0.845, y, 0.86), Vector3(0.845, y, 0.22), 0.016, Color(0.54, 0.46, 0.24))
	for q: Vector2 in [Vector2(0.62, 0.42), Vector2(-0.44, 0.82), Vector2(0.60, 0.84)]:
		T.mata(Vector3(q.x, 0, q.y), 0.10, Color(0.18, 0.34, 0.12), 60)
	T.andamio(Vector3(-0.74, 0, 0.26), Vector3(0.36, 0, 0.26), Z * 0.14, 0.64)


## Casa de mercader de Edo: tienda con cortinas, planta alta enrejada, almacén blanco y tinas de sake.
func _machiya() -> void:
	T.alto_muro = 0.92
	T.alto_techo = 1.6
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.88, 0, -0.84), Vector3(0.88, 0.05, 0.24), Color(0.46, 0.45, 0.42))
	E.nave(Vector3(-0.78, 0.05, -0.74), Vector3(0.26, 0.94, 0.06), X)
	T.parte("detalle")
	for x in 13: # celosía de la planta alta
		T.viga(Vector3(-0.72 + x * 0.077, 0.64, 0.085), Vector3(-0.72 + x * 0.077, 0.86, 0.085), 0.016, E.S.marco * 1.6)
	E.placa("vidrio", Vector3(-0.26, 0.75, 0.06), X, Z, 0.96, 0.21, 0.012, Color(0.12, 0.10, 0.09))
	E.placa("vidrio", Vector3(-0.26, 0.26, 0.06), X, Z, 0.92, 0.38, 0.020, Color(0.10, 0.08, 0.07)) # tienda abierta
	T.caja("madera", Vector3(-0.72, 0.05, 0.06), Vector3(-0.36, 0.15, 0.17), Color(0.48, 0.33, 0.20))
	for i in 3:
		T.caja("tela", Vector3(-0.70 + i * 0.11, 0.15, 0.08), Vector3(-0.62 + i * 0.11, 0.19, 0.15), [Color(0.72, 0.26, 0.18), Color(0.86, 0.80, 0.60), Color(0.30, 0.44, 0.34)][i])
	E.S.forma = "dos"
	T.parte("techo") # alero de la tienda
	T.faldon(Vector3(-0.84, 0.62, 0.06), X, (Z * 0.26 - Y * 0.12).normalized(), 1.16, 0.29, E.S.techo_c, 0.05, 0.055)
	T.parte("detalle")
	for x: float in [-0.80, -0.26, 0.28]:
		T.viga(Vector3(x, 0.05, 0.30), Vector3(x, 0.51, 0.30), 0.030, E.S.marco * 1.4)
	for i in 5: # cortinas
		T.bloque("equipo", Transform3D(Basis(), Vector3(-0.66 + i * 0.20, 0.42, 0.285)), Vector3(0.185, 0.16, 0.012), Piezas.EQUIPO * (1.0 if i % 2 else 0.86), 0.004)
	E.farol(Vector3(0.20, 0.34, 0.34), 0.045, Color(0.92, 0.80, 0.56))
	T.bloque("equipo", Transform3D(Basis(), Vector3(-0.80, 0.80, 0.16)), Vector3(0.10, 0.30, 0.014), Piezas.EQUIPO) # rótulo
	E.ventana(Vector3(0.275, 0.72, -0.34), -Z, X, 0.20, 0.18)
	# almacén encalado
	E.S.forma = "irimoya"
	E.nave(Vector3(0.36, 0.05, -0.70), Vector3(0.80, 0.70, -0.06), Z, 0.85)
	T.parte("detalle")
	E.puerta(Vector3(0.58, 0.05, -0.045), X, Z, 0.20, 0.32)
	E.ventana(Vector3(0.815, 0.50, -0.38), -Z, X, 0.14, 0.14)
	for q: Array in [[Vector3(0.52, 0.03, 0.34), 0.0], [Vector3(0.70, 0.03, 0.30), 0.0], [Vector3(0.61, 0.20, 0.32), 0.0]]: # toneles de sake
		T.cilindro("paja", q[0], 0.082, 0.082, 0.16, Color(0.82, 0.72, 0.48), 14, true)
		P.aro(q[0] + Y * 0.04, 0.084, 0.012, Color(0.60, 0.48, 0.28), "tela")
		P.aro(q[0] + Y * 0.12, 0.084, 0.012, Color(0.60, 0.48, 0.28), "tela")
		T.bola("equipo", Transform3D(Basis(Y, 0.78), q[0] + Vector3(0.054, 0.08, 0.054)), Vector3(0.036, 0.040, 0.012), Piezas.EQUIPO, 10)
	E.pozo(Vector3(-0.62, 0, 0.66))
	_pino(Vector3(0.74, 0, 0.66), 0.56)
	_linterna(Vector3(0.40, 0, 0.72), 1.0)
	E.saco(Vector3(-0.18, 0, 0.60), 0.065, Color(0.80, 0.70, 0.46))
	E.saco(Vector3(-0.06, 0, 0.66), 0.065, Color(0.80, 0.70, 0.46))
	_matas([Vector2(-0.86, 0.40), Vector2(0.10, 0.84), Vector2(0.88, 0.40)])
	T.andamio(Vector3(-0.78, 0, 0.30), Vector3(0.80, 0, 0.30), Z * 0.14, 0.9)


## Casa Meiji de tablas pintadas con porche de columnas, mirador octogonal y cubierta de teja japonesa.
func _meiji() -> void:
	T.alto_muro = 0.98
	T.alto_techo = 1.6
	var blanco: Color = E.S.marco
	T.parte("cimiento")
	T.caja("hoja", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.022, 0.90), Color(0.27, 0.42, 0.15))
	T.caja("cal", Vector3(-0.32, 0.02, 0.30), Vector3(0.0, 0.030, 0.90), Color(0.72, 0.67, 0.56))
	var a := Vector3(-0.72, 0.02, -0.76)
	var b := Vector3(0.40, 1.0, 0.04)
	E.zocalo(a, b, 0.10)
	E.nave(a + Y * 0.08, b, X)
	T.parte("muro")
	for y: float in [0.52, 0.95]:
		T.caja("cal", Vector3(a.x - 0.01, y, b.z), Vector3(b.x + 0.035, y + 0.045, b.z + 0.035), blanco)
		T.caja("cal", Vector3(b.x, y, a.z), Vector3(b.x + 0.035, y + 0.045, b.z + 0.035), blanco)
	# porche con balcón
	T.caja("cal", Vector3(-0.42, 0.02, b.z), Vector3(0.10, 0.11, 0.34), Color(0.62, 0.60, 0.55))
	for x: float in [-0.39, 0.07]:
		T.cilindro("cal", Vector3(x, 0.11, 0.30), 0.026, 0.022, 0.42, blanco, 10)
	T.caja("cal", Vector3(-0.45, 0.52, b.z), Vector3(0.13, 0.57, 0.36), blanco)
	for i in 9:
		T.viga(Vector3(-0.43 + i * 0.0675, 0.57, 0.34), Vector3(-0.43 + i * 0.0675, 0.68, 0.34), 0.014, blanco, "cal")
	T.viga(Vector3(-0.44, 0.68, 0.34), Vector3(0.12, 0.68, 0.34), 0.020, blanco, "cal")
	T.viga(Vector3(0.12, 0.68, 0.34), Vector3(0.12, 0.68, 0.06), 0.020, blanco, "cal")
	T.parte("detalle")
	E.puerta(Vector3(-0.16, 0.11, b.z + 0.02), X, Z, 0.20, 0.34)
	for x: float in [-0.56, 0.25]:
		E.ventana(Vector3(x, 0.32, b.z + 0.02), X, Z, 0.15, 0.24)
	for x: float in [-0.56, -0.26, -0.04, 0.25]:
		E.ventana(Vector3(x, 0.76, b.z + 0.02), X, Z, 0.15, 0.24)
	for z: float in [-0.16, -0.52]:
		E.ventana(Vector3(b.x + 0.02, 0.76, z), -Z, X, 0.15, 0.24)
		E.ventana(Vector3(b.x + 0.02, 0.32, z), -Z, X, 0.15, 0.24)
	# mirador octogonal
	var t := Vector3(-0.16, 1.18, -0.36)
	T.parte("muro")
	T.cilindro("cal", t, 0.17, 0.17, 0.30, E.S.muro_c[0], 8)
	T.cilindro("cal", t + Y * 0.27, 0.20, 0.20, 0.035, blanco, 8)
	T.parte("techo")
	T.torno("teja", Transform3D(Basis(), t + Y * 0.30), [[0.0, 0.235, 0.235], [0.05, 0.16, 0.16], [0.14, 0.07, 0.07], [0.22, 0.008, 0.008]], E.S.techo_c[2], 8)
	T.parte("detalle")
	T.viga(t + Y * 0.50, t + Y * 0.62, 0.014, E.ORO, "oro")
	for g: float in [0.393, 1.178]:
		var n := Vector3(cos(g), 0, sin(g))
		E.placa("vidrio", t + n * 0.158 + Y * 0.14, Vector3(n.z, 0, -n.x), n, 0.075, 0.15, 0.012, Color(0.18, 0.28, 0.36))
	E.placa("equipo", Vector3(-0.16, 0.545, 0.36), X, Z, 0.50, 0.045, 0.014, Piezas.EQUIPO)
	E.bandera(Vector3(-0.16, 0.57, 0.33), 0.40)
	E.chimenea(Vector3(0.18, 1.12, -0.44), 0.32, 0.14, 1)
	P.cerca(Vector3(-0.88, 0.02, 0.86), Vector3(-0.36, 0.02, 0.86), 0.18, blanco)
	P.cerca(Vector3(0.04, 0.02, 0.86), Vector3(0.86, 0.02, 0.86), 0.18, blanco)
	_ciruelo(Vector3(0.62, 0.02, 0.44), 0.62)
	_pino(Vector3(-0.68, 0.02, 0.50), 0.54)
	_linterna(Vector3(0.22, 0.02, 0.60), 1.0)
	E.farola(Vector3(0.06, 0.02, 0.76))
	P.humo(Vector3(0.18, 1.46, -0.44), 0.05)
	T.andamio(Vector3(a.x, 0, b.z), Vector3(b.x, 0, b.z), Z * 0.38, 0.95)


## Vivienda moderna de volúmenes desplazados, listones de madera, terraza con placas solares y jardín pequeño.
func _moderna() -> void:
	T.alto_muro = 1.05
	T.alto_techo = 1.25
	var claro := Color(0.90, 0.90, 0.88)
	var gris: Color = E.S.muro_c[0]
	T.parte("cimiento")
	T.caja("cal", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.025, 0.90), Color(0.60, 0.60, 0.58))
	T.caja("hoja", Vector3(-0.86, 0.02, 0.36), Vector3(-0.24, 0.035, 0.86), Color(0.30, 0.44, 0.18))
	T.parte("muro")
	E.cuerpo(Vector3(-0.70, 0.03, -0.76), Vector3(0.50, 0.50, 0.04))
	T.caja("cal", Vector3(-0.78, 0.50, -0.78), Vector3(0.20, 0.98, 0.20), claro)
	T.caja("cal", Vector3(0.20, 0.50, -0.70), Vector3(0.62, 0.84, -0.10), gris * 0.62)
	T.caja("cal", Vector3(-0.50, 0.98, -0.70), Vector3(0.02, 1.24, -0.22), gris * 0.62)
	T.parte("detalle")
	for i in 14: # listones
		T.viga(Vector3(-0.72 + i * 0.036, 0.54, 0.215), Vector3(-0.72 + i * 0.036, 0.94, 0.215), 0.016, T.tono(E.S.marco * 1.35, 0.08))
	P.cristal(Vector3(-0.02, 0.74, 0.215), X, Z, 0.34, 0.32, 3)
	P.cristal(Vector3(0.215, 0.78, 0.05), -Z, X, 0.18, 0.24, 1)
	P.cristal(Vector3(0.635, 0.68, -0.40), -Z, X, 0.42, 0.18, 3)
	P.cristal(Vector3(-0.24, 1.12, -0.208), X, Z, 0.32, 0.14, 2)
	P.cristal(Vector3(-0.44, 0.28, 0.056), X, Z, 0.36, 0.30, 2)
	E.puerta(Vector3(0.02, 0.03, 0.056), X, Z, 0.18, 0.34)
	T.caja("equipo", Vector3(-0.80, 0.955, -0.80), Vector3(0.215, 1.0, 0.216), Piezas.EQUIPO)
	T.caja("equipo", Vector3(0.20, 0.82, -0.71), Vector3(0.632, 0.86, -0.09), Piezas.EQUIPO)
	T.caja("cal", Vector3(-0.77, 0.998, -0.77), Vector3(0.19, 1.004, 0.19), Color(0.46, 0.46, 0.46))
	for i in 3:
		T.bloque("vidrio", Transform3D(Basis(X, 0.35), Vector3(0.28 + i * 0.12, 0.93, -0.42)), Vector3(0.105, 0.012, 0.30), Color(0.08, 0.14, 0.30))
	for i in 5: # barandilla de la terraza
		T.viga(Vector3(-0.76 + i * 0.235, 1.0, 0.18), Vector3(-0.76 + i * 0.235, 1.12, 0.18), 0.012, claro, "acero")
	T.viga(Vector3(-0.76, 1.12, 0.18), Vector3(0.18, 1.12, 0.18), 0.012, claro, "acero")
	T.caja("cal", Vector3(0.26, 0.03, 0.06), Vector3(0.32, 0.50, 0.12), gris * 0.62) # cochera
	P.coche(Vector3(0.54, 0.03, 0.44))
	T.caja("cal", Vector3(-0.90, 0.02, 0.84), Vector3(-0.20, 0.17, 0.89), claro)
	_ciruelo(Vector3(-0.64, 0.03, 0.58), 0.52)
	_bambu(Vector3(-0.32, 0.03, 0.50), 0.44)
	T.penasco(Vector3(-0.46, 0.03, 0.72), Vector3(0.06, 0.06, 0.05), Color(0.44, 0.46, 0.45))
	T.viga(Vector3(0.82, 0.02, 0.84), Vector3(0.82, 0.92, 0.84), 0.030, Color(0.55, 0.55, 0.54), "cal") # poste con transformador
	T.viga(Vector3(0.70, 0.84, 0.84), Vector3(0.94, 0.84, 0.84), 0.020, Color(0.55, 0.55, 0.54), "cal")
	T.cilindro("acero", Vector3(0.76, 0.66, 0.84), 0.035, 0.035, 0.11, Color(0.62, 0.63, 0.64), 10)
	var v := Vector3(0.10, 0.03, 0.72) # máquina de bebidas
	T.caja("cal", v, v + Vector3(0.12, 0.26, 0.10), Color(0.80, 0.16, 0.12))
	E.placa("luz", v + Vector3(0.06, 0.17, 0.10), X, Z, 0.09, 0.10, 0.01, Color(0.86, 0.92, 0.95))
	T.andamio(Vector3(-0.70, 0, 0.22), Vector3(0.50, 0, 0.22), Z * 0.14, 1.0)
