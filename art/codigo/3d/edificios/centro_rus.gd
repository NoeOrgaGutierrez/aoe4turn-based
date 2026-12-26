extends RefCounted
## Centro urbano de los rus, uno por edad: aldea de cazadores de mamuts, recinto de troncos, palacio del príncipe de madera, palacio de
## torres de ladrillo, ayuntamiento neoclásico con atalaya de bomberos y casa de los consejos.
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
		r["building/town_center_rus" + ("" if e == 1 else "_age%d" % e)] = {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_cazadores", "_recinto", "_terem", "_palacio", "_gobierno", "_consejos"][E.edad - 1])


func _matas(puntos: Array, flor := Color(0, 0, 0, 0)) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.075, Color(0.22, 0.36, 0.11), 40, flor)



func _colmillo(o: Vector3, u: Vector3, alto: float, g: float) -> void:
	var antes := o
	for i in 8:
		var t := (i + 1) / 8.0
		var q := o + u * alto * (0.40 * t * t * t - 0.22 * sin(t * PI)) + Y * alto * sin(t * 1.45)
		T.miembro("cal", antes, q, g * (1.1 - t * 0.8), g * (1.0 - t * 0.85), Color(0.85, 0.78, 0.63))
		antes = q


func _abeto(p: Vector3, alto: float) -> void:
	T.viga(p, p + Y * 0.12, 0.035, Piezas.TABLA)
	for k in 4:
		T.cilindro("hoja", p + Y * (0.09 + k * alto * 0.21), alto * 0.21 * (1.0 - k * 0.2), 0.015, alto * 0.34, T.tono(Color(0.11, 0.25, 0.12), 0.08), 11)


## Gran choza de huesos, otras dos menores, arco de colmillos, cráneo de mamut y cocina.
func _cazadores() -> void:
	T.alto_muro = 0.7
	T.alto_techo = 1.4
	E.choza(Vector3(-0.42, 0, -0.50), 0.88, 1.50, 0.78)
	E.choza(Vector3(0.92, 0, -0.84), 0.46, 0.80, 0.9, false)
	E.choza(Vector3(-0.90, 0, 0.92), 0.44, 0.78, 0.5, false)
	T.parte("detalle")
	var u := Vector3(0.707, 0, -0.707)
	_colmillo(Vector3(0.56, 0, 0.56) - u * 0.36, u, 0.92, 0.052)
	_colmillo(Vector3(0.56, 0, 0.56) + u * 0.36, -u, 0.92, 0.052)
	T.viga(Vector3(0.56, 0.87, 0.56) - u * 0.10, Vector3(0.56, 0.87, 0.56) + u * 0.10, 0.040, Piezas.TABLA)
	E.placa("equipo", Vector3(0.56, 0.70, 0.56), u, Vector3(0.707, 0, 0.707), 0.24, 0.28, 0.016, Piezas.EQUIPO)
	for i in 9: # montón de huesos y colmillos
		var g := i * 0.7
		var o := Vector3(1.18, 0.03 + 0.035 * int(i / 3.0), 0.34)
		T.miembro("cal", o - Vector3(cos(g), 0, sin(g)) * 0.17, o + Vector3(cos(g), 0.10, sin(g)) * 0.17, 0.034, 0.026, T.tono(Color(0.82, 0.75, 0.60), 0.10))
	P.hoguera(Vector3(0.14, 0, 1.0), 0.15)
	for i in 5:
		var a := TAU * i / 5 + 0.3
		T.bola("piedra", Transform3D(Basis(), Vector3(0.14 + cos(a) * 0.32, 0.04, 1.0 + sin(a) * 0.32)), Vector3(0.08, 0.06, 0.07), Piezas.PIEDRA[i % 4], 9)
	var c0 := Vector3(0.62, 0, 1.28)
	var c1 := Vector3(1.16, 0, 0.98)
	for q: Vector3 in [c0, c1]:
		T.viga(q, q + Y * 0.44, 0.032, Piezas.TABLA)
	T.viga(c0 + Y * 0.42, c1 + Y * 0.42, 0.026, Piezas.TABLA)
	for i in 6:
		T.bloque("cuero", Transform3D(Basis(Y, 0.5), c0.lerp(c1, (i + 0.5) / 6) + Y * 0.30), Vector3(0.055, 0.21, 0.016), T.tono(Color(0.52, 0.20, 0.14), 0.15), 0.010)
	P.lena(Vector3(-0.30, 0, 1.24), 3, 0.28)
	_abeto(Vector3(0.36, 0, -1.26), 0.72)
	_abeto(Vector3(-1.28, 0, 0.16), 0.60)
	_matas([Vector2(1.34, -0.24), Vector2(0.1, 1.38), Vector2(1.36, 0.8), Vector2(-1.34, 0.5)])
	P.humo(Vector3(-0.42, 1.12, -0.50), 0.09)
	T.andamio(Vector3(-0.9, 0, 0.5), Vector3(0.4, 0, 0.5), Z * 0.14, 0.5)


