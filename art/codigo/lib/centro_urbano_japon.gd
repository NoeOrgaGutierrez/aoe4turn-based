extends RefCounted

const B := preload("res://art/codigo/lib/centros_culturales.gd")
const Lienzo := B.Lienzo
const E := B.E
const A := B.A
const Recinto := preload("res://art/codigo/lib/recinto_urbano.gd")


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var l := Recinto.new(192, 192, Vector2(96, 144))
	var m := B.materiales(l)
	l.principal("japon", edad)
	var f := 3 if clave.ends_with("_anim") else i
	var t := i if clave.ends_with("_anim") else 0
	match edad:
		1: _jomon(l, m, f, t)
		2: _yayoi(l, m, f, t)
		3: _shinden(l, m, f, t)
		4: _jinya(l, m, f, t)
		5: _giyofu(l, m, f, t)
		6: _shiyakusho(l, m, f, t)
	l.completar(m, "japon", edad, f, t)
	return l


static func _jomon(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.67, 0.67, -0.81, 0.81, 13.0, "adobe")
	B.tejado(l, m, f, -0.72, 0.72, -0.88, 0.88, 14.0, 75.0, "paja", false, "paja")
	if f >= 2:
		for y: float in [-0.51, 0.51]:
			B.viga(l, m, Vector3(-0.74, y, 14), Vector3(0.13, y, 84), "rollizo_liso", 1.4)
			B.viga(l, m, Vector3(0.74, y, 14), Vector3(-0.13, y, 84), "rollizo_liso", 1.4)
	B.panel(l, m, 0.0, 0.83)
	if f == 3:
		B.puerta(l, m, 0.0, 0.84, 28.0)
		A.tinaja(l, m, -0.56, 1.0, 0.9)
		A.hoguera(l, m, 0.55, 0.96, t, true, 0.45)


