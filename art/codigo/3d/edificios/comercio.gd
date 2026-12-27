extends RefCounted
## Mercado de cada civilización y puesto comercial neutral.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const HOJA := {"tamano": Vector2i(192, 208), "ancla": Vector2i(96, 160)}
const LONA: Array[Color] = [Color(0.74, 0.62, 0.42), Color(0.55, 0.20, 0.10)]
const FRUTAS: Array[Color] = [Color(0.62, 0.10, 0.05), Color(0.72, 0.42, 0.06), Color(0.24, 0.42, 0.08), Color(0.70, 0.60, 0.30)]
const TELAS: Array[Color] = [Color(0.50, 0.10, 0.10), Color(0.14, 0.26, 0.48), Color(0.72, 0.52, 0.12), Color(0.18, 0.38, 0.24)]
const SACO := Color(0.50, 0.38, 0.22)
var T: Taller
var P: Piezas
var E: Estilo
## Fotograma del ciclo (0 a 1) del puesto comercial: ondean los banderines.
var _momento := 0.0


func hojas() -> Dictionary:
	var r := Estilo.hojas("market", HOJA, 2)
	r["building/market"] = HOJA.merged({"danos": false}) # sin civilización
	r["building/market_anim"] = HOJA.merged({"cuadros": 2})
	r["building/trading_post"] = HOJA.merged({"danos": false})
	r["building/trading_post_anim"] = HOJA.merged({"cuadros": 4})
	return r


func construir(taller: Taller, clave: String, momento: float) -> void:
	T = taller
	_momento = momento
	T.alto_muro = 0.72
	T.alto_techo = 1.4
	if clave.begins_with("building/trading_post"):
		E = Estilo.new(T, "building/market_inglaterra_age3")
		P = E.P
		_puesto_comercial()
	else:
		E = Estilo.new(T, clave if clave.count("_") > 1 else "building/market_inglaterra_age2")
		P = E.P
		_mercado()
	T.parte("detalle")


## Mercado: lonja al fondo con toldo corrido, tres puestos con género distinto en la plaza y un carro cargado.
func _mercado() -> void:
	E.solar(Vector3(-1.38, 0, -1.36), Vector3(1.38, 0, 1.38))
	if E.edad < 6:
		T.parte("cimiento")
		T.caja("cal", Vector3(-1.24, 0.0, -0.46), Vector3(1.26, 0.012, 1.20), Color(0.50, 0.42, 0.29)) # plaza de tierra batida
		if E.edad > 2:
			for i in 9:
				for j in 6:
					T.caja("piedra", Vector3(-1.22 + i * 0.275, 0.012, -0.44 + j * 0.272), Vector3(-0.955 + i * 0.275, 0.022, -0.180 + j * 0.272), T.tono(Color(0.52, 0.49, 0.43), 0.07))
	var cum := E.pabellon(Vector3(-1.24, 0, -1.24), Vector3(0.62, 0.70, -0.50), X)
	T.parte("detalle")
	E.puerta(Vector3(-0.92, 0.05, -0.49), X, Z, 0.26, 0.42)
	E.ventanas(Vector3(0.63, 0.40, -0.54), -Z, X, 0.66, 2)
	E.toldo(Vector3(-0.68, 0.62, -0.47), X, Z, 1.26, 0.34, 0.12)
	E.tapiz(Vector3(-1.14, 0.62, -0.49), X, Z, 0.11, 0.34)
	for i in 4: # género bajo el toldo
		E.caja(Vector3(-0.52 + i * 0.28, 0.02, -0.34), 0.15, Color(0.42, 0.29, 0.16) * (1.0 + 0.1 * (i % 2)))
		_monton(Vector3(-0.52 + i * 0.28, 0.17, -0.34), 0.055, FRUTAS[i])
	_bandera(Vector3(0.74, 0, -1.02), cum + 0.35, "equipo", Piezas.EQUIPO)
	_tenderete(Vector3(0.62, 0.02, -0.52), 0.62, "telas")
	_tenderete(Vector3(-1.12, 0.02, 0.42), 0.66, "fruta")
	_tenderete(Vector3(0.52, 0.02, 0.50), 0.66, "vasijas")
	for q: Array in [[-0.20, 0.34, 0.075], [-0.06, 0.26, 0.065], [1.26, 0.18, 0.07]]:
		E.saco(Vector3(q[0], 0.02, q[1]), q[2], SACO)
	P.barril(Vector3(-0.30, 0.02, 0.20), 0.075, 0.18)
	P.barril(Vector3(1.22, 0.02, 0.02), 0.075, 0.18)
	if E.edad == 6:
		_furgoneta(Vector3(-0.02, 0.03, 0.86))
	else:
		_carro(Vector3(-0.12, 0.02, 0.96))
		for q: Vector2 in [Vector2(-1.32, 0.1), Vector2(1.33, 1.1), Vector2(0.3, 1.33), Vector2(1.33, -0.75)]:
			T.mata(Vector3(q.x, 0, q.y), 0.08, Color(0.22, 0.36, 0.11), 42)
	T.andamio(Vector3(-1.2, 0, -0.50), Vector3(0.6, 0, -0.50), Z * 0.18, 0.62)


