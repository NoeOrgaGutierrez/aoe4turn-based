extends RefCounted

const B := preload("res://art/codigo/lib/centros_culturales.gd")
const Lienzo := B.Lienzo
const E := B.E
const A := B.A
const Recinto := preload("res://art/codigo/lib/recinto_urbano.gd")


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var l := Recinto.new(192, 192, Vector2(96, 144))
	var m := B.materiales(l)
	l.principal("eeuu", edad)
	var f := 3 if clave.ends_with("_anim") else i
	var t := i if clave.ends_with("_anim") else 0
	match edad:
		1: _casa_larga(l, m, f, t)
		2: _consejo_tierra(l, m, f, t)
		3: _asamblea_costera(l, m, f, t)
		4: _cabildo_colonial(l, m, f, t)
		5: _ayuntamiento_frontera(l, m, f, t)
		6: _centro_civico(l, m, f, t)
	l.completar(m, "eeuu", edad, f, t)
	return l


static func _casa_larga(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -1.05, 1.05, -0.48, 0.48, 26.0, "madera")
	if f >= 2:
		for x: float in [-0.94, -0.47, 0.0, 0.47, 0.94]:
			for s: float in [-1.0, 1.0]:
				B.viga(l, m, Vector3(x, s * 0.49, 25), Vector3(x, s * 0.32, 45), "rollizo_liso")
				B.viga(l, m, Vector3(x, s * 0.32, 45), Vector3(x, 0, 51), "rollizo_liso")
	if f == 3:
		for s: float in [-1.0, 1.0]:
			l.cara([Lienzo.casilla(-1.07, s * 0.51, 24), Lienzo.casilla(1.07, s * 0.51, 24),
				Lienzo.casilla(1.07, s * 0.34, 44), Lienzo.casilla(-1.07, s * 0.34, 44)],
				m["piel"], "corteza")
			l.cara([Lienzo.casilla(-1.07, s * 0.34, 44), Lienzo.casilla(1.07, s * 0.34, 44),
				Lienzo.casilla(1.07, 0, 52), Lienzo.casilla(-1.07, 0, 52)], m["piel"], "corteza")
		l.cara([Lienzo.casilla(1.05, -0.49, 24), Lienzo.casilla(1.05, 0.49, 24),
			Lienzo.casilla(1.05, 0.34, 44), Lienzo.casilla(1.05, 0, 52),
			Lienzo.casilla(1.05, -0.34, 44)], m["madera"], "testero")
		B.puerta(l, m, 0.0, 0.50, 23.0)
		A.hoguera(l, m, -0.55, 0.87, t, true, 0.5)
		A.tinaja(l, m, 0.60, 0.86, 0.7)
	B.panel(l, m, 0.0, 0.50)


