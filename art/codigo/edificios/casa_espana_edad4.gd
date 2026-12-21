extends RefCounted
## Casa de la monarquía hispánica, con galería porticada y humo animado.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_espana_age4": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_espana_age4_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.73, 0.53]:
		E.caja(l, x, x + 0.10, -0.62, 0.27, 0.0, 5.0, m["piedra_clara"], "cimiento")
	for y: float in [-0.62, 0.17]:
		E.caja(l, -0.73, 0.63, y, y + 0.10, 0.0, 5.0, m["piedra_clara"], "cimiento")
	if fase == 3:
		E.caja(l, -0.73, 0.63, -0.62, 0.27, 5.0, 43.0, m["cal"], "muro")
	elif fase > 0:
		for x: float in [-0.73, 0.51]:
			E.caja(l, x, x + 0.12, -0.62, 0.27, 5.0, B.altura(fase, 43.0, 5.0), m["cal"], "muro")
		for y: float in [-0.62, 0.15]:
			E.caja(l, -0.73, 0.63, y, y + 0.12, 5.0, B.altura(fase, 43.0, 5.0), m["cal"], "muro")
	B.tejado(l, m, fase, -0.77, 0.67, -0.66, 0.31, 43.0, 57.0, "tejado", true, "cal")
	for x: float in [-0.60, 0.0, 0.54]:
		E.caja(l, x - 0.06, x + 0.06, 0.52, 0.64, 0.0, 3.0, m["piedra_clara"], "basa")
	if fase > 0:
		B.columnas(l, m, fase, [-0.60, 0.0, 0.54], 0.58, 3.0, 20.0)
	if fase >= 2:
		E.caja(l, -0.69, 0.64, 0.25, 0.64, 20.0, 23.0, m["madera_oscura"], "galeria")
		B.tejado(l, m, fase, -0.71, 0.66, 0.23, 0.67, 23.0, 30.0, "tejado")
	if fase == 0:
		E.caja(l, -0.13, 0.12, 0.36, 0.49, 0.0, 2.0, m["equipo"], "tabla")
	elif fase < 3:
		E.hueco(l, true, -0.20, 0.10, 5.0, B.altura(fase, 20.0, 5.0), m["equipo"], "puerta", 0.28)
	else:
		A.puerta(l, m, true, -0.20, 0.10, 21.0, 0.28, "equipo")
		for x: float in [-0.50, 0.22]:
			A.ventana(l, m, true, x, 0.07, 27.0, 37.0, 0.28, "equipo", "madera_oscura", false)
		A.ventana(l, m, false, -0.28, 0.07, 25.0, 36.0, 0.64, "equipo", "madera_oscura", false)
		A.chimenea(l, m, -0.51, -0.38, 0.07, 47.0, 63.0, "piedra_clara")
		E.humo(l, Lienzo.casilla(-0.51, -0.38, 64.0), m["humo"], float(t) / 3.0, 2, 3.0)
		A.tinaja(l, m, 0.70, 0.14, 0.55)
