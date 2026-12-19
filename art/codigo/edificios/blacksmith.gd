extends RefCounted
## Forja de 3×3 casillas: sala de sillería ennegrecida con tejado de tablillas y toldo de equipo sobre la puerta, gran hogar
## de piedra con campana y chimenea abierto hacia el patio (brasas y llamas), yunque sobre un tocón, cubo de templar,
## armero con espadas y escudo, maniquí con armadura y estandarte de equipo.
## `building/blacksmith` son las cuatro fases de obra; `building/blacksmith_anim` hace bailar las llamas, saltar las chispas,
## subir el humo y ondear el estandarte. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Construccion := preload("res://art/codigo/lib/construccion.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/blacksmith_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/blacksmith": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/blacksmith": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_blacksmith": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

# Sala de la forja: de (X0, Y0) a (X1, Y1) casillas.
const X0 := -1.16
const X1 := 0.30
const Y0 := -1.16
const Y1 := 0.80
const Z_MURO := 36.0
const ALERO := 0.14
const Z_ALERO := 40.0
const CUMBRE := 70.0
const PLANO := 0.825 # plano de puerta y ventanas en la cara izquierda
# Hogar contra el piñón derecho: su frente está en HX y la boca, centrada en HY.
const HX := 0.96
const HY := -0.22
# Escalones de la chimenea: [gx del frente, gy0, gy1, z0, z1].
const CHIMENEA: Array = [[0.96, -0.66, 0.22, 2.0, 27.0], [0.80, -0.56, 0.12, 27.0, 37.0], [0.62, -0.46, 0.02, 37.0, 46.0],
	[0.52, -0.40, -0.04, 46.0, 88.0], [0.58, -0.44, 0.00, 84.0, 92.0]]

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/blacksmith":
			var l := _lienzo()
			_forja(l, i, 1, 0, 0)
			return l
		"building/blacksmith_anim":
			var l := _lienzo()
			_forja(l, 3, 1, i, 3)
			return l
		"ui/blacksmith":
			var l := Lienzo.new(24, 24, Vector2(12, 17))
			l.escala = 0.10
			_forja(l, 3, 2, 0, -1)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 33))
			l.escala = 0.21
			_forja(l, 3, 1, 0, -1)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"tierra": l.material([Color8(84, 58, 36), Color8(120, 86, 52), Color8(152, 114, 70)], false, false, Texturas.ruido(0.16)),
		"piedra": l.material([Color8(56, 52, 56), Color8(98, 92, 92), Color8(146, 138, 128)], false, false,
			Texturas.silleria(8.0, 5.0)),
		"piedra_clara": l.material([Color8(98, 92, 92), Color8(146, 138, 128), Color8(146, 138, 128)], false, false,
			Texturas.silleria(5.0, 4.0)),
		"viga": l.material([Color8(50, 32, 22), Color8(88, 58, 34), Color8(126, 86, 50)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(50, 32, 22), Color8(88, 58, 34), Color8(126, 86, 50)]),
		"tejado": l.material([Color8(46, 36, 38), Color8(78, 60, 56), Color8(116, 90, 76)], false, false, Texturas.tejas(5.0, 4.0)),
		"vano": l.material([Color8(30, 22, 26), Color8(52, 40, 42)]),
		"hierro": l.material([Color8(44, 46, 56), Color8(96, 102, 116), Color8(164, 172, 186)]),
		"brasa": l.material([Color8(168, 48, 24), Color8(244, 124, 34), Color8(255, 214, 96)], false, false, Texturas.ruido(0.10, 1.0)),
		"agua": l.material([Color8(52, 86, 138), Color8(104, 150, 196)]),
		"humo": l.material([Color8(120, 118, 120), Color8(166, 164, 164), Color8(206, 204, 202)], false, false, Texturas.ruido(0.10, 1.0)),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false, Texturas.ruido(0.30, 0.25)),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3 (solar, zócalo, muros con armazón, terminado). `bandera` 0 sin estandarte, 1 normal, 2 grande (iconos).
