extends RefCounted
## Templo donde se forman los curanderos: santuario de madera, monasterio, enfermería y hospital. Cada cultura reza a su manera (ermita con
## campanario, iglesia de bulbos, pagoda, santuario con torii, ger de oración, mezquita) y todos tienen huerto de hierbas.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const CAL := Color(0.93, 0.92, 0.88)
const FLORES: Array[Color] = [Color(0.62, 0.40, 0.90), Color(1.0, 0.86, 0.24), Color(0.98, 0.96, 0.92)]
var T: Taller
var P: Piezas
var E: Estilo


func hojas() -> Dictionary:
	var hoja := {"tamano": Vector2i(192, 160), "ancla": Vector2i(96, 112)}
	var r := Estilo.hojas("temple", hoja, 2)
	r["building/temple"] = hoja.merged({"danos": false}) # sin civilización
	r["building/temple_anim"] = hoja.merged({"cuadros": 2})
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave if clave.count("_") > 1 else "building/temple_inglaterra_age2")
	P = E.P
	T.alto_muro = 0.85
	T.alto_techo = 1.7
	E.solar(Vector3(-1.38, 0, -1.36), Vector3(1.38, 0, 1.38))
	if E.edad == 6:
		_hospital()
	elif E.edad == 5:
		_enfermeria()
	else:
		match E.civ:
			"rus": _iglesia_rus()
			"china": _pagoda()
			"japon": _santuario()
			"mongolia": _oracion()
			"otomanos": _mezquita()
			_: _ermita()
	T.parte("detalle")


# --- Piezas ---

## Cruz de la cura, del color del jugador sobre un disco blanco.
func _cruz(c: Vector3, u: Vector3, n: Vector3, r: float) -> void:
	T.parte("detalle")
	T.torno("cal", Transform3D(Basis(u, n, u.cross(n)), c), [[0.0, r, r], [0.022, r, r], [0.023, 0.001, 0.001]], CAL, 24)
	E.placa("equipo", c + n * 0.03, u, n, r * 1.30, r * 0.44, 0.016, Piezas.EQUIPO)
	E.placa("equipo", c + n * 0.03, u, n, r * 0.44, r * 1.30, 0.016, Piezas.EQUIPO)


## Bancales de hierbas que curan, cada uno de una flor.
func _hierbas(a: Vector3, b: Vector3, filas: int) -> void:
	T.parte("detalle")
	for i in filas:
		var z0 := lerpf(a.z, b.z, float(i) / filas)
		var z1 := lerpf(a.z, b.z, (i + 0.78) / filas)
		P.huerto(Vector3(a.x, 0.01, z0), Vector3(b.x, 0.01, z1), maxi(3, int((b.x - a.x) / 0.11)), 2, FLORES[i % FLORES.size()])
		for k in int((b.x - a.x) / 0.085): # flores
			T.bola("tela", Transform3D(Basis(), Vector3(a.x + 0.05 + k * 0.085, 0.085 + 0.02 * (k % 2), lerpf(z0, z1, 0.35 + 0.3 * (k % 2)))), Vector3(0.026, 0.020, 0.026), FLORES[i % FLORES.size()], 6)
		for q: Array in [[Vector3(a.x, 0.02, z0), Vector3(b.x, 0.02, z0)], [Vector3(a.x, 0.02, z1), Vector3(b.x, 0.02, z1)], [Vector3(a.x, 0.02, z0), Vector3(a.x, 0.02, z1)], [Vector3(b.x, 0.02, z0), Vector3(b.x, 0.02, z1)]]:
			T.viga(q[0], q[1], 0.032, Piezas.TABLA * 1.2 if E.edad < 5 else Color(0.62, 0.60, 0.55), "madera" if E.edad < 5 else "piedra")


## Camilla o catre con manta del jugador.
func _camilla(p: Vector3, ang: float) -> void:
	T.parte("detalle")
	var t := Transform3D(Basis(Y, ang), p)
	var c := Piezas.TABLA * 1.3 if E.edad < 5 else Color(0.80, 0.80, 0.80)
	for s: float in [-1.0, 1.0]:
		T.viga(t * Vector3(0.075 * s, 0.10, -0.25), t * Vector3(0.075 * s, 0.10, 0.25), 0.022, c, "madera" if E.edad < 5 else "acero")
		for z: float in [-0.17, 0.17]:
			T.viga(t * Vector3(0.075 * s, 0, z), t * Vector3(0.075 * s, 0.10, z), 0.018, c, "madera" if E.edad < 5 else "acero")
	T.bloque("tela", t * Transform3D(Basis(), Vector3(0, 0.118, 0)), Vector3(0.145, 0.03, 0.40), CAL, 0.0, 0.01)
	T.bloque("equipo", t * Transform3D(Basis(), Vector3(0, 0.128, 0.06)), Vector3(0.155, 0.03, 0.25), Piezas.EQUIPO, 0.0, 0.01)
	T.bloque("tela", t * Transform3D(Basis(), Vector3(0, 0.145, -0.15)), Vector3(0.11, 0.035, 0.08), CAL * 1.03, 0.0, 0.015)


func _campana(c: Vector3, k := 1.0) -> void:
	T.parte("detalle")
	T.torno("oro", Transform3D(Basis(), c - Y * 0.11 * k), [[0.0, 0.070 * k, 0.070 * k], [0.02 * k, 0.058 * k, 0.058 * k], [0.07 * k, 0.040 * k, 0.040 * k], [0.10 * k, 0.026 * k, 0.026 * k], [0.11 * k, 0.001, 0.001]], Estilo.ORO, 14)
	T.bola("acero", Transform3D(Basis(), c - Y * 0.115 * k), Vector3.ONE * 0.016 * k, Estilo.HIERRO, 6)


func _matas(puntos: Array) -> void:
	T.parte("detalle")
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.08, Color(0.22, 0.36, 0.11), 42)


func _gradas(c: Vector3, w: float, n: Vector3, col: Color, k := 3, paso := 0.05) -> void:
	T.parte("cimiento")
	var u := Vector3(n.z, 0, n.x).abs()
	for i in k:
		var q := c + n * 0.075 * (k - i - 0.5)
		T.bloque("piedra", Transform3D(Basis(), q + Y * paso * (i + 0.5)), u * w + n.abs() * 0.078 + Y * paso * (i + 1), T.tono(col, 0.04))


