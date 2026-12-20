extends RefCounted
## Centro urbano de 3×3 casillas, edad 1 (prehistoria): la gran cabaña comunal del poblado. Cono de pieles cosidas sobre un
## muro de rollizos, con las puntas de los palos asomando por arriba y un arco de colmillos de mamut en la entrada. Alrededor,
## empalizada de troncos afilados, hoguera con puchero, tótem con la bandera del jugador, pieles al sol, lanzas y huesos.
## `building/town_center` son las cuatro fases de obra: solar, anillo de piedras y postes, armazón con las primeras pieles
## y terminado. `building/town_center_anim` mueve el humo, la llama y la bandera. Los iconos salen del mismo dibujo.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")
const Edificio := preload("res://art/codigo/lib/edificio.gd")
const Arq := preload("res://art/codigo/lib/arquitectura.gd")

const TAMANO := Vector2i(192, 192)
const ANCLA := Vector2i(96, 144)
const HOJAS := {
	"building/town_center": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"building/town_center_anim": {"fotogramas": 3, "fps": 2.0, "bucle": true, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
	"ui/town_center": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(24, 24),
		"ancla": Vector2i(12, 12)},
	"ui/portrait_town_center": {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(48, 48),
		"ancla": Vector2i(24, 24)},
}

const R := 50.0 # radio del muro de la cabaña, en unidades de mundo
const Z_MURO := 36.0
const Z_PUNTA := 104.0
const CERCA := 1.40 # a qué distancia del centro (casillas) corre la empalizada

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(clave: String, _d: int, i: int) -> Lienzo:
	match clave:
		"building/town_center":
			var l := _lienzo()
			_centro(l, i, 0, 0, true)
			return l
		"building/town_center_anim":
			var l := _lienzo()
			_centro(l, 3, i, 4, true)
			return l
		"ui/town_center":
			var l := Lienzo.new(24, 24, Vector2(12, 17))
			l.escala = 0.10
			_centro(l, 3, 0, -1, false)
			return l
		_:
			var l := Lienzo.new(48, 48, Vector2(24, 33))
			l.escala = 0.21
			_centro(l, 3, 0, -1, false)
			return l


func _lienzo() -> Lienzo:
	return Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))


## `fase` 0..3 (solar, anillo de piedras, armazón, terminado); `t` 0..2 mueve llama, humo y bandera; `bolas_humo` 0 = humo
## corto, -1 = sin humo (iconos).
func _centro(l: Lienzo, fase: int, t: int, bolas_humo: int, con_bandera: bool) -> void:
	_m = Arq.materiales(l)
	match fase:
		0:
			_solar(l)
		1:
			_cimientos(l)
		2:
			_armazon(l, t)
		_:
			_terminado(l, t, bolas_humo)
	if con_bandera:
		_totem(l, t, fase)


func _solar(l: Lienzo) -> void:
	Arq.anillo_rocas(l, _m, 0.0, 0.0, R + 4.0, 16, 4.0)
	var c := Lienzo.casilla(0.0, 0.0, 0.0)
	for k in 9:
		var a: float = TAU * (k + 0.5) / 9.0
		var p: Vector3 = c + Vector3(cos(a) * (R - 2.0), sin(a) * (R - 2.0), 0.0)
		l.capsula(p + Vector3(0, 0, 1.0), p + Vector3(0, 0, Arq.zw(16.0 + 4.0 * (k % 3))), 1.5, 1.1, _m["madera_fina"], "estaca")
	Arq.hoguera(l, _m, -0.30, 0.90, 0, false, 1.6, true)
	Edificio.troncos(l, -1.20, -0.52, 1.15, _m["rollizo_liso"], 3)
	Edificio.troncos(l, 0.50, 1.10, -0.95, _m["rollizo_liso"], 3)
	Arq.rocas(l, [[0.85, 0.75, 4.4], [0.65, 0.95, 3.0], [-0.95, -0.35, 3.8]], _m["roca"])
	l.elipsoide(Lienzo.casilla(0.15, 0.25, 2.0), Basis(Vector3(15.0, 0, 0), Vector3(0, 9.0, 0), Vector3(0, 0, 0.8)),
		_m["piel"], "pieles")
	_mata(l)


