extends RefCounted
## Casa medieval peninsular de cal y piedra, con cobertizo y chimenea.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_espana_age3": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_espana_age3_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.70, 0.18]:
		E.caja(l, x, x + 0.09, -0.65, 0.36, 0.0, 5.0, m["piedra"], "cimiento")
	for y: float in [-0.65, 0.27]:
		E.caja(l, -0.70, 0.27, y, y + 0.09, 0.0, 5.0, m["piedra"], "cimiento")
	for x: float in [0.35, 0.72]:
		E.caja(l, x - 0.06, x + 0.06, 0.36, 0.48, 0.0, 3.0, m["piedra"], "cimiento_cobertizo")
	if fase == 3:
		E.caja(l, -0.70, 0.27, -0.65, 0.36, 5.0, 38.0, m["cal"], "muro")
	elif fase > 0:
		for x: float in [-0.70, 0.16]:
			E.caja(l, x, x + 0.11, -0.65, 0.36, 5.0, B.altura(fase, 38.0, 5.0), m["cal"], "muro")
		for y: float in [-0.65, 0.25]:
			E.caja(l, -0.70, 0.27, y, y + 0.11, 5.0, B.altura(fase, 38.0, 5.0), m["cal"], "muro")
	B.tejado(l, m, fase, -0.74, 0.31, -0.69, 0.40, 38.0, 54.0, "tejado", true, "cal")
	if fase > 0:
		B.columnas(l, m, fase, [0.35, 0.72], 0.42, 3.0, 20.0, "madera_lisa")
	if fase >= 2:
		B.tejado(l, m, fase, 0.28, 0.78, -0.30, 0.46, 20.0, 28.0, "tejado", false, "madera")
	if fase == 0:
		E.caja(l, 0.36, 0.62, 0.42, 0.59, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.24, 0.10, 5.0, B.altura(fase, 23.0, 5.0), m["equipo"], "puerta", 0.37)
	else:
		A.puerta(l, m, true, -0.24, 0.11, 23.0, 0.37, "equipo")
		A.ventana(l, m, true, -0.55, 0.07, 23.0, 32.0, 0.37, "vano", "madera_oscura", false, false)
		A.ventana(l, m, false, -0.35, 0.07, 23.0, 32.0, 0.28, "vano", "madera_oscura", false, false)
		for x: float in [-0.67, 0.22]:
			A.poste(l, x, 0.37, 5.0, 37.0, 0.8, m["madera_oscura"], "entramado")
		B.viga(l, m, Vector3(-0.68, 0.37, 35.0), Vector3(0.25, 0.37, 35.0), "madera_oscura", 0.8)
		A.chimenea(l, m, -0.51, -0.39, 0.07, 43.0, 61.0, "piedra")
		E.humo(l, Lienzo.casilla(-0.51, -0.39, 62.0), m["humo"], float(t) / 3.0, 2, 3.0)
		A.tinaja(l, m, -0.56, 0.50, 0.62)
		E.troncos(l, 0.36, 0.70, 0.41, m["madera_lisa"], 2)
