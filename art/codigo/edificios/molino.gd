extends RefCounted
## Molino de viento de 3×3 casillas: torre de yeso sobre zócalo de sillería con puerta y ventana, gorro de paja cónico,
## cuatro aspas con vela, sacos, barriles, gavillas de trigo y una muela. Mismos helpers y nivel de detalle que la casa.
## `building/mill` son las cuatro fases de obra: solar, zócalo de piedra y andamio, torre con el armazón del gorro y terminado.
## `building/mill_anim` hace girar las aspas. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 240)
const ANCLA := Vector2i(96, 192)
## El dibujo está medido para 2×2 casillas; así llena las 3×3.
const ESCALA := 1.45
## La cabaña de caza (2×2) usa el mismo dibujo a su tamaño mientras no haya uno de su civilización.
const TAMANO_CABANA := Vector2i(128, 160)
const ANCLA_CABANA := Vector2i(64, 128)
const HOJAS := {
	"building/mill": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/mill_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/hunting_lodge": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO_CABANA, "ancla": ANCLA_CABANA},
	"building/hunting_lodge_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO_CABANA,
		"ancla": ANCLA_CABANA},
	"ui/mill": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_mill": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const R_BASE := 30.0
const R_TORRE := 26.0
const R_TOPE := 20.0
const Z_ZOCALO := 14.0
const Z_TOPE := 62.0
const Z_ALERO := 64.0
const Z_CUMBRE := 94.0
const R_ALERO := 25.0
const HUB := Vector3(0.0, 36.0, 0.0) # y del eje; la z se pone en píxeles de pantalla
const Z_HUB := 66.0
const LARGO_ASPA := 33.0

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/mill":
			var l := _lienzo()
			_molino(l, i, 0.0, true)
			return l
		"building/mill_anim":
			var l := _lienzo()
			_molino(l, 3, i / 3.0, true)
			return l
		"building/hunting_lodge":
			var l := Lienzo.new(TAMANO_CABANA.x, TAMANO_CABANA.y, Vector2(ANCLA_CABANA))
			_molino(l, i, 0.0, true)
			return l
		"building/hunting_lodge_anim":
			var l := Lienzo.new(TAMANO_CABANA.x, TAMANO_CABANA.y, Vector2(ANCLA_CABANA))
			_molino(l, 3, i / 3.0, true)
			return l
		"ui/mill":
			var l := Lienzo.new(24, 24, Vector2(12, 18))
			l.escala = 0.14
			_molino(l, 3, 0.0, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 34))
			l.escala = 0.30
			_molino(l, 3, 0.0, false)
			return l


func _lienzo() -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	l.escala = ESCALA
	return l


## Altura en píxeles de pantalla a unidades del mundo (las del torno).
static func _w(z: float) -> float:
	return z / Lienzo.ALTO