## `i` es el fotograma de las llamas y `bolas` el humo (-1 sin humo, 0 el humo corto de la hoja fija).
func _forja(l: Lienzo, fase: int, bandera: int, i: int, bolas: int) -> void:
	_materiales(l)
	match fase:
		0:
			_solar(l)
		1:
			_zocalo(l)
		2:
			_muros_obra(l)
		_:
			_terminado(l, i, bolas)
	if bandera == 2:
		Edificio.estandarte(l, -1.26, 1.26, 2.0, 120.0, _m["viga_lisa"], _m["equipo"], 0.90)
	elif bandera == 1:
		Edificio.estandarte(l, -1.26, 1.26, 2.0, 74.0 if fase >= 2 else 48.0, _m["viga_lisa"], _m["equipo"], 0.40 + 0.06 * i)


func _tocon(l: Lienzo, gx: float, gy: float) -> void:
	l.torno(Lienzo.casilla(gx, gy, 2.0), Basis.IDENTITY, [[0.0, 5.2, 5.2], [11.0, 4.6, 4.6]], _m["viga"], "tocon")


func _solar(l: Lienzo) -> void:
	for e: Array in [[-1.02, -1.02], [1.02, -1.02], [-1.02, 1.02], [1.02, 1.02], [0.0, -1.02], [-1.02, 0.0]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0], e[1], 20.0), 1.4, 1.4, _m["viga_lisa"], "estaca")
	for e: Array in [[-1.02, 1.02, 1.02, 1.02], [1.02, -1.02, 1.02, 1.02]]:
		Edificio.caja(l, minf(e[0], e[2]) - 0.06, maxf(e[0], e[2]) + 0.06, minf(e[1], e[3]) - 0.06, maxf(e[1], e[3]) + 0.06,
			2.0, 4.0, _m["piedra"], "cimiento")
	Edificio.caja(l, X1, HX, -0.66, 0.22, 2.0, 4.0, _m["piedra"], "cimiento")
	_tocon(l, 1.28, HY)
	Edificio.troncos(l, -0.80, 0.00, 0.50, _m["viga_lisa"], 3)
	for t: Array in [[-0.2, -0.40, 3.6], [0.10, -0.10, 2.8], [0.60, 0.60, 3.2], [-0.40, 0.20, 2.6]]:
		var r: float = t[2]
		l.elipsoide(Lienzo.casilla(t[0], t[1], 2.0 + r * 0.5), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.8)), _m["piedra"], "piedras")
	Edificio.matas(l, [[-1.22, 1.14, 3.0], [-1.06, 1.18, 2.2], [1.22, -1.0, 3.0], [1.30, 0.80, 2.4]], _m["mata"])


func _zocalo(l: Lienzo) -> void:
	Edificio.caja(l, X0, X1, Y0, Y1, 2.0, 3.0, _m["viga"], "entablado")
	Edificio.caja(l, X0, X1, Y0, Y0 + 0.16, 2.0, 20.0, _m["piedra"], "zocalo")
	Edificio.caja(l, X0, X0 + 0.16, Y0, Y1, 2.0, 20.0, _m["piedra"], "zocalo")
	Edificio.caja(l, X0, X1, Y1 - 0.16, Y1, 2.0, 11.0, _m["piedra"], "zocalo")
	Edificio.caja(l, X1 - 0.16, X1, Y0, Y1, 2.0, 11.0, _m["piedra"], "zocalo")
	_chimenea(l, 11.0)
	for e: Array in [[X0, Y0], [X1, Y0], [X0, Y1], [X1, Y1], [-0.45, Y0], [X0, -0.20]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 10.0), Lienzo.casilla(e[0], e[1], 42.0), 1.7, 1.7, _m["viga_lisa"], "poste")
	_tocon(l, 1.28, HY)
	Edificio.caja(l, 0.60, 1.20, 1.00, 1.12, 2.0, 5.0, _m["viga"], "tablas")
	Edificio.troncos(l, -0.90, -0.20, 1.12, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.22, 1.14, 2.6], [1.22, -1.0, 3.0]], _m["mata"])


