extends "res://art/codigo/lib/unidad.gd"
## Base de las figuras a pie de las edades 1 a 3 (soldados, aldeano, explorador, hondero...).
##
## Pone lo que comparten: las hojas de siempre (reposo, andar, ataque, muerte, iconos y retrato), las paletas del juego,
## la caída del cuerpo al morir, la postura de combate y piezas de ropa (cara, pelo, piernas, brazos, tronco, capas,
## escudos). Cada unidad dice quién es (`id`, `piezas`), cómo se viste (`_vestir`), cómo mueve el arma (`_brazos`,
## `_ataque`) y poco más. Mira `unidades/spearman.gd`.

const Tex := preload("res://art/codigo/lib/texturas_figura.gd")

## Rampas de oscuro a claro, las mismas para todo el juego: lo nuevo y lo rehecho se ven juntos.
const RAMPAS := {
	"piel": [Color8(122, 72, 46), Color8(172, 110, 72), Color8(214, 152, 108), Color8(240, 192, 144)],
	"cuero": [Color8(40, 26, 19), Color8(72, 46, 29), Color8(108, 70, 42), Color8(146, 100, 62)],
	"madera": [Color8(74, 48, 26), Color8(116, 76, 40), Color8(158, 112, 62), Color8(198, 152, 92)],
	"roble": [Color8(36, 24, 16), Color8(70, 46, 26), Color8(108, 72, 40), Color8(150, 106, 60)],
	"hierro": [Color8(50, 54, 62), Color8(88, 92, 100), Color8(132, 136, 140), Color8(180, 182, 180), Color8(224, 224, 216)],
	"acero": [Color8(30, 36, 48), Color8(62, 72, 90), Color8(102, 114, 132), Color8(148, 160, 176), Color8(196, 206, 216)],
	"bronce": [Color8(78, 50, 28), Color8(126, 88, 44), Color8(172, 128, 64), Color8(216, 174, 96)],
	"lino": [Color8(120, 104, 80), Color8(170, 152, 114), Color8(214, 196, 154), Color8(240, 228, 190)],
	"lana": [Color8(40, 32, 30), Color8(66, 52, 44), Color8(96, 78, 62), Color8(130, 108, 84)],
	"pelaje": [Color8(62, 42, 28), Color8(102, 72, 42), Color8(148, 108, 64), Color8(194, 154, 96)],
	"oso": [Color8(44, 30, 22), Color8(80, 56, 38), Color8(118, 86, 58), Color8(160, 124, 88)],
	"hueso": [Color8(140, 122, 92), Color8(188, 170, 132), Color8(226, 212, 174), Color8(246, 238, 206)],
	"pelo": [Color8(30, 20, 16), Color8(58, 38, 24), Color8(92, 60, 34), Color8(130, 92, 52)],
	"verde": [Color8(22, 44, 28), Color8(38, 80, 42), Color8(68, 120, 58), Color8(110, 162, 84)],
}
## Color de equipo de los iconos y del retrato, que la interfaz no tiñe.
const AZUL := [Color8(20, 44, 112), Color8(30, 74, 168), Color8(48, 114, 218), Color8(108, 168, 246)]
## Caída: ángulo del cuerpo (0 de pie, 1,5 tumbado).
const CAIDA := [0.0, 0.40, 0.90, 1.35, 1.52]

var _fijo := false # dibuja el azul fijo en vez del color de equipo (iconos de la interfaz)
var _busto := false # retrato: cabeza y hombros más grandes


# ---- lo que cada unidad define ----

func id() -> String:
	return ""


func piezas() -> Dictionary:
	return {}


## Dibuja la figura vestida. `e`: esqueleto; `c`: contexto (ver `_contexto`).
func _vestir(_l: Lienzo, _e: Dictionary, _c: Dictionary) -> void:
	pass


## Esqueleto del fotograma `i` del ataque; fija en `c` el arma (`arma`, `adel`).
func _ataque(_i: int, _c: Dictionary) -> Dictionary:
	return reposo(0.0)


