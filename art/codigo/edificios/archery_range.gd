extends RefCounted
## Campo de tiro de 3×3 casillas (#221, parte 1): cobertizo largo de tablones de madera clara sobre zócalo de piedra, tejado
## de paja verdosa (musgo) a dos aguas, portón abierto con peldaños, un rastrillo de arcos y carcaj junto a la pared, y dianas de paja
## (una pegada al muro y otra de pie delante) con aros de color de equipo. Mismo tamaño y anclaje que el cuartel.
## `building/archery_range` son las cuatro fases de obra: solar, zócalo y postes, muros con el armazón del tejado y terminado.
## `building/archery_range_anim` hace ondear el estandarte. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/archery_range_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/archery_range": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/archery_range": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_archery_range": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const SUELO := 1.32
const M := 1.05 # medio lado de los muros
const Z_ZOCALO := 14.0
const Z_MURO := 40.0
const ALERO := 1.16
const Z_ALERO := 44.0
const CUMBRE := 72.0
const PLANO := 1.085 # plano de puertas y ventanas, delante del muro

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/archery_range":
			var l := _lienzo()
			_campo(l, i, true)
			return l
		"building/archery_range_anim":
			var l := _lienzo()
			_campo(l, 3, true, i)
			return l
		"ui/archery_range":
			var l := Lienzo.new(24, 24, Vector2(12, 17))
			l.escala = 0.10
			_campo(l, 3, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 33))
			l.escala = 0.21
			_campo(l, 3, true)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"tierra": l.material([Color8(88, 60, 36), Color8(122, 88, 52), Color8(156, 116, 70)], false, false, Texturas.ruido(0.16)),
		"piedra": l.material([Color8(70, 66, 66), Color8(114, 110, 106), Color8(166, 162, 152)], false, false,
			Texturas.silleria(8.0, 5.0)),
		"cal": l.material([Color8(96, 66, 38), Color8(142, 100, 58), Color8(184, 138, 80), Color8(214, 170, 104)],
			false, false, Texturas.tablas(5.0)),
		"viga": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)]),
		"tejado": l.material([Color8(46, 62, 30), Color8(76, 100, 44), Color8(112, 138, 62), Color8(156, 176, 92)],
			false, false, Texturas.tejas(4.0, 3.0)),
		"diana_a": l.material([Color8(120, 24, 24), Color8(176, 44, 40), Color8(214, 84, 70)]),
		"diana_b": l.material([Color8(150, 140, 110), Color8(206, 196, 160), Color8(236, 228, 196)]),
		"vano": l.material([Color8(32, 24, 28), Color8(54, 42, 44)]),
		"saco": l.material([Color8(120, 84, 34), Color8(170, 126, 52), Color8(210, 166, 76)], false, false, Texturas.ruido(0.10)),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
		"hierro": l.material([Color8(48, 48, 56), Color8(100, 104, 116), Color8(170, 176, 186)]),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3 (solar, zócalo, muros con armazón, terminado).
func _campo(l: Lienzo, fase: int, con_bandera: bool, ondeo: int = 1) -> void:
	_materiales(l)
	match fase:
		0:
			_solar(l)
		1:
			_zocalo(l)
		2:
			_muros_obra(l)
		_:
			_terminado(l)
	if con_bandera:
		Edificio.estandarte(l, -1.26, 1.26, 2.0, 74.0 if fase >= 2 else 48.0, _m["viga_lisa"], _m["equipo"], 0.40 + 0.06 * ondeo)


