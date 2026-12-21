extends RefCounted
## Refugio de cazadores de Britania: estructura alargada de madera y pieles.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_inglaterra": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_inglaterra_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := B.materiales(l)
	m["cubierta_piel"] = l.material([Color8(84, 55, 37), Color8(123, 86, 54),
		Color8(159, 119, 80), Color8(194, 157, 111), Color8(224, 193, 149)],
		false, false, A.pieles(8.0, 12.0))
	var animada := clave.ends_with("_anim")
	_refugio(l, m, 3 if animada else i, i if animada else 0)
	return l


func _refugio(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	for x: float in [-0.74, 0.30]:
		E.caja(l, x, x + 0.09, -0.57, 0.30, 0.0, 3.0, m["roca"], "cimiento")
	for y: float in [-0.57, 0.21]:
		E.caja(l, -0.74, 0.39, y, y + 0.09, 0.0, 3.0, m["roca"], "cimiento")
	if fase == 3:
		E.caja(l, -0.74, 0.39, -0.57, 0.30, 3.0, 19.0, m["tronco"], "muro")
	elif fase > 0:
		for x: float in [-0.74, 0.30]:
			E.caja(l, x, x + 0.09, -0.57, 0.30, 3.0, B.altura(fase, 19.0, 3.0), m["tronco"], "muro")
		for y: float in [-0.57, 0.21]:
			E.caja(l, -0.74, 0.39, y, y + 0.09, 3.0, B.altura(fase, 19.0, 3.0), m["tronco"], "muro")
	if fase > 0:
		for x: float in [-0.68, -0.16, 0.34]:
			for y: float in [-0.55, 0.30]:
				A.poste(l, x, y, 3.0, B.altura(fase, 20.0, 3.0), 0.9, m["madera_lisa"], "poste")
	B.tejado(l, m, fase, -0.79, 0.44, -0.62, 0.35, 20.0, 43.0, "cubierta_piel", true, "tronco")
	if fase == 0:
		E.caja(l, -0.18, 0.08, 0.36, 0.52, 0.0, 2.0, m["equipo"], "piel_plegada")
	elif fase < 3:
		E.hueco(l, true, -0.18, 0.11, 3.0, B.altura(fase, 15.0, 3.0), m["equipo"], "entrada", 0.31)
	else:
		E.hueco(l, true, -0.18, 0.12, 3.0, 16.0, m["equipo"], "entrada", 0.31)
		for x: float in [-0.66, 0.31]:
			B.viga(l, m, Vector3(x, 0.33, 20.0), Vector3(x, -0.14, 43.0), "madera_lisa", 0.7)
		B.viga(l, m, Vector3(-0.15, 0.34, 20.0), Vector3(-0.15, -0.14, 43.0), "cuerda", 0.5)
		E.troncos(l, -0.75, -0.40, 0.54, m["madera_lisa"], 2)
	_secadero(l, m, fase)
	A.hoguera(l, m, 0.48, 0.68, t, fase == 3, 0.55)


func _secadero(l: Lienzo, m: Dictionary, fase: int) -> void:
	if fase == 0:
		return
	for y: float in [-0.52, -0.12]:
		A.poste(l, 0.69, y, 0.0, 17.0, 1.0, m["madera_lisa"], "secadero")
	B.viga(l, m, Vector3(0.69, -0.52, 17.0), Vector3(0.69, -0.12, 17.0), "madera_lisa")
	if fase == 3:
		l.cara([Lienzo.casilla(0.69, -0.46, 16.0), Lienzo.casilla(0.69, -0.18, 16.0),
			Lienzo.casilla(0.69, -0.20, 7.0), Lienzo.casilla(0.69, -0.43, 7.0)],
			m["piel"], "piel_secando")
