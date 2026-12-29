extends RefCounted
## Monumentos chinos, uno por cada edad a la que dan paso: Altar de los bronces, Pagoda de la Oca Silvestre, Templo del Cielo, Arsenal
## de Jiangnan y Torre Perla de Oriente.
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
		r["building/monument_china_age%d" % e] = {"tamano": Vector2i(192, 288), "ancla": Vector2i(96, 240)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	call(["_bronces", "_pagoda", "_cielo", "_arsenal", "_perla"][E.edad - 2])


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


func _leon(p: Vector3, c := Color(0.74, 0.72, 0.66)) -> void:
	T.caja("piedra", p - Vector3(0.055, 0, 0.055), p + Vector3(0.055, 0.09, 0.055), c * 0.9)
	T.miembro("piedra", p + Y * 0.10, p + Vector3(0, 0.17, 0.015), 0.048, 0.038, c)
	T.bola("piedra", Transform3D(Basis(), p + Vector3(0, 0.215, 0.025)), Vector3(0.045, 0.045, 0.042), c, 9)
	for s: float in [-0.028, 0.028]:
		T.miembro("piedra", p + Vector3(s, 0.17, 0.035), p + Vector3(s, 0.095, 0.045), 0.015, 0.015, c)


## Altar escalonado de tierra con la gran figura de bronce, el árbol de los pájaros, máscaras y tambores.
func _bronces() -> void:
	T.alto_muro = 1.2
	T.alto_techo = 2.4
	var bronce := Color(0.27, 0.42, 0.34)
	T.parte("cimiento")
	for i in 3:
		var r := 1.32 - i * 0.30
		var y := i * 0.17
		T.caja("cal", Vector3(-r, y, -r), Vector3(r, y + 0.17, r), Color(0.60, 0.46, 0.29))
		E.pano(Vector3(-r, y, r), X, Z, r * 2, 0.17)
		E.pano(Vector3(r, y, r), -Z, X, r * 2, 0.17)
	_gradas(Vector3(0, 0.51, 0.72), 0.36, 0.17, Piezas.PIEDRA[2], 4, 0.07)
	_gradas(Vector3(0, 0.34, 1.02), 0.36, 0.17, Piezas.PIEDRA[2], 4, 0.07)
	_gradas(Vector3(0, 0.17, 1.32), 0.36, 0.17, Piezas.PIEDRA[2], 2, 0.05)
	# gran figura
	T.parte("muro")
	var c := Vector3(-0.22, 0.51, 0.10)
	var n := Vector3(0.707, 0, 0.707)
	var u := Vector3(0.707, 0, -0.707)
	T.caja("oro", c - Vector3(0.17, 0, 0.17), c + Vector3(0.17, 0.22, 0.17), bronce * 0.8)
	T.torno("oro", Transform3D(Basis(), c + Y * 0.22), [[0.0, 0.135, 0.135], [0.30, 0.115, 0.115], [0.66, 0.135, 0.135], [0.76, 0.15, 0.15], [0.80, 0.06, 0.06]], bronce, 16, 0.04)
	T.parte("detalle")
	T.torno("equipo", Transform3D(Basis(), c + Y * 0.30), [[0.0, 0.142, 0.142], [0.12, 0.136, 0.136]], Piezas.EQUIPO, 16)
	T.cilindro("oro", c + Y * 0.66, 0.135, 0.139, 0.05, E.ORO, 16)
	for s: float in [-1.0, 1.0]:
		var codo := c + u * 0.25 * s + n * 0.06 + Y * (0.80 if s > 0 else 0.72)
		T.miembro("oro", c + u * 0.13 * s + Y * 0.95, codo, 0.048, 0.042, bronce)
		var mano := c + u * 0.07 * s + n * 0.24 + Y * (0.95 if s > 0 else 0.80)
		T.miembro("oro", codo, mano, 0.042, 0.036, bronce)
		P.aro(mano, 0.05, 0.030, bronce * 1.15, "oro")
	T.miembro("cal", c + u * 0.08 + n * 0.25 + Y * 1.06, c - u * 0.10 + n * 0.24 + Y * 0.66, 0.030, 0.018, Color(0.88, 0.82, 0.68)) # colmillo
	T.cilindro("oro", c + Y * 1.0, 0.05, 0.05, 0.08, bronce, 10)
	_mascara(c + Y * 1.17, n, u, 1.0, bronce)
	T.torno("oro", Transform3D(Basis(), c + Y * 1.26), [[0.0, 0.10, 0.10], [0.05, 0.115, 0.115], [0.16, 0.13, 0.13], [0.17, 0.01, 0.01]], bronce * 1.1, 10)
	# árbol de bronce con pájaros y frutos
	var a := Vector3(0.36, 0.51, -0.36)
	T.parte("muro")
	for i in 3:
		T.miembro("oro", a + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.20, a + Y * 0.24, 0.026, 0.026, bronce)
	T.miembro("oro", a + Y * 0.22, a + Y * 1.62, 0.036, 0.020, bronce)
	T.parte("detalle")
	for f in 3:
		var y := 0.52 + f * 0.38
		for i in 3:
			var g := TAU * i / 3 + f * 0.7 + 0.3
			var d := Vector3(cos(g), 0, sin(g))
			var antes := a + Y * y
			for k in 6:
				var t := (k + 1) / 6.0
				var q := a + Y * (y + 0.16 * sin(t * PI) - 0.10 * t * t) + d * 0.33 * t
				T.miembro("oro", antes, q, 0.017, 0.015, bronce * 1.1)
				antes = q
			T.bola("oro", Transform3D(Basis(), antes), Vector3(0.028, 0.036, 0.028), E.ORO, 8)
			var p := a + Y * (y + 0.18) + d * 0.18 # pájaro
			T.bola("oro", Transform3D(Basis(Y, -g), p), Vector3(0.045, 0.026, 0.022), E.ORO * 0.9, 8)
			T.miembro("oro", p + d * 0.03, p + d * 0.06 + Y * 0.045, 0.014, 0.012, E.ORO)
			T.miembro("oro", p - d * 0.03, p - d * 0.085 + Y * 0.03, 0.014, 0.004, E.ORO)
	T.bola("oro", Transform3D(Basis(), a + Y * 1.70), Vector3(0.06, 0.035, 0.03), E.ORO, 8)
	for s: float in [-1.0, 1.0]:
		T.miembro("oro", a + Y * 1.71, a + u * 0.11 * s + Y * 1.80, 0.022, 0.005, E.ORO)
	# máscaras grandes a los lados de la escalera
	for x: float in [-0.66, 0.66]:
		_mascara(Vector3(x, 0.50, 0.88), Z, X, 1.5, bronce)
		T.caja("piedra", Vector3(x - 0.13, 0.34, 0.80), Vector3(x + 0.13, 0.38, 0.96), Piezas.PIEDRA[1])
	_mascara(Vector3(0.88, 0.50, -0.10), X, -Z, 1.5, bronce)
	for q: Vector2 in [Vector2(-1.12, 1.12), Vector2(1.12, 1.12), Vector2(1.12, -1.12)]:
		T.cilindro("madera", Vector3(q.x, 0.17, q.y), 0.035, 0.028, 0.80, E.S.marco, 9)
		E.bandera(Vector3(q.x, 0.17, q.y), 0.80, X if q.x < 0 else -Z, 0.24)
	for q: Vector2 in [Vector2(-0.44, 1.12), Vector2(0.44, 1.12)]:
		P.hoguera(Vector3(q.x, 0.17, q.y), 0.08)
	T.andamio(Vector3(-0.5, 0.5, 0.4), Vector3(0.4, 0.5, 0.4), Z * 0.14, 1.0)


## Máscara de bronce: rostro anguloso, ojos saltones, orejas de ala y lámina de oro.
func _mascara(c: Vector3, n: Vector3, u: Vector3, e: float, col: Color) -> void:
	var b := Basis(u, Y, n)
	T.bloque("oro", Transform3D(b, c), Vector3(0.17, 0.19, 0.13) * e, col, 0.004)
	T.bloque("oro", Transform3D(b, c + Y * 0.005 * e + n * 0.062 * e), Vector3(0.13, 0.13, 0.02) * e, E.ORO, 0.004)
	T.bloque("oro", Transform3D(b, c - Y * 0.005 * e + n * 0.080 * e), Vector3(0.030, 0.075, 0.03) * e, col * 1.1, 0.002)
	T.bloque("vidrio", Transform3D(b, c - Y * 0.062 * e + n * 0.072 * e), Vector3(0.11, 0.014, 0.012) * e, E.NEGRO)
	for s: float in [-1.0, 1.0]:
		T.miembro("oro", c + u * 0.046 * s * e + Y * 0.034 * e + n * 0.06 * e, c + u * 0.050 * s * e + Y * 0.034 * e + n * 0.115 * e, 0.024 * e, 0.018 * e, col * 1.15)
		T.bloque("oro", Transform3D(b * Basis(Z, -0.45 * s), c + u * 0.125 * s * e + Y * 0.035 * e), Vector3(0.085, 0.12, 0.02) * e, col, 0.004)


## Pagoda cuadrada de ladrillo de siete pisos que se estrechan, sobre terraza, con puertas en arco, campana y patio de cipreses.
func _pagoda() -> void:
	T.alto_muro = 2.2
	T.alto_techo = 2.9
	var col := [Color(0.72, 0.57, 0.38), Color(0.67, 0.52, 0.34), Color(0.76, 0.61, 0.42)]
	E.S.muro = "ladrillo"
	E.S.muro_c = col
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.38, 0, -1.38), Vector3(1.38, 0.04, 1.38), Color(0.52, 0.49, 0.42))
	T.parte("muro")
	E.cuerpo(Vector3(-0.92, 0.04, -1.06), Vector3(0.92, 0.36, 0.78))
	T.caja("piedra", Vector3(-0.95, 0.36, -1.09), Vector3(0.95, 0.40, 0.81), Color(0.62, 0.57, 0.48))
	T.parte("detalle")
	_balaustrada(Vector3(-0.92, 0.40, 0.78), Vector3(0.92, 0.40, 0.78), Vector2(-0.20, 0.20))
	_balaustrada(Vector3(0.92, 0.40, 0.78), Vector3(0.92, 0.40, -1.04))
	_gradas(Vector3(0, 0.40, 0.80), 0.36, 0.36, Color(0.66, 0.62, 0.54), 6, 0.055)
	var c := Vector3(0, 0.40, -0.14)
	var y := 0.0
	for f in 7:
		var r := 0.60 - f * 0.058
		var h := 0.36 - f * 0.028
		T.parte("muro")
		T.caja("ladrillo", c + Vector3(-r, y, -r), c + Vector3(r, y + h, r), (col[0] as Color) * 0.75)
		T.aparejo("ladrillo", c + Vector3(-r, y, r), X, Z, r * 2, h, 0.044, 0.095, col, 0.008, 0.08)
		T.aparejo("ladrillo", c + Vector3(r, y, r), -Z, X, r * 2, h, 0.044, 0.095, col, 0.008, 0.08)
		var k := 5 if f < 4 else 3
		for i in k + 1: # pilastras
			var t := lerpf(-r + 0.015, r - 0.015, float(i) / k)
			E.placa("ladrillo", c + Vector3(t, y + h / 2, r), X, Z, 0.028, h, 0.022, (col[2] as Color) * 1.08)
			E.placa("ladrillo", c + Vector3(r, y + h / 2, t), -Z, X, 0.028, h, 0.022, (col[2] as Color) * 1.08)
		for j in 4: # cornisa de hiladas que vuelan
			var v := 0.020 + 0.022 * (j if j < 3 else 1)
			T.caja("ladrillo", c + Vector3(-r - v, y + h - 0.045 + j * 0.020, -r - v), c + Vector3(r + v, y + h - 0.026 + j * 0.020, r + v), (col[j % 3] as Color) * (0.92 + 0.05 * j))
		T.parte("detalle")
		var w := 0.15 - f * 0.012
		var relleno: Color = Piezas.EQUIPO if f == 0 else E.NEGRO
		E.arco(c + Vector3(0, y + 0.01, r + 0.012), X, Z, w, h * 0.66, relleno, false, "equipo" if f == 0 else "vidrio", (col[2] as Color) * 1.12)
		E.arco(c + Vector3(r + 0.012, y + 0.01, 0), -Z, X, w, h * 0.66, relleno, false, "equipo" if f == 0 else "vidrio", (col[2] as Color) * 1.12)
		y += h + 0.022
	T.parte("techo")
	var r2 := 0.27
	E.S.canal = false
	E.piramide(c + Vector3(-r2, y, -r2), c + Vector3(r2, y, r2), 0.20, 0.04)
	T.parte("detalle")
	T.torno("oro", Transform3D(Basis(), c + Y * (y + 0.18)), [[0.0, 0.055, 0.055], [0.05, 0.075, 0.075], [0.11, 0.03, 0.03], [0.17, 0.045, 0.045], [0.22, 0.012, 0.012], [0.32, 0.004, 0.004]], E.ORO, 12)
	for s: float in [-1.0, 1.0]:
		E.tapiz(c + Vector3(0.34 * s, 0.31, 0.63), X, Z, 0.10, 0.27)
	# campana en su templete
	var q := Vector3(1.10, 0.04, 1.02)
	for p: Vector2 in [Vector2(-0.14, -0.14), Vector2(0.14, -0.14), Vector2(-0.14, 0.14), Vector2(0.14, 0.14)]:
		T.cilindro("madera", q + Vector3(p.x, 0, p.y), 0.022, 0.020, 0.36, E.S.marco, 8)
	T.torno("oro", Transform3D(Basis(), q + Y * 0.12), [[0.0, 0.085, 0.085], [0.10, 0.068, 0.068], [0.16, 0.04, 0.04], [0.18, 0.005, 0.005]], Color(0.36, 0.44, 0.32), 12)
	E.S.canal = true
	E.curva(q + Vector3(-0.16, 0.36, -0.16), q + Vector3(0.16, 0.36, 0.16), 0.24, 0.08, 0.14, 0.05)
	E.piramide(q + Vector3(-0.16, 0.36, -0.16), q + Vector3(0.16, 0.36, 0.16), 0.24, 0.08)
	E.recta()
	T.parte("detalle")
	T.torno("oro", Transform3D(Basis(), Vector3(-0.42, 0.04, 1.14)), [[0.0, 0.05, 0.05], [0.05, 0.10, 0.10], [0.13, 0.11, 0.11], [0.14, 0.09, 0.09]], Color(0.36, 0.40, 0.32), 12) # incensario
	P.humo(Vector3(-0.42, 0.20, 1.14), 0.03)
	for p: Array in [[Vector3(-1.16, 0.04, -0.20), 0.70], [Vector3(-1.16, 0.04, 0.42), 0.62], [Vector3(1.18, 0.04, -0.70), 0.66], [Vector3(1.18, 0.04, 0.10), 0.58]]: # cipreses
		T.viga(p[0], p[0] + Y * 0.10, 0.03, Piezas.TABLA)
		T.torno("hoja", Transform3D(Basis(), p[0] + Y * 0.07), [[0.0, 0.05, 0.05], [0.12, 0.10, 0.10], [float(p[1]) * 0.6, 0.075, 0.075], [p[1], 0.004, 0.004]], Color(0.13, 0.26, 0.12), 12, 0.03)
	_ciruelo(Vector3(-0.98, 0.04, 1.12), 0.52)
	T.andamio(Vector3(-0.6, 0.4, 0.5), Vector3(0.6, 0.4, 0.5), Z * 0.18, 1.8)


