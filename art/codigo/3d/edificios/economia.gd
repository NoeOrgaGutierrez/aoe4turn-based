extends RefCounted
## Edificios de recolección: campamento maderero, molino y campamento minero.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Maquinas := preload("res://art/codigo/3d/maquinas.gd")
const Granja := preload("res://art/codigo/3d/edificios/granja.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const TIPOS: Array[String] = ["lumber_camp", "mining_camp", "mill"]
const CORTEZA := Color(0.30, 0.20, 0.12)
const ACERO := Color(0.56, 0.58, 0.60)
const TABLILLA := [Color(0.36, 0.27, 0.19), Color(0.42, 0.32, 0.22), Color(0.31, 0.24, 0.18)]
const AMARILLO := Color(0.80, 0.55, 0.08)
var T: Taller
var P: Piezas
var E: Estilo
var M: Maquinas


func hojas() -> Dictionary:
	var r := {}
	for tipo in TIPOS:
		r.merge(Estilo.hojas(tipo, {"tamano": Vector2i(192, 240), "ancla": Vector2i(96, 192)} if tipo == "mill" else {}))
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	M = Maquinas.new(T, P, E.edad)
	T.alto_muro = 0.6
	T.alto_techo = 1.2
	var borde := 1.42 if clave.contains("/mill_") else 0.92 # el molino ocupa 3×3 casillas; los campamentos, 2×2
	E.solar(Vector3(-borde, 0, -borde), Vector3(borde, 0, borde))
	for tipo in TIPOS:
		if clave.contains("/" + tipo + "_"):
			call("_" + tipo)
	T.parte("detalle")


func _matas(puntos: Array) -> void:
	if E.edad == 6:
		return
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.07, Color(0.22, 0.36, 0.11), 36)


## Tronco tumbado con sus testas claras.
func _tronco(a: Vector3, eje: Vector3, l: float, r: float, c := CORTEZA) -> void:
	var b := Basis(Y.cross(eje), eje, Y.cross(eje).cross(eje))
	T.torno("madera", Transform3D(b, a), [[0.0, r, r], [l * 0.5, r * 0.97, r * 0.97], [l, r * 0.94, r * 0.94]], T.tono(c, 0.14), 10)
	for k: float in [0.0, l]:
		var s := 1.0 if k > 0 else -1.0
		T.torno("cal", Transform3D(b, a + eje * k), [[0.0, r * 0.94, r * 0.94], [0.004 * s, r * 0.9, r * 0.9], [0.005 * s, 0.001, 0.001]], T.tono(Color(0.66, 0.50, 0.30), 0.10), 10)


## Pila de troncos: `n` en la base, a lo largo de `eje`.
func _pila(p: Vector3, eje: Vector3, l: float, n: int, r: float) -> void:
	var v := Z if eje == X else X
	for i in n:
		for j in n - i:
			_tronco(p + v * (j * 2.0 + i) * r + Y * (r + i * r * 1.74) + eje * T.rng.randf_range(-0.03, 0.03), eje, l, r * T.rng.randf_range(0.9, 1.0))


## Tablones apilados con separadores.
func _tablones(p: Vector3, l: float, a: float, capas: int) -> void:
	for i in capas:
		for j in 3:
			T.caja("madera", p + Vector3(0, i * 0.038, a * j / 3), p + Vector3(l, i * 0.038 + 0.028, a * (j + 0.9) / 3), T.tono(Color(0.62, 0.45, 0.26), 0.14))


func _tocon(p: Vector3, r := 0.09) -> void:
	T.cilindro("madera", p, r * 1.15, r, 0.13, CORTEZA, 11, true)
	T.cilindro("cal", p + Y * 0.131, r * 0.93, r * 0.93, 0.003, Color(0.66, 0.50, 0.30), 11)
	T.viga(p + Vector3(0.0, 0.14, 0.0), p + Vector3(0.10, 0.30, 0.07), 0.016, Piezas.TABLA * 1.4)
	T.bloque("acero" if E.edad > 1 else "piedra", Transform3D(Basis(Z, 0.6), p + Vector3(0.0, 0.165, 0.0)), Vector3(0.030, 0.07, 0.018), Color(0.52, 0.53, 0.55))


## Tronco sobre borriquetas, a medio serrar.
func _borriqueta(p: Vector3) -> void:
	for x: float in [0.08, 0.36]:
		for s: float in [-1.0, 1.0]:
			T.viga(p + Vector3(x, 0, 0.09 * s), p + Vector3(x, 0.24, -0.05 * s), 0.024, Piezas.TABLA)
	_tronco(p + Vector3(-0.04, 0.22, 0), X, 0.52, 0.048)
	for i in 14:
		T.bloque("cal", Transform3D(Basis(Y, T.rng.randf() * TAU), p + Vector3(T.rng.randf_range(0.0, 0.5), 0.004, T.rng.randf_range(-0.12, 0.16))), Vector3(0.05, 0.006, 0.022), T.tono(Color(0.70, 0.54, 0.32), 0.12))


## Cobertizo abierto por delante: postes, pared de tablas al fondo y cubierta del estilo.
func _cobertizo(a: Vector3, b: Vector3, eje: Vector3) -> float:
	var madera: Color = Piezas.TABLA if E.edad < 6 else ACERO
	var mat := "madera" if E.edad < 6 else "acero"
	T.parte("muro")
	for q: Vector2 in [Vector2(a.x, a.z), Vector2(b.x, a.z), Vector2(b.x, b.z), Vector2(a.x, b.z), Vector2((a.x + b.x) / 2, b.z)]:
		if E.edad > 2 and E.edad < 6:
			T.caja("piedra", Vector3(q.x - 0.05, 0, q.y - 0.05), Vector3(q.x + 0.05, 0.05, q.y + 0.05), Piezas.PIEDRA[2])
		T.viga(Vector3(q.x, 0, q.y), Vector3(q.x, b.y, q.y), 0.055, madera, mat)
	T.viga(Vector3(a.x - 0.03, b.y, b.z), Vector3(b.x + 0.03, b.y, b.z), 0.05, madera, mat)
	T.viga(Vector3(b.x, b.y, a.z), Vector3(b.x, b.y, b.z), 0.05, madera, mat)
	var k := int((b.x - a.x) / 0.075)
	for i in k:
		T.caja(mat, Vector3(lerpf(a.x, b.x, float(i) / k) + 0.003, 0.02, a.z - 0.02), Vector3(lerpf(a.x, b.x, (i + 1.0) / k) - 0.003, b.y, a.z + 0.01), T.tono(madera * 0.8, 0.15))
	T.parte("detalle")
	if E.edad in [3, 4]: # tornapuntas
		for x: float in [a.x, b.x]:
			var s := 1.0 if x == a.x else -1.0
			T.viga(Vector3(x, b.y - 0.17, b.z), Vector3(x + 0.16 * s, b.y, b.z), 0.032, madera)
	var med: float = ((b.z - a.z) if eje == X else (b.x - a.x)) / 2.0
	var alto: float = med * float(E.S.pend) * (0.85 if E.edad < 6 else 1.0)
	T.parte("detalle")
	if E.edad == 3:
		E.S.techo = "tablilla"
		E.S.techo_c = TABLILLA
	if eje == Z:
		var m := (a.x + b.x) / 2.0
		T.viga(Vector3(m, b.y, b.z), Vector3(m, b.y + alto - 0.03, b.z), 0.04, madera, mat)
	E.tejado(Vector3(a.x, b.y, a.z), b, eje, alto)
	return b.y + alto