## Puesto con toldo a dos aguas de rayas: `que` hay sobre el mostrador. `p` es la esquina de atrás a la izquierda.
func _tenderete(p: Vector3, l: float, que: String, neutro := false) -> void:
	var f := 0.44
	var mat := "tela" if neutro else "equipo"
	var franja: Color = LONA[1] if neutro else Piezas.EQUIPO
	for q: Vector2 in [Vector2(0.02, 0.02), Vector2(l - 0.02, 0.02), Vector2(0.02, f), Vector2(l - 0.02, f)]:
		T.viga(p + Vector3(q.x, 0, q.y), p + Vector3(q.x, 0.58, q.y), 0.030, Piezas.TABLA)
	var k := maxi(6, roundi(l / 0.08))
	for i in k:
		var raya := i % 2 == 0
		var x := p + X * (l * (i + 0.5) / k)
		var c: Color = franja if raya else Color(0.84, 0.78, 0.64)
		var m: String = mat if raya else "tela"
		T.viga(x + Vector3(0, 0.74, f * 0.5), x + Vector3(0, 0.59, f + 0.05), 0.014, c, m, l / k)
		T.viga(x + Vector3(0, 0.74, f * 0.5), x + Vector3(0, 0.59, -0.05), 0.014, c, m, l / k)
		E.placa(m, x + Vector3(0, 0.560, f + 0.05), X, Z, l / k, 0.055, 0.012, c)
	T.caja("madera", p + Vector3(0.0, 0.0, f * 0.45), p + Vector3(l, 0.24, f + 0.02), Piezas.TABLA * 0.95) # mostrador
	T.caja("madera", p + Vector3(-0.02, 0.24, f * 0.42), p + Vector3(l + 0.02, 0.265, f + 0.05), Piezas.TABLA * 1.25)
	for i in 4:
		var c := p + Vector3(l * (i + 0.5) / 4.0, 0.265, f * 0.78)
		match que:
			"fruta":
				_monton(c, 0.062, FRUTAS[i])
			"telas":
				T.bloque("tela", Transform3D(Basis(Y, 0.12 * (i - 1.5)), c + Y * 0.035), Vector3(0.115, 0.07, 0.17), TELAS[i], 0.0, 0.012)
				T.bloque("tela", Transform3D(Basis(Y, -0.10 * (i - 1.5)), c + Y * 0.095), Vector3(0.105, 0.05, 0.16), TELAS[(i + 2) % 4], 0.0, 0.012)
			"vasijas":
				P.tinaja(c, 0.050, [Color(0.60, 0.30, 0.16), Color(0.24, 0.40, 0.46), Color(0.70, 0.58, 0.40), Color(0.44, 0.20, 0.12)][i])


func _monton(p: Vector3, r: float, c: Color) -> void:
	for i in 16:
		var a := i * 2.399
		var k := sqrt(i / 16.0)
		T.bola("fruta", Transform3D(Basis(), p + Vector3(cos(a) * r * k, 0.030 * (1.0 - k) + 0.014, sin(a) * r * k)), Vector3.ONE * 0.021, T.tono(c, 0.16), 6)


## Carro de dos ruedas con sacos, apoyado en las varas.
func _carro(p: Vector3) -> void:
	for s: float in [-1.0, 1.0]:
		var c := p + Vector3(0, 0.13, 0.17 * s)
		T.torno("madera", Transform3D(Basis(X, PI / 2), c), [[-0.015, 0.09, 0.09], [-0.018, 0.13, 0.13], [0.018, 0.13, 0.13], [0.015, 0.09, 0.09]], Piezas.TABLA * 0.7, 18)
		for i in 6:
			var a := TAU * i / 6.0
			T.viga(c, c + Vector3(cos(a), sin(a), 0) * 0.115, 0.018, Piezas.TABLA * 1.1)
		T.viga(p + Vector3(0.18, 0.18, 0.10 * s), p + Vector3(0.52, 0.04, 0.10 * s), 0.024, Piezas.TABLA)
	T.caja("madera", p + Vector3(-0.27, 0.17, -0.14), p + Vector3(0.24, 0.20, 0.14), Piezas.TABLA * 1.1)
	for s: float in [-1.0, 1.0]:
		T.caja("madera", p + Vector3(-0.27, 0.20, 0.14 * s - 0.01), p + Vector3(0.24, 0.28, 0.14 * s + 0.01), Piezas.TABLA)
	for q: Vector2 in [Vector2(-0.18, -0.04), Vector2(-0.03, 0.04), Vector2(0.13, -0.03)]:
		E.saco(p + Vector3(q.x, 0.20, q.y), 0.075, SACO)