func _muros_obra(l: Lienzo) -> void:
	_sala(l)
	_puerta_y_ventanas(l, false)
	Construccion.fronton(l, X1, Y0, Y1, Z_MURO, CUMBRE - 3.0, _m["piedra"])
	Construccion.cabrios(l, X0 - ALERO, X1 + ALERO, Y0 - ALERO, Y1 + ALERO, Z_ALERO, CUMBRE, _m["viga_lisa"])
	Construccion.franja(l, Y0 - ALERO, Y1 + ALERO, Z_ALERO, CUMBRE, -1.3, -0.50, 0.0, 0.34, _m["tejado"])
	_chimenea(l, 58.0)
	Edificio.caja(l, 0.60, 1.20, 1.00, 1.12, 2.0, 5.0, _m["viga"], "tablas")
	_tocon(l, 1.28, HY)
	Edificio.troncos(l, -0.90, -0.20, 1.12, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-1.22, 1.14, 2.6], [1.22, -1.0, 3.0]], _m["mata"])


func _sala(l: Lienzo) -> void:
	Edificio.caja(l, X0 - 0.04, X1 + 0.04, Y0 - 0.04, Y1 + 0.04, 2.0, 9.0, _m["piedra"], "zocalo")
	Edificio.caja(l, X0, X1, Y0, Y1, 8.0, Z_MURO, _m["piedra"], "muro")
	Edificio.caja(l, X0 - 0.03, X1 + 0.03, Y0 - 0.03, Y1 + 0.03, Z_MURO - 3.0, Z_MURO + 1.0, _m["viga_lisa"], "solera")


func _puerta_y_ventanas(l: Lienzo, acabado: bool) -> void:
	Construccion.cara_y(l, PLANO, Construccion.arco(-0.55, 0.235, 2.0, 27.0), _m["viga_lisa"], "marco")
	Construccion.cara_y(l, PLANO + 0.01, Construccion.arco(-0.55, 0.185, 2.0, 25.0), _m["viga"] if acabado else _m["vano"], "puerta")
	for g: float in [-1.00, -0.05]:
		Edificio.hueco(l, true, g, 0.15, 15.0, 29.0, _m["viga_lisa"], "marco", PLANO)
		Edificio.hueco(l, true, g, 0.10, 17.0, 27.0, _m["brasa"] if (acabado and g > -0.5) else _m["vano"], "ventana", PLANO + 0.01)
	if acabado:
		for z: float in [10.0, 19.0]:
			l.capsula(Lienzo.casilla(-0.70, PLANO + 0.02, z), Lienzo.casilla(-0.40, PLANO + 0.02, z), 0.7, 0.7, _m["hierro"], "herraje")
		Edificio.caja(l, -0.76, -0.34, Y1, Y1 + 0.14, 1.0, 3.0, _m["piedra"], "peldano")
		# Toldo de equipo sobre la puerta.
		l.cara([Lienzo.casilla(-0.86, Y1, 35.0), Lienzo.casilla(-0.24, Y1, 35.0), Lienzo.casilla(-0.24, Y1 + 0.30, 28.0),
			Lienzo.casilla(-0.86, Y1 + 0.30, 28.0)], _m["equipo"], "toldo")
		Construccion.cara_y(l, Y1 + 0.30, [Vector2(-0.86, 28.0), Vector2(-0.24, 28.0), Vector2(-0.24, 25.0), Vector2(-0.86, 25.0)],
			_m["equipo"], "toldo")


## Hogar y chimenea apoyados en el piñón derecho, hasta la altura `tope`.
func _chimenea(l: Lienzo, tope: float) -> void:
	for b: Array in CHIMENEA:
		var z1: float = minf(b[4], tope)
		if tope > b[3]:
			Edificio.caja(l, X1, b[0], b[1], b[2], b[3], z1, _m["piedra"], "chimenea")


