extends RefCounted
## Base de las unidades a pie: direcciones del juego, esqueleto y ciclos de animación.
##
## Una unidad hereda de aquí, declara sus hojas en `hojas()` y dibuja un fotograma en `fotograma()`. El esqueleto da
## los puntos de cada articulación en el espacio del `Lienzo`; la unidad solo los viste. Mira `unidades/scout.gd`.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const ARRIBA := Vector3(0, 0, 1)
## Mismo orden que `SpriteAnimator.DIRECTIONS`: una fila de la hoja por dirección.
const DIRECCIONES: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
	Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1),
]
const TAMANO := Vector2i(64, 72)
const ANCLA := Vector2i(32, 56)
# Medidas en píxeles de altura: la figura mide unos 43 (proporciones normales, como el aldeano).
const MUSLO := 9.6
const ESPINILLA := 9.0
const TOBILLO := 1.6
const CADERA := 2.5
const TORSO := 13.5
const HOMBRO := 5.4
const BRAZO := 6.6
const ANTEBRAZO := 6.0

var frente: Vector3 # hacia dónde mira, por el suelo
var diestra: Vector3 # su derecha


## {clave del catálogo: {fotogramas, fps, bucle, piezas}}. `piezas`: {grupo: píxeles mínimos en la dirección en la
## que mejor se ve}; la validación avisa si una pieza desaparece.
func hojas() -> Dictionary:
	return {}


## Dibuja el fotograma `i` de `clave` mirando a la dirección `d`.
func fotograma(_clave: String, _d: int, _i: int) -> Lienzo:
	return null


func orientar(d: int) -> void:
	var v: Vector2i = DIRECCIONES[d]
	frente = Vector3(v.x - v.y, v.x + v.y, 0).normalized()
	diestra = Vector3(-frente.y, frente.x, 0)


## Base para volúmenes con semiejes (a la derecha, al frente, arriba).
func ejes(a: float, b: float, c: float) -> Basis:
	return Basis(diestra * a, frente * b, ARRIBA * c)


## Punto del cuerpo: `a` a su derecha, `b` al frente, `c` de altura.
func punto(a: float, b: float, c: float) -> Vector3:
	return diestra * a + frente * b + ARRIBA * c


## Articulaciones andando, en la fase 0..1 del paso. `zancada`: amplitud de la pierna en radianes.
func andar(fase: float, zancada: float = 0.50, inclinacion: float = 0.07) -> Dictionary:
	var e := {}
	for lado: int in [1, -1]: # 1 = derecha, -1 = izquierda
		var f: float = TAU * (fase + (0.0 if lado == 1 else 0.5))
		# La rodilla se dobla mientras la pierna pasa hacia delante.
		e[lado] = {"muslo": sin(f) * zancada + 0.06, "rodilla": 0.10 + 0.95 * maxf(0.0, cos(f + 0.25)),
			"brazo": -sin(f) * 0.55, "codo": 0.45}
	return _montar(e, inclinacion, 0.0)


## Ciclos de trabajo (017): una fila por fotograma, [brazo der., codo der., brazo izq., codo izq., inclinación del tronco].
## Los ángulos son los de `brazo()`: 0 cuelga, 1,57 horizontal al frente, 3,1 sobre la cabeza.
## `piernas`: [muslo der., rodilla der., muslo izq., rodilla izq.] fijas (los pies no se mueven mientras trabaja).
const CICLOS := {
	"hachear": {"separa": 0.06, "piernas": [0.30, 0.20, -0.30, 0.10], "pose": [
		[2.6, 0.30, 2.6, 0.30, -0.04], [3.0, 0.20, 3.0, 0.20, -0.14],
		[1.0, 0.50, 1.0, 0.50, 0.24], [1.5, 0.50, 1.5, 0.50, 0.12]]},
	"picar": {"separa": 0.06, "piernas": [0.38, 0.28, -0.34, 0.14], "pose": [
		[2.3, 0.40, 2.3, 0.40, -0.02], [2.9, 0.30, 2.9, 0.30, -0.12],
		[0.7, 0.60, 0.7, 0.60, 0.30], [1.2, 0.50, 1.2, 0.50, 0.14]]},
	"martillear": {"separa": 0.14, "piernas": [0.16, 0.12, -0.16, 0.08], "pose": [
		[1.7, 0.90, 1.0, 0.65, 0.16], [2.3, 0.70, 1.0, 0.65, 0.12],
		[1.0, 0.90, 1.0, 0.65, 0.20], [1.6, 0.90, 1.0, 0.65, 0.16]]},
	"recoger": {"separa": 0.20, "piernas": [0.40, 0.45, -0.30, 0.35], "pose": [
		[1.8, 0.30, 1.25, 0.55, 0.50], [1.2, 0.50, 1.25, 0.55, 0.46],
		[0.8, 0.60, 1.25, 0.55, 0.42], [1.3, 0.40, 1.25, 0.55, 0.48]]},
	"azadonar": {"separa": 0.08, "piernas": [0.30, 0.18, -0.34, 0.10], "pose": [
		[2.0, 0.40, 2.0, 0.40, 0.26], [2.5, 0.30, 2.5, 0.30, 0.14],
		[0.7, 0.60, 0.7, 0.60, 0.42], [1.2, 0.50, 1.2, 0.50, 0.34]]},
}


