extends RefCounted
## Monumentos ingleses, uno por cada edad a la que dan paso: círculo de piedras, abadía normanda, palacio Tudor, palacio de cristal
## y torre de comunicaciones.
const Taller := preload("res://art/codigo/3d/taller.gd")
const Estilo := preload("res://art/codigo/3d/estilo.gd")
const Piezas := preload("res://art/codigo/3d/piezas.gd")
const Maquinas := preload("res://art/codigo/3d/maquinas.gd")
const X := Vector3(1, 0, 0)
const Y := Vector3(0, 1, 0)
const Z := Vector3(0, 0, 1)
const CALIZA := [Color(0.66, 0.59, 0.46), Color(0.58, 0.52, 0.41), Color(0.72, 0.65, 0.51), Color(0.62, 0.55, 0.43)]
const COBRE := Color(0.32, 0.46, 0.40)
var T: Taller
var P: Piezas
var E: Estilo
var M: Maquinas


func hojas() -> Dictionary:
	var r := {}
	for e in range(2, 7):
		r["building/monument_inglaterra_age%d" % e] = {"tamano": Vector2i(192, 272), "ancla": Vector2i(96, 224)}
	return r


func construir(taller: Taller, clave: String, _momento: float) -> void:
	T = taller
	E = Estilo.new(T, clave)
	P = E.P
	M = Maquinas.new(T, P, E.edad)
	call(["_circulo", "_abadia", "_palacio", "_cristal", "_antena"][E.edad - 2])
	T.parte("detalle")


func _matas(puntos: Array) -> void:
	for q: Vector2 in puntos:
		T.mata(Vector3(q.x, 0, q.y), 0.08, Color(0.22, 0.36, 0.11), 42)


# --- Edad 2 ---


## Piedra hincada, con la cara ancha mirando a `d`.
func _hincada(p: Vector3, d: Vector3, ancho: float, h: float, grueso: float) -> void:
	var u := Vector3(d.z, 0, -d.x)
	var filas := 4
	var c := T.tono(Color(0.50, 0.49, 0.45), 0.10)
	for f in filas:
		var k := (f + 0.5) / filas
		T.bloque("piedra", Transform3D(Basis(u, Y, u.cross(Y)).rotated(Y, T.rng.randf_range(-0.05, 0.05)), p + Y * h * k), Vector3(ancho * (1.06 - 0.14 * k), h / filas * 1.03, grueso * (1.06 - 0.12 * k)), T.tono(c, 0.03), 0.014, 0.012 if f == filas - 1 else 0.0)
	T.mata(p + d * grueso * 0.7, 0.06, Color(0.26, 0.38, 0.13), 14)


func _dintel(a: Vector3, b: Vector3, h: float, fondo: float) -> void:
	var u := (b - a).normalized()
	T.bloque("piedra", Transform3D(Basis(u, Y, u.cross(Y)), (a + b) / 2 + Y * (h + 0.065)), Vector3(a.distance_to(b) + 0.19, 0.13, fondo), T.tono(Color(0.54, 0.53, 0.48), 0.07), 0.014, 0.014)


