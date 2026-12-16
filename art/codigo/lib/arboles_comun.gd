extends RefCounted
## Árboles propios de cada bioma: seis por bioma (#210). La pradera conserva `resource/tree_0..2` (arboles.gd) y suma
## `tree_3..5`; bosque, desierto y nieve tienen `tree_forest_0..5`, `tree_desert_0..5` y `tree_snow_0..5`.
## Cuatro etapas de vaciado como los demás: lleno, clareado, casi pelado y tocón. Mismo tamaño y ancla que el resto
## (64×96, ancla 32,80). Cuatro familias de dibujo:
##   copa  — tronco y matas de hojas (robles, abedul, otoño);
##   pino  — pisos cónicos, con nieve encima en el bioma nevado;
##   seco  — acacia de copa plana, árbol muerto, palmera y cactus del desierto.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Arboles := preload("res://art/codigo/recursos/arboles.gd")

const TAMANO := Vector2i(64, 96)
const ANCLA := Vector2i(32, 80)

## Hojas: 4 tonos de oscuro a claro.
const HOJAS_TONO := {
	"dorado": [Color8(70, 76, 24), Color8(118, 120, 32), Color8(170, 160, 44), Color8(214, 196, 70)],
	"verde": [Color8(30, 66, 32), Color8(54, 108, 40), Color8(92, 150, 52), Color8(138, 188, 74)],
	"esbelto": [Color8(28, 62, 44), Color8(46, 100, 58), Color8(80, 142, 72), Color8(128, 184, 96)],
	"abedul": [Color8(52, 104, 36), Color8(92, 148, 48), Color8(142, 190, 66), Color8(194, 222, 100)],
	"manzano": [Color8(40, 84, 44), Color8(70, 122, 50), Color8(116, 164, 62), Color8(168, 200, 88)],
	"umbria": [Color8(22, 50, 34), Color8(34, 78, 44), Color8(52, 108, 56), Color8(84, 142, 72)],
	"naranja": [Color8(110, 48, 20), Color8(170, 84, 24), Color8(214, 128, 36), Color8(240, 176, 64)],
	"rojo": [Color8(92, 24, 24), Color8(140, 40, 28), Color8(186, 68, 32), Color8(222, 110, 52)],
	"abeto": [Color8(18, 52, 40), Color8(28, 78, 54), Color8(46, 108, 70), Color8(76, 142, 94)],
	"seco": [Color8(84, 78, 38), Color8(128, 118, 54), Color8(172, 158, 76), Color8(208, 194, 106)],
	"palma": [Color8(30, 84, 40), Color8(52, 120, 52), Color8(88, 160, 68), Color8(134, 200, 96)],
	"cactus": [Color8(38, 90, 60), Color8(60, 130, 76), Color8(96, 168, 96), Color8(150, 205, 130)],
	"pino": [Color8(20, 56, 52), Color8(32, 84, 68), Color8(52, 116, 90), Color8(84, 150, 114)],
	"nieve": [Color8(150, 170, 196), Color8(196, 212, 232), Color8(232, 240, 250), Color8(252, 254, 255)],
}
## Cortezas.
const CORTEZA_TONO := {
	"roble": [Color8(46, 30, 22), Color8(84, 56, 36), Color8(122, 84, 52), Color8(160, 116, 72)],
	"abedul": [Color8(52, 48, 46), Color8(136, 132, 124), Color8(204, 200, 190), Color8(238, 234, 226)],
	"gris": [Color8(46, 40, 38), Color8(88, 78, 70), Color8(130, 118, 104), Color8(170, 156, 138)],
	"palma": [Color8(60, 40, 26), Color8(110, 78, 48), Color8(156, 116, 72), Color8(196, 156, 100)],
}

## Copas derivadas de las tres de la pradera: [base, escala ancho, escala alto, hoja, corteza].
const COPAS := {
	"resource/tree_3": ["resource/tree_2", 0.78, 1.0, "abedul", "abedul"],
	"resource/tree_4": ["resource/tree_1", 0.72, 0.72, "manzano", "roble"],
	"resource/tree_5": ["resource/tree_0", 1.15, 0.8, "manzano", "roble"],
	"resource/tree_forest_0": ["resource/tree_1", 1.05, 1.18, "umbria", "roble"],
	"resource/tree_forest_1": ["resource/tree_0", 1.0, 1.0, "naranja", "roble"],
	"resource/tree_forest_2": ["resource/tree_1", 0.9, 0.95, "rojo", "roble"],
	"resource/tree_forest_3": ["resource/tree_2", 1.1, 1.1, "umbria", "roble"],
}

