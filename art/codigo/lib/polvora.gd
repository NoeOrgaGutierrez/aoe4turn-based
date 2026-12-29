extends RefCounted
## Fuego y humo de pólvora para armas y máquinas: fogonazos, nubes de humo y llamas.
## Todo se dibuja pegado al arma o al vehículo (el humo nace en la boca y se va elevando), porque las piezas sueltas
## no pasan la validación. Los colores son los del hierro (humo) y tres tonos de fuego, comunes a todo el juego.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const FUEGO := [Color8(176, 52, 24), Color8(238, 132, 38), Color8(255, 226, 120)]
const HIERRO := [Color8(64, 66, 72), Color8(106, 108, 112), Color8(150, 152, 152), Color8(190, 190, 184)]
const ARRIBA := Vector3(0, 0, 1)


## Materiales de efectos de `l`: «llama» (de amarillo en la base a rojo en la punta, según `uv.y / largo`), «nucleo»
## (siempre el tono más claro) y «humo».
static func materiales(l: Lienzo, largo: float = 10.0) -> Dictionary:
	return {
		"llama": l.material(FUEGO, false, false, func(uv: Vector2) -> float: return 0.62 - 1.35 * uv.y / largo),
		"nucleo": l.material(FUEGO, false, false, func(_uv: Vector2) -> float: return 3.0),
		"brasa": l.material(FUEGO, false, false, func(_uv: Vector2) -> float: return 0.05),
		"humo": l.material(HIERRO, false, false, func(_uv: Vector2) -> float: return 0.34),
	}


## Base ortonormal cuyo eje z es `dir` (para `Lienzo.torno`).
static func base(dir: Vector3) -> Basis:
	var z: Vector3 = dir.normalized()
	var x: Vector3 = z.cross(ARRIBA)
	if x.length() < 0.2:
		x = z.cross(Vector3(1, 0, 0))
	x = x.normalized()
	return Basis(x, z.cross(x).normalized(), z)


## Fogonazo: llama en forma de huso que sale de `boca` hacia `dir`, con tres chispas más cortas en abanico y un núcleo
## claro pegado a la boca.
static func fogonazo(l: Lienzo, m: Dictionary, boca: Vector3, dir: Vector3, largo: float, radio: float,
		grupo: String = "fogonazo") -> void:
	var d: Vector3 = dir.normalized()
	var lado: Vector3 = d.cross(ARRIBA).normalized()
	if lado.length() < 0.2:
		lado = Vector3(1, 0, 0)
	var puntas: Array = [[d, 1.0, 1.0], [Basis(ARRIBA, 0.75) * d, 0.55, 0.6], [Basis(ARRIBA, -0.75) * d, 0.55, 0.6],
		[Basis(lado, -0.7) * d, 0.5, 0.55]]
	for p: Array in puntas:
		var b := base(p[0])
		var largo_p: float = largo * float(p[1])
		var r: float = radio * float(p[2])
		l.torno(boca - d * 1.0, b, [[0.0, r * 0.4, r * 0.4], [largo_p * 0.25, r, r], [largo_p * 0.62, r * 0.7, r * 0.7],
			[largo_p, 0.25, 0.25]], m["llama"], grupo, 12)
	l.elipsoide(boca + d * radio * 0.5, Basis(Vector3(radio, 0, 0), Vector3(0, radio, 0), Vector3(0, 0, radio)),
		m["nucleo"], grupo)


## Nube de humo que nace en `origen`, avanza hacia `dir` y sube: bolas de distinto tamaño apretadas en una sola masa
## irregular, que crece con `grado` (0..1,5).
static func humo(l: Lienzo, m: Dictionary, origen: Vector3, dir: Vector3, grado: float, grupo: String = "humo") -> void:
	var d: Vector3 = Vector3(dir.x, dir.y, 0.0).normalized()
	if d.length() < 0.2:
		d = Vector3(0, -1, 0)
	var lado := Vector3(-d.y, d.x, 0.0)
	var nube: Array = [[0.3, 0.0, 0.2, 1.0], [1.3, 0.9, 0.7, 0.8], [0.5, -1.3, 1.3, 0.78], [-0.4, 0.3, 1.9, 0.7],
		[1.7, -0.4, 1.8, 0.62], [0.7, 0.5, 2.7, 0.55]]
	var n: int = mini(6, 3 + int(grado * 3.0))
	var radio: float = 1.9 + 1.5 * grado
	for k in n:
		var v: Array = nube[k]
		var c: Vector3 = origen + (d * float(v[0]) + lado * float(v[1]) + ARRIBA * float(v[2])) * radio * 0.75
		var r: float = radio * float(v[3])
		l.elipsoide(c, Basis(Vector3(r, 0, 0), Vector3(0, r, 0), Vector3(0, 0, r * 0.9)), m["humo"], grupo)


## Lengua de fuego que sube desde `base_`: para vehículos y máquinas que arden.
static func llama(l: Lienzo, m: Dictionary, base_: Vector3, alto: float, radio: float, grupo: String = "llama") -> void:
	var b := Basis(Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1))
	l.torno(base_, b, [[0.0, radio, radio * 0.8], [alto * 0.35, radio * 0.9, radio * 0.7], [alto * 0.7, radio * 0.5, radio * 0.4],
		[alto, 0.2, 0.2]], m["llama"], grupo, 10)