func _circulo() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 1.3
	T.parte("cimiento")
	T.cilindro("tierra", Vector3.ZERO, 1.40, 1.36, 0.03, Color(0.38, 0.36, 0.20), 40)
	T.cilindro("hoja", Y * 0.03, 1.28, 1.28, 0.006, Color(0.30, 0.38, 0.16), 40)
	T.cilindro("tierra", Y * 0.036, 0.52, 0.50, 0.006, Color(0.48, 0.42, 0.30), 28)
	T.parte("muro")
	var n := 14
	for i in n: # anillo exterior con dinteles; faltan dos, para entrar
		var a := TAU * i / n + 0.785 + PI / n
		var d := Vector3(cos(a), 0, sin(a))
		_hincada(d * 1.10 + Y * 0.02, d, 0.24, 0.70, 0.14)
	T.parte("techo")
	for i in n:
		if i in [3, 9, 13]:
			continue
		var a := TAU * i / n + 0.785 + PI / n
		var b := a + TAU / n
		_dintel(Vector3(cos(a), 0, sin(a)) * 1.10, Vector3(cos(b), 0, sin(b)) * 1.10, 0.70, 0.17)
	for a: float in [0.785 + PI, 0.785 + PI - 1.10, 0.785 + PI + 1.10]: # trilitos interiores
		T.parte("muro")
		var d := Vector3(cos(a), 0, sin(a))
		var u := Vector3(d.z, 0, -d.x)
		var h := 1.05 if a == 0.785 + PI else 0.92
		_hincada(d * 0.62 + u * 0.16 + Y * 0.03, d, 0.23, h, 0.16)
		_hincada(d * 0.62 - u * 0.16 + Y * 0.03, d, 0.23, h, 0.16)
		T.parte("techo")
		_dintel(d * 0.62 + u * 0.16, d * 0.62 - u * 0.16, h, 0.20)
	T.parte("detalle")
	T.caja("piedra", Vector3(-0.20, 0.03, -0.12), Vector3(0.20, 0.13, 0.12), Color(0.46, 0.45, 0.43), 0.012) # altar
	P.hoguera(Vector3(0.30, 0.03, 0.30), 0.10)
	for s: float in [-1.0, 1.0]: # estandartes a la entrada
		var p := Vector3(0.785, 0, 0.785) * 1.15 + Vector3(0.34, 0, -0.34) * s
		T.viga(p, p + Y * 0.88, 0.036, Piezas.ROBLE * 1.5)
		E.tapiz(p + Vector3(0.012, 0.82, 0.012), Vector3(0.707, 0, -0.707), Vector3(0.707, 0, 0.707), 0.18, 0.46)
	P.tinaja(Vector3(-0.10, 0.03, 0.36), 0.05, Color(0.50, 0.28, 0.17))
	_matas([Vector2(-1.3, 0.55), Vector2(1.3, -0.45), Vector2(0.2, 1.34), Vector2(-0.2, -1.3)])
	T.andamio(Vector3(-0.8, 0, 0.9), Vector3(0.4, 0, 1.2), Z * 0.14, 0.8)


# --- Edad 3 ---