## Recinto con empalizada: salón de troncos con cubierta de hierba, torre de vigía, almacén y pilar del dios.
func _recinto() -> void:
	T.alto_muro = 0.62
	T.alto_techo = 1.7
	T.parte("cimiento")
	T.caja("tierra", Vector3(-1.32, 0, -1.30), Vector3(1.32, 0.05, 1.32), Color(0.36, 0.28, 0.18), 0.02)
	E.pabellon(Vector3(-0.92, 0.05, -0.94), Vector3(0.52, 0.66, 0.04), X)
	T.parte("detalle")
	E.puerta(Vector3(-0.20, 0.05, 0.06), X, Z, 0.32, 0.48)
	for x: float in [-0.70, 0.26]:
		E.ventana(Vector3(x, 0.40, 0.07), X, Z, 0.18, 0.17)
	E.placa("equipo", Vector3(0.55, 0.82, -0.45), -Z, X, 0.30, 0.24, 0.02, Piezas.EQUIPO)
	E.ventana(Vector3(0.55, 0.40, -0.45), -Z, X, 0.22, 0.17)
	for z: float in [-0.76, -0.14]:
		P.escudo(Vector3(0.57, 0.40, z), X, 0.10)
	# torre de vigía de troncos
	var t := Vector3(0.96, 0.05, -0.92)
	T.parte("muro")
	E.cuerpo(t - Vector3(0.25, 0, 0.25), t + Vector3(0.25, 1.02, 0.25))
	T.caja("madera", t + Vector3(-0.33, 1.02, -0.33), t + Vector3(0.33, 1.07, 0.33), Piezas.TABLA)
	for q: Vector2 in [Vector2(-0.29, 0.29), Vector2(0.29, 0.29), Vector2(0.29, -0.29), Vector2(-0.29, -0.29)]:
		T.viga(t + Vector3(q.x, 1.05, q.y), t + Vector3(q.x, 1.50, q.y), 0.045, Piezas.TABLA)
	for i in 6:
		E.placa("madera", t + Vector3(-0.25 + i * 0.10, 1.16, 0.30), X, Z, 0.09, 0.19, 0.02, T.tono(E.S.muro_c[1], 0.12))
		E.placa("madera", t + Vector3(0.30, 1.16, -0.25 + i * 0.10), -Z, X, 0.09, 0.19, 0.02, T.tono(E.S.muro_c[1], 0.12))
	E.piramide(t + Vector3(-0.31, 1.48, -0.31), t + Vector3(0.31, 1.48, 0.31), 0.42, 0.06)
	E.bandera(t + Y * 1.86, 0.36)
	# empalizada con puerta
	T.parte("muro")
	for l: Array in [[Vector3(-1.34, 0.0, 1.32), X, 37], [Vector3(1.34, 0.0, 1.32), -Z, 26]]:
		for i in int(l[2]):
			var q: Vector3 = l[0] + l[1] * i * 0.0725
			if l[1] == X and absf(q.x + 0.20) < 0.24:
				continue
			var h := T.rng.randf_range(0.34, 0.42)
			T.cilindro("madera", q, 0.038, 0.034, h, T.tono(E.S.muro_c[i % 3], 0.14), 7)
			T.cilindro("madera", q + Y * h, 0.034, 0.002, 0.07, Piezas.TABLA * 1.7, 7)
	T.parte("detalle")
	for x: float in [-0.46, 0.06]:
		T.cilindro("madera", Vector3(x, 0, 1.32), 0.055, 0.05, 0.80, E.S.muro_c[1], 9)
	E.tejado(Vector3(-0.54, 0.78, 1.20), Vector3(0.14, 0.78, 1.44), X, 0.15, 0.03, 0.03)
	E.placa("equipo", Vector3(-0.20, 0.64, 1.34), X, Z, 0.46, 0.15, 0.02, Piezas.EQUIPO)
	# pilar del dios con cuatro caras
	var p := Vector3(0.62, 0.05, 0.52)
	for i in 10:
		var a := TAU * i / 10
		T.bola("piedra", Transform3D(Basis(Y, a), p + Vector3(cos(a), 0.02, sin(a)) * Vector3(0.24, 1, 0.24)), Vector3(0.06, 0.05, 0.05), Piezas.PIEDRA[i % 4], 8)
	T.cilindro("madera", p, 0.075, 0.066, 0.56, Color(0.46, 0.32, 0.20), 9, true)
	T.cilindro("equipo", p + Y * 0.30, 0.074, 0.074, 0.07, Piezas.EQUIPO, 9)
	T.bola("madera", Transform3D(Basis(), p + Y * 0.68), Vector3(0.09, 0.13, 0.09), Color(0.52, 0.38, 0.24), 9)
	T.cilindro("oro", p + Y * 0.76, 0.092, 0.05, 0.06, E.ORO, 9)
	for s: float in [-1.0, 1.0]:
		T.bola("vidrio", Transform3D(Basis(), p + Vector3(0.055, 0.70, 0.055) + Vector3(0.707, 0, -0.707) * 0.034 * s), Vector3.ONE * 0.016, E.NEGRO, 6)
	P.hoguera(Vector3(-0.72, 0.05, 0.70), 0.12)
	E.armero(Vector3(-1.04, 0.05, 0.30), X, Z, 0.40)
	P.barril(Vector3(0.96, 0.05, 0.02), 0.08, 0.19)
	P.barril(Vector3(1.10, 0.05, 0.14), 0.08, 0.19)
	P.lena(Vector3(1.02, 0.05, 0.86), 4, 0.30)
	E.muneco(Vector3(0.20, 0.05, 0.86))
	P.humo(Vector3(-0.3, 1.2, -0.45), 0.09)
	T.andamio(Vector3(-0.9, 0, 0.06), Vector3(0.5, 0, 0.06), Z * 0.20, 0.6)


