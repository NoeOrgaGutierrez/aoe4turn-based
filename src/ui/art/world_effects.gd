class_name WorldEffects
extends RefCounted
## Efectos breves de polvo, astillas, chispas y las cruces de una cura (FR-029). Lógica pura: dado el tipo y el
## progreso 0..1, devuelve las partículas a dibujar. En web se reducen a la mitad.

const TYPES: Array[String] = ["dust", "chips", "sparks", "heal"]
## Partículas por efecto en escritorio; en web (reducido) se aplica REDUCED_FACTOR.
const COUNT := {"dust": 6, "chips": 7, "sparks": 6, "heal": 5}
const REDUCED_FACTOR := 0.5

const COLORS := {
	"dust": Color(0.82, 0.74, 0.58),
	"chips": Color(0.66, 0.46, 0.24),
	"sparks": Color(1.0, 0.86, 0.35),
	"heal": Color(0.55, 1.0, 0.5),
}


## Efecto que acompaña a una acción de trabajo ("" si no tiene).
static func type_for_action(action: String) -> String:
	match action:
		"chop":
			return "chips"
		"mine":
			return "sparks"
	return ""


static func particle_count(type: String, reduced: bool) -> int:
	var n: int = int(COUNT.get(type, 0))
	if reduced and n > 0:
		return maxi(int(ceil(n * REDUCED_FACTOR)), 1)
	return n


## Partículas en el progreso `t`: [{offset: Vector2 (px, desde el punto), radius, color}]; las de una cura son cruces (`cross`).
## Determinista (sin azar): el ángulo sale del índice.
static func particles(type: String, t: float, reduced: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not COLORS.has(type):
		return out
	t = clampf(t, 0.0, 1.0)
	var n: int = particle_count(type, reduced)
	var base: Color = COLORS[type]
	for k in n:
		var ang: float = k * TAU / float(n) + 0.4
		var dir := Vector2(cos(ang), sin(ang) * 0.5)
		var off: Vector2
		var radius: float
		match type:
			"chips": # astillas: saltan hacia arriba y caen
				off = dir * 16.0 * t + Vector2(0, -14.0 * sin(t * PI) - 10.0)
				radius = 1.8
			"sparks": # chispas: salen rápido y se apagan
				off = dir * 22.0 * sqrt(t) + Vector2(0, -12.0)
				radius = 1.5 * (1.0 - 0.5 * t)
			"heal": # cruces que suben alrededor del curado
				off = Vector2(dir.x * 17.0, dir.y * 12.0 - 8.0 - 26.0 * t)
				radius = 3.6
			_: # polvo: anillo que se expande y sube
				off = dir * 14.0 * (0.4 + t) + Vector2(0, -3.0 - 6.0 * t)
				radius = 2.0 + 3.0 * t
		out.append({"offset": off, "radius": radius, "color": Color(base, 0.8 * (1.0 - t) if type != "heal" else 1.0 - t * t)})
		if type == "heal":
			out[-1]["cross"] = true
	return out
