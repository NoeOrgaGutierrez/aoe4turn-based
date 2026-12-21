extends RefCounted
## Vivienda británica contemporánea de ladrillo, con invernadero y pequeño jardín.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_inglaterra_age6": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_inglaterra_age6_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.73, 0.21]:
		E.caja(l, x, x + 0.10, -0.65, 0.30, 0.0, 4.0, m["hormigon"], "cimiento")
	for y: float in [-0.65, 0.20]:
		E.caja(l, -0.73, 0.31, y, y + 0.10, 0.0, 4.0, m["hormigon"], "cimiento")
	if fase == 3:
		E.caja(l, -0.73, 0.31, -0.65, 0.30, 4.0, 43.0, m["ladrillo"], "muro")
	elif fase > 0:
		for x: float in [-0.73, 0.19]:
			E.caja(l, x, x + 0.12, -0.65, 0.30, 4.0, B.altura(fase, 43.0, 4.0), m["ladrillo"], "muro")
		for y: float in [-0.65, 0.18]:
			E.caja(l, -0.73, 0.31, y, y + 0.12, 4.0, B.altura(fase, 43.0, 4.0), m["ladrillo"], "muro")
	B.tejado(l, m, fase, -0.77, 0.35, -0.69, 0.34, 43.0, 56.0, "pizarra", true, "ladrillo")
	for x: float in [0.39, 0.75]:
		E.caja(l, x, x + 0.07, -0.38, 0.38, 0.0, 3.0, m["hormigon"], "cimiento_invernadero")
	for y: float in [-0.38, 0.31]:
		E.caja(l, 0.39, 0.82, y, y + 0.07, 0.0, 3.0, m["hormigon"], "cimiento_invernadero")
	if fase > 0:
		for x: float in [0.42, 0.79]:
			for y: float in [-0.35, 0.34]:
				A.poste(l, x, y, 3.0, B.altura(fase, 22.0, 3.0), 0.7, m["hierro"], "invernadero")
	if fase == 3:
		E.caja(l, 0.42, 0.79, -0.35, 0.34, 3.0, 22.0, m["cristal_vano"], "cristal")
		for x: float in [0.42, 0.60, 0.79]:
			A.poste(l, x, 0.35, 3.0, 22.0, 0.7, m["hormigon"], "marco_invernadero")
		for y: float in [-0.35, 0.0, 0.34]:
			A.poste(l, 0.80, y, 3.0, 22.0, 0.7, m["hormigon"], "marco_invernadero")
	B.tejado(l, m, fase, 0.39, 0.82, -0.38, 0.37, 22.0, 29.0, "cristal_vano", false, "cristal_vano")
	if fase == 0:
		E.caja(l, -0.22, 0.02, 0.38, 0.53, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.36, 0.10, 4.0, B.altura(fase, 22.0, 4.0), m["equipo"], "puerta", 0.31)
	else:
		A.puerta(l, m, true, -0.36, 0.10, 22.0, 0.31, "equipo")
		A.ventana(l, m, true, 0.03, 0.11, 12.0, 27.0, 0.31, "cristal_vano", "hormigon")
		A.ventana(l, m, true, -0.37, 0.10, 30.0, 40.0, 0.31, "cristal_vano", "hormigon")
		A.ventana(l, m, true, 0.03, 0.10, 30.0, 40.0, 0.31, "cristal_vano", "hormigon")
		l.cara([Lienzo.casilla(-0.57, -0.11, 55.0), Lienzo.casilla(-0.18, -0.11, 55.0),
			Lienzo.casilla(-0.18, 0.16, 48.0), Lienzo.casilla(-0.57, 0.16, 48.0)],
			m["cristal_vano"], "panel_solar")
		E.caja(l, 0.06, 0.28, 0.52, 0.71, 0.0, 4.0, m["piedra_clara"], "jardinera")
		E.matas(l, [[0.10, 0.57, 4.0], [0.22, 0.62, 4.0]], m["mata"])
		B.indicador(l, m, -0.14, 0.32, 24.0, t)