## Furgoneta de reparto, a lo largo de x y del color del jugador.
func _furgoneta(p: Vector3) -> void:
	T.bloque("equipo", Transform3D(Basis(), p + Vector3(-0.09, 0.20, 0)), Vector3(0.46, 0.27, 0.27), Piezas.EQUIPO, 0.0, 0.018)
	T.bloque("cal", Transform3D(Basis(), p + Vector3(-0.09, 0.22, 0.137)), Vector3(0.34, 0.13, 0.006), Color(0.86, 0.84, 0.78))
	T.bloque("equipo", Transform3D(Basis(), p + Vector3(0.22, 0.145, 0)), Vector3(0.20, 0.16, 0.26), Piezas.EQUIPO, 0.0, 0.020)
	T.bloque("vidrio", Transform3D(Basis(Z, 0.35), p + Vector3(0.205, 0.255, 0)), Vector3(0.13, 0.10, 0.235), Color(0.12, 0.17, 0.21), 0.0, 0.016)
	for x: float in [-0.20, 0.20]:
		for s: float in [-1.0, 1.0]:
			T.torno("cuero", Transform3D(Basis(X, PI / 2), p + Vector3(x, 0.062, 0.125 * s)), [[-0.02, 0.0, 0.0], [-0.02, 0.062, 0.062], [0.02, 0.062, 0.062], [0.02, 0.0, 0.0]], Color(0.05, 0.05, 0.055), 14)
			T.torno("acero", Transform3D(Basis(X, PI / 2), p + Vector3(x, 0.062, 0.125 * s)), [[-0.024, 0.0, 0.0], [-0.024, 0.030, 0.030], [0.024, 0.030, 0.030], [0.024, 0.0, 0.0]], Color(0.70, 0.70, 0.72), 10)
	for s: float in [-1.0, 1.0]:
		T.bloque("luz", Transform3D(Basis(), p + Vector3(0.323, 0.13, 0.085 * s)), Vector3(0.008, 0.035, 0.045), Color(1.0, 0.95, 0.75))


## Mástil con gallardete largo de dos puntas, que ondea con el momento del ciclo.
func _bandera(p: Vector3, alto: float, mat: String, c: Color) -> void:
	T.viga(p, p + Y * alto, 0.032, Piezas.TABLA)
	T.bola("oro", Transform3D(Basis(), p + Y * alto), Vector3.ONE * 0.034, Color(0.80, 0.60, 0.20), 10)
	var antes := p + Y * (alto - 0.13)
	for i in 6:
		var k := (i + 1) / 6.0
		var q := p + Vector3(0.40 * k, alto - 0.13 - 0.05 * k, 0.045 * sin(k * 5.0 - _momento * TAU))
		T.viga(antes, q, 0.012, c * (1.0 - 0.06 * (i % 2)), mat, 0.0)
		var d := (q - antes).normalized()
		var medio := (antes + q) / 2.0
		T.bloque(mat, Transform3D(Basis(d, Y, d.cross(Y).normalized()), medio), Vector3(antes.distance_to(q) * 1.08, 0.19 * (1.0 - 0.45 * k), 0.012), c * (1.0 - 0.06 * (i % 2)))
		antes = q


