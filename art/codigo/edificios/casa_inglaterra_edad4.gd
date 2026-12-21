extends RefCounted
## Casa Tudor de entramado y planta superior volada con tienda lateral.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_inglaterra_age4": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_inglaterra_age4_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.66, 0.21]:
		E.caja(l, x, x + 0.09, -0.62, 0.24, 0.0, 4.0, m["piedra"], "cimiento")
	for y: float in [-0.62, 0.15]:
		E.caja(l, -0.66, 0.30, y, y + 0.09, 0.0, 4.0, m["piedra"], "cimiento")
	for y: float in [-0.38, 0.38]:
		E.caja(l, 0.70, 0.80, y, y + 0.10, 0.0, 3.0, m["piedra"], "basa_tienda")
	if fase == 3:
		E.caja(l, -0.66, 0.30, -0.62, 0.24, 4.0, 23.0, m["cal"], "planta_baja")
	elif fase > 0:
		for x: float in [-0.66, 0.19]:
			E.caja(l, x, x + 0.11, -0.62, 0.24, 4.0, B.altura(fase, 23.0, 4.0), m["cal"], "planta_baja")
		for y: float in [-0.62, 0.13]:
			E.caja(l, -0.66, 0.30, y, y + 0.11, 4.0, B.altura(fase, 23.0, 4.0), m["cal"], "planta_baja")
	if fase >= 2:
		E.caja(l, -0.72, 0.36, -0.68, 0.30, 23.0, 26.0, m["madera_oscura"], "voladizo")
		if fase == 3:
			E.caja(l, -0.72, 0.36, -0.68, 0.30, 26.0, 43.0, m["cal"], "planta_alta")
		else:
			for x: float in [-0.72, 0.25]:
				E.caja(l, x, x + 0.11, -0.68, 0.30, 26.0, 43.0, m["cal"], "planta_alta")
	B.tejado(l, m, fase, -0.76, 0.40, -0.72, 0.34, 43.0, 62.0, "tejado", false, "cal")
	if fase > 0:
		for y: float in [-0.33, 0.43]:
			A.poste(l, 0.75, y, 3.0, B.altura(fase, 19.0, 3.0), 0.9, m["madera_oscura"], "tienda")
	B.tejado(l, m, fase, 0.31, 0.82, -0.41, 0.49, 19.0, 26.0, "tejado", false, "madera")
	if fase == 0:
		E.caja(l, -0.26, -0.04, 0.39, 0.54, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.18, 0.10, 4.0, B.altura(fase, 20.0, 4.0), m["equipo"], "puerta", 0.25)
	else:
		A.puerta(l, m, true, -0.18, 0.10, 20.0, 0.25, "equipo")
		for x: float in [-0.68, -0.18, 0.32]:
			A.poste(l, x, 0.31, 26.0, 42.0, 0.9, m["madera_oscura"], "entramado")
		B.viga(l, m, Vector3(-0.68, 0.32, 43.0), Vector3(-0.18, 0.32, 60.0), "madera_oscura", 0.8)
		B.viga(l, m, Vector3(0.32, 0.32, 43.0), Vector3(-0.18, 0.32, 60.0), "madera_oscura", 0.8)
		for x: float in [-0.47, 0.13]:
			A.ventana(l, m, true, x, 0.06, 30.0, 39.0, 0.32, "equipo", "madera_oscura", false)
		A.chimenea(l, m, -0.51, -0.42, 0.08, 48.0, 67.0, "ladrillo")
		E.humo(l, Lienzo.casilla(-0.51, -0.42, 68.0), m["humo"], float(t) / 3.0, 2, 3.0)
		A.tinaja(l, m, 0.48, 0.40, 0.62)
		E.caja(l, 0.48, 0.77, -0.20, 0.20, 4.0, 10.0, m["madera_lisa"], "mostrador")