# --- Edades 2 a 4 ---

## Ermita de nave alta con campanario a un lado; desde la edad 3, con claustro y rosetón.
func _ermita() -> void:
	var e := E.edad
	var alto: float = [0.62, 0.82, 0.92][e - 2]
	var a := Vector3(-1.02, 0, -1.22)
	var b := Vector3(-0.10, alto, 0.34)
	var cum := E.pabellon(a, b, Z)
	var cx := (a.x + b.x) / 2.0
	T.parte("detalle")
	E.arco(Vector3(cx, 0.06, 0.35), X, Z, 0.30, 0.52, Color(0.30, 0.17, 0.09), true, "madera")
	for x: float in [-0.07, 0.07]:
		T.viga(Vector3(cx + x, 0.10, 0.372), Vector3(cx + x, 0.46, 0.372), 0.016, Estilo.HIERRO, "acero")
	_gradas(Vector3(cx, 0, 0.35), 0.44, Z, Piezas.PIEDRA[1], 2, 0.035)
	_cruz(Vector3(cx, alto + (0.17 if e == 2 else 0.20), 0.36), X, Z, 0.105 if e == 2 else 0.135)
	for i in (3 if e > 2 else 2): # ventanas altas de la nave
		var z := 0.06 - i * 0.44
		E.arco(Vector3(b.x + 0.012, 0.26, z), -Z, X, 0.13, alto * 0.52, Color(0.16, 0.26, 0.38), true)
		if e > 2: # contrafuertes
			T.parte("muro")
			T.caja("piedra", Vector3(b.x, 0, z - 0.27), Vector3(b.x + 0.12, alto * 0.72, z - 0.17), (E.S.muro_c[0] as Color) * 0.95)
			T.parte("detalle")
	# campanario
	var t := Vector3(0.20, 0, -0.98)
	var h: float = [0.98, 1.28, 1.46][e - 2]
	var l: float = 0.36 if e == 2 else 0.42
	E.torre(t, l, h, "nada")
	T.parte("muro")
	for s: float in [-1.0, 1.0]: # cuerpo de campanas abierto
		for r: float in [-1.0, 1.0]:
			T.viga(t + Vector3(s * (l / 2 - 0.04), h, r * (l / 2 - 0.04)), t + Vector3(s * (l / 2 - 0.04), h + 0.26, r * (l / 2 - 0.04)), 0.07, E.S.muro_c[0] if e > 2 else E.S.marco, "piedra" if e > 2 else "madera")
	T.caja("piedra" if e > 2 else "madera", t + Vector3(-l / 2 - 0.02, h - 0.02, -l / 2 - 0.02), t + Vector3(l / 2 + 0.02, h + 0.025, l / 2 + 0.02), E.S.marco)
	E.piramide(t + Vector3(-l / 2, h + 0.26, -l / 2), t + Vector3(l / 2, h + 0.26, l / 2), [0.34, 0.50, 0.72][e - 2], 0.06, true)
	_campana(t + Y * (h + 0.24), 1.05)
	T.viga(t + Vector3(-l / 2, h + 0.245, 0), t + Vector3(l / 2, h + 0.245, 0), 0.026, E.S.marco)
	E.ventana(t + Vector3(0, h * 0.62, l / 2 + 0.01), X, Z, 0.11, 0.2)
	E.ventana(t + Vector3(l / 2 + 0.01, h * 0.62, 0), -Z, X, 0.11, 0.2)
	if e > 2: # claustro: ala baja con arcos
		E.pabellon(Vector3(0.42, 0, -1.22), Vector3(1.26, 0.48, -0.66), X)
		for i in 4:
			E.arco(Vector3(0.52 + i * 0.205, 0.05, -0.645), X, Z, 0.145, 0.34, Estilo.NEGRO, e == 3)
		E.ventanas(Vector3(1.27, 0.30, -0.74), -Z, X, 0.42, 1)
	else:
		E.ventana(Vector3(b.x + 0.01, 0.3, -0.9), -Z, X)
		P.lena(Vector3(0.84, 0, -1.02), 7, 0.40)
	E.pozo(Vector3(0.24, 0, 0.14))
	_hierbas(Vector3(0.62, 0, -0.34), Vector3(1.24, 0, 0.66), 3)
	_camilla(Vector3(-1.06, 0, 0.86), 0.35)
	_camilla(Vector3(-0.62, 0, 1.04), 0.2)
	P.cerca(Vector3(0.50, 0, 0.84), Vector3(1.30, 0, 0.84), 0.16)
	_matas([Vector2(1.32, 1.18), Vector2(-1.30, 0.44), Vector2(0.20, 1.26), Vector2(0.44, 1.12)])
	T.andamio(Vector3(-1.0, 0, 0.34), Vector3(-0.1, 0, 0.34), Z * 0.2, alto)
	cum += 0.0