func _solar(l: Lienzo) -> void:
	for e: Array in [[-0.92, -0.92], [0.92, -0.92], [-0.92, 0.92], [0.92, 0.92], [0.0, -0.92], [-0.92, 0.0]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0], e[1], 20.0), 1.4, 1.4, _m["viga_lisa"], "estaca")
	for e: Array in [[-0.92, 0.92, 0.92, 0.92], [0.92, -0.92, 0.92, 0.92]]:
		Edificio.caja(l, minf(e[0], e[2]) - 0.06, maxf(e[0], e[2]) + 0.06, minf(e[1], e[3]) - 0.06, maxf(e[1], e[3]) + 0.06,
			2.0, 4.0, _m["piedra"], "cimiento")
	Edificio.troncos(l, -0.70, 0.10, 0.40, _m["viga_lisa"], 3)
	Edificio.troncos(l, -0.60, 0.00, 0.56, _m["viga_lisa"], 2)
	for t: Array in [[-0.2, -0.30, 3.6], [0.10, -0.40, 2.8], [0.42, 0.00, 3.2], [0.58, 0.28, 2.6]]:
		var r: float = t[2]
		l.elipsoide(Lienzo.casilla(t[0], t[1], 2.0 + r * 0.5), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.8)), _m["piedra"], "piedras")
	Edificio.caja(l, -0.60, -0.10, -0.70, -0.52, 2.0, 5.0, _m["cal"], "tablones")
	Edificio.caja(l, -0.55, -0.15, -0.70, -0.58, 5.0, 8.0, _m["viga"], "tablones")
	Edificio.matas(l, [[-1.10, 1.10, 3.0], [-0.94, 1.14, 2.2], [1.14, -0.94, 3.0], [1.18, -0.70, 2.2]], _m["mata"])


func _zocalo(l: Lienzo) -> void:
	Edificio.caja(l, -M, M, -M, M, 2.0, 3.0, _m["viga"], "entablado")
	Edificio.caja(l, -M, M, -M, -0.90, 2.0, 18.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -M, -0.90, -M, M, 2.0, 18.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -M, M, 0.90, M, 2.0, 10.0, _m["piedra"], "zocalo")
	Edificio.caja(l, 0.90, M, -M, M, 2.0, 10.0, _m["piedra"], "zocalo")
	for e: Array in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0], [0.0, -1.0], [-1.0, 0.0]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 10.0), Lienzo.casilla(e[0], e[1], 40.0), 1.7, 1.7, _m["viga_lisa"], "poste")
	Edificio.caja(l, 0.30, 0.95, 1.10, 1.22, 2.0, 5.0, _m["viga"], "tablas")
	Edificio.troncos(l, -0.70, -0.10, 1.18, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.12, 1.14, 2.6], [1.18, -0.90, 3.0]], _m["mata"])


func _muros_obra(l: Lienzo) -> void:
	_muros(l)
	Edificio.hueco(l, true, 0.0, 0.30, 2.0, 32.0, _m["vano"], "vano", PLANO)
	for g: float in [-0.68, 0.68]:
		Edificio.hueco(l, true, g, 0.12, 24.0, 35.0, _m["vano"], "vano", PLANO)
	for g: float in [-0.62, 0.0, 0.62]:
		Edificio.hueco(l, false, g, 0.12, 24.0, 35.0, _m["vano"], "vano", PLANO)
	_frontones(l, true)
	Edificio.cabrios(l, ALERO, Z_ALERO, CUMBRE, _m["viga_lisa"], [-1.02, -0.68, -0.34, 0.0, 0.34, 0.68, 1.02])
	Edificio.franja(l, ALERO, Z_ALERO, CUMBRE, -1.12, -0.40, 0.0, 0.34, _m["tejado"])
	# Armero a medio hacer: soportes sin lanzas y un montón de tablas.
	Edificio.caja(l, 0.30, 0.95, 1.14, 1.20, 2.0, 5.0, _m["viga"], "tablas")
	Edificio.troncos(l, -0.70, -0.10, 1.18, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.12, 1.14, 2.6], [1.18, -0.90, 3.0]], _m["mata"])


func _muros(l: Lienzo) -> void:
	Edificio.bloque(l, -M, M, 2.0, Z_ZOCALO, _m["piedra"], "zocalo")
	Edificio.bloque(l, -1.03, 1.03, Z_ZOCALO, Z_MURO, _m["cal"], "muro")
	Edificio.entramado(l, _m["viga_lisa"], Z_ZOCALO, Z_MURO, [-1.03, -0.62, -0.20, 0.20, 0.62, 1.03], 1.03)


