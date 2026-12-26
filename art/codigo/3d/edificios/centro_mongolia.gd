extends RefCounted
## Centro urbano de los mongoles, uno por edad: campamento de cazadores, corte xiongnu, yurta imperial sobre ruedas, palacio de teja verde, templo-palacio con yurta en la azotea y palacio de gobierno con torre de cristal.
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
		r["building/town_center_mongolia" + ("" if e == 1 else "_age%d" % e)] = {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_campamento", "_corte", "_ordo", "_palacio", "_templo", "_gobierno"][E.edad - 1])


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



## Campamento: tres tiendas en torno a una piedra hincada, secadero y perros junto al fuego.
func _campamento() -> void:
	T.alto_muro = 0.6
	T.alto_techo = 1.6
	E.choza(Vector3(-0.48, 0, -0.58), 0.84, 1.66, 1.1)
	E.choza(Vector3(0.76, 0, -0.70), 0.50, 1.06, 1.1)
	E.choza(Vector3(-0.92, 0, 0.72), 0.42, 0.90, 0.8, false)
	T.parte("detalle")
	var c := Vector3(0.52, 0, 0.62)
	T.penasco(c, Vector3(0.10, 0.62, 0.08), Color(0.52, 0.48, 0.44), "piedra", 0.25)
	for i in 3:
		E.placa("equipo", c + Vector3(0.02, 0.16 + i * 0.13, 0.085), X, Z, 0.10, 0.030, 0.012, Piezas.EQUIPO)
	for i in 18: # círculo de piedras
		var a := TAU * i / 18
		T.bola("piedra", Transform3D(Basis(Y, a), c + Vector3(cos(a), 0.02, sin(a)) * Vector3(0.46, 1, 0.46)), Vector3(0.075, 0.05, 0.055), T.tono(Piezas.PIEDRA[i % 4], 0.08), 8)
	P.hoguera(Vector3(-0.16, 0, 0.72), 0.13)
	for q: Array in [[Vector3(-0.30, 0, 1.24), Vector3(0.30, 0, 1.24)], [Vector3(1.22, 0, 0.10), Vector3(1.22, 0, 0.62)]]:
		for v: Vector3 in q:
			T.viga(v, v + Y * 0.46, 0.028, Piezas.TABLA)
		T.viga(q[0] + Y * 0.44, q[1] + Y * 0.44, 0.022, Piezas.TABLA)
		for i in 8:
			var p: Vector3 = (q[0] as Vector3).lerp(q[1], (i + 0.7) / 8.4) + Y * 0.44
			T.miembro("cuero", p, p - Y * T.rng.randf_range(0.14, 0.24), 0.022, 0.014, T.tono(Color(0.44, 0.14, 0.09), 0.10))
	for i in 5: # astas apiladas
		var a := i * 1.3
		T.miembro("cal", Vector3(1.10, 0.02, 1.04), Vector3(1.10 + cos(a) * 0.20, 0.10 + 0.05 * (i % 3), 1.04 + sin(a) * 0.20), 0.020, 0.008, Color(0.76, 0.68, 0.54))
	P.lena(Vector3(-0.70, 0, 1.24), 5, 0.28)
	E.bandera(Vector3(0.26, 0, -1.10), 1.0)
	_matas([Vector2(-1.32, 0.10), Vector2(1.32, -0.20), Vector2(0.80, 1.26), Vector2(-1.20, 1.20)])
	P.humo(Vector3(-0.48, 1.70, -0.58), 0.08)
	T.andamio(Vector3(-0.9, 0, 0.2), Vector3(0.2, 0, 0.2), Z * 0.14, 0.5)


## Corte xiongnu: gran yurta del jefe con disco de oro, túmulo de losas, muralla de tierra, carros y caballos.
func _corte() -> void:
	T.alto_muro = 0.7
	T.alto_techo = 1.4
	T.parte("cimiento")
	T.cilindro("tierra", Vector3(-0.34, 0, -0.34), 1.00, 0.94, 0.10, Color(0.46, 0.38, 0.24), 28)
	E.ger(Vector3(-0.34, 0.10, -0.34), 0.86, 1.0, false, Color(0.58, 0.51, 0.41))
	E.ger(Vector3(1.00, 0, -0.80), 0.38, 1.1, false, Color(0.50, 0.43, 0.34))
	E.ger(Vector3(-1.02, 0, 0.94), 0.34, 0.9, false, Color(0.50, 0.43, 0.34))
	T.parte("detalle")
	var s := Vector3(-0.34, 1.13, -0.34) # sol y luna de oro
	T.viga(s, s + Y * 0.22, 0.026, E.S.marco)
	T.torno("oro", Transform3D(Basis(Vector3(1, 0, -1).normalized(), PI / 2), s + Y * 0.32), [[-0.015, 0.09, 0.09], [0.015, 0.09, 0.09], [0.018, 0.01, 0.01]], E.ORO, 16)
	for i in 8:
		var g := PI + PI * i / 7
		T.bola("oro", Transform3D(Basis(), s + Vector3(cos(g) * 0.10, 0.24 + sin(g) * 0.05, -cos(g) * 0.10)), Vector3.ONE * 0.022, E.ORO, 7)
	_carro(Vector3(0.90, 0, 0.0))
	_carro(Vector3(1.20, 0, 0.16))
	_caballo(Vector3(0.36, 0, 0.92), 1.3, Color(0.42, 0.25, 0.13))
	_caballo(Vector3(0.68, 0, 1.02), 1.5, Color(0.24, 0.17, 0.12))
	for q: Vector3 in [Vector3(0.20, 0, 0.66), Vector3(0.96, 0, 0.66)]:
		T.viga(q, q + Y * 0.48, 0.030, Piezas.TABLA)
	T.viga(Vector3(0.20, 0.45, 0.66), Vector3(0.96, 0.45, 0.66), 0.012, Color(0.60, 0.50, 0.34), "tela")
	for x: float in [-0.12, 0.34]:
		_sulde(Vector3(x * 1.0 - 0.16, 0, 0.74), 0.96, Color(0.14, 0.11, 0.09))
	T.torno("oro", Transform3D(Basis(), Vector3(-0.50, 0.0, 1.06)), [[0.0, 0.05, 0.05], [0.06, 0.03, 0.03], [0.10, 0.11, 0.11], [0.24, 0.14, 0.14]], Color(0.36, 0.28, 0.14), 16)
	T.cilindro("vidrio", Vector3(-0.50, 0.241, 1.06), 0.125, 0.125, 0.003, Color(0.36, 0.18, 0.09), 12)
	E.oveja(Vector3(1.12, 0, 0.96), 0.5)
	E.oveja(Vector3(1.24, 0, 0.72), 2.2, Color(0.36, 0.27, 0.20))
	E.oveja(Vector3(0.98, 0, 1.20), 3.0)
	E.armero(Vector3(0.62, 0, -0.18), X, Z, 0.36)
	P.hoguera(Vector3(0.0, 0, 1.16), 0.10)
	_matas([Vector2(-1.34, 0.30), Vector2(1.34, -0.30), Vector2(0.50, -1.30), Vector2(-0.70, 1.34)])
	P.humo(Vector3(-0.34, 1.30, -0.34), 0.07)
	T.andamio(Vector3(-1.0, 0, 0.60), Vector3(0.4, 0, 0.60), Z * 0.14, 0.7)


## Yurta imperial sobre una plataforma con ruedas, trono al sol, yurtas de la corte y estandartes blancos.
func _ordo() -> void:
	T.alto_muro = 0.9
	T.alto_techo = 1.8
	T.parte("cimiento")
	T.caja("madera", Vector3(-1.32, 0.22, -1.30), Vector3(0.62, 0.32, 0.56), Color(0.44, 0.28, 0.17))
	for i in 20:
		T.viga(Vector3(-1.30 + i * 0.101, 0.322, -1.30), Vector3(-1.30 + i * 0.101, 0.322, 0.56), 0.010, Color(0.24, 0.15, 0.09))
	for i in 5: # ruedas
		Maquinas.new(T, P, 3).rueda(Vector3(-1.10 + i * 0.38, 0.17, 0.58), Z, 0.17)
		Maquinas.new(T, P, 3).rueda(Vector3(0.64, 0.17, 0.36 - i * 0.38), X, 0.17)
	T.caja("equipo", Vector3(-1.33, 0.24, 0.56), Vector3(0.63, 0.31, 0.572), Piezas.EQUIPO)
	T.caja("equipo", Vector3(0.62, 0.24, -1.30), Vector3(0.632, 0.31, 0.572), Piezas.EQUIPO)
	var c := Vector3(-0.36, 0.32, -0.42)
	E.ger(c, 0.84, 1.1)
	T.parte("detalle")
	var y := c + Y * 1.02
	T.cilindro("oro", y, 0.21, 0.19, 0.05, E.ORO, 16)
	T.parte("techo")
	E.domo(y + Y * 0.05, 0.15, 0.14, E.ORO, "oro", 1.0, 8)
	T.parte("detalle")
	for x: float in [-0.86, 0.36]:
		_sulde(Vector3(x, 0.32, 0.46), 0.90)
	for i in 5: # escalera
		T.caja("madera", Vector3(-0.38, 0, 0.60 + i * 0.06), Vector3(0.02, 0.29 - i * 0.055, 0.66 + i * 0.06), Color(0.46, 0.30, 0.18))
	T.caja("equipo", Vector3(-0.32, 0.0, 0.90), Vector3(-0.04, 0.012, 1.38), Piezas.EQUIPO * 0.85)
	T.caja("tela", Vector3(-0.29, 0.010, 0.92), Vector3(-0.07, 0.016, 1.36), Color(0.76, 0.52, 0.16))
	T.caja("equipo", Vector3(-0.26, 0.014, 0.94), Vector3(-0.10, 0.020, 1.34), Piezas.EQUIPO)
	E.ger(Vector3(1.06, 0, -0.98), 0.36, 1.1)
	E.ger(Vector3(1.08, 0, 0.02), 0.32, 1.1, false)
	E.ger(Vector3(-1.06, 0, 1.08), 0.30, 0.9, false)
	T.parte("detalle")
	for i in 4:
		E.bandera(Vector3(0.24 + i * 0.16, 0, 0.90), 0.92)
	_caballo(Vector3(0.64, 0, 1.18), 0.5, Color(0.86, 0.83, 0.77))
	_caballo(Vector3(1.10, 0, 0.92), 0.7, Color(0.42, 0.25, 0.13))
	E.armero(Vector3(-0.70, 0, 1.24), X, Z, 0.30)
	_matas([Vector2(1.34, 0.46), Vector2(0.34, 1.34), Vector2(-1.34, 0.72)])
	P.humo(c + Y * 1.24, 0.06)
	T.andamio(Vector3(-1.1, 0.2, 0.6), Vector3(0.5, 0.2, 0.6), Z * 0.14, 0.9)


## Palacio de los kanes: salón de dos cubiertas verdes sobre terraza, dos pabellones, estela y yurtas del patio.
func _palacio() -> void:
	T.alto_muro = 1.1
	T.alto_techo = 2.1
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.03, 1.40), Color(0.66, 0.60, 0.49))
	T.caja("piedra", Vector3(-1.12, 0.03, -1.24), Vector3(0.72, 0.28, 0.28), Color(0.70, 0.68, 0.62))
	T.caja("cal", Vector3(-1.15, 0.25, -1.27), Vector3(0.75, 0.29, 0.31), Color(0.86, 0.84, 0.78))
	E.S.pend = 0.62
	E.nave(Vector3(-0.92, 0.29, -1.06), Vector3(0.52, 0.80, 0.04), X, 0.50)
	T.parte("muro")
	E.cuerpo(Vector3(-0.66, 0.98, -0.82), Vector3(0.26, 1.32, -0.20))
	E.cubierta(Vector3(-0.66, 1.32, -0.82), Vector3(0.26, 1.32, -0.20), X, 0.36, true)
	T.parte("detalle")
	for i in 5:
		var x := -0.74 + i * 0.27
		if i == 2:
			E.puerta(Vector3(x, 0.29, 0.055), X, Z, 0.24, 0.42)
		else:
			E.ventana(Vector3(x, 0.54, 0.055), X, Z, 0.18, 0.30)
		if i < 4:
			E.ventana(Vector3(-0.53 + i * 0.22, 1.15, -0.185), X, Z, 0.14, 0.18)
	for z: float in [-0.20, -0.50, -0.80]:
		E.ventana(Vector3(0.535, 0.54, z), -Z, X, 0.18, 0.30)
	E.ventana(Vector3(0.275, 1.15, -0.50), -Z, X, 0.18, 0.18)
	for x: float in [-0.88, 0.48]:
		E.tapiz(Vector3(x, 0.72, 0.09), X, Z, 0.10, 0.36)
	_gradas(Vector3(-0.20, 0.29, 0.31), 0.46, 0.26, Color(0.74, 0.72, 0.66), 5, 0.055)
	for x in 13: # balaustrada blanca
		var px := -1.12 + x * 0.153
		if absf(px + 0.20) > 0.26:
			T.viga(Vector3(px, 0.29, 0.29), Vector3(px, 0.42, 0.29), 0.034, Color(0.90, 0.88, 0.82), "cal")
	for q: Vector2 in [Vector2(-1.14, -0.46), Vector2(0.06, 0.74)]:
		T.viga(Vector3(q.x, 0.39, 0.29), Vector3(q.y, 0.39, 0.29), 0.026, Color(0.90, 0.88, 0.82), "cal")
	T.viga(Vector3(0.73, 0.39, 0.29), Vector3(0.73, 0.39, -1.24), 0.026, Color(0.90, 0.88, 0.82), "cal")
	for i in 10:
		T.viga(Vector3(0.73, 0.29, 0.26 - i * 0.164), Vector3(0.73, 0.42, 0.26 - i * 0.164), 0.034, Color(0.90, 0.88, 0.82), "cal")
	E.ger(Vector3(-0.98, 0.03, 0.96), 0.34, 0.9)
	E.nave(Vector3(0.92, 0.10, 0.10), Vector3(1.28, 0.52, 0.70), Z, 0.7) # pabellón lateral
	T.parte("cimiento")
	T.caja("piedra", Vector3(0.86, 0.03, 0.04), Vector3(1.34, 0.10, 0.76), Color(0.60, 0.58, 0.53))
	T.parte("detalle")
	E.puerta(Vector3(1.10, 0.10, 0.715), X, Z, 0.18, 0.30)
	E.ventana(Vector3(1.295, 0.34, 0.40), -Z, X, 0.18, 0.20)
	T.caja("piedra", Vector3(0.36, 0.03, 0.82), Vector3(0.72, 0.12, 1.02), Color(0.46, 0.48, 0.46)) # tortuga con estela
	T.bola("piedra", Transform3D(Basis(), Vector3(0.54, 0.13, 0.92)), Vector3(0.17, 0.09, 0.12), Color(0.50, 0.52, 0.49), 12)
	T.bola("piedra", Transform3D(Basis(), Vector3(0.35, 0.16, 0.92)), Vector3(0.055, 0.045, 0.045), Color(0.50, 0.52, 0.49), 9)
	T.caja("piedra", Vector3(0.45, 0.18, 0.89), Vector3(0.63, 0.66, 0.95), Color(0.56, 0.57, 0.54))
	for i in 5:
		T.caja("vidrio", Vector3(0.48, 0.28 + i * 0.065, 0.95), Vector3(0.60, 0.295 + i * 0.065, 0.955), Color(0.24, 0.25, 0.24))
	for x: float in [-0.52, 0.12]:
		_sulde(Vector3(x, 0.03, 0.86), 0.96)
	E.bandera(Vector3(-1.24, 0.03, 0.50), 1.1)
	E.bandera(Vector3(0.84, 0.03, -1.16), 1.2)
	_caballo(Vector3(0.96, 0.03, 1.12), 0.6, Color(0.62, 0.42, 0.22))
	_matas([Vector2(-0.40, 1.30), Vector2(0.30, 1.30), Vector2(1.30, -0.20)])
	T.andamio(Vector3(-0.92, 0.2, 0.10), Vector3(0.52, 0.2, 0.10), Z * 0.18, 1.0)