## Iglesia de troncos o encalada con cúpulas de bulbo.
func _iglesia_rus() -> void:
	var e := E.edad
	var alto: float = [0.60, 0.74, 0.96][e - 2]
	var oro := Color(0.80, 0.58, 0.16)
	var verde := Color(0.16, 0.40, 0.32)
	var gris := Color(0.44, 0.44, 0.42)
	var mat := "acero" if e > 2 else "madera"
	var muro := CAL if e == 4 else (E.S.muro_c[0] as Color) * 1.15
	E.pabellon(Vector3(-1.10, 0, -1.16), Vector3(-0.02, alto, -0.10), X)
	# cuerpo central más alto con la cúpula grande
	T.parte("muro")
	E.cuerpo(Vector3(-0.86, alto * 0.9, -0.94), Vector3(-0.26, alto + 0.42, -0.34))
	E.piramide(Vector3(-0.86, alto + 0.42, -0.94), Vector3(-0.26, alto + 0.42, -0.34), 0.24, 0.07, e > 2)
	E.cupulin(Vector3(-0.56, alto + 0.52, -0.64), 0.155, 0.24, [gris, verde, oro][e - 2], mat, muro)
	if e > 2:
		for q: Vector2 in [Vector2(-0.98, -0.24), Vector2(-0.14, -0.24), Vector2(-0.14, -1.02)]:
			E.cupulin(Vector3(q.x, alto + 0.16, q.y), 0.082, 0.20, [gris, verde, Color(0.16, 0.30, 0.55)][e - 2], mat, muro)
	# porche a la entrada
	E.nave(Vector3(-0.78, 0.04, -0.10), Vector3(-0.34, 0.40, 0.24), Z)
	T.parte("detalle")
	E.puerta(Vector3(-0.56, 0.05, 0.25), X, Z, 0.24, 0.34)
	_gradas(Vector3(-0.56, 0, 0.25), 0.36, Z, Piezas.PIEDRA[1], 2, 0.03)
	E.ventanas(Vector3(-0.01, 0.36, -0.22), -Z, X, 0.84, 3, 0.13, 0.24)
	E.ventana(Vector3(-0.94, 0.36, -0.09), X, Z, 0.13, 0.24)
	E.ventana(Vector3(-0.18, 0.36, -0.09), X, Z, 0.13, 0.24)
	# campanario exento
	var t := Vector3(0.62, 0, -0.92)
	var h: float = [0.84, 1.05, 1.22][e - 2]
	E.torre(t, 0.40, h, "nada")
	T.parte("muro")
	for s: float in [-1.0, 1.0]:
		for r: float in [-1.0, 1.0]:
			T.viga(t + Vector3(s * 0.15, h, r * 0.15), t + Vector3(s * 0.15, h + 0.24, r * 0.15), 0.06, muro if e == 4 else E.S.marco, "cal" if e == 4 else "madera")
	E.piramide(t + Vector3(-0.20, h + 0.24, -0.20), t + Vector3(0.20, h + 0.24, 0.20), 0.40, 0.07, e > 2)
	_campana(t + Y * (h + 0.22))
	E.cupulin(t + Y * (h + 0.54), 0.062, 0.07, [gris, verde, oro][e - 2], mat, muro)
	E.ventana(t + Vector3(0, h * 0.46, 0.21), X, Z, 0.11, 0.2)
	E.ventana(t + Vector3(0.21, h * 0.6, 0), -Z, X, 0.11, 0.2)
	_cruz(t + Vector3(0, h * 0.86 - 0.02, 0.225), X, Z, 0.115)
	_hierbas(Vector3(0.50, 0, -0.30), Vector3(1.20, 0, 0.62), 3)
	_camilla(Vector3(-1.08, 0, 0.66), 0.3)
	_camilla(Vector3(-0.72, 0, 0.92), 0.2)
	E.pozo(Vector3(0.10, 0, 0.66))
	P.lena(Vector3(1.10, 0, -0.96), 9, 0.40)
	P.cerca(Vector3(0.30, 0, 1.16), Vector3(1.28, 0, 1.16), 0.18)
	_matas([Vector2(-1.30, 0.20), Vector2(1.32, 0.84), Vector2(-0.10, 1.26)])
	T.andamio(Vector3(-1.1, 0, -0.10), Vector3(0.0, 0, -0.10), Z * 0.2, alto)


## Sala de culto sobre terraza y pagoda de varios pisos.
func _pagoda() -> void:
	var e := E.edad
	var piedra := Color(0.66, 0.63, 0.57)
	T.parte("cimiento")
	T.aparejo("piedra", Vector3(-1.28, 0, -0.14), X, Z, 1.36, 0.14, 0.07, 0.2, [piedra, piedra * 0.9])
	T.caja("piedra", Vector3(-1.28, 0, -1.28), Vector3(0.08, 0.14, -0.14), piedra)
	E.nave(Vector3(-1.10, 0.14, -1.10), Vector3(-0.10, 0.66, -0.38), X)
	E.galeria(Vector3(-1.10, 0.14, -0.38), X, Z, 1.0, 0.50, 3, 0.15)
	T.parte("detalle")
	E.puerta(Vector3(-0.60, 0.15, -0.37), X, Z, 0.30, 0.38)
	E.ventana(Vector3(-0.94, 0.40, -0.37), X, Z, 0.17, 0.2)
	E.ventana(Vector3(-0.26, 0.40, -0.37), X, Z, 0.17, 0.2)
	_gradas(Vector3(-0.60, 0, -0.13), 0.42, Z, piedra, 3, 0.045)
	# pagoda: pisos que menguan, cada uno con su alero
	var c := Vector3(0.66, 0, -0.66)
	var pisos: int = [2, 3, 4][e - 2]
	T.parte("cimiento")
	T.caja("piedra", c - Vector3(0.50, 0, 0.50), c + Vector3(0.50, 0.10, 0.50), piedra)
	_pisos(c + Y * 0.10, pisos, 0.68, 0.42)
	_cruz(c + Vector3(0, 0.10 + 0.42 * 1.62, 0.275), X, Z, 0.085)
	# pebetero y farolillos
	var q := Vector3(-0.60, 0, 0.48)
	T.cilindro("oro", q, 0.06, 0.05, 0.10, Color(0.34, 0.26, 0.14), 10)
	T.torno("oro", Transform3D(Basis(), q + Y * 0.10), [[0.0, 0.05, 0.05], [0.04, 0.12, 0.12], [0.11, 0.13, 0.13], [0.115, 0.11, 0.11], [0.08, 0.001, 0.001]], Color(0.46, 0.34, 0.16), 16)
	P.humo(q + Y * 0.26, 0.05)
	for s: float in [-1.0, 1.0]:
		E.farol(Vector3(-0.60 + 0.36 * s, 0.52, -0.16))
	_hierbas(Vector3(0.24, 0, 0.16), Vector3(1.22, 0, 0.98), 3)
	_camilla(Vector3(-1.14, 0, 0.44), 0.1)
	_camilla(Vector3(-1.10, 0, 1.00), 0.1)
	E.arbol(Vector3(0.14, 0, -0.02), 0.5, Color(0.34, 0.44, 0.16))
	_matas([Vector2(1.32, 1.20), Vector2(0.10, 1.30), Vector2(-1.32, 0.1)])
	T.andamio(Vector3(-1.1, 0, -0.14), Vector3(0.0, 0, -0.14), Z * 0.2, 0.7)


