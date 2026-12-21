extends RefCounted
## Vivienda rusa del siglo XIX, con fachada tallada y baño de madera separado.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_rus_age5": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_rus_age5_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
		E.caja(l, -0.74, 0.22, -0.65, 0.25, 5.0, 43.0, m["madera"], "muro")
	elif fase > 0:
		for x: float in [-0.74, 0.10]:
			E.caja(l, x, x + 0.12, -0.65, 0.25, 5.0, B.altura(fase, 43.0, 5.0), m["madera"], "muro")
		for y: float in [-0.65, 0.13]:
			E.caja(l, -0.74, 0.22, y, y + 0.12, 5.0, B.altura(fase, 43.0, 5.0), m["madera"], "muro")
	B.tejado(l, m, fase, -0.79, 0.27, -0.70, 0.30, 43.0, 61.0, "chapa", true, "madera")
	for x: float in [0.39, 0.70]:
		for y: float in [-0.46, 0.06]:
			E.caja(l, x - 0.04, x + 0.04, y - 0.04, y + 0.04, 0.0, 3.0, m["piedra"], "base_bano")
	if fase == 3:
		E.caja(l, 0.35, 0.74, -0.50, 0.10, 3.0, 20.0, m["tronco"], "bano")
	elif fase > 0:
		for x: float in [0.35, 0.66]:
			E.caja(l, x, x + 0.08, -0.50, 0.10, 3.0, B.altura(fase, 20.0, 3.0), m["tronco"], "bano")
		for y: float in [-0.50, 0.02]:
			E.caja(l, 0.35, 0.74, y, y + 0.08, 3.0, B.altura(fase, 20.0, 3.0), m["tronco"], "bano")
	B.tejado(l, m, fase, 0.31, 0.78, -0.54, 0.14, 20.0, 30.0, "madera", false, "tronco")
	for x: float in [-0.46, -0.14]:
		E.caja(l, x - 0.04, x + 0.04, 0.45, 0.53, 0.0, 2.0, m["piedra"], "base_portico")
		if fase > 0:
			A.poste(l, x, 0.49, 2.0, B.altura(fase, 23.0, 2.0), 0.7, m["madera_lisa"], "portico")
	B.tejado(l, m, fase, -0.50, -0.10, 0.22, 0.56, 23.0, 29.0, "chapa", false, "madera")
	if fase == 0:
		E.caja(l, -0.40, -0.19, 0.33, 0.48, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.30, 0.10, 5.0, B.altura(fase, 20.0, 5.0), m["equipo"], "puerta", 0.26)
	else:
		A.puerta(l, m, true, -0.30, 0.10, 20.0, 0.26, "equipo")
		E.caja(l, -0.47, -0.13, 0.26, 0.45, 0.0, 3.0, m["piedra"], "escalon")
		B.viga(l, m, Vector3(-0.72, 0.26, 22.0), Vector3(0.20, 0.26, 22.0), "hueso", 0.6)
		for x: float in [-0.58, 0.03]:
			A.ventana(l, m, true, x, 0.055, 25.0, 36.0, 0.26, "cristal_vano", "hueso", true, false)
			B.viga(l, m, Vector3(x - 0.09, 0.27, 38.0), Vector3(x + 0.09, 0.27, 38.0), "hueso", 0.8)
		A.ventana(l, m, false, -0.37, 0.055, 24.0, 35.0, 0.23, "cristal_vano", "equipo", true, false)
		A.puerta(l, m, true, 0.55, 0.07, 15.0, 0.11, "madera_oscura", "hueso", false)
		A.chimenea(l, m, -0.47, -0.44, 0.08, 52.0, 65.0, "ladrillo")
		B.humo(l, m, -0.47, -0.44, 66.0, t)
		E.troncos(l, 0.39, 0.70, 0.30, m["madera_lisa"], 2)
