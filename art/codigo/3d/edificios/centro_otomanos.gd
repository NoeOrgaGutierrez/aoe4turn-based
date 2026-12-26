extends RefCounted
## Centro urbano de los otomanos, uno por edad: poblado escalonado de adobe con círculo de pilares, palacio frigio, madrasa selyúcida, palacio de cúpulas de plomo, casa de gobierno con torre del reloj y centro cívico de cristal.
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
		r["building/town_center_otomanos" + ("" if e == 1 else "_age%d" % e)] = {"tamano": Vector2i(192, 256), "ancla": Vector2i(96, 208)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_poblado", "_frigio", "_madrasa", "_divan", "_gobierno", "_civico"][E.edad - 1])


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


## Escalinata hacia +z: `c` es el centro del borde de arriba.
func _gradas(c: Vector3, w: float, alto: float, col: Color, k := 5, paso := 0.05) -> void:
	for i in k:
		T.caja("piedra", Vector3(c.x - w / 2, c.y - alto, c.z), Vector3(c.x + w / 2, c.y - alto * (i + 0.6) / (k + 0.2), c.z + paso * (i + 1)), T.tono(col, 0.04))



## Poblado neolítico escalonado de adobe, con escalas entre azoteas y un círculo de pilares en forma de T.
func _poblado() -> void:
	T.alto_muro = 0.9
	T.alto_techo = 1.5
	E.S.pend = 0.5
	for q: Array in [[Vector3(-1.26, 0, -1.24), Vector3(-0.42, 0.52, -0.50)], [Vector3(-0.40, 0, -1.28), Vector3(0.40, 0.66, -0.44)], [Vector3(-1.22, 0, -0.48), Vector3(-0.52, 0.42, 0.24)], [Vector3(-0.50, 0, -0.42), Vector3(0.26, 0.48, 0.22)], [Vector3(0.42, 0, -1.10), Vector3(1.10, 0.46, -0.46)], [Vector3(-0.98, 0.52, -1.18), Vector3(-0.44, 0.94, -0.66)], [Vector3(-0.30, 0.66, -1.20), Vector3(0.30, 1.10, -0.62)]]:
		E.S.forma = "azotea"
		E.nave(q[0], q[1], X)
	T.parte("detalle")
	for q: Array in [[Vector3(-0.12, 0, 0.42), Vector3(-0.12, 0.62, 0.20)], [Vector3(-0.90, 0, 0.44), Vector3(-0.90, 0.56, 0.22)], [Vector3(0.02, 0.48, -0.16), Vector3(0.02, 0.86, -0.46)], [Vector3(-0.70, 0.42, -0.24), Vector3(-0.70, 0.72, -0.50)], [Vector3(0.86, 0, -0.20), Vector3(0.86, 0.60, -0.46)]]: # escalas
		for s: float in [-0.055, 0.055]:
			T.viga(q[0] + X * s, q[1] + X * s, 0.024, E.S.marco * 1.2)
		for i in 7:
			var p: Vector3 = (q[0] as Vector3).lerp(q[1], (i + 0.5) / 7.0)
			T.viga(p - X * 0.055, p + X * 0.055, 0.018, E.S.marco * 1.5)
	for q: Vector3 in [Vector3(-0.32, 0.49, -0.12), Vector3(-0.96, 0.43, -0.10), Vector3(0.72, 0.47, -0.78), Vector3(-0.02, 1.11, -0.86), Vector3(-0.72, 0.95, -0.90)]: # bocas
		T.caja("vidrio", q + Vector3(-0.08, 0.012, -0.07), q + Vector3(0.08, 0.018, 0.07), E.NEGRO)
		T.viga(q + Vector3(-0.10, 0.02, 0.08), q + Vector3(0.10, 0.02, 0.08), 0.024, E.S.marco)
	for g: Array in [[Vector3(-0.50, 0.30, 0.235), 0.76], [Vector3(-1.22, 0.27, 0.255), 0.70]]: # pinturas en zigzag
		for i in 13:
			E.placa("equipo", g[0] + X * float(g[1]) * (i + 0.5) / 13.0 + Y * (0.016 if i % 2 else -0.016), X, Z, 0.062, 0.055, 0.012, Piezas.EQUIPO)
	E.placa("equipo", Vector3(0.265, 0.26, -0.10), -Z, X, 0.36, 0.16, 0.012, Piezas.EQUIPO)
	E.placa("vidrio", Vector3(0.11, 0.16, 0.235), X, Z, 0.17, 0.31, 0.014, E.NEGRO)
	var c := Vector3(0.66, 0, 0.70) # círculo de pilares
	T.cilindro("tierra", c, 0.68, 0.66, 0.03, Color(0.70, 0.60, 0.44), 28)
	for i in 26:
		var a := TAU * i / 26
		if absf(fposmod(a - 2.3 + PI, TAU) - PI) > 0.25:
			T.caja("piedra", c + Vector3(cos(a) * 0.62 - 0.07, 0, sin(a) * 0.62 - 0.07), c + Vector3(cos(a) * 0.62 + 0.07, 0.18, sin(a) * 0.62 + 0.07), T.tono(Color(0.72, 0.63, 0.48), 0.08), 0.012)
	for i in 6:
		var a := TAU * i / 6 + 0.35
		_pilar_t(c + Vector3(cos(a), 0, sin(a)) * 0.46, -a, 0.46)
	_pilar_t(c + Vector3(-0.12, 0, 0.08), 0.6, 0.76)
	_pilar_t(c + Vector3(0.14, 0, -0.08), 0.6, 0.76)
	P.hoguera(Vector3(-0.36, 0, 0.90), 0.12)
	E.bandera(Vector3(0.14, 1.10, -0.70), 0.62)
	for i in 3:
		P.tinaja(Vector3(-0.66 + i * 0.13, 0, 0.44), 0.06, Color(0.60, 0.34, 0.21))
	E.oveja(Vector3(-0.90, 0, 0.92), 0.4)
	E.oveja(Vector3(-1.12, 0, 0.72), 2.0, Color(0.50, 0.36, 0.24))
	E.oveja(Vector3(-0.72, 0, 1.18), 5.6)
	_matas([Vector2(-1.32, 0.40), Vector2(-0.20, 1.32), Vector2(1.34, -0.20)])
	P.humo(Vector3(-0.36, 0.20, 0.90), 0.06)
	T.andamio(Vector3(-1.2, 0, 0.30), Vector3(0.26, 0, 0.30), Z * 0.12, 0.6)


func _pilar_t(p: Vector3, ang: float, h: float) -> void:
	var b := Basis(Y, ang)
	var c := T.tono(Color(0.80, 0.71, 0.56), 0.05)
	T.bloque("piedra", Transform3D(b, p + Y * h * 0.40), Vector3(0.13, h * 0.80, 0.060), c, 0.008)
	T.bloque("piedra", Transform3D(b, p + Y * h * 0.88), Vector3(0.25, h * 0.26, 0.070), c * 1.05, 0.008)
	for s: float in [-1.0, 1.0]: # animal tallado
		T.bloque("piedra", Transform3D(b, p + Y * h * 0.46 + b * Vector3(0, 0, 0.034 * s)), Vector3(0.075, 0.035, 0.010), c * 0.55)
		T.bloque("piedra", Transform3D(b, p + Y * h * 0.52 + b * Vector3(0.025, 0, 0.034 * s)), Vector3(0.025, 0.040, 0.010), c * 0.55)


## Ciudadela frigia: megaron de fachada geométrica, torres de zócalo ciclópeo con merlones, patio empedrado y fuente.
func _frigio() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 1.9
	T.parte("cimiento")
	T.caja("tierra", Vector3(-1.38, 0, -1.38), Vector3(1.38, 0.03, 1.38), Color(0.64, 0.54, 0.39), 0.01)
	T.caja("piedra", Vector3(-0.90, 0.03, -1.22), Vector3(0.34, 0.30, 0.34), Color(0.60, 0.55, 0.46))
	E.zocalo(Vector3(-0.90, 0.03, -1.22), Vector3(0.34, 0.4, 0.34), 0.27)
	E.S.forma = "dos"
	E.S.muro_c = [Color(0.80, 0.64, 0.44)]
	E.nave(Vector3(-0.78, 0.30, -1.10), Vector3(0.22, 0.96, 0.16), Z, 0.72)
	T.parte("detalle")
	# fachada de losanges y grecas
	var c := Vector3(-0.28, 0.14, 0.18)
	for i in 5:
		for j in 3:
			if absf(i - 2.0) < 0.6 and j < 2:
				continue
			var p := c + Vector3((i - 2) * 0.195, 0.27 + j * 0.20, 0)
			E.placa("equipo", p, X, Z, 0.165, 0.165, 0.012, Piezas.EQUIPO * 0.9)
			T.bloque("cal", Transform3D(Basis(Z, PI / 4), p + Z * 0.014), Vector3(0.095, 0.095, 0.010), Color(0.90, 0.80, 0.60))
			E.placa("cal", p, X, Z, 0.045, 0.045, 0.024, Color(0.62, 0.22, 0.12))
	for i in 3:
		T.bloque("cal", Transform3D(Basis(Z, PI / 4), c + Vector3((i - 1) * 0.17, 0.93 + (0.09 if i == 1 else 0.0), 0.03)), Vector3(0.09, 0.09, 0.012), Color(0.62, 0.22, 0.12))
	E.puerta(c + Vector3(0, 0.16, 0.01), X, Z, 0.26, 0.42)
	for s: float in [-1.0, 1.0]: # acrotera de cuernos
		T.miembro("madera", c + Vector3(0, 1.17, 0.06), c + Vector3(0.10 * s, 1.36, 0.06), 0.030, 0.012, E.S.marco * 1.4)
	for z: float in [-0.20, -0.56, -0.90]:
		E.ventana(Vector3(0.235, 0.74, z), -Z, X, 0.16, 0.14)
	_gradas(Vector3(-0.28, 0.30, 0.34), 0.42, 0.27, Color(0.66, 0.60, 0.50), 5, 0.06)
	E.S = Estilo.ESTILOS.otomanos[1].duplicate()
	for q: Array in [[Vector3(0.88, 0.03, -0.92), 1.34], [Vector3(0.98, 0.03, 0.92), 0.74], [Vector3(-1.10, 0.03, 0.94), 0.90]]:
		_torreon(q[0], 0.30, q[1])
	T.parte("muro") # lienzos
	for q: Array in [[Vector3(0.84, 0.03, -0.62), Vector3(0.98, 0.42, 0.62)], [Vector3(-0.82, 0.03, 0.90), Vector3(-0.44, 0.42, 1.06)], [Vector3(0.10, 0.03, 0.90), Vector3(0.70, 0.42, 1.06)]]:
		T.caja("piedra", q[0], Vector3(q[1].x, 0.24, q[1].z), Piezas.PIEDRA[0])
		E.zocalo(q[0], q[1], 0.21)
		T.caja("cal", Vector3(q[0].x + 0.01, 0.24, q[0].z + 0.01), Vector3(q[1].x - 0.01, 0.42, q[1].z - 0.01), E.S.muro_c[0])
		_merlones(q[0], q[1])
	T.parte("muro") # puerta
	for x: float in [-0.44, 0.10]:
		T.caja("piedra", Vector3(x - 0.07, 0.03, 0.88), Vector3(x + 0.07, 0.70, 1.10), Color(0.62, 0.57, 0.48), 0.012)
	T.caja("piedra", Vector3(-0.54, 0.70, 0.88), Vector3(0.20, 0.82, 1.10), Color(0.68, 0.62, 0.52), 0.012)
	T.parte("detalle")
	T.caja("equipo", Vector3(-0.50, 0.73, 1.10), Vector3(0.16, 0.79, 1.115), Piezas.EQUIPO)
	T.caja("equipo", Vector3(-0.35, 0.03, 1.0), Vector3(-0.20, 0.60, 1.03), Piezas.EQUIPO * 0.85)
	E.bandera(Vector3(0.88, 1.42, -0.92), 0.60)
	E.armero(Vector3(0.44, 0.03, 0.72), X, Z, 0.36)
	P.tinaja(Vector3(0.52, 0.03, -0.10), 0.085, Color(0.58, 0.33, 0.20))
	P.tinaja(Vector3(0.52, 0.03, -0.32), 0.085, Color(0.58, 0.33, 0.20))
	E.pozo(Vector3(-0.82, 0.03, 0.58))
	_olivo(Vector3(-1.14, 0.03, 0.10), 0.62)
	_olivo(Vector3(-1.12, 0.03, -0.90), 0.66)
	_matas([Vector2(0.40, 1.28), Vector2(-0.60, 1.28), Vector2(1.30, 0.10), Vector2(-1.30, 0.50)])
	T.andamio(Vector3(-0.78, 0.1, 0.24), Vector3(0.22, 0.1, 0.24), Z * 0.14, 0.95)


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


## Madrasa selyúcida: portada tallada entre dos alminares de azulejo, cúpula turquesa, patio de arcos y mausoleo cónico.
func _madrasa() -> void:
	T.alto_muro = 1.1
	T.alto_techo = 2.3
	var oro: Color = E.S.muro_c[2] * 1.05
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.03, 1.40), Color(0.68, 0.60, 0.47))
	E.S.forma = "azotea"
	E.zocalo(Vector3(-1.14, 0.03, -1.16), Vector3(0.56, 0.4, 0.24), 0.10)
	E.nave(Vector3(-1.12, 0.03, -1.14), Vector3(0.54, 0.66, 0.22), X)
	T.parte("muro")
	T.cilindro("piedra", Vector3(-0.29, 0.66, -0.58), 0.50, 0.48, 0.20, E.S.muro_c[0], 8, true)
	T.cilindro("cal", Vector3(-0.29, 0.86, -0.58), 0.46, 0.46, 0.10, E.S.friso, 16)
	E.domo(Vector3(-0.29, 0.96, -0.58), 0.46, 0.48, E.S.cupula_c, "teja", 1.0, 16)
	for q: Vector2 in [Vector2(-0.94, -0.94), Vector2(0.36, -0.94), Vector2(0.36, -0.10), Vector2(-0.94, -0.10)]:
		T.cilindro("piedra", Vector3(q.x, 0.66, q.y), 0.15, 0.14, 0.06, E.S.muro_c[0], 8)
		E.domo(Vector3(q.x, 0.72, q.y), 0.135, 0.14, E.S.cupula_c, "teja", 1.0, 0, false)
	# portada
	T.parte("muro")
	T.caja("piedra", Vector3(-0.66, 0.03, 0.16), Vector3(0.08, 1.14, 0.38), oro)
	T.parte("detalle")
	T.caja("equipo", Vector3(-0.63, 1.02, 0.38), Vector3(0.05, 1.09, 0.392), Piezas.EQUIPO)
	for i in 14: # orla de azulejo
		for s: float in [-0.61, 0.03]:
			E.placa("cal", Vector3(s, 0.10 + i * 0.064, 0.38), X, Z, 0.055, 0.045, 0.012, E.S.friso if i % 2 else Color(0.88, 0.82, 0.66))
	for i in 11:
		E.placa("cal", Vector3(-0.56 + i * 0.054, 0.95, 0.38), X, Z, 0.040, 0.055, 0.012, E.S.friso if i % 2 else Color(0.88, 0.82, 0.66))
	E.arco(Vector3(-0.29, 0.03, 0.385), X, Z, 0.40, 0.84, Color(0.22, 0.16, 0.11), true, "piedra", E.S.friso)
	for i in 4: # mocárabes
		for k in 5 - i:
			T.caja("piedra", Vector3(-0.29 - (5 - i) * 0.031 + k * 0.062, 0.52 + i * 0.066, 0.385), Vector3(-0.29 - (5 - i) * 0.031 + k * 0.062 + 0.046, 0.56 + i * 0.066, 0.415), oro * 0.9)
	E.puerta(Vector3(-0.29, 0.03, 0.40), X, Z, 0.22, 0.40)
	for x: float in [-0.58, 0.0]: # alminares gemelos
		T.parte("muro")
		T.caja("piedra", Vector3(x - 0.09, 1.14, 0.17), Vector3(x + 0.09, 1.26, 0.35), oro)
		T.cilindro("teja", Vector3(x, 1.26, 0.26), 0.078, 0.066, 0.62, Color(0.62, 0.36, 0.22), 14, true)
		for j in 5:
			T.cilindro("cal", Vector3(x, 1.32 + j * 0.105, 0.26), 0.080 - j * 0.002, 0.080 - j * 0.002, 0.035, E.S.friso, 14)
		T.cilindro("piedra", Vector3(x, 1.86, 0.26), 0.070, 0.115, 0.05, oro, 14)
		T.cilindro("piedra", Vector3(x, 1.91, 0.26), 0.115, 0.115, 0.045, oro * 1.05, 14)
		T.cilindro("cal", Vector3(x, 1.95, 0.26), 0.055, 0.055, 0.13, E.S.friso, 12)
		T.parte("techo")
		T.cilindro("teja", Vector3(x, 2.08, 0.26), 0.070, 0.004, 0.17, E.S.cupula_c, 12)
		T.parte("detalle")
	for x: float in [-0.94, 0.32]:
		E.ventana(Vector3(x, 0.38, 0.23), X, Z, 0.15, 0.26)
	for i in 4:
		E.arco(Vector3(0.55, 0.03, 0.02 - i * 0.30), -Z, X, 0.20, 0.44, Color(0.14, 0.11, 0.09), true, "vidrio", oro)
	# mausoleo
	var m := Vector3(1.02, 0.03, -0.88)
	T.parte("muro")
	T.cilindro("piedra", m, 0.32, 0.32, 0.10, E.S.muro_c[1], 12)
	T.cilindro("piedra", m + Y * 0.10, 0.27, 0.27, 0.56, E.S.muro_c[0], 12, true)
	T.cilindro("cal", m + Y * 0.62, 0.285, 0.285, 0.05, E.S.friso, 12)
	T.parte("techo")
	T.cilindro("piedra", m + Y * 0.67, 0.31, 0.01, 0.50, E.S.muro_c[2], 12, true)
	T.parte("detalle")
	E.arco(m + Vector3(0.0, 0.10, 0.265), X, Z, 0.15, 0.36, E.NEGRO, true, "vidrio", E.S.friso)
	var f := Vector3(0.86, 0.03, 0.42) # fuente
	T.cilindro("piedra", f, 0.26, 0.25, 0.11, oro, 8)
	T.cilindro("vidrio", f + Y * 0.111, 0.21, 0.21, 0.003, Color(0.14, 0.46, 0.52), 8)
	T.cilindro("piedra", f + Y * 0.11, 0.03, 0.03, 0.13, oro, 8)
	T.cilindro("piedra", f + Y * 0.24, 0.03, 0.10, 0.03, oro, 10)
	E.puesto(Vector3(-0.92, 0.03, 0.84), 0.46)
	_alfombra(Vector3(-0.29, 0.036, 0.92), X, Y, 0.34, 0.56)
	E.bandera(Vector3(0.36, 0.03, 0.72), 1.05)
	E.bandera(Vector3(-0.92, 0.03, 0.46), 1.05)
	for q: Vector2 in [Vector2(1.18, -0.32), Vector2(1.20, 0.10), Vector2(-1.24, 0.52)]:
		E.cipres(Vector3(q.x, 0.03, q.y), 0.82)
	for i in 3:
		P.tinaja(Vector3(0.46 + i * 0.14, 0.03, 1.10), 0.060, [Color(0.14, 0.42, 0.46), Color(0.62, 0.36, 0.22), Color(0.80, 0.70, 0.52)][i])
	_matas([Vector2(1.24, 1.0), Vector2(0.10, 1.26), Vector2(-1.26, 1.20)])
	T.andamio(Vector3(-1.1, 0, 0.30), Vector3(0.54, 0, 0.30), Z * 0.20, 1.0)


