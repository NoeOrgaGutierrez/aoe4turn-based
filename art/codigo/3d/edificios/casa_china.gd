extends RefCounted
## Casa de los chinos en las seis edades: cabaña de barro del Yangshao, salón de tierra apisonada, casa Song de columnas rojas, patio
## Ming de teja vidriada, casa de vecinos de ladrillo gris y torre de viviendas.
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
		r["building/house_china" + ("" if e == 1 else "_age%d" % e)] = {}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_yangshao", "_tapial", "_song", "_ming", "_shikumen", "_torre"][E.edad - 1])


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


## Cabaña redonda de barro y paja, vasijas pintadas, silo pequeño, mijo secándose y un cerdo en su corral.
func _yangshao() -> void:
	T.alto_muro = 0.36
	T.alto_techo = 1.05
	E.choza(Vector3(-0.18, 0, -0.20), 0.66, 1.18, 0.75)
	T.parte("muro")
	var s := Vector3(0.60, 0, -0.56) # silo sobre estacas
	for i in 4:
		T.viga(s + Vector3(cos(i * PI / 2 + 0.7), 0, sin(i * PI / 2 + 0.7)) * 0.14, s + Vector3(cos(i * PI / 2 + 0.7), 1.4, sin(i * PI / 2 + 0.7)) * 0.14, 0.032, Piezas.TABLA)
	T.cilindro("cal", s + Y * 0.18, 0.17, 0.19, 0.28, E.S.muro_c[0], 14, true)
	T.parte("techo")
	T.cono_paja(s + Y * 0.44, 0.27, 0.28, E.S.techo_c, 4)
	T.parte("detalle")
	for q: Array in [[Vector3(0.68, 0, 0.10), 0.085], [Vector3(0.80, 0, 0.24), 0.065], [Vector3(0.62, 0, 0.27), 0.055]]:
		_vasija(q[0], q[1])
	P.hoguera(Vector3(0.22, 0, 0.74), 0.08)
	var a0 := Vector3(-0.90, 0, 0.44)
	for i in 5: # corral
		var x := -0.90 + i * 0.13
		T.viga(Vector3(x, 0, 0.88), Vector3(x, 0.19, 0.88), 0.022, Piezas.TABLA)
		T.viga(Vector3(-0.38, 0, 0.42 + i * 0.115), Vector3(-0.38, 0.19, 0.42 + i * 0.115), 0.022, Piezas.TABLA)
	for y: float in [0.07, 0.15]:
		T.viga(Vector3(-0.90, y, 0.88), Vector3(-0.38, y, 0.88), 0.017, Piezas.TABLA * 1.3)
		T.viga(Vector3(-0.38, y, 0.42), Vector3(-0.38, y, 0.88), 0.017, Piezas.TABLA * 1.3)
	var c := a0 + Vector3(0.24, 0.10, 0.20) # cerdo
	T.bola("cuero", Transform3D(Basis(), c), Vector3(0.12, 0.068, 0.062), Color(0.34, 0.25, 0.22), 10)
	T.bola("cuero", Transform3D(Basis(), c + Vector3(0.12, 0.0, 0.01)), Vector3(0.048, 0.042, 0.040), Color(0.40, 0.29, 0.26), 8)
	for q: Vector2 in [Vector2(-0.07, 0.04), Vector2(0.07, 0.04), Vector2(-0.07, -0.04), Vector2(0.07, -0.04)]:
		T.viga(c + Vector3(q.x, -0.10, q.y), c + Vector3(q.x, -0.03, q.y), 0.022, Color(0.28, 0.20, 0.18), "cuero")
	for i in 6: # mijo
		T.mata(Vector3(0.52 + 0.11 * (i % 3), 0.02, 0.56 + 0.13 * int(i / 3.0)), 0.075, Color(0.62, 0.54, 0.20), 34, Color(0.78, 0.62, 0.22))
	_matas([Vector2(-0.88, 0.10), Vector2(0.88, -0.20), Vector2(0.10, -0.90)])
	P.humo(Vector3(-0.18, 1.12, -0.20), 0.06)
	T.andamio(Vector3(-0.70, 0, 0.40), Vector3(0.34, 0, 0.40), Z * 0.12, 0.36)