func _abadia() -> void:
	T.alto_muro = 1.3
	T.alto_techo = 2.6
	E.S.muro = "sillar"
	E.S.muro_c = CALIZA
	E.S.techo = "pizarra"
	E.S.techo_c = E.S.noble_c
	T.parte("cimiento")
	T.caja("piedra", Vector3(-0.80, 0, -1.40), Vector3(0.84, 0.05, 1.32), Color(0.50, 0.46, 0.38))
	E.zocalo(Vector3(-0.42, 0.05, -1.34), Vector3(0.42, 0.05, 0.92), 0.10, CALIZA)
	# naves laterales, central y crucero (el eje va a lo largo de z: la fachada mira a +z)
	for s: float in [-1.0, 1.0]:
		T.parte("muro")
		var x0 := 0.30 * s
		var x1 := 0.66 * s
		E.cuerpo(Vector3(minf(x0, x1), 0.05, -1.10), Vector3(maxf(x0, x1), 0.62, 0.78))
	T.parte("techo")
	var d := Vector3(0.40, -0.26, 0).normalized()
	T.bloque("madera", Transform3D(Basis(Z, atan2(-0.26, 0.40)), Vector3(0.54, 0.74, -0.16)), Vector3(0.50, 0.03, 1.94), Piezas.ROBLE)
	T.faldon(Vector3(0.34, 0.89, -1.13), Z, d, 1.94, 0.48, E.S.techo_c, 0.060, 0.056, 0.0, Callable(), "piedra")
	E.nave(Vector3(-0.32, 0.05, -1.30), Vector3(0.32, 1.22, 0.80), Z, 1.25)
	T.parte("muro")
	E.nave(Vector3(-0.98, 0.05, -0.62), Vector3(0.98, 1.10, -0.10), X, 1.25)
	# torre del crucero, con chapitel
	E.torre(Vector3(0, 1.2, -0.36), 0.56, 1.02, "chapitel", 0.62)
	T.parte("detalle")
	for q: float in [-0.13, 0.13]:
		E.ventana(Vector3(q, 1.98, -0.075), X, Z, 0.15, 0.28)
		E.ventana(Vector3(0.285, 1.98, -0.36 + q), -Z, X, 0.15, 0.28)
	# torres de la fachada
	for s: float in [-1.0, 1.0]:
		E.torre(Vector3(0.52 * s, 0.05, 0.94), 0.44, 1.62, "almenas")
		T.parte("detalle")
		for y: float in [0.62, 1.36]:
			E.ventana(Vector3(0.52 * s, y, 1.175), X, Z, 0.16, 0.30)
		E.ventana(Vector3(0.52 * s + 0.232, 1.36, 0.94), -Z, X, 0.16, 0.30)
		for y: float in [0.46, 1.08]:
			T.caja("piedra", Vector3(0.52 * s - 0.24, y, 0.70), Vector3(0.52 * s + 0.24, y + 0.035, 1.185), CALIZA[2])
		T.parte("techo")
		E.piramide(Vector3(0.52 * s - 0.19, 1.70, 0.75), Vector3(0.52 * s + 0.19, 1.70, 1.13), 0.50, 0.0)
		T.parte("detalle")
	# fachada central: portada de arquivoltas y ventanal
	T.parte("muro")
	E.cuerpo(Vector3(-0.30, 0.05, 0.76), Vector3(0.30, 1.16, 1.06))
	E.hastial(Vector3(0, 1.16, 1.06), X, Z, 0.30, 0.36)
	T.parte("detalle")
	for k in 3:
		E.arco(Vector3(0, 0.05, 1.06 + 0.022 * (2 - k)), X, Z, 0.46 - k * 0.075, 0.56 - k * 0.055, Estilo.NEGRO, false, "vidrio", CALIZA[(k + 1) % 4])
	E.arco(Vector3(0, 0.05, 1.106), X, Z, 0.25, 0.40, Piezas.EQUIPO, false, "equipo", CALIZA[2])
	E.placa("vidrio", Vector3(0, 0.25, 1.106), X, Z, 0.012, 0.36, 0.034, Estilo.NEGRO)
	T.torno("piedra", Transform3D(Basis(X, PI / 2), Vector3(0, 0.94, 1.075)), [[0.0, 0.17, 0.17], [0.02, 0.17, 0.17], [0.021, 0.13, 0.13]], CALIZA[2], 20) # rosetón
	T.torno("vidrio", Transform3D(Basis(X, PI / 2), Vector3(0, 0.94, 1.075)), [[0.012, 0.13, 0.13], [0.013, 0.001, 0.001]], Color(0.14, 0.20, 0.34), 20)
	for i in 8:
		var a := TAU * i / 8
		T.viga(Vector3(0, 0.94, 1.095), Vector3(cos(a) * 0.14, 0.94 + sin(a) * 0.14, 1.095), 0.016, CALIZA[2], "piedra")
		T.bola("vidrio", Transform3D(Basis(), Vector3(cos(a + 0.39) * 0.085, 0.94 + sin(a + 0.39) * 0.085, 1.092)), Vector3(0.022, 0.022, 0.004), [Color(0.60, 0.12, 0.10), Color(0.70, 0.52, 0.12)][i % 2], 7)
	E.placa("oro", Vector3(0, 1.60, 1.04), X, Z, 0.022, 0.16, 0.022, Estilo.ORO)
	E.placa("oro", Vector3(0, 1.62, 1.04), X, Z, 0.09, 0.022, 0.022, Estilo.ORO)
	# costado: ventanas, contrafuertes
	for i in 4:
		var z := -0.90 + i * 0.49
		if absf(z + 0.36) > 0.32:
			E.ventana(Vector3(0.672, 0.36, z), -Z, X, 0.18, 0.28)
			E.ventana(Vector3(0.335, 1.05, z), -Z, X, 0.15, 0.24)
	for z: float in [-1.10, -0.66, 0.10, 0.44, 0.74]:
		T.caja("piedra", Vector3(0.66, 0.05, z - 0.045), Vector3(0.75, 0.52, z + 0.045), T.tono(CALIZA[2], 0.05), 0.004)
	E.ventana(Vector3(0.995, 0.66, -0.36), -Z, X, 0.24, 0.44)
	E.tapiz(Vector3(-0.25, 0.80, 1.09), X, Z, 0.09, 0.40)
	E.tapiz(Vector3(0.25, 0.80, 1.09), X, Z, 0.09, 0.40)
	# claustro y cementerio
	for i in 5:
		T.caja("piedra", Vector3(1.02 + (i % 2) * 0.17, 0, 0.18 + i * 0.17), Vector3(1.09 + (i % 2) * 0.17, 0.13, 0.205 + i * 0.17), T.tono(Color(0.52, 0.51, 0.48), 0.08), 0.004)
	E.arbol(Vector3(1.16, 0, -1.10), 0.60, Color(0.15, 0.28, 0.10))
	E.arbol(Vector3(-1.18, 0, 0.70), 0.55, Color(0.17, 0.31, 0.10))
	E.pozo(Vector3(-1.12, 0, 1.16))
	_matas([Vector2(1.30, 1.22), Vector2(-1.32, 0.1), Vector2(1.34, -0.4), Vector2(0.90, 1.32)])
	T.andamio(Vector3(-0.8, 0, 1.17), Vector3(0.8, 0, 1.17), Z * 0.14, 1.1)


