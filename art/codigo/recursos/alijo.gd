extends RefCounted
## Alijo de suministros (`resource/cache`): caja de campaña con cuatro etapas, desde cerrada hasta vacía.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 64)
const ANCLA := Vector2i(32, 48)
const HOJAS := {
	"resource/cache": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	_materiales(l)
	_sombra(l)
	if i < 2:
		_caja_cerrada(l, i == 1)
	else:
		_caja_abierta(l, i == 2)
	return l


func _materiales(l: Lienzo) -> void:
	_m = {
		"madera": l.material([Color8(48, 34, 26), Color8(96, 59, 35), Color8(145, 91, 48), Color8(188, 132, 72)],
			false, false, Texturas.ruido(0.18, 1.4)),
		"tabla": l.material([Color8(64, 42, 28), Color8(116, 72, 39), Color8(162, 108, 57)]),
		"metal": l.material([Color8(48, 48, 48), Color8(96, 96, 86), Color8(148, 142, 122)]),
		"tela": l.material([Color8(48, 70, 56), Color8(82, 112, 76), Color8(126, 150, 94)]),
		"tierra": l.material([Color8(64, 50, 37), Color8(96, 75, 50), Color8(132, 103, 66)], false, false,
			Texturas.ruido(0.12, 1.7)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


func _caja(l: Lienzo, c: Vector3, ax: float, ay: float, az: float, mat: String, grupo: String,
		giro: float = 0.0) -> void:
	var ejes := Basis(Vector3(ax, 0, 0), Vector3(0, ay, 0), Vector3(0, 0, az / Lienzo.ALTO))
	if giro != 0.0:
		ejes = Basis(Vector3(0, 0, 1), deg_to_rad(giro)) * ejes
	l.caja(c, ejes, _m[mat], grupo)


func _sombra(l: Lienzo) -> void:
	l.elipsoide(_p(0, 3, 0.3), Basis(Vector3(16, 0, 0), Vector3(0, 9, 0), Vector3(0, 0, 1.0)),
		_m["tierra"], "suelo")


func _caja_cerrada(l: Lienzo, entreabierta: bool) -> void:
	_caja(l, _p(0, 0, 6), 11, 8, 6, "madera", "cuerpo")
	for x in [-7.0, 7.0]:
		_caja(l, _p(x, 0, 7), 1.1, 9.0, 7.0, "metal", "cincha")
	for x in [-6.0, -2.0, 2.0, 6.0]:
		_caja(l, _p(x, 8.2, 6), 1.1, 0.6, 4.7, "tabla", "frente")
	for z in [3.0, 8.0]:
		_caja(l, _p(0, 8.6, z), 10.0, 0.7, 0.6, "tabla", "junta")
	if entreabierta:
		_caja(l, _p(0, -5.0, 14), 11.5, 3.2, 1.5, "madera", "tapa", -18.0)
		_caja(l, _p(0, -1.0, 10.4), 10.0, 1.2, 0.7, "metal", "bisagra")
		_caja(l, _p(0, 9.2, 11), 1.4, 0.8, 2.2, "metal", "cierre")
		_caja(l, _p(-2.0, -1.0, 13.0), 5.0, 3.0, 2.0, "tela", "provisiones")
	else:
		_caja(l, _p(0, 0, 13), 11.5, 8.5, 1.5, "madera", "tapa")
		_caja(l, _p(0, 8.8, 13), 1.5, 0.8, 2.3, "metal", "cierre")
		_caja(l, _p(-2.0, 0, 14.8), 3.0, 1.0, 0.7, "metal", "candado")


func _caja_abierta(l: Lienzo, casi_vacia: bool) -> void:
	_caja(l, _p(0, 0, 2), 11.0, 8.0, 2.0, "madera", "base")
	if casi_vacia:
		_caja(l, _p(0, -7.0, 4.5), 10.0, 0.8, 2.5, "madera", "pared_trasera")
		_caja(l, _p(-10.0, 0, 4.0), 0.8, 6.0, 2.0, "madera", "pared_lateral")
		_caja(l, _p(10.0, 0, 6.0), 0.8, 6.0, 4.0, "madera", "pared_lateral")
		_caja(l, _p(-2.0, 8.0, 4.0), 7.0, 0.8, 2.0, "madera", "frente_roto")
		_caja(l, _p(13.0, -1.0, 3.0), 8.0, 2.0, 1.0, "madera", "tapa_caida", 28.0)
		_caja(l, _p(1.0, 7.8, 7.0), 4.0, 0.7, 0.6, "tabla", "astilla", -23.0)
		return
	_caja(l, _p(0, -7.0, 7), 11.0, 1.0, 5.0, "madera", "pared_trasera")
	_caja(l, _p(-10.0, 0, 7), 1.0, 7.0, 5.0, "madera", "pared_lateral")
	_caja(l, _p(10.0, 0, 7), 1.0, 7.0, 5.0, "madera", "pared_lateral")
	_caja(l, _p(0, 7.0, 7), 11.0, 1.0, 5.0, "madera", "frente")
	_caja(l, _p(-10.0, -2.0, 14), 11.0, 3.0, 1.2, "madera", "tapa_caida", -12.0)
	l.elipsoide(_p(-1.0, -1.0, 14.0), Basis(Vector3(4.5, 0, 0), Vector3(0, 3.5, 0),
		Vector3(0, 0, 3.2 / Lienzo.ALTO)), _m["tela"], "saco")
	_caja(l, _p(3.0, 0.0, 13.0), 2.2, 2.0, 2.2, "metal", "olla")