## Casa de tierra apisonada sobre terraza, cubierta de paja a cuatro aguas, tapia y trípode de bronce.
func _tapial() -> void:
	T.alto_muro = 0.62
	T.alto_techo = 1.15
	T.parte("cimiento")
	T.caja("cal", Vector3(-0.86, 0, -0.80), Vector3(0.56, 0.11, 0.34), Color(0.60, 0.46, 0.29))
	E.pano(Vector3(-0.86, 0, 0.34), X, Z, 1.42, 0.11)
	E.pano(Vector3(0.56, 0, 0.34), -Z, X, 1.14, 0.11)
	E.nave(Vector3(-0.70, 0.11, -0.66), Vector3(0.40, 0.60, 0.10), X)
	E.galeria(Vector3(-0.70, 0.11, 0.10), X, Z, 1.10, 0.42, 4, 0.13)
	T.parte("detalle")
	E.puerta(Vector3(-0.15, 0.11, 0.115), X, Z, 0.24, 0.36)
	for x: float in [-0.50, 0.20]:
		E.ventana(Vector3(x, 0.36, 0.115), X, Z, 0.16, 0.15)
	E.ventana(Vector3(0.415, 0.38, -0.28), -Z, X, 0.18, 0.15)
	for k in 3:
		T.caja("piedra", Vector3(-0.32, 0, 0.34), Vector3(0.02, 0.10 - k * 0.035, 0.39 + k * 0.055), T.tono(Piezas.PIEDRA[2], 0.06))
	E.tapiz(Vector3(0.44, 0.50, -0.50), -Z, X, 0.12, 0.30)
	# trípode de bronce
	var b := Vector3(0.50, 0, 0.62)
	var verde := Color(0.28, 0.42, 0.34)
	for i in 3:
		T.viga(b + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.075, b + Vector3(cos(i * 2.1) * 0.065, 0.13, sin(i * 2.1) * 0.065), 0.026, verde, "oro")
	T.torno("oro", Transform3D(Basis(), b), [[0.11, 0.05, 0.05], [0.14, 0.10, 0.10], [0.22, 0.115, 0.115], [0.235, 0.125, 0.125]], verde, 14)
	T.cilindro("vidrio", b + Y * 0.236, 0.10, 0.10, 0.004, E.NEGRO, 14)
	for s: float in [-1.0, 1.0]:
		T.viga(b + Vector3(0.095 * s, 0.23, 0), b + Vector3(0.095 * s, 0.30, 0), 0.022, verde, "oro")
	T.parte("muro") # tapia baja
	T.caja("cal", Vector3(-0.90, 0, 0.78), Vector3(-0.42, 0.26, 0.86), E.S.muro_c[0])
	E.pano(Vector3(-0.90, 0, 0.86), X, Z, 0.48, 0.26)
	T.caja("paja", Vector3(-0.92, 0.26, 0.75), Vector3(-0.40, 0.31, 0.89), E.S.techo_c[1], 0.01)
	_vasija(Vector3(-0.62, 0, 0.58), 0.07)
	_vasija(Vector3(-0.46, 0, 0.56), 0.055)
	E.saco(Vector3(0.74, 0, 0.36))
	P.huerto(Vector3(0.62, 0, -0.72), Vector3(0.88, 0, -0.10), 3, 6, Color(0.70, 0.60, 0.22))
	_bambu(Vector3(0.80, 0, 0.74), 0.55)
	_matas([Vector2(-0.10, 0.84), Vector2(0.86, 0.12)])
	T.andamio(Vector3(-0.70, 0, 0.16), Vector3(0.40, 0, 0.16), Z * 0.18, 0.55)


