extends RefCounted
## Establo de 3×3 casillas (#221, parte 4): cuadra larga de tablones pardo-rojizos sobre zócalo de piedra, tejado de paja
## dorada a dos aguas, portón ancho abierto, un pesebre con heno junto a la pared, herraduras de hierro sobre los
## muros y una valla baja delante. Mismo tamaño y anclaje que el cuartel.
## `building/stable` son las cuatro fases de obra: solar, zócalo y postes, muros con el armazón del tejado y terminado.
## `building/stable_anim` hace ondear el estandarte. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/stable_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/stable": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/stable": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_stable": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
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
		"building/stable":
			var l := _lienzo()
			_campo(l, i, true)
			return l
		"building/stable_anim":
			var l := _lienzo()
			_campo(l, 3, true, i)
			return l
		"ui/stable":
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
		"cal": l.material([Color8(86, 48, 34), Color8(128, 74, 48), Color8(168, 104, 64), Color8(200, 134, 84)],
			false, false, Texturas.tablas(5.0)),
		"viga": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)]),
		"tejado": l.material([Color8(122, 88, 34), Color8(170, 130, 52), Color8(212, 172, 78), Color8(240, 208, 116)],
			false, false, Texturas.tejas(4.0, 3.0)),
		"heno": l.material([Color8(130, 98, 36), Color8(188, 148, 58), Color8(232, 196, 96)], false, false, Texturas.ruido(0.22)),
		"agua": l.material([Color8(40, 70, 110), Color8(70, 112, 160), Color8(120, 164, 205)]),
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
	Edificio.hueco(l, true, 0.0, 0.42, 2.0, 32.0, _m["vano"], "vano", PLANO)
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
	_abertura(l, true, 0.0, 0.42, 2.0, 32.0)
	# Medio portón (la hoja de arriba abierta): dos tablones cruzados abajo.
	Edificio.hueco(l, true, 0.0, 0.42, 2.0, 12.0, _m["viga"], "puerta", PLANO + 0.012)
	for z: float in [5.0, 9.0]:
		l.capsula(Lienzo.casilla(-0.40, PLANO + 0.02, z), Lienzo.casilla(0.40, PLANO + 0.02, z), 0.7, 0.7, _m["hierro"], "herraje")
	Edificio.caja(l, -0.44, 0.44, 1.03, 1.20, 1.0, 3.0, _m["piedra"], "peldano")
	Edificio.caja(l, -0.36, 0.36, 1.20, 1.30, 0.5, 2.0, _m["piedra"], "peldano")
	for g: float in [-0.62, 0.0, 0.62]:
		_abertura(l, false, g, 0.12, 24.0, 35.0)
	_frontones(l, false)
	Edificio.tejado(l, ALERO, Z_ALERO, CUMBRE, Z_MURO, _m["tejado"], _m["viga_lisa"], _m["cal"])
	# Sombra del alero sobre el muro.
	l.cara([Lienzo.casilla(-1.03, 1.065, 34), Lienzo.casilla(1.03, 1.065, 34), Lienzo.casilla(1.03, 1.065, Z_MURO),
		Lienzo.casilla(-1.03, 1.065, Z_MURO)], _m["viga_lisa"], "muro")
	_herraduras(l)
	_pesebre(l, 1.16, -0.55)
	_valla(l, 0.62, 1.30)
	Edificio.barril(l, 1.16, 0.62, _m["viga"], _m["vano"])
	Edificio.troncos(l, -1.18, -0.60, 1.16, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.14, 1.12, 3.4], [-0.98, 1.18, 2.4], [0.42, 1.24, 2.8], [1.20, -0.90, 3.4], [1.22, -0.70, 2.4]],
		_m["mata"])


## Herraduras de hierro sobre los muros, con un clavo claro abajo (el color de equipo lo lleva el estandarte).
func _herraduras(l: Lienzo) -> void:
	for g: float in [-0.68, 0.68]:
		Edificio.hueco(l, true, g, 0.17, 22.0, 36.0, _m["viga_lisa"], "herradura_marco", PLANO + 0.01)
		Edificio.hueco(l, true, g, 0.13, 24.0, 34.0, _m["hierro"], "herradura", PLANO + 0.015)
		Edificio.hueco(l, true, g, 0.07, 26.0, 33.0, _m["vano"], "herradura", PLANO + 0.02)
		l.marca(Lienzo.casilla(g, PLANO + 0.03, 25.0), Color8(236, 228, 196))


## Pesebre en la cara derecha: artesa de madera con agua, un poste con una bala de heno y un montón de sacos.
func _pesebre(l: Lienzo, gx: float, gy: float) -> void:
	Edificio.caja(l, gx - 0.14, gx + 0.14, gy, gy + 0.80, 2.0, 12.0, _m["viga"], "artesa")
	Edificio.caja(l, gx - 0.09, gx + 0.09, gy + 0.05, gy + 0.75, 10.0, 12.5, _m["agua"], "agua")
	for y: float in [0.0, 0.80]:
		l.capsula(Lienzo.casilla(gx, gy + y, 2.0), Lienzo.casilla(gx, gy + y, 18.0), 1.2, 1.2, _m["viga_lisa"], "pata")
	# Balas de heno apiladas a un lado.
	Edificio.caja(l, gx - 0.20, gx + 0.20, gy + 0.92, gy + 1.30, 2.0, 12.0, _m["heno"], "bala")
	Edificio.caja(l, gx - 0.16, gx + 0.16, gy + 0.96, gy + 1.26, 12.0, 20.0, _m["heno"], "bala")
	l.capsula(Lienzo.casilla(gx, gy + 0.92, 8.0), Lienzo.casilla(gx, gy + 1.30, 8.0), 0.5, 0.5, _m["viga_lisa"], "atadura")


## Valla baja delante de la cuadra: postes y dos travesaños de madera.
func _valla(l: Lienzo, gx: float, gy: float) -> void:
	var x0: float = gx - 0.55
	var x1: float = gx + 0.55
	for x: float in [x0, gx, x1]:
		l.capsula(Lienzo.casilla(x, gy, 2.0), Lienzo.casilla(x, gy, 16.0), 1.2, 1.2, _m["viga_lisa"], "poste")
	for z: float in [8.0, 14.0]:
		l.capsula(Lienzo.casilla(x0, gy, z), Lienzo.casilla(x1, gy, z), 0.9, 0.9, _m["viga"], "travesano")


## Puerta o ventana con marco de madera, en el plano de este edificio.
func _abertura(l: Lienzo, izquierda: bool, g: float, m: float, z0: float, z1: float) -> void:
	Edificio.hueco(l, izquierda, g, m + 0.05, z0, z1 + 2.0, _m["viga_lisa"], "marco", PLANO - 0.005)
	Edificio.hueco(l, izquierda, g, m, z0, z1, _m["viga"] if z0 < 3.0 else _m["vano"], "vano", PLANO + 0.005)