## Palacio del príncipe: cuerpos de troncos a distintas alturas, tejados empinados, torre con bulbo y escalinata.
func _terem() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.6
	T.parte("cimiento")
	T.caja("madera", Vector3(-1.38, 0, -1.34), Vector3(1.36, 0.035, 1.02), Color(0.40, 0.32, 0.22))
	for i in 22:
		T.caja("madera", Vector3(-1.38 + i * 0.1246, 0.035, -1.34), Vector3(-1.38 + i * 0.1246 + 0.116, 0.042, 1.02), T.tono(Color(0.46, 0.37, 0.26), 0.10))
	var a := Vector3(-1.06, 0.04, -1.06)
	var b := Vector3(-0.02, 1.34, 0.14)
	E.zocalo(a, b, 0.12)
	E.nave(a + Y * 0.10, b, Z)
	E.calado(Vector3(-0.54, 1.34, 0.14), X, Z, 0.52, 0.65)
	var c := Vector3(0.02, 0.04, -1.02) # ala
	var d := Vector3(1.12, 0.92, -0.16)
	E.zocalo(c, d, 0.12)
	E.nave(c + Y * 0.10, d, X)
	E.calado(Vector3(1.12, 0.92, -0.59), -Z, X, 0.43, 0.54)
	T.parte("detalle")
	for y: float in [0.72, 1.10]:
		for x: float in [-0.86, -0.54, -0.22]:
			E.ventana(Vector3(x, y, 0.17), X, Z, 0.14, 0.19)
			E.placa("madera", Vector3(x, y + 0.13, 0.17), X, Z, 0.21, 0.05, 0.05, E.S.marco * 1.08)
	E.ventana(Vector3(-0.54, 1.56, 0.16), X, Z, 0.15, 0.18)
	E.placa("equipo", Vector3(-0.54, 1.365, 0.17), X, Z, 0.96, 0.06, 0.03, Piezas.EQUIPO)
	E.placa("madera", Vector3(-0.54, 0.91, 0.165), X, Z, 1.06, 0.045, 0.04, E.S.marco)
	E.arco(Vector3(-0.54, 0.04, 0.17), X, Z, 0.34, 0.46, Piezas.EQUIPO, false, "equipo", E.S.marco)
	for x: float in [0.28, 0.56, 0.84]:
		E.ventana(Vector3(x, 0.64, -0.13), X, Z, 0.14, 0.19)
		E.placa("madera", Vector3(x, 0.77, -0.13), X, Z, 0.21, 0.05, 0.05, E.S.marco * 1.08)
	for z: float in [-0.40, -0.78]:
		E.ventana(Vector3(1.15, 0.64, z), -Z, X, 0.14, 0.19)
	E.ventana(Vector3(1.14, 1.10, -0.59), -Z, X, 0.14, 0.17)
	E.placa("equipo", Vector3(1.15, 0.93, -0.59), -Z, X, 0.80, 0.055, 0.03, Piezas.EQUIPO)
	# torre octogonal con chapitel y bulbo
	var t := Vector3(0.10, 0.04, -0.72)
	T.parte("muro")
	T.cilindro("madera", t, 0.32, 0.32, 1.92, (E.S.muro_c[0] as Color) * 0.8, 8)
	for f in 22:
		for i in 8:
			var g := TAU * (i + 0.5) / 8
			var n := Vector3(cos(g), 0, sin(g))
			if n.x + n.z > -0.4:
				T.viga(t + n * 0.298 - Vector3(-n.z, 0, n.x) * 0.135 + Y * (0.04 + f * 0.086), t + n * 0.298 + Vector3(-n.z, 0, n.x) * 0.135 + Y * (0.04 + f * 0.086), 0.080, T.tono(E.S.muro_c[f % 3], 0.12))
	T.parte("techo")
	T.cilindro("madera", t + Y * 1.92, 0.44, 0.10, 0.62, E.S.techo_c[1], 8)
	T.cono_paja(t + Y * 1.92, 0.45, 0.78, E.S.techo_c, 11, func(_a: float, r: float) -> bool: return r < 0.09, "madera")
	E.cupulin(t + Y * 2.50, 0.10, 0.12, Color(0.62, 0.58, 0.50), "madera", E.S.muro_c[2], 1.4)
	T.parte("detalle")
	for g: float in [0.39, 1.18]:
		var n := Vector3(cos(g), 0, sin(g))
		E.arco(t + n * 0.335 + Y * 1.44, Vector3(n.z, 0, -n.x), n, 0.15, 0.30, E.NEGRO, false, "vidrio", E.S.marco)
	# escalinata cubierta al frente
	T.parte("muro")
	T.caja("madera", Vector3(0.10, 0.04, -0.16), Vector3(0.56, 0.46, 0.26), (E.S.muro_c[0] as Color) * 0.75)
	E.pano(Vector3(0.56, 0.04, 0.26), -Z, X, 0.42, 0.42)
	for i in 7:
		T.caja("madera", Vector3(0.14, 0.04, 0.26 + i * 0.085), Vector3(0.52, 0.42 - i * 0.055, 0.345 + i * 0.085), T.tono(Piezas.TABLA * 1.25, 0.08))
	T.parte("detalle")
	for q: Vector2 in [Vector2(0.13, 0.24), Vector2(0.53, 0.24), Vector2(0.53, -0.12)]:
		T.torno("madera", Transform3D(Basis(), Vector3(q.x, 0.46, q.y)), [[0.0, 0.026, 0.026], [0.10, 0.044, 0.044], [0.20, 0.026, 0.026], [0.42, 0.028, 0.028]], E.S.marco, 10)
	E.tejado(Vector3(0.10, 0.88, -0.16), Vector3(0.56, 0.88, 0.27), Z, 0.36, 0.05, 0.05)
	E.calado(Vector3(0.33, 0.88, 0.24), X, Z, 0.23, 0.36)
	E.puerta(Vector3(0.33, 0.46, -0.145), X, Z, 0.20, 0.32)
	E.chimenea(Vector3(-0.80, 1.66, -0.60), 0.46, 0.17, 1)
	# patio
	E.puesto(Vector3(-1.06, 0.04, 0.72), 0.46)
	E.pozo(Vector3(-0.44, 0.04, 0.80))
	P.barril(Vector3(0.84, 0.04, 0.12), 0.085, 0.20)
	P.barril(Vector3(1.02, 0.04, 0.20), 0.08, 0.19)
	E.armero(Vector3(0.98, 0.04, 0.62), X, Z, 0.42)
	P.lena(Vector3(1.10, 0.04, -0.02), 3, 0.26)
	E.saco(Vector3(-0.72, 0.04, 0.98))
	_abeto(Vector3(1.22, 0, -1.20), 0.80)
	_abeto(Vector3(1.24, 0, 1.18), 0.62)
	_matas([Vector2(-1.30, 1.20), Vector2(0.60, 1.26), Vector2(-0.2, 1.24), Vector2(1.38, 0.5)])
	P.humo(Vector3(-0.80, 2.16, -0.60), 0.08)
	T.andamio(Vector3(-1.0, 0, 0.16), Vector3(0.0, 0, 0.16), Z * 0.24, 1.1)