## Casa Song: paredes blancas, columnas rojas, cubierta gris de puntas alzadas, tapia con puerta redonda y ciruelo.
func _song() -> void:
	T.alto_muro = 0.74
	T.alto_techo = 1.4
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.88, 0, -0.86), Vector3(0.52, 0.10, 0.22), Color(0.58, 0.55, 0.49))
	T.aparejo("piedra", Vector3(-0.88, 0, 0.22), X, Z, 1.40, 0.10, 0.05, 0.16, Piezas.PIEDRA, 0.012)
	T.aparejo("piedra", Vector3(0.52, 0, 0.22), -Z, X, 1.08, 0.10, 0.05, 0.16, Piezas.PIEDRA, 0.012)
	E.nave(Vector3(-0.74, 0.10, -0.74), Vector3(0.38, 0.72, 0.02), X)
	E.galeria(Vector3(-0.74, 0.10, 0.02), X, Z, 1.12, 0.50, 3, 0.13)
	T.parte("detalle")
	E.puerta(Vector3(-0.18, 0.10, 0.03), X, Z, 0.26, 0.42)
	for x: float in [-0.54, 0.18]:
		E.ventana(Vector3(x, 0.38, 0.03), X, Z, 0.19, 0.24)
	for z: float in [-0.18, -0.54]:
		E.ventana(Vector3(0.39, 0.40, z), -Z, X, 0.17, 0.22)
	for x: float in [-0.36, 0.0]:
		E.farol(Vector3(x, 0.48, 0.19), 0.042)
	for k in 3:
		T.caja("piedra", Vector3(-0.34, 0, 0.22), Vector3(-0.02, 0.095 - k * 0.03, 0.27 + k * 0.05), T.tono(Color(0.64, 0.61, 0.55), 0.05))
	# tapia blanca con puerta de luna
	T.parte("muro")
	T.caja("cal", Vector3(0.62, 0, -0.20), Vector3(0.70, 0.40, 0.84), E.S.muro_c[0])
	T.caja("cal", Vector3(0.18, 0, 0.76), Vector3(0.70, 0.40, 0.84), E.S.muro_c[0])
	T.parte("techo")
	for q: Array in [[Vector3(0.66, 0.42, -0.22), Z, 1.10], [Vector3(0.16, 0.42, 0.80), X, 0.58]]:
		for s: float in [-1.0, 1.0]:
			var v: Vector3 = X if q[1] == Z else Z
			T.faldon(q[0] + Y * 0.045, q[1], (v * s - Y * 0.7).normalized(), q[2], 0.085, E.S.techo_c, 0.05, 0.045)
	T.parte("detalle")
	T.bola("vidrio", Transform3D(Basis(), Vector3(0.44, 0.19, 0.842)), Vector3(0.14, 0.15, 0.010), Color(0.16, 0.20, 0.13), 20)
	for i in 20:
		var a := TAU * i / 20
		T.viga(Vector3(0.44 + cos(a) * 0.145, 0.19 + sin(a) * 0.155, 0.85), Vector3(0.44 + cos(a + 0.32) * 0.145, 0.19 + sin(a + 0.32) * 0.155, 0.85), 0.020, Color(0.52, 0.50, 0.46), "piedra")
	for z: float in [0.56, 0.22]:
		E.ventana(Vector3(0.703, 0.22, z), -Z, X, 0.15, 0.15)
	E.tapiz(Vector3(0.71, 0.36, 0.39), -Z, X, 0.09, 0.26)
	_ciruelo(Vector3(0.34, 0, 0.54), 0.62)
	_bambu(Vector3(-0.78, 0, 0.60), 0.62)
	T.cilindro("piedra", Vector3(-0.36, 0, 0.62), 0.14, 0.14, 0.06, Piezas.PIEDRA[0], 16) # estanque
	T.cilindro("vidrio", Vector3(-0.36, 0.061, 0.62), 0.115, 0.115, 0.004, Color(0.20, 0.38, 0.40), 16)
	for i in 3:
		T.cilindro("hoja", Vector3(-0.40 + i * 0.05, 0.067, 0.60 + 0.05 * (i % 2)), 0.024, 0.024, 0.004, Color(0.30, 0.50, 0.18), 8)
	_matas([Vector2(-0.10, 0.80), Vector2(0.84, 0.50), Vector2(0.84, -0.62)], Color(0.86, 0.56, 0.62))
	T.andamio(Vector3(-0.74, 0, 0.16), Vector3(0.38, 0, 0.16), Z * 0.16, 0.7)


