extends RefCounted
## Aserradero de 2×2 casillas: cobertizo abierto de postes y tablas con tejado de madera, caballete con un tronco y su sierra,
## pila de tablones, montón de troncos, hacha en un tocón, barril y serrín. Mismos helpers y nivel de detalle que la casa.
## `building/lumber_camp` son las cuatro fases de obra: solar, postes y plataforma, armazón con tejado a medias y terminado.
## `building/lumber_camp_anim` mueve la sierra y deja caer serrín. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/lumber_camp": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/lumber_camp_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/lumber_camp": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_lumber_camp": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const ALERO := 0.86
const Z_ALERO := 56.0
const CUMBRE := 86.0
const POSTE := 0.66

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/lumber_camp":
			var l := _lienzo()
			_campamento(l, i, 0.0, true)
			return l
		"building/lumber_camp_anim":
			var l := _lienzo()
			_campamento(l, 3, i / 3.0, true)
			return l
		"ui/lumber_camp":
			var l := Lienzo.new(24, 24, Vector2(12, 18))
			l.escala = 0.14
			_campamento(l, 3, 0.0, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 34))
			l.escala = 0.30
			_campamento(l, 3, 0.0, false)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


func _materiales(l: Lienzo) -> void:
	_m = {
		"tierra": l.material([Color8(88, 60, 36), Color8(122, 88, 52), Color8(156, 116, 70)], false, false, Texturas.ruido(0.16)),
		"piedra": l.material([Color8(70, 66, 66), Color8(114, 110, 106), Color8(166, 162, 152)], false, false,
			Texturas.silleria(8.0, 5.0)),
		"tabla": l.material([Color8(92, 60, 36), Color8(130, 88, 52), Color8(176, 128, 76), Color8(206, 158, 98)],
			false, false, Texturas.tablas(3.0)),
		"viga": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)]),
		"tejado": l.material([Color8(84, 40, 30), Color8(128, 64, 40), Color8(166, 92, 52), Color8(204, 128, 72)],
			false, false, Texturas.tablas(2.0)),
		"corte": l.material([Color8(176, 128, 76), Color8(214, 168, 104), Color8(236, 202, 140)]),
		"serrin": l.material([Color8(176, 136, 84), Color8(214, 176, 112), Color8(236, 206, 148)], false, false,
			Texturas.ruido(0.20)),
		"vano": l.material([Color8(32, 24, 28), Color8(54, 42, 44)]),
		"hierro": l.material([Color8(60, 62, 70), Color8(110, 114, 124), Color8(176, 180, 190)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3 (solar, postes, armazón, terminado); `t` (0..1) mueve la sierra y el serrín en la animación.
func _campamento(l: Lienzo, fase: int, t: float, con_bandera: bool) -> void:
	_materiales(l)
	Edificio.bloque(l, -0.88, 0.88, 0.0, 2.0, _m["tierra"], "suelo")
	match fase:
		0:
			_solar(l)
		1:
			_postes(l)
		2:
			_armazon(l)
		_:
			_terminado(l, t, con_bandera)
	if con_bandera:
		Edificio.estandarte(l, -0.84, 0.84, 2.0, 54.0 if fase >= 2 else 40.0, _m["viga_lisa"], _m["equipo"], 0.30)


func _solar(l: Lienzo) -> void:
	# Estacas en las esquinas, piedras de cimiento, troncos por desbastar y un tocón con el hacha clavada.
	for e: Array in [[-0.58, -0.58], [0.58, -0.58], [-0.58, 0.58], [0.58, 0.58]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0], e[1], 18.0), 1.3, 1.3, _m["viga_lisa"], "estaca")
	for e: Array in [[-0.58, 0.0], [0.58, 0.0]]:
		Edificio.caja(l, e[0] - 0.12, e[0] + 0.12, -0.12, 0.12, 2.0, 5.0, _m["piedra"], "cimiento")
	Edificio.troncos(l, -0.50, 0.12, 0.30, _m["viga_lisa"], 3)
	Edificio.troncos(l, -0.30, 0.36, -0.30, _m["viga_lisa"], 2)
	_tocon(l, 0.30, 0.52)
	_manchas(l, [[-0.10, 0.62, 3.0], [0.20, 0.10, 2.6], [-0.30, -0.10, 2.2]])
	Edificio.matas(l, [[-0.74, 0.80, 3.0], [-0.62, 0.84, 2.2], [0.80, -0.62, 3.0]], _m["mata"])


func _postes(l: Lienzo) -> void:
	# Plataforma de tablas, cuatro postes con la solera y el muro del fondo a medias.
	Edificio.caja(l, -0.70, 0.70, -0.70, 0.70, 2.0, 4.0, _m["tabla"], "plataforma")
	_cuatro_postes(l, 34.0)
	Edificio.caja(l, -0.70, 0.70, -0.70, -0.62, 4.0, 22.0, _m["tabla"], "muro")
	_travesanos(l, 32.0)
	_manchas(l, [[0.10, 0.80, 2.6]])
	Edificio.troncos(l, -0.55, 0.05, 0.88, _m["viga_lisa"], 3)
	_tocon(l, 0.50, 0.84)
	Edificio.matas(l, [[-0.78, 0.86, 2.6], [0.88, -0.58, 3.0]], _m["mata"])


