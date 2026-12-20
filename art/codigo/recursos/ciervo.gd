extends RefCounted
## Ciervo cazable (`resource/deer`): cuatro etapas de caza, como el resto de recursos (full → depleted): 0 = entero y de pie
## con la cornamenta alta, 1 = herido (cabeza baja, una pata recogida, sangre y una flecha clavada), 2 = carcasa (caído de
## costado con el costillar a la vista) y 3 = restos (cráneo con cornamenta, costillas y huesos). Mira al sureste.
## Pelaje pardo canela, vientre y cola claros, cornamenta ramificada. 64×64, ancla 32,48.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 64)
const ANCLA := Vector2i(32, 48)
const HOJAS := {
	"resource/deer": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	_materiales(l)
	l.elipsoide(_p(0, 4, 0.5), Basis(Vector3(18, 0, 0), Vector3(0, 8, 0), Vector3(0, 0, 1.0)), _m["tierra"], "suelo")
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
		"pelo": l.material([Color8(58, 34, 22), Color8(116, 70, 38), Color8(170, 112, 60), Color8(214, 158, 94)], false, false,
			Texturas.ruido(0.34, 1.3)),
		"claro": l.material([Color8(120, 92, 62), Color8(176, 146, 104), Color8(224, 204, 164), Color8(250, 240, 214)]),
		"pezuna": l.material([Color8(26, 20, 20), Color8(52, 42, 38), Color8(86, 72, 62)]),
		"cuerno": l.material([Color8(70, 52, 36), Color8(130, 104, 70), Color8(184, 158, 112), Color8(230, 212, 166)]),
		"hueso": l.material([Color8(112, 98, 76), Color8(170, 154, 122), Color8(218, 206, 174), Color8(248, 240, 212)]),
		"hueco": l.material([Color8(30, 18, 22), Color8(58, 28, 32), Color8(90, 40, 44)]),
		"sangre": l.material([Color8(86, 12, 20), Color8(140, 22, 30), Color8(192, 42, 46)]),
		"madera": l.material([Color8(70, 46, 28), Color8(116, 80, 48), Color8(164, 120, 72)]),
		"plumas": l.material([Color8(120, 116, 106), Color8(188, 182, 168), Color8(236, 232, 220)]),
		"tierra": l.material([Color8(76, 56, 36), Color8(108, 82, 52), Color8(140, 108, 68)], false, false, Texturas.ruido(0.16)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


func _el(l: Lienzo, c: Vector3, rx: float, ry: float, rz: float, mat: String, grupo: String, giro: float = 0.0) -> void:
	l.elipsoide(c, Basis(Vector3(0, 0, 1), deg_to_rad(giro)) * Basis(Vector3(rx, 0, 0), Vector3(0, ry, 0),
		Vector3(0, 0, rz / Lienzo.ALTO)), _m[mat], grupo)


func _cap(l: Lienzo, a: Vector3, b: Vector3, ra: float, rb: float, mat: String, grupo: String) -> void:
	l.capsula(a, b, ra, rb, _m[mat], grupo)


## Cornamenta de una cabeza en `c`: dos astas que suben hacia atrás con tres púas; la lejana va algo más atrás para que no
## se tapen. `s` = lado (1 cerca de la cámara).
func _cornamenta(l: Lienzo, c: Vector3, s: float, alto: float) -> void:
	var dx: float = 0.0 if s > 0.0 else -2.2
	var base := c + Vector3(-0.5 + dx, 1.0 * s, 1.5 / Lienzo.ALTO)
	var a := base + Vector3(-2.0, 2.2 * s, alto * 0.55 / Lienzo.ALTO)
	var b := base + Vector3(-4.6, 4.2 * s, alto / Lienzo.ALTO)
	_cap(l, base, a, 1.15, 1.0, "cuerno", "asta")
	_cap(l, a, b, 1.0, 0.7, "cuerno", "asta")
	_cap(l, base + Vector3(0.0, 0.4 * s, 1.8 / Lienzo.ALTO), base + Vector3(4.0, 1.0 * s, 4.6 / Lienzo.ALTO), 0.9, 0.5, "cuerno", "puas")
	_cap(l, a, a + Vector3(4.4, 0.8 * s, 3.4 / Lienzo.ALTO), 0.9, 0.5, "cuerno", "puas")
	_cap(l, b, b + Vector3(3.6, 0.4 * s, 2.0 / Lienzo.ALTO), 0.8, 0.45, "cuerno", "puas")


## De pie (herido = 0 o 1). El herido baja la cabeza, recoge una pata y lleva sangre y una flecha clavada.
func _entero(l: Lienzo, herido: float) -> void:
	var cuerpo: float = 15.0 - 1.2 * herido
	# Patas traseras con corvejón (la rodilla hacia atrás) y delanteras rectas.
	for y: float in [-2.6, 2.8]:
		_cap(l, _p(-7.5, y, cuerpo - 3.0), _p(-9.5, y, 8.0), 2.3, 1.5, "pelo", "pata")
		_cap(l, _p(-9.5, y, 8.0), _p(-7.5, y, 1.2), 1.5, 1.2, "pelo", "pata")
		_el(l, _p(-7.5, y, 1.0), 1.7, 1.5, 1.2, "pezuna", "pezuna")
	_cap(l, _p(6.5, -2.6, 0), _p(6.5, -2.6, cuerpo - 3.0), 1.3, 1.9, "pelo", "pata")
	_el(l, _p(6.5, -2.6, 1.0), 1.7, 1.5, 1.2, "pezuna", "pezuna")
	if herido > 0.0:
		_cap(l, _p(6.5, 2.8, cuerpo - 3.0), _p(9.0, 3.6, 8.0), 1.9, 1.5, "pelo", "pata")
		_cap(l, _p(9.0, 3.6, 8.0), _p(7.0, 3.2, 4.0), 1.5, 1.2, "pelo", "pata")
		_el(l, _p(7.0, 3.2, 3.6), 1.7, 1.5, 1.2, "pezuna", "pezuna")
	else:
		_cap(l, _p(6.5, 2.8, 0), _p(6.5, 2.8, cuerpo - 3.0), 1.4, 1.9, "pelo", "pata")
		_el(l, _p(6.5, 2.8, 1.0), 1.7, 1.5, 1.2, "pezuna", "pezuna")
	_el(l, _p(-1, 0, cuerpo), 10.5, 5.0, 5.6, "pelo", "cuerpo")
	_el(l, _p(-8, 0, cuerpo + 0.5), 5.0, 4.6, 5.2, "pelo", "cuerpo")
	_el(l, _p(6, 0, cuerpo + 1.0), 5.2, 4.4, 5.6, "pelo", "cuerpo")
	_el(l, _p(-1, 2.6, cuerpo - 3.6), 6.0, 2.0, 1.6, "claro", "vientre")
	# Cola clara y cuello.
	_el(l, _p(-13, 0, cuerpo + 2.0), 1.8, 1.6, 2.6, "claro", "cola")
	var h: float = 7.0 * herido
	_cap(l, _p(8.0, 0, cuerpo + 3.0), _p(13.0, 0, cuerpo + 11.0 - h), 3.6, 2.5, "pelo", "cuello")
	var cabeza := _p(15.5, 0, cuerpo + 12.5 - h)
	_el(l, cabeza, 3.8, 2.5, 2.5, "pelo", "cabeza")
	_el(l, cabeza + _p(3.6, 0, -0.8), 2.4, 1.7, 1.6, "claro", "hocico")
	_el(l, cabeza + _p(5.6, 0, -0.4), 0.9, 1.0, 0.9, "pezuna", "nariz")
	_el(l, cabeza + _p(-1.6, 2.4, 1.8), 0.9, 1.1, 2.0, "pelo", "oreja")
	l.marca(cabeza + _p(1.8, 2.2, 0.8), Color8(14, 10, 10))
	if herido == 0.0:
		_cornamenta(l, cabeza, 1.0, 10.0)
		_cornamenta(l, cabeza, -1.0, 10.0)
	else:
		_cornamenta(l, cabeza, 1.0, 6.0)
		_cornamenta(l, cabeza, -1.0, 6.0)
		_el(l, _p(1, 5.0, cuerpo + 1.5), 2.8, 0.8, 3.0, "sangre", "sangre")
		_cap(l, _p(0.5, 5.2, cuerpo - 0.5), _p(0.8, 5.4, cuerpo - 6.0), 1.0, 0.6, "sangre", "sangre")
		_el(l, _p(6.0, 3.6, 0.6), 3.4, 1.8, 0.7, "sangre", "sangre")
		_cap(l, _p(1, 5.0, cuerpo + 1.5), _p(-6, 11.0, cuerpo + 15.0), 0.9, 0.9, "madera", "flecha")
		_el(l, _p(-5.4, 10.4, cuerpo + 13.8), 1.6, 1.0, 2.6, "plumas", "plumas")


## Caído de costado hacia la cámara: costillar a la vista sobre un hueco oscuro.
func _carcasa(l: Lienzo) -> void:
	_el(l, _p(-1, 0, 6.5), 10.5, 5.2, 5.0, "pelo", "cuerpo")
	_el(l, _p(-8, 0, 6.5), 5.0, 4.6, 4.6, "pelo", "cuerpo")
	_el(l, _p(6, 0, 7.0), 5.0, 4.4, 4.8, "pelo", "cuerpo")
	_el(l, _p(-1, 5.0, 6.0), 8.4, 1.6, 3.4, "hueco", "hueco")
	for k in 4:
		var x: float = -5.0 + k * 3.4
		_cap(l, _p(x, 6.4, 9.0), _p(x + 0.8, 6.8, 3.2), 0.8, 0.7, "hueso", "costilla")
	_cap(l, _p(-7, 6, 4), _p(-10, 12, 2.2), 1.6, 1.2, "pelo", "pata")
	_cap(l, _p(6, 6, 4), _p(9, 12, 2.2), 1.6, 1.2, "pelo", "pata")
	_cap(l, _p(-5, -4, 4), _p(-8, -8, 2.0), 1.5, 1.2, "pelo", "pata")
	_el(l, _p(-13, 0, 7.0), 1.8, 1.6, 2.4, "claro", "cola")
	_cap(l, _p(10, 0, 7.5), _p(15, 2, 3.0), 3.2, 2.2, "pelo", "cuello")
	var cabeza := _p(17.5, 3, 3.4)
	_el(l, cabeza, 3.8, 2.5, 2.5, "pelo", "cabeza")
	_el(l, cabeza + _p(3.4, 0, -0.4), 2.3, 1.6, 1.5, "claro", "hocico")
	_cornamenta(l, cabeza, 1.0, 6.0)
	_cornamenta(l, cabeza, -1.0, 6.0)
	_el(l, _p(2, 10.0, 0.8), 6.0, 2.4, 0.8, "sangre", "sangre")


## Restos: cráneo con cornamenta, costillar, columna y huesos sueltos.
func _restos(l: Lienzo) -> void:
	var cr := _p(8, 3, 3.6)
	_el(l, cr, 4.6, 3.2, 3.2, "hueso", "craneo")
	_el(l, cr + _p(4.2, 0, -0.7), 3.0, 2.0, 1.8, "hueso", "craneo")
	_el(l, cr + _p(0.8, 2.8, 0.8), 1.0, 1.0, 1.2, "hueco", "orbita")
	_cornamenta(l, cr, 1.0, 9.0)
	_cornamenta(l, cr, -1.0, 9.0)
	for k in 4:
		var x: float = -11.0 + k * 3.0
		_cap(l, _p(x, -2, 0.6), _p(x + 0.4, -3.4, 5.6 - absf(k - 1.5) * 0.9), 0.8, 0.65, "hueso", "costilla")
		_cap(l, _p(x + 0.4, -3.4, 5.6 - absf(k - 1.5) * 0.9), _p(x + 2.0, 1.0, 3.6), 0.65, 0.65, "hueso", "costilla")
	_cap(l, _p(-13, 0, 1.0), _p(-1, 0.5, 1.6), 1.2, 1.2, "hueso", "columna")
	_cap(l, _p(-9, 8, 0.9), _p(-3, 9, 0.9), 1.0, 1.0, "hueso", "hueso")
	_cap(l, _p(11, -5, 0.9), _p(16, -3, 0.9), 0.9, 0.9, "hueso", "hueso")