func _lumber_camp() -> void:
	match E.edad:
		1:
			E.choza(Vector3(-0.40, 0, -0.42), 0.46, 0.92, 0.9)
		6:
			_cobertizo(Vector3(-0.84, 0.02, -0.84), Vector3(0.40, 0.66, -0.16), X)
		_:
			_cobertizo(Vector3(-0.84, 0, -0.82), Vector3(0.24, 0.52, -0.14), X)
	T.parte("detalle")
	match E.edad:
		1:
			_pila(Vector3(-0.78, 0, 0.42), X, 0.70, 3, 0.052)
			_tocon(Vector3(0.34, 0, 0.52))
			_borriqueta(Vector3(0.22, 0, 0.12))
			P.lena(Vector3(0.38, 0, -0.62), 3, 0.30)
			P.hoguera(Vector3(0.14, 0, 0.82), 0.075)
		2:
			_pila(Vector3(-0.74, 0, -0.66), X, 0.82, 3, 0.062)
			_pila(Vector3(-0.82, 0, 0.36), X, 0.80, 3, 0.060)
			_tocon(Vector3(0.24, 0, 0.62))
			_borriqueta(Vector3(0.36, 0, 0.16))
			P.lena(Vector3(0.50, 0, -0.66), 4, 0.30)
		3:
			_pila(Vector3(-0.74, 0, -0.66), X, 0.82, 3, 0.064)
			_pila(Vector3(-0.84, 0, 0.32), X, 0.80, 3, 0.064)
			_tablones(Vector3(0.42, 0, -0.74), 0.42, 0.28, 6)
			_sierra_al_aire(Vector3(0.26, 0, 0.12))
			_tocon(Vector3(0.20, 0, 0.74))
		4:
			_tablones(Vector3(-0.72, 0, -0.62), 0.42, 0.30, 7)
			_tablones(Vector3(-0.24, 0, -0.60), 0.38, 0.28, 5)
			_pila(Vector3(-0.84, 0, 0.30), X, 0.80, 3, 0.068)
			_sierra_al_aire(Vector3(0.28, 0, 0.16))
			_carro(Vector3(0.62, 0, -0.50))
			_tocon(Vector3(0.20, 0, 0.76))
		5:
			_aserradero_de_vapor()
		6:
			_tablones(Vector3(-0.72, 0.03, -0.66), 0.44, 0.34, 9)
			_tablones(Vector3(-0.18, 0.03, -0.66), 0.44, 0.34, 7)
			_pila(Vector3(-0.84, 0.03, 0.22), X, 0.82, 4, 0.066)
			_carretilla(Vector3(0.36, 0.03, 0.30))
			E.farola(Vector3(0.80, 0, -0.80))
			_tablones(Vector3(0.52, 0.03, -0.44), 0.32, 0.30, 5)
	if E.edad > 1:
		E.tapiz(Vector3(-0.30, 0.50, -0.12), X, Z, 0.17, 0.20)
	_matas([Vector2(-0.88, 0.16), Vector2(0.88, 0.66), Vector2(0.84, -0.18), Vector2(0.02, 0.90)])
	T.andamio(Vector3(-0.8, 0, -0.12), Vector3(0.24, 0, -0.12), Z * 0.16, 0.5)


## Tronco sobre un caballete alto y sierra de dos hombres.
func _sierra_al_aire(p: Vector3) -> void:
	for x: float in [0.06, 0.48]:
		for s: float in [-1.0, 1.0]:
			T.viga(p + Vector3(x, 0, 0.16 * s), p + Vector3(x, 0.42, 0.03 * s), 0.034, Piezas.TABLA)
		T.viga(p + Vector3(x, 0.20, -0.12), p + Vector3(x, 0.20, 0.12), 0.024, Piezas.TABLA)
	_tronco(p + Vector3(-0.06, 0.47, 0), X, 0.68, 0.062)
	T.bloque("acero", Transform3D(Basis(), p + Vector3(0.28, 0.42, 0.0)), Vector3(0.035, 0.56, 0.006), Color(0.60, 0.61, 0.62))
	for y: float in [0.14, 0.70]:
		T.viga(p + Vector3(0.28, y, -0.07), p + Vector3(0.28, y, 0.07), 0.022, Piezas.TABLA * 1.4)
	for i in 16:
		T.bloque("cal", Transform3D(Basis(), p + Vector3(0.28 + T.rng.randfn() * 0.07, 0.006, T.rng.randfn() * 0.06)), Vector3(0.05, 0.012, 0.04), T.tono(Color(0.72, 0.56, 0.34), 0.1))


func _carro(p: Vector3, carga := "troncos") -> void:
	for s: float in [-1.0, 1.0]:
		M.rueda(p + Vector3(0, 0.12, 0.17 * s), Z, 0.12)
	T.caja("madera", p + Vector3(-0.22, 0.14, -0.13), p + Vector3(0.22, 0.17, 0.13), Piezas.TABLA)
	for s: float in [-1.0, 1.0]:
		T.caja("madera", p + Vector3(-0.22, 0.17, 0.12 * s - 0.01), p + Vector3(0.22, 0.25, 0.12 * s + 0.01), Piezas.TABLA * 1.2)
		T.viga(p + Vector3(0.22, 0.15, 0.08 * s), p + Vector3(0.46, 0.03, 0.08 * s), 0.024, Piezas.TABLA)
	if carga == "troncos":
		for i in 3:
			_tronco(p + Vector3(-0.27, 0.23 + 0.06 * (i / 2), -0.06 + 0.10 * (i % 2) + 0.05 * (i / 2)), X, 0.52, 0.045)
	elif carga == "grano":
		for i in 4:
			E.saco(p + Vector3(-0.13 + 0.13 * (i % 3), 0.17, -0.04 + 0.08 * (i / 3)))
	else:
		_mena(p + Y * 0.18, Vector2(0.17, 0.09), carga)


