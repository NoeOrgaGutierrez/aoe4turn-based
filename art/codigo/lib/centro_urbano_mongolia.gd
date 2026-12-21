extends RefCounted

const B := preload("res://art/codigo/lib/centros_culturales.gd")
const Lienzo := B.Lienzo
const E := B.E
const A := B.A
const Recinto := preload("res://art/codigo/lib/recinto_urbano.gd")


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var l := Recinto.new(192, 192, Vector2(96, 144))
	var m := B.materiales(l)
	l.principal("mongolia", edad)
	var f := 3 if clave.ends_with("_anim") else i
	var t := i if clave.ends_with("_anim") else 0
	match edad:
		1: _refugio_estepa(l, m, f, t)
		2: _ger(l, m, f, t)
		3: _orda(l, m, f, t)
		4: _casa_kanato(l, m, f, t)
		5: _administracion_autonoma(l, m, f, t)
		6: _sede_moderna(l, m, f, t)
	l.completar(m, "mongolia", edad, f, t)
	return l


static func _refugio_estepa(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.circular(l, m, f, -0.18, -0.12, 31.0, 10.0, "piel", "piel_cono", 71.0)
	B.muro(l, m, f, -0.05, 0.67, 0.31, 0.77, 21.0, "piel")
	B.tejado(l, m, f, -0.09, 0.71, 0.29, 0.80, 22.0, 36.0, "piel_clara", false, "piel")
	if f >= 2:
		for x: float in [-0.33, -0.03]:
			A.poste(l, x, -0.12, 66.0, 81.0, 0.8, m["rollizo_liso"], "varas")
	B.panel(l, m, 0.31, 0.79)
	if f == 3:
		B.puerta(l, m, 0.31, 0.80, 20.0)
		A.hoguera(l, m, -0.36, 0.89, t, true, 0.5)
		A.sacos(l, m, [[0.92, 0.24], [0.89, 0.49]])


static func _ger(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.circular(l, m, f, 0.0, 0.0, 43.0, 28.0, "fieltro", "fieltro", 53.0)
	if f > 0:
		for j in 16:
			var a := float(j) * TAU / 16.0
			var x := cos(a) * 0.95
			var y := sin(a) * 0.95
			if f == 2:
				B.viga(l, m, Vector3(x, y, 4), Vector3(x, y, 28), "madera_lisa", 0.65)
	if f == 3:
		A.giro(l, 0.0, 0.0, 20.0, [[0.0, 43.5], [2.0, 43.5]], m["laca"], "cinturon")
		A.giro(l, 0.0, 0.0, 51.0, [[0.0, 6.0], [3.0, 6.0]], m["madera_oscura"], "toono")
		B.muro(l, m, 3, -0.18, 0.18, 0.82, 1.02, 28.0, "madera_lisa")
		B.puerta(l, m, 0.0, 1.04, 26.0)
		B.humo(l, m, 0.0, 0.0, 55.0, t)
		A.tinaja(l, m, 0.54, 0.93, 0.8)
	B.panel(l, m, 0.0, 1.04)


static func _orda(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.circular(l, m, f, 0.0, -0.10, 46.0, 37.0, "fieltro", "fieltro", 72.0)
	if f >= 2:
		A.giro(l, 0.0, -0.10, 67.0, [[0.0, 12.0], [10.0, 12.0]], m["laca"], "linterna")
		if f == 3:
			B.anillos(l, m, 0.0, -0.10, 77.0, 15.0, "fieltro", [[0.0, 1.0], [10.0, 0.05]])
	B.muro(l, m, f, -0.29, 0.29, 0.71, 1.08, 33.0, "laca")
	B.pabellon(l, m, f, 0.0, 0.90, 0.33, 0.23, 34.0, 46.0, "fieltro")
	B.panel(l, m, 0.0, 1.10)
	if f == 3:
		for z: float in [9.0, 28.0]:
			A.giro(l, 0.0, -0.10, z, [[0.0, 46.5], [3.0, 46.5]], m["laca"], "ribete")
		B.puerta(l, m, 0.0, 1.11, 29.0)
		for x: float in [-0.23, 0.23]:
			E.hueco(l, true, x, 0.025, 9.0, 29.0, m["bronce"], "talla", 1.12)
		A.sacos(l, m, [[-0.64, 0.92], [-0.82, 0.77]])
		B.humo(l, m, 0.0, -0.10, 88.0, t)


static func _casa_kanato(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -1.0, 1.0, -0.64, 0.64, 44.0, "adobe")
	B.muro(l, m, f, -0.60, 0.60, -0.48, 0.20, 67.0, "cal")
	B.oriental(l, m, f, 0.0, -0.14, 0.76, 0.51, 68.0, 88.0, "cobre")
	if f >= 2:
		E.caja(l, -1.04, 1.04, -0.68, 0.68, 44.0, 48.0, m["laca"], "cornisa")
		if f == 3:
			A.almenas(l, m, -1.04, 1.04, -0.68, 0.68, 48.0, "adobe", 4.0, 0.30)
	B.panel(l, m, 0.0, 0.66)
	if f == 3:
		B.puerta(l, m, 0.0, 0.67, 31.0)
		B.ventanas(l, m, [-0.65, 0.65], 0.67, 21.0, 13.0, "laca")
		B.ventanas(l, m, [-0.32, 0.32], 0.22, 50.0, 10.0, "laca")
		for y: float in [-0.31, 0.26]:
			A.ventana(l, m, false, y, 0.07, 23.0, 36.0, 1.02, "cristal_vano", "laca")
		B.indicador(l, m, 0.23, 0.68, 21.0, t)


static func _administracion_autonoma(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.97, 0.97, -0.65, 0.65, 42.0, "cal", 9.0)
	B.muro(l, m, f, -0.67, 0.67, -0.50, 0.36, 65.0, "cal", 9.0)
	if f >= 2:
		E.caja(l, -1.02, 1.02, -0.70, 0.70, 42.0, 48.0, m["laca"], "friso")
		E.caja(l, -0.73, 0.73, -0.55, 0.41, 65.0, 72.0, m["laca"], "friso")
		B.oriental(l, m, f, 0.0, -0.07, 0.82, 0.56, 73.0, 88.0, "bronce")
	B.panel(l, m, 0.0, 0.67)
	if f == 3:
		B.puerta(l, m, 0.0, 0.68, 31.0)
		B.ventanas(l, m, [-0.70, -0.37, 0.37, 0.70], 0.68, 20.0, 12.0, "laca")
		B.ventanas(l, m, [-0.37, 0.0, 0.37], 0.38, 50.0, 10.0, "laca")
		for y: float in [-0.32, 0.20]:
			A.ventana(l, m, false, y, 0.075, 21.0, 34.0, 0.99, "cristal_vano", "laca")
		E.caja(l, -0.26, 0.26, 0.69, 0.98, 0.0, 5.0, m["piedra"], "escalinata")
		B.indicador(l, m, 0.22, 0.69, 21.0, t)


static func _sede_moderna(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -1.09, 1.09, -0.59, 0.59, 49.0, "piedra_clara", 8.0)
	if f >= 2:
		E.caja(l, -1.14, 1.14, -0.64, 0.64, 49.0, 54.0, m["piedra_clara"], "cornisa")
		A.giro(l, 0.0, -0.15, 54.0, [[0.0, 23.0], [11.0, 23.0]], m["piedra_clara"], "tambor")
		if f == 3:
			B.anillos(l, m, 0.0, -0.15, 65.0, 26.0, "cristal",
				[[0.0, 1.0], [12.0, 0.86], [22.0, 0.45], [26.0, 0.06]])
	B.columnas(l, m, f, [-0.86, -0.52, -0.18, 0.18, 0.52, 0.86], 0.80, 8.0, 44.0)
	if f >= 2:
		E.caja(l, -1.03, 1.03, 0.61, 0.95, 44.0, 48.0, m["piedra_clara"], "portico")
	B.panel(l, m, 0.0, 0.61)
	if f == 3:
		E.hueco(l, true, 0.0, 1.01, 14.0, 42.0, m["cristal_vano"], "fachada", 0.61)
		B.puerta(l, m, 0.0, 0.63, 32.0)
		B.jardin(l, m, -0.80, 1.10)
		B.jardin(l, m, 0.80, 1.10)
		B.indicador(l, m, 0.23, 0.64, 21.0, t)
