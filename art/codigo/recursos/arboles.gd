extends RefCounted
## Los tres árboles del mapa (`resource/tree_0..2`), cada uno con cuatro etapas de vaciado: copa llena, copa clara,
## casi pelado y tocón. Tronco de corteza con vetas, copa hecha de matas de hojas con luz arriba a la izquierda y
## matas de hierba al pie. Mismo tamaño y ancla que el arte anterior (64×96, ancla 32,80).
## tree_0: roble dorado y ancho; tree_1: roble verde de copa redonda; tree_2: árbol esbelto de copa irregular.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 96)
const ANCLA := Vector2i(32, 80)
const HOJAS := {
	"resource/tree_0": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"resource/tree_1": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"resource/tree_2": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}

## Por árbol: alto y grosor del tronco, tono de hoja, matas [x, y, z, radio, alto, hasta_etapa] y ramas [x, y, z].
## Una mata se dibuja mientras la etapa sea ≤ `hasta_etapa`; en la etapa 2 solo quedan las que llegan a 2, más pequeñas.
const ARBOLES := {
	"resource/tree_0": {
		"tronco": 25.0, "baja": 7.0, "grosor": 4.6, "hoja": 0,
		"matas": [
			[0.0, 0.0, 50.0, 17.0, 14.0, 1], [-12.0, 3.0, 42.0, 11.0, 9.0, 1], [12.0, -2.0, 43.0, 11.0, 9.0, 1],
			[-5.0, -4.0, 60.0, 11.0, 9.0, 1], [7.0, 3.0, 57.0, 10.0, 8.0, 0], [-14.0, -1.0, 52.0, 8.0, 7.0, 0],
			[14.0, 2.0, 53.0, 8.0, 7.0, 0], [0.0, 8.0, 40.0, 10.0, 8.0, 0], [2.0, -6.0, 68.0, 7.0, 6.0, 0],
			[-9.0, 0.0, 39.0, 6.0, 5.0, 2], [10.0, 0.0, 40.0, 6.0, 5.0, 2], [3.0, -2.0, 53.0, 6.0, 5.0, 2],
		],
		"ramas": [[-9.0, 0.0, 36.0], [10.0, 0.0, 37.0], [-3.0, 0.0, 48.0], [4.0, 0.0, 50.0]],
	},
	"resource/tree_1": {
		"tronco": 23.0, "baja": 7.0, "grosor": 4.0, "hoja": 1,
		"matas": [
			[0.0, 0.0, 46.0, 16.0, 13.0, 1], [-11.0, 2.0, 38.0, 10.0, 8.0, 1], [11.0, 2.0, 38.0, 10.0, 8.0, 1],
			[0.0, -3.0, 58.0, 12.0, 10.0, 1], [-9.0, -2.0, 52.0, 9.0, 8.0, 0], [9.0, -2.0, 52.0, 9.0, 8.0, 0],
			[0.0, 7.0, 36.0, 9.0, 7.0, 0],
			[-8.0, 0.0, 37.0, 6.0, 5.0, 2], [8.0, 0.0, 37.0, 6.0, 5.0, 2], [4.0, -2.0, 49.0, 6.0, 5.0, 2],
		],
		"ramas": [[-8.0, 0.0, 34.0], [8.0, 0.0, 34.0], [-4.0, 0.0, 44.0], [4.0, 0.0, 46.0]],
	},
	"resource/tree_2": {
		"tronco": 29.0, "baja": 8.0, "grosor": 3.4, "hoja": 2,
		"matas": [
			[0.0, 0.0, 52.0, 12.0, 13.0, 1], [-9.0, 2.0, 42.0, 8.0, 7.0, 1], [9.0, 0.0, 46.0, 8.0, 7.0, 1],
			[-3.0, -2.0, 63.0, 8.0, 8.0, 1], [4.0, 3.0, 36.0, 7.0, 6.0, 0], [-7.0, -2.0, 56.0, 6.0, 6.0, 0],
			[8.0, -2.0, 58.0, 6.0, 6.0, 0], [1.0, -3.0, 71.0, 5.0, 6.0, 0],
			[-8.0, 0.0, 43.0, 5.0, 5.0, 2], [9.0, 0.0, 47.0, 5.0, 5.0, 2], [4.0, -2.0, 59.0, 5.0, 5.0, 2],
		],
		"ramas": [[-8.0, 0.0, 40.0], [9.0, 0.0, 44.0], [-4.0, 0.0, 54.0], [3.0, 0.0, 56.0]],
	},
}