func _armazon(l: Lienzo) -> void:
	Edificio.caja(l, -0.70, 0.70, -0.70, 0.70, 2.0, 4.0, _m["tabla"], "plataforma")
	_cuatro_postes(l, Z_ALERO - 2.0)
	_fondo(l, 34.0)
	_travesanos(l, Z_ALERO - 4.0)
	_caballete(l, -0.12, -0.10, false, 0.0)
	# Tejado solo en cabrios, con un tramo de tablas colocado.
	Edificio.cabrios(l, ALERO, Z_ALERO, CUMBRE, _m["viga_lisa"], [-0.80, -0.40, 0.0, 0.40, 0.80])
	Edificio.franja(l, ALERO, Z_ALERO, CUMBRE, -0.86, -0.10, 0.0, 0.34, _m["tejado"])
	Edificio.troncos(l, -0.55, 0.05, 0.88, _m["viga_lisa"], 3)
	_tablones(l, 0.34, 0.88, 2)
	_manchas(l, [[0.10, 0.80, 2.6]])
	Edificio.matas(l, [[-0.78, 0.86, 2.6], [0.88, -0.58, 3.0]], _m["mata"])


func _terminado(l: Lienzo, t: float, con_serrin: bool) -> void:
	Edificio.caja(l, -0.70, 0.70, -0.70, 0.70, 2.0, 4.0, _m["tabla"], "plataforma")
	_cuatro_postes(l, Z_ALERO - 2.0)
	_fondo(l, Z_ALERO - 6.0)
	_travesanos(l, Z_ALERO - 4.0)
	_pila_interior(l)
	_caballete(l, -0.12, -0.10, true, t)
	Edificio.tejado(l, ALERO, Z_ALERO, CUMBRE, Z_ALERO, _m["tejado"], _m["viga_lisa"], _m["tabla"])
	# Sombra del alero sobre la parte alta de los postes.
	l.cara([Lienzo.casilla(-0.70, 0.725, Z_ALERO - 6.0), Lienzo.casilla(0.70, 0.725, Z_ALERO - 6.0),
		Lienzo.casilla(0.70, 0.725, Z_ALERO), Lienzo.casilla(-0.70, 0.725, Z_ALERO)], _m["vano"], "alero")
	Edificio.troncos(l, -0.70, 0.00, 0.90, _m["viga_lisa"], 3)
	Edificio.troncos(l, -0.62, -0.10, 0.90, _m["viga_lisa"], 3)
	_tablones(l, 0.34, 0.90, 4)
	_tocon(l, 0.60, 0.88)
	Edificio.barril(l, 0.86, 0.50, _m["viga"], _m["vano"])
	_manchas(l, [[0.00, 0.80, 3.0], [0.20, 0.70, 2.4], [-0.20, 0.02, 3.0]])
	Edificio.matas(l, [[-0.82, 0.88, 3.4], [-0.72, 0.92, 2.4], [0.88, -0.52, 3.4], [0.90, -0.34, 2.4]], _m["mata"])
	if con_serrin:
		_serrin(l, t)


func _cuatro_postes(l: Lienzo, alto: float) -> void:
	for e: Array in [[-POSTE, -POSTE], [POSTE, -POSTE], [-POSTE, POSTE], [POSTE, POSTE]]:
		Edificio.bloque_en(l, e[0], e[1], 0.07, 4.0, alto, _m["viga"], "poste")


func _travesanos(l: Lienzo, z: float) -> void:
	for s: float in [-POSTE, POSTE]:
		l.capsula(Lienzo.casilla(-POSTE, s, z), Lienzo.casilla(POSTE, s, z), 1.7, 1.7, _m["viga_lisa"], "solera")
		l.capsula(Lienzo.casilla(s, -POSTE, z), Lienzo.casilla(s, POSTE, z), 1.7, 1.7, _m["viga_lisa"], "solera")
	# Riostras en la esquina de delante.
	l.capsula(Lienzo.casilla(POSTE, POSTE, z - 10.0), Lienzo.casilla(POSTE - 0.20, POSTE, z), 1.1, 1.1, _m["viga_lisa"], "riostra")
	l.capsula(Lienzo.casilla(POSTE, POSTE, z - 10.0), Lienzo.casilla(POSTE, POSTE - 0.20, z), 1.1, 1.1, _m["viga_lisa"], "riostra")


## Muros de tablas del fondo y del costado trasero, vistos entre los postes.
func _fondo(l: Lienzo, alto: float) -> void:
	Edificio.caja(l, -0.70, 0.70, -0.70, -0.62, 4.0, alto, _m["tabla"], "muro")
	Edificio.caja(l, -0.70, -0.62, -0.70, 0.70, 4.0, alto, _m["tabla"], "muro")


