extends RefCounted
## Torre de 2×2 casillas: fuste de sillería con tres hiladas escalonadas, puerta con arco y saeteras, matacanes bajo una
## plataforma con parapeto almenado, un arquero con el color del equipo y un estandarte en la esquina.
## `building/tower` son las cuatro fases de obra (solar, cimiento, fuste con andamio y grúa, terminada);
## `building/tower_anim` hace ondear el estandarte y cambia la postura del arquero. El lienzo es más alto que el de la casa.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Construccion := preload("res://art/codigo/lib/construccion.gd")

const TAMANO := Vector2i(128, 224)
const ANCLA := Vector2i(64, 192)
const HOJAS := {
	"building/tower_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/tower": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/tower": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_tower": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const BASE := 0.80 # zócalo
const Z_BASE := 16.0
const FUSTE := [[0.66, 16.0, 62.0], [0.64, 62.0, 100.0], [0.62, 100.0, 124.0]] # [medio lado, z0, z1]
const Z_VOLADO := 112.0 # parte baja de los matacanes
const Z_SUELO := 126.0 # cara de arriba de la plataforma
const VUELO := 0.82
const PLANO := 0.665 # plano de puertas y saeteras en la cara izquierda
const PLANO_D := 0.665

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/tower":
			var l := _lienzo()
			_torre(l, i, 0, 0)
			return l
		"building/tower_anim":
			var l := _lienzo()
			_torre(l, 3, i, 0)
			return l
		"ui/tower":
			var l := Lienzo.new(24, 24, Vector2(12, 20))
			l.escala = 0.092
			_torre(l, 3, 0, 2)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 41))
			l.escala = 0.15
			_torre(l, 3, 0, 1)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"piedra": l.material([Color8(58, 54, 60), Color8(104, 98, 100), Color8(152, 144, 134)], false, false,
			Texturas.silleria(8.0, 5.0)),
		"piedra_clara": l.material([Color8(104, 98, 100), Color8(152, 144, 134), Color8(188, 178, 160)], false, false,
			Texturas.silleria(6.0, 4.0)),
		"viga": l.material([Color8(50, 32, 22), Color8(88, 58, 34), Color8(126, 86, 50)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(50, 32, 22), Color8(88, 58, 34), Color8(126, 86, 50)]),
		"vano": l.material([Color8(30, 22, 26), Color8(52, 40, 42)]),
		"hierro": l.material([Color8(44, 46, 56), Color8(96, 102, 116), Color8(164, 172, 186)]),
		"piel": l.material([Color8(160, 108, 80), Color8(222, 170, 128)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false, Texturas.ruido(0.30, 0.25)),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3 (solar, cimiento, fuste con andamio, terminada). `i` es el fotograma de la animación y `bandera` 1 la hace
## más grande (iconos).
func _torre(l: Lienzo, fase: int, i: int, bandera: int) -> void:
	_materiales(l)
	match fase:
		0:
			_solar(l)
		1:
			_cimiento(l)
		2:
			_fuste_en_obra(l)
		_:
			_terminada(l, i, bandera)


func _piedras(l: Lienzo, lista: Array) -> void:
	for t: Array in lista:
		var r: float = t[2]
		l.elipsoide(Lienzo.casilla(t[0], t[1], 2.0 + r * 0.5), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.8)), _m["piedra"], "piedras")