## Puesto comercial: gran tienda de caravana de lona rayada, un puesto, un pozo y mercancías. Colores propios, de nadie.
func _puesto_comercial() -> void:
	T.parte("cimiento")
	T.cilindro("cal", Vector3.ZERO, 1.28, 1.26, 0.012, Color(0.54, 0.45, 0.30), 28)
	for i in 26:
		var a := TAU * i / 26.0
		T.penasco(Vector3(cos(a) * 1.25, 0.02, sin(a) * 1.25), Vector3(0.075, 0.05, 0.065), T.tono(Color(0.52, 0.50, 0.46), 0.10))
	_tienda(Vector3(-0.40, 0, -0.40), 0.74, 0.52, 1.28)
	T.parte("detalle")
	_tenderete(Vector3(0.44, 0.01, -0.30), 0.62, "telas", true)
	_tenderete(Vector3(-0.92, 0.01, 0.52), 0.62, "fruta", true)
	E.pozo(Vector3(0.34, 0, 0.62))
	for q: Array in [[0.86, 0.36, 0.17], [1.00, 0.52, 0.13], [0.74, 0.54, 0.13], [-0.12, 1.02, 0.16]]:
		E.caja(Vector3(q[0], 0.01, q[1]), q[2])
	E.caja(Vector3(0.87, 0.18, 0.40), 0.12, Color(0.50, 0.36, 0.20))
	for q: Array in [[0.10, 1.00, 0.075], [0.22, 1.08, 0.065], [0.58, -0.62, 0.075], [0.74, -0.70, 0.07]]:
		E.saco(Vector3(q[0], 0.01, q[1]), q[2], SACO)
	P.tinaja(Vector3(-0.98, 0, 0.34), 0.085, Color(0.60, 0.30, 0.16))
	P.tinaja(Vector3(0.42, 0, -0.74), 0.085, Color(0.66, 0.44, 0.26))
	_bandera(Vector3(0.66, 0, -0.86), 1.45, "tela", Color(0.86, 0.62, 0.16))


## Tienda redonda de lona a gajos: pared, techo en punta con vuelo, entrada con cortinas y banderín.
func _tienda(c: Vector3, r: float, pared: float, alto: float) -> void:
	var gajos := 20
	T.parte("muro")
	for i in gajos:
		var a := TAU * (i + 1) / gajos
		var b := TAU * i / gajos
		var u := Vector3(cos(a), 0, sin(a)) * r
		var v := Vector3(cos(b), 0, sin(b)) * r
		var col: Color = LONA[i % 2]
		var m := (a + b) / 2.0
		if absf(angle_difference(m, PI / 4.0)) < 0.30:
			T.cara("vidrio", [c + v * 0.86, c + u * 0.86, c + u * 0.86 + Y * pared, c + v * 0.86 + Y * pared], Color(0.05, 0.035, 0.025), [c + v, c + u, c + u + Y * pared, c + v + Y * pared], 0.1)
			continue
		T.cara("tela", [c + v, c + u, c + u + Y * pared, c + v + Y * pared], col, [c + v, c + u, c + u + Y * pared, c + v + Y * pared], 0.3)
	T.parte("techo")
	var cima := c + Y * alto
	for i in gajos:
		var a := TAU * (i + 1) / gajos
		var b := TAU * i / gajos
		var col: Color = LONA[(i + 1) % 2]
		var antes_u := c + Vector3(cos(a), 0, sin(a)) * r * 1.13 + Y * (pared - 0.06)
		var antes_v := c + Vector3(cos(b), 0, sin(b)) * r * 1.13 + Y * (pared - 0.06)
		var cenefa := [antes_v - Y * 0.07, antes_u - Y * 0.07, antes_u, antes_v]
		T.cara("tela", cenefa, LONA[i % 2] * 1.05, cenefa, 0.3)
		for j in 5: # el techo cae en curva hacia el mástil
			var k := (j + 1) / 5.0
			var rr := r * 1.13 * pow(1.0 - k, 1.35) + 0.03
			var y := lerpf(pared - 0.06, alto, k)
			var nu := c + Vector3(cos(a), 0, sin(a)) * rr + Y * y
			var nv := c + Vector3(cos(b), 0, sin(b)) * rr + Y * y
			var cara := [antes_v, antes_u, nu, nv]
			T.cara("tela", cara, col, cara, 0.3)
			antes_u = nu
			antes_v = nv
	T.parte("detalle")
	T.viga(cima - Y * 0.05, cima + Y * 0.22, 0.026, Piezas.TABLA)
	T.bola("oro", Transform3D(Basis(), cima + Y * 0.02), Vector3(0.05, 0.035, 0.05), Color(0.80, 0.60, 0.20), 12)
	for s: float in [-1.0, 1.0]: # cortinas recogidas y postes de la entrada
		var a := PI / 4.0 + s * 0.33
		var q := c + Vector3(cos(a), 0, sin(a)) * r * 1.02
		T.viga(q, q + Y * pared, 0.032, Piezas.TABLA)
		T.miembro("tela", q + Y * pared, q + Y * pared * 0.45, 0.030, 0.018, LONA[1])
		T.miembro("tela", q + Y * pared * 0.45, q, 0.018, 0.045, LONA[1])