## Palacio imperial: salas de sillar con cúpulas de plomo, pórtico de arcos, torre de la justicia, chimeneas y jardín.
func _divan() -> void:
	T.alto_muro = 1.1
	T.alto_techo = 2.3
	var piedra := Color(0.84, 0.79, 0.68)
	var plomo := Color(0.40, 0.45, 0.49)
	E.S.muro = "sillar"
	E.S.muro_c = [piedra, piedra * 0.95, piedra * 1.05]
	E.S.vano = "arco"
	E.S.marco = Color(0.70, 0.62, 0.50)
	E.S.forma = "azotea"
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.03, 1.40), Color(0.66, 0.62, 0.53))
	T.caja("hoja", Vector3(0.10, 0.03, 0.74), Vector3(1.38, 0.045, 1.38), Color(0.28, 0.44, 0.16))
	E.zocalo(Vector3(-1.22, 0.03, -1.20), Vector3(0.62, 0.4, 0.0), 0.10)
	T.parte("muro")
	E.cuerpo(Vector3(-1.20, 0.03, -1.18), Vector3(0.60, 0.80, -0.02))
	T.parte("techo")
	T.caja("piedra", Vector3(-1.25, 0.80, -1.23), Vector3(0.65, 0.86, 0.03), piedra * 1.06)
	for i in 3:
		for j in 2:
			var c := Vector3(-0.90 + i * 0.60, 0.86, -0.90 + j * 0.60)
			T.cilindro("piedra", c, 0.25, 0.24, 0.10, piedra, 8, true)
			E.domo(c + Y * 0.10, 0.24, 0.22, plomo, "acero", 1.0, 12)
	# pórtico
	T.parte("muro")
	for i in 6:
		T.cilindro("cal", Vector3(-1.14 + i * 0.336, 0.03, 0.30), 0.034, 0.030, 0.40, Color(0.90, 0.88, 0.84), 10)
		T.caja("cal", Vector3(-1.18 + i * 0.336, 0.43, 0.26), Vector3(-1.10 + i * 0.336, 0.48, 0.34), Color(0.90, 0.88, 0.84))
	for i in 5:
		for k in 7: # dovelas de dos colores
			var g := PI * (k + 0.5) / 7
			T.bloque("piedra", Transform3D(Basis(Z, g), Vector3(-0.972 + i * 0.336 + cos(g) * 0.135, 0.46 + sin(g) * 0.11, 0.30)), Vector3(0.065, 0.062, 0.07), Color(0.66, 0.24, 0.17) if k % 2 else Color(0.92, 0.88, 0.80))
	T.caja("piedra", Vector3(-1.20, 0.59, 0.24), Vector3(0.62, 0.66, 0.36), piedra * 1.04)
	T.caja("equipo", Vector3(-1.19, 0.605, 0.36), Vector3(0.61, 0.645, 0.372), Piezas.EQUIPO)
	T.parte("techo")
	T.faldon(Vector3(-1.26, 0.80, -0.02), X, (Z * 0.46 - Y * 0.12).normalized(), 1.94, 0.47, [plomo, plomo * 1.06, plomo * 0.94], 0.10, 0.10, 0.012, Callable(), "acero")
	T.parte("detalle")
	E.puerta(Vector3(-0.30, 0.03, -0.01), X, Z, 0.26, 0.42)
	for x: float in [-0.98, -0.66, 0.06, 0.38]:
		E.ventana(Vector3(x, 0.40, -0.01), X, Z, 0.15, 0.28)
	for z: float in [-0.24, -0.60, -0.96]:
		E.ventana(Vector3(0.61, 0.34, z), -Z, X, 0.17, 0.24)
		E.ventana(Vector3(0.61, 0.65, z), -Z, X, 0.13, 0.14)
	# torre de la justicia
	T.parte("muro")
	var t := Vector3(0.94, 0.03, -0.92)
	E.cuerpo(t + Vector3(-0.23, 0, -0.23), t + Vector3(0.23, 1.10, 0.23))
	T.caja("piedra", t + Vector3(-0.28, 1.10, -0.28), t + Vector3(0.28, 1.16, 0.28), piedra * 1.06)
	T.caja("cal", t + Vector3(-0.20, 1.16, -0.20), t + Vector3(0.20, 1.56, 0.20), Color(0.92, 0.89, 0.82))
	T.caja("piedra", t + Vector3(-0.24, 1.56, -0.24), t + Vector3(0.24, 1.61, 0.24), piedra * 1.06)
	T.parte("techo")
	E.S.lima_c = plomo * 0.9
	E.S.techo_c = [plomo, plomo * 1.06, plomo * 0.94]
	E.S.techo = "chapa"
	T.torno("acero", Transform3D(Basis(Y, PI / 4), t + Y * 1.61), [[0.0, 0.33, 0.33], [0.16, 0.20, 0.20], [0.62, 0.012, 0.012]], plomo, 4)
	T.parte("detalle")
	T.viga(t + Y * 2.20, t + Y * 2.36, 0.016, E.ORO, "oro")
	T.bola("oro", Transform3D(Basis(), t + Y * 2.26), Vector3.ONE * 0.026, E.ORO, 8)
	for s: float in [-0.09, 0.09]:
		E.arco(t + Vector3(s, 1.20, 0.205), X, Z, 0.12, 0.30, Color(0.14, 0.18, 0.24), false, "vidrio", Color(0.80, 0.62, 0.30))
		E.arco(t + Vector3(0.205, 1.20, s), -Z, X, 0.12, 0.30, Color(0.14, 0.18, 0.24), false, "vidrio", Color(0.80, 0.62, 0.30))
	E.tapiz(t + Vector3(0, 1.02, 0.24), X, Z, 0.20, 0.46)
	E.tapiz(t + Vector3(0.24, 1.02, 0), -Z, X, 0.20, 0.46)
	for i in 3: # chimeneas de las cocinas
		var p := Vector3(-1.02 + i * 0.36, 0.86, -1.12)
		T.cilindro("piedra", p, 0.085, 0.065, 0.34, piedra, 8)
		T.cilindro("acero", p + Y * 0.34, 0.085, 0.01, 0.13, plomo, 8)
	# quiosco del jardín
	var k := Vector3(0.92, 0.045, 0.40)
	T.parte("muro")
	T.cilindro("cal", k, 0.30, 0.30, 0.07, Color(0.88, 0.85, 0.78), 8)
	T.cilindro("cal", k + Y * 0.07, 0.21, 0.21, 0.36, Color(0.14, 0.38, 0.54), 8)
	for i in 8:
		var a := TAU * i / 8 + PI / 8
		T.cilindro("cal", k + Vector3(cos(a) * 0.27, 0.07, sin(a) * 0.27), 0.018, 0.016, 0.36, Color(0.90, 0.88, 0.82), 8)
		var n := Vector3(cos(a - PI / 8), 0, sin(a - PI / 8))
		E.placa("vidrio", k + n * 0.198 + Y * 0.24, Vector3(n.z, 0, -n.x), n, 0.08, 0.20, 0.010, Color(0.90, 0.80, 0.56))
	T.parte("techo")
	T.cilindro("acero", k + Y * 0.43, 0.38, 0.17, 0.10, plomo, 8)
	E.domo(k + Y * 0.53, 0.17, 0.16, plomo, "acero", 1.0, 8)
	T.parte("detalle")
	for i in 5: # tulipanes del color del jugador
		for j in 3:
			T.mata(Vector3(0.30 + i * 0.20, 0.045, 0.92 + j * 0.16), 0.055, Color(0.22, 0.42, 0.13), 14, [Color(0.86, 0.20, 0.14), Color(0.94, 0.80, 0.24), Color(0.90, 0.88, 0.86)][j])
	E.bandera(Vector3(-0.62, 0.03, 0.70), 1.05)
	E.bandera(Vector3(0.02, 0.03, 0.70), 1.05)
	_alfombra(Vector3(-0.30, 0.036, 0.72), X, Y, 0.28, 0.44)
	E.cipres(Vector3(-1.20, 0.03, 0.66), 0.90)
	E.cipres(Vector3(-0.96, 0.03, 0.98), 0.80)
	E.cipres(Vector3(1.24, 0.04, -0.20), 0.90)
	P.humo(Vector3(-0.66, 1.36, -1.12), 0.06)
	T.andamio(Vector3(-1.2, 0, 0.34), Vector3(0.6, 0, 0.34), Z * 0.14, 0.9)


