extends RefCounted
## Alijo de suministros (`resource/cache`) en cuatro etapas de vaciado, como los demás recursos: 0 = pila llena de cajas,
## barriles y sacos con una lona atada encima, 1 = falta la caja de arriba y la lona resbala, 2 = una caja, un barril y la
## lona en el suelo, 3 = tablones rotos, trapos y un resto de paja. 64×64, ancla 32,48.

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
	l.elipsoide(_p(0, 3, 0.5), Basis(Vector3(24, 0, 0), Vector3(0, 11, 0), Vector3(0, 0, 1.0)), _m["tierra"], "suelo")
	match i:
		0:
			_etapa0(l)
		1:
			_etapa1(l)
		2:
			_etapa2(l)
		_:
			_etapa3(l)
	return l


func _materiales(l: Lienzo) -> void:
	_m = {
		"madera": l.material([Color8(54, 34, 24), Color8(104, 68, 38), Color8(154, 106, 58), Color8(198, 150, 88)], false, false,
			Texturas.tablas(8.0)),
		"duela": l.material([Color8(60, 38, 26), Color8(112, 74, 42), Color8(160, 112, 62), Color8(204, 156, 94)], false, false,
			Texturas.tablas(3.0)),
		"hierro": l.material([Color8(28, 30, 38), Color8(62, 66, 78), Color8(112, 118, 132), Color8(176, 182, 194)]),
		"lona": l.material([Color8(66, 66, 46), Color8(108, 106, 72), Color8(150, 146, 100), Color8(190, 184, 130)], false, false,
			func(uv: Vector2) -> float: return 0.3 * sin(uv.x * 0.9 + uv.y * 0.3) + Texturas.ruido(0.14, 1.0).call(uv)),
		"saco": l.material([Color8(98, 78, 52), Color8(150, 120, 80), Color8(198, 166, 114), Color8(230, 204, 152)], false, false,
			Texturas.ruido(0.30, 1.3)),
		"cuerda": l.material([Color8(86, 62, 36), Color8(140, 108, 64), Color8(190, 156, 98)]),
		"paja": l.material([Color8(120, 94, 34), Color8(184, 150, 56), Color8(228, 198, 90)]),
		"tierra": l.material([Color8(76, 58, 40), Color8(108, 84, 56), Color8(140, 110, 72)], false, false, Texturas.ruido(0.16)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


func _el(l: Lienzo, c: Vector3, rx: float, ry: float, rz: float, mat: String, grupo: String, giro: float = 0.0) -> void:
	l.elipsoide(c, Basis(Vector3(0, 0, 1), deg_to_rad(giro)) * Basis(Vector3(rx, 0, 0), Vector3(0, ry, 0),
		Vector3(0, 0, rz / Lienzo.ALTO)), _m[mat], grupo)


func _caja(l: Lienzo, c: Vector3, ax: float, ay: float, az: float, giro: float, mat: String, grupo: String) -> void:
	l.caja(c, Basis(Vector3(0, 0, 1), deg_to_rad(giro)) * Basis(Vector3(ax, 0, 0), Vector3(0, ay, 0), Vector3(0, 0, az / Lienzo.ALTO)),
		_m[mat], grupo)


## Caja de madera con tapa más ancha y dos flejes de hierro; `base` = centro del suelo de la caja.
func _cajon(l: Lienzo, x: float, y: float, z: float, medio: float, alto: float, giro: float) -> void:
	_caja(l, _p(x, y, z + alto), medio, medio, alto, giro, "madera", "caja")
	_caja(l, _p(x, y, z + alto * 2.0 - 0.5), medio + 0.7, medio + 0.7, 1.0, giro, "duela", "tapa")
	_caja(l, _p(x, y, z + alto * 0.5), medio + 0.5, medio + 0.5, 0.8, giro, "hierro", "fleje")
	_caja(l, _p(x, y, z + alto * 1.5), medio + 0.5, medio + 0.5, 0.8, giro, "hierro", "fleje")


## Barril de duelas: panza, tapa y tres aros de hierro.
func _barril(l: Lienzo, x: float, y: float, z: float, alto: float = 15.0) -> void:
	var ejes := Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1.0 / Lienzo.ALTO))
	var perfil: Callable = func(t: float) -> float: return 4.2 + 1.5 * (1.0 - pow((t / alto - 0.5) * 2.0, 2.0))
	l.torno(_p(x, y, z), ejes, [[0.0, 3.8, 3.8], [alto * 0.25, perfil.call(alto * 0.25), perfil.call(alto * 0.25)],
		[alto * 0.5, perfil.call(alto * 0.5), perfil.call(alto * 0.5)], [alto * 0.75, perfil.call(alto * 0.75), perfil.call(alto * 0.75)],
		[alto, 3.8, 3.8], [alto + 0.2, 0.0, 0.0]], _m["duela"], "barril", 12)
	for t: float in [0.16, 0.5, 0.84]:
		var r: float = float(perfil.call(alto * t)) + 0.45
		l.torno(_p(x, y, z), ejes, [[alto * t - 0.8, r, r], [alto * t + 0.8, r, r]], _m["hierro"], "aro", 12)