# --- Edad 4 ---


## Torrecilla ochavada con cúpula de cobre y veleta dorada.
func _torrecilla(c: Vector3, r: float, h: float) -> void:
	T.parte("muro")
	E.rollo(c, r, r, h, E.S.muro_c, "ladrillo", 0.044, 0.095)
	T.parte("detalle")
	for y: float in [h * 0.36, h * 0.70]:
		T.cilindro("cal", c + Y * y, r + 0.02, r + 0.02, 0.035, CALIZA[2], 16)
	T.cilindro("cal", c + Y * h, r + 0.035, r + 0.035, 0.05, CALIZA[2], 16)
	T.torno("acero", Transform3D(Basis(), c + Y * (h + 0.05)), [[0.0, r, r], [r * 0.5, r * 1.02, r * 1.02], [r * 1.0, r * 0.75, r * 0.75], [r * 1.4, r * 0.32, r * 0.32], [r * 2.2, 0.006, 0.006]], COBRE, 16)
	T.bola("oro", Transform3D(Basis(), c + Y * (h + 0.05 + r * 2.2)), Vector3.ONE * 0.026, Estilo.ORO, 8)


func _palacio() -> void:
	T.alto_muro = 1.1
	T.alto_techo = 1.8
	E.S.muro = "ladrillo"
	E.S.muro_c = [Color(0.50, 0.22, 0.14), Color(0.43, 0.185, 0.12), Color(0.54, 0.30, 0.20)]
	E.S.marco = Color(0.74, 0.67, 0.53)
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.36, 0, -1.30), Vector3(1.36, 0.04, 0.42), Color(0.52, 0.47, 0.38))
	T.caja("hoja", Vector3(-1.36, 0, 0.42), Vector3(1.36, 0.012, 1.38), Color(0.30, 0.44, 0.15))
	T.caja("tierra", Vector3(-0.24, 0.012, 0.42), Vector3(0.24, 0.018, 1.38), Color(0.62, 0.54, 0.40))
	# cuerpo principal y dos alas
	var cum := E.nave(Vector3(-1.22, 0.04, -1.10), Vector3(1.22, 0.92, -0.42), X, 1.0)
	E.nave(Vector3(-1.26, 0.04, -0.62), Vector3(-0.66, 0.86, 0.30), Z, 1.0)
	E.nave(Vector3(0.66, 0.04, -0.62), Vector3(1.26, 0.86, 0.30), Z, 1.0)
	# puerta monumental
	T.parte("muro")
	E.cuerpo(Vector3(-0.36, 0.04, -0.60), Vector3(0.36, 1.44, 0.10))
	T.parte("detalle")
	E.almenas(Vector3(-0.36, 1.44, -0.60), Vector3(0.36, 1.44, 0.10), 0.13, 0.02)
	for q: Vector2 in [Vector2(-0.36, -0.60), Vector2(0.36, -0.60), Vector2(-0.36, 0.10), Vector2(0.36, 0.10)]:
		_torrecilla(Vector3(q.x, 0.04, q.y), 0.115, 1.66)
	T.parte("detalle")
	E.arco(Vector3(0, 0.04, 0.115), X, Z, 0.34, 0.54, Piezas.EQUIPO, true, "equipo", CALIZA[2])
	E.placa("vidrio", Vector3(0, 0.27, 0.115), X, Z, 0.012, 0.46, 0.034, Estilo.NEGRO)
	for y: float in [0.16, 0.36]:
		E.placa("acero", Vector3(0, y, 0.115), X, Z, 0.30, 0.018, 0.036, Estilo.HIERRO)
	E.placa("cal", Vector3(0, 0.90, 0.115), X, Z, 0.36, 0.36, 0.016, CALIZA[2]) # mirador
	for i in 4:
		for j in 3:
			E.placa("vidrio", Vector3(-0.12 + i * 0.08, 0.79 + j * 0.105, 0.115), X, Z, 0.058, 0.085, 0.024, Color(0.14, 0.20, 0.26))
	E.reloj(Vector3(0, 1.24, 0.13), X, Z, 0.105)
	for s: float in [-1.0, 1.0]:
		var c := Vector3(0.96 * s, 0, 0.312)
		for y: float in [0.28, 0.62]:
			E.ventana(c + Y * y, X, Z, 0.26, 0.22)
		E.ventana(c + Y * 1.02, X, Z, 0.14, 0.16)
		E.tapiz(Vector3(0.96 * s, 0.80, 0.33), X, Z, 0.10, 0.12)
	for i in 3:
		for y: float in [0.28, 0.62]:
			E.ventana(Vector3(1.275, y, 0.12 - i * 0.30), -Z, X, 0.16, 0.22)
			if i < 2:
				E.ventana(Vector3(1.235, y, -0.76 - i * 0.24), -Z, X, 0.14, 0.22)
	T.caja("cal", Vector3(1.26, 0.45, -0.60), Vector3(1.285, 0.48, 0.31), CALIZA[2])
	for s: float in [-1.0, 1.0]:
		T.caja("cal", Vector3(0.96 * s - 0.31, 0.45, 0.30), Vector3(0.96 * s + 0.31, 0.48, 0.325), CALIZA[2])
	for x: float in [-1.0, -0.62, 0.62, 1.0]:
		E.chimenea(Vector3(x, cum - 0.20, -0.86), 0.42, 0.13, 2)
	P.humo(Vector3(-0.62, cum + 0.36, -0.86), 0.05)
	E.bandera(Vector3(0, 1.45, -0.25), 0.85)
	# jardín de setos recortados
	for s: float in [-1.0, 1.0]:
		var c := Vector3(0.80 * s, 0.012, 0.90)
		for q: Array in [[-0.44, 0.44, -0.36, -0.30], [-0.44, 0.44, 0.30, 0.36], [-0.44, -0.38, -0.36, 0.36], [0.38, 0.44, -0.36, 0.36], [-0.03, 0.03, -0.30, 0.30], [-0.38, 0.38, -0.03, 0.03]]:
			T.caja("hoja", c + Vector3(q[0], 0, q[2]), c + Vector3(q[1], 0.075, q[3]), T.tono(Color(0.17, 0.33, 0.10), 0.05), 0.006)
		for i in 4:
			var p := c + Vector3(-0.20 + 0.40 * (i % 2), 0.02, -0.165 + 0.33 * (i / 2))
			T.mata(p, 0.085, Color(0.24, 0.40, 0.12), 26, [Color(0.75, 0.12, 0.10), Color(0.90, 0.84, 0.76)][(i + i / 2) % 2])
		for z: float in [-0.33, 0.33]:
			T.cilindro("hoja", Vector3(0.34 * s, 0.012, 0.90 + z), 0.08, 0.004, 0.32, Color(0.15, 0.30, 0.09), 10, true)
	T.andamio(Vector3(-1.2, 0, 0.32), Vector3(1.2, 0, 0.32), Z * 0.16, 0.9)