## `n` pisos cuadrados desde `c`, cada uno más pequeño y con su tejado curvo; remate de anillos dorados.
func _pisos(c: Vector3, n: int, lado: float, h: float) -> void:
	var y := 0.0
	for i in n:
		var m := lado / 2.0 * (1.0 - 0.17 * i)
		var hh := h * (1.0 - 0.10 * i)
		var ultimo := i == n - 1
		T.parte("muro")
		T.caja("cal" if E.civ != "china" else "madera", c + Vector3(-m + 0.03, y, -m + 0.03), c + Vector3(m - 0.03, y + hh, m - 0.03), E.S.muro_c[0])
		for s: float in [-1.0, 0.0, 1.0]:
			T.viga(c + Vector3(s * (m - 0.03), y, m - 0.02), c + Vector3(s * (m - 0.03), y + hh, m - 0.02), 0.042, E.S.marco)
			T.viga(c + Vector3(m - 0.02, y, s * (m - 0.03)), c + Vector3(m - 0.02, y + hh, s * (m - 0.03)), 0.042, E.S.marco)
		T.parte("detalle")
		for s: float in [-0.5, 0.5]:
			if i == 1: # aquí va la cruz
				continue
			E.placa("vidrio", c + Vector3(s * (m - 0.03), y + hh * 0.5, m - 0.02), X, Z, m * 0.55, hh * 0.46, 0.02, E.S.get("papel", Color(0.20, 0.13, 0.08)))
		for s: float in [-0.5, 0.5]:
			E.placa("vidrio", c + Vector3(m - 0.02, y + hh * 0.5, s * (m - 0.03)), -Z, X, m * 0.55, hh * 0.46, 0.02, E.S.get("papel", Color(0.20, 0.13, 0.08)))
		var al := 0.30 if ultimo else 0.15
		var a := c + Vector3(-m, y + hh, -m)
		var b := c + Vector3(m, y + hh, m)
		T.parte("techo")
		E.curva(a, b, al, 0.15, 0.20, 0.07)
		E.piramide(a, b, al * (1.0 if ultimo else 1.9), 0.15, false)
		E.recta()
		y += hh + (al if ultimo else al * 0.62)
	T.parte("detalle")
	T.viga(c + Y * (y - 0.04), c + Y * (y + 0.34), 0.018, Estilo.ORO, "oro")
	for i in 4:
		T.cilindro("oro", c + Y * (y + 0.04 + i * 0.06), 0.045 - i * 0.008, 0.045 - i * 0.008, 0.016, Estilo.ORO, 12)
	T.bola("oro", Transform3D(Basis(), c + Y * (y + 0.34)), Vector3.ONE * 0.026, Estilo.ORO, 8)


## Santuario japonés: torii, sala elevada y, desde la edad 3, pagoda.
func _santuario() -> void:
	var e := E.edad
	var rojo := Color(0.72, 0.20, 0.09) if e > 2 else Color(0.48, 0.32, 0.18)
	var piedra := Color(0.60, 0.59, 0.55)
	# sala sobre pilotes
	T.parte("cimiento")
	for i in 5:
		for j in 4:
			T.viga(Vector3(-1.10 + i * 0.25, 0, -1.14 + j * 0.26), Vector3(-1.10 + i * 0.25, 0.16, -1.14 + j * 0.26), 0.05, E.S.marco)
	T.caja("madera", Vector3(-1.24, 0.15, -1.26), Vector3(0.04, 0.19, -0.16), Color(0.52, 0.37, 0.22))
	E.nave(Vector3(-1.08, 0.19, -1.12), Vector3(-0.12, 0.66, -0.40), X)
	T.parte("detalle")
	E.puerta(Vector3(-0.60, 0.19, -0.39), X, Z, 0.34, 0.36)
	E.ventana(Vector3(-0.94, 0.42, -0.39), X, Z, 0.17, 0.2)
	E.ventana(Vector3(-0.26, 0.42, -0.39), X, Z, 0.17, 0.2)
	for i in 9: # barandilla
		T.viga(Vector3(-1.22 + i * 0.155, 0.19, -0.18), Vector3(-1.22 + i * 0.155, 0.28, -0.18), 0.016, rojo)
	T.viga(Vector3(-1.24, 0.285, -0.18), Vector3(-0.80, 0.285, -0.18), 0.022, rojo)
	T.viga(Vector3(-0.40, 0.285, -0.18), Vector3(0.04, 0.285, -0.18), 0.022, rojo)
	_gradas(Vector3(-0.60, 0, -0.16), 0.36, Z, Color(0.52, 0.37, 0.22), 3, 0.055)
	T.viga(Vector3(-0.86, 0.62, -0.24), Vector3(-0.34, 0.62, -0.24), 0.045, Color(0.82, 0.74, 0.52), "paja") # cuerda de paja
	for i in 4:
		E.placa("tela", Vector3(-0.78 + i * 0.12, 0.55, -0.235), X, Z, 0.045, 0.09, 0.006, CAL)
	# torii delante
	var g := Vector3(-0.60, 0, 0.72)
	for s: float in [-1.0, 1.0]:
		T.cilindro("piedra", g + X * 0.34 * s, 0.065, 0.055, 0.05, piedra, 10)
		T.miembro("madera", g + X * 0.34 * s, g + X * 0.29 * s + Y * 0.72, 0.040, 0.034, rojo)
	T.viga(g + Vector3(-0.42, 0.56, 0), g + Vector3(0.42, 0.56, 0), 0.050, rojo)
	T.viga(g + Vector3(-0.50, 0.74, 0), g + Vector3(0.50, 0.74, 0), 0.066, rojo)
	T.viga(g + Vector3(-0.54, 0.79, 0), g + Vector3(0.54, 0.79, 0), 0.040, Estilo.NEGRO * 2.0)
	_cruz(g + Vector3(0, 0.655, 0.02), X, Z, 0.070)
	for i in 4: # camino de losas
		T.caja("piedra", Vector3(-0.72, 0, 0.16 + i * 0.27), Vector3(-0.48, 0.018, 0.38 + i * 0.27), T.tono(piedra, 0.06))
	if e > 2:
		T.parte("cimiento")
		T.caja("piedra", Vector3(0.20, 0, -1.16), Vector3(1.20, 0.08, -0.16), piedra)
		_pisos(Vector3(0.70, 0.08, -0.66), e, 0.66, 0.40)
	else: # campana bajo un tejadillo
		var q := Vector3(0.70, 0, -0.76)
		T.parte("muro")
		for s: float in [-1.0, 1.0]:
			for r: float in [-1.0, 1.0]:
				T.viga(q + Vector3(0.26 * s, 0, 0.22 * r), q + Vector3(0.21 * s, 0.80, 0.18 * r), 0.05, E.S.marco)
		E.tejado(q + Vector3(-0.26, 0.80, -0.22), q + Vector3(0.26, 0.80, 0.22), X, 0.26, 0.06, 0.06)
		T.viga(q + Vector3(-0.22, 0.70, 0), q + Vector3(0.22, 0.70, 0), 0.04, E.S.marco)
		_campana(q + Y * 0.66, 2.4)
	for s: float in [-1.0, 1.0]: # linternas de piedra
		var q := Vector3(-0.60 + 0.52 * s, 0, 0.30)
		T.cilindro("piedra", q, 0.045, 0.030, 0.16, piedra, 8)
		T.caja("piedra", q + Vector3(-0.045, 0.16, -0.045), q + Vector3(0.045, 0.25, 0.045), piedra)
		T.bloque("luz", Transform3D(Basis(), q + Y * 0.205), Vector3(0.094, 0.045, 0.045), Color(1.0, 0.80, 0.42))
		T.cilindro("piedra", q + Y * 0.25, 0.085, 0.012, 0.06, piedra * 0.9, 6)
	_hierbas(Vector3(0.22, 0, 0.14), Vector3(1.20, 0, 0.90), 3)
	_camilla(Vector3(-1.18, 0, 0.66), 0.0)
	E.arbol(Vector3(-1.16, 0, 0.12), 0.50, Color(0.86, 0.50, 0.58))
	_matas([Vector2(0.10, 1.26), Vector2(1.32, 0.0), Vector2(-1.32, 1.24)])
	T.andamio(Vector3(-1.1, 0, -0.16), Vector3(0.0, 0, -0.16), Z * 0.2, 0.7)