## Pinos: [grosor, tronco_visible, pisos [z, radio, alto], hoja, nieve].
const PINOS := {
	"resource/tree_forest_4": [3.4, 12.0, [[10.0, 17.0, 22.0], [24.0, 14.0, 22.0], [38.0, 10.5, 22.0], [52.0, 7.0, 20.0]], "abeto", false],
	"resource/tree_forest_5": [3.0, 10.0, [[8.0, 13.0, 18.0], [20.0, 10.5, 18.0], [32.0, 8.0, 17.0], [44.0, 5.5, 16.0]], "pino", false],
	"resource/tree_snow_0": [3.4, 12.0, [[10.0, 17.0, 22.0], [24.0, 14.0, 22.0], [38.0, 10.5, 22.0], [52.0, 7.0, 20.0]], "abeto", true],
	"resource/tree_snow_1": [3.0, 9.0, [[8.0, 12.0, 16.0], [19.0, 9.5, 16.0], [30.0, 7.0, 15.0]], "pino", true],
	"resource/tree_snow_2": [4.2, 11.0, [[9.0, 20.0, 18.0], [20.0, 16.0, 18.0], [31.0, 12.0, 17.0], [42.0, 8.0, 16.0]], "abeto", true],
	"resource/tree_snow_3": [2.6, 14.0, [[14.0, 9.0, 14.0], [25.0, 7.0, 14.0], [36.0, 4.6, 13.0], [46.0, 3.0, 12.0]], "pino", true],
}

## Secos: familia aparte, ver `_seco`.
const SECOS := {
	"resource/tree_desert_0": "acacia",
	"resource/tree_desert_1": "muerto",
	"resource/tree_desert_2": "palmera",
	"resource/tree_desert_3": "cactus",
	"resource/tree_desert_4": "arbusto",
	"resource/tree_desert_5": "baobab",
	"resource/tree_snow_4": "muerto_nieve",
	"resource/tree_snow_5": "arbusto_nieve",
}

var _m := {}


## Bioma que dibuja este script (cada bioma tiene el suyo: el tope de colores es por script).
var bioma: String = "meadow"


func _es_mio(clave: String) -> bool:
	if bioma == "meadow":
		return clave in ["resource/tree_3", "resource/tree_4", "resource/tree_5"]
	return clave.begins_with("resource/tree_%s_" % bioma)


func hojas() -> Dictionary:
	var out := {}
	for lista: Dictionary in [COPAS, PINOS, SECOS]:
		for clave: String in lista:
			if not _es_mio(clave):
				continue
			out[clave] = {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA}
	return out


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	if COPAS.has(clave):
		var c: Array = COPAS[clave]
		_materiales(l, c[3], c[4])
		var a: Dictionary = _escalar(Arboles.ARBOLES[c[0]], c[1], c[2])
		if i >= 3:
			_tocon(l, a["grosor"])
		else:
			_copa(l, a, i)
	elif PINOS.has(clave):
		var p: Array = PINOS[clave]
		_materiales(l, p[3], "roble")
		if i >= 3:
			_tocon(l, p[0])
		else:
			_pino(l, p, i)
	else:
		var tipo: String = SECOS[clave]
		_materiales(l, "cactus" if tipo == "cactus" else ("palma" if tipo == "palmera" else "seco"),
			"palma" if tipo == "palmera" else ("roble" if tipo in ["acacia", "baobab"] else "gris"))
		if i >= 3:
			_tocon(l, 4.0 if tipo != "baobab" else 6.0)
		else:
			_seco(l, tipo, i)
	return l


func _escalar(a: Dictionary, sx: float, sz: float) -> Dictionary:
	var matas: Array = []
	for m: Array in a["matas"]:
		matas.append([float(m[0]) * sx, float(m[1]) * sx, float(m[2]) * sz, float(m[3]) * sx, float(m[4]) * sz, m[5]])
	var ramas: Array = []
	for r: Array in a["ramas"]:
		ramas.append([float(r[0]) * sx, float(r[1]) * sx, float(r[2]) * sz])
	return {"tronco": float(a["tronco"]) * sz, "baja": float(a["baja"]) * sz, "grosor": float(a["grosor"]) * sx,
		"matas": matas, "ramas": ramas}