func _tocon(l: Lienzo, gx: float, gy: float) -> void:
	l.torno(Lienzo.casilla(gx, gy, 2.0), Basis.IDENTITY, [[0.0, 4.4, 4.4], [7.0, 4.0, 4.0]], _m["viga"], "tocon")
	l.elipsoide(Lienzo.casilla(gx, gy, 9.0), Basis(Vector3(3.8, 0, 0), Vector3(0, 3.8, 0), Vector3(0, 0, 0.7)), _m["corte"], "tocon")
	# Hacha clavada: mango inclinado y hoja de hierro.
	l.capsula(Lienzo.casilla(gx, gy, 9.0), Lienzo.casilla(gx + 0.05, gy - 0.02, 24.0), 0.9, 0.9, _m["viga_lisa"], "hacha")
	l.elipsoide(Lienzo.casilla(gx + 0.07, gy - 0.02, 23.0), Basis(Vector3(2.6, 0, 0), Vector3(0, 0.8, 0), Vector3(0, 0, 3.0)),
		_m["hierro"], "hacha")


## Pila de tablones, en capas de tablas claras con el corte a la vista.
func _tablones(l: Lienzo, gx: float, gy: float, capas: int) -> void:
	for k in capas:
		var z0: float = 2.0 + k * 2.8
		Edificio.caja(l, gx - 0.18 + k * 0.01, gx + 0.18 - k * 0.01, gy - 0.07, gy + 0.07, z0, z0 + 2.6, _m["tabla"], "tablones")
		Edificio.caja(l, gx + 0.16 - k * 0.01, gx + 0.18 - k * 0.01, gy - 0.07, gy + 0.07, z0, z0 + 2.6, _m["corte"], "tablones")


## Troncos y tablas apilados al fondo del cobertizo, a la vista entre los postes.
func _pila_interior(l: Lienzo) -> void:
	Edificio.troncos(l, -0.56, 0.20, -0.50, _m["viga_lisa"], 3)
	Edificio.troncos(l, -0.56, 0.10, -0.36, _m["viga_lisa"], 2)
	Edificio.caja(l, 0.30, 0.56, -0.58, -0.30, 4.0, 8.0, _m["tabla"], "tablones")
	Edificio.caja(l, 0.34, 0.54, -0.56, -0.32, 8.0, 11.5, _m["tabla"], "tablones")


## Caballete en X con un tronco encima; con `sierra` dibuja la sierra de dos manos que va y viene con `t`.
func _caballete(l: Lienzo, gx: float, gy: float, sierra: bool, t: float) -> void:
	for s: float in [-0.30, 0.30]:
		for d: float in [-1.0, 1.0]:
			l.capsula(Lienzo.casilla(gx + s - 0.06 * d, gy + 0.18, 4.0), Lienzo.casilla(gx + s + 0.03 * d, gy, 17.0),
				1.3, 1.3, _m["viga_lisa"], "caballete")
			l.capsula(Lienzo.casilla(gx + s - 0.06 * d, gy - 0.18, 4.0), Lienzo.casilla(gx + s + 0.03 * d, gy, 17.0),
				1.3, 1.3, _m["viga_lisa"], "caballete")
	l.capsula(Lienzo.casilla(gx - 0.40, gy, 18.0), Lienzo.casilla(gx + 0.40, gy, 18.0), 4.2, 4.2, _m["viga_lisa"], "tronco")
	l.elipsoide(Lienzo.casilla(gx + 0.40, gy, 18.0), Basis(Vector3(0.7, 0, 0), Vector3(0, 4.2, 0), Vector3(0, 0, 4.2)),
		_m["corte"], "tronco")
	if sierra:
		var sx: float = gx + 0.14 * sin(t * TAU)
		# Hoja de hierro a lo largo de gx con un mango de madera en cada punta.
		l.capsula(Lienzo.casilla(sx - 0.26, gy + 0.05, 24.0), Lienzo.casilla(sx + 0.26, gy + 0.05, 24.0), 0.8, 0.8,
			_m["hierro"], "sierra")
		for e: float in [-0.26, 0.26]:
			l.capsula(Lienzo.casilla(sx + e, gy + 0.05, 24.0), Lienzo.casilla(sx + e, gy + 0.05, 31.0), 1.0, 1.0,
				_m["viga_lisa"], "sierra")


func _manchas(l: Lienzo, lista: Array) -> void:
	for m: Array in lista:
		var r: float = m[2]
		l.elipsoide(Lienzo.casilla(m[0], m[1], 2.0 + r * 0.3), Basis(Vector3(r * 1.5, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.4)), _m["serrin"], "serrin")


## Virutas y serrín que caen del corte; `t` las baja y las repite en el bucle.
func _serrin(l: Lienzo, t: float) -> void:
	for k in 3:
		var f: float = fposmod(t + k / 3.0, 1.0)
		var gx: float = -0.12 + 0.09 * k - 0.10
		var z: float = 16.0 - 12.0 * f
		l.marca(Lienzo.casilla(gx, -0.06 + 0.03 * k, z), Color8(236, 206, 148))
		l.marca(Lienzo.casilla(gx + 0.05, -0.04, z + 2.0 - 2.0 * f), Color8(214, 176, 112))