## Piñón del tejado a la derecha y viguetas del suelo del tejado.
func _frontones(l: Lienzo, obra: bool) -> void:
	l.cara([Lienzo.casilla(1.03, 1.03, Z_MURO), Lienzo.casilla(1.03, -1.03, Z_MURO), Lienzo.casilla(1.03, 0.0, CUMBRE - 3.0)],
		_m["cal"], "muro")
	if obra:
		l.cara([Lienzo.casilla(-1.03, 1.03, Z_MURO + 1.5), Lienzo.casilla(1.03, 1.03, Z_MURO + 1.5),
			Lienzo.casilla(1.03, -1.03, Z_MURO + 1.5), Lienzo.casilla(-1.03, -1.03, Z_MURO + 1.5)], _m["viga"], "viguetas")


func _terminado(l: Lienzo) -> void:
	_muros(l)
	# Doble puerta con marco grueso y peldaños; ventanas con marco en las dos caras.
	_abertura(l, true, 0.0, 0.30, 2.0, 32.0)
	l.capsula(Lienzo.casilla(0.0, PLANO + 0.01, 3.0), Lienzo.casilla(0.0, PLANO + 0.01, 33.0), 0.6, 0.6, _m["viga_lisa"], "puerta")
	for z: float in [10.0, 24.0]:
		l.capsula(Lienzo.casilla(-0.28, PLANO + 0.02, z), Lienzo.casilla(0.28, PLANO + 0.02, z), 0.7, 0.7, _m["hierro"], "herraje")
	Edificio.caja(l, -0.44, 0.44, 1.03, 1.20, 1.0, 3.0, _m["piedra"], "peldano")
	Edificio.caja(l, -0.36, 0.36, 1.20, 1.30, 0.5, 2.0, _m["piedra"], "peldano")
	for g: float in [-0.62, 0.0, 0.62]:
		_abertura(l, false, g, 0.12, 24.0, 35.0)
	_frontones(l, false)
	Edificio.tejado(l, ALERO, Z_ALERO, CUMBRE, Z_MURO, _m["tejado"], _m["viga_lisa"], _m["cal"])
	# Sombra del alero sobre el muro.
	l.cara([Lienzo.casilla(-1.03, 1.065, 34), Lienzo.casilla(1.03, 1.065, 34), Lienzo.casilla(1.03, 1.065, Z_MURO),
		Lienzo.casilla(-1.03, 1.065, Z_MURO)], _m["viga_lisa"], "muro")
	_escudos(l)
	_armero(l, 1.16, -0.55)
	_muneco(l, 0.80, 1.24)
	Edificio.barril(l, 1.16, 0.62, _m["viga"], _m["vano"])
	Edificio.troncos(l, -1.18, -0.60, 1.16, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.14, 1.12, 3.4], [-0.98, 1.18, 2.4], [0.42, 1.24, 2.8], [1.20, -0.90, 3.4], [1.22, -0.70, 2.4]],
		_m["mata"])


## Dianas redondas de paja sobre los muros: aros rojo y crema alternos y centro de color de equipo.
func _escudos(l: Lienzo) -> void:
	for g: float in [-0.68, 0.68]:
		Edificio.hueco(l, true, g, 0.19, 22.0, 37.0, _m["viga_lisa"], "diana_marco", PLANO + 0.01)
		Edificio.hueco(l, true, g, 0.16, 23.0, 36.0, _m["diana_b"], "diana", PLANO + 0.015)
		Edificio.hueco(l, true, g, 0.11, 25.0, 34.0, _m["diana_a"], "diana", PLANO + 0.02)
		Edificio.hueco(l, true, g, 0.055, 27.0, 32.0, _m["equipo"], "diana", PLANO + 0.025)
		l.marca(Lienzo.casilla(g, PLANO + 0.03, 29.5), Color8(236, 228, 196))


