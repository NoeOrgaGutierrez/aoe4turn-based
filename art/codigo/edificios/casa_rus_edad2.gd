extends RefCounted
## Vivienda de troncos de las tribus eslavas, con granero elevado y hogar exterior.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_rus_age2": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_rus_age2_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.73, 0.13]:
		E.caja(l, x, x + 0.09, -0.62, 0.28, 0.0, 3.0, m["roca"], "cimiento")
	for y: float in [-0.62, 0.19]:
		E.caja(l, -0.73, 0.22, y, y + 0.09, 0.0, 3.0, m["roca"], "cimiento")
	if fase == 3:
		E.caja(l, -0.73, 0.22, -0.62, 0.28, 3.0, 25.0, m["tronco"], "muro")
	elif fase > 0:
		for x: float in [-0.73, 0.10]:
			E.caja(l, x, x + 0.12, -0.62, 0.28, 3.0, B.altura(fase, 25.0, 3.0), m["tronco"], "muro")
		for y: float in [-0.62, 0.16]:
			E.caja(l, -0.73, 0.22, y, y + 0.12, 3.0, B.altura(fase, 25.0, 3.0), m["tronco"], "muro")
	B.tejado(l, m, fase, -0.78, 0.27, -0.67, 0.33, 25.0, 49.0, "paja", false, "tronco")
	for x: float in [0.39, 0.72]:
		for y: float in [-0.45, 0.02]:
			E.caja(l, x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.0, 2.0, m["roca"], "base_granero")
			if fase > 0:
				A.poste(l, x, y, 2.0, B.altura(fase, 10.0, 2.0), 0.9, m["madera_lisa"], "poste_granero")
	if fase >= 2:
		E.caja(l, 0.35, 0.76, -0.49, 0.06, 9.0, 12.0, m["madera_lisa"], "suelo_granero")
		E.caja(l, 0.36, 0.75, -0.48, 0.05, 12.0, 22.0, m["tronco"], "granero")
	B.tejado(l, m, fase, 0.31, 0.80, -0.53, 0.10, 22.0, 31.0, "paja", false, "tronco")
	if fase == 0:
		E.caja(l, -0.31, -0.11, 0.36, 0.52, 0.0, 2.0, m["equipo"], "material")
	elif fase < 3:
		E.hueco(l, true, -0.30, 0.10, 3.0, B.altura(fase, 19.0, 3.0), m["equipo"], "puerta", 0.29)
	else:
		A.puerta(l, m, true, -0.30, 0.11, 19.0, 0.29, "equipo")
		A.ventana(l, m, true, -0.60, 0.045, 14.0, 20.0, 0.29, "vano", "madera_oscura", false, false)
		E.hueco(l, true, 0.55, 0.08, 14.0, 20.0, m["madera_oscura"], "abertura_granero", 0.07)
		E.troncos(l, 0.36, 0.66, 0.22, m["madera_lisa"], 2)
		A.tinaja(l, m, -0.63, 0.51, 0.55)
	A.hoguera(l, m, 0.51, 0.70, t, fase == 3, 0.55)
