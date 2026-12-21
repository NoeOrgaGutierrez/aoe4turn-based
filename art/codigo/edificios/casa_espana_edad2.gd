extends RefCounted
## Casa de adobe de las culturas peninsulares del Bronce, con hogar y zona de trabajo exterior.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_espana_age2": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_espana_age2_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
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
	for x: float in [-0.64, 0.31]:
		E.caja(l, x, x + 0.08, -0.61, 0.37, 0.0, 4.0, m["piedra"], "cimiento")
	for y: float in [-0.61, 0.29]:
		E.caja(l, -0.64, 0.39, y, y + 0.08, 0.0, 4.0, m["piedra"], "cimiento")
	if fase == 3:
		E.caja(l, -0.64, 0.39, -0.61, 0.37, 4.0, B.altura(fase, 29.0), m["adobe"], "muro")
	elif fase > 0:
		for x: float in [-0.64, 0.27]:
			E.caja(l, x, x + 0.12, -0.61, 0.37, 4.0, B.altura(fase, 29.0), m["adobe"], "muro")
		for y: float in [-0.61, 0.25]:
			E.caja(l, -0.64, 0.39, y, y + 0.12, 4.0, B.altura(fase, 29.0), m["adobe"], "muro")
	B.tejado(l, m, fase, -0.68, 0.43, -0.65, 0.41, 29.0, 46.0, "paja")
	if fase == 0:
		E.caja(l, 0.15, 0.35, 0.48, 0.64, 0.0, 2.0, m["equipo"], "piel_plegada")
	elif fase < 3:
		E.hueco(l, true, -0.05, 0.10, 4.0, B.altura(fase, 20.0), m["equipo"], "puerta", 0.38)
	else:
		A.puerta(l, m, true, -0.05, 0.12, 21.0, 0.38, "equipo")
		A.ventana(l, m, true, -0.46, 0.05, 16.0, 23.0, 0.38, "vano", "madera_oscura", false, false)
		A.tinaja(l, m, 0.48, 0.38, 0.70)
		A.tinaja(l, m, 0.67, 0.15, 0.55)
		E.troncos(l, -0.68, -0.35, 0.66, m["madera_lisa"], 2)
	A.hoguera(l, m, 0.50, 0.70, t, fase == 3, 0.55)
