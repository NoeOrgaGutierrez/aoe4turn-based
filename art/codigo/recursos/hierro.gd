extends RefCounted
## Veta de hierro (`resource/iron_vein`) con cuatro etapas de vaciado, como las minas: llena, a medias, casi agotada y
## escombro. Roca basáltica oscura de la que asoman láminas angulosas de mineral rojizo oscuro con destellos metálicos.
## 64×64, ancla 32,48.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 64)
const ANCLA := Vector2i(32, 48)
const HOJAS := {
	"resource/iron_vein": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}

## Rocas [x, y, z, medio ancho, medio fondo, medio alto, giro en grados, hasta_etapa]; se dibujan mientras etapa ≤ hasta.
const ROCAS := [
	[0.0, 0.0, 9.0, 13.0, 10.0, 9.0, -25.0, 2], [-12.0, 5.0, 5.0, 8.0, 6.0, 5.0, 20.0, 2], [11.0, 4.0, 5.0, 8.0, 6.0, 5.0, -35.0, 2],
	[-4.0, -6.0, 15.0, 8.0, 7.0, 7.0, 55.0, 0], [6.0, -4.0, 13.0, 7.0, 6.0, 6.0, -15.0, 0],
]
## Pedruscos del escombro (etapa 3): [x, y, z, medio ancho, medio fondo, medio alto, giro].
const ESCOMBRO := [
	[0.0, 3.0, 2.5, 8.0, 6.0, 2.5, -15.0], [-8.0, 4.0, 2.0, 5.0, 4.0, 2.0, 20.0], [8.0, 5.0, 2.0, 5.0, 4.0, 2.0, -30.0],
	[2.0, -1.0, 5.0, 5.0, 4.0, 2.5, 50.0],
]
## Láminas de mineral [x, y, z, medio alto, medio ancho, giro, inclinación, hasta_etapa]: cajas finas y altas que asoman.
const LAMINAS := [
	[-3.0, 8.0, 13.0, 8.0, 2.4, 25.0, 0.0, 0], [8.0, 8.0, 9.0, 6.0, 2.2, -30.0, 0.0, 1], [-11.0, 8.0, 8.0, 5.0, 2.0, 10.0, 0.0, 1],
	[3.0, 10.0, 6.0, 4.5, 2.0, -10.0, 0.0, 0], [-6.0, 2.0, 25.0, 4.5, 2.2, 40.0, 0.0, 0], [8.0, 1.0, 22.0, 4.0, 2.0, -20.0, 0.0, 0],
	[1.0, 6.0, 7.0, 3.5, 1.8, 15.0, 0.0, 2], [-7.0, 6.0, 6.0, 3.0, 1.6, -15.0, 0.0, 2],
]

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	_materiales(l)
	if i >= 3:
		_escombro(l)
	else:
		for r: Array in ROCAS:
			if int(r[7]) >= i:
				_roca(l, r, i)
		_laminas(l, i)
		_destellos(l, i)
	return l


func _materiales(l: Lienzo) -> void:
	_m = {
		"roca": l.material([Color8(30, 26, 34), Color8(64, 58, 68), Color8(104, 94, 100), Color8(150, 134, 134)], false, false,
			Texturas.ruido(0.34, 2.0)),
		"hierro": l.material([Color8(62, 16, 16), Color8(126, 34, 26), Color8(186, 64, 40), Color8(232, 112, 70)], false, false,
			Texturas.ruido(0.22, 1.2)),
		"tierra": l.material([Color8(70, 52, 40), Color8(102, 76, 54), Color8(136, 104, 72)], false, false, Texturas.ruido(0.16)),
	}


static func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z / Lienzo.ALTO)