## Mongoles: ger de oración con banderolas; en la edad 4, templo de madera con estupas.
func _oracion() -> void:
	var e := E.edad
	var azul: Array = [Color(0.16, 0.36, 0.66), Color(0.92, 0.90, 0.84), Color(0.74, 0.18, 0.12), Color(0.18, 0.46, 0.24), Color(0.86, 0.66, 0.16)]
	var lana := Color(0.66, 0.59, 0.48) if e == 2 else Color(0.90, 0.87, 0.80)
	if e < 4:
		E.ger(Vector3(-0.52, 0, -0.52), 0.72 if e == 2 else 0.76, PI / 4, true, lana)
		if e == 3: # segundo cuerpo: linterna dorada sobre el fieltro
			E.cupulin(Vector3(-0.52, 0.86, -0.52), 0.17, 0.14, Estilo.ORO, "oro", Color(0.70, 0.26, 0.11), 1.0)
		E.ger(Vector3(0.84, 0, -0.90), 0.42, PI / 3, false, lana * 0.95)
	else:
		T.parte("cimiento")
		T.caja("piedra", Vector3(-1.26, 0, -1.26), Vector3(0.22, 0.14, 0.02), Color(0.66, 0.63, 0.57))
		E.nave(Vector3(-1.06, 0.14, -1.10), Vector3(0.04, 0.62, -0.24), X)
		T.parte("muro")
		E.cuerpo(Vector3(-0.78, 0.84, -0.90), Vector3(-0.24, 1.16, -0.44))
		E.nave(Vector3(-0.80, 0.90, -0.92), Vector3(-0.22, 1.18, -0.42), X)
		E.galeria(Vector3(-1.06, 0.14, -0.24), X, Z, 1.10, 0.46, 3, 0.15)
		T.parte("detalle")
		E.puerta(Vector3(-0.51, 0.15, -0.23), X, Z, 0.30, 0.36)
		_gradas(Vector3(-0.51, 0, 0.03), 0.40, Z, Color(0.66, 0.63, 0.57), 3, 0.045)
		_cruz(Vector3(-0.51, 1.02, -0.41), X, Z, 0.085)
		_estupa(Vector3(0.84, 0, -0.92), 1.25)
	if e < 4:
		var n := Vector3(0.7071, 0, 0.7071)
		var c := Vector3(-0.52, 0, -0.52)
		_cruz(c + n * (0.80 if e == 3 else 0.755) + Y * (0.575 if e == 3 else 0.545), Vector3(n.z, 0, -n.x), n, 0.095)
	# montón de piedras con mástil y banderolas
	var o := Vector3(0.66, 0, 0.16) if e < 4 else Vector3(0.84, 0, 0.0)
	T.parte("detalle")
	for i in 60:
		var k := i / 60.0
		var a := i * 2.4
		T.penasco(o + Vector3(cos(a) * 0.20 * (1.0 - k), 0.02 + k * 0.20, sin(a) * 0.20 * (1.0 - k)), Vector3.ONE * 0.045, T.tono(Color(0.52, 0.50, 0.46), 0.12))
	T.viga(o, o + Y * 1.05, 0.028, E.S.marco)
	T.bola("oro", Transform3D(Basis(), o + Y * 1.06), Vector3.ONE * 0.032, Estilo.ORO, 8)
	for q: Vector3 in [Vector3(1.26, 0.06, 0.96), Vector3(0.02, 0.06, 0.92), Vector3(1.30, 0.06, -0.38)]:
		var de := o + Y * 0.98
		for i in 12:
			var k := (i + 0.5) / 12.0
			var p := de.lerp(q, k) - Y * 0.10 * sin(k * PI)
			if i % 2 == 0:
				T.viga(de.lerp(q, i / 12.0) - Y * 0.10 * sin(i / 12.0 * PI), de.lerp(q, (i + 2) / 12.0) - Y * 0.10 * sin((i + 2) / 12.0 * PI), 0.007, CAL * 0.8, "tela")
			E.placa("tela", p - Y * 0.045, (q - de).slide(Y).normalized(), Vector3(0.7071, 0, 0.7071), 0.060, 0.075, 0.005, azul[i % 5])
	_hierbas(Vector3(-0.30, 0, 0.62), Vector3(0.50, 0, 1.22), 2)
	_camilla(Vector3(-1.10, 0, 0.56), 0.25)
	_camilla(Vector3(-0.72, 0, 0.96), 0.15)
	_matas([Vector2(1.32, 1.24), Vector2(-1.30, 0.1), Vector2(0.96, 0.66)])
	T.andamio(Vector3(-1.0, 0, 0.02), Vector3(0.0, 0, 0.02), Z * 0.2, 0.6)


