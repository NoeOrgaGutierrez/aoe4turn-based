extends RefCounted

const B := preload("res://art/codigo/lib/centros_culturales.gd")
const Lienzo := B.Lienzo
const E := B.E
const A := B.A
const Recinto := preload("res://art/codigo/lib/recinto_urbano.gd")


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var l := Recinto.new(192, 192, Vector2(96, 144))
	var m := B.materiales(l)
	l.principal("china", edad)
	var f := 3 if clave.ends_with("_anim") else i
	var t := i if clave.ends_with("_anim") else 0
	match edad:
		1: _yangshao(l, m, f, t)
		2: _shang(l, m, f, t)
		3: _tang_song(l, m, f, t)
		4: _ming(l, m, f, t)
		5: _republica(l, m, f, t)
		6: _sede_civica(l, m, f, t)
	l.completar(m, "china", edad, f, t)
	return l


static func _yangshao(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.circular(l, m, f, 0.0, -0.07, 41.0, 15.0, "adobe", "paja_radial", 59.0)
	B.muro(l, m, f, -0.19, 0.19, 0.69, 1.03, 21.0, "adobe")
	B.tejado(l, m, f, -0.23, 0.23, 0.68, 1.06, 22.0, 34.0, "paja", false, "adobe")
	B.panel(l, m, 0.0, 1.05)
	if f == 3:
		B.puerta(l, m, 0.0, 1.06, 19.0)
		A.tinaja(l, m, -0.55, 0.88, 0.85)
		A.tinaja(l, m, -0.76, 0.72, 0.60)
		A.hoguera(l, m, 0.60, 0.90, t, true, 0.45)


static func _shang(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	E.caja(l, -1.02, 1.02, -0.73, 0.73, 0.0, 9.0, m["adobe"], "plataforma_tierra")
	B.muro(l, m, f, -0.79, 0.79, -0.51, 0.51, 42.0, "adobe", 9.0)
	if f > 0:
		for x: float in [-0.84, -0.42, 0.0, 0.42, 0.84]:
			A.poste(l, x, 0.60, 9.0, B.altura(f, 44.0, 9.0), 1.5, m["rollizo_liso"], "poste")
	B.pabellon(l, m, f, 0.0, 0.0, 1.04, 0.76, 45.0, 74.0, "paja")
	E.caja(l, -0.36, 0.36, 0.74, 0.96, 0.0, 5.0, m["adobe"], "rampa")
	B.panel(l, m, 0.0, 0.53)
	if f == 3:
		B.puerta(l, m, 0.0, 0.54, 33.0)
		for x: float in [-0.54, 0.54]:
			A.ventana(l, m, true, x, 0.11, 24.0, 36.0, 0.54, "vano", "madera_lisa")
		A.tinaja(l, m, 0.77, 0.93, 0.75)
		B.humo(l, m, 0.0, 0.0, 75.0, t)


static func _tang_song(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	E.caja(l, -1.04, 1.04, -0.76, 0.76, 0.0, 9.0, m["piedra_clara"], "terraza")
	B.muro(l, m, f, -0.78, 0.78, -0.48, 0.48, 46.0, "cal", 9.0)
	B.columnas(l, m, f, [-0.87, -0.45, 0.0, 0.45, 0.87], 0.64, 9.0, 47.0, "laca")
	B.oriental(l, m, f, 0.0, 0.0, 1.10, 0.82, 48.0, 72.0)
	if f >= 2:
		E.caja(l, -0.49, 0.49, -0.19, 0.19, 69.0, 77.0, m["laca"], "claristorio")
	B.oriental(l, m, f, 0.0, 0.0, 0.78, 0.44, 78.0, 94.0)
	B.panel(l, m, 0.0, 0.50)
	if f == 3:
		B.puerta(l, m, 0.0, 0.51, 35.0)
		B.ventanas(l, m, [-0.53, 0.53], 0.51, 24.0, 15.0, "laca", 0.11)
		for x: float in [-0.87, -0.45, 0.0, 0.45, 0.87]:
			E.caja(l, x - 0.10, x + 0.10, 0.52, 0.72, 43.0, 47.0, m["laca"], "mensula")
		A.tinaja(l, m, -0.89, 0.93, 0.8)
		B.indicador(l, m, 0.21, 0.52, 22.0, t)


static func _ming(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	E.caja(l, -1.12, 1.12, -0.78, 0.91, 0.0, 8.0, m["piedra_clara"], "patio")
	B.muro(l, m, f, -0.95, 0.95, -0.60, 0.28, 62.0, "laca", 8.0)
	B.oriental(l, m, f, 0.0, -0.16, 1.13, 0.64, 63.0, 92.0, "cobre")
	B.muro(l, m, f, -0.36, 0.36, 0.35, 0.88, 34.0, "laca", 8.0)
	B.oriental(l, m, f, 0.0, 0.61, 0.53, 0.43, 35.0, 53.0, "cobre")
	if f > 0:
		for x: float in [-0.99, 0.99]:
			E.caja(l, x - 0.06, x + 0.06, 0.25, 0.87, 8.0, B.altura(f, 21.0, 8.0),
				m["laca"], "muro_patio")
	B.panel(l, m, 0.0, 0.90)
	if f == 3:
		B.puerta(l, m, 0.0, 0.91, 31.0)
		B.ventanas(l, m, [-0.67, -0.30, 0.30, 0.67], 0.30, 40.0, 14.0, "bronce")
		E.hueco(l, true, 0.0, 0.17, 51.0, 58.0, m["bronce"], "placa", 0.31)
		B.indicador(l, m, 0.25, 0.92, 22.0, t)


static func _republica(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.94, 0.94, -0.61, 0.61, 57.0, "piedra")
	B.tejado(l, m, f, -0.98, 0.98, -0.65, 0.65, 58.0, 79.0, "teja_gris", true, "cal")
	for x: float in [-0.92, 0.92]:
		B.muro(l, m, f, x - 0.06, x + 0.06, -0.61, 0.61, 76.0, "cal")
		if f >= 2:
			E.caja(l, x - 0.07, x + 0.07, -0.28, 0.28, 76.0, 87.0, m["cal"], "hastial_escalonado")
	B.columnas(l, m, f, [-0.73, -0.25, 0.25, 0.73], 0.94, 4.0, 31.0, "piedra_clara")
	B.tejado(l, m, f, -0.98, 0.98, 0.61, 1.0, 32.0, 39.0, "teja_gris", true, "cal")
	B.panel(l, m, 0.0, 0.63)
	if f == 3:
		B.puerta(l, m, 0.0, 0.64)
		B.ventanas(l, m, [-0.63, -0.22, 0.22, 0.63], 0.64, 37.0, 14.0, "madera_oscura")
		B.indicador(l, m, 0.08, 0.68, 16.0, t)
		A.tinaja(l, m, 0.85, 1.07, 0.65)


static func _sede_civica(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -1.08, 1.08, -0.58, 0.58, 46.0, "hormigon")
	B.columnas(l, m, f, [-0.90, -0.45, 0.0, 0.45, 0.90], 0.73, 4.0, 48.0, "piedra_clara")
	B.oriental(l, m, f, 0.0, 0.0, 1.18, 0.82, 49.0, 69.0, "chapa")
	B.panel(l, m, 0.0, 0.60)
	if f == 3:
		E.hueco(l, true, 0.0, 1.01, 13.0, 43.0, m["cristal"], "fachada", 0.60)
		E.hueco(l, false, 0.0, 0.52, 13.0, 43.0, m["cristal"], "fachada", 1.10)
		for x: float in [-0.87, -0.60, -0.30, 0.0, 0.30, 0.60, 0.87]:
			A.poste(l, x, 0.62, 13.0, 43.0, 0.65, m["hierro"], "montante")
		B.puerta(l, m, 0.0, 0.64, 30.0)
		E.caja(l, -0.37, 0.37, 0.75, 1.04, 0.0, 5.0, m["laca"], "escalinata")
		B.jardin(l, m, -0.82, 0.99)
		B.indicador(l, m, 0.22, 0.65, 22.0, t)