func _materiales(l: Lienzo) -> void:
	_m = {
		"tierra": l.material([Color8(88, 60, 36), Color8(122, 88, 52), Color8(156, 116, 70)], false, false, Texturas.ruido(0.16)),
		"piedra": l.material([Color8(70, 66, 66), Color8(114, 110, 106), Color8(166, 162, 152)], false, false,
			Texturas.silleria(8.0, 5.0)),
		"yeso": l.material([Color8(130, 106, 80), Color8(180, 154, 116), Color8(216, 192, 150), Color8(236, 218, 178)],
			false, false, Texturas.ruido(0.07)),
		"tabla": l.material([Color8(92, 60, 36), Color8(130, 88, 52), Color8(176, 128, 76), Color8(206, 158, 98)],
			false, false, Texturas.tablas(3.0)),
		"viga": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)]),
		"paja": l.material([Color8(120, 84, 34), Color8(170, 126, 52), Color8(210, 166, 76), Color8(236, 204, 112)],
			false, false, Texturas.paja(2.0, 6.0)),
		"vela": l.material([Color8(150, 124, 88), Color8(190, 164, 118), Color8(218, 196, 150), Color8(236, 220, 182)]),
		"saco": l.material([Color8(130, 106, 80), Color8(180, 154, 116), Color8(216, 192, 150)], false, false,
			Texturas.ruido(0.10, 1.5)),
		"vano": l.material([Color8(32, 24, 28), Color8(54, 42, 44)]),
		"hierro": l.material([Color8(60, 62, 70), Color8(110, 114, 124), Color8(176, 180, 190)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3 (solar, zócalo y andamio, torre con armazón, terminado); `t` (0..1) gira las aspas en la animación.
func _molino(l: Lienzo, fase: int, t: float, con_bandera: bool) -> void:
	_materiales(l)
	match fase:
		0:
			_solar(l)
		1:
			_zocalo(l)
		2:
			_torre_obra(l)
		_:
			_terminado(l, t)
	if con_bandera:
		Edificio.estandarte(l, -0.84, 0.84, 2.0, 54.0 if fase >= 2 else 40.0, _m["viga_lisa"], _m["equipo"], 0.30)


func _solar(l: Lienzo) -> void:
	# Estacas en un círculo, sillares sueltos, troncos y sacos de cal.
	for e: Array in [[-0.50, -0.50], [0.50, -0.50], [-0.50, 0.50], [0.50, 0.50]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0], e[1], 18.0), 1.3, 1.3, _m["viga_lisa"], "estaca")
	l.torno(Lienzo.casilla(0, 0, 2.0), Basis.IDENTITY, [[0.0, 24.0, 24.0], [_w(1.5), 24.0, 24.0]], _m["piedra"], "marca")
	for e: Array in [[-0.34, 0.10], [0.36, 0.34], [0.06, -0.38]]:
		Edificio.caja(l, e[0] - 0.12, e[0] + 0.12, e[1] - 0.10, e[1] + 0.10, 2.0, 7.0, _m["piedra"], "sillar")
	Edificio.caja(l, -0.12, 0.12, 0.20, 0.44, 2.0, 12.0, _m["piedra"], "sillar")
	Edificio.troncos(l, -0.60, 0.00, 0.80, _m["viga_lisa"], 3)
	_sacos(l, [[0.52, -0.10], [0.62, 0.06]])
	Edificio.matas(l, [[-0.78, 0.82, 3.0], [-0.64, 0.86, 2.2], [0.82, -0.64, 3.0]], _m["mata"])


func _zocalo(l: Lienzo) -> void:
	# Anillo de sillería a media altura con el hueco abierto, andamio de postes y los sillares que faltan.
	_muro_zocalo(l, 22.0)
	for k in 6:
		var a: float = TAU * k / 6.0 + 0.3
		var p := Lienzo.casilla(0.0, 0.0, 0.0)
		var px: float = p.x + cos(a) * (R_BASE + 6.0)
		var py: float = p.y + sin(a) * (R_BASE + 6.0)
		l.capsula(Vector3(px, py, 0.0), Vector3(px, py, _w(40.0)), 1.3, 1.3, _m["viga_lisa"], "andamio")
	Edificio.caja(l, -0.12, 0.12, 0.50, 0.70, 2.0, 12.0, _m["piedra"], "sillar")
	Edificio.caja(l, 0.30, 0.54, 0.40, 0.58, 2.0, 7.0, _m["piedra"], "sillar")
	Edificio.troncos(l, -0.62, -0.02, 0.84, _m["viga_lisa"], 3)
	_sacos(l, [[0.60, -0.14]])
	Edificio.matas(l, [[-0.78, 0.84, 2.8], [0.86, -0.60, 3.0]], _m["mata"])


func _torre_obra(l: Lienzo) -> void:
	# Torre de yeso levantada, puerta abierta y el armazón del gorro (cabrios) todavía sin paja ni aspas.
	_cuerpo(l, Z_TOPE)
	_puerta(l)
	_ventana(l)
	_armazon_gorro(l)
	Edificio.troncos(l, -0.62, -0.02, 0.84, _m["viga_lisa"], 3)
	_sacos(l, [[0.64, 0.26]])
	Edificio.matas(l, [[-0.78, 0.84, 2.8], [0.86, -0.60, 3.0]], _m["mata"])