func _solar(l: Lienzo) -> void:
	for e: Array in [[-0.70, -0.70], [0.70, -0.70], [-0.70, 0.70], [0.70, 0.70]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0], e[1], 24.0), 1.4, 1.4, _m["viga_lisa"], "estaca")
	for g: float in [-0.70, 0.70]:
		l.capsula(Lienzo.casilla(g, -0.70, 20.0), Lienzo.casilla(g, 0.70, 20.0), 0.6, 0.6, _m["viga_lisa"], "cuerda")
		l.capsula(Lienzo.casilla(-0.70, g, 20.0), Lienzo.casilla(0.70, g, 20.0), 0.6, 0.6, _m["viga_lisa"], "cuerda")
	Edificio.caja(l, -0.30, 0.30, -0.30, 0.30, 2.0, 4.0, _m["piedra"], "cimiento")
	_piedras(l, [[0.44, 0.50, 3.8], [0.62, 0.36, 3.0], [-0.52, 0.50, 3.4], [-0.20, -0.48, 2.8]])
	Edificio.troncos(l, -0.55, 0.20, 0.84, _m["viga_lisa"], 2)
	Edificio.matas(l, [[-0.88, 0.84, 3.0], [0.86, -0.84, 3.0], [0.84, 0.50, 2.4]], _m["mata"])
	Edificio.estandarte(l, -0.92, 0.92, 2.0, 40.0, _m["viga_lisa"], _m["equipo"], 0.40)


func _cimiento(l: Lienzo) -> void:
	Edificio.bloque(l, -BASE, BASE, 2.0, 10.0, _m["piedra"], "zocalo")
	Edificio.bloque(l, -0.72, 0.72, 10.0, 18.0, _m["piedra"], "zocalo")
	for e: Array in [[0.66, 0.66], [-0.66, 0.66], [0.66, -0.66], [-0.66, -0.66]]:
		Edificio.bloque_en(l, e[0], e[1], 0.10, 18.0, 28.0, _m["piedra"], "hilada")
	Edificio.caja(l, -0.66, 0.66, 0.56, 0.66, 18.0, 25.0, _m["piedra"], "hilada")
	Edificio.caja(l, 0.56, 0.66, -0.66, 0.66, 18.0, 25.0, _m["piedra"], "hilada")
	_piedras(l, [[0.30, 0.86, 3.8], [0.84, 0.30, 3.2], [-0.56, 0.86, 3.0], [-0.84, -0.40, 2.6]])
	Edificio.troncos(l, -0.50, 0.30, 0.92, _m["viga_lisa"], 3)
	_andamio(l, 36.0, 0.0)
	Edificio.matas(l, [[-0.90, 0.86, 3.0], [0.88, -0.86, 3.0]], _m["mata"])
	Edificio.estandarte(l, -0.92, 0.92, 2.0, 56.0, _m["viga_lisa"], _m["equipo"], 0.46)


func _fuste_en_obra(l: Lienzo) -> void:
	_fuste(l, false)
	_volado(l, false)
	_andamio(l, 112.0, 1.0)
	_grua(l)
	_piedras(l, [[0.30, 0.88, 3.8], [0.86, 0.46, 3.2], [-0.60, 0.88, 3.0]])
	Edificio.troncos(l, -0.50, 0.30, 0.94, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-0.90, 0.86, 3.0], [0.88, -0.86, 3.0]], _m["mata"])
	Edificio.estandarte(l, -0.92, 0.92, 2.0, 96.0, _m["viga_lisa"], _m["equipo"], 0.46)


## Andamio de postes y tablones contra la cara izquierda hasta la altura `tope`; `escalera` 1 añade la escalera.
func _andamio(l: Lienzo, tope: float, escalera: float) -> void:
	var y: float = 0.90
	var xs: Array = [-0.50, 0.50]
	for x: float in xs:
		l.capsula(Lienzo.casilla(x, y, 2.0), Lienzo.casilla(x, y, tope + 8.0), 1.3, 1.3, _m["viga_lisa"], "andamio")
	var z: float = 24.0
	while z < tope:
		l.capsula(Lienzo.casilla(xs[0] - 0.06, y, z), Lienzo.casilla(xs[1] + 0.06, y, z), 1.1, 1.1, _m["viga_lisa"], "andamio")
		Edificio.caja(l, xs[0] - 0.06, xs[1] + 0.06, 0.66, y, z, z + 2.0, _m["viga"], "tablon")
		z += 30.0
	if escalera > 0.0:
		for x: float in [0.16, 0.30]:
			l.capsula(Lienzo.casilla(x, y + 0.05, 2.0), Lienzo.casilla(x, y + 0.05, tope - 4.0), 0.9, 0.9, _m["viga_lisa"], "escalera")
		var q: float = 8.0
		while q < tope - 6.0:
			l.capsula(Lienzo.casilla(0.15, y + 0.05, q), Lienzo.casilla(0.31, y + 0.05, q), 0.6, 0.6, _m["viga_lisa"], "escalera")
			q += 8.0