## Palacio de ladrillo rojo y piedra blanca: torre de entrada con chapitel, cuerpos con arquerías y cúpulas doradas.
func _palacio() -> void:
	T.alto_muro = 1.25
	T.alto_techo = 2.7
	var blanco: Color = E.S.marco
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.38, 0, -1.36), Vector3(1.36, 0.045, 1.04), Color(0.54, 0.50, 0.45))
	var a := Vector3(-1.20, 0.04, -1.08)
	var b := Vector3(1.10, 1.06, 0.04)
	E.zocalo(a, b, 0.14, [blanco, blanco * 0.92])
	E.nave(a + Y * 0.12, b, X, 1.0)
	T.parte("muro")
	for y: float in [0.56, 0.99]:
		T.caja("cal", Vector3(a.x - 0.01, y, b.z - 0.01), Vector3(b.x + 0.035, y + 0.05, b.z + 0.035), blanco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z), Vector3(b.x + 0.035, y + 0.05, b.z + 0.035), blanco)
	T.parte("detalle")
	for i in 14: # arquillos de coronación
		var x := a.x + 0.09 + i * 0.163
		T.bola("cal", Transform3D(Basis(), Vector3(x, 1.055, b.z + 0.02)), Vector3(0.072, 0.085, 0.024), blanco, 10)
		if i < 7:
			T.bola("cal", Transform3D(Basis(), Vector3(b.x + 0.02, 1.055, b.z - 0.08 - i * 0.158)), Vector3(0.024, 0.085, 0.070), blanco, 10)
	for x: float in [-1.02, -0.76, 0.50, 0.74, 0.98]:
		E.ventana(Vector3(x, 0.79, b.z + 0.003), X, Z, 0.14, 0.24)
		E.arco(Vector3(x, 0.16, b.z + 0.012), X, Z, 0.16, 0.34, Color(0.09, 0.08, 0.08), false, "vidrio", blanco)
	for z: float in [-0.16, -0.40, -0.64, -0.88]:
		E.ventana(Vector3(b.x + 0.003, 0.79, z), -Z, X, 0.14, 0.24)
		E.ventana(Vector3(b.x + 0.003, 0.34, z), -Z, X, 0.13, 0.20)
	# torre de entrada en tres cuerpos
	var t := Vector3(-0.14, 0.04, 0.02)
	T.parte("muro")
	E.cuerpo(t + Vector3(-0.38, 0, -0.36), t + Vector3(0.38, 1.30, 0.36))
	for q: Vector2 in [Vector2(-0.36, 0.35), Vector2(0.37, 0.35), Vector2(0.37, -0.34)]:
		T.cilindro("cal", t + Vector3(q.x, 0, q.y), 0.042, 0.042, 1.28, blanco, 10)
	for y: float in [0.66, 1.26]:
		T.caja("cal", t + Vector3(-0.41, y, -0.38), t + Vector3(0.42, y + 0.055, 0.40), blanco)
	T.parte("detalle")
	for i in 5:
		T.bola("cal", Transform3D(Basis(), t + Vector3(-0.31 + i * 0.155, 1.33, 0.37)), Vector3(0.072, 0.10, 0.024), blanco, 10)
		T.bola("cal", Transform3D(Basis(), t + Vector3(0.39, 1.33, -0.30 + i * 0.15)), Vector3(0.024, 0.10, 0.072), blanco, 10)
	T.parte("muro")
	E.cuerpo(t + Vector3(-0.25, 1.30, -0.25), t + Vector3(0.25, 1.80, 0.25))
	T.caja("cal", t + Vector3(-0.28, 1.76, -0.28), t + Vector3(0.28, 1.82, 0.28), blanco)
	E.piramide(t + Vector3(-0.25, 1.82, -0.25), t + Vector3(0.25, 1.82, 0.25), 0.80, 0.03)
	T.parte("detalle")
	T.viga(t + Y * 2.58, t + Y * 2.86, 0.016, E.ORO, "oro")
	T.bola("oro", Transform3D(Basis(), t + Y * 2.70), Vector3.ONE * 0.035, E.ORO, 8)
	E.arco(t + Vector3(0, 0, 0.372), X, Z, 0.36, 0.54, Piezas.EQUIPO, false, "equipo", blanco)
	E.placa("vidrio", t + Vector3(0, 0.27, 0.375), X, Z, 0.010, 0.52, 0.03, E.NEGRO)
	E.reloj(t + Vector3(0, 1.54, 0.26), X, Z, 0.15)
	E.arco(t + Vector3(0.262, 1.38, 0), -Z, X, 0.17, 0.32, E.NEGRO, false, "vidrio", blanco)
	for x: float in [-0.15, 0.15]:
		E.ventana(t + Vector3(x, 0.95, 0.363), X, Z, 0.14, 0.26)
		E.ventana(t + Vector3(0.383, 0.95, x), -Z, X, 0.14, 0.26)
	E.tapiz(t + Vector3(-0.27, 0.66, 0.40), X, Z, 0.10, 0.44)
	E.tapiz(t + Vector3(0.27, 0.66, 0.40), X, Z, 0.10, 0.44)
	for q: Array in [[Vector3(0.80, 1.36, -0.52), 0.125, 0.30], [Vector3(0.50, 1.50, -0.52), 0.09, 0.26]]:
		E.cupulin(q[0], q[1], q[2], E.ORO * 0.95, "oro", blanco)
	E.chimenea(Vector3(0.98, 1.10, -0.86), 0.40, 0.16, 1)
	# plaza
	E.puesto(Vector3(-1.10, 0.04, 0.68), 0.48)
	E.puesto(Vector3(0.56, 0.04, 0.66), 0.46)
	E.pozo(Vector3(1.12, 0.04, 0.50))
	P.barril(Vector3(-0.60, 0.04, 0.86), 0.08, 0.19)
	P.barril(Vector3(-0.44, 0.04, 0.92), 0.08, 0.19)
	E.caja(Vector3(0.20, 0.04, 0.92))
	E.arbol(Vector3(1.10, 0.02, 1.16), 0.50)
	_matas([Vector2(-1.32, 1.22), Vector2(0.10, 1.26), Vector2(0.70, 1.28), Vector2(-0.7, 1.28)])
	P.humo(Vector3(0.98, 1.56, -0.86), 0.06)
	T.andamio(Vector3(-1.1, 0, 0.10), Vector3(1.0, 0, 0.10), Z * 0.42, 1.1)


