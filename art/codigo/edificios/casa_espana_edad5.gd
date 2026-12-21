extends RefCounted
## Vivienda de la España industrial, con balcón de hierro y taller anejo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_espana_age5": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_espana_age5_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.70, 0.21]:
		E.caja(l, x, x + 0.10, -0.65, 0.34, 0.0, 5.0, m["piedra"], "cimiento")
	for y: float in [-0.65, 0.24]:
		E.caja(l, -0.70, 0.31, y, y + 0.10, 0.0, 5.0, m["piedra"], "cimiento")
	if fase == 3:
		E.caja(l, -0.70, 0.31, -0.65, 0.34, 5.0, 51.0, m["ladrillo"], "muro")
	elif fase > 0:
		for x: float in [-0.70, 0.19]:
			E.caja(l, x, x + 0.12, -0.65, 0.34, 5.0, B.altura(fase, 51.0, 5.0), m["ladrillo"], "muro")
		for y: float in [-0.65, 0.22]:
			E.caja(l, -0.70, 0.31, y, y + 0.12, 5.0, B.altura(fase, 51.0, 5.0), m["ladrillo"], "muro")
	B.tejado(l, m, fase, -0.74, 0.35, -0.69, 0.38, 51.0, 63.0, "pizarra", true, "ladrillo")
	for x: float in [0.35, 0.66]:
		E.caja(l, x, x + 0.08, -0.35, 0.35, 0.0, 4.0, m["piedra"], "cimiento_taller")
	for y: float in [-0.35, 0.27]:
		E.caja(l, 0.35, 0.74, y, y + 0.08, 0.0, 4.0, m["piedra"], "cimiento_taller")
	if fase == 3:
		E.caja(l, 0.35, 0.74, -0.35, 0.35, 4.0, 22.0, m["cal"], "taller")
	elif fase > 0:
		for x: float in [0.35, 0.65]:
			E.caja(l, x, x + 0.09, -0.35, 0.35, 4.0, B.altura(fase, 22.0), m["cal"], "taller")
		for y: float in [-0.35, 0.26]:
			E.caja(l, 0.35, 0.74, y, y + 0.09, 4.0, B.altura(fase, 22.0), m["cal"], "taller")
	B.tejado(l, m, fase, 0.31, 0.78, -0.39, 0.39, 22.0, 30.0, "tejado", false, "cal")
	if fase == 0:
		E.caja(l, -0.15, 0.10, 0.42, 0.57, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.30, 0.11, 5.0, B.altura(fase, 22.0, 5.0), m["equipo"], "puerta", 0.35)
	else:
		A.puerta(l, m, true, -0.30, 0.11, 22.0, 0.35, "equipo")
		A.ventana(l, m, true, -0.30, 0.10, 31.0, 45.0, 0.35, "equipo", "piedra_clara", true)
		A.ventana(l, m, false, -0.25, 0.08, 32.0, 44.0, 0.32, "cristal_vano", "piedra_clara")
		A.puerta(l, m, false, -0.10, 0.09, 15.0, 0.75, "madera")
		E.caja(l, -0.51, -0.09, 0.34, 0.47, 28.0, 30.0, m["piedra_clara"], "balcon")
		for x: float in [-0.49, -0.38, -0.27, -0.16, -0.09]:
			A.poste(l, x, 0.47, 30.0, 38.0, 0.65, m["hierro_fino"], "barandilla")
		B.viga(l, m, Vector3(-0.51, 0.47, 38.0), Vector3(-0.09, 0.47, 38.0), "hierro", 0.65)
		A.chimenea(l, m, -0.53, -0.40, 0.07, 55.0, 68.0, "ladrillo")
		E.humo(l, Lienzo.casilla(-0.53, -0.40, 69.0), m["humo"], float(t) / 3.0, 2, 3.0)
		A.tinaja(l, m, 0.66, 0.37, 0.55)