## Rastrillo de arcos en la cara derecha: dos postes con travesaño y tres arcos colgados, con un carcaj de flechas.
func _armero(l: Lienzo, gx: float, gy: float) -> void:
	for y: float in [0.0, 0.62]:
		l.capsula(Lienzo.casilla(gx, gy + y, 2.0), Lienzo.casilla(gx, gy + y, 24.0), 1.3, 1.3, _m["viga_lisa"], "armero")
	l.capsula(Lienzo.casilla(gx, gy - 0.04, 20.0), Lienzo.casilla(gx, gy + 0.66, 20.0), 1.1, 1.1, _m["viga_lisa"], "armero")
	l.capsula(Lienzo.casilla(gx, gy - 0.04, 9.0), Lienzo.casilla(gx, gy + 0.66, 9.0), 1.1, 1.1, _m["viga_lisa"], "armero")
	# Arcos: una vara curvada (tres tramos) con la cuerda recta por delante.
	for k in 3:
		var y: float = gy + 0.10 + k * 0.20
		var a := Lienzo.casilla(gx + 0.05, y, 10.0)
		var m := Lienzo.casilla(gx + 0.10, y, 17.0)
		var c := Lienzo.casilla(gx + 0.05, y, 25.0)
		l.capsula(a, m, 0.8, 0.8, _m["viga"], "arco")
		l.capsula(m, c, 0.8, 0.8, _m["viga"], "arco")
		l.capsula(Lienzo.casilla(gx + 0.02, y, 10.0), Lienzo.casilla(gx + 0.02, y, 25.0), 0.35, 0.35, _m["cal"], "cuerda")
	# Carcaj con plumas de equipo junto al rastrillo.
	l.capsula(Lienzo.casilla(gx + 0.06, gy + 0.78, 2.0), Lienzo.casilla(gx + 0.06, gy + 0.78, 14.0), 2.0, 2.0, _m["viga"], "carcaj")
	for d: float in [-0.03, 0.0, 0.03]:
		l.capsula(Lienzo.casilla(gx + 0.06 + d, gy + 0.78, 13.0), Lienzo.casilla(gx + 0.06 + d, gy + 0.78, 20.0), 0.5, 0.5,
			_m["hierro"], "flecha")
		l.marca(Lienzo.casilla(gx + 0.06 + d, gy + 0.78, 20.5), Color8(236, 228, 196))


## Diana de pie: dos patas en A y un disco de paja con aros, un poco inclinado hacia el que mira.
func _muneco(l: Lienzo, gx: float, gy: float) -> void:
	for d: float in [-0.14, 0.14]:
		l.capsula(Lienzo.casilla(gx + d, gy - 0.10, 2.0), Lienzo.casilla(gx + d * 0.3, gy, 20.0), 1.0, 1.0, _m["viga_lisa"], "pata")
	l.capsula(Lienzo.casilla(gx, gy + 0.12, 2.0), Lienzo.casilla(gx, gy, 20.0), 1.0, 1.0, _m["viga_lisa"], "pata")
	l.elipsoide(Lienzo.casilla(gx, gy + 0.0, 24.0), Basis(Vector3(7.2, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 7.2)),
		_m["diana_b"], "diana")
	l.elipsoide(Lienzo.casilla(gx, gy + 0.05, 24.0), Basis(Vector3(5.0, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 5.0)),
		_m["diana_a"], "diana")
	l.elipsoide(Lienzo.casilla(gx, gy + 0.10, 24.0), Basis(Vector3(2.4, 0, 0), Vector3(0, 3.0, 0), Vector3(0, 0, 2.4)),
		_m["equipo"], "diana")


## Puerta o ventana con marco de madera, en el plano de este edificio.
func _abertura(l: Lienzo, izquierda: bool, g: float, m: float, z0: float, z1: float) -> void:
	Edificio.hueco(l, izquierda, g, m + 0.05, z0, z1 + 2.0, _m["viga_lisa"], "marco", PLANO - 0.005)
	Edificio.hueco(l, izquierda, g, m, z0, z1, _m["viga"] if z0 < 3.0 else _m["vano"], "vano", PLANO + 0.005)


func _saco(l: Lienzo, gx: float, gy: float) -> void:
	l.elipsoide(Lienzo.casilla(gx, gy, 6.0), Basis(Vector3(4.4, 0, 0), Vector3(0, 3.4, 0), Vector3(0, 0, 4.4)), _m["saco"], "saco")
