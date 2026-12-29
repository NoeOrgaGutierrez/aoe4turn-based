extends RefCounted
## Granja de 3×3 casillas, plana y transitable: bancal de tierra con surcos, valla de madera en los dos lados de atrás,
## estandarte de equipo en la esquina izquierda y un barril. `building/farm` son las cuatro fases de obra (solar con
## estacas, valla a medias, valla y surcos abiertos, sembrada). Después vienen los estados de cultivo, uno por hoja:
## `farm_planted` (brotes), `farm_growing` (mata verde), `farm_ready` (trigo dorado) y `farm_depleted` (rastrojo).
## Los iconos salen del trigo maduro.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 112)
const ANCLA := Vector2i(96, 64)
const HOJAS := {
	"building/farm": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/farm_planted": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/farm_growing": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/farm_ready": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/farm_depleted": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/farm": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_farm": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const LADO := 1.40 # medio lado del bancal en casillas (la huella llega a 1,5)
const FILAS := 6
const Z_BANCAL := 2.0

var _m := {}
var _icono := false # en los iconos, menos plantas y más gruesas, sin surcos
var _icono_grosor := 1.0


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/farm":
			var l := _lienzo()
			_granja(l, i, true)
			return l
		"building/farm_planted":
			var l := _lienzo()
			_granja(l, 3, true)
			return l
		"building/farm_growing":
			var l := _lienzo()
			_granja(l, 4, true)
			return l
		"building/farm_ready":
			var l := _lienzo()
			_granja(l, 5, true)
			return l
		"building/farm_depleted":
			var l := _lienzo()
			_granja(l, 6, true)
			return l
		"ui/farm":
			var l := Lienzo.new(24, 24, Vector2(12, 14))
			l.escala = 0.11
			_icono = true
			_icono_grosor = 2.8
			_granja(l, 5, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 28))
			l.escala = 0.22
			_icono = true
			_icono_grosor = 1.7
			_granja(l, 5, false)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"tierra": l.material([Color8(88, 60, 36), Color8(122, 88, 52), Color8(156, 116, 70)], false, false, Texturas.ruido(0.16)),
		"surco": l.material([Color8(54, 36, 24), Color8(88, 60, 36), Color8(122, 88, 52)], false, false, Texturas.ruido(0.12)),
		"viga": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52), Color8(176, 128, 76)], false, false,
			Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)]),
		"brote": l.material([Color8(40, 78, 34), Color8(78, 130, 44), Color8(132, 176, 64)]),
		"hoja": l.material([Color8(30, 66, 30), Color8(58, 110, 40), Color8(98, 152, 52), Color8(144, 188, 72)], false, false,
			Texturas.ruido(0.18, 1.5)),
		"trigo": l.material([Color8(130, 90, 30), Color8(186, 134, 44), Color8(226, 176, 62), Color8(248, 214, 100)]),
		"tallo": l.material([Color8(110, 90, 34), Color8(158, 130, 52), Color8(200, 170, 80)]),
		"rastrojo": l.material([Color8(84, 62, 34), Color8(122, 96, 52), Color8(164, 134, 78)]),
		"paja": l.material([Color8(120, 84, 34), Color8(170, 126, 52), Color8(210, 166, 76), Color8(236, 204, 112)], false, false,
			Texturas.paja(2.0, 6.0)),
		"vano": l.material([Color8(32, 24, 28), Color8(54, 42, 44)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3: solar, valla a medias, valla y surcos abiertos, sembrada (la celda 3 de la hoja de obra);
## 4 creciendo, 5 lista, 6 agotada.
func _granja(l: Lienzo, fase: int, con_bandera: bool) -> void:
	_materiales(l)
	Edificio.bloque(l, -LADO, LADO, 0.0, Z_BANCAL, _m["tierra"], "suelo")
	match fase:
		0:
			_estacas(l)
			_material_de_obra(l)
		1:
			_valla(l, 0.5)
			_material_de_obra(l)
		2:
			_valla(l, 1.0)
			_surcos(l)
			_barril(l)
		_:
			_valla(l, 1.0)
			if not _icono:
				_surcos(l)
				_barril(l)
			_cultivo(l, fase)
	if con_bandera:
		Edificio.estandarte(l, -LADO + 0.04, LADO - 0.04, Z_BANCAL, 40.0, _m["viga_lisa"], _m["equipo"], 0.30)


## Cuatro estacas en las esquinas del bancal.
func _estacas(l: Lienzo) -> void:
	for e: Array in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
		var x: float = e[0] * LADO * 0.93
		var y: float = e[1] * LADO * 0.93
		l.capsula(Lienzo.casilla(x, y, Z_BANCAL), Lienzo.casilla(x, y, 16.0), 1.4, 1.2, _m["viga_lisa"], "estaca")


## Valla de postes y dos travesaños en los lados de atrás (gx = -LADO y gy = -LADO). `avance` (0..1) es lo que llega
## hecho de cada lado, empezando por la esquina de arriba.
func _valla(l: Lienzo, avance: float) -> void:
	var postes: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]
	var hasta: float = -LADO + 2.0 * LADO * avance
	var n: int = ceili(5.0 * avance)
	for lado in 2:
		for k in n:
			var u: float = -LADO + (2.0 * LADO) * k / 4.0
			var p0 := Lienzo.casilla(-LADO, u, Z_BANCAL) if lado == 0 else Lienzo.casilla(u, -LADO, Z_BANCAL)
			var p1 := Lienzo.casilla(-LADO, u, 16.0) if lado == 0 else Lienzo.casilla(u, -LADO, 16.0)
			l.capsula(p0, p1, 1.4, 1.3, _m["viga_lisa"], "poste")
		var u_fin: float = minf(hasta, -LADO + 2.0 * LADO * (n - 1) / 4.0)
		for z: float in [7.0, 12.5]:
			var a := Lienzo.casilla(-LADO, -LADO, z) if lado == 0 else Lienzo.casilla(-LADO, -LADO, z)
			var b := Lienzo.casilla(-LADO, u_fin, z) if lado == 0 else Lienzo.casilla(u_fin, -LADO, z)
			l.capsula(a, b, 1.0, 1.0, _m["viga"], "travesano")
	# Poste de la esquina de delante, para que el cercado se lea completo en la fase final.
	if avance >= 1.0:
		for e: Array in [[-LADO, LADO], [LADO, -LADO]]:
			l.capsula(Lienzo.casilla(e[0], e[1], Z_BANCAL), Lienzo.casilla(e[0], e[1], 16.0), 1.4, 1.3, _m["viga_lisa"], "poste")


## Montón de tablones, un par de postes sueltos y una azada clavada: lo que queda en el solar.
func _material_de_obra(l: Lienzo) -> void:
	Edificio.troncos(l, -0.15, 0.80, 0.78, _m["viga_lisa"], 3)
	l.capsula(Lienzo.casilla(0.62, 0.0, 3.0), Lienzo.casilla(0.66, -0.2, 3.0), 1.4, 1.4, _m["viga_lisa"], "poste")
	# Azada: mango recto y pala de hierro de madera oscura.
	l.capsula(Lienzo.casilla(-0.62, 0.45, 2.0), Lienzo.casilla(-0.58, 0.50, 26.0), 0.9, 0.9, _m["viga"], "azada")
	l.cara([Lienzo.casilla(-0.58, 0.50, 26.0), Lienzo.casilla(-0.58, 0.64, 26.0), Lienzo.casilla(-0.58, 0.64, 21.0),
		Lienzo.casilla(-0.58, 0.50, 21.0)], _m["vano"], "azada")
	Edificio.matas(l, [[-1.0, 0.9, 2.6], [0.95, -0.7, 2.6], [1.1, 0.2, 2.0]], _m["mata"])


func _barril(l: Lienzo) -> void:
	Edificio.barril(l, 1.12, 1.12, _m["viga"], _m["viga_lisa"])


## Surcos: caballones de tierra oscura a lo largo de gx, uno por fila.
func _surcos(l: Lienzo) -> void:
	for f in FILAS:
		var y: float = _fila(f)
		Edificio.caja(l, -LADO + 0.12, LADO - 0.12, y - 0.10, y + 0.10, Z_BANCAL, Z_BANCAL + 3.0, _m["surco"], "surco")


func _fila(f: int) -> float:
	return -1.05 + f * 0.42


## Número pseudoaleatorio estable en 0..1 para variar un poco las plantas.
func _azar(a: int, b: int) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


## Plantas de cada surco según el estado: 3 sembrada, 4 creciendo, 5 lista, 6 agotada.
func _cultivo(l: Lienzo, fase: int) -> void:
	var cuantas: int = 9 if fase == 5 else 8
	for f in FILAS:
		if _icono and f % 2 == 1:
			continue
		var y: float = _fila(f)
		for k in cuantas:
			if _icono and k % 2 == 1:
				continue
			var x: float = -1.12 + k * (2.24 / (cuantas - 1)) + (_azar(f, k) - 0.5) * 0.06
			var z0: float = Z_BANCAL + 3.0
			match fase:
				3:
					_brote(l, x, y, z0)
				4:
					_mata(l, x, y, z0, _azar(k, f))
				5:
					_espiga(l, x, y, z0, _azar(k, f))
				_:
					_rastrojo(l, x, y, z0, _azar(k, f))
	if fase == 6:
		# Hierbajos y paja caída entre los surcos.
		Edificio.matas(l, [[-0.9, 0.2, 2.2], [0.3, -0.3, 2.0], [0.8, 0.7, 2.4], [-0.2, 0.95, 2.0]], _m["mata"])
		# Un manojo de paja olvidado sobre el caballón.
		l.capsula(Lienzo.casilla(0.35, 0.62, 4.6), Lienzo.casilla(0.65, 0.66, 4.6), 1.5, 1.5, _m["paja"], "paja")


func _brote(l: Lienzo, x: float, y: float, z0: float) -> void:
	l.capsula(Lienzo.casilla(x, y, z0), Lienzo.casilla(x, y, z0 + 4.0), 0.8, 0.5, _m["brote"], "brote")
	l.elipsoide(Lienzo.casilla(x - 0.05, y, z0 + 3.4), Basis(Vector3(1.8, 0, 0), Vector3(0, 0.9, 0), Vector3(0, 0, 1.0)),
		_m["brote"], "brote")
	l.elipsoide(Lienzo.casilla(x + 0.05, y, z0 + 4.4), Basis(Vector3(1.6, 0, 0), Vector3(0, 0.9, 0), Vector3(0, 0, 1.0)),
		_m["brote"], "brote")


func _mata(l: Lienzo, x: float, y: float, z0: float, r: float) -> void:
	# Mata de hojas largas que salen del pie y se abren hacia arriba.
	var alto: float = 10.0 + r * 3.0
	l.capsula(Lienzo.casilla(x, y, z0), Lienzo.casilla(x, y, z0 + alto), 1.0, 0.6, _m["hoja"], "mata_trigo")
	for d: float in [-0.13, 0.13]:
		l.capsula(Lienzo.casilla(x, y, z0 + 1.0), Lienzo.casilla(x + d, y, z0 + alto * 0.85), 1.0, 0.4, _m["hoja"], "mata_trigo")
	for d: float in [-0.08, 0.08]:
		l.capsula(Lienzo.casilla(x, y, z0 + 1.0), Lienzo.casilla(x, y + d, z0 + alto * 0.6), 0.9, 0.4, _m["brote"], "mata_trigo")


func _espiga(l: Lienzo, x: float, y: float, z0: float, r: float) -> void:
	var alto: float = 14.0 + r * 3.0
	var g: float = _icono_grosor if _icono else 1.0
	if _icono:
		alto *= 1.5 # en los iconos el trigo sobresale más para leerse sobre la tierra
	l.capsula(Lienzo.casilla(x, y, z0), Lienzo.casilla(x, y, z0 + alto - 4.0), 0.9 * g, 0.7 * g, _m["tallo"], "trigo")
	l.capsula(Lienzo.casilla(x, y, z0 + alto - 8.0), Lienzo.casilla(x, y, z0 + alto + 1.0), 2.0 * g, 1.4 * g, _m["trigo"], "espiga")
	l.capsula(Lienzo.casilla(x, y, z0 + alto + 1.0), Lienzo.casilla(x - 0.03, y, z0 + alto + 4.0), 0.7 * g, 0.2, _m["tallo"],
		"espiga")


func _rastrojo(l: Lienzo, x: float, y: float, z0: float, r: float) -> void:
	# Cañas cortadas, algunas dobladas, más claras que el surco para que se lean.
	var alto: float = 4.0 + r * 4.0
	var doblada: float = 0.10 if r > 0.55 else 0.02
	l.capsula(Lienzo.casilla(x, y, z0), Lienzo.casilla(x + doblada, y, z0 + alto), 1.1, 0.7, _m["tallo"], "rastrojo")
