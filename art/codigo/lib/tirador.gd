extends "res://art/codigo/lib/unidad.gd"
## Base de la infantería de fuego (mosquetero, fusilero, soldado): esqueleto de `unidad.gd` más un arma larga que se
## lleva, se apunta y se dispara, y la caída. La unidad concreta dice cómo es su arma, su ropa y sus poses.
##
## El arma se define en el marco del torso (a la derecha, al frente, arriba, desde la cadera): `culata` y `dir`.
## Los brazos se colocan con una cinemática inversa de dos huesos para que las manos agarren siempre el arma.
##
## Una unidad hereda de aquí e implementa: `_id()`, `_piezas()`, `_materiales()`, `_cuerpo()`, `_cabeza()`, `_arma()`,
## `_pose()` y, si quiere, `_secuencia()`, `_largo()`, `_agarre()` y `_pie()` (postura de combate).

const Polvora := preload("res://art/codigo/lib/polvora.gd")
const ESCALA := 0.9
## Lienzo de las hojas de disparo (el arma apunta a cualquier lado) y su ancla, en los pies.
const ATAQUE := Vector2i(96, 80)
const ATAQUE_ANCLA := Vector2i(48, 64)
## Los brazos del esqueleto miden BRAZO + ANTEBRAZO; con el fusil al hombro hace falta un poco más de alcance.
const ALCANCE := 1.12
const AZUL := [Color8(24, 52, 130), Color8(36, 92, 200), Color8(88, 150, 240)]
const PIEL := [Color8(140, 84, 54), Color8(198, 132, 88), Color8(234, 176, 126)]
const BRUNO := [Color8(46, 29, 21), Color8(78, 49, 31), Color8(112, 73, 45), Color8(150, 102, 56)]
const OSCURO := [Color8(40, 31, 29), Color8(62, 48, 42), Color8(86, 68, 56)]
const HIERRO := [Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)]
## Caída: ángulo del cuerpo (0 de pie, 1,5 tumbado).
const CAIDA := [0.0, 0.40, 0.90, 1.35, 1.52]

var _fijo := false # azul fijo de la interfaz en vez del color de equipo
var _busto := false
var _icono := false # dibujo pequeño de interfaz: sin detalles menores


# ---- a implementar por cada unidad ----

func _id() -> String:
	return ""


func _piezas() -> Dictionary:
	return {}


## Materiales de la unidad ({nombre: id}); `m["manga"]`, `m["pantalon"]`, `m["bota"]` y `m["piel"]` los usa la base.
func _materiales(_l: Lienzo) -> Dictionary:
	return {}


## Tronco, equipo y adornos (todo menos piernas, brazos, cabeza y arma).
func _cuerpo(_l: Lienzo, _e: Dictionary, _m: Dictionary, _tronco: Basis) -> void:
	pass


func _cabeza(_l: Lienzo, _e: Dictionary, _m: Dictionary) -> void:
	pass


## Dibuja el arma de `culata` a `culata + dir * _largo()` (y lo que sobresalga: bayoneta...).
func _arma(_l: Lienzo, _m: Dictionary, _culata: Vector3, _dir: Vector3) -> void:
	pass


## Pose del arma: {c: culata en el marco del torso, d: dirección, manos: 1 o 2}. `nombre`: reposo, marcha o apunta.
func _pose(_nombre: String, _e: Dictionary) -> Dictionary:
	return {}


func _largo() -> float:
	return 36.0


## Dónde agarra el arma (px desde la culata): [mano derecha, mínimo y máximo de la izquierda].
func _agarre() -> Array:
	return [7.0, 13.0, 22.0]


## Fotogramas de disparar: [cuánto apunta 0..1, retroceso (px), inclinación del tronco, fogonazo 0..1, humo 0..1.5,
## cuánto levanta la boca].
func _secuencia() -> Array:
	return [
		[0.55, 0.0, 0.10, 0.0, 0.0, 0.0],
		[1.0, 2.2, 0.06, 1.0, 0.45, 0.0],
		[1.0, 1.0, 0.09, 0.0, 1.0, 0.10],
		[0.45, 0.0, 0.06, 0.0, 1.2, 0.0],
	]


func _fogonazo() -> Vector2:
	return Vector2(11.0, 3.8) # largo y radio


## Pierna adelantada al disparar: -1 la izquierda.
func _pie() -> Dictionary:
	return {
		1: {"muslo": -0.30, "rodilla": 0.06, "brazo": 0.0, "codo": 0.0},
		-1: {"muslo": 0.40, "rodilla": 0.32, "brazo": 0.0, "codo": 0.0},
	}


# ---- hojas ----