## Templo redondo de triple cubierta azul sobre tres terrazas de mármol.
func _cielo() -> void:
	T.alto_muro = 1.7
	T.alto_techo = 2.9
	var blanco := Color(0.86, 0.84, 0.78)
	var azul := Color(0.09, 0.19, 0.46)
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.40, 0, -1.40), Vector3(1.40, 0.03, 1.40), Color(0.52, 0.51, 0.48))
	var c := Vector3(0, 0.03, -0.04)
	for f in 3:
		var r := 1.32 - f * 0.20
		T.cilindro("cal", c + Y * f * 0.13, r, r, 0.13, blanco * (0.90 + 0.04 * f), 44, true)
		T.cilindro("cal", c + Y * (f * 0.13 + 0.10), r + 0.025, r + 0.025, 0.03, blanco, 44, true)
	T.parte("detalle")
	for f in 3:
		var r := 1.30 - f * 0.20
		var k := 44 - f * 6
		var yy := 0.13 * (f + 1)
		for i in k:
			var a0 := TAU * i / k
			var a1 := TAU * (i + 1) / k
			var p0 := c + Vector3(cos(a0) * r, yy, sin(a0) * r)
			var p1 := c + Vector3(cos(a1) * r, yy, sin(a1) * r)
			if absf(p0.x) < 0.23 and p0.z > 0:
				continue
			T.viga(p0, p0 + Y * 0.10, 0.024, blanco, "cal")
			if not (absf(p1.x) < 0.23 and p1.z > 0):
				T.viga(p0 + Y * 0.075, p1 + Y * 0.075, 0.018, blanco, "cal")
		_gradas(c + Vector3(0, yy, r - 0.03), 0.40, 0.13, blanco * 0.96, 4, 0.05)
		T.bloque("equipo", Transform3D(Basis(X, 0.55), c + Vector3(0, yy - 0.035, r + 0.09)), Vector3(0.12, 0.012, 0.22), Piezas.EQUIPO) # losa de los dragones
	var y := 0.42
	for q: Array in [[0.60, 0.44, 0.30], [0.46, 0.17, 0.26], [0.33, 0.15, 0.52]]: # radio, altura del muro, altura de la cubierta
		var r: float = q[0]
		var h: float = q[1]
		var t: float = q[2]
		T.parte("muro")
		T.cilindro("madera", c + Y * y, r, r, h, Color(0.54, 0.13, 0.09), 30, true)
		var k := int(round(r * 20))
		for i in k:
			var a := TAU * (i + 0.5) / k
			var d := Vector3(cos(a), 0, sin(a))
			T.cilindro("madera", c + d * (r + 0.02) + Y * y, 0.024, 0.022, h, Color(0.42, 0.07, 0.05), 8)
			if y < 0.5 and d.x + d.z > -0.3:
				var a2 := TAU * (i + 1.0) / k
				var d2 := Vector3(cos(a2), 0, sin(a2))
				if absf(angle_difference(a2, PI / 2)) < 0.12:
					E.puerta(c + d2 * (r + 0.01) + Y * y, Vector3(d2.z, 0, -d2.x), d2, 0.22, 0.34)
				else:
					E.ventana(c + d2 * (r + 0.005) + Y * (y + 0.20), Vector3(d2.z, 0, -d2.x), d2, 0.17, 0.26)
		T.cilindro("cal", c + Y * (y + h - 0.065), r + 0.045, r + 0.06, 0.05, Color(0.10, 0.36, 0.34), 30, true) # friso
		for i in k * 2:
			var a := TAU * i / (k * 2)
			T.bloque("oro", Transform3D(Basis(Y, -a), c + Vector3(cos(a), 0, sin(a)) * (r + 0.065) + Y * (y + h - 0.04)), Vector3(0.012, 0.024, 0.05), E.ORO)
		T.parte("techo")
		var perfil: Array = []
		var ra := r + 0.19
		var rb: float = 0.03 if r < 0.4 else r - 0.10
		for j in 8:
			var s := j / 7.0
			perfil.append([t * s, lerpf(ra, rb, pow(s, 0.72)), lerpf(ra, rb, pow(s, 0.72))])
		T.torno("teja", Transform3D(Basis(), c + Y * (y + h)), perfil, azul, 40)
		T.cilindro("madera", c + Y * (y + h - 0.02), ra - 0.05, ra, 0.02, Color(0.42, 0.07, 0.05), 40, true)
		var m := int(ra * 62)
		for i in m: # cañones de teja
			var a := TAU * i / m
			var d := Vector3(cos(a), 0, sin(a))
			if d.x + d.z < -0.5:
				continue
			for j in 7:
				if i % 2 and j > 3 and rb < 0.1:
					continue
				T.miembro("teja", c + d * (float(perfil[j][1]) + 0.004) + Y * (y + h + float(perfil[j][0]) + 0.006), c + d * (float(perfil[j + 1][1]) + 0.004) + Y * (y + h + float(perfil[j + 1][0]) + 0.006), 0.014, 0.013, T.tono(azul * 1.5, 0.08))
		P.aro(c + Y * (y + h + 0.004), ra, 0.024, E.ORO * 0.9, "oro")
		y += h + t * 0.86
	T.parte("detalle")
	T.torno("oro", Transform3D(Basis(), c + Y * (y + 0.04)), [[0.0, 0.06, 0.06], [0.03, 0.075, 0.075], [0.05, 0.045, 0.045], [0.10, 0.075, 0.075], [0.16, 0.05, 0.05], [0.20, 0.01, 0.01]], E.ORO, 14)
	T.bloque("equipo", Transform3D(Basis(X, 0.15), c + Vector3(0, y - 0.62, 0.42)), Vector3(0.13, 0.17, 0.02), Piezas.EQUIPO) # rótulo
	for x: float in [-0.96, 0.96]:
		var t := Vector3(x, 0.03, 1.14)
		T.torno("oro", Transform3D(Basis(), t), [[0.0, 0.06, 0.06], [0.05, 0.09, 0.09], [0.15, 0.10, 0.10], [0.17, 0.07, 0.07], [0.24, 0.01, 0.01]], E.ORO * 0.75, 12)
		P.humo(t + Y * 0.26, 0.025)
	for q: Vector2 in [Vector2(-1.24, 1.22), Vector2(1.24, 1.22), Vector2(1.24, -1.20), Vector2(-1.24, -1.20)]:
		E.arbol(Vector3(q.x, 0.03, q.y), 0.40, Color(0.14, 0.30, 0.13))
	T.andamio(Vector3(-0.6, 0.4, 0.5), Vector3(0.6, 0.4, 0.5), Z * 0.18, 1.0)