static func _yayoi(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	E.caja(l, -0.83, 0.83, -0.67, 0.67, 0.0, 4.0, m["roca"], "cimiento")
	if f > 0:
		for x: float in [-0.71, 0.0, 0.71]:
			for y: float in [-0.54, 0.54]:
				A.poste(l, x, y, 4.0, B.altura(f, 51.0), 2.0, m["rollizo_liso"], "pilote")
	if f >= 2:
		E.caja(l, -0.80, 0.80, -0.65, 0.65, 18.0, 22.0, m["madera"], "plataforma")
		E.caja(l, -0.71, 0.71, -0.54, 0.54, 22.0, 49.0, m["madera"], "salon")
	B.tejado(l, m, f, -0.92, 0.92, -0.77, 0.77, 50.0, 85.0, "paja", true, "madera")
	B.panel(l, m, 0.0, 0.57, 25.0 if f >= 2 else 3.0)
	if f == 3:
		E.hueco(l, true, 0.0, 0.14, 23.0, 43.0, m["equipo"], "puerta", 0.58)
		for z in range(0, 5):
			var y := 0.60 + z * 0.10
			E.caja(l, -0.20, 0.20, y, y + 0.12, 0.0, 21.0 - z * 4.0, m["madera"], "escalera")
		for x: float in [-0.52, 0.52]:
			A.ventana(l, m, true, x, 0.07, 32.0, 42.0, 0.57, "vano", "madera_lisa", false)
		B.humo(l, m, 0.0, 0.0, 86.0, t)


static func _shinden(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	E.caja(l, -1.08, 1.08, -0.73, 0.73, 0.0, 10.0, m["madera"], "veranda")
	B.muro(l, m, f, -0.85, 0.85, -0.48, 0.48, 44.0, "cal", 10.0)
	B.columnas(l, m, f, [-0.92, -0.46, 0.0, 0.46, 0.92], 0.64, 10.0, 45.0, "madera_oscura")
	B.oriental(l, m, f, 0.0, 0.0, 1.13, 0.81, 46.0, 66.0)
	B.panel(l, m, 0.0, 0.50, 11.0)
	if f == 3:
		for x: float in [-0.66, -0.30, 0.30, 0.66]:
			A.ventana(l, m, true, x, 0.11, 18.0, 37.0, 0.51, "cal", "madera_oscura", true, false)
		E.hueco(l, true, 0.0, 0.13, 11.0, 36.0, m["equipo"], "puerta", 0.52)
		E.caja(l, -0.30, 0.30, 0.75, 0.96, 0.0, 5.0, m["madera"], "escalon")
		B.indicador(l, m, 0.20, 0.53, 26.0, t)
		B.jardin(l, m, 0.88, 0.99)


static func _jinya(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.94, 0.94, -0.59, 0.59, 58.0, "cal", 12.0)
	B.oriental(l, m, f, 0.0, 0.0, 1.10, 0.78, 59.0, 84.0)
	B.muro(l, m, f, -0.28, 0.28, 0.59, 0.93, 32.0, "madera_oscura", 6.0)
	B.tejado(l, m, f, -0.40, 0.40, 0.58, 1.01, 33.0, 53.0, "teja_gris", false, "cal")
	B.panel(l, m, 0.0, 0.95)
	if f == 3:
		B.puerta(l, m, 0.0, 0.96, 29.0)
		for x: float in [-0.62, 0.62]:
			A.ventana(l, m, true, x, 0.12, 31.0, 46.0, 0.61, "vano", "madera_oscura", true, false)
			for dx: float in [-0.08, 0.0, 0.08]:
				E.hueco(l, true, x + dx, 0.008, 31.0, 46.0, m["madera_lisa"], "celosia", 0.63)
		E.caja(l, -0.95, 0.95, 0.60, 0.65, 20.0, 24.0, m["madera_oscura"], "zócalo")
		B.indicador(l, m, 0.22, 0.97, 21.0, t)


static func _giyofu(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.97, 0.97, -0.60, 0.60, 57.0, "cal")
	B.mansarda(l, m, f, -1.02, 1.02, -0.65, 0.65, 58.0, 77.0)
	B.muro(l, m, f, -0.21, 0.21, -0.12, 0.30, 91.0, "cal")
	B.pabellon(l, m, f, 0.0, 0.09, 0.29, 0.29, 92.0, 113.0, "cobre")
	B.columnas(l, m, f, [-0.82, -0.27, 0.27, 0.82], 0.91, 4.0, 31.0, "cal")
	B.oriental(l, m, f, 0.0, 0.74, 1.04, 0.30, 32.0, 40.0, "cobre")
	B.panel(l, m, 0.0, 0.62)
	if f == 3:
		B.puerta(l, m, 0.0, 0.63)
		B.ventanas(l, m, [-0.67, -0.23, 0.23, 0.67], 0.63, 38.0, 13.0, "madera_oscura")
		for y: float in [-0.31, 0.25]:
			A.ventana(l, m, false, y, 0.085, 35.0, 50.0, 0.99)
		A.reloj(l, m, true, 0.0, 81.0, 0.32, 5.0)
		B.indicador(l, m, 0.22, 0.64, 21.0, t)


static func _shiyakusho(l: Lienzo, m: Dictionary, f: int, t: int) -> void:
	B.muro(l, m, f, -0.99, 0.08, -0.61, 0.63, 41.0, "hormigon")
	B.muro(l, m, f, 0.08, 0.96, -0.61, 0.63, 63.0, "hormigon")
	if f >= 2:
		E.caja(l, -1.05, 0.14, -0.68, 0.70, 41.0, 45.0, m["hormigon"], "voladizo")
		E.caja(l, 0.02, 1.02, -0.68, 0.70, 63.0, 67.0, m["hormigon"], "voladizo")
	B.panel(l, m, -0.46, 0.65)
	if f == 3:
		E.hueco(l, true, -0.45, 0.48, 11.0, 36.0, m["cristal"], "vestibulo", 0.65)
		E.hueco(l, true, 0.51, 0.40, 17.0, 57.0, m["cristal"], "fachada", 0.65)
		for y: float in [-0.32, 0.12, 0.44]:
			A.ventana(l, m, false, y, 0.095, 21.0, 55.0, 0.98, "cristal_vano", "hormigon", false)
		for x: float in [0.17, 0.35, 0.53, 0.71, 0.89]:
			E.caja(l, x - 0.018, x + 0.018, 0.63, 0.79, 14.0, 61.0, m["madera_oscura"], "lamas")
		E.caja(l, -0.86, -0.12, -0.47, 0.38, 45.0, 47.0, m["mata"], "cubierta_verde")
		B.puerta(l, m, -0.46, 0.67, 28.0)
		E.caja(l, -0.75, -0.18, 0.65, 0.98, 29.0, 31.0, m["equipo"], "marquesina")
		B.indicador(l, m, -0.24, 0.68, 19.0, t)
		B.jardin(l, m, 0.78, 1.02)