static func _consejo_tierra(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	E.caja(l, -1.04, 1.04, -0.80, 0.80, 0.0, 8.0, m["tierra"], "terraplen")
	B.muro(l, m, f, -0.86, 0.86, -0.65, 0.65, 29.0, "adobe", 8.0)
	B.pabellon(l, m, f, 0.0, 0.0, 0.94, 0.73, 30.0, 55.0, "tierra")
	B.muro(l, m, f, -0.25, 0.25, 0.65, 1.08, 24.0, "rollizo", 8.0)
	B.tejado(l, m, f, -0.29, 0.29, 0.63, 1.10, 25.0, 30.0, "madera", false, "rollizo")
	B.panel(l, m, 0.0, 1.10)
	if f == 3:
		B.puerta(l, m, 0.0, 1.11, 22.0)
		A.giro(l, 0.0, 0.0, 52.0, [[0.0, 4.0], [5.0, 4.0]], m["madera_oscura"], "respiradero")
		B.humo(l, m, 0.0, 0.0, 58.0, t)
		for x: float in [-0.65, 0.65]:
			A.poste(l, x, 0.62, 8.0, 30.0, 1.8, m["rollizo_liso"], "soporte")
		A.tinaja(l, m, -0.55, 0.96)


static func _asamblea_costera(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.97, 0.97, -0.58, 0.58, 49.0, "madera")
	B.tejado(l, m, f, -1.01, 1.01, -0.62, 0.62, 50.0, 83.0, "madera_oscura", true, "madera")
	B.columnas(l, m, f, [-0.77, -0.25, 0.25, 0.77], 0.94, 4.0, 29.0, "madera_lisa")
	B.tejado(l, m, f, -1.01, 1.01, 0.59, 0.99, 30.0, 37.0, "madera_oscura", true, "madera")
	B.panel(l, m, 0.0, 0.60)
	if f == 3:
		B.puerta(l, m, 0.0, 0.61)
		B.ventanas(l, m, [-0.63, 0.63], 0.61, 29.0, 14.0, "cal")
		for y: float in [-0.28, 0.23]:
			A.ventana(l, m, false, y, 0.075, 19.0, 38.0, 0.99, "cristal_vano", "cal")
		A.chimenea(l, m, -0.66, -0.24, 0.09, 51.0, 83.0, "piedra")
		B.humo(l, m, -0.66, -0.24, 84.0, t)


static func _cabildo_colonial(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.95, 0.95, -0.63, 0.63, 57.0, "ladrillo")
	B.tejado(l, m, f, -1.0, 1.0, -0.67, 0.67, 58.0, 78.0, "pizarra", true, "ladrillo")
	B.muro(l, m, f, -0.18, 0.18, -0.18, 0.18, 94.0, "cal")
	B.pabellon(l, m, f, 0.0, 0.0, 0.23, 0.23, 95.0, 109.0, "pizarra")
	E.caja(l, -0.57, 0.57, 0.65, 1.01, 0.0, 6.0, m["piedra_clara"], "gradas")
	B.columnas(l, m, f, [-0.44, -0.16, 0.16, 0.44], 0.95, 6.0, 40.0, "cal")
	B.tejado(l, m, f, -0.57, 0.57, 0.62, 1.02, 41.0, 54.0, "cal", false, "cal")
	B.panel(l, m, 0.0, 0.65)
	if f == 3:
		B.puerta(l, m, 0.0, 0.66)
		B.ventanas(l, m, [-0.72, -0.36, 0.36, 0.72], 0.65, 40.0, 11.0, "cal")
		A.ventana(l, m, true, 0.0, 0.08, 81.0, 90.0, 0.20, "vano", "cal", false)
		for y: float in [-0.32, 0.23]:
			for z: float in [14.0, 38.0]:
				A.ventana(l, m, false, y, 0.075, z, z + 14.0, 0.97, "cristal_vano", "cal")
		B.indicador(l, m, 0.23, 0.67, 20.0, t)


static func _ayuntamiento_frontera(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.93, 0.93, -0.65, 0.65, 67.0, "ladrillo")
	if f >= 2:
		E.caja(l, -0.99, 0.99, -0.70, 0.70, 67.0, 72.0, m["piedra_clara"], "cornisa")
		E.caja(l, -0.96, 0.96, 0.62, 0.72, 72.0, 83.0, m["ladrillo"], "parapeto")
	B.tejado(l, m, f, -0.36, 0.36, 0.62, 0.76, 84.0, 96.0, "piedra_clara", false, "ladrillo")
	B.panel(l, m, 0.0, 0.67)
	if f == 3:
		B.puerta(l, m, 0.0, 0.68, 29.0)
		B.ventanas(l, m, [-0.62, 0.0, 0.62], 0.68, 43.0, 15.0)
		B.ventanas(l, m, [-0.62, 0.62], 0.68, 13.0, 18.0)
		E.caja(l, -0.91, 0.91, 0.67, 0.99, 36.0, 39.0, m["madera"], "balcon")
		B.columnas(l, m, 3, [-0.83, 0.83], 0.93, 4.0, 36.0, "hierro")
		for x: float in [-0.82, -0.55, -0.28, 0.0, 0.28, 0.55, 0.82]:
			A.poste(l, x, 0.97, 39.0, 47.0, 0.55, m["hierro_fino"], "barandilla")
		B.viga(l, m, Vector3(-0.88, 0.97, 47), Vector3(0.88, 0.97, 47), "hierro_fino", 0.7)
		A.reloj(l, m, true, 0.0, 78.0, 0.74, 4.0)
		for y: float in [-0.32, 0.24]:
			A.ventana(l, m, false, y, 0.09, 42.0, 59.0, 0.95)
			A.ventana(l, m, false, y, 0.09, 14.0, 29.0, 0.95)
		B.indicador(l, m, 0.22, 0.69, 20.0, t)


static func _centro_civico(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.98, 0.38, -0.66, 0.67, 48.0, "hormigon")
	B.muro(l, m, f, 0.38, 0.89, -0.45, 0.60, 91.0, "piedra_clara")
	if f >= 2:
		E.caja(l, -1.02, 0.42, -0.70, 0.71, 48.0, 52.0, m["hormigon"], "azotea")
		E.caja(l, 0.44, 0.83, -0.38, 0.53, 91.0, 106.0, m["hormigon"], "atico")
	B.panel(l, m, -0.35, 0.69)
	if f == 3:
		E.hueco(l, true, -0.30, 0.59, 14.0, 43.0, m["cristal"], "vestibulo", 0.70)
		for x: float in [0.48, 0.64, 0.80]:
			E.hueco(l, true, x, 0.035, 20.0, 83.0, m["cristal_vano"], "ventana_vertical", 0.62)
		for y: float in [-0.22, 0.05, 0.32]:
			A.ventana(l, m, false, y, 0.06, 22.0, 79.0, 0.91, "cristal_vano", "hormigon", false)
		B.puerta(l, m, -0.35, 0.72)
		E.caja(l, -0.72, 0.03, 0.70, 1.08, 30.0, 34.0, m["equipo"], "marquesina")
		E.caja(l, -0.75, -0.47, -0.35, 0.02, 52.0, 59.0, m["hierro"], "climatizacion")
		B.jardin(l, m, 0.65, 0.94)
		B.indicador(l, m, -0.13, 0.74, 19.0, t)
