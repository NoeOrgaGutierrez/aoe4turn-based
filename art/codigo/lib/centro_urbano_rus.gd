extends RefCounted

const B := preload("res://art/codigo/lib/centros_culturales.gd")
const Lienzo := B.Lienzo
const E := B.E
const A := B.A
const Recinto := preload("res://art/codigo/lib/recinto_urbano.gd")


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var l := Recinto.new(192, 192, Vector2(96, 144))
	var m := B.materiales(l)
	l.principal("rus", edad)
	var f := 3 if clave.ends_with("_anim") else i
	var t := i if clave.ends_with("_anim") else 0
	match edad:
		1: _bosque(l, m, f, t)
		2: _izba(l, m, f, t)
		3: _veche(l, m, f, t)
		4: _prikaz(l, m, f, t)
		5: _duma(l, m, f, t)
		6: _administracion(l, m, f, t)
	l.completar(m, "rus", edad, f, t)
	return l


static func _bosque(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.78, 0.78, -0.72, 0.72, 19.0, "tronco")
	B.tejado(l, m, f, -0.84, 0.84, -0.79, 0.79, 20.0, 67.0, "piel", false, "tronco")
	B.panel(l, m, 0.0, 0.74)
	if f == 3:
		B.puerta(l, m, 0.0, 0.75, 29.0)
		for x: float in [-0.45, 0.45]:
			B.viga(l, m, Vector3(x, 0.86, 20), Vector3(0, 0.86, 65), "rollizo_liso", 1.6)
		E.troncos(l, -0.92, -0.48, 0.98, m["madera_lisa"])
		A.hoguera(l, m, 0.64, 0.99, t, true, 0.5)


static func _izba(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.93, 0.84, -0.60, 0.60, 36.0, "tronco")
	B.tejado(l, m, f, -0.97, 0.88, -0.65, 0.65, 37.0, 72.0, "madera", true, "tronco")
	B.muro(l, m, f, -0.33, 0.17, 0.60, 0.99, 26.0, "rollizo")
	B.tejado(l, m, f, -0.36, 0.20, 0.59, 1.02, 27.0, 40.0, "madera", false, "tronco")
	B.panel(l, m, -0.08, 1.01)
	if f == 3:
		B.puerta(l, m, -0.08, 1.02, 24.0)
		B.ventanas(l, m, [-0.66, 0.53], 0.62, 16.0, 12.0, "madera_lisa")
		A.chimenea(l, m, -0.53, -0.23, 0.09, 38.0, 76.0, "adobe")
		B.humo(l, m, -0.53, -0.23, 77.0, t)
		E.troncos(l, 0.40, 0.88, 0.92, m["madera_lisa"])


static func _veche(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.92, 0.90, -0.61, 0.61, 48.0, "tronco")
	B.tejado(l, m, f, -0.96, 0.94, -0.65, 0.65, 49.0, 78.0, "madera", true, "tronco")
	B.muro(l, m, f, -0.31, 0.31, 0.24, 0.88, 83.0, "rollizo")
	B.pabellon(l, m, f, 0.0, 0.56, 0.37, 0.37, 84.0, 117.0, "madera")
	B.panel(l, m, 0.0, 0.90)
	if f == 3:
		B.puerta(l, m, 0.0, 0.91, 29.0)
		B.ventanas(l, m, [-0.66, 0.65], 0.63, 24.0, 16.0, "madera_lisa")
		A.ventana(l, m, true, 0.0, 0.11, 58.0, 73.0, 0.90, "vano", "madera_lisa", false)
		for z: float in [48.0, 78.0]:
			E.caja(l, -0.35, 0.35, 0.88, 0.94, z, z + 3.0, m["corte"], "talla")
		A.chimenea(l, m, -0.63, -0.24, 0.08, 50.0, 81.0, "piedra")
		B.humo(l, m, -0.63, -0.24, 82.0, t)