const TONOS_HOJA := [
	[Color8(70, 76, 24), Color8(118, 120, 32), Color8(170, 160, 44), Color8(214, 196, 70)],
	[Color8(30, 66, 32), Color8(54, 108, 40), Color8(92, 150, 52), Color8(138, 188, 74)],
	[Color8(28, 62, 44), Color8(46, 100, 58), Color8(80, 142, 72), Color8(128, 184, 96)],
]

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	var a: Dictionary = ARBOLES[clave]
	_materiales(l, int(a["hoja"]))
	if i >= 3:
		_tocon(l, float(a["grosor"]))
	else:
		_arbol(l, a, i)
	return l


func _materiales(l: Lienzo, tono: int) -> void:
	_m = {
		"corteza": l.material([Color8(46, 30, 22), Color8(84, 56, 36), Color8(122, 84, 52), Color8(160, 116, 72)], false,
			false, Texturas.tablas(2.0)),
		"hoja": l.material(TONOS_HOJA[tono], false, false, Texturas.ruido(0.42, 1.5)),
		"madera": l.material([Color8(150, 104, 60), Color8(200, 152, 92), Color8(234, 196, 128), Color8(248, 224, 164)]),
		"aro": l.material([Color8(120, 80, 46), Color8(166, 118, 68), Color8(204, 156, 94)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
	}


## Punto del suelo en píxeles (x a la derecha, y hacia el fondo) y altura de pantalla.
static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


func _mata(l: Lienzo, x: float, y: float, z: float, r: float, alto: float) -> void:
	l.elipsoide(_p(x, y, z), Basis(Vector3(r, 0, 0), Vector3(0, r, 0), Vector3(0, 0, alto / Lienzo.ALTO)), _m["hoja"], "copa")


func _arbol(l: Lienzo, a: Dictionary, etapa: int) -> void:
	var tronco: float = a["tronco"]
	var baja: float = a["baja"]
	var g: float = a["grosor"]
	# Raíces y tronco con la base ensanchada.
	l.capsula(_p(-3.0, 1.0, 0.0), _p(-g * 0.4, 0.0, 6.0), 1.6, 1.8, _m["corteza"], "tronco")
	l.capsula(_p(3.0, 1.0, 0.0), _p(g * 0.4, 0.0, 6.0), 1.6, 1.8, _m["corteza"], "tronco")
	l.capsula(_p(0.0, 0.0, 0.0), _p(0.0, 0.0, tronco), g, g * 0.72, _m["corteza"], "tronco")
	if etapa >= 1:
		for r: Array in a["ramas"]:
			l.capsula(_p(0.0, 0.0, tronco * 0.8), _p(r[0], r[1], float(r[2]) - baja), 1.5, 0.8, _m["corteza"], "rama")
	for m: Array in a["matas"]:
		if int(m[5]) < etapa:
			continue
		var k: float = [1.0, 0.86, 1.0][etapa]
		_mata(l, m[0], m[1], float(m[2]) - baja, float(m[3]) * k, float(m[4]) * k)
	_hierba(l, [[-8.0, 5.0, 2.2], [9.0, 4.0, 2.0]])


## Matas de hierba al pie: [x, y, radio].
func _hierba(l: Lienzo, lista: Array) -> void:
	for m: Array in lista:
		var r: float = m[2]
		l.elipsoide(_p(m[0], m[1], 1.0 + r * 0.5), Basis(Vector3(r * 1.5, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r / Lienzo.ALTO)), _m["mata"], "mata")


func _tocon(l: Lienzo, g: float) -> void:
	var r: float = g + 2.4
	var tope: float = 8.0 / Lienzo.ALTO
	l.torno(_p(0, 0, 0), Basis.IDENTITY, [[0.0, r * 1.25, r * 1.25], [3.0, r * 1.05, r * 1.05], [tope, r * 0.95, r * 0.95]],
		_m["corteza"], "tocon")
	l.capsula(_p(-r, 2.0, 0.0), _p(-r * 0.5, 0.0, 4.0), 1.7, 1.9, _m["corteza"], "tocon")
	l.capsula(_p(r, 2.0, 0.0), _p(r * 0.5, 0.0, 4.0), 1.7, 1.9, _m["corteza"], "tocon")
	# Corte con anillos: tres discos planos, cada uno más pequeño y un poco más alto.
	for d: Array in [[0.95, 0.0, "madera"], [0.62, 0.4, "aro"], [0.46, 0.8, "madera"]]:
		l.elipsoide(_p(0, 0, 8.0 + d[1]), Basis(Vector3(r * d[0], 0, 0), Vector3(0, r * d[0], 0), Vector3(0, 0, 0.5)),
			_m[d[2]], "corte")
	_hierba(l, [[-r - 4.0, 4.0, 2.4], [r + 3.0, 3.0, 2.0]])