# --- Edad 5 ---


## Bóveda de cañón acristalada desde `a` a lo largo de `eje`, con arcos de hierro.
func _boveda(a: Vector3, eje: Vector3, largo: float, r: float, tapa := true) -> void:
	var v := Z if eje == X else X
	var n := 12
	var m := int(round(largo / 0.115))
	T.parte("techo")
	for i in m:
		for k in n:
			var g := PI * k / n
			var h := PI * (k + 1) / n
			var o := a + eje * largo * i / m
			var o2 := a + eje * largo * (i + 1) / m
			var q := [o + v * cos(g) * r + Y * sin(g) * r, o2 + v * cos(g) * r + Y * sin(g) * r, o2 + v * cos(h) * r + Y * sin(h) * r, o + v * cos(h) * r + Y * sin(h) * r]
			var c := T.tono(Color(0.46, 0.64, 0.70), 0.09)
			T.cara("vidrio", q, c, q, 0.4)
			T.cara("vidrio", [q[3], q[2], q[1], q[0]], c, q, 0.4)
	for i in m + 1:
		for k in n:
			var g := PI * k / n
			var h := PI * (k + 1) / n
			var o := a + eje * largo * i / m
			T.viga(o + (v * cos(g) + Y * sin(g)) * (r + 0.006), o + (v * cos(h) + Y * sin(h)) * (r + 0.006), 0.026 if i % 4 == 0 else 0.013, Color(0.88, 0.89, 0.88), "cal")
	for k in range(1, n):
		var g := PI * k / n
		T.viga(a + (v * cos(g) + Y * sin(g)) * (r + 0.004), a + eje * largo + (v * cos(g) + Y * sin(g)) * (r + 0.004), 0.011, Color(0.88, 0.89, 0.88), "cal")
	if not tapa:
		return
	T.parte("detalle")
	var f := a + eje * (largo + 0.004) # testero en abanico
	for k in n:
		var g := PI * k / n
		var h := PI * (k + 1) / n
		for t: Array in [[f, f + (v * cos(g) + Y * sin(g)) * r, f + (v * cos(h) + Y * sin(h)) * r]]:
			var c := T.tono(Color(0.40, 0.58, 0.66), 0.10)
			T.cara("vidrio", t, c, t, 0.4)
			T.cara("vidrio", [t[2], t[1], t[0]], c, t, 0.4)
		T.viga(f + eje * 0.008, f + eje * 0.008 + (v * cos(g) + Y * sin(g)) * r, 0.014, Color(0.90, 0.91, 0.90), "cal")
	for q: float in [0.35, 0.68]:
		for k in n:
			var g := PI * k / n
			var h := PI * (k + 1) / n
			T.viga(f + eje * 0.010 + (v * cos(g) + Y * sin(g)) * r * q, f + eje * 0.010 + (v * cos(h) + Y * sin(h)) * r * q, 0.016, Color(0.90, 0.91, 0.90), "cal")