## Roca facetada: un torno de 6 lados con la base ancha, un hombro y la cima plana, girado según la tabla; casi agotada,
## más pequeña y junta.
func _roca(l: Lienzo, r: Array, etapa: int) -> void:
	var k: float = 1.0 if etapa < 2 else 0.62
	var cerca: float = 1.0 if etapa < 2 else 0.5
	var rx: float = float(r[3]) * k
	var ry: float = float(r[4]) * k
	var alto: float = float(r[5]) * k * 2.0
	var giro := Basis(Vector3(0, 0, 1), deg_to_rad(float(r[6])))
	var base := _p(float(r[0]) * cerca, float(r[1]) * cerca, float(r[2]) * k - alto * 0.5)
	l.torno(base, giro * Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1.0 / Lienzo.ALTO)),
		[[0.0, rx * 0.86, ry * 0.86], [alto * 0.2, rx, ry], [alto * 0.72, rx * 0.84, ry * 0.84], [alto, rx * 0.5, ry * 0.5],
		[alto + 0.4, 0.0, 0.0]], _m["roca"], "roca", 7)


## Láminas de mineral: cristales de cinco caras con la punta chata, inclinados, que sobresalen de la roca.
func _laminas(l: Lienzo, etapa: int) -> void:
	for v: Array in LAMINAS:
		if int(v[7]) < etapa:
			continue
		var k: float = 1.0 if etapa < 2 else 0.8
		var giro := Basis(Vector3(0, 0, 1), deg_to_rad(float(v[5])))
		var alto: float = float(v[3]) * k * 2.0
		var ancho: float = float(v[4]) * k * 1.25
		l.torno(_p(v[0], v[1], float(v[2]) - alto * 0.5), giro * Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1.0 / Lienzo.ALTO)),
			[[0.0, ancho, ancho], [alto * 0.6, ancho, ancho * 0.9], [alto * 0.9, ancho * 0.55, ancho * 0.5], [alto, 0.0, 0.0]],
			_m["hierro"], "hierro", 5)


## Destellos metálicos: un píxel claro en la cresta de cada lámina visible.
func _destellos(l: Lienzo, etapa: int) -> void:
	for v: Array in LAMINAS:
		if int(v[7]) < etapa:
			continue
		var k: float = 1.0 if etapa < 2 else 0.8
		l.marca(_p(float(v[0]) - 1.0, float(v[1]) + float(v[4]) * 0.6, float(v[2]) + float(v[3]) * k * 0.7),
			Color8(255, 214, 178))
		l.marca(_p(float(v[0]) + 1.0, float(v[1]) + float(v[4]) * 0.6, float(v[2]) + float(v[3]) * k * 0.2),
			Color8(255, 238, 214))


## Etapa 3: un montón bajo de pedruscos con unos trozos de mineral.
func _escombro(l: Lienzo) -> void:
	l.elipsoide(_p(0, 4, 0.5), Basis(Vector3(17, 0, 0), Vector3(0, 9, 0), Vector3(0, 0, 1.0)), _m["tierra"], "suelo")
	for r: Array in ESCOMBRO:
		var giro := Basis(Vector3(0, 0, 1), deg_to_rad(float(r[6])))
		l.elipsoide(_p(r[0], r[1], r[2]), giro * Basis(Vector3(r[3], 0, 0), Vector3(0, r[4], 0),
			Vector3(0, 0, float(r[5]) / Lienzo.ALTO)), _m["roca"], "roca")
	l.caja(_p(3.0, 8.0, 3.0), Basis(Vector3(0, 0, 1), deg_to_rad(20.0)) * Basis(Vector3(3.2, 0, 0), Vector3(0, 2.6, 0),
		Vector3(0, 0, 2.6 / Lienzo.ALTO)), _m["hierro"], "hierro")
	l.caja(_p(-6.0, 8.0, 2.0), Basis(Vector3(0, 0, 1), deg_to_rad(-25.0)) * Basis(Vector3(2.4, 0, 0), Vector3(0, 2.0, 0),
		Vector3(0, 0, 2.0 / Lienzo.ALTO)), _m["hierro"], "hierro")
	l.marca(_p(3.0, 9.0, 5.0), Color8(255, 214, 178))