## Articulaciones de un ciclo de trabajo en la fase 0..1 (interpola entre filas, en bucle).
func trabajar(ciclo: String, fase: float) -> Dictionary:
	var c: Dictionary = CICLOS[ciclo]
	var tabla: Array = c["pose"]
	var x: float = fase * tabla.size()
	var i0: int = int(floorf(x)) % tabla.size()
	var w: float = x - floorf(x)
	var a: Array = tabla[i0]
	var b: Array = tabla[(i0 + 1) % tabla.size()]
	var p: Array = []
	for k: int in a.size():
		p.append(lerpf(a[k], b[k], w))
	var pi: Array = c["piernas"]
	var e := {
		1: {"muslo": pi[0], "rodilla": pi[1], "brazo": p[0], "codo": p[1]},
		-1: {"muslo": pi[2], "rodilla": pi[3], "brazo": p[2], "codo": p[3]},
	}
	var r := _montar(e, p[4], 0.0)
	for lado: int in [1, -1]:
		var q: int = 0 if lado == 1 else 2
		r["brazo"][lado] = brazo(r, lado, p[q], p[q + 1], c["separa"])
	return r


## Articulaciones en reposo; `respira` 0..1 sube el pecho.
func reposo(respira: float) -> Dictionary:
	var e := {
		1: {"muslo": 0.04, "rodilla": 0.04, "brazo": 0.05, "codo": 0.25},
		-1: {"muslo": -0.04, "rodilla": 0.02, "brazo": -0.02, "codo": 0.25},
	}
	return _montar(e, 0.02, respira)


func _montar(e: Dictionary, inclinacion: float, respira: float) -> Dictionary:
	var pierna := func(lado: int, cadera: Vector3) -> Array:
		var m: float = e[lado]["muslo"]
		var s: float = m - e[lado]["rodilla"]
		var h: Vector3 = cadera + diestra * CADERA * lado
		var k: Vector3 = h + (frente * sin(m) - ARRIBA * cos(m)) * MUSLO
		var t: Vector3 = k + (frente * sin(s) - ARRIBA * cos(s)) * ESPINILLA
		var punta: Vector3 = t + frente * 3.3 * cos(s * 0.7) + ARRIBA * (3.3 * sin(s * 0.7) - 0.3)
		return [h, k, t, punta]
	# El pie más bajo pisa el suelo: la altura de la cadera sale de ahí.
	var bajo: float = minf(pierna.call(1, Vector3.ZERO)[2].z, pierna.call(-1, Vector3.ZERO)[2].z)
	var cadera := ARRIBA * (TOBILLO - bajo)
	var columna: Vector3 = (ARRIBA * cos(inclinacion) + frente * sin(inclinacion)).normalized()
	var cuello: Vector3 = cadera + columna * TORSO + ARRIBA * respira
	var r := {"cadera": cadera, "cuello": cuello, "cabeza": cuello + columna * 4.6 + frente * 0.5, "columna": columna,
		"pierna": {1: pierna.call(1, cadera), -1: pierna.call(-1, cadera)}, "brazo": {}}
	for lado: int in [1, -1]:
		r["brazo"][lado] = brazo(r, lado, e[lado]["brazo"], e[lado]["codo"])
	return r


## [hombro, codo, mano] con el brazo girado `angulo` hacia delante y el codo doblado `codo`.
func brazo(esq: Dictionary, lado: int, angulo: float, codo: float, separa: float = 0.16) -> Array:
	var h: Vector3 = esq["cuello"] - esq["columna"] * 1.6 + diestra * HOMBRO * lado
	var fuera: Vector3 = diestra * lado * separa
	var c: Vector3 = h + (frente * sin(angulo) - ARRIBA * cos(angulo) + fuera).normalized() * BRAZO
	var m: Vector3 = c + (frente * sin(angulo + codo) - ARRIBA * cos(angulo + codo) + fuera * 0.4).normalized() * ANTEBRAZO
	return [h, c, m]
