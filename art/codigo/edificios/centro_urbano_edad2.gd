extends RefCounted
## Centro urbano de 3×3 casillas, edad 2 (Bronce): el gran salón de adobe con entramado de madera y tejado de paja a cuatro
## aguas con linterna de humo, un granero redondo, el porche del portón, la empalizada con puerta, la fragua de bronce con su
## caldero, escudos en la fachada y la bandera del jugador en un mástil. Misma huella y ancla que el de la edad 1.
## `building/town_center_age2` son las cuatro fases de obra; `building/town_center_age2_anim` mueve humo, fuego y bandera.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/town_center_age2": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/town_center_age2_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}

const MX := 0.92 # medio lado del salón en gx
const MY := 0.78 # y en gy
const Z_MURO := 54.0
const CERCA := 1.40

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	if clave.ends_with("_anim"):
		_centro(l, 3, i, 4)
	else:
		_centro(l, i, 0, 0)
	return l


## `fase` 0..3 (solar, cimientos, muros con andamio, terminado); `t` 0..2 mueve humo, fuego y bandera.
func _centro(l: Lienzo, fase: int, t: int, bolas_humo: int) -> void:
	_m = Arq.materiales(l)
	if fase < 3:
		Arq.obra(l, _m, MX, MY, 56.0, "adobe", fase)
		_cerca(l, fase, false)
		_mastil(l, t, fase)
		_matas(l)
		return
	_silo(l)
	_salon(l)
	_techo(l, t, bolas_humo)
	_cerca(l, 3, true)
	_vida(l, t)
	_mastil(l, t, fase)
	_matas(l)


func _salon(l: Lienzo) -> void:
	Edificio.caja(l, -MX - 0.04, MX + 0.04, -MY - 0.04, MY + 0.04, 0.0, 5.0, _m["piedra"], "zocalo")
	Edificio.caja(l, -MX, MX, -MY, MY, 4.0, Z_MURO, _m["adobe"], "muro")
	var ya: float = MY + 0.03
	var xa: float = MX + 0.03
	for x: float in [-MX, -0.52, 0.52, MX]:
		Arq.poste(l, x, ya, 2.0, Z_MURO + 2.0, 1.7, _m["rollizo_liso"], "entramado")
	for y: float in [-MY, 0.0, MY]:
		Arq.poste(l, xa, y, 2.0, Z_MURO + 2.0, 1.7, _m["rollizo_liso"], "entramado")
	for z: float in [Z_MURO - 1.0, 8.0]:
		l.capsula(Lienzo.casilla(-MX, ya, z), Lienzo.casilla(MX, ya, z), 1.5, 1.5, _m["rollizo_liso"], "solera")
		l.capsula(Lienzo.casilla(xa, -MY, z), Lienzo.casilla(xa, MY, z), 1.5, 1.5, _m["rollizo_liso"], "solera")
	l.capsula(Lienzo.casilla(-MX, ya, 9.0), Lienzo.casilla(-0.52, ya, Z_MURO - 2.0), 1.0, 1.0, _m["madera_fina"], "tornapunta")
	l.capsula(Lienzo.casilla(MX, ya, 9.0), Lienzo.casilla(0.52, ya, Z_MURO - 2.0), 1.0, 1.0, _m["madera_fina"], "tornapunta")
	Arq.puerta(l, _m, true, 0.0, 0.18, 32.0, MY + 0.02, "madera", "madera_oscura", true)
	for g: float in [-0.34, 0.34]:
		Arq.ventana(l, _m, false, g, 0.07, 26.0, 42.0, MX + 0.02, "vano", "madera_oscura", false, false)
	for g: float in [-0.72, 0.72]:
		Arq.escudo(l, _m, true, g, 30.0, MY + 0.02, _m["equipo"], 0.13)
	_porche(l)


## Tejadillo de paja sobre la puerta, apoyado en dos postes.
func _porche(l: Lienzo) -> void:
	for x: float in [-0.20, 0.42]:
		Arq.poste(l, x, MY + 0.32, 2.0, 36.0, 1.7, _m["rollizo_liso"], "poste_porche")
		l.capsula(Lienzo.casilla(x, MY + 0.32, 35.0), Lienzo.casilla(x, MY + 0.02, 39.0), 1.0, 1.0, _m["madera_fina"], "carrera")
	l.capsula(Lienzo.casilla(-0.20, MY + 0.32, 36.0), Lienzo.casilla(0.42, MY + 0.32, 36.0), 1.5, 1.5, _m["rollizo_liso"], "dintel")
	Arq.tejado(l, _m, -0.20, 0.42, MY + 0.04, MY + 0.30, 0.06, 37.0, 47.0, true, "paja", "madera_fina")


