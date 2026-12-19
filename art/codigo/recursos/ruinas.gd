extends RefCounted
## Ruinas antiguas (`resource/ruins`) en cuatro etapas, de intactas a reclamadas por la hiedra: 0 = arco entero sobre dos
## columnas con algo de hiedra, 1 = una columna rota y medio arco caído, 2 = una columna en pie cubierta de hiedra y
## bloques por el suelo, 3 = base y escombros bajo la hiedra y la maleza. Piedra arenisca y hiedra verde. 64×64, ancla 32,48.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 64)
const ANCLA := Vector2i(32, 48)
const HOJAS := {
	"resource/ruins": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const X_COLUMNA := 15.0
const Z_ARCO := 21.0
const R_ARCO := 14.0
const DOVELAS := 7

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	_materiales(l)
	l.elipsoide(_p(0, 3, 0.5), Basis(Vector3(26, 0, 0), Vector3(0, 11, 0), Vector3(0, 0, 1.0)), _m["tierra"], "suelo")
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
		"piedra": l.material([Color8(58, 52, 56), Color8(110, 100, 98), Color8(166, 154, 138), Color8(212, 200, 176)], false, false,
			Texturas.ruido(0.3, 1.7)),
		"hiedra": l.material([Color8(18, 50, 30), Color8(36, 88, 40), Color8(66, 130, 50), Color8(112, 172, 66)], false, false,
			Texturas.ruido(0.44, 1.4)),
		"liana": l.material([Color8(24, 56, 32), Color8(48, 100, 46), Color8(84, 142, 58)]),
		"tierra": l.material([Color8(76, 58, 40), Color8(108, 84, 56), Color8(140, 110, 72)], false, false, Texturas.ruido(0.16)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


func _el(l: Lienzo, c: Vector3, rx: float, ry: float, rz: float, mat: String, grupo: String, giro: float = 0.0) -> void:
	l.elipsoide(c, Basis(Vector3(0, 0, 1), deg_to_rad(giro)) * Basis(Vector3(rx, 0, 0), Vector3(0, ry, 0),
		Vector3(0, 0, rz / Lienzo.ALTO)), _m[mat], grupo)


func _bloque(l: Lienzo, c: Vector3, ax: float, ay: float, az: float, giro: float, grupo: String = "bloque") -> void:
	l.caja(c, Basis(Vector3(0, 0, 1), deg_to_rad(giro)) * Basis(Vector3(ax, 0, 0), Vector3(0, ay, 0),
		Vector3(0, 0, az / Lienzo.ALTO)), _m["piedra"], grupo)


## Columna con zócalo, fuste y capitel. `alto` = altura del fuste; con `rota` el borde de arriba queda mellado.
func _columna(l: Lienzo, x: float, alto: float, capitel: bool) -> void:
	var base := _p(x, 0, 0)
	var ejes := Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1.0 / Lienzo.ALTO))
	_bloque(l, _p(x, 0, 2.2), 6.6, 6.6, 2.2, 0.0, "zocalo")
	var anillos: Array = [[4.4, 5.0, 5.0], [5.2, 4.2, 4.2], [alto * 0.5, 4.0, 4.0], [alto, 3.6, 3.6]]
	if capitel:
		anillos.append_array([[alto + 0.6, 4.6, 4.6], [alto + 3.0, 5.6, 5.6]])
	l.torno(base, ejes, anillos, _m["piedra"], "fuste", 10)
	if capitel:
		_bloque(l, _p(x, 0, alto + 4.4), 6.8, 6.8, 1.4, 0.0, "abaco")


## Dovela `k` del arco (0 = pegada a la columna derecha), con su ángulo.
func _dovela(l: Lienzo, k: int, giro: float = 0.0) -> void:
	var a: float = PI * (float(k) + 0.5) / float(DOVELAS)
	var radial := Vector3(cos(a) * 2.7, 0, sin(a) * 2.7 / Lienzo.ALTO)
	var tangente := Vector3(-sin(a) * 3.5, 0, cos(a) * 3.5 / Lienzo.ALTO)
	var c := _p(cos(a) * R_ARCO, 0, Z_ARCO + 4.4 + sin(a) * R_ARCO)
	l.caja(c, Basis(tangente, Vector3(0, 3.6, 0), radial), _m["piedra"], "dovela")


func _hiedra(l: Lienzo, c: Vector3, rx: float, ry: float, rz: float) -> void:
	_el(l, c, rx, ry, rz, "hiedra", "hiedra")


func _liana(l: Lienzo, desde: Vector3, largo: float) -> void:
	l.capsula(desde, desde + _p(0.6, 0.8, -largo), 1.0, 0.6, _m["liana"], "liana")