func _aserradero_de_vapor() -> void:
	T.parte("muro")
	E.zocalo(Vector3(0.36, 0, -0.84), Vector3(0.84, 0, -0.10), 0.07)
	E.nave(Vector3(0.36, 0.06, -0.84), Vector3(0.84, 0.60, -0.10), Z)
	T.parte("detalle")
	E.ventana(Vector3(0.85, 0.36, -0.46), -Z, X, 0.16, 0.22)
	E.puerta(Vector3(0.60, 0.04, -0.09), X, Z, 0.22, 0.38)
	E.chimenea(Vector3(0.44, 0.58, -0.68), 0.80, 0.15, 1)
	P.humo(Vector3(0.44, 1.50, -0.68), 0.08)
	# banco con sierra circular
	T.caja("madera", Vector3(-0.72, 0.16, -0.52), Vector3(0.10, 0.20, -0.30), Piezas.TABLA * 1.3)
	for x: float in [-0.68, 0.06]:
		for z: float in [-0.50, -0.32]:
			T.viga(Vector3(x, 0, z), Vector3(x, 0.17, z), 0.03, Piezas.TABLA)
	_disco(Vector3(-0.30, 0.22, -0.40), 0.15)
	_tronco(Vector3(-0.74, 0.25, -0.44), X, 0.38, 0.05)
	_pila(Vector3(-0.84, 0, 0.26), X, 0.80, 3, 0.070)
	_tablones(Vector3(0.22, 0, 0.18), 0.56, 0.30, 8)
	_carro(Vector3(0.40, 0, 0.74))


func _disco(p: Vector3, r: float) -> void:
	T.torno("acero", Transform3D(Basis(X, PI / 2), p), [[0.0, r, r], [0.006, r, r], [0.007, 0.001, 0.001]], Color(0.70, 0.71, 0.72), 24)
	for i in 20:
		var a := TAU * i / 20
		T.bloque("acero", Transform3D(Basis(Z, a + 0.4), p + Vector3(cos(a), sin(a), 0) * r), Vector3(0.022, 0.022, 0.006), Color(0.62, 0.63, 0.64))


## Carretilla elevadora con una carga de tablas.
func _carretilla(p: Vector3) -> void:
	T.bloque("acero", Transform3D(Basis(), p + Vector3(0.12, 0.14, 0)), Vector3(0.28, 0.13, 0.20), AMARILLO, 0.0, 0.02)
	for q: Vector2 in [Vector2(0.02, 0.10), Vector2(0.21, 0.10), Vector2(0.02, -0.10), Vector2(0.21, -0.10)]:
		T.torno("cuero", Transform3D(Basis(X, PI / 2), p + Vector3(q.x, 0.055, q.y)), [[-0.02, 0.055, 0.055], [0.025, 0.055, 0.055], [0.026, 0.001, 0.001]], Color(0.07, 0.07, 0.07), 12)
	for x: float in [0.03, 0.22]:
		for s: float in [-1.0, 1.0]:
			T.viga(p + Vector3(x, 0.19, 0.085 * s), p + Vector3(x, 0.42, 0.085 * s), 0.016, Estilo.HIERRO, "acero")
	T.caja("equipo", p + Vector3(0.0, 0.42, -0.10), p + Vector3(0.25, 0.435, 0.10), Piezas.EQUIPO)
	T.caja("cuero", p + Vector3(0.12, 0.20, -0.05), p + Vector3(0.20, 0.31, 0.05), Color(0.08, 0.08, 0.08))
	for s: float in [-1.0, 1.0]:
		T.viga(p + Vector3(-0.05, 0.03, 0.06 * s), p + Vector3(-0.05, 0.50, 0.06 * s), 0.020, Estilo.HIERRO, "acero")
		T.viga(p + Vector3(-0.05, 0.20, 0.06 * s), p + Vector3(-0.24, 0.20, 0.06 * s), 0.016, Estilo.HIERRO, "acero")
	for i in 4:
		T.caja("madera", p + Vector3(-0.24, 0.21 + i * 0.03, -0.20), p + Vector3(-0.07, 0.232 + i * 0.03, 0.20), T.tono(Color(0.62, 0.45, 0.26), 0.1))


# --- Mina ---


## Montón de mena; `clase` "oro" o "piedra".
func _mena(p: Vector3, r: Vector2, clase: String) -> void:
	for i in int(130 * r.x * r.y / 0.02):
		var a := T.rng.randf() * TAU
		var k := sqrt(T.rng.randf())
		var alto := (1.0 - k) * minf(r.x, r.y) * 1.1
		var dorada := clase == "oro" and T.rng.randf() < 0.45
		var g := T.rng.randf_range(0.022, 0.045)
		T.bloque("oro" if dorada else "piedra", Transform3D(Basis.from_euler(Vector3(T.rng.randf() * TAU, T.rng.randf() * TAU, 0)), p + Vector3(cos(a) * r.x * k, alto * T.rng.randf_range(0.5, 1.0) + 0.012, sin(a) * r.y * k)),
			Vector3(g * 1.3, g * 0.9, g), T.tono(Color(0.78, 0.56, 0.18) if dorada else Color(0.46, 0.44, 0.42), 0.16), 0.004)


## Boca de pozo entibada.
func _boca(c: Vector3, l: float) -> void:
	T.parte("cimiento")
	T.caja("tierra", c + Vector3(-l - 0.09, 0, -l - 0.09), c + Vector3(l + 0.09, 0.035, l + 0.09), Color(0.34, 0.25, 0.16), 0.01)
	T.caja("vidrio", c + Vector3(-l, 0.035, -l), c + Vector3(l, 0.038, l), Color(0.03, 0.025, 0.02))
	T.parte("muro")
	for s: float in [-1.0, 1.0]:
		T.viga(c + Vector3(-l - 0.05, 0.05, l * s), c + Vector3(l + 0.05, 0.05, l * s), 0.055, Piezas.TABLA)
		T.viga(c + Vector3(l * s, 0.06, -l - 0.05), c + Vector3(l * s, 0.06, l + 0.05), 0.055, Piezas.TABLA)
	T.parte("detalle")


## Torno de manivela sobre el pozo, con cubo.
func _torno(c: Vector3, l: float, h: float) -> void:
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]:
			T.viga(c + Vector3(l * 1.25 * s, 0, 0.14 * q), c + Vector3(l * 1.25 * s, h, 0), 0.036, Piezas.TABLA)
	_tronco(c + Vector3(-l * 1.45, h, 0), X, l * 2.9, 0.036, Piezas.TABLA * 1.2)
	for i in 5:
		T.torno("tela", Transform3D(Basis(Z, -PI / 2), c + Vector3(-0.05 + i * 0.020, h, 0)), [[0.0, 0.046, 0.046], [0.017, 0.046, 0.046]], Color(0.66, 0.54, 0.34), 10)
	T.viga(c + Vector3(0, h, 0.045), c + Vector3(0, 0.22, 0.045), 0.012, Color(0.66, 0.54, 0.34), "tela")
	T.cilindro("madera", c + Vector3(0, 0.12, 0.045), 0.045, 0.055, 0.10, Piezas.TABLA * 1.2, 10, true)
	T.viga(c + Vector3(l * 1.45, h, 0), c + Vector3(l * 1.45, h - 0.10, 0.05), 0.02, Estilo.HIERRO, "acero")