## Brazos al estar quieto o andando (sujetar el arma).
func _brazos(_e: Dictionary, _c: Dictionary) -> void:
	pass


func fps_andar() -> float:
	return 10.0


func zancada() -> float:
	return 0.46


func escala_figura() -> float:
	return 0.9


func tiene_equipo() -> bool:
	return true


## Dirección del arma en reposo (en el cuerpo, ver `punto`); la usa la caída para tirarla al suelo.
func _dir_reposo() -> Vector3:
	return ARRIBA


func vista_dir() -> int:
	return 7


## Tamaño, ancla y escala de los iconos y del retrato (miran de frente).
func vistas() -> Dictionary:
	var n: String = id()
	return {
		"icon/%s" % n: {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 20), "escala": 0.5, "equipo": tiene_equipo()},
		"ui/%s" % n: {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 20), "escala": 0.5, "equipo": false},
		"ui/portrait_%s" % n: {"tamano": Vector2i(48, 48), "ancla": Vector2(24, 82), "escala": 2.0, "equipo": false,
			"busto": true},
	}


# ---- hojas ----

func hojas() -> Dictionary:
	var n: String = id()
	var p: Dictionary = piezas()
	# Ataque: se ve entero una vez por golpe. Muerte: cae del todo y no tiene piezas mínimas (tumbado, la cara y el
	# pecho miran al cielo y la altura cambia mucho).
	var r := {
		"unit/%s_idle" % n: {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": p},
		"unit/%s_walk" % n: {"fotogramas": 6, "fps": fps_andar(), "bucle": true, "piezas": p},
		"unit/%s_attack" % n: {"fotogramas": 4, "fps": 8.0, "bucle": false, "piezas": p, "vaiven": 10},
		"unit/%s_die" % n: {"fotogramas": 5, "fps": 8.0, "bucle": false, "vaiven": 60},
	}
	var v: Dictionary = vistas()
	for clave: String in v:
		r[clave] = {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": v[clave]["tamano"],
			"ancla": Vector2i(v[clave]["tamano"] / 2)}
	return r


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	if not clave.begins_with("unit/"):
		return _vista(clave)
	orientar(d)
	var l := Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = escala_figura()
	var anim: String = clave.get_slice("_", clave.count("_"))
	var c: Dictionary = _contexto(anim, i)
	var e: Dictionary
	match anim:
		"attack":
			e = _ataque(i, c)
		"die":
			e = _caer(i, c)
		"walk":
			c["fase"] = float(i) / 6.0
			e = andar(c["fase"], zancada())
			_brazos(e, c)
		_:
			e = reposo(float(i))
			_brazos(e, c)
	_vestir(l, e, c)
	return l


func _vista(clave: String) -> Lienzo:
	var v: Dictionary = vistas()[clave]
	orientar(vista_dir())
	var t: Vector2i = v["tamano"]
	var l := Lienzo.new(t.x, t.y, v["ancla"])
	l.escala = escala_figura() * float(v["escala"])
	_fijo = not v["equipo"]
	_busto = v.get("busto", false)
	var c: Dictionary = _contexto("vista", 0)
	var e: Dictionary = reposo(0.0)
	_brazos(e, c)
	_vestir(l, e, c)
	_fijo = false
	_busto = false
	return l


## Lo que la figura necesita saber además del esqueleto: animación, fotograma, fase del paso, mano del arma (`lado`),
## dirección del arma en el mundo (`arma`), cuánto se adelanta (`adel`) y si ya se ha soltado (`suelta`).
func _contexto(anim: String, i: int) -> Dictionary:
	return {"anim": anim, "i": i, "fase": 0.0, "lado": _lado_arma(), "arma": _mundo(_dir_reposo()), "adel": 0.0,
		"suelta": false, "rot": Basis.IDENTITY}


## Mano del arma: la más alejada de la cabeza en pantalla con la pose en reposo (así no cambia de mano entre fotogramas).
func _lado_arma() -> int:
	var ref: Dictionary = reposo(0.0)
	return -1 if absf(brazo(ref, 1, 0.5, 0.75, 0.55)[2].x - ref["cabeza"].x) < 6.0 else 1


## Un vector del cuerpo (derecha, frente, arriba) a vector del mundo.
func _mundo(v: Vector3) -> Vector3:
	return (diestra * v.x + frente * v.y + ARRIBA * v.z).normalized()


## Postura de combate: pierna de delante flexionada y la de atrás estirada, firmes en todos los fotogramas.
func _postura(lado: int, inclinacion: float, delante: float = 0.55, atras: float = 0.45) -> Dictionary:
	var base := {
		1: {"muslo": delante * lado, "rodilla": 0.55 if lado == 1 else 0.10, "brazo": 0.0, "codo": 0.0},
		-1: {"muslo": -atras * lado, "rodilla": 0.10 if lado == 1 else 0.55, "brazo": 0.0, "codo": 0.0},
	}
	return _montar(base, inclinacion, 0.0)


## Cae hacia atrás: gira todo el cuerpo alrededor de los pies; las rodillas ceden y los brazos se sueltan.
func _caer(i: int, c: Dictionary) -> Dictionary:
	var a: float = CAIDA[i]
	var rot := Basis(diestra, a)
	if (rot * ARRIBA).dot(frente) > 0.0:
		rot = Basis(diestra, -a)
	var k: float = minf(a / 0.9, 1.0)
	var base := {
		1: {"muslo": 0.04 + 0.35 * k, "rodilla": 0.04 + 0.7 * k, "brazo": 0.05 + 0.5 * k, "codo": 0.25 + 0.2 * k},
		-1: {"muslo": -0.04 + 0.1 * k, "rodilla": 0.02 + 0.5 * k, "brazo": -0.02 + 0.3 * k, "codo": 0.25 + 0.3 * k},
	}
	var e: Dictionary = _girar(_montar(base, 0.02 - 0.1 * k, 0.0), rot, ARRIBA * (4.0 * sin(a)) + frente * (18.0 * sin(a)))
	c["arma"] = rot * _dir_reposo_mundo()
	c["rot"] = rot
	c["suelta"] = a > 0.0
	return e


func _dir_reposo_mundo() -> Vector3:
	return _mundo(_dir_reposo())


## Gira el esqueleto con `rot` (alrededor de los pies) y lo sube `sube`; `columna` es una dirección y solo gira.
func _girar(v: Variant, rot: Basis, sube: Vector3, clave: String = "") -> Variant:
	if v is Vector3:
		return rot * (v as Vector3) if clave == "columna" else rot * (v as Vector3) + sube
	if v is Array:
		var r: Array = []
		for x: Variant in v:
			r.append(_girar(x, rot, sube, clave))
		return r
	var d := {}
	for k: Variant in v:
		d[k] = _girar(v[k], rot, sube, String(k) if k is String else clave)
	return d


# ---- materiales ----

func _m(l: Lienzo, nombre: String, textura: Callable = Callable(), fino: bool = false) -> int:
	return l.material(RAMPAS[nombre], false, fino, textura)


## Color del jugador (azul fijo en la interfaz).
func _equipo(l: Lienzo, textura: Callable = Callable()) -> int:
	return l.material(AZUL, false, false, textura) if _fijo else l.material_equipo(textura)


# ---- piezas de figura ----

func _tronco(e: Dictionary) -> Basis:
	var arriba: Vector3 = e["columna"]
	return Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)