## Casa de gobierno de las reformas: cuerpo rosado de tres calles con frontón y torre del reloj de filigrana en la plaza.
func _gobierno() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.2
	var blanco: Color = E.S.marco
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.62, 0.59, 0.53))
	T.caja("hoja", Vector3(-1.40, 0.03, 0.60), Vector3(-0.50, 0.045, 1.40), Color(0.28, 0.44, 0.16))
	var a := Vector3(-1.24, 0.03, -1.16)
	var b := Vector3(1.12, 1.04, -0.06)
	E.zocalo(a, b, 0.14)
	E.nave(a + Y * 0.10, b, X, 0.40)
	T.parte("muro")
	E.S.forma = "dos"
	E.nave(Vector3(-0.42, 0.10, -0.40), Vector3(0.30, 1.12, 0.12), Z, 0.42)
	for y: float in [0.56, 1.0]:
		T.caja("cal", Vector3(a.x - 0.01, y, b.z), Vector3(-0.42, y + 0.05, b.z + 0.04), blanco)
		T.caja("cal", Vector3(0.30, y, b.z), Vector3(b.x + 0.04, y + 0.05, b.z + 0.04), blanco)
		T.caja("cal", Vector3(b.x, y, a.z), Vector3(b.x + 0.04, y + 0.05, b.z + 0.04), blanco)
		T.caja("cal", Vector3(-0.45, y + 0.06, 0.12), Vector3(0.33, y + 0.11, 0.16), blanco)
	T.parte("detalle")
	for y: float in [0.34, 0.80]:
		for x: float in [-1.08, -0.84, -0.60, 0.48, 0.72, 0.96]:
			E.ventana(Vector3(x, y, b.z + 0.02), X, Z, 0.13, 0.27)
		for z: float in [-0.22, -0.48, -0.74, -1.0]:
			E.ventana(Vector3(b.x + 0.02, y, z), -Z, X, 0.13, 0.27)
	for x: float in [-0.27, -0.06, 0.15]:
		E.ventana(Vector3(x, 0.86, 0.135), X, Z, 0.13, 0.27)
	# pórtico
	T.caja("cal", Vector3(-0.42, 0.03, 0.12), Vector3(0.30, 0.10, 0.42), Color(0.70, 0.68, 0.62))
	for x: float in [-0.36, -0.16, 0.04, 0.24]:
		T.cilindro("cal", Vector3(x, 0.10, 0.36), 0.032, 0.027, 0.44, blanco, 10)
	T.caja("cal", Vector3(-0.44, 0.54, 0.12), Vector3(0.32, 0.62, 0.43), blanco)
	T.caja("equipo", Vector3(-0.42, 0.555, 0.43), Vector3(0.30, 0.605, 0.442), Piezas.EQUIPO)
	E.puerta(Vector3(-0.06, 0.10, 0.135), X, Z, 0.24, 0.38)
	_gradas(Vector3(-0.06, 0.10, 0.42), 0.46, 0.07, Color(0.72, 0.70, 0.64), 3, 0.05)
	T.torno("oro", Transform3D(Basis(X, PI / 2), Vector3(-0.06, 1.22, 0.15)), [[-0.01, 0.085, 0.085], [0.01, 0.085, 0.085]], E.ORO, 16)
	E.placa("equipo", Vector3(-0.06, 1.22, 0.16), X, Z, 0.07, 0.07, 0.014, Piezas.EQUIPO)
	E.bandera(Vector3(-0.06, 1.36, 0.02), 0.62)
	for x: float in [-0.90, 0.80]:
		E.chimenea(Vector3(x, 1.14, -0.60), 0.30, 0.14, 2)
	# torre del reloj
	var t := Vector3(1.02, 0.03, 0.62)
	var m := Color(0.92, 0.88, 0.79)
	T.parte("muro")
	T.cilindro("piedra", t, 0.42, 0.40, 0.06, m * 0.9, 8)
	T.cilindro("piedra", t + Y * 0.06, 0.35, 0.33, 0.05, m, 8)
	T.caja("piedra", t + Vector3(-0.17, 0.11, -0.17), t + Vector3(0.17, 0.56, 0.17), m)
	for q: Vector2 in [Vector2(-0.24, -0.24), Vector2(0.24, -0.24), Vector2(0.24, 0.24), Vector2(-0.24, 0.24)]: # templetes con fuente
		for d: Vector2 in [Vector2(-0.06, -0.06), Vector2(0.06, -0.06), Vector2(0.06, 0.06), Vector2(-0.06, 0.06)]:
			T.cilindro("cal", t + Vector3(q.x + d.x, 0.11, q.y + d.y), 0.013, 0.012, 0.26, m, 6)
		T.caja("cal", t + Vector3(q.x - 0.08, 0.37, q.y - 0.08), t + Vector3(q.x + 0.08, 0.41, q.y + 0.08), m)
		E.domo(t + Vector3(q.x, 0.41, q.y), 0.075, 0.09, Color(0.36, 0.52, 0.50), "acero", 1.0, 0, false)
	T.parte("muro")
	T.caja("piedra", t + Vector3(-0.20, 0.56, -0.20), t + Vector3(0.20, 0.61, 0.20), m * 1.04)
	T.caja("piedra", t + Vector3(-0.14, 0.61, -0.14), t + Vector3(0.14, 1.12, 0.14), m)
	T.caja("piedra", t + Vector3(-0.18, 1.12, -0.18), t + Vector3(0.18, 1.17, 0.18), m * 1.04)
	for q: Vector2 in [Vector2(-0.10, -0.10), Vector2(0.10, -0.10), Vector2(0.10, 0.10), Vector2(-0.10, 0.10)]:
		T.cilindro("cal", t + Vector3(q.x, 1.17, q.y), 0.018, 0.016, 0.26, m, 8)
	T.caja("piedra", t + Vector3(-0.14, 1.43, -0.14), t + Vector3(0.14, 1.47, 0.14), m * 1.04)
	E.domo(t + Y * 1.47, 0.13, 0.17, Color(0.36, 0.52, 0.50), "acero", 1.0, 8)
	T.parte("detalle")
	E.reloj(t + Vector3(0, 0.96, 0.145), X, Z, 0.105)
	E.reloj(t + Vector3(0.145, 0.96, 0), -Z, X, 0.105)
	for g: Array in [[t + Vector3(0, 0, 0.145), X, Z], [t + Vector3(0.145, 0, 0), -Z, X]]:
		E.arco((g[0] as Vector3) + Y * 0.62, g[1], g[2], 0.12, 0.20, Color(0.30, 0.22, 0.16), true, "vidrio", Color(0.80, 0.62, 0.36))
		E.arco((g[0] as Vector3) + (g[2] as Vector3) * 0.03 + Y * 0.12, g[1], g[2], 0.17, 0.36, Color(0.30, 0.22, 0.16), true, "vidrio", Color(0.80, 0.62, 0.36))
		E.placa("equipo", (g[0] as Vector3) + (g[2] as Vector3) * 0.045 + Y * 0.585, g[1], g[2], 0.36, 0.035, 0.012, Piezas.EQUIPO)
	for q: Vector2 in [Vector2(-1.18, 0.86), Vector2(-0.80, 1.18), Vector2(-1.20, 1.24)]:
		E.cipres(Vector3(q.x, 0.04, q.y), 0.84)
	for x: float in [-0.42, 0.30]:
		E.farola(Vector3(x, 0.03, 0.80))
	E.bandera(Vector3(-0.60, 0.03, 0.50), 0.95)
	_matas([Vector2(-0.70, 0.78), Vector2(-0.98, 0.72)], Color(0.86, 0.22, 0.24))
	P.humo(Vector3(0.80, 1.46, -0.60), 0.05)
	T.andamio(Vector3(-1.2, 0, 0.0), Vector3(1.1, 0, 0.0), Z * 0.16, 1.0)


