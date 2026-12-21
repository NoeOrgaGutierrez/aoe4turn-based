extends RefCounted
## Vivienda rusa moderna de paneles con balcones acristalados y pabellón de patio.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_rus_age6": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_rus_age6_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.74, 0.13]:
		E.caja(l, x, x + 0.09, -0.65, 0.25, 0.0, 5.0, m["piedra"], "cimiento")
	for y: float in [-0.65, 0.16]:
		E.caja(l, -0.74, 0.22, y, y + 0.09, 0.0, 5.0, m["piedra"], "cimiento")
	if fase == 3:
		E.caja(l, -0.74, 0.22, -0.65, 0.25, 5.0, 48.0, m["hormigon"], "muro")
	elif fase > 0:
		for x: float in [-0.74, 0.10]:
			E.caja(l, x, x + 0.12, -0.65, 0.25, 5.0, B.altura(fase, 48.0, 5.0), m["hormigon"], "muro")
		for y: float in [-0.65, 0.13]:
			E.caja(l, -0.74, 0.22, y, y + 0.12, 5.0, B.altura(fase, 48.0, 5.0), m["hormigon"], "muro")
	if fase >= 2:
		E.caja(l, -0.78, 0.26, -0.69, 0.29, 48.0, 51.0, m["hormigon_oscuro"], "cubierta")
	for x: float in [0.40, 0.73]:
		for y: float in [-0.36, 0.16]:
			E.caja(l, x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.0, 2.0, m["piedra"], "base_pabellon")
			if fase > 0:
				A.poste(l, x, y, 2.0, B.altura(fase, 19.0, 2.0), 0.8, m["madera_lisa"], "pabellon")
	B.tejado(l, m, fase, 0.35, 0.78, -0.41, 0.21, 19.0, 27.0, "cobre", false, "madera")
	if fase == 0:
		E.caja(l, -0.37, -0.17, 0.32, 0.47, 0.0, 2.0, m["equipo"], "panel")
	elif fase < 3:
		E.hueco(l, true, -0.30, 0.10, 5.0, B.altura(fase, 20.0, 5.0), m["equipo"], "puerta", 0.26)
	else:
		A.puerta(l, m, true, -0.30, 0.10, 20.0, 0.26, "equipo")
		for z: float in [23.0, 36.0]:
			for x: float in [-0.58, 0.01]:
				A.ventana(l, m, true, x, 0.06, z, z + 8.0, 0.26, "cristal_vano", "piedra_lisa")
			E.caja(l, -0.17, 0.16, 0.25, 0.39, z - 2.0, z, m["piedra_lisa"], "balcon")
			A.ventana(l, m, true, -0.005, 0.12, z, z + 8.0, 0.40, "cristal", "piedra_lisa", true, false)
		A.ventana(l, m, false, -0.33, 0.09, 26.0, 36.0, 0.23, "cristal", "equipo")
		E.caja(l, 0.42, 0.71, -0.25, -0.12, 8.0, 10.0, m["madera_lisa"], "banco")
		for x: float in [0.46, 0.67]:
			A.poste(l, x, -0.18, 2.0, 8.0, 0.6, m["madera_lisa"], "banco")
		E.caja(l, -0.60, -0.40, -0.52, -0.33, 51.0, 55.0, m["chapa"], "ventilacion")
		B.jardin(l, m, -0.59, 0.53)
		B.indicador(l, m, -0.30, 0.27, 21.0, t)