## Ayuntamiento turquesa con pórtico de columnas y torre redonda de vigilancia de incendios.
func _gobierno() -> void:
	T.alto_muro = 1.10
	T.alto_techo = 2.0
	var blanco: Color = E.S.marco
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.40), Vector3(1.42, 0.035, 1.42), Color(0.52, 0.50, 0.46))
	for i in 9:
		for j in 3:
			T.caja("piedra", Vector3(-1.40 + i * 0.312, 0.035, 0.52 + j * 0.30), Vector3(-1.40 + i * 0.312 + 0.304, 0.042, 0.52 + j * 0.30 + 0.292), T.tono(Color(0.60, 0.58, 0.54), 0.05))
	var a := Vector3(-1.26, 0.04, -1.12)
	var b := Vector3(1.26, 1.10, 0.10)
	E.zocalo(a, b, 0.14, [blanco * 0.78, blanco * 0.72])
	E.nave(a + Y * 0.12, b, X, 0.55)
	T.parte("muro")
	for y: float in [0.56, 1.05]:
		T.caja("cal", Vector3(a.x - 0.02, y, b.z - 0.01), Vector3(b.x + 0.04, y + 0.05, b.z + 0.04), blanco)
		T.caja("cal", Vector3(b.x - 0.01, y, a.z - 0.02), Vector3(b.x + 0.04, y + 0.05, b.z + 0.04), blanco)
	T.parte("detalle")
	for i in 3:
		for s: float in [-1.0, 1.0]:
			var x := s * (0.62 + i * 0.235)
			E.ventana(Vector3(x, 0.82, b.z + 0.003), X, Z, 0.10, 0.26)
			E.ventana(Vector3(x, 0.35, b.z + 0.003), X, Z, 0.10, 0.22)
	for i in 4:
		var z := -0.10 - i * 0.28
		E.ventana(Vector3(b.x + 0.003, 0.82, z), -Z, X, 0.10, 0.26)
		E.ventana(Vector3(b.x + 0.003, 0.35, z), -Z, X, 0.10, 0.22)
	# pórtico de seis columnas
	T.parte("muro")
	T.caja("cal", Vector3(-0.50, 0.04, b.z), Vector3(0.50, 0.16, b.z + 0.34), blanco * 0.9)
	for k in 4:
		T.caja("piedra", Vector3(-0.50, 0.04, b.z + 0.34), Vector3(0.50, 0.145 - k * 0.028, b.z + 0.39 + k * 0.05), T.tono(blanco * 0.86, 0.03))
	for i in 6:
		var x := -0.44 + i * 0.176
		T.cilindro("cal", Vector3(x, 0.16, b.z + 0.28), 0.038, 0.031, 0.86, blanco, 12)
		T.caja("cal", Vector3(x - 0.046, 1.01, b.z + 0.235), Vector3(x + 0.046, 1.045, b.z + 0.325), blanco)
	T.caja("cal", Vector3(-0.53, 1.045, b.z - 0.02), Vector3(0.53, 1.16, b.z + 0.35), blanco)
	E.tejado(Vector3(-0.53, 1.16, b.z - 0.50), Vector3(0.53, 1.16, b.z + 0.32), Z, 0.27, 0.03, 0.03)
	T.parte("muro")
	for q: Array in [[Vector3(-0.51, 1.16, b.z + 0.335), Vector3(0.51, 1.16, b.z + 0.335), Vector3(0, 1.41, b.z + 0.335)]]:
		T.cara("cal", q, E.S.muro_c[0], [X, Y, Z], 0.2)
		T.cara("cal", [q[1], q[0], q[2]], E.S.muro_c[0], [X, Y, Z], 0.2)
	T.parte("detalle")
	T.bola("oro", Transform3D(Basis(), Vector3(0, 1.26, b.z + 0.345)), Vector3(0.07, 0.06, 0.016), E.ORO, 12)
	for s: float in [-1.0, 1.0]:
		T.miembro("oro", Vector3(0.05 * s, 1.27, b.z + 0.345), Vector3(0.17 * s, 1.24, b.z + 0.345), 0.022, 0.008, E.ORO)
	E.placa("equipo", Vector3(0, 1.10, b.z + 0.35), X, Z, 0.98, 0.06, 0.014, Piezas.EQUIPO)
	E.puerta(Vector3(0, 0.16, b.z + 0.012), X, Z, 0.24, 0.40)
	for x: float in [-0.28, 0.28]:
		E.ventana(Vector3(x, 0.38, b.z + 0.003), X, Z, 0.11, 0.28)
	for x: float in [-0.28, 0.0, 0.28]:
		E.ventana(Vector3(x, 0.84, b.z + 0.003), X, Z, 0.11, 0.22)
	# atalaya
	var t := Vector3(-0.02, 1.16, -0.62)
	T.parte("muro")
	T.caja("cal", t - Vector3(0.32, 0.06, 0.32), t + Vector3(0.32, 0.36, 0.32), E.S.muro_c[0])
	T.caja("cal", t + Vector3(-0.35, 0.34, -0.35), t + Vector3(0.35, 0.39, 0.35), blanco)
	T.cilindro("cal", t + Y * 0.24, 0.25, 0.23, 0.96, E.S.muro_c[0], 20, true)
	for i in 10:
		var g := TAU * i / 10
		T.cilindro("cal", t + Vector3(cos(g) * 0.255, 0.24, sin(g) * 0.255), 0.022, 0.020, 0.56, blanco, 8)
	for y: float in [0.80, 1.18]:
		T.cilindro("cal", t + Y * y, 0.29, 0.31, 0.05, blanco, 20, true)
	T.parte("detalle")
	for g: float in [0.10, 0.785, 1.47]:
		var n := Vector3(cos(g), 0, sin(g))
		E.arco(t + n * 0.236 + Y * 0.90, Vector3(n.z, 0, -n.x), n, 0.09, 0.22, Color(0.10, 0.14, 0.19), false, "vidrio", blanco)
	for i in 12:
		var g := TAU * i / 12
		T.viga(t + Vector3(cos(g) * 0.29, 1.23, sin(g) * 0.29), t + Vector3(cos(g) * 0.29, 1.35, sin(g) * 0.29), 0.012, E.HIERRO, "acero")
	P.aro(t + Y * 1.35, 0.29, 0.014, E.HIERRO, "acero")
	T.cilindro("cal", t + Y * 1.23, 0.15, 0.15, 0.24, E.S.muro_c[0], 14, true)
	E.domo(t + Y * 1.47, 0.18, 0.17, Color(0.36, 0.45, 0.40), "acero", 1.0, 10, false)
	E.bandera(t + Y * 1.62, 0.52)
	for x: float in [-0.80, 0.80]:
		E.chimenea(Vector3(x, 1.24, -0.62), 0.36, 0.16, 2)
	for q: Vector2 in [Vector2(-0.72, 0.62), Vector2(0.72, 0.62), Vector2(-1.26, 1.24), Vector2(1.26, 1.10)]:
		E.farola(Vector3(q.x, 0.04, q.y))
	var m := Vector3(0.10, 0.04, 1.06) # monumento
	T.caja("piedra", m - Vector3(0.13, 0, 0.13), m + Vector3(0.13, 0.26, 0.13), Color(0.50, 0.32, 0.28))
	T.miembro("oro", m + Y * 0.28, m + Y * 0.56, 0.055, 0.060, Color(0.30, 0.38, 0.32))
	T.bola("oro", Transform3D(Basis(), m + Y * 0.66), Vector3(0.042, 0.052, 0.042), Color(0.30, 0.38, 0.32), 9)
	for q: Vector2 in [Vector2(-1.08, 0.72), Vector2(-0.62, 1.12), Vector2(0.84, 1.10), Vector2(1.16, 0.70)]:
		E.arbol(Vector3(q.x, 0.04, q.y), 0.46, Color(0.30, 0.44, 0.15))
	P.humo(Vector3(0.80, 1.66, -0.62), 0.06)
	T.andamio(Vector3(-1.2, 0, 0.14), Vector3(1.2, 0, 0.14), Z * 0.42, 1.0)