func _pico(p: Vector3) -> void:
	T.viga(p, p + Vector3(0.03, 0.28, -0.08), 0.018, Piezas.TABLA * 1.4)
	T.viga(p + Vector3(-0.07, 0.25, -0.07), p + Vector3(0.12, 0.29, -0.09), 0.020, Color(0.40, 0.41, 0.43) if E.edad > 1 else Color(0.72, 0.62, 0.46), "acero" if E.edad > 1 else "cuero")


func _capazo(p: Vector3, clase: String) -> void:
	T.cilindro("paja", p, 0.055, 0.075, 0.09, Color(0.52, 0.38, 0.20), 12, true)
	_mena(p + Y * 0.075, Vector2(0.065, 0.065), clase)


## Vagoneta sobre raíles, a lo largo de z.
func _vagoneta(p: Vector3, clase: String) -> void:
	var c := Piezas.TABLA if E.edad < 5 else Color(0.30, 0.31, 0.33)
	var m := "madera" if E.edad < 5 else "acero"
	for q: Vector2 in [Vector2(-0.09, -0.09), Vector2(0.09, -0.09), Vector2(-0.09, 0.09), Vector2(0.09, 0.09)]:
		T.torno("acero", Transform3D(Basis(Z, PI / 2), p + Vector3(q.x, 0.065, q.y)), [[-0.01, 0.045, 0.045], [0.01, 0.045, 0.045]], Estilo.HIERRO, 10)
	for i in 3:
		T.caja(m, p + Vector3(-0.12, 0.09 + i * 0.05, -0.16), p + Vector3(0.12, 0.137 + i * 0.05, 0.16), T.tono(c, 0.1))
	T.caja("equipo", p + Vector3(-0.125, 0.145, -0.165), p + Vector3(0.125, 0.180, 0.165), Piezas.EQUIPO)
	_mena(p + Y * 0.21, Vector2(0.11, 0.15), clase)


func _railes(a: Vector3, l: float) -> void:
	for i in int(l / 0.11):
		T.caja("madera", a + Vector3(-0.14, 0, i * 0.11), a + Vector3(0.14, 0.018, i * 0.11 + 0.045), T.tono(Piezas.TABLA * 0.8, 0.12))
	for s: float in [-1.0, 1.0]:
		T.caja("acero" if E.edad > 4 else "madera", a + Vector3(0.09 * s - 0.010, 0.018, 0), a + Vector3(0.09 * s + 0.010, 0.036, l), Color(0.40, 0.38, 0.36) if E.edad > 4 else Piezas.TABLA)


## Castillete con rueda de extracción en lo alto.
func _castillete(c: Vector3, l: float, h: float, mat: String, col: Color) -> void:
	T.parte("armazon" if T.fase == 2 else "detalle")
	var g := 0.045 if mat == "madera" else 0.034
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		T.viga(c + Vector3(q.x * l, 0, q.y * l), c + Vector3(q.x * l * 0.55, h, q.y * l * 0.55), g, col, mat)
	for k: float in [0.30, 0.62, 0.98]:
		var w := l * lerpf(1.0, 0.55, k)
		var w2 := l * lerpf(1.0, 0.55, k - 0.30)
		for s: float in [-1.0, 1.0]:
			T.viga(c + Vector3(-w, h * k, w * s), c + Vector3(w, h * k, w * s), g * 0.7, col, mat)
			T.viga(c + Vector3(w * s, h * k, -w), c + Vector3(w * s, h * k, w), g * 0.7, col, mat)
		T.viga(c + Vector3(-w2, h * (k - 0.30), w2), c + Vector3(w, h * k, w), g * 0.55, col, mat)
		T.viga(c + Vector3(w2, h * (k - 0.30), w2), c + Vector3(w, h * k, -w), g * 0.55, col, mat)
	var r := 0.17
	var eje := c + Y * (h + r * 0.75)
	for i in 18:
		var a := TAU * i / 18
		var b := TAU * (i + 1) / 18
		T.viga(eje + Vector3(0, sin(a), cos(a)) * r, eje + Vector3(0, sin(b), cos(b)) * r, 0.026, Color(0.24, 0.10, 0.08) if E.edad == 5 else col * 0.8, "acero" if mat == "acero" else "madera")
	for i in 6:
		var a := TAU * i / 6
		T.viga(eje, eje + Vector3(0, sin(a), cos(a)) * r, 0.014, col, mat)
	for s: float in [-1.0, 1.0]:
		T.viga(c + Vector3(l * 0.5 * s, h, 0), eje + X * l * 0.22 * s, 0.03, col, mat)
	T.viga(eje - X * l * 0.3, eje + X * l * 0.3, 0.030, Estilo.HIERRO, "acero")
	T.viga(eje + Vector3(0, 0, r), c + Vector3(0, 0.05, r), 0.010, Estilo.HIERRO, "acero")
	T.parte("detalle")


