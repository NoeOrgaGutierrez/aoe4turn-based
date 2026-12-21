extends RefCounted
## Izba de la Rus medieval, con pórtico, cobertizo y cubierta de tablas.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_rus_age3": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_rus_age3_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
		E.caja(l, x, x + 0.09, -0.65, 0.24, 0.0, 4.0, m["piedra"], "cimiento")
	for y: float in [-0.65, 0.15]:
		E.caja(l, -0.73, 0.22, y, y + 0.09, 0.0, 4.0, m["piedra"], "cimiento")
	if fase == 3:
		E.caja(l, -0.73, 0.22, -0.65, 0.24, 4.0, 32.0, m["tronco"], "muro")
	elif fase > 0:
		for x: float in [-0.73, 0.10]:
			E.caja(l, x, x + 0.12, -0.65, 0.24, 4.0, B.altura(fase, 32.0), m["tronco"], "muro")
		for y: float in [-0.65, 0.12]:
			E.caja(l, -0.73, 0.22, y, y + 0.12, 4.0, B.altura(fase, 32.0), m["tronco"], "muro")
	B.tejado(l, m, fase, -0.78, 0.27, -0.70, 0.29, 32.0, 57.0, "madera", false, "tronco")
	for y: float in [-0.46, 0.14]:
		E.caja(l, 0.68, 0.78, y, y + 0.10, 0.0, 3.0, m["piedra"], "cimiento_cobertizo")
		if fase > 0:
			A.poste(l, 0.73, y + 0.05, 3.0, B.altura(fase, 19.0, 3.0), 0.9,
				m["madera_lisa"], "poste_cobertizo")
	B.tejado(l, m, fase, 0.30, 0.80, -0.51, 0.29, 19.0, 29.0, "madera", false, "madera")
	for x: float in [-0.46, -0.12]:
		E.caja(l, x - 0.04, x + 0.04, 0.50, 0.58, 0.0, 2.0, m["piedra"], "cimiento_portico")
		if fase > 0:
			A.poste(l, x, 0.54, 2.0, B.altura(fase, 25.0, 2.0), 0.8, m["madera_lisa"], "portico")
	B.tejado(l, m, fase, -0.50, -0.08, 0.20, 0.61, 25.0, 32.0, "madera", false, "madera")
	if fase == 0:
		E.caja(l, -0.34, -0.12, 0.34, 0.50, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.29, 0.10, 4.0, B.altura(fase, 20.0), m["equipo"], "puerta", 0.25)
	else:
		A.puerta(l, m, true, -0.29, 0.10, 20.0, 0.25, "equipo")
		A.ventana(l, m, false, -0.30, 0.045, 18.0, 26.0, 0.23, "vano", "hueso", true, false)
		A.ventana(l, m, true, 0.05, 0.045, 18.0, 26.0, 0.25, "vano", "hueso", true, false)
		B.viga(l, m, Vector3(-0.74, 0.25, 32.0), Vector3(-0.25, 0.25, 57.0), "hueso", 0.6)
		B.viga(l, m, Vector3(0.23, 0.25, 32.0), Vector3(-0.25, 0.25, 57.0), "hueso", 0.6)
		A.chimenea(l, m, -0.48, -0.42, 0.08, 43.0, 61.0, "piedra")
		B.humo(l, m, -0.48, -0.42, 62.0, t)
		E.troncos(l, 0.40, 0.71, 0.18, m["madera_lisa"], 2)
		A.tinaja(l, m, -0.62, 0.47, 0.55)