func _terminado(l: Lienzo, i: int, bolas: int) -> void:
	_sala(l)
	_puerta_y_ventanas(l, true)
	for e: Array in [[X0, Y1], [X1, Y1]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 8.0), Lienzo.casilla(e[0], e[1], Z_MURO), 1.7, 1.7, _m["viga_lisa"], "esquina")
	Construccion.fronton(l, X1, Y0, Y1, Z_MURO, CUMBRE - 3.0, _m["piedra"])
	Construccion.tejado(l, X0 - ALERO, X1 + ALERO, Y0 - ALERO, Y1 + ALERO, Z_ALERO, CUMBRE, _m["tejado"], _m["viga_lisa"])
	_chimenea(l, 92.0)
	_hogar(l, i)
	if bolas > 0:
		Edificio.humo(l, Lienzo.casilla(0.40, HY + 0.14, 96.0), _m["humo"], i / 3.0, bolas, 6.0)
	elif bolas == 0:
		Edificio.humo(l, Lienzo.casilla(0.40, HY + 0.14, 96.0), _m["humo"], 0.0, 2)
	_yunque(l, 1.28, 0.64)
	Edificio.barril(l, 1.42, 1.04, _m["viga"], _m["agua"])
	_maniqui(l, 1.04, -0.98)
	_armero(l, 0.46, 1.14)
	_piedra_de_afilar(l, 0.06, 1.12)
	_carbon(l, -1.00, 1.08)
	Edificio.troncos(l, -0.50, 0.10, 1.34, _m["viga_lisa"], 2)
	Edificio.matas(l, [[-1.20, 1.12, 3.4], [-1.04, 1.18, 2.4], [0.90, 1.30, 2.8], [1.26, -1.0, 3.4], [1.28, -0.74, 2.4]],
		_m["mata"])


## Boca del hogar: arco oscuro, brasas y lenguas de fuego que cambian en cada fotograma.
func _hogar(l: Lienzo, i: int) -> void:
	Construccion.cara_x(l, HX + 0.004, Construccion.arco(HY, 0.30, 2.0, 25.0), _m["piedra_clara"], "hogar_arco")
	Construccion.cara_x(l, HX + 0.008, Construccion.arco(HY, 0.24, 2.0, 22.0), _m["vano"], "hogar_boca")
	Construccion.cara_x(l, HX + 0.012, Construccion.arco(HY, 0.17, 2.0, 13.0), _m["brasa"], "brasas")
	var alturas: Array = [[18.0, 11.0, 16.0, 10.0], [12.0, 18.0, 11.0, 16.0], [16.0, 12.0, 18.0, 11.0]]
	var a: Array = alturas[i % 3]
	for k in 4:
		var g: float = HY - 0.15 + 0.10 * k
		var h: float = a[k]
		l.elipsoide(Lienzo.casilla(HX + 0.02, g, 3.0 + h * 0.45), Basis(Vector3(2.8, 0, 0), Vector3(0, 2.2, 0), Vector3(0, 0, h * 0.62)),
			_m["brasa"], "llama")
	# Chispas que saltan del yunque.
	var chispas: Array = [[[1.12, 0.40, 34.0], [1.34, 0.76, 32.0], [1.20, 0.90, 37.0], [1.42, 0.52, 38.0]],
		[[1.34, 0.38, 36.0], [1.14, 0.78, 33.0], [1.40, 0.88, 36.0], [1.22, 0.50, 39.0]],
		[[1.24, 0.36, 32.0], [1.40, 0.70, 35.0], [1.12, 0.88, 34.0], [1.36, 0.54, 40.0]]]
	for c: Array in chispas[i % 3]:
		l.marca(Lienzo.casilla(c[0], c[1], c[2]), Color8(255, 214, 96))


func _yunque(l: Lienzo, gx: float, gy: float) -> void:
	_tocon(l, gx, gy)
	Edificio.caja(l, gx - 0.10, gx + 0.10, gy - 0.16, gy + 0.16, 13.0, 16.0, _m["hierro"], "yunque")
	Edificio.caja(l, gx - 0.06, gx + 0.06, gy - 0.10, gy + 0.10, 16.0, 19.0, _m["hierro"], "yunque")
	Edificio.caja(l, gx - 0.11, gx + 0.11, gy - 0.20, gy + 0.18, 19.0, 22.0, _m["hierro"], "yunque")
	l.capsula(Lienzo.casilla(gx, gy + 0.18, 20.5), Lienzo.casilla(gx, gy + 0.34, 20.5), 1.6, 0.5, _m["hierro"], "cuerno")