## Grúa de obra: mástil en la esquina trasera con pluma, polea y un sillar colgado.
func _grua(l: Lienzo) -> void:
	l.capsula(Lienzo.casilla(0.84, -0.50, 2.0), Lienzo.casilla(0.84, -0.50, 142.0), 1.6, 1.6, _m["viga_lisa"], "grua")
	l.capsula(Lienzo.casilla(0.84, -0.50, 138.0), Lienzo.casilla(0.20, -0.50, 132.0), 1.4, 1.4, _m["viga_lisa"], "grua")
	l.capsula(Lienzo.casilla(0.84, -0.50, 118.0), Lienzo.casilla(0.46, -0.50, 133.0), 1.0, 1.0, _m["viga_lisa"], "grua")
	l.capsula(Lienzo.casilla(0.26, -0.50, 132.0), Lienzo.casilla(0.26, -0.50, 108.0), 0.5, 0.5, _m["hierro"], "cuerda")
	Edificio.caja(l, 0.18, 0.34, -0.58, -0.42, 98.0, 110.0, _m["piedra_clara"], "sillar")


func _fuste(l: Lienzo, acabado: bool) -> void:
	Edificio.bloque(l, -BASE, BASE, 2.0, 10.0, _m["piedra"], "zocalo")
	Edificio.bloque(l, -0.72, 0.72, 10.0, Z_BASE + 2.0, _m["piedra_clara"], "zocalo")
	for t: Array in FUSTE:
		Edificio.bloque(l, -t[0], t[0], t[1], t[2], _m["piedra"], "fuste")
		_esquinas(l, t[0], t[1], minf(t[2], Z_VOLADO + 2.0))
	# Impostas entre las hiladas.
	for z: float in [62.0, 100.0]:
		Edificio.bloque(l, -0.675, 0.675, z - 2.0, z + 2.0, _m["piedra_clara"], "imposta")
	if acabado:
		_puerta(l)
		for e: Array in [[true, -0.36, 66.0, 90.0], [true, 0.36, 66.0, 90.0], [false, -0.24, 84.0, 106.0], [false, 0.24, 58.0, 80.0]]:
			_saetera(l, e[0], e[1], e[2], e[3])
		_pendon(l)


## Sillares de esquina alternos (uno largo por una cara y otro corto por la otra) en las tres esquinas que se ven.
func _esquinas(l: Lienzo, m: float, z0: float, z1: float) -> void:
	for c: Array in [[1.0, 1.0], [-1.0, 1.0], [1.0, -1.0]]:
		var z: float = z0 + 1.0
		var k: int = 0
		while z + 7.0 <= z1:
			var largo: float = 0.22 if k % 2 == 0 else 0.09
			var corto: float = 0.09 if k % 2 == 0 else 0.22
			var cx: float = c[0] * m
			var cy: float = c[1] * m
			var a: float = cx - c[0] * largo
			var b: float = cx + c[0] * 0.03
			var d: float = cy - c[1] * corto
			var e: float = cy + c[1] * 0.03
			Edificio.caja(l, minf(a, b), maxf(a, b), minf(d, e), maxf(d, e), z, z + 7.0, _m["piedra_clara"], "esquina")
			z += 8.0
			k += 1