func _techo(l: Lienzo, t: int, bolas_humo: int) -> void:
	Arq.pabellon(l, _m, -MX, MX, -MY, MY, 0.14, Z_MURO - 2.0, 94.0, "paja")
	for s: Array in [[-0.12, -0.12], [0.12, -0.12], [0.12, 0.12], [-0.12, 0.12]]:
		Arq.poste(l, s[0], s[1], 86.0, 98.0, 1.4, _m["madera_oscura"], "linterna")
	Edificio.caja(l, -0.15, 0.15, -0.15, 0.15, 86.0, 88.0, _m["madera_oscura"], "linterna")
	Edificio.caja(l, -0.10, 0.10, -0.10, 0.10, 88.0, 97.0, _m["vano"], "linterna")
	Arq.pabellon(l, _m, -0.13, 0.13, -0.13, 0.13, 0.07, 97.0, 108.0, "paja")
	l.capsula(Lienzo.casilla(-0.10, 0.0, 109.0), Lienzo.casilla(0.10, 0.0, 116.0), 1.1, 0.9, _m["madera_fina"], "cuerno")
	l.capsula(Lienzo.casilla(0.10, 0.0, 109.0), Lienzo.casilla(-0.10, 0.0, 116.0), 1.1, 0.9, _m["madera_fina"], "cuerno")
	var base := Lienzo.casilla(0.0, 0.0, 114.0)
	if bolas_humo > 0:
		Edificio.humo(l, base, _m["humo"], t / 3.0, bolas_humo)
	else:
		Edificio.humo(l, base, _m["humo"], 0.0, 2)


## Granero redondo de adobe con sombrero de paja, junto a la esquina de la izquierda.
func _silo(l: Lienzo) -> void:
	var gx: float = -1.04
	var gy: float = 0.80
	Arq.giro(l, gx, gy, 0.0, [[0.0, 17.0], [4.0, 16.0], [34.0, 14.5]], _m["adobe"], "granero", 18)
	Arq.giro(l, gx, gy, 18.0, [[0.0, 15.2], [1.6, 15.2]], _m["cuerda"], "granero_aro", 18)
	Arq.giro(l, gx, gy, 33.0, [[0.0, 19.0], [12.0, 10.0], [26.0, 1.5]], _m["paja"], "granero_techo", 18)


## Empalizada con travesaños: `n` la levanta por fases (1 = un lado de atrás bajo, 2 = los dos de atrás, 3 = con los tramos
## delanteros y, si `entera`, el portón).
func _cerca(l: Lienzo, n: int, entera: bool) -> void:
	if n < 1:
		return
	var k: float = CERCA
	var alto: float = 30.0
	Arq.palisada(l, Vector2(-k, -k), Vector2(-k, k), alto * (0.6 if n < 2 else 1.0), _m["rollizo"], 0.10)
	if n < 2:
		return
	Arq.palisada(l, Vector2(-k, -k), Vector2(k, -k), alto, _m["rollizo"], 0.10)
	if n < 3:
		return
	Arq.palisada(l, Vector2(k, -k), Vector2(k, -0.95), alto, _m["rollizo"], 0.10)
	Arq.palisada(l, Vector2(-k, k), Vector2(-0.95, k), alto, _m["rollizo"], 0.10)
	if entera:
		for p: Vector2 in [Vector2(k, -0.80), Vector2(-0.80, k)]:
			Arq.poste(l, p.x, p.y, 2.0, 48.0, 2.7, _m["rollizo_liso"], "poste_porton")
			Arq.giro(l, p.x, p.y, 46.0, [[0.0, 3.6], [3.0, 3.6]], _m["bronce"], "poste_porton", 12)
		l.capsula(Lienzo.casilla(k, -0.80, 42.0), Lienzo.casilla(-0.80, k, 42.0), 1.4, 1.4, _m["rollizo_liso"], "dintel_porton")


func _mastil(l: Lienzo, t: int, fase: int) -> void:
	var alto: float = 94.0 if fase >= 2 else 52.0
	Arq.giro(l, 1.18, -0.62, 0.0, [[0.0, 6.0], [4.0, 5.0]], _m["piedra"], "mastil_base", 10)
	Arq.poste(l, 1.18, -0.62, 2.0, alto, 2.6, _m["rollizo_liso"], "mastil")
	Arq.bandera(l, _m, 1.18, -0.62, alto - 2.0, alto + 7.0, 0.44, alto * 0.30, t)


## Fragua de bronce con caldero, lingotes y yunque; sacos, tinajas y lanzas junto a la puerta.
func _vida(l: Lienzo, t: int) -> void:
	Arq.hoguera(l, _m, 1.22, 0.30, t, true, 1.2, true)
	Edificio.caja(l, 1.08, 1.24, -0.20, -0.06, 2.0, 10.0, _m["piedra_lisa"], "yunque_base")
	Edificio.caja(l, 1.06, 1.26, -0.22, -0.04, 10.0, 14.0, _m["hierro"], "yunque")
	for k in 3:
		Edificio.caja(l, 1.08 + k * 0.05, 1.12 + k * 0.05, 0.60, 0.68, 2.0, 5.0, _m["bronce"], "lingote")
	Arq.sacos(l, _m, [[-0.50, 1.28], [-0.32, 1.32], [-0.42, 1.18]])
	Arq.tinaja(l, _m, 0.62, 1.20, 0.9)
	Arq.tinaja(l, _m, 0.80, 1.12, 0.7)
	for g: Array in [[-0.98, 1.10], [-0.90, 1.14]]:
		Arq.lanza(l, _m, g[0], g[1], 50.0, 0.05)
	Arq.rocas(l, [[-1.30, 0.30, 3.2], [-1.22, 0.14, 2.4]], _m["roca"])


func _matas(l: Lienzo) -> void:
	Edificio.matas(l, [[-1.30, 1.28, 3.0], [1.30, -1.10, 3.0], [0.50, 1.34, 2.4]], _m["mata"])