func _estupa(p: Vector3, k: float) -> void:
	T.parte("muro")
	for i in 3:
		var m := (0.26 - 0.05 * i) * k
		T.caja("cal", p + Vector3(-m, 0.07 * i * k, -m), p + Vector3(m, 0.07 * (i + 1) * k, m), CAL)
	T.torno("cal", Transform3D(Basis(), p + Y * 0.21 * k), [[0.0, 0.12 * k, 0.12 * k], [0.14 * k, 0.17 * k, 0.17 * k], [0.22 * k, 0.13 * k, 0.13 * k], [0.26 * k, 0.05 * k, 0.05 * k]], CAL, 18)
	T.parte("detalle")
	T.cilindro("oro", p + Y * 0.46 * k, 0.05 * k, 0.012 * k, 0.26 * k, Estilo.ORO, 12)
	T.bola("oro", Transform3D(Basis(), p + Y * 0.74 * k), Vector3.ONE * 0.03 * k, Estilo.ORO, 8)


## Mezquita de cúpula con alminar, pórtico y fuente.
func _mezquita() -> void:
	var e := E.edad
	var col: Color = [E.S.muro_c[0], E.S.muro_c[0], CAL][e - 2]
	var cup: Color = [Color(0.78, 0.62, 0.44), Color(0.10, 0.42, 0.46), Color(0.40, 0.45, 0.50)][e - 2]
	var mat := "cal" if e == 2 else ("teja" if e == 3 else "acero")
	var alto: float = [0.58, 0.66, 0.72][e - 2]
	E.S.forma = "azotea"
	E.zocalo(Vector3(-1.10, 0, -1.20), Vector3(0.10, alto, 0.0), 0.10)
	T.parte("muro")
	E.cuerpo(Vector3(-1.10, 0.0, -1.20), Vector3(0.10, alto, 0.0))
	E.cubierta(Vector3(-1.10, alto, -1.20), Vector3(0.10, alto, 0.0), X, 0.1)
	var c := Vector3(-0.50, alto, -0.60)
	T.parte("muro")
	T.cilindro("cal", c, 0.47, 0.45, 0.18, col, 24, true)
	T.parte("detalle")
	for i in 14:
		var d := Vector3(cos(TAU * i / 14), 0, sin(TAU * i / 14))
		if d.x + d.z > -0.2:
			E.placa("vidrio", c + d * 0.46 + Y * 0.10, Vector3(d.z, 0, -d.x), d, 0.075, 0.11, 0.012, Estilo.NEGRO)
	E.domo(c + Y * 0.18, 0.45, 0.44 if e > 2 else 0.38, cup, mat, 1.0, 12 if e == 4 else 0)
	if e > 2:
		for q: Vector2 in [Vector2(-0.96, -0.12), Vector2(-0.04, -0.12), Vector2(-0.04, -1.06)]:
			T.cilindro("cal", Vector3(q.x, alto, q.y), 0.13, 0.13, 0.07, col, 16)
			E.domo(Vector3(q.x, alto + 0.07, q.y), 0.13, 0.13, cup, mat)
	# pórtico de arcos con cupulitas
	if e > 2:
		T.parte("muro")
		for i in 4:
			T.cilindro("piedra", Vector3(-1.08 + i * 0.387, 0, 0.26), 0.036, 0.032, 0.40, CAL * 0.95, 10)
		T.caja("cal", Vector3(-1.13, 0.40, -0.02), Vector3(0.13, 0.47, 0.31), col)
		for i in 3:
			E.domo(Vector3(-0.887 + i * 0.387, 0.47, 0.14), 0.14, 0.13, cup, mat, 1.0, 0, false)
	T.parte("detalle")
	E.puerta(Vector3(-0.50, 0.03, 0.01), X, Z, 0.30, 0.42)
	_cruz(Vector3(-0.50, alto - 0.10, 0.012) if e == 2 else Vector3(-0.50, alto + 0.02, 0.05), X, Z, 0.09 if e == 2 else 0.10)
	for i in 3:
		E.arco(Vector3(0.112, 0.18, -0.20 - i * 0.38), -Z, X, 0.15, 0.32, Color(0.12, 0.30, 0.36), true)
	E.minarete(Vector3(0.46, 0, -1.04), 0.085 if e > 2 else 0.11, [0.95, 1.55, 1.85][e - 2], 1 if e < 4 else 2, col, cup * 0.9)
	# fuente de abluciones
	var f := Vector3(0.66, 0, -0.34)
	T.cilindro("piedra", f, 0.24, 0.24, 0.10, CAL * 0.86, 8)
	T.cilindro("vidrio", f + Y * 0.10, 0.20, 0.20, 0.004, Color(0.16, 0.42, 0.50), 16)
	T.cilindro("piedra", f, 0.04, 0.03, 0.22, CAL * 0.9, 8)
	T.bola("piedra", Transform3D(Basis(), f + Y * 0.23), Vector3(0.07, 0.03, 0.07), CAL * 0.9, 10)
	_hierbas(Vector3(0.34, 0, 0.18), Vector3(1.20, 0, 0.94), 3)
	_camilla(Vector3(-1.10, 0, 0.74), 0.2)
	_camilla(Vector3(-0.72, 0, 1.00), 0.1)
	E.cipres(Vector3(1.18, 0, -0.96), 0.8)
	E.cipres(Vector3(1.20, 0, -0.34), 0.62)
	_matas([Vector2(0.12, 1.26), Vector2(1.30, 1.20), Vector2(-1.32, 0.3)])
	T.andamio(Vector3(-1.1, 0, 0.0), Vector3(0.1, 0, 0.0), Z * 0.2, alto)


# --- Edades 5 y 6 ---