## Arsenal: naves de ladrillo gris con dientes de sierra, chimenea, grada con un cañonero en construcción, grúa y cañones.
func _arsenal() -> void:
	T.alto_muro = 1.1
	T.alto_techo = 2.6
	var piedra: Color = E.S.marco
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.42, 0, -1.40), Vector3(1.42, 0.035, 1.42), Color(0.46, 0.45, 0.42))
	T.caja("vidrio", Vector3(-1.42, 0.030, 0.98), Vector3(1.42, 0.040, 1.42), Color(0.16, 0.32, 0.36))
	T.caja("piedra", Vector3(-1.42, 0, 0.92), Vector3(1.42, 0.09, 0.99), Color(0.56, 0.54, 0.49))
	E.S.escalon = true
	for i in 3: # tres naves
		var x := -1.28 + i * 0.62
		E.nave(Vector3(x, 0.035, -1.24), Vector3(x + 0.60, 0.74, 0.04), Z, 0.85)
		T.parte("detalle")
		var m := x + 0.30
		if i == 1:
			E.puerta(Vector3(m, 0.035, 0.055), X, Z, 0.30, 0.44)
			E.placa("equipo", Vector3(m, 0.66, 0.05), X, Z, 0.46, 0.10, 0.02, Piezas.EQUIPO)
		else:
			for s: float in [-0.13, 0.13]:
				E.ventana(Vector3(m + s, 0.36, 0.045), X, Z, 0.14, 0.34)
		E.ventana(Vector3(m, 0.86, 0.045), X, Z, 0.13, 0.13)
	for i in 5:
		E.ventana(Vector3(0.565, 0.40, -0.12 - i * 0.24), -Z, X, 0.14, 0.32)
	E.S.escalon = false
	# chimenea alta
	T.parte("techo")
	var h := Vector3(0.92, 0.035, -1.02)
	T.caja("ladrillo", h - Vector3(0.16, 0, 0.16), h + Vector3(0.16, 0.36, 0.16), E.S.muro_c[0])
	E.rollo(h + Y * 0.36, 0.125, 0.075, 1.80, [Color(0.54, 0.25, 0.17), Color(0.49, 0.22, 0.15), Color(0.59, 0.29, 0.19)], "ladrillo", 0.046, 0.10)
	T.cilindro("equipo", h + Y * 1.72, 0.095, 0.092, 0.12, Piezas.EQUIPO, 16)
	T.cilindro("cal", h + Y * 2.12, 0.10, 0.11, 0.05, piedra, 16, true)
	P.humo(h + Y * 2.20, 0.10)
	# puerta con tejado chino
	E.S.muro = "columnas"
	E.S.muro_c = [Color(0.60, 0.19, 0.13)]
	E.S.marco = Color(0.52, 0.13, 0.08)
	E.S.forma = "irimoya"
	E.nave(Vector3(0.86, 0.035, -0.62), Vector3(1.24, 0.46, -0.30), X, 1.1)
	T.parte("detalle")
	E.puerta(Vector3(1.05, 0.035, -0.285), X, Z, 0.18, 0.32)
	# grada con el cañonero
	var g := Vector3(0.36, 0.05, 0.62)
	T.parte("detalle")
	for i in 7:
		T.viga(Vector3(-0.52 + i * 0.28, 0.04, 0.38), Vector3(-0.52 + i * 0.28, 0.04, 0.86), 0.04, Piezas.TABLA)
	T.parte("techo")
	var casco: Array = []
	for i in 9: # casco por cuadernas
		var t := i / 8.0
		var an := 0.17 * pow(sin(clampf(t * 0.86 + 0.10, 0, 1) * PI), 0.55)
		casco.append([g + Vector3(-0.86 + t * 1.72, 0, 0), maxf(an, 0.012), 0.22 + 0.07 * pow(absf(t - 0.45) * 2.0, 2.0)])
	for i in 8:
		var a: Array = casco[i]
		var b: Array = casco[i + 1]
		for s: float in [-1.0, 1.0]:
			for q: Array in [[0.05, 0.35, 0.5, 0.92, Color(0.46, 0.14, 0.10)], [0.5, 0.92, 1.0, 1.0, Color(0.14, 0.15, 0.17)]]:
				var v := [(a[0] as Vector3) + Vector3(0, float(a[2]) * float(q[0]), s * float(a[1]) * float(q[1])), (b[0] as Vector3) + Vector3(0, float(b[2]) * float(q[0]), s * float(b[1]) * float(q[1])),
					(b[0] as Vector3) + Vector3(0, float(b[2]) * float(q[2]), s * float(b[1]) * float(q[3])), (a[0] as Vector3) + Vector3(0, float(a[2]) * float(q[2]), s * float(a[1]) * float(q[3]))]
				T.cara("acero", v, q[4], [X, Y, Z, X], 0.2)
				v.reverse()
				T.cara("acero", v, q[4], [X, Y, Z, X], 0.2)
		var cub := [(a[0] as Vector3) + Vector3(0, float(a[2]) - 0.02, float(a[1])), (b[0] as Vector3) + Vector3(0, float(b[2]) - 0.02, float(b[1])), (b[0] as Vector3) + Vector3(0, float(b[2]) - 0.02, -float(b[1])), (a[0] as Vector3) + Vector3(0, float(a[2]) - 0.02, -float(a[1]))]
		T.cara("madera", cub, Color(0.56, 0.42, 0.26), [X, Y, Z, X], 0.3)
		for s: float in [-1.0, 1.0]:
			T.viga((a[0] as Vector3) + Vector3(0, a[2], s * float(a[1])), (b[0] as Vector3) + Vector3(0, b[2], s * float(b[1])), 0.020, E.ORO, "oro")
	T.parte("detalle")
	T.caja("cal", g + Vector3(-0.30, 0.20, -0.09), g + Vector3(0.20, 0.32, 0.09), Color(0.88, 0.85, 0.78))
	T.cilindro("acero", g + Vector3(-0.05, 0.32, 0), 0.055, 0.050, 0.30, Color(0.76, 0.56, 0.18), 14)
	T.cilindro("equipo", g + Vector3(-0.05, 0.46, 0), 0.056, 0.055, 0.06, Piezas.EQUIPO, 14)
	T.cilindro("acero", g + Vector3(-0.05, 0.60, 0), 0.053, 0.053, 0.03, E.NEGRO, 14)
	for x: float in [-0.52, 0.42]:
		T.viga(g + Vector3(x, 0.20, 0), g + Vector3(x, 0.86, 0), 0.020, Piezas.TABLA * 1.3)
		T.viga(g + Vector3(x, 0.66, -0.14), g + Vector3(x, 0.66, 0.14), 0.014, Piezas.TABLA * 1.3)
	E.bandera(g + Vector3(0.42, 0.62, 0), 0.30)
	for q: Array in [[0.60, 1.0], [-0.66, -1.0]]:
		T.cilindro("acero", g + Vector3(q[0], 0.21, 0), 0.05, 0.05, 0.05, Color(0.40, 0.42, 0.44), 12)
		T.miembro("acero", g + Vector3(q[0], 0.28, 0), g + Vector3(float(q[0]) + 0.17 * float(q[1]), 0.31, 0), 0.022, 0.016, E.HIERRO)
	# grúa de madera y cañones
	var k := Vector3(-0.98, 0.035, 0.52)
	for q: Vector2 in [Vector2(-0.12, 0.10), Vector2(0.12, 0.10), Vector2(0, -0.14)]:
		T.viga(k + Vector3(q.x, 0, q.y), k + Y * 0.86, 0.036, Piezas.TABLA)
	T.viga(k + Vector3(-0.12, 0.70, 0), k + Vector3(0.44, 1.10, 0.06), 0.034, Piezas.TABLA)
	T.viga(k + Vector3(0.44, 1.10, 0.06), k + Vector3(0.44, 0.52, 0.06), 0.009, E.NEGRO)
	T.caja("madera", k + Vector3(0.37, 0.40, 0.0), k + Vector3(0.51, 0.52, 0.12), Color(0.50, 0.36, 0.21))
	for i in 2:
		var q := Vector3(0.96 + i * 0.26, 0.04, 0.10)
		T.miembro("acero", q + Vector3(0, 0.10, -0.12), q + Vector3(0, 0.15, 0.20), 0.050, 0.032, Color(0.20, 0.21, 0.22))
		for s: float in [-0.06, 0.06]:
			T.torno("madera", Transform3D(Basis(Z, PI / 2), q + Vector3(s + 0.01, 0.075, 0)), [[0.0, 0.075, 0.075], [0.02, 0.075, 0.075]], Color(0.42, 0.14, 0.10), 14)
	E.farol(Vector3(0.90, 0.40, -0.20), 0.035)
	E.farol(Vector3(1.20, 0.40, -0.20), 0.035)
	T.andamio(Vector3(-0.4, 0, 0.84), Vector3(1.1, 0, 0.84), Z * 0.05, 0.35)


