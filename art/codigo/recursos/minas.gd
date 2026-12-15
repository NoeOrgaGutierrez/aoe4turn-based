extends RefCounted
## Mina de oro y mina de piedra (`resource/gold_mine`, `resource/stone_mine`), cada una con cuatro etapas de vaciado:
## llena, a medias, casi agotada y escombro. Rocas de varias caras con luz arriba a la izquierda; en la de oro, cristales
## y pepitas amarillas; en la de piedra, bloques grises con grietas y esquirlas. 64×64, ancla 32,48.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 64)
const ANCLA := Vector2i(32, 48)
const HOJAS := {
	"resource/gold_mine": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"resource/stone_mine": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}

## Rocas [x, y, z, medio ancho, medio fondo, medio alto, giro en grados, hasta_etapa]; se dibujan mientras etapa ≤ hasta.
const ROCAS := [
	[0.0, 0.0, 9.0, 13.0, 10.0, 9.0, 20.0, 2], [-12.0, 5.0, 5.0, 8.0, 6.0, 5.0, -15.0, 2], [11.0, 4.0, 5.0, 8.0, 6.0, 5.0, 30.0, 2],
	[-4.0, -6.0, 15.0, 8.0, 7.0, 7.0, 40.0, 0], [6.0, -4.0, 13.0, 7.0, 6.0, 6.0, 10.0, 0],
]
## Pedruscos del escombro (etapa 3): [x, y, z, medio ancho, medio fondo, medio alto, giro].
const ESCOMBRO := [
	[0.0, 3.0, 2.5, 8.0, 6.0, 2.5, 15.0], [-8.0, 4.0, 2.0, 5.0, 4.0, 2.0, -20.0], [8.0, 5.0, 2.0, 5.0, 4.0, 2.0, 30.0],
	[2.0, -1.0, 5.0, 5.0, 4.0, 2.5, 50.0],
]
## Cristales o pepitas [x, y, z, largo, grosor, inclinación en x, hasta_etapa].
const VETAS := [
	[-2.0, 9.0, 11.0, 12.0, 4.0, -0.15, 0], [9.0, 9.0, 8.0, 9.0, 3.4, 0.2, 1], [-11.0, 9.0, 7.0, 8.0, 3.2, -0.3, 1],
	[4.0, 11.0, 5.0, 7.0, 3.0, 0.1, 0], [-6.0, 4.0, 22.0, 9.0, 3.2, 0.0, 0], [8.0, 2.0, 21.0, 8.0, 3.0, 0.2, 0],
	[1.0, 7.0, 7.0, 5.0, 2.6, 0.0, 2], [-7.0, 6.0, 6.0, 4.0, 2.2, 0.0, 2],
]

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var oro: bool = clave == "resource/gold_mine"
	_materiales(l, oro)
	if i >= 3:
		_escombro(l, oro)
	else:
		for r: Array in ROCAS:
			if int(r[7]) >= i:
				_roca(l, r, i)
		if oro:
			_vetas(l, i)
		else:
			_grietas(l, i)
	return l