## Pendón de equipo colgado de una barra sobre la puerta, en la cara izquierda.
func _pendon(l: Lienzo) -> void:
	Construccion.cara_y(l, PLANO + 0.012, [Vector2(-0.15, 98.0), Vector2(0.15, 98.0), Vector2(0.15, 66.0), Vector2(0.0, 58.0),
		Vector2(-0.15, 66.0)], _m["equipo"], "pendon")
	l.capsula(Lienzo.casilla(-0.20, PLANO + 0.03, 99.0), Lienzo.casilla(0.20, PLANO + 0.03, 99.0), 1.0, 1.0, _m["viga_lisa"], "barra")


## Puerta con arco, de madera con herrajes, en la cara izquierda.
func _puerta(l: Lienzo) -> void:
	Construccion.cara_y(l, PLANO, Construccion.arco(0.0, 0.24, 2.0, 38.0), _m["piedra_clara"], "dintel")
	Construccion.cara_y(l, PLANO + 0.01, Construccion.arco(0.0, 0.18, 2.0, 35.0), _m["viga"], "puerta")
	for z: float in [12.0, 24.0]:
		l.capsula(Lienzo.casilla(-0.17, PLANO + 0.03, z), Lienzo.casilla(0.17, PLANO + 0.03, z), 0.7, 0.7, _m["hierro"], "herraje")
	l.capsula(Lienzo.casilla(0.0, PLANO + 0.03, 3.0), Lienzo.casilla(0.0, PLANO + 0.03, 31.0), 0.6, 0.6, _m["vano"], "juntura")
	l.elipsoide(Lienzo.casilla(0.10, PLANO + 0.04, 17.0), Basis(Vector3(1.4, 0, 0), Vector3(0, 0.6, 0), Vector3(0, 0, 1.4)),
		_m["hierro"], "aldaba")


## Saetera: rendija con arco y dintel claro, en la cara izquierda o en la derecha.
func _saetera(l: Lienzo, izquierda: bool, u: float, z0: float, z1: float) -> void:
	var marco: Array = Construccion.arco(u, 0.07, z0 - 2.0, z1 + 2.0, 6)
	var hueco: Array = Construccion.arco(u, 0.04, z0, z1, 6)
	if izquierda:
		Construccion.cara_y(l, PLANO, marco, _m["piedra_clara"], "saetera_marco")
		Construccion.cara_y(l, PLANO + 0.01, hueco, _m["vano"], "saetera")
	else:
		Construccion.cara_x(l, PLANO_D, marco, _m["piedra_clara"], "saetera_marco")
		Construccion.cara_x(l, PLANO_D + 0.01, hueco, _m["vano"], "saetera")


## Matacanes y plataforma: ménsulas bajo una losa que vuela sobre el fuste. Sin acabar solo lleva la losa.
func _volado(l: Lienzo, acabado: bool) -> void:
	for u: float in [-0.50, -0.25, 0.0, 0.25, 0.50]:
		Edificio.caja(l, u - 0.07, u + 0.07, 0.60, 0.80, Z_VOLADO, Z_SUELO - 4.0, _m["piedra"], "mensula")
		Edificio.caja(l, 0.60, 0.80, u - 0.07, u + 0.07, Z_VOLADO, Z_SUELO - 4.0, _m["piedra"], "mensula")
	Edificio.bloque(l, -VUELO, VUELO, Z_SUELO - 4.0, Z_SUELO, _m["piedra_clara"], "losa")
	if acabado:
		var a: float = 0.80
		var b: float = 0.68
		Edificio.caja(l, -a, a, b, a, Z_SUELO, Z_SUELO + 8.0, _m["piedra"], "parapeto")
		Edificio.caja(l, b, a, -a, a, Z_SUELO, Z_SUELO + 8.0, _m["piedra"], "parapeto")
		Edificio.caja(l, -a, a, -a, -b, Z_SUELO, Z_SUELO + 8.0, _m["piedra"], "parapeto")
		Edificio.caja(l, -a, -b, -a, a, Z_SUELO, Z_SUELO + 8.0, _m["piedra"], "parapeto")
		Construccion.almenas(l, -a, a, -a, a, Z_SUELO + 8.0, 11.0, _m["piedra_clara"], 0.32, 0.16, 0.12)