func _vistas() -> Dictionary:
	var id: String = _id()
	return {
		"icon/" + id: {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": true},
		"ui/" + id: {"tamano": Vector2i(24, 24), "ancla": Vector2(12, 21), "escala": 0.54, "equipo": false},
		"ui/portrait_" + id: {"tamano": Vector2i(48, 48), "ancla": Vector2(24, 82), "escala": 2.0, "equipo": false,
			"busto": true},
	}


func hojas() -> Dictionary:
	var id: String = _id()
	var p: Dictionary = _piezas()
	var r := {
		"unit/%s_idle" % id: {"fotogramas": 2, "fps": 2.0, "bucle": true, "piezas": p},
		"unit/%s_walk" % id: {"fotogramas": 6, "fps": 10.0, "bucle": true, "piezas": p},
		# Disparo: se ve entero una vez por tiro. El arma apunta a cualquier lado, así que el lienzo es mayor que el de
		# andar (96×80, ancla en los pies). Muerte: cae hacia atrás y queda tumbado (la altura cambia mucho).
		"unit/%s_attack" % id: {"fotogramas": 4, "fps": 8.0, "bucle": false, "piezas": p, "vaiven": 24,
			"tamano": ATAQUE, "ancla": ATAQUE_ANCLA},
		"unit/%s_die" % id: {"fotogramas": 5, "fps": 8.0, "bucle": false, "vaiven": 60},
	}
	var v: Dictionary = _vistas()
	for clave: String in v:
		r[clave] = {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": v[clave]["tamano"],
			"ancla": Vector2i(v[clave]["tamano"] / 2)}
	return r


func fotograma(clave: String, d: int, i: int) -> Lienzo:
	if clave.begins_with("icon/") or clave.begins_with("ui/"):
		return _vista(clave)
	orientar(d)
	var ataca: bool = clave.ends_with("_attack")
	var l: Lienzo = Lienzo.new(ATAQUE.x, ATAQUE.y, Vector2(ATAQUE_ANCLA)) if ataca else Lienzo.new(TAMANO.x, TAMANO.y, ANCLA)
	l.escala = ESCALA
	if ataca:
		return _disparar(l, i)
	if clave.ends_with("_die"):
		return _caer(l, i)
	var anda: bool = clave.ends_with("_walk")
	var fase: float = float(i) / 6.0
	var e: Dictionary = andar(fase, 0.46) if anda else reposo(float(i))
	var p: Dictionary = _pose("marcha" if anda else "reposo", e)
	var a: Dictionary = _arma_mundo(e, p)
	_empunar(e, a, p["manos"])
	_vestir(l, e, a)
	return l


func _vista(clave: String) -> Lienzo:
	var v: Dictionary = _vistas()[clave]
	orientar(7) # de frente a quien mira
	var t: Vector2i = v["tamano"]
	var l := Lienzo.new(t.x, t.y, v["ancla"])
	l.escala = ESCALA * float(v["escala"])
	_fijo = not v["equipo"]
	_busto = v.get("busto", false)
	_icono = not _busto
	var e: Dictionary = reposo(0.0)
	var p: Dictionary = _pose("reposo", e)
	var a: Dictionary = _arma_mundo(e, p)
	_empunar(e, a, p["manos"])
	_vestir(l, e, a)
	_fijo = false
	_busto = false
	_icono = false
	return l


# ---- poses ----

## Marco del torso: x a la derecha, y al frente (inclinado con el tronco), z a lo largo de la columna.
func _tronco(e: Dictionary) -> Basis:
	var arriba: Vector3 = e["columna"]
	return Basis(diestra, arriba.cross(diestra).normalized() * -1.0, arriba)


## Arma en el espacio del lienzo a partir de su pose en el marco del torso.
func _arma_mundo(e: Dictionary, p: Dictionary) -> Dictionary:
	var t := _tronco(e)
	return {"culata": e["cadera"] + t * (p["c"] as Vector3), "dir": (t * (p["d"] as Vector3)).normalized(),
		"fuego": 0.0, "humo": 0.0, "agarre": p.get("agarre", _agarre())}


## Mezcla dos poses (culata y dirección); `manos` es el máximo de las dos.
func _mezclar(a: Dictionary, b: Dictionary, w: float) -> Dictionary:
	return {"c": (a["c"] as Vector3).lerp(b["c"], w), "d": (a["d"] as Vector3).lerp(b["d"], w).normalized(),
		"manos": maxi(a["manos"], b["manos"]) if w > 0.3 else a["manos"]}


## Coloca las manos en el arma: la derecha en el puño y, con dos manos, la izquierda donde más cómodo le quede.
func _empunar(e: Dictionary, a: Dictionary, manos: int) -> void:
	var g: Array = a["agarre"]
	var culata: Vector3 = a["culata"]
	var dir: Vector3 = a["dir"]
	e["brazo"][1] = _brazo_ik(e, 1, culata + dir * float(g[0]))
	if manos >= 2:
		var h: Vector3 = e["brazo"][-1][0]
		var s: float = clampf((h - culata).dot(dir), float(g[1]), float(g[2]))
		e["brazo"][-1] = _brazo_ik(e, -1, culata + dir * s)


## [hombro, codo, mano] con la mano en `objetivo` (o lo más cerca que llegue) y el codo hacia abajo y afuera.
func _brazo_ik(esq: Dictionary, lado: int, objetivo: Vector3) -> Array:
	var h: Vector3 = esq["cuello"] - esq["columna"] * 1.6 + diestra * HOMBRO * lado
	var v: Vector3 = objetivo - h
	var a: float = BRAZO * ALCANCE
	var b: float = ANTEBRAZO * ALCANCE
	var d: float = clampf(v.length(), absf(a - b) + 0.3, a + b - 0.05)
	var u: Vector3 = v.normalized()
	var polo: Vector3 = -ARRIBA + diestra * lado * 0.9 - frente * 0.15
	polo = (polo - u * polo.dot(u)).normalized()
	var ca: float = (a * a + d * d - b * b) / (2.0 * a * d)
	var sa: float = sqrt(maxf(0.0, 1.0 - ca * ca))
	return [h, h + (u * ca + polo * sa) * a, h + u * d]


# ---- disparo y caída ----

func _disparar(l: Lienzo, i: int) -> Lienzo:
	var f: Array = _secuencia()[i]
	var e: Dictionary = _montar(_pie(), f[2], 0.0)
	var p: Dictionary = _mezclar(_pose("marcha", e), _pose("apunta", e), f[0])
	p["manos"] = 2
	var a: Dictionary = _arma_mundo(e, p)
	# Retroceso: la culata se echa atrás y la boca sube un poco.
	a["culata"] = (a["culata"] as Vector3) - (a["dir"] as Vector3) * float(f[1])
	a["dir"] = ((a["dir"] as Vector3) + ARRIBA * float(f[5])).normalized()
	a["fuego"] = f[3]
	a["humo"] = f[4]
	_empunar(e, a, 2)
	_vestir(l, e, a)
	return l


func _caer(l: Lienzo, i: int) -> Lienzo:
	var a: float = CAIDA[i]
	# Cae hacia atrás: gira todo el cuerpo alrededor de los pies; las rodillas ceden y los brazos se sueltan.
	var rot := Basis(diestra, a)
	if (rot * ARRIBA).dot(frente) > 0.0:
		rot = Basis(diestra, -a)
	var k: float = minf(a / 0.9, 1.0)
	var base := {
		1: {"muslo": 0.04 + 0.35 * k, "rodilla": 0.04 + 0.7 * k, "brazo": 0.05 + 0.5 * k, "codo": 0.25 + 0.2 * k},
		-1: {"muslo": -0.04 + 0.1 * k, "rodilla": 0.02 + 0.5 * k, "brazo": -0.02 + 0.3 * k, "codo": 0.25 + 0.3 * k},
	}
	var de_pie: Dictionary = _montar(base, 0.02 - 0.1 * k, 0.0)
	var sube: Vector3 = ARRIBA * (4.0 * sin(a)) + frente * (18.0 * sin(a))
	var e: Dictionary = _girar(de_pie, rot, sube)
	# El arma gira con el cuerpo, agarrada por la mano; al final queda en el suelo junto a él.
	# La unidad puede dar su propia pose de arma caída ("caida"); por defecto, la de reposo.
	var p: Dictionary = _pose("caida" if i > 0 else "reposo", de_pie)
	var arma: Dictionary = _arma_mundo(de_pie, p)
	var culata: Vector3 = rot * (arma["culata"] as Vector3) + sube
	var dir: Vector3 = rot * (arma["dir"] as Vector3)
	if i >= 2:
		culata.z = maxf(culata.z, 1.2)
	arma = {"culata": culata, "dir": dir, "fuego": 0.0, "humo": 0.0, "agarre": _agarre()}
	_vestir(l, e, arma)
	return l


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


# ---- dibujo ----

func _vestir(l: Lienzo, e: Dictionary, a: Dictionary) -> void:
	var m: Dictionary = _materiales(l)
	var f: Vector2 = _fogonazo()
	m.merge(Polvora.materiales(l, f.x))
	var tronco := _tronco(e)
	for lado: int in [1, -1]:
		var p: Array = e["pierna"][lado]
		l.capsula(p[0], p[1], 2.7, 2.1, m["pantalon"], "pantalon")
		l.capsula(p[1], p[2], 2.0, 1.6, m["pantalon"], "pantalon")
		l.capsula(p[2], p[3], 1.8, 1.5, m["bota"], "bota%d" % lado)
		var b: Array = e["brazo"][lado]
		l.capsula(b[0], b[1], 2.2, 1.8, m["manga"], "manga")
		l.capsula(b[1], b[2], 1.7, 1.4, m["manga"], "manga")
		l.capsula(b[2], b[2], 1.5, 1.5, m["piel"], "mano%d" % lado)
	_cuerpo(l, e, m, tronco)
	_cabeza(l, e, m)
	if _busto or a.is_empty():
		return
	var culata: Vector3 = a["culata"]
	var dir: Vector3 = a["dir"]
	_arma(l, m, culata, dir)
	var boca: Vector3 = culata + dir * _largo()
	if float(a["fuego"]) > 0.0:
		Polvora.fogonazo(l, m, boca, dir, f.x * float(a["fuego"]), f.y * float(a["fuego"]))
	if float(a["humo"]) > 0.0:
		Polvora.humo(l, m, boca, dir, float(a["humo"]))