func _terminado(l: Lienzo, t: float) -> void:
	_cuerpo(l, Z_TOPE)
	_puerta(l)
	_ventana(l)
	_gorro(l)
	_aspas(l, t)
	# Muela apoyada, sacos, barriles, trigo y un pequeño montón de grano.
	l.torno(Lienzo.casilla(-0.50, 0.64, 2.0), Basis.IDENTITY, [[0.0, 9.0, 9.0], [_w(5.0), 9.0, 9.0]], _m["piedra"], "muela")
	l.torno(Lienzo.casilla(-0.50, 0.64, 7.0), Basis.IDENTITY, [[0.0, 2.0, 2.0], [_w(1.0), 2.0, 2.0]], _m["vano"], "muela")
	_sacos(l, [[0.62, 0.22], [0.74, 0.36], [0.62, 0.46]])
	Edificio.barril(l, 0.86, 0.04, _m["viga"], _m["vano"])
	Edificio.barril(l, 0.80, -0.14, _m["viga"], _m["vano"])
	_gavillas(l, [[-0.78, 0.40], [-0.76, 0.54], [-0.80, 0.26]])
	Edificio.matas(l, [[-0.82, 0.88, 3.4], [-0.72, 0.92, 2.4], [0.88, -0.52, 3.4], [0.90, -0.34, 2.4]], _m["mata"])


## Anillo bajo de sillería con el interior oscuro; `alto` en píxeles.
func _muro_zocalo(l: Lienzo, alto: float) -> void:
	var c := Lienzo.casilla(0, 0, 0.0)
	l.torno(c, Basis.IDENTITY, [[0.0, R_BASE, R_BASE], [_w(alto), R_BASE - 2.0, R_BASE - 2.0]], _m["piedra"], "zocalo")
	l.torno(c, Basis.IDENTITY, [[_w(alto), R_BASE - 2.0, R_BASE - 2.0], [_w(alto), R_BASE - 7.0, R_BASE - 7.0]],
		_m["piedra"], "zocalo")
	l.torno(c, Basis.IDENTITY, [[_w(alto - 3.0), R_BASE - 7.0, R_BASE - 7.0], [_w(alto - 3.0), 2.0, 2.0]], _m["tierra"], "interior")


## Zócalo de sillería y torre de yeso que se afina hasta `alto` píxeles.
func _cuerpo(l: Lienzo, alto: float) -> void:
	var c := Lienzo.casilla(0, 0, 0.0)
	l.torno(c, Basis.IDENTITY, [[0.0, R_BASE, R_BASE], [_w(Z_ZOCALO), R_BASE - 1.0, R_BASE - 1.0]], _m["piedra"], "zocalo")
	l.torno(c, Basis.IDENTITY, [[_w(Z_ZOCALO), R_BASE - 1.0, R_BASE - 1.0], [_w(Z_ZOCALO + 2.0), R_TORRE + 2.0, R_TORRE + 2.0]],
		_m["piedra"], "zocalo")
	l.torno(c, Basis.IDENTITY, [[_w(Z_ZOCALO + 2.0), R_TORRE, R_TORRE], [_w(alto * 0.55), R_TORRE - 2.0, R_TORRE - 2.0],
		[_w(alto), R_TOPE, R_TOPE]], _m["yeso"], "torre")
	# Anillo de remate en lo alto de la torre.
	l.torno(c, Basis.IDENTITY, [[_w(alto), R_TOPE + 2.0, R_TOPE + 2.0], [_w(alto + 3.0), R_TOPE + 2.0, R_TOPE + 2.0]],
		_m["viga_lisa"], "remate")


