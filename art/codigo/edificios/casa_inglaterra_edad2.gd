extends RefCounted
## Casa redonda britana de barro y paja, con entrada cubierta y hogar exterior.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const E := preload("res://art/codigo/lib/edificio.gd")
const A := preload("res://art/codigo/lib/arquitectura.gd")
const B := preload("res://art/codigo/lib/centros_culturales.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house_inglaterra_age2": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
	"building/house_inglaterra_age2_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1,
		"tamano": TAMANO, "ancla": ANCLA},
}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _direccion: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var m := B.materiales(l)
	m["paja_britana"] = l.material([Color8(96, 68, 34), Color8(146, 104, 48), Color8(188, 148, 72),
		Color8(222, 186, 108), Color8(244, 216, 152)], false, false, A.paja_cono(2.0, 7.0))
	var animada := clave.ends_with("_anim")
	_casa(l, m, 3 if animada else i, i if animada else 0)
	return l


func _casa(l: Lienzo, m: Dictionary, fase: int, t: int) -> void:
	var x := -0.15
	var y := -0.18
	var radio := 22.0
	A.anillo_rocas(l, m, x, y, radio, 14, 2.0)
	if fase > 0:
		A.giro(l, x, y, 2.0, [[0.0, radio - 1.0], [B.altura(fase, 22.0, 2.0) - 2.0, radio - 1.0]],
			m["adobe"], "muro")
		for k in 10:
			var angulo := TAU * k / 10.0
			var r := radio / (32.0 * sqrt(2.0))
			var px := x + cos(angulo) * r
			var py := y + sin(angulo) * r
			A.poste(l, px, py, 1.0, B.altura(fase, 23.0, 2.0), 0.8, m["madera_lisa"], "poste")
			if fase == 2:
				B.viga(l, m, Vector3(px, py, 23.0), Vector3(x, y, 52.0), "madera_lisa", 0.8)
	if fase == 3:
		A.giro(l, x, y, 22.0, [[0.0, radio + 3.0], [4.0, radio + 2.0], [25.0, 5.0], [30.0, 2.0]],
			m["paja_britana"], "tejado")
	for px: float in [-0.34, -0.04]:
		E.caja(l, px, px + 0.08, 0.29, 0.61, 0.0, B.altura(fase, 17.0, 3.0), m["adobe"], "entrada")
	if fase > 0:
		E.caja(l, -0.34, 0.04, 0.53, 0.61, 3.0, B.altura(fase, 17.0, 3.0), m["adobe"], "entrada")
	B.tejado(l, m, fase, -0.37, 0.07, 0.26, 0.64, 17.0, 27.0, "paja", false, "adobe")
	if fase == 3:
		A.puerta(l, m, true, -0.15, 0.11, 15.0, 0.62, "equipo")
		A.tinaja(l, m, 0.51, 0.37, 0.65)
		E.troncos(l, -0.76, -0.40, 0.50, m["madera_lisa"], 2)
		for px: float in [0.52, 0.73]:
			A.poste(l, px, -0.40, 0.0, 10.0, 0.7, m["madera_lisa"], "cercado")
		for z: float in [4.0, 8.0]:
			B.viga(l, m, Vector3(0.52, -0.40, z), Vector3(0.73, -0.40, z), "madera_lisa", 0.5)
	else:
		E.caja(l, 0.35, 0.52, 0.42, 0.56, 0.0, 2.0, m["equipo"], "material")
	A.hoguera(l, m, 0.52, 0.72, t, fase == 3, 0.55)