func _cimientos(l: Lienzo) -> void:
	Arq.anillo_rocas(l, _m, 0.0, 0.0, R + 5.0, 18, 4.6)
	Arq.giro(l, 0.0, 0.0, 0.0, [[0.0, R + 3.0], [4.0, R + 3.0]], _m["roca"], "zocalo", 28)
	Arq.giro(l, 0.0, 0.0, 2.0, [[0.0, R + 1.0], [14.0, R]], _m["tronco"], "muro", 28)
	var c := Lienzo.casilla(0.0, 0.0, 0.0)
	for k in 12:
		var a: float = TAU * (k + 0.5) / 12.0
		var alto: float = 46.0 + 6.0 * (k % 3)
		l.capsula(c + Vector3(cos(a) * (R + 2.0), sin(a) * (R + 2.0), Arq.zw(10.0)), c + Vector3(cos(a) * (R - 6.0), sin(a) * (R - 6.0),
			Arq.zw(alto)), 1.6, 1.2, _m["madera_fina"], "poste")
	Arq.giro(l, 0.0, 0.0, 28.0, [[0.0, R - 1.0], [1.6, R - 1.0]], _m["cuerda"], "atadura", 28)
	Arq.hoguera(l, _m, -0.30, 0.90, 0, false, 1.6, true)
	Edificio.troncos(l, -1.20, -0.52, 1.15, _m["rollizo_liso"], 3)
	_cerca(l, 6, false)
	_mata(l)


func _armazon(l: Lienzo, t: int) -> void:
	Arq.anillo_rocas(l, _m, 0.0, 0.0, R + 5.0, 18, 4.6)
	Arq.giro(l, 0.0, 0.0, 0.0, [[0.0, R + 3.0], [4.0, R + 3.0]], _m["roca"], "zocalo", 28)
	Arq.giro(l, 0.0, 0.0, 2.0, [[0.0, R + 1.0], [Z_MURO - 2.0, R]], _m["tronco"], "muro", 28)
	Arq.armazon_cono(l, _m, 0.0, 0.0, R, Z_MURO, Z_PUNTA, 14)
	Arq.gajos_cono(l, _m, 0.0, 0.0, R, Z_MURO, Z_PUNTA, 110.0, 175.0, 5)
	_puerta(l)
	Arq.hoguera(l, _m, -0.30, 0.90, t, true, 1.6, true)
	Edificio.troncos(l, -1.20, -0.52, 1.15, _m["rollizo_liso"], 3)
	_cerca(l, 9, false)
	_mata(l)


func _terminado(l: Lienzo, t: int, bolas_humo: int) -> void:
	Arq.anillo_rocas(l, _m, 0.0, 0.0, R + 5.0, 18, 4.6)
	Arq.choza(l, _m, 0.0, 0.0, R, Z_MURO, Z_PUNTA, "piel_cono", 14)
	_puerta(l)
	var base := Lienzo.casilla(0.0, 0.0, Z_PUNTA + 14.0)
	if bolas_humo > 0:
		Edificio.humo(l, base, _m["humo"], t / 3.0, bolas_humo)
	elif bolas_humo == 0:
		Edificio.humo(l, base, _m["humo"], 0.0, 2)
	Arq.hoguera(l, _m, -0.30, 0.90, t, true, 1.6, true)
	Edificio.troncos(l, -1.20, -0.52, 1.15, _m["rollizo_liso"], 3)
	_cerca(l, 99, true)
	_vida(l)
	_mata(l)


## Entrada: hueco oscuro con arco de colmillos y la calavera de bisonte encima.
func _puerta(l: Lienzo) -> void:
	Arq.puerta_choza(l, _m, 0.0, 0.0, R, 10.0, 28.0)
	var c := Lienzo.casilla(0.0, 0.0, 0.0)
	Arq.colmillos(l, _m, c + Vector3(0.0, R + 3.5, 0.0), 17.0, 36.0)
	if l.ancho > 100:
		Arq.calavera(l, _m, c + Vector3(0.0, R + 3.0, Arq.zw(Z_MURO + 11.0)), 1.0)


