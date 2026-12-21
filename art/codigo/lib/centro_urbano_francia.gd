extends RefCounted

const B := preload("res://art/codigo/lib/centros_culturales.gd")
const Lienzo := B.Lienzo
const E := B.E
const A := B.A
const Recinto := preload("res://art/codigo/lib/recinto_urbano.gd")


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var l := Recinto.new(192, 192, Vector2(96, 144))
	var m := B.materiales(l)
	l.principal("francia", edad)
	var f := 3 if clave.ends_with("_anim") else i
	var t := i if clave.ends_with("_anim") else 0
	match edad:
		1: _abrigo_galo(l, m, f, t)
		2: _salon_galo(l, m, f, t)
		3: _beffroi(l, m, f, t)
		4: _hotel_de_ville(l, m, f, t)
		5: _mairie(l, m, f, t)
		6: _casa_civica(l, m, f, t)
	l.completar(m, "francia", edad, f, t)
	return l


static func _abrigo_galo(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.90, 0.88, -0.60, 0.60, 22.0, "roca")
	if f >= 2:
		for x: float in [-0.83, -0.28, 0.28, 0.83]:
			B.viga(l, m, Vector3(x, -0.62, 23), Vector3(x, 0.65, 44), "rollizo_liso", 1.4)
		if f == 3:
			l.cara([Lienzo.casilla(-0.94, -0.68, 23), Lienzo.casilla(0.92, -0.68, 23),
				Lienzo.casilla(0.92, 0.71, 46), Lienzo.casilla(-0.94, 0.71, 46)],
				m["piel_clara"], "toldo")
	B.columnas(l, m, f, [-0.83, 0.83], 0.63, 4.0, 44.0, "rollizo_liso")
	B.panel(l, m, -0.35, 0.62)
	if f == 3:
		E.hueco(l, true, 0.0, 0.86, 20.0, 43.0, m["piel"], "cerramiento", 0.62)
		l.cara([Lienzo.casilla(0.90, -0.60, 22), Lienzo.casilla(0.90, 0.60, 22),
			Lienzo.casilla(0.90, 0.60, 43), Lienzo.casilla(0.90, -0.60, 23)],
			m["piel"], "cerramiento")
		B.puerta(l, m, -0.28, 0.64, 34.0)
		A.rocas(l, [[-0.98, -0.27, 8.0], [-0.93, 0.32, 6.0], [0.95, -0.2, 7.0]], m["roca"])
		A.hoguera(l, m, 0.40, 0.79, t, true, 0.5)
		E.troncos(l, -0.90, -0.49, 0.90, m["madera_lisa"])


static func _salon_galo(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.94, 0.94, -0.61, 0.61, 33.0, "adobe")
	B.pabellon(l, m, f, 0.0, 0.0, 1.03, 0.70, 34.0, 80.0, "paja")
	if f > 0:
		for x: float in [-0.87, -0.44, 0.0, 0.44, 0.87]:
			A.poste(l, x, 0.63, 4.0, B.altura(f, 33.0), 1.1, m["madera_lisa"], "entramado")
	B.panel(l, m, 0.0, 0.65)
	if f == 3:
		B.puerta(l, m, 0.0, 0.66, 27.0)
		for x: float in [-0.61, 0.61]:
			A.ventana(l, m, true, x, 0.08, 16.0, 25.0, 0.66, "vano", "madera_lisa", false)
		A.tinaja(l, m, 0.73, 0.91)
		E.troncos(l, -0.88, -0.42, 0.90, m["madera_lisa"])
		B.humo(l, m, 0.0, 0.0, 81.0, t)


static func _beffroi(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.96, 0.93, -0.62, 0.62, 43.0, "piedra_clara")
	B.tejado(l, m, f, -1.0, 0.97, -0.66, 0.66, 44.0, 76.0, "pizarra", true, "piedra_clara")
	B.muro(l, m, f, -0.83, -0.27, 0.08, 0.65, 87.0, "piedra")
	B.pabellon(l, m, f, -0.55, 0.36, 0.34, 0.34, 88.0, 121.0, "pizarra")
	B.panel(l, m, 0.19, 0.64)
	if f == 3:
		B.puerta(l, m, 0.19, 0.66, 30.0)
		B.ventanas(l, m, [0.60], 0.65, 20.0, 16.0)
		A.ventana(l, m, true, -0.55, 0.10, 60.0, 78.0, 0.67, "vano", "piedra_clara", false)
		A.ventana(l, m, false, 0.0, 0.09, 21.0, 37.0, 0.95, "vano", "piedra_clara", false)
		for x: float in [-0.82, -0.29]:
			E.caja(l, x - 0.035, x + 0.035, 0.65, 0.71, 4.0, 85.0, m["piedra_clara"], "cantonera")
		A.chimenea(l, m, 0.57, -0.23, 0.08, 45.0, 79.0, "piedra")
		B.humo(l, m, 0.57, -0.23, 80.0, t)