func _materiales(l: Lienzo, hoja: String, corteza: String) -> void:
	_m = {
		"corteza": l.material(CORTEZA_TONO[corteza], false, false,
			Texturas.tablas(2.0) if corteza != "abedul" else Texturas.ruido(0.5, 0.6)),
		"hoja": l.material(HOJAS_TONO[hoja], false, false, Texturas.ruido(0.42, 1.5)),
		"nieve": l.material(HOJAS_TONO["nieve"], false, false, Texturas.ruido(0.25, 0.8)),
		"madera": l.material([Color8(150, 104, 60), Color8(200, 152, 92), Color8(234, 196, 128), Color8(248, 224, 164)]),
		"aro": l.material([Color8(120, 80, 46), Color8(166, 118, 68), Color8(204, 156, 94)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


func _mata(l: Lienzo, x: float, y: float, z: float, r: float, alto: float, mat: String = "hoja") -> void:
	l.elipsoide(_p(x, y, z), Basis(Vector3(r, 0, 0), Vector3(0, r, 0), Vector3(0, 0, alto / Lienzo.ALTO)), _m[mat], "copa")


func _copa(l: Lienzo, a: Dictionary, etapa: int) -> void:
	var tronco: float = a["tronco"]
	var baja: float = a["baja"]
	var g: float = a["grosor"]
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


## Pino: tronco corto y pisos cónicos; con nieve, un casquete blanco en la parte alta de cada piso.
func _pino(l: Lienzo, p: Array, etapa: int) -> void:
	var g: float = p[0]
	var pisos: Array = p[2]
	var alto_tronco: float = float(p[1]) + 6.0
	if etapa == 2:
		alto_tronco = float(pisos[1][0]) + 6.0
	l.capsula(_p(0.0, 0.0, 0.0), _p(0.0, 0.0, alto_tronco), g, g * 0.75, _m["corteza"], "tronco")
	var n: int = pisos.size()
	for k in n:
		var q: Array = pisos[k]
		var s: float = 1.0
		if etapa == 1:
			s = 0.84
			if k == n - 1:
				continue
		elif etapa == 2:
			if k >= 2:
				continue
			s = 0.5
		var r: float = float(q[1]) * s
		var h: float = float(q[2]) * (1.0 if etapa == 0 else 0.9)
		l.torno(_p(0, 0, q[0]), Basis.IDENTITY, [[0.0, r, r], [h / Lienzo.ALTO * 0.5, r * 0.55, r * 0.55],
			[h / Lienzo.ALTO, 0.6, 0.6]], _m["hoja"], "copa")
		if p[4] and etapa < 2:
			var rn: float = r * 0.62
			l.torno(_p(0, 0, float(q[0]) + h * 0.42), Basis.IDENTITY, [[0.0, rn * 1.12, rn * 1.12],
				[h * 0.58 / Lienzo.ALTO, 0.7, 0.7]], _m["nieve"], "nieve")
	var t: float = 1.0 if etapa < 2 else 0.6
	_hierba(l, [[-8.0 * t, 5.0, 2.2], [9.0 * t, 4.0, 2.0]] if not p[4] else [[-7.0 * t, 5.0, 2.4], [8.0 * t, 4.0, 2.2]],
		"nieve" if p[4] else "mata")


func _seco(l: Lienzo, tipo: String, etapa: int) -> void:
	var nieve: bool = tipo.ends_with("_nieve")
	match tipo:
		"acacia":
			l.capsula(_p(-1.0, 0.0, 0.0), _p(-3.0, 1.0, 24.0), 3.4, 2.6, _m["corteza"], "tronco")
			l.capsula(_p(-3.0, 1.0, 24.0), _p(-12.0, 0.0, 34.0), 2.0, 1.4, _m["corteza"], "rama")
			l.capsula(_p(-3.0, 1.0, 24.0), _p(9.0, 0.0, 36.0), 2.0, 1.4, _m["corteza"], "rama")
			if etapa <= 1:
				var k: float = 1.0 if etapa == 0 else 0.8
				_mata(l, -12.0, 0.0, 34.0, 12.0 * k, 5.0 * k)
				_mata(l, 9.0, 0.0, 36.0, 14.0 * k, 5.5 * k)
				_mata(l, -2.0, -2.0, 40.0, 13.0 * k, 5.0 * k)
			elif etapa == 2:
				_mata(l, 9.0, 0.0, 36.0, 5.0, 2.5)
		"muerto", "muerto_nieve":
			l.capsula(_p(-3.0, 1.0, 0.0), _p(-1.0, 0.0, 6.0), 1.6, 1.8, _m["corteza"], "tronco")
			l.capsula(_p(3.0, 1.0, 0.0), _p(1.0, 0.0, 6.0), 1.6, 1.8, _m["corteza"], "tronco")
			l.capsula(_p(0.0, 0.0, 0.0), _p(1.0, 0.0, 40.0), 3.6, 1.6, _m["corteza"], "tronco")
			var ramas: Array = [[0.0, 0.0, 24.0, -12.0, 0.0, 36.0], [1.0, 0.0, 30.0, 12.0, 0.0, 44.0],
				[0.0, 0.0, 34.0, -5.0, -2.0, 52.0], [1.0, 0.0, 18.0, 10.0, 1.0, 26.0]]
			for k in ramas.size():
				if etapa >= 2 and k >= 2:
					continue
				var r: Array = ramas[k]
				l.capsula(_p(r[0], r[1], r[2]), _p(r[3], r[4], r[5]), 1.5, 0.8, _m["corteza"], "rama")
				if nieve and etapa < 2:
					_mata(l, r[3], r[4], float(r[5]) + 1.0, 3.2, 1.8, "nieve")
			if nieve:
				_mata(l, 1.0, 0.0, 41.0, 3.6, 2.0, "nieve")
				_hierba(l, [[-7.0, 5.0, 2.4], [8.0, 4.0, 2.2]], "nieve")
		"palmera":
			l.capsula(_p(0.0, 0.0, 0.0), _p(-2.0, 0.0, 22.0), 3.2, 2.4, _m["corteza"], "tronco")
			l.capsula(_p(-2.0, 0.0, 22.0), _p(-1.0, 0.0, 46.0), 2.4, 2.0, _m["corteza"], "tronco")
			if etapa <= 1:
				var largos: Array = [[-22.0, 0.0, -4.0], [21.0, 0.0, -4.0], [-14.0, 9.0, -9.0], [13.0, 9.0, -9.0], [-10.0, -9.0, -2.0],
					[11.0, -9.0, -2.0], [0.0, 0.0, 9.0]]
				for k in largos.size():
					if etapa == 1 and k % 2 == 1:
						continue
					var f: Array = largos[k]
					var fin := Vector3(-1.0 + f[0], f[1], 46.0 + f[2])
					var medio := Vector3(-1.0 + f[0] * 0.5, f[1] * 0.5, 52.0 if k < 6 else 54.0)
					l.capsula(_p(-1.0, 0.0, 47.0), _p(medio.x, medio.y, medio.z), 2.8, 2.2, _m["hoja"], "copa")
					l.capsula(_p(medio.x, medio.y, medio.z), _p(fin.x, fin.y, fin.z), 2.2, 0.9, _m["hoja"], "copa")
				_mata(l, -1.0, 0.0, 46.0, 3.0, 2.4, "corteza")
			else:
				l.capsula(_p(-1.0, 0.0, 47.0), _p(-8.0, 0.0, 44.0), 1.4, 0.7, _m["hoja"], "copa")
		"cactus":
			var k: float = [1.0, 0.9, 0.7][etapa]
			l.capsula(_p(0.0, 0.0, 2.0), _p(0.0, 0.0, 38.0 * k), 4.4, 3.8, _m["hoja"], "tallo")
			l.capsula(_p(0.0, 0.0, 17.0 * k), _p(-9.0, 0.0, 17.0 * k), 2.6, 2.6, _m["hoja"], "brazo")
			l.capsula(_p(-9.0, 0.0, 17.0 * k), _p(-9.0, 0.0, 29.0 * k), 2.6, 2.4, _m["hoja"], "brazo")
			if etapa == 0:
				l.capsula(_p(0.0, 0.0, 24.0), _p(9.0, 0.0, 24.0), 2.4, 2.4, _m["hoja"], "brazo")
				l.capsula(_p(9.0, 0.0, 24.0), _p(9.0, 0.0, 34.0), 2.4, 2.2, _m["hoja"], "brazo")
		"arbusto", "arbusto_nieve":
			l.capsula(_p(0.0, 0.0, 0.0), _p(-1.0, 0.0, 14.0), 2.6, 2.0, _m["corteza"], "tronco")
			l.capsula(_p(-1.0, 0.0, 12.0), _p(-9.0, 1.0, 20.0), 1.4, 0.9, _m["corteza"], "rama")
			l.capsula(_p(-1.0, 0.0, 12.0), _p(8.0, 1.0, 21.0), 1.4, 0.9, _m["corteza"], "rama")
			var mat: String = "nieve" if nieve else "hoja"
			var k: float = [1.0, 0.8, 0.55][etapa]
			_mata(l, -9.0, 1.0, 20.0, 8.0 * k, 5.0 * k, "hoja")
			_mata(l, 8.0, 1.0, 21.0, 8.5 * k, 5.0 * k, "hoja")
			_mata(l, -1.0, -1.0, 26.0, 9.0 * k, 6.0 * k, "hoja")
			if nieve:
				_mata(l, -1.0, -1.0, 30.0 * k, 7.0 * k, 3.0 * k, mat)
				_mata(l, 8.0, 0.0, 25.0 * k, 5.0 * k, 2.0 * k, mat)
				_hierba(l, [[-6.0, 5.0, 2.4], [6.0, 4.0, 2.2]], "nieve")
		"baobab":
			l.torno(_p(0, 0, 0), Basis.IDENTITY, [[0.0, 9.5, 9.5], [10.0 / Lienzo.ALTO, 7.6, 7.6], [26.0 / Lienzo.ALTO, 7.0, 7.0],
				[34.0 / Lienzo.ALTO, 8.0, 8.0]], _m["corteza"], "tronco")
			for r: Array in [[-8.0, 33.0, -14.0, 42.0], [8.0, 33.0, 14.0, 43.0], [0.0, 34.0, 0.0, 47.0]]:
				l.capsula(_p(r[0] * 0.4, 0.0, r[1]), _p(r[2], 0.0, r[3]), 2.6, 1.4, _m["corteza"], "rama")
			if etapa <= 1:
				var k: float = 1.0 if etapa == 0 else 0.8
				_mata(l, -14.0, 0.0, 44.0, 9.0 * k, 5.0 * k)
				_mata(l, 14.0, 0.0, 45.0, 9.0 * k, 5.0 * k)
				_mata(l, 0.0, -1.0, 50.0, 10.0 * k, 5.5 * k)
	if not nieve and tipo != "muerto":
		_hierba(l, [[-6.0, 5.0, 2.0], [6.0, 4.0, 1.8]], "mata")


func _hierba(l: Lienzo, lista: Array, mat: String = "mata") -> void:
	for m: Array in lista:
		var r: float = m[2]
		l.elipsoide(_p(m[0], m[1], 1.0 + r * 0.5), Basis(Vector3(r * 1.5, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r / Lienzo.ALTO)), _m[mat], "mata")


func _tocon(l: Lienzo, g: float) -> void:
	var r: float = g + 2.4
	var tope: float = 8.0 / Lienzo.ALTO
	l.torno(_p(0, 0, 0), Basis.IDENTITY, [[0.0, r * 1.25, r * 1.25], [3.0, r * 1.05, r * 1.05], [tope, r * 0.95, r * 0.95]],
		_m["corteza"], "tocon")
	l.capsula(_p(-r, 2.0, 0.0), _p(-r * 0.5, 0.0, 4.0), 1.7, 1.9, _m["corteza"], "tocon")
	l.capsula(_p(r, 2.0, 0.0), _p(r * 0.5, 0.0, 4.0), 1.7, 1.9, _m["corteza"], "tocon")
	for d: Array in [[0.95, 0.0, "madera"], [0.62, 0.4, "aro"], [0.46, 0.8, "madera"]]:
		l.elipsoide(_p(0, 0, 8.0 + d[1]), Basis(Vector3(r * d[0], 0, 0), Vector3(0, r * d[0], 0), Vector3(0, 0, 0.5)),
			_m[d[2]], "corte")