## Centro cívico: torre de cristal girada, sala de cúpula acristalada, celosía de estrellas y plaza con fuente.
func _civico() -> void:
	T.alto_muro = 1.5
	T.alto_techo = 2.5
	var claro := Color(0.92, 0.90, 0.86)
	T.parte("cimiento")
	T.caja("cal", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.62, 0.61, 0.58))
	for i in 10:
		for j in 4:
			T.caja("piedra", Vector3(-1.40 + i * 0.281, 0.03, 0.30 + j * 0.277), Vector3(-1.40 + i * 0.281 + 0.274, 0.036, 0.30 + j * 0.277 + 0.27), T.tono(Color(0.72, 0.66, 0.56) if (i + j) % 2 else Color(0.62, 0.60, 0.56), 0.04))
	T.parte("muro")
	var t := Vector3(0.84, 0, -0.84) # torre que gira
	for f in 15:
		var b := Basis(Y, -f * 0.055)
		var w := 0.74 - f * 0.012
		T.bloque("vidrio", Transform3D(b, t + Y * (0.105 + f * 0.150)), Vector3(w, 0.125, w), Color(0.10, 0.36, 0.42))
		T.bloque("cal", Transform3D(b, t + Y * (0.180 + f * 0.150)), Vector3(w + 0.045, 0.028, w + 0.045), claro)
	T.bloque("equipo", Transform3D(Basis(Y, -0.82), t + Y * 2.32), Vector3(0.60, 0.10, 0.60), Piezas.EQUIPO)
	T.viga(t + Y * 2.36, t + Y * 2.66, 0.016, Color(0.80, 0.80, 0.80), "acero")
	# sala
	T.caja("cal", Vector3(-1.24, 0.03, -1.16), Vector3(0.36, 0.76, 0.02), claro * 0.96)
	T.caja("vidrio", Vector3(-1.18, 0.08, 0.02), Vector3(0.30, 0.68, 0.03), Color(0.14, 0.34, 0.40))
	T.parte("detalle")
	for i in 8: # celosía de estrellas
		for j in 3:
			var c := Vector3(-1.08 + i * 0.185, 0.18 + j * 0.20, 0.05)
			if absf(c.x + 0.44) < 0.20 and j < 2:
				continue
			for k in 4:
				var g := PI * k / 4
				var d := Vector3(cos(g), sin(g), 0) * 0.092
				T.viga(c - d, c + d, 0.014, claro, "cal")
	for z in 4:
		P.cristal(Vector3(0.37, 0.40, -0.18 - z * 0.24), -Z, X, 0.15, 0.44, 1)
	T.parte("techo")
	T.caja("cal", Vector3(-1.32, 0.76, -1.24), Vector3(0.42, 0.84, 0.26), claro)
	T.caja("equipo", Vector3(-1.325, 0.775, 0.26), Vector3(0.425, 0.825, 0.272), Piezas.EQUIPO)
	T.caja("equipo", Vector3(0.42, 0.775, -0.44), Vector3(0.432, 0.825, 0.272), Piezas.EQUIPO)
	T.cilindro("cal", Vector3(-0.44, 0.84, -0.54), 0.46, 0.46, 0.08, claro, 28)
	E.domo(Vector3(-0.44, 0.92, -0.54), 0.44, 0.34, Color(0.18, 0.52, 0.56), "vidrio", 1.0, 16)
	for i in 4:
		T.bloque("vidrio", Transform3D(Basis(X, 0.35), Vector3(-1.12, 0.90, -1.0 + i * 0.28)), Vector3(0.24, 0.014, 0.20), Color(0.08, 0.14, 0.30))
	T.parte("detalle")
	for x: float in [-1.26, -0.72, -0.16, 0.36]:
		T.cilindro("cal", Vector3(x, 0.03, 0.20), 0.026, 0.026, 0.73, claro, 10)
	for x: float in [-0.53, -0.35]:
		E.puerta(Vector3(x, 0.03, 0.04), X, Z, 0.16, 0.32)
	var f := Vector3(0.62, 0.036, 0.72) # fuente con chorros
	T.cilindro("piedra", f, 0.36, 0.35, 0.06, claro, 8)
	T.cilindro("vidrio", f + Y * 0.061, 0.31, 0.31, 0.003, Color(0.16, 0.50, 0.56), 8)
	for i in 7:
		var g := TAU * i / 7
		T.miembro("vidrio", f + Vector3(cos(g) * 0.20, 0.06, sin(g) * 0.20), f + Vector3(cos(g) * 0.07, 0.30, sin(g) * 0.07), 0.012, 0.006, Color(0.80, 0.90, 0.94))
	for i in 4:
		E.bandera(Vector3(-0.98 + i * 0.16, 0.036, 0.56), 0.74)
	for q: Vector2 in [Vector2(-1.20, 0.96), Vector2(-0.86, 1.18), Vector2(1.18, 0.10)]:
		E.cipres(Vector3(q.x, 0.036, q.y), 0.74)
	P.coche(Vector3(-0.30, 0.036, 1.14))
	P.coche(Vector3(1.10, 0.036, 1.16))
	E.farola(Vector3(0.12, 0.036, 0.60))
	T.andamio(Vector3(-1.2, 0, 0.10), Vector3(0.36, 0, 0.10), Z * 0.14, 0.8)