func _terminada(l: Lienzo, i: int, bandera: int) -> void:
	_fuste(l, true)
	_volado(l, true)
	_arquero(l, -0.04, -0.06, i)
	_estandarte(l, i, bandera)
	_piedras(l, [[0.36, 0.90, 3.4], [0.90, 0.40, 3.0], [-0.62, 0.90, 2.6]])
	Edificio.matas(l, [[-0.90, 0.86, 3.2], [-0.76, 0.92, 2.2], [0.90, -0.84, 3.2], [0.92, 0.70, 2.4]], _m["mata"])


func _estandarte(l: Lienzo, i: int, bandera: int) -> void:
	var tope: float = 184.0 if bandera == 0 else 190.0
	l.capsula(Lienzo.casilla(-0.76, 0.76, Z_SUELO + 6.0), Lienzo.casilla(-0.76, 0.76, tope), 1.3, 1.3, _m["viga_lisa"], "mastil")
	l.elipsoide(Lienzo.casilla(-0.76, 0.76, tope + 1.0), Basis(Vector3(1.8, 0, 0), Vector3(0, 1.8, 0), Vector3(0, 0, 1.8)),
		_m["hierro"], "remate")
	var alto: float = [22.0, 40.0, 56.0][bandera]
	var largo: float = [0.86, 1.40, 1.80][bandera]
	Construccion.bandera(l, -0.76, 0.78, tope - 1.0, largo, alto, i * 2.1, _m["equipo"], 7, 3.0, 0.5)


## Arquero con casco y arco; en cada fotograma tensa o suelta la cuerda.
func _arquero(l: Lienzo, gx: float, gy: float, i: int) -> void:
	var z: float = Z_SUELO
	l.elipsoide(Lienzo.casilla(gx, gy, z + 7.0), Basis(Vector3(4.2, 0, 0), Vector3(0, 3.2, 0), Vector3(0, 0, 8.0)), _m["equipo"], "arquero")
	l.elipsoide(Lienzo.casilla(gx, gy, z + 15.0), Basis(Vector3(2.6, 0, 0), Vector3(0, 2.4, 0), Vector3(0, 0, 3.0)), _m["piel"], "arquero")
	l.elipsoide(Lienzo.casilla(gx, gy, z + 18.0), Basis(Vector3(3.0, 0, 0), Vector3(0, 2.7, 0), Vector3(0, 0, 2.6)), _m["hierro"], "casco")
	var tensa: float = [0.0, 0.05, 0.10][i % 3]
	var arco_x: float = gx + 0.22
	l.capsula(Lienzo.casilla(arco_x, gy + 0.05, z + 4.0), Lienzo.casilla(arco_x + 0.05, gy + 0.05, z + 11.0), 0.9, 0.9, _m["viga_lisa"], "arco")
	l.capsula(Lienzo.casilla(arco_x + 0.05, gy + 0.05, z + 11.0), Lienzo.casilla(arco_x, gy + 0.05, z + 18.0), 0.9, 0.9, _m["viga_lisa"], "arco")
	l.capsula(Lienzo.casilla(arco_x - tensa, gy + 0.05, z + 11.0), Lienzo.casilla(arco_x, gy + 0.05, z + 4.0), 0.4, 0.4, _m["vano"], "cuerda")
	l.capsula(Lienzo.casilla(arco_x - tensa, gy + 0.05, z + 11.0), Lienzo.casilla(arco_x, gy + 0.05, z + 18.0), 0.4, 0.4, _m["vano"], "cuerda")