## Cuerpo de hierro y cristal con galerías.
func _galeria(a: Vector3, b: Vector3) -> void:
	T.parte("muro")
	T.caja("vidrio", a, b, Color(0.30, 0.46, 0.54))
	T.parte("detalle")
	var blanco := Color(0.88, 0.89, 0.88)
	for l: Array in [[Vector3(a.x, a.y, b.z), X, b.x - a.x, Z], [Vector3(b.x, a.y, b.z), -Z, b.z - a.z, X]]:
		var n := int(round(float(l[2]) / 0.115))
		for i in n + 1:
			var p: Vector3 = l[0] + l[1] * float(l[2]) * i / n + l[3] * 0.008
			T.viga(p, p + Y * (b.y - a.y), 0.022 if i % 3 == 0 else 0.013, blanco, "cal")
			if i < n: # arquillos de cada paño
				var m: Vector3 = l[0] + l[1] * float(l[2]) * (i + 0.5) / n + l[3] * 0.010 + Y * (b.y - a.y - 0.05)
				var w: float = float(l[2]) / n * 0.45
				T.viga(m - l[1] * w, m + Y * 0.032, 0.010, blanco, "cal")
				T.viga(m + l[1] * w, m + Y * 0.032, 0.010, blanco, "cal")
		for y: float in [0.0, 0.5, 1.0]:
			var h := lerpf(a.y + 0.02, b.y, y)
			T.viga(l[0] + l[3] * 0.010 + Y * (h - a.y), l[0] + l[1] * l[2] + l[3] * 0.010 + Y * (h - a.y), 0.026 if y != 0.5 else 0.018, blanco, "cal")
	T.parte("techo")
	T.caja("cal", Vector3(a.x - 0.015, b.y, a.z - 0.015), Vector3(b.x + 0.015, b.y + 0.025, b.z + 0.015), Color(0.74, 0.78, 0.78))
	T.parte("detalle")