## Templo-palacio: mole encalada de dos plantas con franja granate, mirador dorado en la azotea, estupa, ruedas de rezo y recinto.
func _templo() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.2
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.03, 1.40), Color(0.68, 0.62, 0.50))
	E.zocalo(Vector3(-1.14, 0.03, -1.16), Vector3(0.62, 0.4, 0.14), 0.12)
	E.nave(Vector3(-1.10, 0.10, -1.12), Vector3(0.58, 1.02, 0.10), X)
	T.parte("detalle")
	for i in 6:
		var x := -0.96 + i * 0.28
		E.ventana(Vector3(x, 0.70, 0.115), X, Z, 0.15, 0.24)
		if i != 2 and i != 3:
			E.ventana(Vector3(x, 0.32, 0.115), X, Z, 0.15, 0.22)
	for z: float in [-0.12, -0.40, -0.68, -0.96]:
		E.ventana(Vector3(0.595, 0.70, z), -Z, X, 0.15, 0.24)
		E.ventana(Vector3(0.595, 0.32, z), -Z, X, 0.15, 0.22)
	# pórtico
	for x: float in [-0.52, -0.26, 0.0]:
		T.cilindro("madera", Vector3(x, 0.03, 0.40), 0.038, 0.034, 0.50, Color(0.62, 0.14, 0.09), 10)
		T.caja("oro", Vector3(x - 0.06, 0.50, 0.36), Vector3(x + 0.06, 0.55, 0.44), E.ORO)
	T.caja("madera", Vector3(-0.60, 0.55, 0.08), Vector3(0.08, 0.62, 0.46), E.S.friso)
	T.caja("equipo", Vector3(-0.61, 0.57, 0.46), Vector3(0.09, 0.61, 0.472), Piezas.EQUIPO)
	E.puerta(Vector3(-0.26, 0.10, 0.115), X, Z, 0.28, 0.40)
	# mirador dorado sobre la azotea
	T.parte("muro")
	E.S.muro = "columnas"
	E.S.friso = Color(0.80, 0.56, 0.18)
	E.S.marco = Color(0.58, 0.15, 0.09)
	E.cuerpo(Vector3(-0.60, 1.06, -0.82), Vector3(0.08, 1.38, -0.22))
	E.S.techo = "teja"
	E.S.techo_c = [Color(0.72, 0.50, 0.16), Color(0.66, 0.45, 0.13), Color(0.84, 0.64, 0.26)]
	E.S.lima_c = Color(0.90, 0.70, 0.28)
	E.S.canal = true
	E.S.forma = "irimoya"
	E.cubierta(Vector3(-0.60, 1.38, -0.82), Vector3(0.08, 1.38, -0.22), X, 0.40, true)
	T.parte("detalle")
	for x: float in [-0.46, -0.26, -0.06]:
		E.ventana(Vector3(x, 1.22, -0.205), X, Z, 0.13, 0.18)
	E.ventana(Vector3(0.095, 1.22, -0.52), -Z, X, 0.18, 0.18)
	for q: Vector3 in [Vector3(-1.02, 1.12, 0.04), Vector3(0.52, 1.12, 0.04), Vector3(0.52, 1.12, -1.04)]: # estandartes dorados
		T.torno("oro", Transform3D(Basis(), q), [[0.0, 0.045, 0.045], [0.12, 0.055, 0.055], [0.15, 0.02, 0.02], [0.22, 0.004, 0.004]], E.ORO, 10)
	T.torno("oro", Transform3D(Basis(X, PI / 2), Vector3(-0.26, 1.20, 0.05)), [[-0.01, 0.075, 0.075], [0.01, 0.075, 0.075]], E.ORO, 14) # rueda y ciervos
	for s: float in [-1.0, 1.0]:
		T.bola("oro", Transform3D(Basis(), Vector3(-0.26 + 0.15 * s, 1.16, 0.05)), Vector3(0.055, 0.032, 0.02), E.ORO, 8)
		T.miembro("oro", Vector3(-0.26 + 0.11 * s, 1.17, 0.05), Vector3(-0.26 + 0.09 * s, 1.24, 0.05), 0.014, 0.018, E.ORO)
	_estupa(Vector3(1.04, 0.03, -0.66), 1.0)
	_estupa(Vector3(1.04, 0.03, 0.0), 1.0)
	E.S.marco = Color(0.70, 0.26, 0.11)
	E.ger(Vector3(-0.98, 0.03, 0.94), 0.34, 0.9)
	T.parte("detalle")
	for i in 6: # ruedas de rezo
		var p := Vector3(0.36 + i * 0.15, 0.03, 0.62)
		T.viga(p, p + Y * 0.40, 0.012, Color(0.58, 0.15, 0.09))
		T.cilindro("oro", p + Y * 0.12, 0.052, 0.052, 0.18, E.ORO, 12)
		T.cilindro("equipo", p + Y * 0.18, 0.055, 0.055, 0.05, Piezas.EQUIPO, 12)
	T.viga(Vector3(0.28, 0.44, 0.62), Vector3(1.20, 0.44, 0.62), 0.05, Color(0.58, 0.15, 0.09))
	for i in 9: # cintas de rezo del asta a la azotea
		var k := (i + 0.5) / 9.0
		var p := Vector3(-0.54, 0.92, 0.98).lerp(Vector3(0.56, 1.06, 0.10), k) - Y * 0.14 * sin(PI * k)
		T.bloque("tela", Transform3D(Basis(Y, 0.67), p), Vector3(0.09, 0.09, 0.008), [Color(0.16, 0.34, 0.66), Color(0.92, 0.90, 0.84), Color(0.74, 0.16, 0.10), Color(0.20, 0.46, 0.20), Color(0.86, 0.66, 0.16)][i % 5])
	E.bandera(Vector3(-0.54, 0.03, 0.98), 1.0)
	E.bandera(Vector3(0.10, 0.03, 0.98), 1.0)
	_matas([Vector2(-0.36, 1.30), Vector2(0.60, 1.20), Vector2(1.24, 0.98)])
	T.andamio(Vector3(-1.1, 0, 0.16), Vector3(0.56, 0, 0.16), Z * 0.18, 1.0)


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


