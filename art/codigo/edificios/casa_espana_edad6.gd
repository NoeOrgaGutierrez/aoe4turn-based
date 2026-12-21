extends RefCounted
## Vivienda española contemporánea con terraza, pérgola y jardín lateral.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_espana_age6": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_espana_age6_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.73, 0.29]:
		E.caja(l, x, x + 0.10, -0.65, 0.32, 0.0, 5.0, m["hormigon"], "cimiento")
	for y: float in [-0.65, 0.22]:
		E.caja(l, -0.73, 0.39, y, y + 0.10, 0.0, 5.0, m["hormigon"], "cimiento")
	if fase == 3:
		E.caja(l, -0.73, 0.39, -0.65, 0.32, 5.0, 40.0, m["cal"], "muro")
	elif fase > 0:
		for x: float in [-0.73, 0.27]:
			E.caja(l, x, x + 0.12, -0.65, 0.32, 5.0, B.altura(fase, 40.0, 5.0), m["cal"], "muro")
		for y: float in [-0.65, 0.20]:
			E.caja(l, -0.73, 0.39, y, y + 0.12, 5.0, B.altura(fase, 40.0, 5.0), m["cal"], "muro")
	for x: float in [-0.59, 0.21]:
		E.caja(l, x - 0.06, x + 0.06, 0.59, 0.71, 0.0, 3.0, m["hormigon"], "basa_pergola")
	if fase > 0:
		B.columnas(l, m, fase, [-0.59, 0.21], 0.65, 3.0, 21.0, "madera_lisa")
	if fase >= 2:
		for x: float in [-0.59, -0.39, -0.19, 0.01, 0.21]:
			B.viga(l, m, Vector3(x, 0.30, 21.0), Vector3(x, 0.69, 21.0), "madera_oscura", 0.9)
		B.viga(l, m, Vector3(-0.65, 0.65, 21.0), Vector3(0.27, 0.65, 21.0), "madera_oscura")
		if fase == 3:
			E.caja(l, -0.78, 0.44, -0.70, 0.37, 40.0, 44.0, m["hormigon"], "azotea")
		else:
			for x: float in [-0.73, -0.37, -0.01, 0.35]:
				B.viga(l, m, Vector3(x, -0.65, 41.0), Vector3(x, 0.32, 41.0), "madera_oscura")
		E.caja(l, -0.70, 0.36, -0.62, -0.55, 44.0, 48.0, m["hormigon"], "pretil")
		E.caja(l, 0.28, 0.36, -0.62, 0.29, 44.0, 48.0, m["hormigon"], "pretil")
	if fase == 0:
		E.caja(l, -0.27, -0.03, 0.38, 0.53, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.20, 0.10, 5.0, B.altura(fase, 22.0, 5.0), m["equipo"], "puerta", 0.33)
	else:
		A.puerta(l, m, true, -0.34, 0.10, 23.0, 0.33, "equipo", "hormigon_oscuro")
		A.ventana(l, m, true, 0.07, 0.12, 13.0, 29.0, 0.33, "cristal_vano", "hormigon_oscuro")
		A.ventana(l, m, false, -0.28, 0.12, 17.0, 32.0, 0.40, "equipo", "hormigon_oscuro")
		E.caja(l, 0.49, 0.78, 0.03, 0.30, 0.0, 5.0, m["piedra_clara"], "jardinera")
		E.matas(l, [[0.59, 0.15, 5.0], [0.70, 0.18, 5.0]], m["mata"])
		E.caja(l, -0.56, -0.25, -0.50, -0.28, 44.0, 47.0, m["hormigon_oscuro"], "placa_solar")
		B.viga(l, m, Vector3(-0.41, -0.50, 47.1), Vector3(-0.41, -0.28, 47.1), "hierro", 0.5)
		B.viga(l, m, Vector3(-0.56, -0.39, 47.1), Vector3(-0.25, -0.39, 47.1), "hierro", 0.5)
		B.indicador(l, m, 0.08, 0.34, 31.0, t)
