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