func _mining_camp() -> void:
	match E.edad:
		1:
			E.choza(Vector3(-0.44, 0, -0.44), 0.42, 0.84, 0.9)
			_boca(Vector3(0.40, 0, -0.30), 0.20)
			T.viga(Vector3(0.40, 0.02, -0.26), Vector3(0.52, 0.40, -0.46), 0.03, Piezas.TABLA) # escala
			T.viga(Vector3(0.28, 0.02, -0.26), Vector3(0.40, 0.40, -0.46), 0.03, Piezas.TABLA)
			for i in 4:
				T.viga(Vector3(0.27 + i * 0.03, 0.07 + i * 0.095, -0.285 - i * 0.05), Vector3(0.43 + i * 0.03, 0.07 + i * 0.095, -0.285 - i * 0.05), 0.02, Piezas.TABLA)
			_mena(Vector3(-0.44, 0, 0.44), Vector2(0.30, 0.20), "oro")
			_mena(Vector3(0.42, 0, 0.42), Vector2(0.24, 0.18), "piedra")
			_capazo(Vector3(0.02, 0, 0.40), "oro")
			_capazo(Vector3(0.06, 0, 0.66), "piedra")
			_pico(Vector3(-0.02, 0, 0.10))
			_pico(Vector3(0.76, 0, 0.12))
		2:
			_cobertizo(Vector3(-0.84, 0, -0.84), Vector3(-0.06, 0.50, -0.24), X)
			T.parte("detalle")
			_mena(Vector3(-0.44, 0, -0.52), Vector2(0.26, 0.16), "piedra")
			_boca(Vector3(0.42, 0, -0.24), 0.20)
			_torno(Vector3(0.42, 0, -0.24), 0.22, 0.52)
			_mena(Vector3(-0.44, 0, 0.42), Vector2(0.32, 0.22), "oro")
			_mena(Vector3(0.40, 0, 0.56), Vector2(0.24, 0.18), "piedra")
			_capazo(Vector3(0.06, 0, 0.20), "oro")
			_capazo(Vector3(0.0, 0, 0.72), "oro")
			_pico(Vector3(0.78, 0, 0.26))
		3, 4:
			_boca(Vector3(-0.30, 0, -0.30), 0.22)
			_torno(Vector3(-0.30, 0, -0.30), 0.24, 0.40)
			var antes: float = E.S.pend
			E.S.pend = antes * 0.8
			_cobertizo(Vector3(-0.80, 0, -0.78), Vector3(0.20, 0.66, 0.10), X)
			E.S.pend = antes
			if E.edad == 4:
				T.parte("cimiento")
				E.zocalo(Vector3(0.34, 0, -0.84), Vector3(0.84, 0, -0.22), 0.08)
				E.nave(Vector3(0.34, 0.07, -0.84), Vector3(0.84, 0.50, -0.22), Z)
				T.parte("detalle")
				E.puerta(Vector3(0.59, 0.03, -0.21), X, Z, 0.20, 0.36)
				E.ventana(Vector3(0.85, 0.32, -0.52), -Z, X)
			else:
				_mena(Vector3(0.58, 0, -0.50), Vector2(0.24, 0.24), "piedra")
			T.parte("detalle")
			_railes(Vector3(0.02, 0, 0.18), 0.66)
			_vagoneta(Vector3(0.02, 0, 0.52), "oro")
			_mena(Vector3(-0.54, 0, 0.56), Vector2(0.28, 0.22), "oro")
			_carro(Vector3(0.52, 0, 0.32), "piedra")
			_capazo(Vector3(0.38, 0, 0.72), "oro")
			_pico(Vector3(-0.14, 0, 0.24))
		5:
			T.parte("cimiento")
			E.zocalo(Vector3(-0.86, 0, -0.86), Vector3(-0.16, 0, -0.26), 0.08)
			var cum := E.nave(Vector3(-0.86, 0.07, -0.86), Vector3(-0.16, 0.74, -0.26), X)
			T.parte("detalle")
			E.puerta(Vector3(-0.36, 0.04, -0.25), X, Z, 0.20, 0.38)
			E.ventana(Vector3(-0.68, 0.42, -0.25), X, Z)
			E.chimenea(Vector3(-0.72, cum - 0.22, -0.72), 0.70, 0.15, 1)
			P.humo(Vector3(-0.72, cum + 0.60, -0.72), 0.09)
			_boca(Vector3(0.40, 0, -0.38), 0.22)
			_castillete(Vector3(0.40, 0, -0.38), 0.30, 1.05, "madera", Piezas.TABLA)
			_railes(Vector3(0.40, 0, -0.06), 0.86)
			_vagoneta(Vector3(0.40, 0, 0.14), "oro")
			_vagoneta(Vector3(0.40, 0, 0.58), "piedra")
			_mena(Vector3(-0.50, 0, 0.42), Vector2(0.34, 0.26), "oro")
			_pico(Vector3(0.0, 0, 0.18))
		6:
			_boca(Vector3(0.34, 0.03, -0.40), 0.22)
			_castillete(Vector3(0.34, 0.03, -0.40), 0.32, 1.35, "acero", Color(0.70, 0.46, 0.10))
			T.parte("muro")
			E.cuerpo(Vector3(-0.86, 0.03, -0.86), Vector3(-0.20, 0.52, -0.38))
			E.azotea(Vector3(-0.86, 0.52, -0.86), Vector3(-0.20, 0.52, -0.38))
			T.parte("detalle")
			E.puerta(Vector3(-0.34, 0.03, -0.37), X, Z, 0.18, 0.34)
			E.ventana(Vector3(-0.64, 0.30, -0.37), X, Z)
			T.caja("equipo", Vector3(-0.87, 0.46, -0.375), Vector3(-0.19, 0.51, -0.36), Piezas.EQUIPO)
			_cinta(Vector3(0.30, 0.10, 0.02), Vector3(-0.50, 0.52, 0.36))
			_mena(Vector3(-0.58, 0.03, 0.42), Vector2(0.28, 0.28), "oro")
			_volquete(Vector3(0.46, 0.03, 0.56))
			E.farola(Vector3(-0.08, 0, -0.74))
	T.parte("detalle")
	_matas([Vector2(-0.88, 0.10), Vector2(0.88, 0.60), Vector2(0.86, -0.72), Vector2(-0.1, 0.90)])
	T.andamio(Vector3(-0.8, 0, 0.0), Vector3(0.2, 0, 0.0), Z * 0.16, 0.5)


func _cinta(a: Vector3, b: Vector3) -> void:
	var x := (b - a).normalized()
	var z := x.cross(Y).normalized()
	var n := z.cross(x)
	T.bloque("acero", Transform3D(Basis(x, n, z), (a + b) / 2), Vector3(a.distance_to(b), 0.045, 0.15), Color(0.62, 0.42, 0.10))
	T.bloque("cuero", Transform3D(Basis(x, n, z), (a + b) / 2 + n * 0.026), Vector3(a.distance_to(b) + 0.02, 0.010, 0.11), Color(0.08, 0.08, 0.08))
	for i in 11:
		var q := a.lerp(b, (i + 0.5) / 11) + n * 0.045
		T.bloque("oro" if i % 3 == 0 else "piedra", Transform3D(Basis.from_euler(Vector3(i, i * 2.0, 0)), q), Vector3.ONE * 0.042, T.tono(Color(0.78, 0.56, 0.18) if i % 3 == 0 else Color(0.46, 0.44, 0.42), 0.1), 0.004)
	for k: float in [0.35, 0.85]:
		var q := a.lerp(b, k)
		for s: float in [-1.0, 1.0]:
			T.viga(Vector3(q.x, 0.03, q.z) + z * 0.13 * s, q + z * 0.05 * s, 0.022, ACERO, "acero")


func _volquete(p: Vector3, carga := "piedra") -> void:
	for q: Vector2 in [Vector2(-0.22, 0.13), Vector2(0.02, 0.13), Vector2(0.24, 0.13), Vector2(-0.22, -0.13), Vector2(0.24, -0.13)]:
		T.torno("cuero", Transform3D(Basis(X, PI / 2), p + Vector3(q.x, 0.07, q.y)), [[-0.03, 0.07, 0.07], [0.03, 0.07, 0.07], [0.031, 0.035, 0.035], [0.032, 0.001, 0.001]], Color(0.07, 0.07, 0.07), 12)
	T.caja("acero", p + Vector3(-0.30, 0.09, -0.10), p + Vector3(0.32, 0.13, 0.10), Estilo.HIERRO)
	T.bloque("acero", Transform3D(Basis(Z, 0.05), p + Vector3(-0.10, 0.20, 0)), Vector3(0.42, 0.13, 0.27), AMARILLO, 0.0, -0.02)
	if carga == "grano":
		T.bola("paja", Transform3D(Basis(), p + Vector3(-0.10, 0.25, 0)), Vector3(0.20, 0.07, 0.12), Color(0.80, 0.64, 0.28), 14)
	else:
		_mena(p + Vector3(-0.10, 0.25, 0), Vector2(0.17, 0.11), carga)
	T.bloque("equipo", Transform3D(Basis(), p + Vector3(0.24, 0.22, 0)), Vector3(0.16, 0.19, 0.24), Piezas.EQUIPO, 0.0, 0.015)
	T.bloque("vidrio", Transform3D(Basis(), p + Vector3(0.322, 0.25, 0)), Vector3(0.008, 0.08, 0.19), Color(0.10, 0.16, 0.20))
	T.bloque("vidrio", Transform3D(Basis(), p + Vector3(0.25, 0.25, 0.121)), Vector3(0.09, 0.08, 0.008), Color(0.10, 0.16, 0.20))