static func _hotel_de_ville(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.95, 0.95, -0.63, 0.63, 53.0, "piedra_clara")
	B.tejado(l, m, f, -0.97, 0.97, -0.66, 0.66, 54.0, 70.0, "pizarra", true, "piedra_clara")
	for x: float in [-0.68, 0.68]:
		B.muro(l, m, f, x - 0.29, x + 0.29, -0.58, 0.73, 62.0, "cal")
		B.mansarda(l, m, f, x - 0.33, x + 0.33, -0.62, 0.77, 63.0, 89.0)
	B.panel(l, m, 0.0, 0.65)
	if f == 3:
		B.puerta(l, m, 0.0, 0.66)
		for x: float in [-0.68, 0.68]:
			B.ventanas(l, m, [x], 0.75, 37.0, 17.0)
			B.ventanas(l, m, [x], 0.75, 12.0, 16.0)
			E.caja(l, x - 0.10, x + 0.10, 0.47, 0.66, 69.0, 80.0, m["cal"], "buhardilla")
			A.ventana(l, m, true, x, 0.055, 71.0, 77.0, 0.68)
		A.reloj(l, m, true, 0.0, 44.0, 0.67, 5.0)
		for y: float in [-0.30, 0.29]:
			A.ventana(l, m, false, y, 0.08, 36.0, 53.0, 0.99)
		B.indicador(l, m, 0.22, 0.68, 20.0, t)


static func _mairie(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -1.05, 1.05, -0.55, 0.55, 66.0, "piedra_clara")
	B.mansarda(l, m, f, -1.10, 1.10, -0.60, 0.60, 67.0, 90.0)
	B.panel(l, m, 0.0, 0.57)
	if f == 3:
		B.puerta(l, m, 0.0, 0.58, 27.0)
		for z: float in [34.0, 53.0]:
			B.ventanas(l, m, [-0.80, -0.40, 0.0, 0.40, 0.80], 0.58, z, 11.0)
		B.ventanas(l, m, [-0.80, -0.40, 0.40, 0.80], 0.58, 10.0, 15.0)
		for x: float in [-0.71, 0.0, 0.71]:
			E.caja(l, x - 0.10, x + 0.10, 0.34, 0.53, 73.0, 84.0, m["cal"], "lucarna")
			A.ventana(l, m, true, x, 0.055, 75.0, 81.0, 0.55)
		E.caja(l, -1.08, 1.08, 0.55, 0.72, 30.0, 33.0, m["piedra_lisa"], "balcon")
		B.viga(l, m, Vector3(-1.02, 0.71, 41), Vector3(1.02, 0.71, 41), "hierro_fino", 0.7)
		for j in 15:
			A.poste(l, -0.98 + j * 0.14, 0.71, 33.0, 41.0, 0.45, m["hierro_fino"], "barandilla")
		A.chimenea(l, m, -0.77, -0.30, 0.07, 68.0, 98.0, "ladrillo")
		B.humo(l, m, -0.77, -0.30, 99.0, t)


static func _casa_civica(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -1.01, -0.18, -0.65, 0.66, 48.0, "piedra_clara")
	B.muro(l, m, f, -0.12, 0.92, -0.62, 0.62, 40.0, "hormigon")
	if f >= 2:
		E.caja(l, -1.05, -0.14, -0.69, 0.70, 48.0, 52.0, m["hormigon"], "azotea")
		for x: float in [-0.08, 0.40, 0.88]:
			for s: float in [-1.0, 1.0]:
				B.viga(l, m, Vector3(x, s * 0.66, 40), Vector3(x, s * 0.39, 61), "hierro", 1.1)
				B.viga(l, m, Vector3(x, s * 0.39, 61), Vector3(x, 0, 68), "hierro", 1.1)
		if f == 3:
			for s: float in [-1.0, 1.0]:
				l.cara([Lienzo.casilla(-0.10, s * 0.67, 40), Lienzo.casilla(0.94, s * 0.67, 40),
					Lienzo.casilla(0.94, s * 0.40, 61), Lienzo.casilla(-0.10, s * 0.40, 61)],
					m["cristal"], "voute")
				l.cara([Lienzo.casilla(-0.10, s * 0.40, 61), Lienzo.casilla(0.94, s * 0.40, 61),
					Lienzo.casilla(0.94, 0, 68), Lienzo.casilla(-0.10, 0, 68)], m["cristal"], "voute")
	B.panel(l, m, -0.57, 0.68)
	if f == 3:
		E.hueco(l, true, 0.39, 0.49, 9.0, 39.0, m["cristal"], "galerie", 0.64)
		E.hueco(l, false, 0.0, 0.58, 9.0, 40.0, m["cristal"], "galerie", 0.94)
		l.cara([Lienzo.casilla(0.96, -0.66, 40), Lienzo.casilla(0.96, 0.66, 40),
			Lienzo.casilla(0.96, 0.39, 61), Lienzo.casilla(0.96, 0, 68),
			Lienzo.casilla(0.96, -0.39, 61)], m["cristal"], "testero")
		B.puerta(l, m, -0.57, 0.69)
		E.caja(l, -0.88, -0.25, 0.68, 0.97, 30.0, 33.0, m["equipo"], "auvent")
		B.ventanas(l, m, [-0.80, -0.35], 0.69, 35.0, 8.0)
		B.indicador(l, m, -0.33, 0.70, 20.0, t)
		B.jardin(l, m, 0.53, 0.99)