## Cabeza: cráneo, mandíbula, nariz, orejas y ojos (solo de frente). Después, la unidad le pone pelo, casco o gorro.
func _cara(l: Lienzo, e: Dictionary, piel: int) -> Vector3:
	var c: Vector3 = e["cabeza"]
	if _busto:
		c += ARRIBA * 2.4 + frente * 0.8
	l.elipsoide(c + ARRIBA * 0.2, ejes(3.2, 3.3, 3.8), piel, "cara")
	l.elipsoide(c + frente * 0.9 - ARRIBA * 1.7, ejes(2.7, 2.8, 2.3), piel, "cara")
	l.elipsoide(c + frente * 3.1 - ARRIBA * 0.5, ejes(0.7, 1.0, 1.1), piel, "cara")
	for lado: int in [1, -1]:
		l.elipsoide(c + diestra * 3.1 * lado - frente * 0.2 - ARRIBA * 0.2, ejes(0.7, 0.9, 1.2), piel, "cara")
	if frente.y > 0.1:
		for lado: int in [1, -1]:
			l.marca(c + frente * 3.0 + diestra * 1.5 * lado + ARRIBA * 0.5, Lienzo.CONTORNO)
	return c


## Pelo corto (casquete) y, con `largo`, melena por la espalda.
func _pelo(l: Lienzo, c: Vector3, mat: int, largo: float = 0.0) -> void:
	l.elipsoide(c + ARRIBA * 1.3 - frente * 0.9, ejes(3.6, 3.5, 3.3), mat, "pelo")
	if largo > 0.0:
		l.capsula(c - frente * 2.4 + ARRIBA * 0.6, c - frente * 3.0 - ARRIBA * largo, 2.7, 2.0, mat, "pelo")