static func _prikaz(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.94, 0.92, -0.60, 0.60, 51.0, "cal")
	B.pabellon(l, m, f, 0.0, 0.0, 0.98, 0.65, 52.0, 79.0, "cobre")
	B.muro(l, m, f, 0.32, 0.87, 0.05, 0.61, 82.0, "cal")
	if f == 2:
		B.pabellon(l, m, f, 0.60, 0.33, 0.29, 0.29, 83.0, 109.0, "cobre")
	if f == 3:
		B.anillos(l, m, 0.60, 0.33, 82.0, 15.0, "cobre",
			[[0.0, 0.64], [8.0, 1.0], [17.0, 0.78], [29.0, 0.08]])
		B.ventanas(l, m, [-0.67, -0.25], 0.62, 30.0, 14.0)
		B.ventanas(l, m, [0.60], 0.63, 61.0, 13.0)
		for y: float in [-0.28, 0.22]:
			A.ventana(l, m, false, y, 0.08, 22.0, 39.0, 0.94, "cristal_vano", "ladrillo")
		for x: float in [-0.86, -0.06, 0.85]:
			E.caja(l, x - 0.035, x + 0.035, 0.60, 0.65, 5.0, 48.0, m["ladrillo"], "pilastra")
		B.puerta(l, m, -0.24, 0.65)
		B.indicador(l, m, -0.02, 0.66, 22.0, t)
	B.panel(l, m, -0.24, 0.63)


static func _duma(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -1.02, 1.02, -0.62, 0.62, 56.0, "adobe")
	B.tejado(l, m, f, -1.05, 1.05, -0.65, 0.65, 57.0, 75.0, "cobre", true, "adobe")
	if f >= 2:
		A.giro(l, 0.0, -0.15, 70.0, [[0.0, 17.0], [13.0, 17.0]], m["cal"], "tambor")
		if f == 3:
			B.anillos(l, m, 0.0, -0.15, 83.0, 19.0, "cobre",
				[[0.0, 1.0], [9.0, 0.88], [16.0, 0.48], [19.0, 0.05]])
	E.caja(l, -0.54, 0.54, 0.64, 0.99, 0.0, 7.0, m["piedra_clara"], "escalinata")
	B.columnas(l, m, f, [-0.43, -0.15, 0.15, 0.43], 0.92, 7.0, 38.0)
	B.tejado(l, m, f, -0.55, 0.55, 0.62, 1.01, 39.0, 51.0, "piedra_clara", false, "piedra_clara")
	B.panel(l, m, 0.0, 0.64)
	if f == 3:
		B.puerta(l, m, 0.0, 0.65)
		B.ventanas(l, m, [-0.77, -0.38, 0.38, 0.77], 0.65, 39.0, 12.0)
		for y: float in [-0.34, 0.21]:
			A.ventana(l, m, false, y, 0.08, 32.0, 49.0, 1.04, "cristal_vano", "cal")
		B.indicador(l, m, 0.24, 0.66, 21.0, t)


static func _administracion(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -1.0, 0.51, -0.62, 0.62, 50.0, "ladrillo")
	B.muro(l, m, f, 0.51, 0.96, -0.42, 0.42, 97.0, "hormigon")
	if f >= 2:
		E.caja(l, -1.04, 0.55, -0.66, 0.66, 50.0, 54.0, m["hormigon"], "azotea")
		E.caja(l, 0.48, 0.99, -0.46, 0.46, 97.0, 102.0, m["hormigon"], "azotea")
	B.panel(l, m, -0.42, 0.64)
	if f == 3:
		for z: float in [17.0, 36.0]:
			E.hueco(l, true, -0.27, 0.62, z, z + 10.0, m["cristal"], "ventanal", 0.64)
		E.hueco(l, false, 0.0, 0.34, 12.0, 90.0, m["cristal"], "escalera", 0.98)
		for z in range(24, 91, 17):
			E.hueco(l, false, 0.0, 0.35, float(z), z + 2.0, m["hierro"], "forjado", 1.0)
		B.puerta(l, m, -0.42, 0.66)
		E.caja(l, -0.73, -0.12, 0.64, 0.98, 29.0, 32.0, m["equipo"], "marquesina")
		B.indicador(l, m, -0.19, 0.67, 21.0, t)
		B.jardin(l, m, 0.70, 0.86)