func _puerta(l: Lienzo) -> void:
	# Puerta de madera con dintel, en la cara que mira al jugador, y un escalón de piedra.
	var y: float = 29.6
	var c := Lienzo.casilla(0, 0, 0.0)
	l.cara([Vector3(c.x - 8.0, c.y + y, _w(2.0)), Vector3(c.x + 8.0, c.y + y, _w(2.0)),
		Vector3(c.x + 8.0, c.y + y, _w(25.0)), Vector3(c.x - 8.0, c.y + y, _w(25.0))], _m["viga_lisa"], "marco")
	l.cara([Vector3(c.x - 6.0, c.y + y + 0.6, _w(2.0)), Vector3(c.x + 6.0, c.y + y + 0.6, _w(2.0)),
		Vector3(c.x + 6.0, c.y + y + 0.6, _w(22.0)), Vector3(c.x - 6.0, c.y + y + 0.6, _w(22.0))], _m["tabla"], "puerta")
	l.marca(Vector3(c.x + 3.0, c.y + y + 1.0, _w(11.0)), Color8(214, 176, 112))
	Edificio.caja(l, -0.10, 0.10, 0.50, 0.66, 2.0, 5.0, _m["piedra"], "escalon")


func _ventana(l: Lienzo) -> void:
	var y: float = 24.0
	var c := Lienzo.casilla(0, 0, 0.0)
	for s: float in [-1.0, 1.0]:
		var x: float = s * 13.0
		l.cara([Vector3(c.x + x - 3.5, c.y + y, _w(36.0)), Vector3(c.x + x + 3.5, c.y + y, _w(36.0)),
			Vector3(c.x + x + 3.5, c.y + y, _w(46.0)), Vector3(c.x + x - 3.5, c.y + y, _w(46.0))], _m["viga_lisa"], "marco")
		l.cara([Vector3(c.x + x - 2.0, c.y + y + 0.6, _w(37.5)), Vector3(c.x + x + 2.0, c.y + y + 0.6, _w(37.5)),
			Vector3(c.x + x + 2.0, c.y + y + 0.6, _w(44.5)), Vector3(c.x + x - 2.0, c.y + y + 0.6, _w(44.5))], _m["vano"], "ventana")


## Gorro cónico de paja con el borde del alero y una veleta de hierro.
func _gorro(l: Lienzo) -> void:
	var c := Lienzo.casilla(0, 0, 0.0)
	l.torno(c, Basis.IDENTITY, [[_w(Z_TOPE), R_ALERO + 1.0, R_ALERO + 1.0], [_w(Z_ALERO), R_ALERO + 2.0, R_ALERO + 2.0],
		[_w(Z_ALERO + 10.0), R_ALERO - 6.0, R_ALERO - 6.0], [_w(Z_CUMBRE - 4.0), 5.0, 5.0], [_w(Z_CUMBRE), 1.0, 1.0]],
		_m["paja"], "gorro")
	l.capsula(Vector3(c.x, c.y, _w(Z_CUMBRE - 2.0)), Vector3(c.x, c.y, _w(Z_CUMBRE + 9.0)), 0.8, 0.8, _m["hierro"], "veleta")
	l.elipsoide(Vector3(c.x + 3.0, c.y, _w(Z_CUMBRE + 7.0)), Basis(Vector3(3.2, 0, 0), Vector3(0, 0.6, 0), Vector3(0, 0, 1.6)),
		_m["hierro"], "veleta")


## Armazón del gorro sin cubrir: ocho cabrios del alero al remate y dos aros.
func _armazon_gorro(l: Lienzo) -> void:
	var c := Lienzo.casilla(0, 0, 0.0)
	for k in 8:
		var a: float = TAU * k / 8.0
		l.capsula(Vector3(c.x + cos(a) * R_ALERO, c.y + sin(a) * R_ALERO, _w(Z_TOPE + 2.0)),
			Vector3(c.x, c.y, _w(Z_CUMBRE)), 1.3, 1.1, _m["viga_lisa"], "cabrios")
	for e: Array in [[1.0, R_ALERO], [0.5, R_ALERO * 0.5]]:
		var z: float = Z_TOPE + 2.0 + (Z_CUMBRE - Z_TOPE - 2.0) * (1.0 - e[0] * 0.0 - (1.0 if e[1] == R_ALERO else 0.5)) \
			if false else (Z_TOPE + 2.0 if e[1] == R_ALERO else Z_TOPE + 2.0 + (Z_CUMBRE - Z_TOPE - 2.0) * 0.5)
		for k in 8:
			var a0: float = TAU * k / 8.0
			var a1: float = TAU * (k + 1) / 8.0
			var r: float = e[1]
			l.capsula(Vector3(c.x + cos(a0) * r, c.y + sin(a0) * r, _w(z)), Vector3(c.x + cos(a1) * r, c.y + sin(a1) * r, _w(z)),
				1.0, 1.0, _m["viga_lisa"], "cabrios")