## Enfermería: pabellón largo de dos plantas con entrada central, tienda de campaña y camas al sol. El remate es de cada cultura.
func _enfermeria() -> void:
	T.alto_muro = 1.0
	var b := Vector3(1.18, 0.98, -0.46)
	E.pabellon(Vector3(-1.24, 0, -1.22), b, X)
	# cuerpo de la entrada, adelantado
	E.pabellon(Vector3(-0.36, 0, -0.60), Vector3(0.36, 1.06, -0.20), Z)
	T.parte("detalle")
	E.puerta(Vector3(0, 0.07, -0.19), X, Z, 0.30, 0.44)
	_gradas(Vector3(0, 0, -0.19), 0.48, Z, Color(0.66, 0.64, 0.58), 3, 0.035)
	_cruz(Vector3(0, 0.82, -0.185), X, Z, 0.16)
	for s: float in [-1.0, 1.0]:
		for y: float in [0.34, 0.76]:
			for i in 3:
				E.ventana(Vector3((0.50 + i * 0.27) * s - 0.03, y, b.z + 0.012), X, Z, 0.14, 0.23)
	for y: float in [0.34, 0.76]:
		E.ventanas(Vector3(b.x + 0.012, y, b.z - 0.06), -Z, X, 0.64, 2, 0.14, 0.23)
	match E.civ:
		"rus":
			E.cupulin(Vector3(0, 1.40, -0.42), 0.13, 0.22, Color(0.16, 0.36, 0.60), "acero", CAL)
		"otomanos":
			E.domo(Vector3(0, 1.16, -0.42), 0.26, 0.26, Color(0.36, 0.44, 0.48))
			E.minarete(Vector3(1.20, 0, -0.24), 0.07, 1.45, 1, CAL, Color(0.34, 0.40, 0.46))
		"mongolia":
			_estupa(Vector3(1.10, 0, -0.12), 0.9)
		"china", "japon":
			T.parte("techo")
			E.curva(Vector3(-0.28, 1.50, -0.70), Vector3(0.28, 1.50, -0.14), 0.22, 0.10, 0.2, 0.06)
			E.piramide(Vector3(-0.28, 1.50, -0.70), Vector3(0.28, 1.50, -0.14), 0.24, 0.12)
			E.recta()
			T.parte("muro")
			for s: float in [-1.0, 1.0]:
				for r: float in [-1.0, 1.0]:
					T.viga(Vector3(0.20 * s, 1.12, -0.42 + 0.20 * r), Vector3(0.20 * s, 1.50, -0.42 + 0.20 * r), 0.045, E.S.get("friso", E.S.marco))
			_campana(Vector3(0, 1.48, -0.42), 1.4)
		_:
			E.torre(Vector3(0, 1.10, -0.46), 0.26, 0.34, "chapitel", 0.34)
			E.reloj(Vector3(0, 1.32, -0.325), X, Z, 0.085)
	E.chimenea(Vector3(-0.96, 1.16, -0.96), 0.36, 0.15)
	# tienda de campaña
	_tienda(Vector3(-0.86, 0, 0.56))
	_camilla(Vector3(-0.26, 0, 0.62), 0.0)
	_camilla(Vector3(0.06, 0, 0.66), 0.0)
	_hierbas(Vector3(0.44, 0, 0.16), Vector3(1.22, 0, 0.84), 3)
	E.farola(Vector3(0.34, 0, 1.12))
	E.caja(Vector3(-0.40, 0, 1.16))
	E.caja(Vector3(-0.24, 0, 1.20), 0.11, CAL * 0.8)
	_matas([Vector2(1.32, 1.10), Vector2(-1.32, -0.2), Vector2(0.9, 1.26), Vector2(0.60, -0.28), Vector2(-0.60, -0.28)])
	T.andamio(Vector3(-1.2, 0, -0.46), Vector3(1.2, 0, -0.46), Z * 0.2, 0.9)


## Tienda blanca con la cruz en la lona y una franja del jugador.
func _tienda(p: Vector3) -> void:
	T.parte("detalle")
	var w := 0.34
	var l := 0.44
	var h0 := 0.22
	var h := 0.52
	for s: float in [-1.0, 1.0]:
		var d := Vector3(w * s, h0 - h, 0)
		T.bloque("tela", Transform3D(Basis(d.normalized(), Vector3(-d.y * s, absf(d.x), 0).normalized() * Vector3(s, 1, 1) if s > 0 else Vector3(d.y, absf(d.x), 0).normalized(), Z), p + Vector3(w * s / 2, (h0 + h) / 2, 0)), Vector3(d.length() + 0.05, 0.016, l * 2 + 0.06), CAL)
		T.caja("tela", p + Vector3(w * s - 0.008, 0, -l), p + Vector3(w * s + 0.008, h0, l), CAL * 0.94)
		T.caja("equipo", p + Vector3(w * s - 0.012, h0 - 0.05, -l), p + Vector3(w * s + 0.012, h0, l), Piezas.EQUIPO)
	T.caja("tela", p + Vector3(-w, 0, l - 0.016), p + Vector3(w, h0, l), CAL * 0.97)
	for i in 9: # hastial de lona
		var k := i / 9.0
		T.caja("tela", p + Vector3(-w * (1.0 - k), h0 + (h - h0) * k, l - 0.016), p + Vector3(w * (1.0 - k), h0 + (h - h0) * (i + 1) / 9.0, l), CAL * 0.97)
	E.placa("vidrio", p + Vector3(0, 0.15, l + 0.004), X, Z, 0.17, 0.30, 0.01, Color(0.16, 0.14, 0.12))
	_cruz(p + Vector3(0, 0.385, l + 0.004), X, Z, 0.062)
	for s: float in [-1.0, 1.0]:
		T.viga(p + Vector3(w * s, h0, l), p + Vector3((w + 0.14) * s, 0, l + 0.10), 0.008, CAL * 0.7, "tela")