## Patio Ming: salón rojo con teja vidriada dorada, ala lateral y portada con faroles.
func _ming() -> void:
	T.alto_muro = 0.80
	T.alto_techo = 1.5
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.04, 0.90), Color(0.52, 0.51, 0.48))
	T.caja("cal", Vector3(-0.82, 0.04, -0.84), Vector3(0.36, 0.15, 0.10), Color(0.82, 0.79, 0.72))
	E.nave(Vector3(-0.72, 0.15, -0.76), Vector3(0.24, 0.78, -0.08), X)
	E.galeria(Vector3(-0.72, 0.15, -0.08), X, Z, 0.96, 0.52, 3, 0.12)
	E.nave(Vector3(0.44, 0.06, -0.62), Vector3(0.82, 0.48, 0.30), Z, 0.9) # ala
	T.parte("detalle")
	E.puerta(Vector3(-0.24, 0.15, -0.07), X, Z, 0.24, 0.42)
	for x: float in [-0.56, 0.08]:
		E.ventana(Vector3(x, 0.44, -0.07), X, Z, 0.19, 0.26)
	for z: float in [-0.44, -0.14, 0.14]:
		E.ventana(Vector3(0.83, 0.27, z), -Z, X, 0.15, 0.18)
	E.ventana(Vector3(0.63, 0.27, 0.31), X, Z, 0.16, 0.18)
	for i in 12: # balaustrada blanca
		var x := -0.80 + i * 0.104
		if absf(x + 0.24) > 0.15:
			T.viga(Vector3(x, 0.15, 0.09), Vector3(x, 0.25, 0.09), 0.022, Color(0.88, 0.86, 0.80), "cal")
	for q: Vector2 in [Vector2(-0.80, -0.40), Vector2(-0.08, 0.34)]:
		T.viga(Vector3(q.x, 0.24, 0.09), Vector3(q.y, 0.24, 0.09), 0.018, Color(0.88, 0.86, 0.80), "cal")
	for k in 3:
		T.caja("cal", Vector3(-0.38, 0.04, 0.10), Vector3(-0.10, 0.14 - k * 0.03, 0.15 + k * 0.05), Color(0.82, 0.79, 0.72))
	# muro del patio con portada
	T.parte("muro")
	T.caja("cal", Vector3(-0.86, 0.04, 0.72), Vector3(0.82, 0.36, 0.82), E.S.muro_c[0])
	T.caja("cal", Vector3(-0.44, 0.04, 0.68), Vector3(-0.04, 0.52, 0.86), E.S.muro_c[0])
	T.parte("techo")
	for q: Array in [[Vector3(-0.88, 0.405, 0.77), 0.46], [Vector3(-0.02, 0.405, 0.77), 0.86]]:
		for s: float in [-1.0, 1.0]:
			T.faldon(q[0], X, (Z * s - Y * 0.7).normalized(), q[1], 0.09, E.S.techo_c, 0.05, 0.045)
	E.tejado(Vector3(-0.46, 0.52, 0.68), Vector3(-0.02, 0.52, 0.86), X, 0.11, 0.05, 0.05)
	T.parte("detalle")
	E.puerta(Vector3(-0.24, 0.04, 0.87), X, Z, 0.22, 0.34)
	for q in 9:
		T.bola("oro", Transform3D(Basis(), Vector3(-0.31 + (q % 3) * 0.07, 0.12 + int(q / 3.0) * 0.09, 0.90)), Vector3.ONE * 0.012, E.ORO, 6)
	for x: float in [-0.42, -0.06]:
		E.farol(Vector3(x, 0.40, 0.92), 0.042)
		T.caja("piedra", Vector3(x - 0.035, 0.02, 0.87), Vector3(x + 0.035, 0.09, 0.93), Color(0.70, 0.68, 0.62))
		T.bola("piedra", Transform3D(Basis(), Vector3(x, 0.13, 0.90)), Vector3(0.034, 0.05, 0.034), Color(0.74, 0.72, 0.66), 8) # leones
	E.placa("oro", Vector3(0.42, 0.20, 0.822), X, Z, 0.26, 0.17, 0.010, E.ORO)
	E.placa("equipo", Vector3(0.42, 0.20, 0.822), X, Z, 0.23, 0.14, 0.016, Piezas.EQUIPO)
	E.arbol(Vector3(-0.66, 0.04, 0.40), 0.50, Color(0.18, 0.34, 0.14))
	_ciruelo(Vector3(0.22, 0.04, 0.46), 0.42, Color(0.88, 0.40, 0.46))
	T.penasco(Vector3(-0.10, 0.04, 0.44), Vector3(0.08, 0.15, 0.06), Color(0.56, 0.58, 0.58), "piedra", 0.5)
	T.andamio(Vector3(-0.72, 0, 0.04), Vector3(0.24, 0, 0.04), Z * 0.16, 0.78)


