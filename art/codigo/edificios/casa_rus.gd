extends RefCounted
## Refugio de los cazadores del bosque oriental, con cubierta de piel y leñera.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_rus": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_rus_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := B.materiales(l)
	m["piel_bosque"] = l.material([Color8(82, 62, 42), Color8(123, 92, 63), Color8(162, 126, 91),
		Color8(195, 160, 122), Color8(221, 193, 157)], false, false, A.pieles(16.0, 20.0))
	var animada := clave.ends_with("_anim")
	_casa(l, m, 3 if animada else i, i if animada else 0)
	return l


func _casa(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	for x: float in [-0.71, 0.20]:
		E.caja(l, x, x + 0.09, -0.62, 0.31, 0.0, 3.0, m["roca"], "cimiento")
	for y: float in [-0.62, 0.22]:
		E.caja(l, -0.71, 0.29, y, y + 0.09, 0.0, 3.0, m["roca"], "cimiento")
	if fase == 3:
		E.caja(l, -0.71, 0.29, -0.62, 0.31, 3.0, 18.0, m["tronco"], "muro")
	elif fase > 0:
		for x: float in [-0.71, 0.18]:
			E.caja(l, x, x + 0.11, -0.62, 0.31, 3.0, B.altura(fase, 18.0, 3.0), m["tronco"], "muro")
		for y: float in [-0.62, 0.20]:
			E.caja(l, -0.71, 0.29, y, y + 0.11, 3.0, B.altura(fase, 18.0, 3.0), m["tronco"], "muro")
	B.tejado(l, m, fase, -0.76, 0.34, -0.67, 0.36, 18.0, 47.0, "piel_bosque", false, "tronco")
	for y: float in [-0.45, 0.35]:
		E.caja(l, 0.70, 0.79, y, y + 0.09, 0.0, 2.0, m["roca"], "base_lenera")
	if fase > 0:
		for y: float in [-0.40, 0.40]:
			A.poste(l, 0.75, y, 2.0, B.altura(fase, 15.0, 2.0), 0.9, m["madera_lisa"], "lenera")
	B.tejado(l, m, fase, 0.31, 0.81, -0.48, 0.47, 15.0, 24.0, "piel_clara", false, "madera")
	if fase == 0:
		E.caja(l, -0.34, -0.10, 0.40, 0.55, 0.0, 2.0, m["equipo"], "piel_plegada")
	elif fase < 3:
		E.hueco(l, true, -0.22, 0.10, 3.0, B.altura(fase, 16.0, 3.0), m["equipo"], "puerta", 0.32)
	else:
		E.hueco(l, true, -0.22, 0.11, 3.0, 16.0, m["equipo"], "piel_puerta", 0.32)
		B.viga(l, m, Vector3(-0.67, 0.33, 18.0), Vector3(-0.22, 0.33, 45.0), "madera_lisa", 0.8)
		B.viga(l, m, Vector3(0.25, 0.33, 18.0), Vector3(-0.22, 0.33, 45.0), "madera_lisa", 0.8)
		E.troncos(l, 0.39, 0.72, 0.17, m["madera_lisa"], 2)
		A.tinaja(l, m, -0.58, 0.53, 0.55)
	A.hoguera(l, m, 0.62, 0.72, t, fase == 3, 0.55)