# --- Molino (3×3 casillas) ---


func _mill() -> void:
	match E.edad:
		1:
			E.choza(Vector3(-0.56, 0, -0.62), 0.66, 1.30, 0.9)
			T.parte("detalle")
			_moler(Vector3(0.52, 0, 0.24))
			_moler(Vector3(0.10, 0, 0.72))
			_moler(Vector3(0.62, 0, 0.74))
			for i in 3: # secadero de plantas
				var a := Vector3(0.56, 0, -1.10 + i * 0.34)
				T.viga(a, a + Y * 0.46, 0.028, Piezas.TABLA)
				T.viga(a + X * 0.66, a + Vector3(0.66, 0.46, 0), 0.028, Piezas.TABLA)
				T.viga(a + Vector3(-0.03, 0.44, 0), a + Vector3(0.69, 0.44, 0), 0.022, Piezas.TABLA)
				for j in 8:
					T.miembro("paja", a + Vector3(0.05 + j * 0.08, 0.42, 0), a + Vector3(0.05 + j * 0.08, 0.23, 0.01), 0.012, 0.032, T.tono(Color(0.64, 0.52, 0.22), 0.16))
			for q: Array in [[-0.86, 0.36, 0.075], [-1.04, 0.28, 0.06], [-0.98, 0.52, 0.055], [-1.14, 0.44, 0.07]]:
				P.tinaja(Vector3(q[0], 0, q[1]), q[2], T.tono(Color(0.48, 0.28, 0.17), 0.14))
			P.hoguera(Vector3(-0.36, 0, 0.62), 0.09)
			P.lena(Vector3(-0.92, 0, 0.94), 3, 0.34)
			_capazo_grano(Vector3(1.08, 0, 0.44))
			_capazo_grano(Vector3(0.32, 0, 1.12))
			_gavillas([Vector2(1.14, 0.84), Vector2(1.02, 1.02), Vector2(1.20, 1.06)])
		2:
			E.redonda(Vector3(-0.46, 0, -0.48), 0.70, 0.48, 1.36, 0.785)
			T.parte("detalle")
			_granero(Vector3(0.92, 0, -0.86))
			_granero(Vector3(0.94, 0, -0.10))
			_moler(Vector3(0.56, 0, 0.56))
			_moler(Vector3(0.10, 0, 0.94))
			E.heno(Vector3(-0.98, 0, 0.80), 0.24)
			E.heno(Vector3(-0.58, 0, 1.12), 0.18)
			_capazo_grano(Vector3(0.96, 0, 0.52))
			_capazo_grano(Vector3(0.42, 0, 1.16))
			_gavillas([Vector2(1.16, 0.78), Vector2(1.04, 0.94), Vector2(1.22, 0.98)])
			for q: Vector2 in [Vector2(0.80, 1.04), Vector2(0.70, 1.18), Vector2(0.90, 1.20)]:
				E.saco(Vector3(q.x, 0, q.y))
			P.cerca(Vector3(-1.36, 0, 0.44), Vector3(-1.36, 0, 1.32), 0.17)
			P.cerca(Vector3(-1.36, 0, 1.36), Vector3(-0.30, 0, 1.36), 0.17)
		3:
			_molino_de_poste()
		4, 5:
			_molino_de_torre()
		6:
			_harinera()
	T.parte("detalle")
	_matas([Vector2(-1.38, 0.30), Vector2(1.36, 0.62), Vector2(1.32, -1.32), Vector2(0.20, 1.38), Vector2(-1.30, -0.90)])
	T.andamio(Vector3(-0.95, 0, 0.36), Vector3(0.45, 0, 0.36), Z * 0.18, 0.8)


## Molino de mano: dos piedras redondas y harina.
func _moler(p: Vector3) -> void:
	T.cilindro("cuero", p, 0.18, 0.18, 0.008, Color(0.52, 0.38, 0.24), 14)
	T.cilindro("piedra", p + Y * 0.008, 0.12, 0.115, 0.06, Color(0.52, 0.50, 0.47), 16)
	T.cilindro("piedra", p + Y * 0.07, 0.105, 0.095, 0.05, Color(0.62, 0.59, 0.54), 16)
	T.cilindro("cal", p + Y * 0.121, 0.03, 0.03, 0.004, Color(0.86, 0.80, 0.64), 8)
	T.viga(p + Vector3(0.07, 0.10, 0), p + Vector3(0.07, 0.20, 0), 0.02, Piezas.TABLA)


func _capazo_grano(p: Vector3) -> void:
	T.cilindro("paja", p, 0.065, 0.09, 0.10, Color(0.52, 0.38, 0.20), 12, true)
	T.torno("paja", Transform3D(Basis(), p + Y * 0.095), [[0.0, 0.08, 0.08], [0.03, 0.055, 0.055], [0.045, 0.002, 0.002]], Color(0.80, 0.64, 0.28), 10)


## Gavillas de trigo de pie, como las de la granja.
func _gavillas(puntos: Array) -> void:
	var g := Granja.new()
	g.T = T
	for q: Vector2 in puntos:
		g._gavilla(Vector3(q.x, 0, q.y))


## Muela gastada, apoyada de lado en el suelo.
func _muela(p: Vector3) -> void:
	T.torno("piedra", Transform3D(Basis(X, PI / 2 - 0.22), p + Y * 0.15), [[-0.03, 0.001, 0.001], [-0.029, 0.16, 0.16], [0.03, 0.16, 0.16], [0.031, 0.035, 0.035], [0.02, 0.001, 0.001]], Color(0.56, 0.54, 0.50), 18)


func _granero(g: Vector3) -> void:
	T.parte("muro")
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		T.viga(g + Vector3(q.x * 0.16, 0, q.y * 0.16), g + Vector3(q.x * 0.16, 0.20, q.y * 0.16), 0.045, Piezas.TABLA)
		T.cilindro("piedra", g + Vector3(q.x * 0.16, 0.16, q.y * 0.16), 0.055, 0.055, 0.02, Piezas.PIEDRA[2], 8)
	T.caja("cal", g + Vector3(-0.23, 0.20, -0.23), g + Vector3(0.23, 0.52, 0.23), Color(0.62, 0.48, 0.31))
	for i in 5:
		T.viga(g + Vector3(-0.23 + i * 0.115, 0.20, 0.235), g + Vector3(-0.23 + i * 0.115, 0.52, 0.235), 0.026, Piezas.TABLA)
		T.viga(g + Vector3(0.235, 0.20, -0.23 + i * 0.115), g + Vector3(0.235, 0.52, -0.23 + i * 0.115), 0.026, Piezas.TABLA)
	E.piramide(g + Vector3(-0.23, 0.52, -0.23), g + Vector3(0.23, 0.52, 0.23), 0.34)
	T.parte("detalle")