func _materiales(l: Lienzo, oro: bool) -> void:
	var tonos: Array = [Color8(44, 38, 42), Color8(82, 72, 70), Color8(124, 110, 100), Color8(170, 154, 136)] if oro \
		else [Color8(52, 56, 66), Color8(96, 102, 114), Color8(140, 148, 160), Color8(192, 198, 206)]
	_m = {
		"roca": l.material(tonos, false, false, Texturas.ruido(0.34, 2.0)),
		"oro": l.material([Color8(122, 70, 12), Color8(196, 128, 20), Color8(244, 192, 48), Color8(255, 238, 130)]),
		"grieta": l.material([Color8(30, 32, 40), Color8(52, 56, 66)]),
		"tierra": l.material([Color8(88, 60, 36), Color8(122, 88, 52), Color8(156, 116, 70)], false, false,
			Texturas.ruido(0.16)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


## Roca como caja girada con esquinas, más una elipsoide encima que la redondea. `encoge` (0..1) la achica.
func _roca(l: Lienzo, r: Array, etapa: int) -> void:
	var k: float = 1.0 if etapa < 2 else 0.62 # casi agotada: rocas más pequeñas y juntas
	var cerca: float = 1.0 if etapa < 2 else 0.5
	var giro := Basis(Vector3(0, 0, 1), deg_to_rad(float(r[6])))
	var ejes := Basis(Vector3(float(r[3]) * k * 0.8, 0, 0), Vector3(0, float(r[4]) * k * 0.8, 0),
		Vector3(0, 0, float(r[5]) * k * 0.8 / Lienzo.ALTO))
	var c := _p(float(r[0]) * cerca, float(r[1]) * cerca, float(r[2]) * k)
	l.caja(c, giro * ejes, _m["roca"], "roca")
	l.elipsoide(c + _p(0, 0, 1.0), giro * Basis(Vector3(float(r[3]) * k, 0, 0), Vector3(0, float(r[4]) * k, 0),
		Vector3(0, 0, float(r[5]) * k / Lienzo.ALTO)), _m["roca"], "roca")


## Cristales de oro que asoman de las rocas.
func _vetas(l: Lienzo, etapa: int) -> void:
	for v: Array in VETAS:
		if int(v[6]) < etapa:
			continue
		var a := _p(v[0], v[1], float(v[2]) - 2.0)
		var b := _p(float(v[0]) + float(v[5]) * 8.0, float(v[1]), float(v[2]) + float(v[3]) * 0.5)
		l.capsula(a, b, float(v[4]), float(v[4]) * 0.35, _m["oro"], "oro")


## Grietas oscuras y esquirlas sueltas en la piedra; menos cuanto más vacía.
func _grietas(l: Lienzo, etapa: int) -> void:
	var lista: Array = [[-5.0, 11.0, 14.0, -1.0, 11.0, 5.0], [6.0, 10.0, 17.0, 8.0, 10.0, 8.0], [-12.0, 10.0, 9.0, -9.0, 10.0, 3.0]]
	for g: Array in lista.slice(0, 3 - etapa):
		l.capsula(_p(g[0], g[1], g[2]), _p(g[3], g[4], g[5]), 0.6, 0.6, _m["grieta"], "grieta")
	for e: Array in [[-14.0, 10.0, 2.0], [14.0, 9.0, 2.0], [0.0, 14.0, 1.5]]:
		l.elipsoide(_p(e[0], e[1], e[2]), Basis(Vector3(3.0, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 2.2 / Lienzo.ALTO)),
			_m["roca"], "esquirla")


## Etapa 3: un montón bajo de pedruscos con una pizca del mineral (oro) o una esquirla clara (piedra).
func _escombro(l: Lienzo, oro: bool) -> void:
	l.elipsoide(_p(0, 4, 0.5), Basis(Vector3(17, 0, 0), Vector3(0, 9, 0), Vector3(0, 0, 1.0)), _m["tierra"], "suelo")
	for r: Array in ESCOMBRO:
		var giro := Basis(Vector3(0, 0, 1), deg_to_rad(float(r[6])))
		l.elipsoide(_p(r[0], r[1], r[2]), giro * Basis(Vector3(r[3], 0, 0), Vector3(0, r[4], 0),
			Vector3(0, 0, float(r[5]) / Lienzo.ALTO)), _m["roca"], "roca")
	if oro:
		l.elipsoide(_p(3.0, 8.0, 3.0), Basis(Vector3(2.8, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 2.4 / Lienzo.ALTO)),
			_m["oro"], "oro")
		l.elipsoide(_p(-6.0, 8.0, 2.0), Basis(Vector3(2.0, 0, 0), Vector3(0, 1.8, 0), Vector3(0, 0, 1.8 / Lienzo.ALTO)),
			_m["oro"], "oro")
