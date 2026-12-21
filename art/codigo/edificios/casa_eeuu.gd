extends RefCounted
## Vivienda de corteza de los bosques orientales, con secadero y hogar.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_eeuu": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_eeuu_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := B.materiales(l)
	m["corteza"] = l.material([Color8(68, 47, 34), Color8(104, 72, 48), Color8(142, 103, 70),
		Color8(180, 140, 101), Color8(210, 178, 139)], false, false, A.pieles(14.0, 12.0))
	var animada := clave.ends_with("_anim")
	_casa(l, m, 3 if animada else i, i if animada else 0)
	return l


func _casa(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	for x: float in [-0.76, 0.26]:
		E.caja(l, x, x + 0.07, -0.57, 0.17, 0.0, 2.0, m["roca"], "base")
	for y: float in [-0.57, 0.10]:
		E.caja(l, -0.76, 0.33, y, y + 0.07, 0.0, 2.0, m["roca"], "base")
	if fase == 3:
		E.caja(l, -0.76, 0.33, -0.57, 0.17, 2.0, 16.0, m["corteza"], "corteza")
	elif fase > 0:
		for x: float in [-0.76, 0.25]:
			E.caja(l, x, x + 0.08, -0.57, 0.17, 2.0, B.altura(fase, 16.0, 2.0), m["corteza"], "corteza")
		for y: float in [-0.57, 0.09]:
			E.caja(l, -0.76, 0.33, y, y + 0.08, 2.0, B.altura(fase, 16.0, 2.0), m["corteza"], "corteza")
	if fase >= 2:
		for x: float in [-0.71, -0.25, 0.28]:
			for s: float in [-1.0, 1.0]:
				B.viga(l, m, Vector3(x, -0.20 + s * 0.38, 16.0),
					Vector3(x, -0.20 + s * 0.24, 31.0), "rollizo_liso", 0.7)
				B.viga(l, m, Vector3(x, -0.20 + s * 0.24, 31.0),
					Vector3(x, -0.20, 36.0), "rollizo_liso", 0.7)
	if fase == 3:
		for s: float in [-1.0, 1.0]:
			l.cara([Lienzo.casilla(-0.80, -0.20 + s * 0.40, 16.0),
				Lienzo.casilla(0.37, -0.20 + s * 0.40, 16.0),
				Lienzo.casilla(0.37, -0.20 + s * 0.24, 31.0),
				Lienzo.casilla(-0.80, -0.20 + s * 0.24, 31.0)], m["corteza"], "cubierta")
			l.cara([Lienzo.casilla(-0.80, -0.20 + s * 0.24, 31.0),
				Lienzo.casilla(0.37, -0.20 + s * 0.24, 31.0),
				Lienzo.casilla(0.37, -0.20, 36.0),
				Lienzo.casilla(-0.80, -0.20, 36.0)], m["corteza"], "cubierta")
		l.cara([Lienzo.casilla(0.34, -0.59, 16.0), Lienzo.casilla(0.34, 0.19, 16.0),
			Lienzo.casilla(0.34, 0.04, 31.0), Lienzo.casilla(0.34, -0.20, 36.0),
			Lienzo.casilla(0.34, -0.44, 31.0)], m["corteza"], "testero")
		for x: float in [-0.71, -0.25, 0.28]:
			for s: float in [-1.0, 1.0]:
				B.viga(l, m, Vector3(x, -0.20 + s * 0.40, 16.5),
					Vector3(x, -0.20 + s * 0.25, 31.5), "rollizo_liso", 0.6)
				B.viga(l, m, Vector3(x, -0.20 + s * 0.25, 31.5),
					Vector3(x, -0.20, 36.5), "rollizo_liso", 0.6)
	for y: float in [-0.36, 0.27]:
		E.caja(l, 0.67, 0.75, y, y + 0.08, 0.0, 2.0, m["roca"], "base_secadero")
		if fase > 0:
			A.poste(l, 0.71, y + 0.04, 2.0, B.altura(fase, 18.0, 2.0), 0.8, m["madera_lisa"], "secadero")
	if fase >= 2:
		B.viga(l, m, Vector3(0.71, -0.32, 18.0), Vector3(0.71, 0.31, 18.0), "madera_lisa", 0.7)
		B.viga(l, m, Vector3(0.71, -0.32, 18.0), Vector3(0.43, -0.32, 18.0), "madera_lisa", 0.7)
	if fase == 0:
		E.caja(l, -0.35, -0.14, 0.25, 0.41, 0.0, 2.0, m["equipo"], "piel_plegada")
	elif fase < 3:
		E.hueco(l, true, -0.26, 0.10, 2.0, B.altura(fase, 15.0, 2.0), m["equipo"], "entrada", 0.18)
	else:
		E.hueco(l, true, -0.26, 0.11, 2.0, 15.0, m["equipo"], "entrada", 0.18)
		for y: float in [-0.24, 0.04]:
			E.caja(l, 0.65, 0.71, y, y + 0.11, 12.0, 18.0, m["piel"], "secado")
		E.troncos(l, 0.39, 0.67, 0.24, m["madera_lisa"], 2)
		A.tinaja(l, m, -0.63, 0.46, 0.55)
	A.hoguera(l, m, 0.34, 0.65, t, fase == 3, 0.55)
