extends RefCounted
## Piezas compartidas de murallas y puertas de piedra, medidas desde el centro de una casilla.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
]
const DEFAULT_PATTERN := (1 << 2) | (1 << 6)


static func dibujar(l: Lienzo, puerta: bool, fase: int, uniones: int) -> void:
	var m := _materiales(l)
	match fase:
		0:
			_solar(l, m)
		1:
			_cimiento(l, m)
		2:
			_obra(l, puerta, uniones, m)
		_:
			_terminada(l, puerta, uniones, m)


static func _materiales(l: Lienzo) -> Dictionary:
	return {
		"piedra": l.material([Color8(48, 48, 54), Color8(86, 88, 92), Color8(128, 130, 130), Color8(170, 168, 158)],
			false, false, Texturas.silleria(7.0, 4.0)),
		"clara": l.material([Color8(82, 82, 84), Color8(130, 130, 126), Color8(184, 180, 166)],
			false, false, Texturas.silleria(6.0, 3.0)),
		"madera": l.material([Color8(46, 30, 22), Color8(86, 56, 34), Color8(132, 90, 50)],
			false, false, Texturas.tablas(4.0)),
		"hierro": l.material([Color8(44, 46, 52), Color8(100, 106, 112), Color8(166, 170, 168)]),
		"oscuro": l.material([Color8(28, 26, 28), Color8(48, 44, 44)]),
		"equipo": l.material_equipo(),
	}


static func _solar(l: Lienzo, m: Dictionary) -> void:
	for x: float in [-0.40, 0.40]:
		for y: float in [-0.40, 0.40]:
			l.capsula(Lienzo.casilla(x, y, 2.0), Lienzo.casilla(x, y, 19.0), 1.0, 1.0, m["madera"], "estaca")
	for x: float in [-0.40, 0.40]:
		l.capsula(Lienzo.casilla(x, -0.40, 17.0), Lienzo.casilla(x, 0.40, 17.0), 0.45, 0.45, m["madera"], "cuerda")
	for y: float in [-0.40, 0.40]:
		l.capsula(Lienzo.casilla(-0.40, y, 17.0), Lienzo.casilla(0.40, y, 17.0), 0.45, 0.45, m["madera"], "cuerda")
	for roca: Array in [[-0.24, 0.12, 4.0], [0.30, 0.32, 3.2], [0.44, -0.32, 2.8], [-0.48, -0.28, 2.6]]:
		var r: float = roca[2]
		l.elipsoide(Lienzo.casilla(roca[0], roca[1], r), Basis(Vector3(r, 0, 0), Vector3(0, r * 0.8, 0),
			Vector3(0, 0, r * 0.7)), m["piedra"], "sillar_suelto")
	Edificio.bloque_en(l, 0.0, 0.0, 0.18, 2.0, 6.0, m["piedra"], "cimiento")
	Edificio.estandarte(l, -0.30, -0.42, 3.0, 26.0, m["madera"], m["equipo"], 0.16)


static func _cimiento(l: Lienzo, m: Dictionary) -> void:
	Edificio.bloque(l, -0.30, 0.30, 2.0, 10.0, m["piedra"], "cimiento")
	Edificio.bloque_en(l, 0.0, 0.0, 0.26, 10.0, 17.0, m["clara"], "sillar")
	Edificio.bloque_en(l, -0.24, 0.20, 0.08, 2.0, 7.0, m["piedra"], "runa")
	Edificio.bloque_en(l, 0.25, -0.20, 0.07, 2.0, 6.0, m["piedra"], "runa")
	_andamio(l, 24.0, m)
	Edificio.estandarte(l, -0.30, -0.42, 13.0, 34.0, m["madera"], m["equipo"], 0.16)


static func _obra(l: Lienzo, puerta: bool, uniones: int, m: Dictionary) -> void:
	_cimiento(l, m)
	_brazos(l, puerta, uniones if uniones != 0 else DEFAULT_PATTERN, 12.0, 25.0, m)
	for x: float in [-0.28, 0.28]:
		l.capsula(Lienzo.casilla(x, 0.52, 6.0), Lienzo.casilla(x, 0.52, 42.0), 1.1, 1.1, m["madera"], "andamio")
	for z: float in [21.0, 35.0]:
		l.capsula(Lienzo.casilla(-0.33, 0.52, z), Lienzo.casilla(0.33, 0.52, z), 0.9, 0.9, m["madera"], "andamio")
	Edificio.estandarte(l, -0.30, -0.46, 25.0, 43.0, m["madera"], m["equipo"], 0.20)


