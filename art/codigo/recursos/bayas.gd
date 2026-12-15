extends RefCounted
## Arbusto de bayas (`resource/berry_bush`) con cuatro etapas de vaciado: cargado de bayas rojas, a medias, con pocas y
## pelado. Matas de hojas con luz arriba a la izquierda, ramitas y bayas con su punto de luz. 64×64, ancla 32,48.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 64)
const ANCLA := Vector2i(32, 48)
const HOJAS := {
	"resource/berry_bush": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}

## Matas de hojas [x, y, z, radio, alto]; la etapa 3 las deja más bajas y claras de hojas.
const MATAS := [
	[0.0, 2.0, 10.0, 13.0, 9.0], [-11.0, 3.0, 8.0, 9.0, 7.0], [11.0, 3.0, 8.0, 9.0, 7.0],
	[-4.0, -4.0, 16.0, 9.0, 7.0], [6.0, -3.0, 15.0, 8.0, 6.0],
]
## Bayas [x, y, z]; en cada etapa se ven las primeras N (de más a menos).
const BAYAS := [
	[-12.0, 11.0, 12.0], [-3.0, 14.0, 13.0], [6.0, 13.0, 12.0], [13.0, 11.0, 11.0], [-8.0, 7.0, 21.0],
	[1.0, 8.0, 22.0], [9.0, 8.0, 20.0], [-15.0, 7.0, 8.0], [15.0, 7.0, 8.0], [-1.0, 12.0, 7.0],
	[-6.0, 12.0, 17.0], [4.0, 11.0, 18.0],
]
const CUANTAS := [12, 7, 3, 0]

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	_materiales(l)
	_arbusto(l, i)
	return l


func _materiales(l: Lienzo) -> void:
	_m = {
		"hoja": l.material([Color8(26, 58, 30), Color8(48, 98, 38), Color8(84, 140, 50), Color8(126, 178, 68)], false, false,
			Texturas.ruido(0.42, 1.5)),
		"seca": l.material([Color8(54, 56, 28), Color8(92, 90, 38), Color8(134, 124, 52)], false, false,
			Texturas.ruido(0.30, 1.5)),
		"rama": l.material([Color8(46, 30, 22), Color8(84, 56, 36), Color8(122, 84, 52)]),
		"baya": l.material([Color8(96, 14, 34), Color8(170, 28, 48), Color8(222, 58, 68), Color8(250, 134, 124)]),
		"tierra": l.material([Color8(88, 60, 36), Color8(122, 88, 52), Color8(156, 116, 70)], false, false,
			Texturas.ruido(0.16)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


func _arbusto(l: Lienzo, etapa: int) -> void:
	# Un poco de tierra pisada al pie.
	l.elipsoide(_p(0, 4, 0.5), Basis(Vector3(17, 0, 0), Vector3(0, 9, 0), Vector3(0, 0, 1.0)), _m["tierra"], "suelo")
	if etapa == 3:
		_pelado(l)
	else:
		var k: float = [1.0, 0.95, 0.88][etapa]
		for m: Array in MATAS:
			l.elipsoide(_p(m[0], m[1], float(m[2]) * k), Basis(Vector3(float(m[3]) * k, 0, 0), Vector3(0, float(m[3]) * k, 0),
				Vector3(0, 0, float(m[4]) * k / Lienzo.ALTO)), _m["hoja"], "mata")
	for n in CUANTAS[etapa]:
		var b: Array = BAYAS[n]
		l.elipsoide(_p(b[0], b[1], float(b[2])), Basis(Vector3(2.2, 0, 0), Vector3(0, 2.2, 0), Vector3(0, 0, 2.4 / Lienzo.ALTO)),
			_m["baya"], "baya")


## Etapa 3: mata baja y rala, con ramas desnudas y unas hojas secas por encima.
func _pelado(l: Lienzo) -> void:
	for m: Array in MATAS.slice(0, 3):
		l.elipsoide(_p(float(m[0]) * 0.8, m[1], float(m[2]) * 0.55), Basis(Vector3(float(m[3]) * 0.62, 0, 0),
			Vector3(0, float(m[3]) * 0.62, 0), Vector3(0, 0, float(m[4]) * 0.55 / Lienzo.ALTO)), _m["seca"], "mata")
	for r: Array in [[-10.0, 3.0, 20.0], [9.0, 3.0, 21.0], [-3.0, 2.0, 24.0], [3.0, 2.0, 22.0]]:
		l.capsula(_p(r[0] * 0.3, 3, 6), _p(r[0], r[1], r[2]), 1.3, 0.7, _m["rama"], "rama")
	for h: Array in [[-10.0, 3.0, 20.0], [9.0, 3.0, 21.0], [-3.0, 2.0, 24.0]]:
		l.elipsoide(_p(h[0], h[1], h[2]), Basis(Vector3(3.2, 0, 0), Vector3(0, 3.2, 0), Vector3(0, 0, 2.6 / Lienzo.ALTO)),
			_m["hoja"], "mata")