## Maniquí con peto, yelmo y sobrevesta de equipo.
func _maniqui(l: Lienzo, gx: float, gy: float) -> void:
	l.capsula(Lienzo.casilla(gx, gy, 2.0), Lienzo.casilla(gx, gy, 38.0), 1.3, 1.3, _m["viga_lisa"], "maniqui")
	l.capsula(Lienzo.casilla(gx, gy - 0.16, 28.0), Lienzo.casilla(gx, gy + 0.16, 28.0), 1.1, 1.1, _m["viga_lisa"], "maniqui")
	l.elipsoide(Lienzo.casilla(gx, gy, 24.0), Basis(Vector3(5.6, 0, 0), Vector3(0, 4.2, 0), Vector3(0, 0, 9.0)), _m["hierro"], "peto")
	Construccion.cara_x(l, gx + 0.07, [Vector2(gy - 0.12, 10.0), Vector2(gy + 0.12, 10.0), Vector2(gy + 0.10, 22.0),
		Vector2(gy - 0.10, 22.0)], _m["equipo"], "sobrevesta")
	l.elipsoide(Lienzo.casilla(gx, gy, 37.0), Basis(Vector3(3.4, 0, 0), Vector3(0, 3.2, 0), Vector3(0, 0, 4.6)), _m["hierro"], "yelmo")


## Armero de tres espadas, un hacha y un escudo de equipo, en el plano gy (la cara que mira al frente).
func _armero(l: Lienzo, gx: float, gy: float) -> void:
	for x: float in [0.0, 0.62]:
		l.capsula(Lienzo.casilla(gx + x, gy, 2.0), Lienzo.casilla(gx + x, gy, 30.0), 1.4, 1.4, _m["viga_lisa"], "armero")
	l.capsula(Lienzo.casilla(gx - 0.04, gy, 26.0), Lienzo.casilla(gx + 0.66, gy, 26.0), 1.2, 1.2, _m["viga_lisa"], "armero")
	for k in 3:
		var x: float = gx + 0.10 + k * 0.11
		l.capsula(Lienzo.casilla(x, gy + 0.03, 6.0), Lienzo.casilla(x, gy + 0.03, 28.0), 0.8, 0.4, _m["hierro"], "espada")
		l.capsula(Lienzo.casilla(x - 0.04, gy + 0.03, 23.0), Lienzo.casilla(x + 0.04, gy + 0.03, 23.0), 0.6, 0.6, _m["viga_lisa"], "guarda")
	l.capsula(Lienzo.casilla(gx + 0.46, gy + 0.03, 4.0), Lienzo.casilla(gx + 0.46, gy + 0.03, 27.0), 0.7, 0.7, _m["viga_lisa"], "hacha")
	l.elipsoide(Lienzo.casilla(gx + 0.46, gy + 0.04, 23.0), Basis(Vector3(3.6, 0, 0), Vector3(0, 0.6, 0), Vector3(0, 0, 4.6)), _m["hierro"], "hacha")
	Construccion.disco(l, true, gy + 0.05, gx + 0.31, 12.0, 5.0, _m["equipo"], "escudo", 10)


## Muela de afilar: disco de piedra en un bastidor de madera.
func _piedra_de_afilar(l: Lienzo, gx: float, gy: float) -> void:
	for x: float in [-0.14, 0.14]:
		l.capsula(Lienzo.casilla(gx + x, gy, 2.0), Lienzo.casilla(gx, gy, 12.0), 1.2, 1.2, _m["viga_lisa"], "bastidor")
	Construccion.disco(l, true, gy + 0.02, gx, 13.0, 7.5, _m["piedra"], "muela", 12)
	Construccion.disco(l, true, gy - 0.02, gx, 13.0, 7.5, _m["hierro"], "muela", 12)
	l.capsula(Lienzo.casilla(gx, gy, 13.0), Lienzo.casilla(gx - 0.16, gy, 17.0), 0.8, 0.8, _m["viga_lisa"], "manivela")


## Montón de carbón junto a la puerta.
func _carbon(l: Lienzo, gx: float, gy: float) -> void:
	for t: Array in [[0.0, 0.0, 4.4], [0.16, 0.10, 3.4], [-0.14, 0.08, 3.0]]:
		var r: float = t[2]
		l.elipsoide(Lienzo.casilla(gx + t[0], gy + t[1], 2.0 + r * 0.5), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.8)), _m["vano"], "carbon")