func _cristal() -> void:
	T.alto_muro = 1.0
	T.alto_techo = 2.1
	T.parte("cimiento")
	T.caja("piedra", Vector3(-1.40, 0, -1.20), Vector3(1.40, 0.07, 0.62), Color(0.58, 0.54, 0.46))
	T.aparejo("piedra", Vector3(-1.40, 0, 0.62), X, Z, 2.80, 0.07, 0.07, 0.20, CALIZA, 0.012)
	T.aparejo("piedra", Vector3(1.40, 0, 0.62), -Z, X, 1.82, 0.07, 0.07, 0.20, CALIZA, 0.012)
	T.caja("hoja", Vector3(-1.40, 0, 0.62), Vector3(1.40, 0.012, 1.40), Color(0.30, 0.44, 0.15))
	_galeria(Vector3(-1.32, 0.07, -1.12), Vector3(1.32, 0.52, 0.42))
	_galeria(Vector3(-1.24, 0.54, -0.92), Vector3(1.24, 0.92, 0.20))
	_boveda(Vector3(-1.18, 0.94, -0.36), X, 2.36, 0.42)
	# crucero alto, con su gran testero hacia el jardín
	_galeria(Vector3(-0.44, 0.07, -1.16), Vector3(0.44, 1.26, 0.56))
	_boveda(Vector3(0, 1.28, -1.16), Z, 1.72, 0.44)
	T.parte("detalle")
	E.arco(Vector3(0, 0.07, 0.575), X, Z, 0.32, 0.46, Piezas.EQUIPO, false, "equipo", Color(0.88, 0.89, 0.88))
	E.placa("vidrio", Vector3(0, 0.27, 0.575), X, Z, 0.012, 0.42, 0.034, Estilo.NEGRO)
	for k in 3:
		T.caja("piedra", Vector3(-0.30 - k * 0.05, 0, 0.60), Vector3(0.30 + k * 0.05, 0.07 - k * 0.022, 0.70 + k * 0.06), CALIZA[k])
	for q: Vector3 in [Vector3(-0.44, 1.28, 0.56), Vector3(0.44, 1.28, 0.56), Vector3(1.24, 0.94, 0.20), Vector3(1.24, 0.94, -0.92), Vector3(1.32, 0.54, 0.42), Vector3(-1.32, 0.54, 0.42), Vector3(-1.24, 0.94, 0.20)]:
		E.bandera(q, 0.36, X, 0.17)
	E.bandera(Vector3(0, 1.72, 0.50), 0.46)
	E.tapiz(Vector3(-0.30, 1.10, 0.59), X, Z, 0.11, 0.40)
	E.tapiz(Vector3(0.30, 1.10, 0.59), X, Z, 0.11, 0.40)
	for s: float in [-1.0, 1.0]: # fuentes y parterres
		var c := Vector3(0.86 * s, 0.012, 1.00)
		T.cilindro("piedra", c, 0.25, 0.25, 0.06, CALIZA[2], 22)
		T.cilindro("vidrio", c + Y * 0.061, 0.215, 0.215, 0.003, Color(0.20, 0.42, 0.52), 22)
		T.cilindro("piedra", c + Y * 0.06, 0.04, 0.03, 0.12, CALIZA[2], 10)
		T.cilindro("piedra", c + Y * 0.18, 0.05, 0.10, 0.03, CALIZA[2], 14)
		T.torno("cal", Transform3D(Basis(), c + Y * 0.21), [[0.0, 0.012, 0.012], [0.12, 0.018, 0.018], [0.15, 0.002, 0.002]], Color(0.82, 0.90, 0.94), 8)
		for i in 10:
			var a := TAU * i / 10
			T.mata(c + Vector3(cos(a) * 0.35, 0.02, sin(a) * 0.31), 0.045, Color(0.22, 0.40, 0.11), 16, [Color(0.78, 0.14, 0.12), Color(0.90, 0.72, 0.16)][i % 2])
		E.farola(Vector3(0.36 * s, 0, 1.24))
	T.andamio(Vector3(-1.3, 0, 0.44), Vector3(-0.5, 0, 0.44), Z * 0.14, 0.9)


# --- Edad 6 ---