## Casa de vecinos de ladrillo gris con franjas rojas, portal de piedra, hastiales escalonados y balcón de madera.
func _shikumen() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 1.6
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.90, 0, -0.88), Vector3(0.90, 0.025, 0.90), Color(0.46, 0.45, 0.43))
	var a := Vector3(-0.76, 0.02, -0.78)
	var b := Vector3(0.46, 1.0, 0.0)
	E.zocalo(a, b, 0.09)
	E.nave(a + Y * 0.08, b, X)
	var rojo := [Color(0.56, 0.24, 0.16), Color(0.50, 0.21, 0.14)]
	T.parte("muro")
	for y: float in [0.50, 0.90]: # franjas
		T.aparejo("ladrillo", Vector3(a.x, y, b.z + 0.006), X, Z, b.x - a.x, 0.075, 0.038, 0.095, rojo, 0.014)
		T.aparejo("ladrillo", Vector3(b.x + 0.006, y, b.z), -Z, X, b.z - a.z, 0.075, 0.038, 0.095, rojo, 0.014)
	# cuerpo delantero con patio y portal
	T.parte("muro")
	E.cuerpo(Vector3(-0.76, 0.02, 0.0), Vector3(0.46, 0.50, 0.40))
	T.caja("piedra", Vector3(-0.79, 0.50, 0.0), Vector3(0.49, 0.54, 0.43), Color(0.30, 0.31, 0.32))
	T.parte("techo")
	T.faldon(Vector3(-0.78, 0.64, 0.0), X, (Z * 0.42 - Y * 0.09).normalized(), 1.26, 0.45, E.S.techo_c, 0.054, 0.06)
	T.parte("detalle")
	var m := -0.15
	for s: float in [-1.0, 1.0]:
		E.placa("cal", Vector3(m + 0.16 * s, 0.25, 0.40), X, Z, 0.075, 0.48, 0.045, E.S.marco)
	E.placa("cal", Vector3(m, 0.47, 0.40), X, Z, 0.44, 0.075, 0.055, E.S.marco)
	for q: Array in [[Vector3(m - 0.22, 0.54, 0.44), Vector3(m + 0.22, 0.54, 0.44), Vector3(m, 0.70, 0.44)]]: # frontón
		T.cara("cal", q, E.S.marco, [X, Y, Z], 0.2)
		T.cara("cal", [q[1], q[0], q[2]], E.S.marco, [X, Y, Z], 0.2)
	T.viga(Vector3(m - 0.22, 0.54, 0.42), Vector3(m, 0.71, 0.42), 0.035, E.S.marco * 0.85, "cal", 0.06)
	T.viga(Vector3(m + 0.22, 0.54, 0.42), Vector3(m, 0.71, 0.42), 0.035, E.S.marco * 0.85, "cal", 0.06)
	for i in 4:
		E.placa("equipo", Vector3(m - 0.09 + i * 0.06, 0.22, 0.40), X, Z, 0.055, 0.40, 0.03, T.tono(Piezas.EQUIPO, 0.10))
	for s: float in [-1.0, 1.0]:
		P.aro(Vector3(m + 0.035 * s, 0.24, 0.44), 0.018, 0.007, E.ORO, "oro")
	for x: float in [-0.56, 0.28]:
		E.ventana(Vector3(x, 0.27, 0.403), X, Z, 0.16, 0.20)
	for x: float in [-0.60, -0.38, 0.08, 0.30]:
		E.ventana(Vector3(x, 0.74, 0.003), X, Z, 0.13, 0.22)
	for z: float in [-0.16, -0.40, -0.62]:
		E.ventana(Vector3(0.463, 0.74, z), -Z, X, 0.13, 0.20)
		E.ventana(Vector3(0.463, 0.30, z), -Z, X, 0.13, 0.20)
	T.caja("madera", Vector3(m - 0.17, 0.60, 0.0), Vector3(m + 0.17, 0.63, 0.14), Color(0.32, 0.12, 0.08)) # balcón
	for i in 8:
		T.viga(Vector3(m - 0.16 + i * 0.0457, 0.63, 0.135), Vector3(m - 0.16 + i * 0.0457, 0.74, 0.135), 0.012, Color(0.40, 0.14, 0.09))
	T.viga(Vector3(m - 0.17, 0.74, 0.135), Vector3(m + 0.17, 0.74, 0.135), 0.018, Color(0.40, 0.14, 0.09))
	E.placa("vidrio", Vector3(m, 0.76, 0.005), X, Z, 0.18, 0.30, 0.012, Color(0.12, 0.16, 0.19))
	E.placa("equipo", Vector3(0.52, 0.66, -0.02), Z, X, 0.02, 0.02, 0.01, Piezas.EQUIPO)
	T.bloque("equipo", Transform3D(Basis(), Vector3(0.40, 0.62, 0.47)), Vector3(0.10, 0.34, 0.016), Piezas.EQUIPO) # rótulo
	T.viga(Vector3(0.40, 0.80, 0.0), Vector3(0.40, 0.80, 0.50), 0.014, E.HIERRO, "acero")
	E.farol(Vector3(m - 0.27, 0.36, 0.48), 0.040)
	E.farol(Vector3(m + 0.27, 0.36, 0.48), 0.040)
	E.chimenea(Vector3(-0.50, 1.16, -0.44), 0.36, 0.15, 1)
	# carrito de dos ruedas
	var r := Vector3(0.42, 0.10, 0.68)
	for z: float in [-0.085, 0.085]:
		for i in 14:
			var g := TAU * i / 14
			T.viga(r + Vector3(cos(g) * 0.095, sin(g) * 0.095, z), r + Vector3(cos(g + 0.45) * 0.095, sin(g + 0.45) * 0.095, z), 0.012, E.NEGRO, "madera")
			if i % 2 == 0:
				T.viga(r + Z * z, r + Vector3(cos(g) * 0.095, sin(g) * 0.095, z), 0.006, E.ORO, "oro")
	T.caja("madera", r + Vector3(-0.07, 0.03, -0.065), r + Vector3(0.09, 0.07, 0.065), Color(0.48, 0.10, 0.07))
	T.caja("madera", r + Vector3(-0.09, 0.03, -0.065), r + Vector3(-0.06, 0.19, 0.065), Color(0.48, 0.10, 0.07))
	T.bloque("tela", Transform3D(Basis(Z, 0.35), r + Vector3(-0.03, 0.23, 0)), Vector3(0.18, 0.014, 0.16), Color(0.16, 0.16, 0.18))
	T.viga(r + Vector3(0.08, 0.04, 0.05), r + Vector3(0.32, -0.04, 0.05), 0.012, Piezas.TABLA)
	T.viga(r + Vector3(0.08, 0.04, -0.05), r + Vector3(0.32, -0.04, -0.05), 0.012, Piezas.TABLA)
	E.arbol(Vector3(0.70, 0.02, -0.30), 0.52, Color(0.30, 0.44, 0.15))
	E.caja(Vector3(-0.62, 0.02, 0.62))
	P.barril(Vector3(-0.42, 0.02, 0.62), 0.07, 0.17)
	_matas([Vector2(0.80, 0.24), Vector2(-0.84, 0.80)])
	P.humo(Vector3(-0.50, 1.54, -0.44), 0.06)
	T.andamio(Vector3(a.x, 0, 0.0), Vector3(b.x, 0, 0.0), Z * 0.52, 1.0)


