extends RefCounted
## Casa de 2×2 casillas: cabaña de entramado con zócalo de piedra, tejado de paja, chimenea con humo, puerta y ventanas.
## `building/house` son las cuatro fases de obra (feature 016): solar, cimientos y muros bajos, estructura con cabrios y
## casa terminada. El suelo es el mismo en las cuatro. `building/house_anim` anima el humo. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")

const TAMANO := Vector2i(128, 160)
const ANCLA := Vector2i(64, 128)
const HOJAS := {
	"building/house": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/house_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/house": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_house": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const ALERO := 0.86
const Z_ALERO := 34.0
const CUMBRE := 74.0
const Z_MURO := 38.0
const CHIMENEA := Vector2(-0.30, -0.42)
const Z_CHIMENEA := 92.0

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/house":
			var l := _lienzo()
			_casa(l, i, 0.0, 0, true)
			return l
		"building/house_anim":
			var l := _lienzo()
			_casa(l, 3, i / 3.0, 4, true)
			return l
		"ui/house":
			var l := Lienzo.new(24, 24, Vector2(12, 18))
			l.escala = 0.14
			_casa(l, 3, 0.0, -1, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 34))
			l.escala = 0.30
			_casa(l, 3, 0.0, -1, false)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


## Materiales: pocos tonos y compartidos entre piezas, para quedarse en los 32 colores del asset.
func _materiales(l: Lienzo) -> void:
	_m = {
		"tierra": l.material([Color8(88, 60, 36), Color8(122, 88, 52), Color8(156, 116, 70)], false, false, Texturas.ruido(0.16)),
		"piedra": l.material([Color8(70, 66, 66), Color8(114, 110, 106), Color8(166, 162, 152)], false, false,
			Texturas.silleria(8.0, 5.0)),
		"cal": l.material([Color8(150, 124, 88), Color8(190, 164, 118), Color8(218, 196, 150), Color8(236, 220, 182)],
			false, false, Texturas.ruido(0.05)),
		"viga": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)], false, false, Texturas.tablas(4.0)),
		"viga_lisa": l.material([Color8(54, 34, 22), Color8(92, 60, 36), Color8(130, 88, 52)]),
		"paja": l.material([Color8(120, 84, 34), Color8(170, 126, 52), Color8(210, 166, 76), Color8(236, 204, 112)],
			false, false, Texturas.paja(2.0, 6.0)),
		"vano": l.material([Color8(32, 24, 28), Color8(54, 42, 44)]),
		"mata": l.material([Color8(36, 64, 30), Color8(62, 104, 40), Color8(104, 150, 58)], false, false,
			Texturas.ruido(0.30, 0.25)),
		"humo": l.material([Color8(120, 118, 120), Color8(166, 164, 164), Color8(206, 204, 202)], false, false,
			Texturas.ruido(0.10, 1.5)),
		"equipo": l.material([Color8(96, 96, 96), Color8(150, 150, 150), Color8(204, 204, 204)], true),
	}


## `fase` 0..3 (solar, cimientos, estructura, terminada); `humo_fase` desplaza el humo; `bolas_humo` 0 = el humo corto de la hoja fija, -1 = sin humo.
func _casa(l: Lienzo, fase: int, humo_fase: float, bolas_humo: int, con_bandera: bool) -> void:
	_materiales(l)
	# Suelo: igual en todas las fases.
	Edificio.bloque(l, -0.88, 0.88, 0.0, 2.0, _m["tierra"], "suelo")
	match fase:
		0:
			_solar(l)
		1:
			_cimientos(l)
		2:
			_estructura(l)
		_:
			_terminada(l, humo_fase, bolas_humo)
	if con_bandera:
		Edificio.estandarte(l, -0.84, 0.84, 2.0, 52.0 if fase >= 2 else 40.0, _m["viga_lisa"], _m["equipo"], 0.30)


func _solar(l: Lienzo) -> void:
	# Estacas en las esquinas de la huella, una zanja de piedras y los materiales de la obra.
	for e: Array in [[-0.58, -0.58], [0.58, -0.58], [-0.58, 0.58], [0.58, 0.58]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 2.0), Lienzo.casilla(e[0], e[1], 18.0), 1.3, 1.3, _m["viga_lisa"], "estaca")
	for e: Array in [[-0.58, 0.58, 0.58, 0.58], [0.58, -0.58, 0.58, 0.58]]:
		Edificio.caja(l, minf(e[0], e[2]) - 0.05, maxf(e[0], e[2]) + 0.05, minf(e[1], e[3]) - 0.05, maxf(e[1], e[3]) + 0.05,
			2.0, 4.0, _m["piedra"], "cimiento")
	Edificio.troncos(l, -0.50, 0.08, 0.28, _m["viga_lisa"], 3)
	for t: Array in [[-0.2, -0.20, 3.4], [-0.05, -0.28, 2.6], [0.22, 0.02, 3.0]]:
		var r: float = t[2]
		l.elipsoide(Lienzo.casilla(t[0], t[1], 2.0 + r * 0.5), Basis(Vector3(r * 1.3, 0, 0), Vector3(0, r, 0),
			Vector3(0, 0, r * 0.8)), _m["piedra"], "piedras")
	Edificio.caja(l, -0.40, 0.00, -0.50, -0.38, 2.0, 5.0, _m["cal"], "tablones")
	Edificio.matas(l, [[-0.74, 0.80, 3.0], [-0.62, 0.84, 2.2], [0.80, -0.62, 3.0]], _m["mata"])


