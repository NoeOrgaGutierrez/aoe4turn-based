extends RefCounted
## Casa de Moscovia con ventana tallada, galerías de madera y taller cubierto.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_rus_age4": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_rus_age4_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
		E.caja(l, x, x + 0.09, -0.65, 0.24, 0.0, 5.0, m["piedra"], "cimiento")
	for y: float in [-0.65, 0.15]:
		E.caja(l, -0.73, 0.22, y, y + 0.09, 0.0, 5.0, m["piedra"], "cimiento")
	if fase == 3:
		E.caja(l, -0.73, 0.22, -0.65, 0.24, 5.0, 37.0, m["tronco"], "muro")
	elif fase > 0:
		for x: float in [-0.73, 0.10]:
			E.caja(l, x, x + 0.12, -0.65, 0.24, 5.0, B.altura(fase, 37.0, 5.0), m["tronco"], "muro")
		for y: float in [-0.65, 0.12]:
			E.caja(l, -0.73, 0.22, y, y + 0.12, 5.0, B.altura(fase, 37.0, 5.0), m["tronco"], "muro")
	B.tejado(l, m, fase, -0.79, 0.28, -0.71, 0.30, 37.0, 62.0, "tejado", true, "tronco")
	for x: float in [-0.64, 0.10]:
		E.caja(l, x - 0.04, x + 0.04, 0.39, 0.47, 0.0, 3.0, m["piedra"], "base_galeria")
		if fase > 0:
			A.poste(l, x, 0.43, 3.0, B.altura(fase, 27.0, 3.0), 0.9, m["madera_lisa"], "galeria")
	B.tejado(l, m, fase, -0.73, 0.18, 0.19, 0.50, 27.0, 34.0, "madera", true, "madera")
	for y: float in [-0.48, 0.13]:
		E.caja(l, 0.68, 0.78, y, y + 0.10, 0.0, 3.0, m["piedra"], "base_taller")
		if fase > 0:
			A.poste(l, 0.73, y + 0.05, 3.0, B.altura(fase, 20.0, 3.0), 0.9, m["madera_lisa"], "taller")
	B.tejado(l, m, fase, 0.30, 0.80, -0.54, 0.28, 20.0, 30.0, "madera", false, "madera")
	if fase == 0:
		E.caja(l, -0.40, -0.18, 0.31, 0.46, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.32, 0.10, 5.0, B.altura(fase, 20.0, 5.0), m["equipo"], "puerta", 0.25)
	else:
		A.puerta(l, m, true, -0.32, 0.10, 21.0, 0.25, "equipo")
		A.ventana(l, m, false, -0.42, 0.055, 25.0, 33.0, 0.23, "cristal_vano", "hueso", true, false)
		A.ventana(l, m, false, -0.10, 0.055, 25.0, 33.0, 0.23, "cristal_vano", "equipo", true, false)
		B.viga(l, m, Vector3(-0.68, 0.26, 34.0), Vector3(0.13, 0.26, 34.0), "hueso", 0.7)
		B.viga(l, m, Vector3(0.23, -0.65, 37.0), Vector3(0.23, -0.20, 61.0), "hueso", 0.7)
		B.viga(l, m, Vector3(0.23, 0.24, 37.0), Vector3(0.23, -0.20, 61.0), "hueso", 0.7)
		A.chimenea(l, m, -0.53, -0.42, 0.08, 46.0, 65.0, "ladrillo")
		B.humo(l, m, -0.53, -0.42, 66.0, t)
		E.caja(l, 0.40, 0.66, -0.35, -0.15, 3.0, 10.0, m["madera"], "mesa_taller")
		E.troncos(l, 0.39, 0.70, 0.19, m["madera_lisa"], 2)
		A.tinaja(l, m, -0.68, 0.65, 0.50)