static func _terminada(l: Lienzo, puerta: bool, uniones: int, m: Dictionary) -> void:
	var pattern: int = uniones if uniones != 0 else DEFAULT_PATTERN
	Edificio.bloque(l, -0.30, 0.30, 2.0, 9.0, m["piedra"], "cimiento")
	_brazos(l, puerta, pattern, 8.0, 27.0 if puerta else 25.0, m)
	Edificio.bloque_en(l, 0.0, 0.0, 0.12, 8.0, 29.0, m["piedra"], "machon")
	Edificio.bloque_en(l, 0.0, 0.0, 0.18, 30.0, 35.0, m["clara"], "almena")
	for d: int in DIRECTIONS.size():
		if (pattern & (1 << d)) == 0:
			continue
		var dir: Vector2i = DIRECTIONS[d]
		var diagonal: bool = absi(dir.x) == 1 and absi(dir.y) == 1
		if not diagonal:
			Edificio.bloque_en(l, dir.x * 0.43, dir.y * 0.43, 0.075, 29.0, 35.0, m["clara"], "remate")
	if puerta:
		_porton(l, m)
	else:
		for x: float in [-0.46, 0.0, 0.46]:
			Edificio.bloque_en(l, x, 0.03, 0.085, 30.0, 36.0, m["clara"], "almena")
		Edificio.estandarte(l, -0.30, -0.44, 25.0, 49.0, m["madera"], m["equipo"], 0.28)
		Edificio.hueco(l, true, 0.0, 0.24, 15.0, 28.0, m["equipo"], "insignia", 0.12)
	Edificio.matas(l, [[-0.42, 0.35, 2.0], [0.40, -0.32, 1.8]], m["clara"])


static func _brazos(l: Lienzo, puerta: bool, uniones: int, z0: float, z1: float, m: Dictionary) -> void:
	for d: int in DIRECTIONS.size():
		if (uniones & (1 << d)) == 0:
			continue
		var v: Vector2i = DIRECTIONS[d]
		var reach: float = 0.21 if absi(v.x) == 1 and absi(v.y) == 1 else 0.27
		var center := Lienzo.casilla(v.x * 0.25, v.y * 0.25, (z0 + z1) * 0.5)
		var longitudinal := Lienzo.casilla(v.x * reach, v.y * reach, 0.0)
		var crosswise := Lienzo.casilla(-v.y * 0.105, v.x * 0.105, 0.0)
		var vertical := Lienzo.casilla(0.0, 0.0, (z1 - z0) * 0.5)
		l.caja(center, Basis(longitudinal, crosswise, vertical), m["piedra"], "tramo")
		var cap_center := Lienzo.casilla(v.x * 0.25, v.y * 0.25, z1 + 1.5)
		l.caja(cap_center, Basis(longitudinal, Lienzo.casilla(-v.y * 0.12, v.x * 0.12, 0.0),
			Lienzo.casilla(0.0, 0.0, 2.5)), m["clara"], "coronacion")
		if not puerta and (absi(v.x) == 0 or absi(v.y) == 0):
			var merlon := Lienzo.casilla(v.x * 0.42, v.y * 0.42, z1 + 5.0)
			l.caja(merlon, Basis(Lienzo.casilla(v.x * 0.07, v.y * 0.07, 0.0),
				Lienzo.casilla(-v.y * 0.11, v.x * 0.11, 0.0), Lienzo.casilla(0.0, 0.0, 3.0)),
				m["clara"], "almena")


static func _porton(l: Lienzo, m: Dictionary) -> void:
	Edificio.bloque_en(l, -0.34, 0.08, 0.10, 8.0, 31.0, m["clara"], "jamba")
	Edificio.bloque_en(l, 0.34, 0.08, 0.10, 8.0, 31.0, m["clara"], "jamba")
	Edificio.bloque_en(l, 0.0, 0.08, 0.34, 27.0, 34.0, m["clara"], "dintel")
	Edificio.bloque_en(l, 0.0, 0.12, 0.25, 9.0, 27.0, m["madera"], "hoja")
	Edificio.hueco(l, true, 0.0, 0.22, 14.0, 30.0, m["equipo"], "emblema", 0.39)
	for z: float in [13.0, 21.0]:
		Edificio.caja(l, -0.24, 0.24, 0.235, 0.245, z, z + 1.5, m["hierro"], "herrajes")
	l.capsula(Lienzo.casilla(0.0, 0.255, 11.0), Lienzo.casilla(0.0, 0.255, 25.0), 0.65, 0.65, m["oscuro"], "juntura")
	l.elipsoide(Lienzo.casilla(0.18, 0.27, 19.0), Basis(Vector3(1.6, 0, 0), Vector3(0, 0.5, 0), Vector3(0, 0, 1.6)),
		m["hierro"], "aldaba")
	Edificio.estandarte(l, -0.48, -0.38, 29.0, 48.0, m["madera"], m["equipo"], 0.18)


static func _andamio(l: Lienzo, z1: float, m: Dictionary) -> void:
	for x: float in [-0.30, 0.30]:
		l.capsula(Lienzo.casilla(x, 0.52, 5.0), Lienzo.casilla(x, 0.52, z1), 1.0, 1.0, m["madera"], "andamio")
	for z: float in [18.0, 32.0]:
		l.capsula(Lienzo.casilla(-0.34, 0.52, z), Lienzo.casilla(0.34, 0.52, z), 0.8, 0.8, m["madera"], "andamio")