func _saco(l: Lienzo, x: float, y: float, z: float, giro: float = 0.0) -> void:
	_el(l, _p(x, y, z + 4.0), 5.6, 4.6, 4.2, "saco", "saco", giro)
	_el(l, _p(x, y, z + 8.0), 2.4, 2.1, 1.6, "saco", "saco", giro)
	_el(l, _p(x, y + 0.4, z + 7.0), 3.0, 2.6, 0.7, "cuerda", "atadura", giro)


## Lona doblada sobre algo: elipsoide aplastada con pliegues, y un pico que cuelga de un lado.
func _lona(l: Lienzo, c: Vector3, rx: float, ry: float, rz: float, giro: float = 0.0) -> void:
	_el(l, c, rx, ry, rz, "lona", "lona", giro)


## Lona tendida como un tejadillo sobre algo (`ancho` en x, `fondo` en y), girada `giro` grados: dos faldones y dos remates.
func _toldo(l: Lienzo, c: Vector3, ancho: float, fondo: float, cumbre: float, alero: float, giro: float) -> void:
	var g := deg_to_rad(giro)
	var rot: Callable = func(x: float, y: float, z: float) -> Vector3:
		return _p(c.x + x * cos(g) - y * sin(g), c.y + x * sin(g) + y * cos(g), z)
	var m: int = _m["lona"]
	l.cara([rot.call(-ancho, fondo, alero), rot.call(ancho, fondo, alero), rot.call(ancho, 0.0, cumbre), rot.call(-ancho, 0.0, cumbre)], m, "lona")
	l.cara([rot.call(-ancho, -fondo, alero), rot.call(-ancho, 0.0, cumbre), rot.call(ancho, 0.0, cumbre), rot.call(ancho, -fondo, alero)], m, "lona")
	l.cara([rot.call(-ancho, -fondo, alero), rot.call(-ancho, fondo, alero), rot.call(-ancho, 0.0, cumbre)], m, "lona")
	l.cara([rot.call(ancho, -fondo, alero), rot.call(ancho, 0.0, cumbre), rot.call(ancho, fondo, alero)], m, "lona")


func _etapa0(l: Lienzo) -> void:
	_cajon(l, -9, -4, 0, 7.4, 3.6, 10.0)
	_cajon(l, -8, -4, 7.2, 6.2, 3.2, -12.0)
	_cajon(l, 8, 3, 0, 6.6, 3.4, -18.0)
	_barril(l, 12, -9, 0)
	_barril(l, -15, 8, 0, 13.0)
	_saco(l, 0, 10, 0, 10.0)
	_saco(l, -6, 13, 0, -20.0)
	_toldo(l, _p(8, 3, 0), 9.0, 8.0, 14.0, 4.0, -18.0)
	l.capsula(_p(0.0, 8.0, 7.0), _p(16.0, 9.0, 6.0), 0.7, 0.7, _m["cuerda"], "cuerda")


func _etapa1(l: Lienzo) -> void:
	_cajon(l, -9, -4, 0, 7.4, 3.6, 10.0)
	_cajon(l, 8, 3, 0, 6.6, 3.4, -18.0)
	_barril(l, 12, -9, 0)
	_barril(l, -15, 8, 0, 13.0)
	_saco(l, -3, 11, 0, 10.0)
	_lona(l, _p(-8.0, -4.0, 8.4), 8.4, 7.2, 1.8, 10.0)
	_el(l, _p(-17.0, 0.0, 5.4), 2.0, 3.0, 4.2, "lona", "lona", 10.0)
	_el(l, _p(15.4, 10.0, 1.6), 5.0, 3.0, 1.4, "lona", "lona", 25.0)


func _etapa2(l: Lienzo) -> void:
	_cajon(l, -5, -3, 0, 6.8, 3.4, 8.0)
	_barril(l, 11, 4, 0, 13.0)
	_saco(l, -13, 9, 0, -10.0)
	_el(l, _p(3.0, 10.5, 1.6), 8.0, 4.0, 1.6, "lona", "lona", 20.0)
	_el(l, _p(7.0, 13.0, 1.2), 4.0, 2.2, 1.0, "lona", "lona", 20.0)


func _etapa3(l: Lienzo) -> void:
	_caja(l, _p(-6, 2, 0.8), 7.0, 2.2, 0.8, 18.0, "duela", "tablon")
	_caja(l, _p(2, -2, 1.2), 6.0, 2.0, 0.7, -35.0, "madera", "tablon")
	_caja(l, _p(10, 4, 0.7), 4.6, 1.8, 0.7, 70.0, "duela", "tablon")
	_caja(l, _p(-12, 10, 0.7), 5.0, 1.8, 0.7, -10.0, "madera", "tablon")
	_el(l, _p(3.0, 11.0, 1.2), 8.0, 3.8, 1.4, "lona", "lona", 25.0)
	_el(l, _p(-3.0, 6.0, 1.3), 5.0, 2.2, 1.0, "paja", "paja", -15.0)
	_el(l, _p(9.0, 10.0, 1.1), 3.4, 1.8, 0.8, "paja", "paja", 30.0)
	_saco(l, 14, 1, 0, 30.0)