## Empalizada de troncos afilados: los dos lados de atrás y dos tramos de los lados delanteros, con la entrada abierta.
## `n` es cuánto se levanta (fases de obra); `entera` añade los postes de la puerta con sus calaveras.
func _cerca(l: Lienzo, n: int, entera: bool) -> void:
	var k: float = CERCA
	var alto: float = 24.0
	Arq.palisada(l, Vector2(-k, -k), Vector2(k, -k), alto, _m["rollizo"])
	Arq.palisada(l, Vector2(-k, -k), Vector2(-k, k), alto, _m["rollizo"])
	if n < 9:
		return
	Arq.palisada(l, Vector2(k, -k), Vector2(k, -0.95), alto, _m["rollizo"])
	Arq.palisada(l, Vector2(-k, k), Vector2(-0.95, k), alto, _m["rollizo"])
	if entera:
		for p: Vector2 in [Vector2(k, -0.80), Vector2(-0.80, k)]:
			Arq.estaca(l, p.x, p.y, 2.0, 40.0, 3.0, _m["rollizo"], "poste_puerta")
			Arq.estaca(l, p.x, p.y, 34.0, 44.0, 1.4, _m["hueso_fino"], "poste_puerta")


## Tótem con calavera, bandas talladas y la bandera del jugador.
func _totem(l: Lienzo, t: int, fase: int) -> void:
	var gx: float = 1.18
	var gy: float = 0.02
	var alto: float = 84.0 if fase >= 2 else 50.0
	Arq.poste(l, gx, gy, 2.0, alto, 3.2, _m["rollizo_liso"], "totem")
	for z: float in [alto * 0.30, alto * 0.52]:
		Arq.giro(l, gx, gy, z, [[0.0, 4.3], [3.0, 4.3]], _m["piel_clara"], "totem_banda", 12)
	if fase >= 2:
		Arq.calavera(l, _m, Lienzo.casilla(gx, gy, alto - 6.0), 0.8)
	Arq.bandera(l, _m, gx, gy, alto - 2.0, alto + 8.0, 0.40, alto * 0.34, t)
	Arq.rocas(l, [[gx + 0.10, gy + 0.10, 3.4], [gx - 0.08, gy + 0.14, 2.6]], _m["roca"])


## Lanzas, huesos, pieles puestas a secar y cántaros: la vida del poblado.
func _vida(l: Lienzo) -> void:
	for g: Array in [[1.00, 0.50], [1.06, 0.58]]:
		Arq.lanza(l, _m, g[0], g[1], 46.0, 0.05)
	Arq.tinaja(l, _m, 0.74, 1.12, 0.9)
	Arq.tinaja(l, _m, 0.98, 0.98, 0.7)
	Arq.rocas(l, [[-0.70, 1.20, 2.8], [-0.88, 0.96, 3.4]], _m["roca"])
	var mats: Array = ["piel_clara", "pelo_d", "piel_clara", "pelo_c", "piel_clara", "pelo_d"]
	var k: int = 0
	for u: float in [-1.00, -0.45, 0.10, 0.65]:
		_piel(l, true, u, mats[k % mats.size()])
		_piel(l, false, u, mats[(k + 3) % mats.size()])
		k += 1
	Arq.calavera(l, _m, Lienzo.casilla(-CERCA, -CERCA, 30.0), 0.7)


## Piel tendida en la empalizada de atrás: `lado_x` en la del lado izquierdo (gx fijo), si no en la del derecho.
func _piel(l: Lienzo, lado_x: bool, u: float, mat: String) -> void:
	var k: float = CERCA - 0.09
	var w: float = 0.13
	var f := func(v: float, z: float) -> Vector3:
		return Lienzo.casilla(-k, v, z) if lado_x else Lienzo.casilla(v, -k, z)
	l.cara([f.call(u - w, 22.0), f.call(u + w, 22.0), f.call(u + w * 0.8, 10.0), f.call(u, 6.0), f.call(u - w * 0.8, 10.0)],
		_m[mat], "piel_colgada")


func _mata(l: Lienzo) -> void:
	Edificio.matas(l, [[-1.32, 1.28, 3.0], [-1.10, 1.30, 2.2], [1.28, -1.12, 3.0], [0.62, 1.34, 2.4]], _m["mata"])