## Molino de poste medieval: caja de tablas sobre un trípode, que se gira hacia el viento.
func _molino_de_poste() -> void:
	T.alto_muro = 1.72
	T.alto_techo = 2.25
	var c := Vector3(-0.24, 0, -0.30)
	T.parte("cimiento")
	T.cilindro("tierra", c, 0.96, 0.82, 0.10, Color(0.32, 0.30, 0.15), 28, true)
	T.parte("muro")
	for q: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		T.caja("piedra", c + Vector3(q.x * 0.58 - 0.09, 0.08, q.y * 0.58 - 0.09), c + Vector3(q.x * 0.58 + 0.09, 0.22, q.y * 0.58 + 0.09), Piezas.PIEDRA[2], 0.01)
		T.viga(c + Vector3(q.x * 0.58, 0.22, q.y * 0.58), c + Vector3(q.x * 0.06, 0.74, q.y * 0.06), 0.07, Piezas.ROBLE * 1.5)
	T.viga(c + Y * 0.1, c + Y * 0.82, 0.14, Piezas.ROBLE * 1.5)
	var a := c + Vector3(-0.44, 0.76, -0.52)
	var b := c + Vector3(0.44, 1.72, 0.52)
	T.caja("madera", a, b, Piezas.TABLA * 0.7)
	for i in 12:
		T.caja("madera", Vector3(lerpf(a.x, b.x, i / 12.0) + 0.003, a.y - 0.02, b.z), Vector3(lerpf(a.x, b.x, (i + 1) / 12.0) - 0.003, b.y, b.z + 0.02), T.tono(Color(0.46, 0.32, 0.19), 0.14))
	for i in 14:
		T.caja("madera", Vector3(b.x, a.y - 0.02, lerpf(a.z, b.z, i / 14.0) + 0.003), Vector3(b.x + 0.02, b.y, lerpf(a.z, b.z, (i + 1) / 14.0) - 0.003), T.tono(Color(0.46, 0.32, 0.19), 0.14))
	for q: Vector2 in [Vector2(a.x, b.z), Vector2(b.x, b.z), Vector2(b.x, a.z)]:
		T.viga(Vector3(q.x, a.y - 0.03, q.y), Vector3(q.x, b.y, q.y), 0.06, Piezas.ROBLE)
	T.viga(Vector3(b.x + 0.02, 1.24, a.z), Vector3(b.x + 0.02, 1.24, b.z), 0.045, Piezas.ROBLE)
	T.parte("detalle") # el hastial de tablas
	T.cara("madera", [Vector3(a.x, b.y, b.z + 0.01), Vector3(b.x, b.y, b.z + 0.01), Vector3(c.x, b.y + 0.48, b.z + 0.01)], Color(0.42, 0.29, 0.17), [Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(1, 0.5, 0)], 0.3)
	E.S.techo = "tablilla"
	E.S.techo_c = TABLILLA
	E.tejado(Vector3(a.x, b.y, a.z), b, Z, 0.48, 0.07, 0.06)
	T.parte("detalle")
	E.ventana(Vector3(b.x + 0.03, 1.46, c.z + 0.18), -Z, X, 0.14, 0.19)
	E.puerta(Vector3(b.x + 0.03, 0.76, c.z - 0.22), -Z, X, 0.22, 0.38)
	_aspas(Vector3(c.x, 1.62, b.z + 0.12))
	T.viga(Vector3(c.x, 1.62, b.z), Vector3(c.x, 1.62, b.z + 0.14), 0.07, Piezas.ROBLE)
	# escalera por el costado
	for s: float in [0.0, 0.26]:
		T.viga(Vector3(b.x + 0.05, 0.78, c.z - 0.35 + s), Vector3(b.x + 0.60, 0.03, c.z - 0.35 + s), 0.036, Piezas.TABLA)
	for i in 7:
		T.viga(Vector3(b.x + 0.09 + i * 0.074, 0.72 - i * 0.101, c.z - 0.35), Vector3(b.x + 0.09 + i * 0.074, 0.72 - i * 0.101, c.z - 0.09), 0.022, Piezas.TABLA * 1.2, "madera", 0.06)
	for q: Vector2 in [Vector2(0.86, 0.50), Vector2(1.00, 0.42), Vector2(0.98, 0.60), Vector2(1.14, 0.52)]:
		E.saco(Vector3(q.x, 0, q.y))
	_carro(Vector3(-0.62, 0, 1.10), "grano")
	E.heno(Vector3(-1.16, 0, 0.62), 0.20)
	_muela(Vector3(0.50, 0, 0.84))
	_gavillas([Vector2(0.92, 0.98), Vector2(1.10, 0.92), Vector2(1.02, 1.14)])
	P.barril(Vector3(1.12, 0, -0.70), 0.075, 0.19)
	P.barril(Vector3(1.20, 0, -0.52), 0.07, 0.18)


## Aspas: en obra terminada las pinta el juego girando (`effect/aspas_*`); aquí solo se marca su eje.
func _aspas(p: Vector3) -> void:
	T.giros.append([p, "effect/aspas_%s_age%d" % [E.civ, E.edad]])