func _etapa0(l: Lienzo) -> void:
	_columna(l, -X_COLUMNA, 21.0, true)
	_columna(l, X_COLUMNA, 21.0, true)
	for k in DOVELAS:
		_dovela(l, k)
	_bloque(l, _p(-8, 9, 2.0), 4.4, 3.2, 2.0, 20.0)
	_bloque(l, _p(10, 10, 1.6), 3.4, 2.8, 1.6, -15.0)
	_hiedra(l, _p(-17.5, 4.2, 11.0), 2.6, 2.2, 6.4)
	_hiedra(l, _p(-15.0, 4.6, 5.0), 5.0, 3.0, 3.0)
	_hiedra(l, _p(13.0, 4.8, 3.0), 4.4, 2.8, 2.2)
	_hiedra(l, _p(-9.5, 4.0, 33.0), 3.4, 2.2, 3.0)
	_hiedra(l, _p(-12.0, 4.2, 29.0), 2.4, 1.8, 2.4)
	_liana(l, _p(-18, 5.0, 20.0), 8.0)
	_liana(l, _p(-9, 4.4, 30.0), 6.0)
	_liana(l, _p(14, 4.6, 20.0), 6.0)


func _etapa1(l: Lienzo) -> void:
	_columna(l, -X_COLUMNA, 21.0, true)
	_columna(l, X_COLUMNA, 11.0, false)
	for k in range(3, DOVELAS):
		_dovela(l, k)
	# La mitad que cayó: dovelas por el suelo.
	_bloque(l, _p(9, 9, 3.0), 3.5, 3.0, 2.6, 25.0)
	_bloque(l, _p(2, 12, 2.2), 3.5, 2.8, 2.0, -20.0)
	_bloque(l, _p(16, 11, 1.8), 3.0, 2.6, 1.8, 40.0)
	_bloque(l, _p(15, 0, 12.6), 4.2, 4.0, 1.2, 12.0, "rota")
	_hiedra(l, _p(-17.5, 4.4, 12.0), 3.0, 2.4, 8.0)
	_hiedra(l, _p(-14.0, 4.8, 21.0), 4.6, 2.8, 3.0)
	_hiedra(l, _p(-2.0, 4.0, 35.0), 4.0, 2.8, 2.8)
	_hiedra(l, _p(13.0, 5.0, 4.0), 5.0, 3.0, 3.2)
	_hiedra(l, _p(8.0, 9.0, 6.0), 3.8, 2.4, 2.6)
	_liana(l, _p(-17, 5.0, 24.0), 10.0)
	_liana(l, _p(-5, 4.2, 34.0), 7.0)


func _etapa2(l: Lienzo) -> void:
	_columna(l, -X_COLUMNA, 17.0, false)
	_columna(l, X_COLUMNA, 6.0, false)
	_bloque(l, _p(-15, 0, 18.6), 4.0, 3.8, 1.4, -10.0, "rota")
	_bloque(l, _p(0, 8, 2.6), 4.6, 3.4, 2.4, 20.0)
	_bloque(l, _p(8, 11, 2.0), 3.6, 3.0, 2.0, -30.0)
	_bloque(l, _p(-8, 12, 1.8), 3.2, 2.6, 1.8, 15.0)
	_hiedra(l, _p(-18.0, 4.0, 10.0), 2.6, 2.4, 6.4)
	_hiedra(l, _p(-12.4, 4.6, 14.0), 2.4, 2.2, 4.4)
	_hiedra(l, _p(-15.0, 4.6, 5.0), 5.4, 3.4, 3.0)
	_hiedra(l, _p(-2.0, 7.0, 5.0), 6.4, 3.8, 3.4)
	_hiedra(l, _p(14.0, 4.0, 5.0), 6.0, 3.8, 4.4)
	_hiedra(l, _p(8.0, 10.0, 4.0), 4.6, 2.8, 2.8)
	_liana(l, _p(-19, 4.0, 18.0), 11.0)
	_liana(l, _p(-11, 4.6, 16.0), 9.0)


func _etapa3(l: Lienzo) -> void:
	_bloque(l, _p(-15, 0, 2.2), 6.6, 6.6, 2.2, 0.0, "zocalo")
	_bloque(l, _p(15, 0, 2.2), 6.6, 6.6, 2.2, 0.0, "zocalo")
	_columna(l, -X_COLUMNA, 7.0, false)
	_bloque(l, _p(0, 7, 2.6), 5.0, 3.6, 2.4, 20.0)
	_bloque(l, _p(7, 12, 2.0), 3.6, 3.0, 2.0, -30.0)
	_bloque(l, _p(-6, 12, 1.8), 3.2, 2.6, 1.8, 15.0)
	_hiedra(l, _p(-15.0, 3.0, 5.0), 7.2, 5.4, 6.6)
	_hiedra(l, _p(-4.0, 7.0, 5.0), 7.0, 4.4, 4.6)
	_hiedra(l, _p(12.0, 4.0, 4.0), 8.0, 5.4, 6.0)
	_hiedra(l, _p(6.0, 11.0, 3.0), 6.0, 3.4, 3.2)
	_hiedra(l, _p(-8.0, 12.0, 3.0), 5.0, 3.0, 3.0)
	_liana(l, _p(-17, 4.0, 11.0), 8.0)