## Cuatro aspas con celosía y vela, en el plano de la pantalla delante del gorro; giran con `t` (1 = un cuarto de vuelta).
func _aspas(l: Lienzo, t: float) -> void:
	var c := Lienzo.casilla(0, 0, 0.0)
	var hub := Vector3(c.x, c.y + HUB.y, _w(Z_HUB))
	l.capsula(Vector3(c.x, c.y + R_TORRE - 8.0, _w(Z_HUB)), hub, 2.0, 2.0, _m["viga_lisa"], "eje")
	for k in 4:
		var a: float = 0.5 + t * TAU / 4.0 + k * TAU / 4.0
		var d := Vector2(cos(a), sin(a)) # a lo largo del aspa (x de pantalla, altura en píxeles)
		var n := Vector2(-sin(a), cos(a))
		var fin: Vector3 = _en_aspa(hub, d, n, LARGO_ASPA, 0.0)
		l.capsula(hub, fin, 1.5, 1.2, _m["viga_lisa"], "aspa")
		# Vela de tela a un lado del larguero y listones de madera.
		l.cara([_en_aspa(hub, d, n, 9.0, 1.0), _en_aspa(hub, d, n, LARGO_ASPA - 1.0, 1.0),
			_en_aspa(hub, d, n, LARGO_ASPA - 1.0, 9.0), _en_aspa(hub, d, n, 9.0, 9.0)], _m["vela"], "vela")
		l.capsula(_en_aspa(hub, d, n, 9.0, 9.5), _en_aspa(hub, d, n, LARGO_ASPA - 1.0, 9.5), 0.8, 0.8, _m["viga_lisa"], "aspa")
		for f in [14.0, 20.0, 26.0]:
			l.capsula(_en_aspa(hub, d, n, f, 0.0), _en_aspa(hub, d, n, f, 9.5), 0.7, 0.7, _m["viga_lisa"], "aspa")
	l.elipsoide(hub + Vector3(0, 1.0, 0), Basis(Vector3(3.4, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 3.4)), _m["hierro"], "buje")


## Punto del plano de las aspas: `a` a lo largo, `b` al lado; la altura vertical va en píxeles de pantalla.
func _en_aspa(hub: Vector3, d: Vector2, n: Vector2, a: float, b: float) -> Vector3:
	return Vector3(hub.x + d.x * a + n.x * b, hub.y, hub.z + _w(d.y * a + n.y * b))


## Sacos: [gx, gy], con la boca atada.
func _sacos(l: Lienzo, lista: Array) -> void:
	for e: Array in lista:
		l.elipsoide(Lienzo.casilla(e[0], e[1], 7.0), Basis(Vector3(4.6, 0, 0), Vector3(0, 4.0, 0), Vector3(0, 0, 6.0)),
			_m["saco"], "saco")
		l.elipsoide(Lienzo.casilla(e[0], e[1], 13.0), Basis(Vector3(2.0, 0, 0), Vector3(0, 1.8, 0), Vector3(0, 0, 2.0)),
			_m["saco"], "saco")


## Gavillas de trigo atadas: [gx, gy].
func _gavillas(l: Lienzo, lista: Array) -> void:
	for e: Array in lista:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0] + 0.02, e[1], 14.0), 2.6, 1.0, _m["paja"], "trigo")
		l.capsula(Lienzo.casilla(e[0], e[1], 8.0), Lienzo.casilla(e[0], e[1], 8.5), 2.2, 2.2, _m["viga_lisa"], "atadura")