## Piernas con muslo, espinilla y pie. `rm`: radio del muslo.
func _piernas(l: Lienzo, e: Dictionary, muslo: int, espinilla: int, pie: int, rm: float = 2.7) -> void:
	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		l.capsula(p[0], p[1], rm, rm * 0.78, muslo, "calza")
		l.capsula(p[1], p[2], rm * 0.74, rm * 0.60, espinilla, "calza")
		l.capsula(p[2], p[3], 1.9, 1.5, pie, "pie")


## Brazos con manga hasta el codo (`manga`), antebrazo (`antebrazo`) y mano.
func _brazos_ropa(l: Lienzo, e: Dictionary, manga: int, antebrazo: int, piel: int, rm: float = 2.2) -> void:
	for lado: int in [1, -1]:
		var b: Array = e["brazo"][lado]
		var g: String = "brazo%d" % lado
		l.capsula(b[0], b[1], rm, rm * 0.82, manga, "manga")
		l.capsula(b[1], b[2], rm * 0.76, rm * 0.62, antebrazo, "manga")
		l.elipsoide(b[2], ejes(1.5, 1.5, 1.5), piel, g)


## Capa o manto que cuelga de los hombros por la espalda hasta `largo` píxeles y se mece con `vuelo`.
func _capa(l: Lienzo, e: Dictionary, mat: int, largo: float, vuelo: float = 0.0, ancho: float = 6.0) -> void:
	var arriba: Vector3 = e["columna"]
	var cu: Vector3 = e["cuello"]
	var atras: Vector3 = -frente
	var h0: Vector3 = cu - arriba * 1.0 + diestra * ancho * 0.55 + atras * 2.2
	var h1: Vector3 = cu - arriba * 1.0 - diestra * ancho * 0.55 + atras * 2.2
	var f0: Vector3 = cu - arriba * largo + diestra * (ancho + 1.5) + atras * (4.0 + vuelo)
	var f1: Vector3 = cu - arriba * largo - diestra * (ancho + 1.5) + atras * (4.0 + vuelo)
	l.cara([h0, h1, f1, f0], mat, "capa")


## Escudo redondo con embrazadura en el brazo `lado` (el de la mano que no lleva arma).
func _escudo(l: Lienzo, e: Dictionary, lado: int, cara: int, borde: int, radio: float = 5.6) -> void:
	var b: Array = e["brazo"][lado]
	var centro: Vector3 = (b[1] + b[2]) * 0.5 + frente * 1.8 + diestra * lado * 1.2
	var normal: Vector3 = (frente * 0.85 + diestra * lado * 0.55).normalized()
	var lateral: Vector3 = normal.cross(ARRIBA).normalized()
	l.elipsoide(centro, Basis(normal * 1.1, lateral * radio, ARRIBA * radio), borde, "escudo")
	l.elipsoide(centro + normal * 0.5, Basis(normal * 1.0, lateral * (radio - 1.2), ARRIBA * (radio - 1.2)), cara, "escudo")