## Torre de comunicaciones: fuste cilíndrico acristalado, plataformas de antenas y mirador giratorio.
func _antena() -> void:
	T.alto_muro = 2.6
	T.alto_techo = 3.6
	E.solar(Vector3(-1.38, 0, -1.38), Vector3(1.38, 0, 1.38))
	var c := Vector3(-0.22, 0.03, -0.22)
	var vidrio := Color(0.16, 0.30, 0.38)
	T.parte("muro")
	E.cuerpo(Vector3(-1.16, 0.03, -1.16), Vector3(0.90, 0.46, 0.66))
	E.azotea(Vector3(-1.16, 0.46, -1.16), Vector3(0.90, 0.46, 0.66))
	T.parte("detalle")
	for i in 7:
		if i != 4:
			E.ventana(Vector3(-1.02 + i * 0.30, 0.27, 0.67), X, Z, 0.17, 0.20)
		if i < 6:
			E.ventana(Vector3(0.91, 0.27, 0.50 - i * 0.26), -Z, X, 0.15, 0.20)
	E.puerta(Vector3(0.18, 0.03, 0.67), X, Z, 0.26, 0.34)
	T.caja("equipo", Vector3(-0.04, 0.40, 0.66), Vector3(0.40, 0.44, 0.86), Piezas.EQUIPO)
	T.parte("muro")
	for f in 12: # plantas acristaladas
		var y := 0.46 + f * 0.165
		T.cilindro("vidrio", c + Y * y, 0.36, 0.36, 0.115, T.tono(vidrio, 0.08), 28)
		T.cilindro("cal", c + Y * (y + 0.115), 0.385, 0.385, 0.05, Color(0.76, 0.76, 0.74), 28)
		for i in 14:
			var a := TAU * i / 14
			var d := Vector3(cos(a), 0, sin(a)) * 0.366
			T.viga(c + d + Y * y, c + d + Y * (y + 0.115), 0.014, Color(0.80, 0.80, 0.78), "acero")
	T.parte("techo")
	var base := 2.44
	T.cilindro("cal", c + Y * base, 0.17, 0.17, 1.0, Color(0.70, 0.70, 0.68), 20)
	T.parte("detalle")
	for f in 4: # plataformas abiertas con antenas
		var y := base + 0.02 + f * 0.235
		T.cilindro("cal", c + Y * y, 0.34, 0.34, 0.028, Color(0.62, 0.62, 0.60), 24)
		for i in 7:
			var a := TAU * (i + 0.5 * (f % 2)) / 7 + 0.3
			var d := Vector3(cos(a), 0, sin(a))
			var t := Transform3D(Basis(Vector3(-d.z, 0, d.x), d, Vector3(-d.z, 0, d.x).cross(d)), c + d * 0.26 + Y * (y + 0.12))
			T.torno("cal", t, [[0.0, 0.03, 0.03], [0.05, 0.080, 0.080], [0.052, 0.074, 0.074], [0.03, 0.004, 0.004]], Color(0.86, 0.86, 0.84), 14)
	T.parte("techo")
	var m := base + 0.98
	T.cilindro("cal", c + Y * m, 0.30, 0.46, 0.09, Color(0.66, 0.66, 0.64), 28)
	T.cilindro("equipo", c + Y * (m + 0.09), 0.475, 0.475, 0.07, Piezas.EQUIPO, 28)
	T.cilindro("vidrio", c + Y * (m + 0.16), 0.455, 0.455, 0.13, vidrio, 28)
	T.cilindro("cal", c + Y * (m + 0.29), 0.48, 0.48, 0.05, Color(0.80, 0.80, 0.78), 28)
	T.cilindro("cal", c + Y * (m + 0.34), 0.34, 0.32, 0.14, Color(0.70, 0.70, 0.68), 24)
	T.parte("detalle")
	for i in 20:
		var a := TAU * i / 20
		var d := Vector3(cos(a), 0, sin(a)) * 0.462
		T.viga(c + d + Y * (m + 0.16), c + d + Y * (m + 0.29), 0.013, Color(0.82, 0.82, 0.80), "acero")
	var o := c + Y * (m + 0.48)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		T.viga(o + Vector3(q.x * 0.07, 0, q.y * 0.07), o + Vector3(q.x * 0.02, 0.62, q.y * 0.02), 0.018, Color(0.78, 0.78, 0.78), "acero")
	for i in 5:
		var w := lerpf(0.07, 0.02, i / 5.0)
		T.viga(o + Vector3(-w, 0.62 * i / 5.0, w), o + Vector3(w, 0.62 * (i + 1) / 5.0, w), 0.011, Color(0.78, 0.78, 0.78), "acero")
		T.viga(o + Vector3(w, 0.62 * i / 5.0, w), o + Vector3(w, 0.62 * (i + 1) / 5.0, -w), 0.011, Color(0.78, 0.78, 0.78), "acero")
	T.bloque("luz", Transform3D(Basis(), o + Y * 0.65), Vector3.ONE * 0.045, Color(1.0, 0.15, 0.08))
	# plaza
	for i in 3:
		E.farola(Vector3(-1.10 + i * 0.86, 0, 1.24))
	for q: Vector2 in [Vector2(1.16, -1.14), Vector2(1.16, -0.30), Vector2(1.16, 0.54)]:
		T.caja("cal", Vector3(q.x - 0.12, 0.03, q.y - 0.12), Vector3(q.x + 0.12, 0.09, q.y + 0.12), Color(0.70, 0.69, 0.66))
		E.arbol(Vector3(q.x, 0.08, q.y), 0.42)
	P.coche(Vector3(-0.62, 0.03, 1.06))
	E.bandera(Vector3(0.72, 0.03, 1.12), 0.70)