## Molino de torre: ochavado y encalado con tejadillo de barco (edad 4) o de ladrillo con cúpula blanca y galería (edad 5).
func _molino_de_torre() -> void:
	var moderno := E.edad == 5
	var h := 2.02 if moderno else 1.64
	T.alto_muro = h
	T.alto_techo = h + 0.68
	var c := Vector3(-0.28, 0, -0.36)
	T.parte("cimiento")
	T.cilindro("piedra", c, 0.80, 0.77, 0.09, Piezas.PIEDRA[1], 8 if not moderno else 24)
	T.parte("muro")
	var filas := 14
	if moderno:
		E.rollo(c + Y * 0.09, 0.69, 0.45, h - 0.09, E.S.muro_c, "ladrillo", 0.045, 0.10)
	for f in (0 if moderno else filas):
		var r0 := lerpf(0.69, 0.45, float(f) / filas)
		var r1 := lerpf(0.69, 0.45, (f + 1.0) / filas)
		var y := 0.09 + (h - 0.09) * f / filas
		T.cilindro("madera", c + Y * y, r0 + 0.014, r1, (h - 0.09) / filas, T.tono(Color(0.80, 0.74, 0.62), 0.05), 8, true) # tablas solapadas
	if moderno: # galería
		T.parte("detalle")
		T.cilindro("madera", c + Y * 0.82, 0.86, 0.86, 0.035, Piezas.TABLA * 1.1, 24, true)
		for i in 24:
			var a := TAU * i / 24
			var d := Vector3(cos(a), 0, sin(a))
			var e := TAU * (i + 1) / 24
			T.viga(c + d * 0.83 + Y * 0.85, c + d * 0.83 + Y * 1.03, 0.020, E.S.marco, "cal")
			T.viga(c + d * 0.83 + Y * 1.03, c + Vector3(cos(e), 0, sin(e)) * 0.83 + Y * 1.03, 0.020, E.S.marco, "cal")
			if i % 2 == 0:
				T.viga(c + d * 0.79 + Y * 0.82, c + d * 0.61 + Y * 0.56, 0.030, E.S.marco, "cal")
	T.parte("techo")
	if moderno:
		T.torno("cal", Transform3D(Basis(), c + Y * h), [[0.0, 0.53, 0.53], [0.05, 0.53, 0.53], [0.18, 0.47, 0.47], [0.34, 0.33, 0.33], [0.45, 0.15, 0.15], [0.53, 0.05, 0.05], [0.68, 0.008, 0.008]], Color(0.84, 0.82, 0.76), 24)
		T.bola("oro", Transform3D(Basis(), c + Y * (h + 0.66)), Vector3.ONE * 0.034, Estilo.ORO, 8)
	else:
		E.S.techo = "tablilla"
		E.S.techo_c = TABLILLA
		T.cilindro("madera", c + Y * h, 0.50, 0.50, 0.07, Piezas.TABLA, 8)
		T.cono_paja(c + Y * (h + 0.07), 0.56, 0.56, E.S.techo_c, 8, Callable(), "madera")
	T.parte("detalle")
	var frente := 0.92 if moderno else 0.72
	_aspas(Vector3(c.x, h + 0.02, c.z + frente))
	T.viga(Vector3(c.x, h + 0.02, c.z + 0.40), Vector3(c.x, h + 0.02, c.z + frente), 0.07, Piezas.ROBLE * 1.4)
	E.puerta(Vector3(c.x, 0.07, c.z + (0.67 if moderno else 0.65)), X, Z, 0.24, 0.42)
	E.ventana(Vector3(c.x + (0.665 if moderno else 0.57), 0.52 if moderno else 0.74, c.z), -Z, X, 0.14, 0.20)
	E.ventana(Vector3(c.x + (0.555 if moderno else 0.47), 1.42 if moderno else 1.26, c.z), -Z, X, 0.13, 0.18)
	# almacén
	T.parte("cimiento")
	E.zocalo(Vector3(0.68, 0, -1.26), Vector3(1.26, 0, 0.02), 0.08)
	E.S.merge(Estilo.ESTILOS[E.civ][E.edad - 1], true)
	E.nave(Vector3(0.68, 0.07, -1.26), Vector3(1.26, 0.54, 0.02), Z)
	T.parte("detalle")
	E.ventana(Vector3(1.27, 0.33, -0.92), -Z, X, 0.15, 0.19)
	E.ventana(Vector3(1.27, 0.33, -0.34), -Z, X, 0.15, 0.19)
	E.puerta(Vector3(0.97, 0.06, 0.03), X, Z, 0.24, 0.38)
	for q: Vector2 in [Vector2(0.62, 0.34), Vector2(0.76, 0.28), Vector2(0.72, 0.46), Vector2(0.56, 0.50), Vector2(1.24, 0.24)]:
		E.saco(Vector3(q.x, 0, q.y))
	_carro(Vector3(-0.66, 0, 1.12), "grano")
	_muela(Vector3(0.28, 0, 0.92))
	P.barril(Vector3(1.10, 0, 0.62), 0.075, 0.19)
	P.barril(Vector3(1.20, 0, 0.78), 0.07, 0.18)
	_gavillas([Vector2(0.76, 1.02), Vector2(0.94, 1.06), Vector2(0.84, 1.20)])
	E.heno(Vector3(-1.18, 0, 0.62), 0.18)


## Harinera moderna: silos de acero, nave y tolva.
func _harinera() -> void:
	T.alto_muro = 1.6
	T.alto_techo = 2.05
	T.parte("muro")
	for i in 2:
		var c := Vector3(-0.90 + i * 0.80, 0.03, -0.90)
		T.cilindro("cal", c, 0.40, 0.40, 0.09, Color(0.60, 0.59, 0.56), 28)
		for f in 16:
			T.cilindro("acero", c + Y * (0.09 + f * 0.092), 0.37, 0.37, 0.084, T.tono(ACERO * 1.15, 0.02), 28)
			T.cilindro("acero", c + Y * (0.174 + f * 0.092), 0.36, 0.36, 0.008, ACERO * 0.7, 28)
		T.cilindro("equipo", c + Y * 1.18, 0.375, 0.375, 0.13, Piezas.EQUIPO, 28)
		T.parte("techo")
		T.cilindro("acero", c + Y * 1.562, 0.40, 0.08, 0.22, ACERO * 1.05, 28)
		T.cilindro("acero", c + Y * 1.782, 0.08, 0.08, 0.06, ACERO, 12)
		T.parte("muro")
	E.cuerpo(Vector3(0.50, 0.03, -1.28), Vector3(1.30, 1.16, -0.16))
	E.azotea(Vector3(0.50, 1.16, -1.28), Vector3(1.30, 1.16, -0.16))
	T.parte("detalle")
	for y: float in [0.42, 0.84]:
		E.ventanas(Vector3(1.31, y, -0.22), -Z, X, 1.0, 3, 0.15, 0.20)
	E.puerta(Vector3(0.90, 0.03, -0.15), X, Z, 0.28, 0.40)
	for x: float in [0.72, 1.08]:
		E.ventana(Vector3(x, 0.84, -0.15), X, Z, 0.17, 0.20)
	for s: float in [-1.0, 1.0]: # pasarela y elevador
		T.viga(Vector3(-0.90, 1.88, -0.90 + 0.06 * s), Vector3(0.66, 1.88, -0.90 + 0.06 * s), 0.030, AMARILLO, "acero")
	T.viga(Vector3(-0.95, 1.86, -0.90), Vector3(0.70, 1.86, -0.90), 0.035, ACERO, "acero", 0.12)
	T.viga(Vector3(0.66, 1.16, -0.90), Vector3(0.66, 1.92, -0.90), 0.09, ACERO, "acero")
	E.toldo(Vector3(0.60, 0.52, -0.13), X, Z, 0.60, 0.26, 0.05)
	# palés de sacos y camión
	for i in 5:
		var q := Vector3(0.52 + (i % 3) * 0.34, 0.03, 0.42 + (i / 3) * 0.34)
		T.caja("madera", q + Vector3(-0.12, 0, -0.10), q + Vector3(0.12, 0.03, 0.10), Piezas.TABLA * 1.3)
		for f in (3 if i % 2 == 0 else 2):
			for k in 2:
				T.bloque("tela", Transform3D(Basis(), q + Vector3(-0.055 + k * 0.11, 0.055 + f * 0.05, 0)), Vector3(0.10, 0.045, 0.18), T.tono(Color(0.82, 0.78, 0.68), 0.05), 0.004, 0.015)
	_volquete(Vector3(-0.66, 0.03, 0.40), "grano")
	_volquete(Vector3(-0.72, 0.03, 0.96), "grano")
	E.farola(Vector3(0.02, 0, 1.30))