## Torre Perla: trípode inclinado, tres columnas, esferas de cristal rosado y aguja.
func _perla() -> void:
	T.alto_muro = 2.4
	T.alto_techo = 3.3
	var gris := Color(0.80, 0.80, 0.79)
	var rosa := Color(0.66, 0.18, 0.34)
	T.parte("cimiento")
	T.caja("hoja", Vector3(-1.42, 0, -1.42), Vector3(1.42, 0.03, 1.42), Color(0.26, 0.42, 0.16))
	T.cilindro("cal", Y * 0.03, 1.16, 1.16, 0.012, Color(0.66, 0.64, 0.62), 40)
	T.cilindro("equipo", Y * 0.042, 0.98, 0.98, 0.004, Piezas.EQUIPO, 40)
	T.cilindro("cal", Y * 0.046, 0.92, 0.92, 0.004, Color(0.70, 0.68, 0.66), 40)
	T.caja("cal", Vector3(-0.20, 0.03, 0.70), Vector3(0.20, 0.046, 1.42), Color(0.68, 0.66, 0.64))
	T.parte("muro")
	var c := Vector3(0, 0.05, -0.06)
	T.cilindro("cal", c, 0.52, 0.48, 0.12, gris, 30, true) # vestíbulo
	T.cilindro("vidrio", c + Y * 0.12, 0.44, 0.44, 0.10, Color(0.22, 0.36, 0.44), 30)
	T.cilindro("cal", c + Y * 0.22, 0.50, 0.46, 0.035, gris, 30, true)
	for i in 3:
		var a := TAU * i / 3 + PI / 2
		var d := Vector3(cos(a), 0, sin(a))
		T.cilindro("cal", c + d * 0.105, 0.052, 0.052, 2.06, gris, 14) # columnas
		T.miembro("cal", c + d * 0.80, c + d * 0.12 + Y * 0.80, 0.048, 0.044, gris) # patas
		T.bola("vidrio", Transform3D(Basis(), c + d * 0.80 + Y * 0.06), Vector3.ONE * 0.10, rosa * 0.9, 14)
	T.cilindro("cal", c, 0.05, 0.05, 2.0, gris * 0.85, 12)
	T.parte("techo")
	_esfera(c + Y * 0.72, 0.31, rosa, gris)
	_esfera(c + Y * 2.12, 0.235, rosa, gris)
	T.parte("detalle")
	for i in 5: # esferas pequeñas entre columnas
		T.bola("vidrio", Transform3D(Basis(), c + Y * (1.12 + i * 0.165)), Vector3.ONE * 0.088, rosa * 1.1, 14)
		T.cilindro("cal", c + Y * (1.115 + i * 0.165), 0.092, 0.092, 0.012, gris, 14)
	T.cilindro("cal", c + Y * 2.32, 0.060, 0.050, 0.16, gris, 12)
	_esfera(c + Y * 2.54, 0.095, rosa, gris)
	var y := 2.62
	for q: Array in [[0.036, 0.20, gris], [0.026, 0.20, Color(0.76, 0.16, 0.12)], [0.018, 0.20, gris], [0.010, 0.22, Color(0.76, 0.16, 0.12)]]:
		T.cilindro("cal", c + Y * y, q[0], float(q[0]) * 0.8, q[1], q[2], 10)
		y += float(q[1])
	T.bloque("luz", Transform3D(Basis(), c + Y * y), Vector3.ONE * 0.030, Color(1.0, 0.15, 0.08))
	# paseo, árboles y edificio de barcos
	for x: float in [-0.10, 0.10]:
		E.puerta(c + Vector3(x, 0.0, 0.50), X, Z, 0.14, 0.13)
	for i in 9:
		var a := -0.62 + i * 0.32
		var p := Vector3(cos(a), 0, sin(a)) * 1.07 + Y * 0.04
		if absf(p.x) > 0.25:
			T.viga(p, p + Y * 0.20, 0.014, gris, "cal")
			T.bola("luz", Transform3D(Basis(), p + Y * 0.22), Vector3.ONE * 0.028, Color(0.98, 0.86, 0.60), 8)
	T.parte("muro")
	T.torno("vidrio", Transform3D(Basis(), Vector3(1.06, 0.03, -1.06)), [[0.0, 0.26, 0.26], [0.30, 0.24, 0.24], [0.34, 0.20, 0.20]], Color(0.24, 0.42, 0.50), 20)
	for i in 3:
		T.cilindro("cal", Vector3(1.06, 0.08 + i * 0.11, -1.06), 0.268, 0.266, 0.020, gris, 20)
	T.parte("detalle")
	for q: Vector2 in [Vector2(-1.18, 0.98), Vector2(-0.82, 1.20), Vector2(0.80, 1.18), Vector2(1.18, 0.96)]:
		_ciruelo(Vector3(q.x, 0.03, q.y), 0.42)
	for q: Vector2 in [Vector2(-1.24, -0.4), Vector2(-1.22, 0.3), Vector2(1.26, 0.0), Vector2(1.24, 0.46)]:
		E.arbol(Vector3(q.x, 0.03, q.y), 0.42, Color(0.24, 0.42, 0.15))
	E.bandera(Vector3(-0.34, 0.04, 1.14), 0.56)
	E.bandera(Vector3(0.34, 0.04, 1.14), 0.56)
	T.andamio(Vector3(-0.5, 0, 0.5), Vector3(0.5, 0, 0.5), Z * 0.14, 0.8)


func _esfera(c: Vector3, r: float, col: Color, gris: Color) -> void:
	T.bola("vidrio", Transform3D(Basis(), c), Vector3.ONE * r, col, 26)
	for k: float in [-0.10, 0.16]:
		T.cilindro("cal", c + Y * r * k, r * 1.035, r * 1.035, r * 0.10, gris, 28)
	for i in 14: # facetas
		var a := TAU * i / 14
		var antes := Vector3.INF
		for j in 9:
			var b := -1.2 + 2.4 * j / 8.0
			var p := c + Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b)) * r * 1.005
			if antes != Vector3.INF:
				T.viga(antes, p, 0.010, (col as Color).lerp(Color.WHITE, 0.45), "cal")
			antes = p
