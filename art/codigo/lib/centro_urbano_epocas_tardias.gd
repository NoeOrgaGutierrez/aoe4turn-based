extends RefCounted
## Centros urbanos de las edades del Hierro a la Moderna: fortaleza, bastión, fábrica y puesto de mando.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)


static func hojas(edad: int) -> Dictionary:
	var clave: String = "building/town_center_age%d" % edad
	return {
		clave: {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
		clave + "_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	}


static func fotograma(edad: int, clave: String, i: int) -> Lienzo:
	var lienzo := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var materiales: Dictionary = Arq.materiales(lienzo)
	if clave.ends_with("_anim"):
		_centro(lienzo, materiales, edad, 3, i)
	else:
		_centro(lienzo, materiales, edad, i, 0)
	return lienzo


static func _centro(l: Lienzo, m: Dictionary, edad: int, fase: int, anim: int) -> void:
	if fase < 3:
		var muro: String = "piedra" if edad <= 4 else ("ladrillo" if edad == 5 else "hormigon")
		Arq.obra(l, m, 0.80, 0.72, 92.0, muro, fase)
		Edificio.estandarte(l, -0.48, 0.68, 42.0, 124.0, m["madera_fina"], m["equipo"], 0.46)
		return
	match edad:
		3:
			_hierro(l, m, anim)
		4:
			_polvora(l, m, anim)
		5:
			_industrial(l, m, anim)
		6:
			_moderno(l, m, anim)


static func _hierro(l: Lienzo, m: Dictionary, anim: int) -> void:
	Edificio.caja(l, -0.88, 0.88, -0.77, 0.77, 0.0, 8.0, m["piedra_clara"], "cimiento")
	Edificio.caja(l, -0.74, 0.74, -0.63, 0.63, 8.0, 66.0, m["piedra"], "torre")
	Edificio.caja(l, -0.63, 0.63, -0.52, 0.52, 66.0, 72.0, m["piedra_lisa"], "almenas")
	for x: float in [-0.58, 0.58]:
		for y: float in [-0.48, 0.48]:
			Arq.torreon(l, m, x, y, 7.0, 88.0, "piedra", "pizarra", 106.0)
	Edificio.abertura(l, true, 0.0, 0.14, 2.0, 32.0, m["madera_lisa"], m["vano"], "porton")
	Arq.pendon(l, m, -0.16 + anim * 0.025, -0.12, 72.0, 108.0, 0.34, 24.0)
	Edificio.humo(l, Lienzo.casilla(-0.40, -0.35, 75.0), m["humo"], float(anim) / 3.0, 2, 4.0)


static func _polvora(l: Lienzo, m: Dictionary, anim: int) -> void:
	Edificio.caja(l, -0.88, 0.88, -0.77, 0.77, 0.0, 9.0, m["piedra_lisa"], "cimiento")
	Edificio.caja(l, -0.78, 0.78, -0.64, 0.64, 9.0, 60.0, m["piedra"], "bastion")
	for x: float in [-0.62, 0.62]:
		for y: float in [-0.48, 0.48]:
			Arq.torreon(l, m, x, y, 8.0, 75.0, "piedra", "", 0.0)
	for x: float in [-0.35, 0.0, 0.35]:
		Edificio.bloque_en(l, x, 0.63, 0.075, 58.0, 68.0, m["piedra_lisa"], "almenas")
	Edificio.abertura(l, true, 0.0, 0.14, 2.0, 30.0, m["madera_oscura"], m["vano"], "porton")
	_canon_en_muralla(l, m, 0.34)
	if anim == 2:
		Edificio.humo(l, Lienzo.casilla(0.42, 0.54, 38.0), m["humo"], 0.2, 2, 3.0)
	Arq.pendon(l, m, -0.34, -0.16, 62.0, 92.0, 0.32, 20.0)


static func _canon_en_muralla(l: Lienzo, m: Dictionary, gx: float) -> void:
	Edificio.caja(l, gx - 0.12, gx + 0.12, 0.42, 0.68, 61.0, 67.0, m["madera"], "curena")
	l.capsula(Lienzo.casilla(gx, 0.48, 68.0), Lienzo.casilla(gx, 0.86, 74.0), 3.2, 3.2, m["bronce"], "canon")
	l.capsula(Lienzo.casilla(gx, 0.86, 74.0), Lienzo.casilla(gx, 0.91, 74.0), 3.4, 3.4, m["bronce"], "canon")
	for x: float in [-0.10, 0.10]:
		l.elipsoide(Lienzo.casilla(gx + x, 0.55, 64.0),
			Basis(Vector3(3.2, 0.0, 0.0), Vector3(0.0, 1.0, 0.0), Vector3(0.0, 0.0, 3.2)),
			m["hierro"], "rueda")


static func _industrial(l: Lienzo, m: Dictionary, anim: int) -> void:
	Edificio.caja(l, -0.88, 0.88, -0.77, 0.77, 0.0, 8.0, m["piedra_lisa"], "cimiento")
	Edificio.caja(l, -0.78, 0.78, -0.64, 0.64, 8.0, 53.0, m["ladrillo"], "fabrica")
	Edificio.caja(l, -0.68, 0.68, -0.56, 0.56, 53.0, 59.0, m["hierro"], "viga")
	Edificio.caja(l, -0.61, 0.61, -0.50, 0.50, 59.0, 64.0, m["chapa"], "tejado")
	for x: float in [-0.48, -0.16, 0.16, 0.48]:
		Edificio.abertura(l, true, x, 0.08, 26.0, 42.0, m["hierro"], m["cristal"], "ventana")
	Edificio.bloque_en(l, 0.51, -0.34, 0.14, 48.0, 91.0, m["ladrillo"], "chimenea")
	Edificio.bloque_en(l, 0.51, -0.34, 0.19, 88.0, 94.0, m["hierro"], "chimenea")
	Arq.reloj(l, m, true, -0.32, 38.0, 0.73, 7.0)
	Edificio.humo(l, Lienzo.casilla(0.51, -0.34, 95.0), m["humo"], float(anim) / 3.0, 3, 5.0)
	Arq.pendon(l, m, -0.44, -0.52, 61.0, 88.0, 0.20, 17.0)


static func _moderno(l: Lienzo, m: Dictionary, anim: int) -> void:
	Edificio.caja(l, -0.88, 0.88, -0.77, 0.77, 0.0, 8.0, m["hormigon_oscuro"], "cimiento")
	Edificio.caja(l, -0.78, 0.78, -0.64, 0.64, 8.0, 42.0, m["hormigon"], "mando")
	Edificio.caja(l, -0.50, 0.42, -0.44, 0.38, 42.0, 70.0, m["cristal"], "torre_control")
	Edificio.caja(l, -0.54, 0.46, -0.48, 0.42, 68.0, 73.0, m["hormigon_oscuro"], "azotea")
	Edificio.abertura(l, true, -0.02, 0.36, 16.0, 35.0, m["hierro_fino"], m["cristal"], "ventanal")
	Edificio.caja(l, 0.22, 0.78, -0.34, 0.46, 8.0, 38.0, m["hormigon"], "ala")
	Arq.helipuerto(l, m, 0.50, 0.08, 39.0, 19.0)
	Arq.radar(l, m, -0.25, -0.16, 72.0, anim)
	Arq.antena(l, m, -0.61, 0.36, 43.0, 74.0)
	Edificio.estandarte(l, -0.57, 0.66, 8.0, 62.0, m["madera_fina"], m["equipo"], 0.50)