func _cimientos(l: Lienzo) -> void:
	# Zócalo de piedra en anillo, entablado dentro, postes de las esquinas y dos muros de cal al fondo.
	Edificio.caja(l, -0.70, 0.70, -0.70, 0.70, 2.0, 3.0, _m["viga"], "entablado")
	Edificio.caja(l, -0.70, 0.70, -0.70, -0.58, 2.0, 16.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -0.70, -0.58, -0.70, 0.70, 2.0, 16.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -0.70, 0.70, 0.58, 0.70, 2.0, 10.0, _m["piedra"], "zocalo")
	Edificio.caja(l, 0.58, 0.70, -0.70, 0.70, 2.0, 10.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -0.66, 0.66, -0.66, -0.60, 16.0, 34.0, _m["cal"], "muro")
	Edificio.caja(l, -0.66, -0.60, -0.66, 0.66, 16.0, 34.0, _m["cal"], "muro")
	for e: Array in [[-0.66, -0.66], [0.66, -0.66], [-0.66, 0.66], [0.66, 0.66]]:
		l.capsula(Lienzo.casilla(e[0], e[1], 10.0), Lienzo.casilla(e[0], e[1], 36.0), 1.6, 1.6, _m["viga_lisa"], "entramado")
	Edificio.troncos(l, -0.50, 0.00, 0.86, _m["viga_lisa"], 2)
	Edificio.matas(l, [[-0.78, 0.84, 2.6], [0.86, -0.62, 3.0]], _m["mata"])


func _muros(l: Lienzo) -> void:
	Edificio.bloque(l, -0.70, 0.70, 2.0, 16.0, _m["piedra"], "zocalo")
	Edificio.bloque(l, -0.68, 0.68, 16.0, Z_MURO, _m["cal"], "muro")
	Edificio.entramado(l, _m["viga_lisa"], 16.0, Z_MURO, [-0.70, -0.24, 0.24, 0.70])


func _estructura(l: Lienzo) -> void:
	# Muros ya levantados con su entramado, vanos sin puerta ni cubrir, y el tejado solo en cabrios con un tramo de paja.
	_muros(l)
	Edificio.hueco(l, true, 0.0, 0.17, 2.0, 25.0, _m["vano"], "vano")
	for g: float in [-0.47, 0.47]:
		Edificio.hueco(l, true, g, 0.11, 22.0, 32.0, _m["vano"], "vano")
		Edificio.hueco(l, false, g, 0.11, 22.0, 32.0, _m["vano"], "vano")
	l.cara([Lienzo.casilla(0.68, 0.68, Z_MURO), Lienzo.casilla(0.68, -0.68, Z_MURO), Lienzo.casilla(0.68, 0.0, CUMBRE - 3.0)],
		_m["cal"], "muro")
	l.cara([Lienzo.casilla(-0.68, 0.68, Z_MURO + 1.5), Lienzo.casilla(0.68, 0.68, Z_MURO + 1.5),
		Lienzo.casilla(0.68, -0.68, Z_MURO + 1.5), Lienzo.casilla(-0.68, -0.68, Z_MURO + 1.5)], _m["viga"], "viguetas")
	Edificio.cabrios(l, ALERO, Z_ALERO, CUMBRE, _m["viga_lisa"], [-0.80, -0.40, 0.0, 0.40, 0.80])
	Edificio.franja(l, ALERO, Z_ALERO, CUMBRE, -0.86, -0.10, 0.0, 0.34, _m["paja"])
	Edificio.troncos(l, -0.55, 0.0, 0.84, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-0.78, 0.86, 2.6], [0.88, -0.58, 3.0]], _m["mata"])


func _terminada(l: Lienzo, humo_fase: float, bolas_humo: int) -> void:
	_muros(l)
	# Puerta en la cara izquierda y ventanas con marco en las dos caras.
	Edificio.abertura(l, true, 0.0, 0.15, 2.0, 25.0, _m["viga_lisa"], _m["viga"], "puerta")
	l.marca(Lienzo.casilla(0.10, 0.74, 13.0), Color8(166, 162, 152))
	Edificio.caja(l, -0.18, 0.18, 0.70, 0.82, 1.0, 3.0, _m["piedra"], "peldano")
	for g: float in [-0.47, 0.47]:
		Edificio.abertura(l, true, g, 0.10, 22.0, 31.0, _m["viga_lisa"], _m["vano"], "ventana")
		Edificio.abertura(l, false, g, 0.10, 22.0, 31.0, _m["viga_lisa"], _m["vano"], "ventana")
	Edificio.tejado(l, ALERO, Z_ALERO, CUMBRE, Z_MURO, _m["paja"], _m["viga_lisa"], _m["cal"])
	Edificio.chimenea(l, CHIMENEA.x, CHIMENEA.y, 44.0, Z_CHIMENEA, _m["piedra"])
	# Sombra del alero sobre el muro.
	l.cara([Lienzo.casilla(-0.70, 0.725, 33), Lienzo.casilla(0.70, 0.725, 33), Lienzo.casilla(0.70, 0.725, Z_MURO),
		Lienzo.casilla(-0.70, 0.725, Z_MURO)], _m["viga_lisa"], "muro")
	Edificio.barril(l, 0.84, 0.46, _m["viga"], _m["vano"])
	Edificio.troncos(l, -0.62, -0.22, 0.88, _m["viga_lisa"], 3)
	Edificio.matas(l, [[-0.82, 0.86, 3.4], [-0.70, 0.90, 2.4], [0.34, 0.90, 2.8], [0.88, -0.52, 3.4], [0.90, -0.34, 2.4]],
		_m["mata"])
	var base := Lienzo.casilla(CHIMENEA.x, CHIMENEA.y, Z_CHIMENEA + 2.0)
	if bolas_humo < 0:
		pass # los iconos van sin humo
	elif bolas_humo > 0:
		Edificio.humo(l, base, _m["humo"], humo_fase, bolas_humo)
	else:
		Edificio.humo(l, base, _m["humo"], 0.0, 2)
