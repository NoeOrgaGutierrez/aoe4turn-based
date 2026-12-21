extends RefCounted
## Vivienda victoriana de ladrillo, mirador y patio de servicio.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_inglaterra_age5": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_inglaterra_age5_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := B.materiales(l)
	var animada := clave.ends_with("_anim")
	_casa(l, m, 3 if animada else i, i if animada else 0)
	return l


func _casa(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	for x: float in [-0.70, 0.19]:
		E.caja(l, x, x + 0.10, -0.65, 0.22, 0.0, 4.0, m["piedra"], "cimiento")
	for y: float in [-0.65, 0.12]:
		E.caja(l, -0.70, 0.29, y, y + 0.10, 0.0, 4.0, m["piedra"], "cimiento")
	if fase == 3:
		E.caja(l, -0.70, 0.29, -0.65, 0.22, 4.0, 48.0, m["ladrillo"], "muro")
	elif fase > 0:
		for x: float in [-0.70, 0.17]:
			E.caja(l, x, x + 0.12, -0.65, 0.22, 4.0, B.altura(fase, 48.0, 4.0), m["ladrillo"], "muro")
		for y: float in [-0.65, 0.10]:
			E.caja(l, -0.70, 0.29, y, y + 0.12, 4.0, B.altura(fase, 48.0, 4.0), m["ladrillo"], "muro")
	B.tejado(l, m, fase, -0.74, 0.33, -0.69, 0.26, 48.0, 61.0, "pizarra", false, "ladrillo")
	for x: float in [-0.64, -0.25]:
		E.caja(l, x, x + 0.08, 0.22, 0.50, 0.0, 3.0, m["piedra_clara"], "cimiento_mirador")
	for x: float in [0.36, 0.72]:
		E.caja(l, x, x + 0.08, -0.34, 0.36, 0.0, 3.0, m["piedra"], "cimiento_anexo")
	for y: float in [-0.34, 0.28]:
		E.caja(l, 0.36, 0.80, y, y + 0.08, 0.0, 3.0, m["piedra"], "cimiento_anexo")
	if fase > 0:
		E.caja(l, -0.64, -0.17, 0.22, 0.50, 3.0, B.altura(fase, 29.0, 3.0), m["piedra_clara"], "mirador")
		for x: float in [0.36, 0.71]:
			E.caja(l, x, x + 0.09, -0.34, 0.36, 3.0, B.altura(fase, 19.0, 3.0), m["ladrillo"], "anexo")
		for y: float in [-0.34, 0.27]:
			E.caja(l, 0.36, 0.80, y, y + 0.09, 3.0, B.altura(fase, 19.0, 3.0), m["ladrillo"], "anexo")
	B.tejado(l, m, fase, -0.67, -0.14, 0.20, 0.53, 29.0, 35.0, "pizarra", false, "piedra_clara")
	B.tejado(l, m, fase, 0.33, 0.83, -0.37, 0.39, 19.0, 27.0, "pizarra", false, "ladrillo")
	if fase == 0:
		E.caja(l, 0.04, 0.23, 0.39, 0.55, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, 0.07, 0.09, 4.0, B.altura(fase, 21.0, 4.0), m["equipo"], "puerta", 0.23)
	else:
		A.puerta(l, m, true, 0.07, 0.09, 21.0, 0.23, "equipo")
		A.ventana(l, m, true, -0.40, 0.12, 12.0, 25.0, 0.51, "cristal_vano", "piedra_clara")
		A.ventana(l, m, true, -0.40, 0.10, 34.0, 44.0, 0.23, "cristal_vano", "piedra_clara")
		A.ventana(l, m, true, 0.06, 0.07, 32.0, 44.0, 0.23, "cristal_vano", "piedra_clara")
		A.puerta(l, m, true, 0.59, 0.09, 16.0, 0.37, "madera")
		A.chimenea(l, m, -0.50, -0.44, 0.08, 52.0, 67.0, "ladrillo")
		E.humo(l, Lienzo.casilla(-0.50, -0.44, 68.0), m["humo"], float(t) / 3.0, 2, 3.0)
		A.tinaja(l, m, 0.79, 0.46, 0.50)
		E.troncos(l, 0.43, 0.72, -0.46, m["madera_lisa"], 2)