## Palacio de gobierno de columnata blanca con estatua sedente bajo marquesina de cristal, y torre de vidrio en vela.
func _gobierno() -> void:
	T.alto_muro = 1.4
	T.alto_techo = 2.3
	var claro := Color(0.90, 0.89, 0.86)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.60, 0.60, 0.58))
	for i in 10:
		for j in 4:
			T.caja("piedra", Vector3(-1.40 + i * 0.281, 0.03, 0.30 + j * 0.277), Vector3(-1.40 + i * 0.281 + 0.274, 0.036, 0.30 + j * 0.277 + 0.27), T.tono(Color(0.68, 0.66, 0.62), 0.05))
	# torre en vela
	T.parte("muro")
	for f in 12:
		var t := f / 11.0
		var w := 0.40 * sqrt(1.0 - 0.72 * t * t)
		T.caja("vidrio", Vector3(0.86 - w, 0.03 + f * 0.185, -1.26), Vector3(0.86 + w * 0.92, 0.18 + f * 0.185, -0.66), Color(0.10, 0.30, 0.52))
		T.caja("cal", Vector3(0.85 - w, 0.18 + f * 0.185, -1.27), Vector3(0.87 + w * 0.92, 0.215 + f * 0.185, -0.65), Color(0.78, 0.84, 0.90))
	T.caja("equipo", Vector3(0.70, 2.04, -1.10), Vector3(1.0, 2.30, -0.80), Piezas.EQUIPO)
	T.viga(Vector3(0.86, 2.30, -0.96), Vector3(0.86, 2.62, -0.96), 0.014, Color(0.80, 0.80, 0.80), "acero")
	# palacio
	T.caja("cal", Vector3(-1.26, 0.03, -1.10), Vector3(0.60, 0.98, -0.06), claro * 0.94)
	T.caja("vidrio", Vector3(-1.10, 0.16, -0.07), Vector3(0.44, 0.86, -0.05), Color(0.18, 0.30, 0.40))
	for i in 12:
		T.caja("cal", Vector3(-1.13 + i * 0.142, 0.13, -0.06), Vector3(-1.08 + i * 0.142, 0.88, 0.02), claro)
	for z in 5:
		P.cristal(Vector3(0.61, 0.68, -0.18 - z * 0.20), -Z, X, 0.11, 0.24, 1)
		P.cristal(Vector3(0.61, 0.32, -0.18 - z * 0.20), -Z, X, 0.11, 0.24, 1)
	T.parte("techo")
	T.caja("cal", Vector3(-1.30, 0.98, -1.14), Vector3(0.64, 1.07, 0.05), claro)
	T.caja("equipo", Vector3(-1.305, 1.0, 0.05), Vector3(0.645, 1.05, 0.062), Piezas.EQUIPO)
	T.caja("cal", Vector3(-1.24, 1.07, -1.08), Vector3(0.58, 1.076, -0.01), Color(0.50, 0.50, 0.50))
	E.S.marco = Color(0.80, 0.56, 0.18) # cúpula-yurta de ceremonias
	T.cilindro("cal", Vector3(-0.33, 1.07, -0.60), 0.36, 0.36, 0.16, claro, 24)
	T.torno("vidrio", Transform3D(Basis(), Vector3(-0.33, 1.23, -0.60)), [[0.0, 0.38, 0.38], [0.10, 0.28, 0.28], [0.17, 0.12, 0.12], [0.20, 0.02, 0.02]], Color(0.18, 0.44, 0.60), 24)
	P.aro(Vector3(-0.33, 1.235, -0.60), 0.38, 0.030, E.ORO, "oro")
	T.parte("detalle")
	E.bandera(Vector3(-0.33, 1.42, -0.60), 0.52)
	# marquesina y estatua
	T.caja("piedra", Vector3(-0.66, 0.03, -0.02), Vector3(0.0, 0.16, 0.34), Color(0.62, 0.58, 0.52))
	_gradas(Vector3(-0.33, 0.16, 0.34), 0.66, 0.13, Color(0.66, 0.62, 0.56), 4, 0.05)
	for x: float in [-0.62, -0.04]:
		T.cilindro("cal", Vector3(x, 0.16, 0.28), 0.030, 0.030, 0.80, claro, 10)
	T.bloque("vidrio", Transform3D(Basis(X, 0.20), Vector3(-0.33, 0.96, 0.18)), Vector3(0.80, 0.030, 0.46), Color(0.34, 0.60, 0.72))
	var b := Color(0.36, 0.27, 0.16)
	T.caja("piedra", Vector3(-0.45, 0.16, 0.08), Vector3(-0.21, 0.26, 0.28), Color(0.52, 0.48, 0.43))
	T.caja("oro", Vector3(-0.44, 0.26, 0.09), Vector3(-0.22, 0.52, 0.14), b * 0.8)
	T.torno("oro", Transform3D(Basis(), Vector3(-0.33, 0.26, 0.19)), [[0.0, 0.105, 0.085], [0.10, 0.10, 0.08], [0.24, 0.075, 0.06], [0.29, 0.03, 0.03]], b, 12)
	T.bola("oro", Transform3D(Basis(), Vector3(-0.33, 0.60, 0.19)), Vector3(0.040, 0.048, 0.040), b * 1.1, 9)
	T.cilindro("oro", Vector3(-0.33, 0.62, 0.19), 0.05, 0.02, 0.05, b, 10)
	# monumento ecuestre de la plaza
	T.caja("piedra", Vector3(0.34, 0.036, 0.72), Vector3(0.74, 0.26, 1.0), Color(0.62, 0.52, 0.44))
	_caballo(Vector3(0.54, 0.26, 0.86), 0.5, Color(0.30, 0.34, 0.27))
	T.miembro("oro", Vector3(0.54, 0.58, 0.86), Vector3(0.54, 0.82, 0.86), 0.055, 0.045, Color(0.30, 0.34, 0.27))
	T.bola("oro", Transform3D(Basis(), Vector3(0.54, 0.88, 0.86)), Vector3(0.036, 0.042, 0.036), Color(0.30, 0.34, 0.27), 9)
	T.miembro("oro", Vector3(0.55, 0.78, 0.89), Vector3(0.72, 0.88, 0.98), 0.018, 0.014, Color(0.30, 0.34, 0.27))
	for i in 4:
		E.bandera(Vector3(0.80 + i * 0.15, 0.036, 0.40), 0.74)
	for x: float in [-1.10, -0.76, 0.12]:
		E.arbol(Vector3(x, 0.036, 0.56), 0.40, Color(0.22, 0.42, 0.14))
	P.coche(Vector3(-0.86, 0.036, 1.14))
	P.coche(Vector3(1.10, 0.036, 1.10))
	E.farola(Vector3(-0.30, 0.036, 1.20))
	T.andamio(Vector3(-1.2, 0, 0.06), Vector3(0.6, 0, 0.06), Z * 0.14, 0.9)
