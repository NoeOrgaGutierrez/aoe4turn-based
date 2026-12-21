extends RefCounted
## Salones comunales británicos y edificios cívicos ingleses, con su propia obra por edad.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")
const Recinto := preload("res://art/codigo/lib/recinto_urbano.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)


static func hojas(edad: int) -> Dictionary:
	var resultado := {}
	var clave := "building/town_center_inglaterra" + ("_age%d" % edad if edad > 1 else "")
	resultado[clave] = {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA}
	resultado[clave + "_anim"] = {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA}
	return resultado


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var l := Recinto.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := Recinto.B.materiales(l)
	l.principal("inglaterra", edad)
	m["paja_cono"] = l.material([Color8(108, 74, 32), Color8(156, 112, 48), Color8(196, 154, 72),
		Color8(228, 190, 100), Color8(246, 220, 138)], false, false, Arq.paja_cono(2.0, 7.0))
	var animada := clave.ends_with("_anim")
	var fase := 3 if animada else i
	var t := i if animada else 0
	match edad:
		1: _refugio_britanico(l, m, fase, t)
		2: _casa_redonda(l, m, fase, t)
		3: _salon_medieval(l, m, fase, t)
		4: _gremio_tudor(l, m, fase, t)
		5: _ayuntamiento_victoriano(l, m, fase, t)
		6: _sede_contemporanea(l, m, fase, t)
	l.completar(m, "inglaterra", edad, fase, t)
	return l


static func _altura(fase: int, alto: float) -> float:
	return [4.0, alto * 0.40, alto, alto][fase]


static func _viga(l: Lienzo, m: Dictionary, a: Vector3, b: Vector3, radio: float = 1.0) -> void:
	l.capsula(a, b, radio, radio, m["madera_oscura"], "entramado")


static func _panel(l: Lienzo, m: Dictionary, x: float, y: float, alto: float) -> void:
	Edificio.hueco(l, true, x, 0.12, alto, alto + 9.0, m["equipo"], "panel_equipo", y)


static func _cubierta(l: Lienzo, m: Dictionary, fase: int, x0: float, x1: float,
		y0: float, y1: float, alero: float, cima: float, material: String, eje_x: bool = true,
		hastial: String = "") -> void:
	if fase < 2:
		return
	if fase == 3:
		Arq.tejado(l, m, x0, x1, y0, y1, 0.06, alero, cima, eje_x, material, "madera_oscura", hastial)
		return
	var cx := (x0 + x1) / 2.0
	var cy := (y0 + y1) / 2.0
	for t: float in [0.0, 0.33, 0.66, 1.0]:
		if eje_x:
			var x := lerpf(x0, x1, t)
			for y: float in [y0, y1]:
				_viga(l, m, Lienzo.casilla(x, y, alero), Lienzo.casilla(x, cy, cima))
		else:
			var y := lerpf(y0, y1, t)
			for x: float in [x0, x1]:
				_viga(l, m, Lienzo.casilla(x, y, alero), Lienzo.casilla(cx, y, cima))
	if eje_x:
		_viga(l, m, Lienzo.casilla(x0, cy, cima), Lienzo.casilla(x1, cy, cima))
	else:
		_viga(l, m, Lienzo.casilla(cx, y0, cima), Lienzo.casilla(cx, y1, cima))


static func _humo(l: Lienzo, m: Dictionary, x: float, y: float, z: float, t: int) -> void:
	Edificio.humo(l, Lienzo.casilla(x, y, z), m["humo"], float(t) / 3.0, 2, 4.0)


static func _refugio_britanico(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	Edificio.caja(l, -0.98, 0.98, -0.56, 0.56, 0.0, 4.0, m["roca"], "cimiento")
	if fase == 0:
		_panel(l, m, 0.0, 0.57, 3.0)
		return
	Edificio.caja(l, -0.94, 0.94, -0.52, 0.52, 4.0, _altura(fase, 30.0), m["tronco"], "salon")
	for x: float in [-0.86, -0.43, 0.0, 0.43, 0.86]:
		for y: float in [-0.54, 0.54]:
			Arq.poste(l, x, y, 3.0, _altura(fase, 32.0), 1.3, m["rollizo_liso"], "postes")
	_cubierta(l, m, fase, -0.98, 0.98, -0.56, 0.56, 32.0, 61.0, "piel_clara", true, "tronco")
	_panel(l, m, 0.0, 0.56, 4.0)
	if fase < 3:
		return
	Arq.puerta(l, m, true, 0.0, 0.16, 25.0, 0.55, "equipo")
	for x: float in [-0.66, 0.66]:
		Edificio.hueco(l, true, x, 0.06, 18.0, 24.0, m["vano"], "respiradero", 0.55)
	for x: float in [-0.55, 0.55]:
		l.capsula(Lienzo.casilla(x, 0.61, 32.0), Lienzo.casilla(x, 0.0, 61.0),
			0.6, 0.6, m["cuerda"], "ataduras")
	Edificio.troncos(l, -0.90, -0.35, 0.76, m["madera_lisa"])
	Arq.rocas(l, [[0.88, 0.77, 3.5], [1.01, 0.58, 3.0]], m["roca"])
	Arq.hoguera(l, m, 0.57, 0.86, t, true, 0.5)


static func _casa_redonda(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	Arq.giro(l, 0.0, 0.0, 0.0, [[0.0, 41.0], [4.0, 41.0]], m["roca"], "cimiento")
	if fase > 0:
		Arq.giro(l, 0.0, 0.0, 4.0, [[0.0, 39.0], [_altura(fase, 29.0) - 4.0, 39.0]],
			m["adobe"], "barro")
		for j in 12:
			var angulo := float(j) * TAU / 12.0
			var x := cos(angulo) * 0.85
			var y := sin(angulo) * 0.85
			Arq.poste(l, x, y, 3.0, _altura(fase, 30.0), 1.0, m["madera_lisa"], "costillas")
			if fase == 2:
				_viga(l, m, Lienzo.casilla(x, y, 30.0), Lienzo.casilla(0.0, 0.0, 74.0))
	if fase == 3:
		Arq.giro(l, 0.0, 0.0, 29.0, [[0.0, 44.0], [6.0, 42.0], [38.0, 12.0], [45.0, 3.0]],
			m["paja_cono"], "paja")
	Edificio.caja(l, -0.22, 0.22, 0.66, 1.02, 0.0, _altura(fase, 28.0), m["adobe"], "porche")
	_cubierta(l, m, fase, -0.24, 0.24, 0.64, 1.04, 29.0, 42.0, "paja", false, "adobe")
	_panel(l, m, 0.0, 1.03, 3.0)
	if fase == 3:
		Arq.puerta(l, m, true, 0.0, 0.14, 25.0, 1.03, "equipo")
		for x: float in [-0.18, 0.18]:
			Arq.poste(l, x, 1.05, 2.0, 28.0, 1.0, m["madera_lisa"], "jambas")
		Arq.tinaja(l, m, 0.46, 0.88, 0.7)
		Edificio.troncos(l, -0.86, -0.42, 0.76, m["madera_lisa"])
		_humo(l, m, 0.0, 0.0, 75.0, t)


static func _salon_medieval(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	Edificio.caja(l, -0.96, 0.96, -0.64, 0.64, 0.0, 6.0, m["piedra_clara"], "cimiento")
	if fase > 0:
		Edificio.caja(l, -0.88, 0.88, -0.58, 0.58, 6.0, _altura(fase, 51.0), m["piedra"], "salon")
		for x: float in [-0.77, -0.30, 0.30, 0.77]:
			Edificio.caja(l, x - 0.045, x + 0.045, 0.57, 0.73, 4.0,
				_altura(fase, 43.0), m["piedra_clara"], "contrafuertes")
	_cubierta(l, m, fase, -0.89, 0.89, -0.60, 0.60, 52.0, 89.0, "pizarra", true, "piedra")
	Edificio.caja(l, -0.25, 0.25, 0.58, 0.99, 0.0, _altura(fase, 34.0), m["piedra_clara"], "vestibulo")
	_cubierta(l, m, fase, -0.26, 0.26, 0.58, 1.0, 35.0, 50.0, "pizarra", false, "piedra_clara")
	_panel(l, m, 0.0, 1.0, 3.0)
	if fase < 3:
		return
	Arq.puerta(l, m, true, 0.0, 0.15, 29.0, 1.0, "equipo", "piedra_lisa")
	for x: float in [-0.55, 0.55]:
		Arq.ventana(l, m, true, x, 0.055, 25.0, 42.0, 0.59, "vano", "piedra_clara", false)
	for y: float in [-0.28, 0.27]:
		Arq.ventana(l, m, false, y, 0.075, 24.0, 41.0, 0.92, "vano", "piedra_clara", false)
	Arq.ventana(l, m, false, 0.0, 0.09, 57.0, 68.0, 0.92, "vano", "piedra_clara", false)
	Arq.chimenea(l, m, -0.54, -0.30, 0.09, 60.0, 86.0, "piedra")
	_humo(l, m, -0.54, -0.30, 87.0, t)


static func _gremio_tudor(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	Edificio.caja(l, -0.95, 0.95, -0.68, 0.68, 0.0, 5.0, m["piedra"], "cimiento")
	if fase > 0:
		Edificio.caja(l, -0.82, 0.82, -0.56, 0.56, 5.0, _altura(fase, 34.0), m["madera"], "planta_baja")
		if fase >= 2:
			Edificio.caja(l, -0.91, 0.91, -0.63, 0.63, 34.0, 64.0, m["cal"], "piso_volado")
			for z: float in [35.0, 63.0]:
				_viga(l, m, Lienzo.casilla(-0.91, 0.65, z), Lienzo.casilla(0.91, 0.65, z), 1.3)
				_viga(l, m, Lienzo.casilla(0.93, -0.63, z), Lienzo.casilla(0.93, 0.63, z), 1.3)
			for x: float in [-0.87, -0.46, 0.0, 0.46, 0.87]:
				_viga(l, m, Lienzo.casilla(x, 0.65, 34.0), Lienzo.casilla(x, 0.65, 64.0), 1.0)
			for y: float in [-0.59, 0.0, 0.59]:
				_viga(l, m, Lienzo.casilla(0.93, y, 34.0), Lienzo.casilla(0.93, y, 64.0))
	_cubierta(l, m, fase, -0.93, -0.02, -0.66, 0.66, 65.0, 89.0, "pizarra", false, "cal")
	_cubierta(l, m, fase, 0.02, 0.93, -0.66, 0.66, 65.0, 89.0, "pizarra", false, "cal")
	_panel(l, m, 0.0, 0.58, 3.0)
	if fase < 3:
		return
	Arq.puerta(l, m, true, 0.0, 0.17, 29.0, 0.58, "equipo")
	for x: float in [-0.66, -0.24, 0.24, 0.66]:
		Arq.ventana(l, m, true, x, 0.065, 43.0, 57.0, 0.67, "cristal_vano", "madera_oscura")
	for x: float in [-0.47, 0.47]:
		_viga(l, m, Lienzo.casilla(x - 0.40, 0.68, 66.0), Lienzo.casilla(x, 0.68, 85.0))
		_viga(l, m, Lienzo.casilla(x + 0.40, 0.68, 66.0), Lienzo.casilla(x, 0.68, 85.0))
		_viga(l, m, Lienzo.casilla(x, 0.68, 65.0), Lienzo.casilla(x, 0.68, 85.0))
		Edificio.hueco(l, true, x, 0.06, 68.0, 74.0, m["madera_oscura"], "sello_gremial", 0.70)
		Edificio.hueco(l, true, x, 0.03, 69.0, 73.0, m["bronce"], "sello_gremial", 0.72)
	for y: float in [-0.30, 0.30]:
		Arq.ventana(l, m, false, y, 0.09, 43.0, 56.0, 0.95)
	for x: float in [-0.66, 0.66]:
		_viga(l, m, Lienzo.casilla(x - 0.16, 0.68, 36.0), Lienzo.casilla(x + 0.16, 0.68, 42.0))
	for y: float in [-0.30, 0.30]:
		_viga(l, m, Lienzo.casilla(0.96, y - 0.20, 36.0), Lienzo.casilla(0.96, y + 0.20, 42.0))
	Edificio.caja(l, -0.34, 0.34, 0.58, 0.91, 29.0, 32.0, m["pizarra"], "porche")
	for x: float in [-0.30, 0.30]:
		Arq.poste(l, x, 0.86, 4.0, 29.0, 1.1, m["madera_oscura"], "soporte")
	Arq.chimenea(l, m, -0.43, -0.39, 0.10, 65.0, 96.0)
	_humo(l, m, -0.43, -0.39, 97.0, t)


static func _ayuntamiento_victoriano(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	Edificio.caja(l, -0.96, 0.96, -0.70, 0.70, 0.0, 6.0, m["piedra_clara"], "cimiento")
	if fase > 0:
		Edificio.caja(l, -0.90, 0.88, -0.63, 0.63, 6.0, _altura(fase, 57.0), m["ladrillo"], "salon")
		Edificio.caja(l, 0.35, 0.88, 0.09, 0.65, 6.0, _altura(fase, 99.0), m["ladrillo"], "torre")
	_cubierta(l, m, fase, -0.91, 0.89, -0.64, 0.64, 58.0, 82.0, "pizarra", true, "ladrillo")
	if fase >= 2:
		Edificio.caja(l, 0.32, 0.91, 0.06, 0.68, 95.0, 100.0, m["piedra_clara"], "cornisa_torre")
		_cubierta(l, m, fase, 0.33, 0.90, 0.07, 0.67, 101.0, 119.0, "pizarra", false, "ladrillo")
	_panel(l, m, -0.28, 0.65, 3.0)
	if fase < 3:
		return
	for z: float in [29.0, 55.0]:
		Edificio.caja(l, -0.91, 0.89, 0.63, 0.68, z, z + 2.0, m["piedra_clara"], "cornisas")
		Edificio.caja(l, 0.88, 0.92, -0.63, 0.64, z, z + 2.0, m["piedra_clara"], "cornisas")
	Arq.puerta(l, m, true, -0.28, 0.16, 27.0, 0.65, "equipo", "piedra_clara")
	for x: float in [-0.70, -0.36, -0.02]:
		Arq.ventana(l, m, true, x, 0.065, 35.0, 49.0, 0.66, "cristal_vano", "piedra_clara")
	for y: float in [-0.39, -0.08]:
		Arq.ventana(l, m, false, y, 0.07, 34.0, 49.0, 0.94, "cristal_vano", "piedra_clara")
		Arq.ventana(l, m, false, y, 0.07, 11.0, 24.0, 0.94, "cristal_vano", "piedra_clara")
	for x: float in [0.38, 0.85]:
		Edificio.caja(l, x - 0.035, x + 0.035, 0.65, 0.70, 7.0, 95.0, m["piedra_clara"], "cantoneras")
	Arq.reloj(l, m, true, 0.61, 84.0, 0.69, 7.0)
	Arq.reloj(l, m, false, 0.36, 84.0, 0.93, 7.0)
	Arq.ventana(l, m, true, 0.61, 0.055, 59.0, 69.0, 0.71, "vano", "piedra_clara", false)
	Arq.chimenea(l, m, -0.62, -0.32, 0.09, 61.0, 86.0)
	_humo(l, m, -0.62, -0.32, 87.0, t)


static func _sede_contemporanea(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	Edificio.caja(l, -0.99, 0.99, -0.72, 0.72, 0.0, 5.0, m["hormigon"], "plataforma")
	if fase > 0:
		Edificio.caja(l, -0.91, 0.02, -0.63, 0.63, 5.0, _altura(fase, 46.0), m["ladrillo"], "oficinas")
		Edificio.caja(l, 0.03, 0.88, -0.55, 0.61, 5.0, _altura(fase, 64.0), m["hormigon"], "camara")
	if fase >= 2:
		Edificio.caja(l, -0.96, 0.05, -0.68, 0.68, 46.0, 50.0, m["hormigon_oscuro"], "azotea")
		for x: float in [0.10, 0.46, 0.82]:
			Arq.poste(l, x, 0.64, 5.0, 75.7 - x * 10.0, 1.1, m["hierro"], "montantes")
		if fase == 3:
			l.cara([Lienzo.casilla(0.06, 0.63, 9.0), Lienzo.casilla(0.88, 0.63, 9.0),
				Lienzo.casilla(0.88, 0.63, 66.0), Lienzo.casilla(0.06, 0.63, 74.0)],
				m["cristal"], "muro_cortina")
			Edificio.hueco(l, false, 0.02, 0.54, 9.0, 65.0, m["cristal"], "muro_cortina", 0.90)
			l.cara([Lienzo.casilla(-0.03, -0.63, 76.0), Lienzo.casilla(0.97, -0.63, 66.0),
				Lienzo.casilla(0.97, 0.70, 66.0), Lienzo.casilla(-0.03, 0.70, 76.0)], m["cobre"], "cubierta_camara")
		l.capsula(Lienzo.casilla(-0.03, 0.70, 76.0), Lienzo.casilla(0.97, 0.70, 66.0),
			1.6, 1.6, m["hierro"], "viga_cubierta")
	_panel(l, m, -0.49, 0.65, 3.0)
	if fase < 3:
		return
	Arq.puerta(l, m, true, -0.49, 0.16, 27.0, 0.65, "cristal_vano", "hormigon")
	for x: float in [-0.76, -0.48, -0.20]:
		Arq.ventana(l, m, true, x, 0.075, 31.0, 41.0, 0.65, "cristal_vano", "hormigon", false)
	Edificio.caja(l, -0.79, -0.16, 0.64, 0.92, 27.0, 30.0, m["equipo"], "marquesina")
	for x: float in [-0.75, -0.20]:
		Arq.poste(l, x, 0.87, 5.0, 27.0, 0.8, m["hierro_fino"], "soporte")
	Edificio.hueco(l, true, 0.46, 0.36, 32.0, 34.0, m["hierro"], "travesano", 0.66)
	Edificio.hueco(l, false, 0.02, 0.54, 32.0, 34.0, m["hierro"], "travesano", 0.92)
	for y: float in [-0.30, 0.25]:
		Edificio.hueco(l, false, y, 0.015, 9.0, 65.0, m["hierro"], "montante", 0.92)
	Edificio.caja(l, -0.87, -0.64, 0.95, 1.10, 0.0, 7.0, m["hormigon"], "jardinera")
	l.elipsoide(Lienzo.casilla(-0.76, 1.02, 10.0),
		Basis(Vector3(4.0, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 3.2)), m["mata"], "jardinera")
	Edificio.hueco(l, true, -0.49, 0.08, 12.0, 23.0, m["cristal_vano"], "vestibulo", 0.67)
	var luz: String = "ventana_luz" if t == 1 else "hierro"
	Edificio.hueco(l, true, -0.28, 0.018, 19.0, 22.0, m[luz], "indicador_acceso", 0.67)
