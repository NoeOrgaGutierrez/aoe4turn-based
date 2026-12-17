extends "res://art/codigo/lib/unidad.gd"
## Saqueador (#220, parte 5): bandido neutral. Capucha parda con pañuelo rojo, túnica de tela rojiza oscura (color fijo,
## no de equipo: es de nadie), cinto con hebilla, calzas y botas, y un hacha de mano. Mismo esqueleto y animaciones que el
## lancero (quieto, andando, golpe y caída) para que se lea como "soldado enemigo" y no como un aldeano rojo.

const PIEZAS := {"capucha": 10, "cara": 5, "tunica": 20, "manga": 6, "calza": 10, "cinto": 4, "mango": 5, "hoja": 6}
const HOJAS := {
	"unit/raider_idle": {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": PIEZAS},
	"unit/raider_walk": {"fotogramas": 6, "fps": 10.0, "bucle": true, "piezas": PIEZAS},
	# Estocada (#220, parte 4): se ve entera una vez por golpe. Muerte: cae hacia atrás y queda tumbado; cae del todo
	# y no tiene piezas mínimas (al tumbarse la cara y la sobreveste miran al cielo y la altura cambia mucho).
	"unit/raider_attack": {"fotogramas": 4, "fps": 8.0, "bucle": false, "piezas": PIEZAS, "vaiven": 10},
	"unit/raider_die": {"fotogramas": 5, "fps": 8.0, "bucle": false, "vaiven": 60},
}
## Estocada: por fotograma [ángulo y codo de la mano de atrás, ángulo y codo de la de delante, inclinación del tronco,
## cuánto se adelanta la lanza (px)]. La de atrás sostiene el cabo; la de delante guía el asta.
const ESTOCADA := [
	[0.80, 1.20, 1.10, 0.70, -0.10, -9.0],
	[1.20, 0.60, 1.30, 0.25, 0.22, -5.0],
	[1.30, 0.30, 1.42, 0.10, 0.30, -3.0],
	[1.00, 0.90, 1.20, 0.50, 0.10, -6.0],
]
## Caída: ángulo del cuerpo (0 de pie, 1,5 tumbado).
const CAIDA := [0.0, 0.40, 0.90, 1.35, 1.52]
## Dibujos para la interfaz: icono del indicador de producción (con color de equipo), icono del botón y retrato. Estos
## dos con la sobreveste azul fija porque la interfaz no tiñe. Miran de frente.
const VISTAS := {
	"icon/raider": {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": false},
	"ui/raider": {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": false},
	"ui/portrait_raider": {"tamano": Vector2i(48, 48), "ancla": Vector2(24, 82), "escala": 2.0, "equipo": false,
		"busto": true},
}
const ROJO := [Color8(70, 20, 22), Color8(122, 36, 34), Color8(176, 66, 52)]
var _fijo := false
var _busto := false
var _dir_lanza := ARRIBA
var _largo := 16.0 # largo del asta: más corta en los iconos para que quepan en su casilla


func hojas() -> Dictionary:
	var r: Dictionary = HOJAS.duplicate()
	for clave: String in VISTAS:
		r[clave] = {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": VISTAS[clave]["tamano"],
			"ancla": Vector2i(VISTAS[clave]["tamano"] / 2)}
	return r


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	if VISTAS.has(clave):
		return _vista(clave)
	orientar(d)
	var l := Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = 0.9
	if clave.ends_with("attack"):
		return _estocada(l, i)
	if clave.ends_with("die"):
		return _caer(l, i)
	var anda: bool = clave.ends_with("walk")
	var fase: float = float(i) / HOJAS[clave]["fotogramas"]
	var e: Dictionary = andar(fase, 0.46) if anda else reposo(float(i))
	# La lanza va en la mano más alejada de la cabeza en pantalla (con la pose en reposo, para no cambiar de mano).
	var ref: Dictionary = reposo(0.0)
	var lado: int = 1
	if absf(brazo(ref, 1, 0.5, 0.75, 0.55)[2].x - ref["cabeza"].x) < 6.0:
		lado = -1
	var ang: float = 0.50 - (sin(TAU * fase) * 0.18 if anda else 0.0)
	e["brazo"][lado] = brazo(e, lado, ang, 0.75, 0.55)
	_vestir(l, e, fase if anda else 0.0, lado)
	return l


## Mano que lleva la lanza: la más alejada de la cabeza en pantalla (con la pose en reposo, para no cambiar de mano).
func _lado_lanza() -> int:
	var ref: Dictionary = reposo(0.0)
	return -1 if absf(brazo(ref, 1, 0.5, 0.75, 0.55)[2].x - ref["cabeza"].x) < 6.0 else 1


func _estocada(l: Lienzo, i: int) -> Lienzo:
	var f: Array = ESTOCADA[i]
	var lado: int = _lado_lanza()
	# Postura de combate: pierna de delante flexionada y la de atrás estirada, firmes en todos los fotogramas.
	var base := {
		1: {"muslo": 0.55 * lado, "rodilla": 0.55 if lado == 1 else 0.10, "brazo": 0.0, "codo": 0.0},
		-1: {"muslo": -0.45 * lado, "rodilla": 0.10 if lado == 1 else 0.55, "brazo": 0.0, "codo": 0.0},
	}
	var e: Dictionary = _montar(base, f[4], 0.0)
	e["brazo"][lado] = brazo(e, lado, f[0], f[1], 0.10)
	e["brazo"][-lado] = brazo(e, -lado, f[2], f[3], 0.30)
	_largo = 16.0
	_dir_lanza = (frente * cos(0.05) + ARRIBA * sin(0.05)).normalized()
	_vestir(l, e, 0.0, lado, f[5])
	_dir_lanza = ARRIBA
	_largo = 16.0
	return l


func _caer(l: Lienzo, i: int) -> Lienzo:
	var a: float = CAIDA[i]
	var lado: int = _lado_lanza()
	# Cae hacia atrás: gira todo el cuerpo alrededor de los pies; las rodillas ceden y los brazos se sueltan.
	var rot := Basis(diestra, a)
	if (rot * ARRIBA).dot(frente) > 0.0:
		rot = Basis(diestra, -a)
	var k: float = minf(a / 0.9, 1.0)
	var base := {
		1: {"muslo": 0.04 + 0.35 * k, "rodilla": 0.04 + 0.7 * k, "brazo": 0.05 + 0.5 * k, "codo": 0.25 + 0.2 * k},
		-1: {"muslo": -0.04 + 0.1 * k, "rodilla": 0.02 + 0.5 * k, "brazo": -0.02 + 0.3 * k, "codo": 0.25 + 0.3 * k},
	}
	var e: Dictionary = _girar(_montar(base, 0.02 - 0.1 * k, 0.0), rot, ARRIBA * (4.0 * sin(a)) + frente * (18.0 * sin(a)))
	# La lanza se suelta y cae con él, hasta quedar en el suelo junto al cuerpo.
	_dir_lanza = rot * ARRIBA
	_largo = 14.0
	_vestir(l, e, 0.0, lado, 0.0, a > 0.0)
	_dir_lanza = ARRIBA
	_largo = 16.0
	return l


## Gira el esqueleto con `rot` (alrededor de los pies) y lo sube `sube`; `columna` es una dirección y solo gira.
func _girar(v: Variant, rot: Basis, sube: Vector3, clave: String = "") -> Variant:
	if v is Vector3:
		return rot * (v as Vector3) if clave == "columna" else rot * (v as Vector3) + sube
	if v is Array:
		var r: Array = []
		for x: Variant in v:
			r.append(_girar(x, rot, sube, clave))
		return r
	var d := {}
	for k: Variant in v:
		d[k] = _girar(v[k], rot, sube, String(k) if k is String else clave)
	return d


func _vista(clave: String) -> Lienzo:
	var v: Dictionary = VISTAS[clave]
	orientar(7)
	var t: Vector2i = v["tamano"]
	var l := Lienzo.new(t.x, t.y, v["ancla"])
	l.escala = 0.9 * float(v["escala"])
	_fijo = not v["equipo"]
	_busto = v.get("busto", false)
	_largo = 14.0
	_vestir(l, reposo(0.0), 0.0, 1)
	_fijo = false
	_busto = false
	_largo = 16.0
	return l


func _vestir(l: Lienzo, e: Dictionary, fase: float, lado_lanza: int, adelanto: float = 0.0, suelta: bool = false) -> void:
	var equipo: int = l.material(ROJO)
	var cuero: int = l.material([Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45)])
	var calza: int = l.material([Color8(40, 31, 29), Color8(62, 48, 42), Color8(86, 68, 56)])
	var piel: int = l.material([Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)])
	var hierro: int = l.material([Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)])
	var madera: int = l.material([Color8(96, 62, 32), Color8(150, 102, 56), Color8(192, 142, 84)], false, true)
	var arriba: Vector3 = e["columna"]
	var cadera: Vector3 = e["cadera"]
	var cuello: Vector3 = e["cuello"]
	var tronco := Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)

	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		var g: String = "pierna%d" % lado
		l.capsula(p[0], p[1], 2.7, 2.1, calza, "calza")
		l.capsula(p[1], p[2], 2.0, 1.6, calza, "calza")
		l.capsula(p[2], p[3], 1.8, 1.5, cuero, g)
		var b: Array = e["brazo"][lado]
		g = "brazo%d" % lado
		l.capsula(b[0], b[1], 2.2, 1.8, cuero, "manga")
		l.capsula(b[1], b[2], 1.7, 1.4, cuero, "manga")
		l.capsula(b[2], b[2], 1.5, 1.5, piel, g)

	# Cota de cuero bajo la sobreveste, que llega a medio muslo, y cinturón.
	l.torno(cadera - arriba * 3.6, tronco, [[0.0, 5.6, 4.6], [3.6, 5.2, 4.1]], cuero, "cinto")
	l.torno(cadera - arriba * 0.6, tronco, [[0.0, 5.2, 4.1], [7.0, 4.8, 3.6], [11.6, 5.2, 3.5], [17.4, 4.8, 3.1]],
		equipo, "tunica")
	l.torno(cadera + arriba * 0.9, tronco, [[0.0, 5.3, 4.2], [1.4, 5.2, 4.1]], cuero, "cinto")
	# Hombros de cuero remendado.
	for lado: int in [1, -1]:
		l.elipsoide(e["brazo"][lado][0] + arriba * 0.4, ejes(2.9, 2.9, 2.2), cuero, "manga")

	# Cabeza: capucha parda con pañuelo rojo; la cara asoma por delante.
	var c: Vector3 = e["cabeza"]
	if _busto:
		c += ARRIBA * 2.4 + frente * 0.8
	l.elipsoide(c + frente * 1.7 - ARRIBA * 1.2, ejes(2.9, 2.7, 3.0), piel, "cara")
	l.elipsoide(c - frente * 0.5 + ARRIBA * 2.6, ejes(4.0, 4.0, 3.0), cuero, "capucha")
	l.capsula(c - frente * 3.0 + ARRIBA * 4.8, c + frente * 2.2 + ARRIBA * 5.8, 1.3, 1.3, equipo, "capucha")
	if frente.y > 0.1:
		var ojo: Vector3 = c + frente * (3.4 if _busto else 4.2) + ARRIBA * (-1.2 if _busto else -1.2)
		for lado: int in [1, -1]:
			l.marca(ojo + diestra * 1.7 * lado, Color8(40, 31, 29))

	# Hacha: mango recto sostenido en la mano, con hoja de hierro.
	if _busto:
		return
	var mano: Vector3 = e["brazo"][lado_lanza][2]
	var pie: Vector3
	if _dir_lanza == ARRIBA:
		pie = Vector3(mano.x, mano.y, mano.z - 8.0) # el hacha cuelga de la mano, no es un bastón
	elif suelta:
		pie = Vector3(mano.x, mano.y, 1.2) - Vector3(_dir_lanza.x, _dir_lanza.y, 0.0) * 12.0 # caída: arranca a ras de suelo bajo la mano
	else:
		pie = mano - _dir_lanza * 6.0 + _dir_lanza * adelanto # estocada: el cabo queda tras la mano de atrás
	l.capsula(pie, pie + _dir_lanza * _largo, 1.05, 1.05, madera, "mango")
	# Hoja del hacha: cuña de hierro que sobresale hacia delante del extremo del mango.
	var tope: Vector3 = pie + _dir_lanza * (_largo - 2.0)
	l.elipsoide(tope + frente * 1.5, ejes(3.6, 2.2, 4.2), hierro, "hoja")