## Torre de viviendas de plantas escalonadas, con tendederos, franja roja, zócalo comercial y jardín.
func _torre() -> void:
	T.alto_muro = 1.9
	T.alto_techo = 2.0
	var blanco: Color = E.S.muro_c[0]
	T.parte("cimiento")
	T.caja("cal", Vector3(-0.90, 0, -0.90), Vector3(0.90, 0.025, 0.90), Color(0.56, 0.55, 0.52))
	T.caja("hoja", Vector3(-0.86, 0.02, 0.34), Vector3(-0.10, 0.035, 0.86), Color(0.27, 0.42, 0.16))
	T.parte("muro")
	T.caja("cal", Vector3(-0.80, 0.02, -0.80), Vector3(0.62, 0.30, 0.16), Color(0.62, 0.60, 0.56))
	for q: Array in [[-0.70, -0.04, 1.92], [0.04, 0.50, 1.50]]: # dos cuerpos
		var x0: float = q[0]
		var x1: float = q[1]
		var h: float = q[2]
		T.parte("muro")
		T.caja("cal", Vector3(x0, 0.30, -0.72), Vector3(x1, h, 0.04), blanco)
		T.parte("detalle")
		var pisos := int(round((h - 0.36) / 0.195))
		for f in pisos:
			var y := 0.45 + f * 0.195
			for x: float in [x0 + 0.15, x1 - 0.15]:
				P.cristal(Vector3(x, y, 0.052), X, Z, 0.15, 0.105, 2)
				T.caja("cal", Vector3(x - 0.10, y - 0.085, 0.04), Vector3(x + 0.10, y - 0.070, 0.13), blanco * 0.94)
				T.caja("vidrio", Vector3(x - 0.10, y - 0.070, 0.118), Vector3(x + 0.10, y - 0.012, 0.126), Color(0.36, 0.52, 0.55))
				if (f * 3 + int(x * 10)) % 4 == 0: # ropa tendida
					for k in 3:
						T.bloque("tela", Transform3D(Basis(), Vector3(x - 0.05 + k * 0.05, y - 0.005, 0.138)), Vector3(0.036, 0.055, 0.006), [Color(0.80, 0.24, 0.18), Color(0.86, 0.84, 0.78), Color(0.30, 0.42, 0.60)][k])
			if x1 > 0.3:
				for z: float in [-0.12, -0.36, -0.58]:
					P.cristal(Vector3(x1 + 0.012, y, z), -Z, X, 0.13, 0.10, 2)
					if (f + int(z * 10)) % 2 == 0:
						T.caja("acero", Vector3(x1, y - 0.085, z + 0.07), Vector3(x1 + 0.05, y - 0.045, z + 0.13), Color(0.78, 0.78, 0.76))
		E.placa("cal", Vector3((x0 + x1) / 2, (h + 0.30) / 2, 0.04), X, Z, 0.075, h - 0.30, 0.05, E.S.marco)
		T.caja("equipo", Vector3(x0 - 0.012, h - 0.06, -0.73), Vector3(x1 + 0.014, h, 0.055), Piezas.EQUIPO)
		E.azotea(Vector3(x0, h, -0.72), Vector3(x1, h, 0.04), Color(0.40, 0.40, 0.40), 0.05)
	T.parte("muro")
	T.caja("cal", Vector3(-0.04, 0.30, -0.60), Vector3(0.04, 1.56, -0.06), Color(0.30, 0.40, 0.44))
	E.placa("cal", Vector3(0.0, 0.93, -0.06), X, Z, 0.08, 1.26, 0.01, Color(0.24, 0.36, 0.42))
	T.parte("detalle")
	T.cilindro("acero", Vector3(-0.50, 1.93, -0.44), 0.07, 0.07, 0.12, Color(0.72, 0.74, 0.75), 12)
	T.cilindro("acero", Vector3(-0.30, 1.93, -0.44), 0.07, 0.07, 0.12, Color(0.72, 0.74, 0.75), 12)
	for x: float in [-0.62, -0.30, 0.38]: # tiendas del bajo
		P.cristal(Vector3(x, 0.15, 0.175), X, Z, 0.24, 0.19, 2)
	E.puerta(Vector3(0.04, 0.02, 0.172), X, Z, 0.20, 0.23)
	T.caja("equipo", Vector3(-0.82, 0.27, 0.16), Vector3(0.64, 0.315, 0.28), Piezas.EQUIPO)
	for x: float in [-0.62, -0.30, 0.38]:
		E.placa("luz", Vector3(x, 0.345, 0.16), X, Z, 0.20, 0.055, 0.03, Color(0.92, 0.20, 0.10) if x != -0.30 else Color(0.95, 0.72, 0.20))
	E.farol(Vector3(-0.12, 0.21, 0.24), 0.035)
	E.farol(Vector3(0.20, 0.21, 0.24), 0.035)
	# templete del jardín
	var k := Vector3(-0.56, 0.035, 0.62)
	for q: Vector2 in [Vector2(-0.10, -0.10), Vector2(0.10, -0.10), Vector2(-0.10, 0.10), Vector2(0.10, 0.10)]:
		T.cilindro("madera", k + Vector3(q.x, 0, q.y), 0.016, 0.016, 0.20, E.S.marco, 8)
	E.S.techo = "teja"
	E.curva(k + Vector3(-0.11, 0.20, -0.11), k + Vector3(0.11, 0.20, 0.11), 0.16, 0.05)
	E.piramide(k + Vector3(-0.11, 0.20, -0.11), k + Vector3(0.11, 0.20, 0.11), 0.16, 0.05)
	E.recta()
	_ciruelo(Vector3(-0.22, 0.03, 0.54), 0.42)
	_bambu(Vector3(-0.82, 0.03, 0.42), 0.44)
	P.coche(Vector3(0.44, 0.025, 0.56))
	E.farola(Vector3(0.74, 0.02, 0.26))
	E.arbol(Vector3(0.76, 0.02, -0.40), 0.46, Color(0.24, 0.42, 0.15))
	T.andamio(Vector3(-0.70, 0, 0.06), Vector3(0.50, 0, 0.06), Z * 0.26, 1.7)