## Hospital: torre de habitaciones con helipuerto, ala de urgencias con marquesina y ambulancia.
func _hospital() -> void:
	T.alto_muro = 1.5
	T.alto_techo = 2.0
	var a := Vector3(-1.22, 0.03, -1.24)
	var b := Vector3(0.20, 1.62, -0.30)
	T.parte("muro")
	E.cuerpo(a, b)
	E.azotea(Vector3(a.x, b.y, a.z), b)
	T.parte("detalle")
	for i in 5: # franjas de ventanas por planta
		var y := 0.34 + i * 0.28
		if i > 0:
			P.cristal(Vector3(-0.66, y, b.z + 0.012), X, Z, 0.94, 0.15, 6)
			P.cristal(Vector3(b.x + 0.012, y, -0.77), -Z, X, 0.80, 0.15, 5)
		T.caja("equipo" if i == 4 else "cal", Vector3(a.x - 0.01, y + 0.105, b.z), Vector3(b.x + 0.03, y + 0.135, b.z + 0.03), Piezas.EQUIPO if i == 4 else E.S.marco)
		T.caja("equipo" if i == 4 else "cal", Vector3(b.x, y + 0.105, a.z), Vector3(b.x + 0.03, y + 0.135, b.z + 0.03), Piezas.EQUIPO if i == 4 else E.S.marco)
	# pilar con la cruz luminosa
	T.parte("muro")
	T.caja("cal", Vector3(-0.14, 0.03, -0.32), Vector3(0.24, 1.90, -0.22), CAL)
	_cruz(Vector3(0.05, 1.62, -0.215), X, Z, 0.17)
	# helipuerto
	T.parte("techo")
	var h := Vector3(-0.62, b.y + 0.10, -0.78)
	T.cilindro("acero", h - Y * 0.08, 0.10, 0.10, 0.08, Color(0.5, 0.5, 0.5), 10)
	T.cilindro("cal", h, 0.43, 0.43, 0.035, Color(0.30, 0.31, 0.33), 28)
	T.parte("detalle")
	P.aro(h + Y * 0.04, 0.37, 0.022, Color(0.94, 0.80, 0.20), "cal")
	for s: float in [-1.0, 1.0]:
		T.caja("cal", h + Vector3(0.12 * s - 0.022, 0.036, -0.15), h + Vector3(0.12 * s + 0.022, 0.042, 0.15), CAL)
	T.caja("cal", h + Vector3(-0.12, 0.036, -0.022), h + Vector3(0.12, 0.042, 0.022), CAL)
	# urgencias
	T.parte("muro")
	E.cuerpo(Vector3(0.20, 0.03, -1.16), Vector3(1.24, 0.62, -0.20))
	E.azotea(Vector3(0.20, 0.62, -1.16), Vector3(1.24, 0.62, -0.20))
	T.parte("detalle")
	P.cristal(Vector3(0.94, 0.30, -0.188), X, Z, 0.42, 0.40, 4)
	E.ventanas(Vector3(1.25, 0.36, -0.26), -Z, X, 0.86, 3)
	E.puerta(Vector3(0.50, 0.03, -0.188), X, Z, 0.30, 0.40)
	T.caja("equipo", Vector3(0.26, 0.50, -0.20), Vector3(1.20, 0.56, 0.12), Piezas.EQUIPO)
	for x: float in [0.30, 1.16]:
		T.viga(Vector3(x, 0.03, 0.08), Vector3(x, 0.50, 0.08), 0.025, Color(0.82, 0.82, 0.82), "acero")
	for i in 2:
		T.caja("acero", Vector3(0.46 + i * 0.34, 0.63, -0.90), Vector3(0.66 + i * 0.34, 0.74, -0.68), Color(0.66, 0.67, 0.68))
	P.cristal(Vector3(-0.66, 0.26, b.z + 0.012), X, Z, 0.86, 0.34, 5)
	match E.civ:
		"otomanos":
			E.domo(Vector3(0.94, 0.66, -0.82), 0.20, 0.20, Color(0.12, 0.42, 0.44))
		"rus":
			E.cupulin(Vector3(0.94, 0.64, -0.84), 0.12, 0.14, Estilo.ORO, "oro", CAL)
	_ambulancia(Vector3(0.64, 0.03, 0.66))
	# jardín con bancos
	T.caja("hoja", Vector3(-1.26, 0.03, 0.12), Vector3(-0.10, 0.042, 1.24), Color(0.30, 0.44, 0.15))
	_hierbas(Vector3(-1.16, 0.03, 0.30), Vector3(-0.70, 0.03, 0.96), 3)
	E.arbol(Vector3(-0.36, 0.03, 0.40), 0.5)
	E.arbol(Vector3(-0.30, 0.03, 1.02), 0.44)
	_camilla(Vector3(0.10, 0.03, 0.30), 0.0)
	E.farola(Vector3(0.10, 0.03, 1.18))
	for i in 5: # plazas de urgencias
		T.caja("cal", Vector3(0.28 + i * 0.22, 0.032, 1.10), Vector3(0.31 + i * 0.22, 0.036, 1.32), CAL)
	T.andamio(Vector3(-1.2, 0, -0.30), Vector3(0.2, 0, -0.30), Z * 0.2, 1.3)


func _ambulancia(p: Vector3) -> void:
	T.parte("detalle")
	T.tamano(p, 1.3)
	var w := 0.13
	T.bloque("cal", Transform3D(Basis(), p + Vector3(0, 0.185, -0.07)), Vector3(w * 2, 0.25, 0.42), CAL, 0.0, 0.02)
	T.bloque("cal", Transform3D(Basis(), p + Vector3(0, 0.125, 0.22)), Vector3(w * 2, 0.13, 0.18), CAL, 0.0, 0.02)
	T.bloque("vidrio", Transform3D(Basis(X, -0.5), p + Vector3(0, 0.222, 0.155)), Vector3(w * 1.8, 0.11, 0.05), Color(0.12, 0.17, 0.21), 0.0, 0.01)
	T.bloque("equipo", Transform3D(Basis(), p + Vector3(0, 0.15, -0.03)), Vector3(w * 2 + 0.012, 0.045, 0.52), Piezas.EQUIPO)
	for s: float in [-1.0, 1.0]:
		for z: float in [-0.18, 0.19]:
			var r := Transform3D(Basis(Z, PI / 2), p + Vector3(s * w + 0.012, 0.055, z))
			T.torno("cuero", r, [[0.0, 0.0, 0.0], [0.0, 0.055, 0.055], [0.025, 0.055, 0.055], [0.025, 0.0, 0.0]], Color(0.05, 0.05, 0.055), 12)
		T.caja("luz", p + Vector3(s * 0.095 - 0.022, 0.11, 0.308), p + Vector3(s * 0.095 + 0.022, 0.14, 0.316), Color(1.0, 0.95, 0.75))
	T.bloque("luz", Transform3D(Basis(), p + Vector3(0, 0.325, 0.08)), Vector3(0.16, 0.03, 0.04), Color(0.25, 0.50, 1.0))
	_cruz(p + Vector3(w + 0.002, 0.245, -0.09), -Z, X, 0.055)
	T.tamano()
