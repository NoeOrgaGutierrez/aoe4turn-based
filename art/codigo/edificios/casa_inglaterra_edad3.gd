extends RefCounted
## Vivienda medieval inglesa de entramado, paja y chimenea de piedra.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_inglaterra_age3": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_inglaterra_age3_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.70, 0.30]:
		E.caja(l, x, x + 0.09, -0.65, 0.28, 0.0, 4.0, m["piedra"], "cimiento")
	for y: float in [-0.65, 0.19]:
		E.caja(l, -0.70, 0.39, y, y + 0.09, 0.0, 4.0, m["piedra"], "cimiento")
	for y: float in [-0.43, 0.36]:
		E.caja(l, 0.69, 0.79, y, y + 0.10, 0.0, 3.0, m["piedra"], "cimiento_cobertizo")
	if fase == 3:
		E.caja(l, -0.70, 0.39, -0.65, 0.28, 4.0, 34.0, m["cal"], "muro")
	elif fase > 0:
		for x: float in [-0.70, 0.28]:
			E.caja(l, x, x + 0.11, -0.65, 0.28, 4.0, B.altura(fase, 34.0, 4.0), m["cal"], "muro")
		for y: float in [-0.65, 0.17]:
			E.caja(l, -0.70, 0.39, y, y + 0.11, 4.0, B.altura(fase, 34.0, 4.0), m["cal"], "muro")
	if fase > 0:
		for x: float in [-0.68, -0.16, 0.36]:
			A.poste(l, x, 0.29, 4.0, B.altura(fase, 34.0, 4.0), 0.9, m["madera_oscura"], "entramado")
	B.tejado(l, m, fase, -0.75, 0.44, -0.71, 0.34, 34.0, 59.0, "paja", true, "cal")
	if fase > 0:
		for y: float in [-0.38, 0.41]:
			A.poste(l, 0.74, y, 3.0, B.altura(fase, 19.0, 3.0), 0.9, m["madera_oscura"], "cobertizo")
	B.tejado(l, m, fase, 0.34, 0.81, -0.46, 0.48, 19.0, 27.0, "paja", false, "madera")
	if fase == 0:
		E.caja(l, -0.20, 0.04, 0.42, 0.57, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.16, 0.10, 4.0, B.altura(fase, 21.0, 4.0), m["equipo"], "puerta", 0.29)
	else:
		A.puerta(l, m, true, -0.16, 0.11, 21.0, 0.29, "equipo")
		A.ventana(l, m, true, -0.50, 0.06, 20.0, 28.0, 0.30, "vano", "madera_oscura", false, false)
		A.ventana(l, m, true, 0.20, 0.06, 20.0, 28.0, 0.30, "vano", "madera_oscura", false, false)
		B.viga(l, m, Vector3(-0.68, 0.30, 30.0), Vector3(0.36, 0.30, 30.0), "madera_oscura", 0.8)
		B.viga(l, m, Vector3(-0.65, 0.31, 5.0), Vector3(-0.20, 0.31, 30.0), "madera_oscura", 0.7)
		B.viga(l, m, Vector3(0.40, -0.61, 34.0), Vector3(0.40, -0.18, 56.0), "madera_oscura", 0.7)
		B.viga(l, m, Vector3(0.40, 0.25, 34.0), Vector3(0.40, -0.18, 56.0), "madera_oscura", 0.7)
		A.chimenea(l, m, 0.16, -0.39, 0.09, 42.0, 64.0, "piedra")
		E.humo(l, Lienzo.casilla(0.16, -0.39, 65.0), m["humo"], float(t) / 3.0, 2, 3.0)
		A.tinaja(l, m, -0.59, 0.50, 0.60)
		E.troncos(l, 0.40, 0.73, 0.47, m["madera_lisa"], 2)
