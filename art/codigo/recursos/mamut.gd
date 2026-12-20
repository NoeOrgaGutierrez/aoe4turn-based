extends RefCounted
## Mamut cazable (`resource/mammoth`): cuatro etapas de caza, como el resto de recursos (full → depleted): 0 = entero y de
## pie, 1 = herido (cabeza gacha, una pata doblada, sangre y una lanza clavada), 2 = carcasa (caído de costado con el
## costillar a la vista) y 3 = restos (cráneo con colmillos, costillas y huesos sobre la tierra pisada). Mira al sureste.
## Pelaje pardo rojizo con flecos colgantes, joroba, colmillos de marfil curvos y trompa. 64×64, ancla 32,48.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 64)
const ANCLA := Vector2i(32, 48)
const HOJAS := {
	"resource/mammoth": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
## Se corre todo 3 píxeles a la izquierda para que los colmillos no toquen el borde de la celda.
const DESPLAZA := -3.0
## Flecos colgantes del vientre [x, largo]: cuelgan de cada costado y se alternan en altura.
const FLECOS := [-18.0, -13.0, -8.0, -3.0, 2.0, 7.0, 12.0]

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	_materiales(l)
	l.elipsoide(_p(-1, 4, 0.5), Basis(Vector3(25, 0, 0), Vector3(0, 10, 0), Vector3(0, 0, 1.0)), _m["tierra"], "suelo")
	match i:
		0:
			_entero(l, 0.0)
		1:
			_entero(l, 1.0)
		2:
			_carcasa(l)
		_:
			_restos(l)
	return l


func _materiales(l: Lienzo) -> void:
	_m = {
		"pelo": l.material([Color8(46, 24, 22), Color8(98, 50, 36), Color8(148, 82, 50), Color8(198, 122, 72)], false, false,
			Texturas.ruido(0.44, 1.3)),
		"flecos": l.material([Color8(34, 18, 18), Color8(76, 40, 30), Color8(118, 66, 42), Color8(160, 100, 62)], false, false,
			Texturas.ruido(0.3, 1.0)),
		"marfil": l.material([Color8(128, 108, 80), Color8(190, 168, 128), Color8(234, 218, 178), Color8(255, 248, 222)]),
		"hueso": l.material([Color8(112, 98, 76), Color8(170, 154, 122), Color8(218, 206, 174), Color8(248, 240, 212)]),
		"hueco": l.material([Color8(30, 18, 22), Color8(58, 28, 32), Color8(90, 40, 44)]),
		"sangre": l.material([Color8(86, 12, 20), Color8(140, 22, 30), Color8(192, 42, 46)]),
		"carne": l.material([Color8(96, 22, 30), Color8(146, 38, 44), Color8(194, 74, 72), Color8(226, 120, 108)]),
		"madera": l.material([Color8(70, 46, 28), Color8(116, 80, 48), Color8(164, 120, 72)]),
		"plumas": l.material([Color8(120, 116, 106), Color8(188, 182, 168), Color8(236, 232, 220)]),
		"tierra": l.material([Color8(76, 56, 36), Color8(108, 82, 52), Color8(140, 108, 68)], false, false, Texturas.ruido(0.16)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x + DESPLAZA, y, z / Lienzo.ALTO)


func _el(l: Lienzo, c: Vector3, rx: float, ry: float, rz: float, mat: String, grupo: String, giro: float = 0.0) -> void:
	l.elipsoide(c, Basis(Vector3(0, 0, 1), deg_to_rad(giro)) * Basis(Vector3(rx, 0, 0), Vector3(0, ry, 0),
		Vector3(0, 0, rz / Lienzo.ALTO)), _m[mat], grupo)


func _cap(l: Lienzo, a: Vector3, b: Vector3, ra: float, rb: float, mat: String, grupo: String) -> void:
	l.capsula(a, b, ra, rb, _m[mat], grupo)


## Colmillo de marfil: baja hacia delante, se abre y vuelve a subir en una punta fina. `s` = lado (1 cerca de la cámara).
func _colmillo(l: Lienzo, s: float, base: Vector3, baja: float) -> void:
	var a: Vector3 = base
	var b := Vector3(base.x + 7.0, base.y + 1.6 * s, base.z - baja / Lienzo.ALTO)
	var c := Vector3(base.x + 10.5, base.y + 0.6 * s, base.z - (baja - 4.5) / Lienzo.ALTO)
	var d := Vector3(base.x + 11.5, base.y - 0.4 * s, base.z + 2.5 / Lienzo.ALTO)
	l.capsula(a, b, 1.9, 1.6, _m["marfil"], "colmillo")
	l.capsula(b, c, 1.6, 1.2, _m["marfil"], "colmillo")
	l.capsula(c, d, 1.2, 0.5, _m["marfil"], "colmillo")


## De pie (herido = 0 o 1). El herido baja la cabeza y la grupa, dobla una pata y lleva sangre y una lanza.
func _entero(l: Lienzo, herido: float) -> void:
	var b: float = 4.0 * herido
	var cuerpo: float = 24.0 - b
	for p: Array in [[-14.0, -4.8], [-14.0, 5.8], [9.0, -4.8]]:
		_cap(l, _p(p[0], p[1], 0), _p(p[0], p[1], cuerpo - 8.0), 4.4, 4.0, "pelo", "pata")
		_el(l, _p(p[0], p[1], 1.6), 5.2, 4.6, 2.4, "flecos", "pie")
	if herido > 0.0:
		# Pata delantera doblada: el muslo baja y el pie se recoge.
		_cap(l, _p(9, 5.8, cuerpo - 8.0), _p(12, 8.0, 8.0), 4.2, 3.4, "pelo", "pata")
		_cap(l, _p(12, 8.0, 8.0), _p(9, 6.5, 1.8), 3.4, 3.2, "pelo", "pata")
		_el(l, _p(9, 6.5, 1.6), 5.0, 4.4, 2.4, "flecos", "pie")
	else:
		_cap(l, _p(9, 5.8, 0), _p(9, 5.8, cuerpo - 8.0), 4.4, 4.0, "pelo", "pata")
		_el(l, _p(9, 5.8, 1.6), 5.2, 4.6, 2.4, "flecos", "pie")
	_el(l, _p(-3, 0, cuerpo), 19, 11.5, 12, "pelo", "cuerpo")
	_el(l, _p(-15, 0, cuerpo - 1.0), 8.5, 10, 10, "pelo", "cuerpo")
	_el(l, _p(4, 0, cuerpo + 8.0), 9.5, 8, 7, "pelo", "joroba")
	# Flecos que cuelgan del costado en puntas, claros y sin llegar al suelo: las patas se ven debajo.
	for k in FLECOS.size():
		var x: float = FLECOS[k]
		var largo: float = 9.0 + float(k % 3) * 2.4
		_cap(l, _p(x, 9.0, cuerpo - 4.0), _p(x - 0.8, 10.2, cuerpo - 4.0 - largo), 3.0, 0.5, "flecos", "fleco")
	# Cola.
	_cap(l, _p(-22, 0, cuerpo + 2.0), _p(-24, 1, cuerpo - 8.0), 1.2, 2.0, "flecos", "cola")
	var h: float = 7.0 * herido
	# Cabeza con frente abombada, oreja pequeña, trompa que cae por delante y dos colmillos.
	_el(l, _p(17, 1, cuerpo + 1.0 - h), 8.5, 7.5, 8.5, "pelo", "cabeza")
	_el(l, _p(14, 0, cuerpo + 8.0 - h), 7.0, 6.0, 6.0, "pelo", "cabeza")
	_el(l, _p(12, 7.2, cuerpo + 3.0 - h), 1.4, 4.2, 4.6, "flecos", "oreja")
	_cap(l, _p(23, 1, cuerpo - 1.0 - h), _p(27, 1.5, cuerpo - 10.0 - h), 3.8, 2.8, "pelo", "trompa")
	_cap(l, _p(27, 1.5, cuerpo - 10.0 - h), _p(26, 2.0, maxf(5.0, cuerpo - 19.0 - h)), 2.8, 2.2, "pelo", "trompa")
	for s: float in [-1.0, 1.0]:
		_colmillo(l, s, _p(20, 5.0 * s, cuerpo - 3.0 - h), 5.0)
	l.marca(_p(21.5, 6.2, cuerpo + 2.5 - h), Color8(20, 12, 12))
	if herido > 0.0:
		_el(l, _p(-1, 10.8, cuerpo - 1.0), 3.6, 1.0, 4.4, "sangre", "sangre")
		_cap(l, _p(-2, 11.2, cuerpo - 4.0), _p(-2, 11.6, cuerpo - 13.0), 1.2, 0.7, "sangre", "sangre")
		_cap(l, _p(2, 11.0, cuerpo - 4.0), _p(2.5, 11.6, cuerpo - 9.0), 1.0, 0.6, "sangre", "sangre")
		_el(l, _p(10, 6.5, 0.6), 5.0, 2.6, 0.8, "sangre", "sangre")
		_cap(l, _p(-1, 10.5, cuerpo - 1.0), _p(-10, 18.0, cuerpo + 19.0), 1.1, 1.1, "madera", "lanza")
		_el(l, _p(-9.2, 17.4, cuerpo + 17.5), 2.0, 1.2, 3.4, "plumas", "plumas")


## Caído de costado hacia la cámara: el costillar queda a la vista sobre un hueco oscuro.
func _carcasa(l: Lienzo) -> void:
	_el(l, _p(-3, 0, 9), 19, 11.5, 8.5, "pelo", "cuerpo")
	_el(l, _p(-14, 0, 9), 8.5, 10.5, 8, "pelo", "cuerpo")
	_el(l, _p(3, -2, 14), 9, 7, 5.5, "pelo", "joroba")
	_el(l, _p(-2, 9.0, 8), 13, 3.4, 6.4, "hueco", "hueco")
	for k in 5:
		var x: float = -9.0 + k * 4.6
		_cap(l, _p(x, 11.6, 13.0), _p(x + 1.2, 12.6, 3.6), 1.0, 0.9, "hueso", "costilla")
	_cap(l, _p(-12, 8, 5), _p(-15, 16, 3), 4.0, 3.4, "pelo", "pata")
	_cap(l, _p(7, 8, 5), _p(10, 16, 3), 4.0, 3.4, "pelo", "pata")
	_cap(l, _p(-6, -7, 4), _p(-8, -12, 2), 3.4, 3.0, "pelo", "pata")
	_el(l, _p(19, 1, 8), 8, 7, 7, "pelo", "cabeza")
	_cap(l, _p(25, 2, 6), _p(29, 4, 2), 3.0, 2.2, "pelo", "trompa")
	for s: float in [-1.0, 1.0]:
		_colmillo(l, s, _p(21, 4.5 * s, 9), 6.0)
	_el(l, _p(-22, 0, 8), 2.0, 1.2, 4, "flecos", "cola")
	_el(l, _p(11, 12.5, 1.2), 7, 3, 0.9, "sangre", "sangre")


## Restos: cráneo con los colmillos, costillar clavado en la tierra, columna y huesos sueltos.
func _restos(l: Lienzo) -> void:
	_el(l, _p(6, 4, 5.5), 8, 6.5, 5.5, "hueso", "craneo")
	_el(l, _p(3, 3, 10.0), 5.5, 4.5, 3.5, "hueso", "craneo")
	_el(l, _p(11, 10.4, 6.8), 2.0, 1.4, 2.2, "hueco", "orbita")
	_el(l, _p(14.5, 9.8, 3.4), 2.4, 1.6, 1.8, "hueco", "nariz")
	for s: float in [-1.0, 1.0]:
		_colmillo(l, s, _p(10, 4.0 + 5.0 * s, 4.5), 2.5)
	for k in 5:
		var x: float = -23.0 + k * 3.6
		_cap(l, _p(x, -3, 0.5), _p(x + 0.5, -4.5, 8.0 - absf(k - 2) * 1.4), 1.0, 0.8, "hueso", "costilla")
		_cap(l, _p(x + 0.5, -4.5, 8.0 - absf(k - 2) * 1.4), _p(x + 2.5, 1.5, 5.0 - absf(k - 2) * 1.0), 0.8, 0.8, "hueso", "costilla")
	_cap(l, _p(-25, -1, 1.4), _p(-7, 0, 2.4), 1.7, 1.7, "hueso", "columna")
	_cap(l, _p(-16, 11, 1.2), _p(-8, 12, 1.2), 1.4, 1.4, "hueso", "hueso")
	_cap(l, _p(14, -7, 1.2), _p(21, -5, 1.2), 1.3, 1.3, "hueso", "hueso")
	_el(l, _p(-4, 9, 1.8), 6.0, 3.6, 1.8, "flecos", "pelo")