## Casa de los consejos: bloque simétrico de pilares verticales, cuerpo central alto con escudo y gran escalinata.
func _consejos() -> void:
	T.alto_muro = 1.45
	T.alto_techo = 1.8
	var claro := Color(0.82, 0.79, 0.71)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.56, 0.55, 0.53))
	for i in 10:
		T.caja("piedra", Vector3(-1.40 + i * 0.281, 0.03, 0.44), Vector3(-1.40 + i * 0.281 + 0.27, 0.036, 1.40), T.tono(Color(0.62, 0.60, 0.57), 0.04))
	T.parte("muro")
	T.caja("vidrio", Vector3(-1.26, 0.14, -1.16), Vector3(1.26, 1.20, 0.06), Color(0.16, 0.22, 0.27))
	T.caja("cal", Vector3(-1.30, 0.03, -1.20), Vector3(1.30, 0.18, 0.12), Color(0.46, 0.28, 0.25))
	T.caja("cal", Vector3(-1.30, 1.18, -1.20), Vector3(1.30, 1.36, 0.12), claro)
	T.caja("vidrio", Vector3(-0.46, 0.18, -0.90), Vector3(0.46, 1.62, 0.22), Color(0.16, 0.22, 0.27))
	T.caja("cal", Vector3(-0.50, 1.54, -0.94), Vector3(0.50, 1.80, 0.28), claro)
	for i in 8: # pilares
		for s: float in [-1.0, 1.0]:
			T.caja("cal", Vector3(s * (0.55 + i * 0.105) - 0.021, 0.18, 0.04), Vector3(s * (0.55 + i * 0.105) + 0.021, 1.20, 0.12), claro)
	for i in 13:
		T.caja("cal", Vector3(1.24, 0.18, 0.10 - i * 0.1055 - 0.021), Vector3(1.30, 1.20, 0.10 - i * 0.1055 + 0.021), claro)
	for i in 7:
		T.caja("cal", Vector3(-0.50 + i * 0.1575, 0.18, 0.20), Vector3(-0.445 + i * 0.1575, 1.56, 0.28), claro)
	T.parte("detalle")
	for f in 4: # antepechos entre pilares
		var y := 0.36 + f * 0.25
		T.caja("cal", Vector3(-1.27, y, 0.05), Vector3(1.27, y + 0.055, 0.085), claro * 0.78)
		T.caja("cal", Vector3(1.24, y, -1.18), Vector3(1.275, y + 0.055, 0.08), claro * 0.78)
		T.caja("cal", Vector3(-0.47, y, 0.20), Vector3(0.47, y + 0.055, 0.245), claro * 0.78)
	E.azotea(Vector3(-1.30, 1.36, -1.20), Vector3(1.30, 1.36, 0.12), Color(0.36, 0.36, 0.36), 0.05)
	E.azotea(Vector3(-0.50, 1.80, -0.94), Vector3(0.50, 1.80, 0.28), Color(0.36, 0.36, 0.36), 0.05)
	T.parte("detalle")
	T.caja("cal", Vector3(-0.17, 1.80, 0.10), Vector3(0.17, 2.06, 0.26), claro) # pedestal del escudo
	T.bloque("equipo", Transform3D(Basis(), Vector3(0, 1.93, 0.265)), Vector3(0.24, 0.20, 0.016), Piezas.EQUIPO)
	for i in 10: # espigas alrededor de una estrella
		var g := -0.5 + (PI + 1.0) * i / 9.0
		T.miembro("oro", Vector3(cos(g) * 0.085, 1.93 + sin(g) * 0.075, 0.28), Vector3(cos(g + 0.35) * 0.10, 1.93 + sin(g + 0.35) * 0.09, 0.28), 0.012, 0.009, E.ORO)
	for i in 5:
		var g := PI / 2 + TAU * i / 5
		T.miembro("oro", Vector3(0, 1.93, 0.28), Vector3(cos(g) * 0.05, 1.93 + sin(g) * 0.05, 0.28), 0.018, 0.004, E.ORO)
	E.placa("equipo", Vector3(0, 1.67, 0.28), X, Z, 0.98, 0.10, 0.014, Piezas.EQUIPO)
	E.placa("equipo", Vector3(0.50, 1.67, -0.33), -Z, X, 1.18, 0.10, 0.014, Piezas.EQUIPO)
	for s: float in [-1.0, 1.0]:
		E.placa("equipo", Vector3(0.88 * s, 1.27, 0.12), X, Z, 0.80, 0.06, 0.014, Piezas.EQUIPO)
	for k in 5: # escalinata
		T.caja("cal", Vector3(-0.62, 0.03, 0.20), Vector3(0.62, 0.18 - k * 0.030, 0.42 + k * 0.055), T.tono(Color(0.70, 0.67, 0.62), 0.03))
	for x: float in [-0.158, 0.0, 0.158]:
		E.puerta(Vector3(x, 0.18, 0.212), X, Z, 0.10, 0.28)
	var s := Vector3(0, 0.036, 1.06) # estatua del trabajador
	T.caja("piedra", s - Vector3(0.15, 0, 0.15), s + Vector3(0.15, 0.24, 0.15), Color(0.44, 0.24, 0.22))
	var bronce := Color(0.28, 0.32, 0.28)
	for q: float in [-0.03, 0.03]:
		T.miembro("oro", s + Vector3(q, 0.24, 0), s + Vector3(q, 0.42, 0), 0.026, 0.032, bronce)
	T.miembro("oro", s + Y * 0.42, s + Y * 0.60, 0.048, 0.060, bronce)
	T.bola("oro", Transform3D(Basis(), s + Y * 0.69), Vector3(0.036, 0.045, 0.036), bronce, 9)
	T.miembro("oro", s + Vector3(0.05, 0.60, 0), s + Vector3(0.14, 0.80, 0.03), 0.024, 0.018, bronce)
	T.miembro("oro", s + Vector3(-0.05, 0.60, 0), s + Vector3(-0.10, 0.46, 0.04), 0.024, 0.018, bronce)
	for x: float in [-0.95, -0.80, 0.80, 0.95]:
		E.bandera(Vector3(x, 0.036, 0.56), 0.62)
	for q: Vector2 in [Vector2(-1.22, 0.78), Vector2(-1.22, 1.20), Vector2(-0.76, 1.22), Vector2(0.60, 1.22), Vector2(1.22, 0.62)]:
		_abeto(Vector3(q.x, 0.036, q.y), 0.58)
	P.coche(Vector3(1.10, 0.036, 1.10))
	E.farola(Vector3(-0.40, 0.036, 1.10))
	T.andamio(Vector3(-1.2, 0, 0.14), Vector3(1.2, 0, 0.14), Z * 0.34, 1.2)
