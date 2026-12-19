extends RefCounted
## Pico de montaña (`resource/mountain_peak`): el cerro que sobresale de una casilla de `terrain/mountain_0..3`. Se dibuja como
## un árbol: encima del suelo, ordenado por fila con el resto de entidades, con el ancla (32, 80) en el centro de la casilla.
## Cuatro fotogramas de 64×96 que son cuatro formas distintas (la columna es la variante, no una etapa): 0 = pico grande,
## 1 = dos cumbres, 2 = aguja alta, 3 = cerro bajo y rocoso. Montaña no se gasta, así que no tiene etapas.
## Es un relieve (mallas con normales) con luz arriba a la izquierda: roca por abajo y nieve en lo alto, con la línea de nieve
## irregular y más nieve en lo llano que en lo empinado.

const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const TAMANO := Vector2i(64, 96)
const ANCLA := Vector2i(32, 80)
const HOJAS := {
	"resource/mountain_peak": {"fotogramas": 4, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": TAMANO, "ancla": ANCLA},
}
const N := 46
## Cuánto de la casilla ocupa el cerro (1 = hasta el borde del rombo).
const K := 0.96
## Por variante: [centro a, centro b, alto, forma, semilla, línea de nieve (fracción del alto), 2.º pico a, b, alto (0 = no hay),
## nº de aristas].
const PICOS := [
	[0.0, 0.02, 76.0, 1.5, 3, 0.5, 0.0, 0.0, 0.0, 5.0],
	[-0.14, 0.06, 64.0, 1.6, 7, 0.46, 0.22, -0.12, 48.0, 4.0],
	[0.05, -0.05, 82.0, 1.9, 11, 0.42, -0.22, 0.2, 36.0, 6.0],
	[0.0, 0.0, 50.0, 1.3, 15, 0.8, 0.0, 0.0, 0.0, 4.0],
]

var _m := {}


func hojas() -> Dictionary:
	return HOJAS


func fotograma(_clave: String, _d: int, i: int) -> Lienzo:
	var l := Lienzo.new(TAMANO.x, TAMANO.y, Vector2(ANCLA))
	_materiales(l)
	_cerro(l, PICOS[i])
	return l


func _materiales(l: Lienzo) -> void:
	var estrato: Callable = Texturas.ruido(0.06, 2.0)
	_m = {
		"roca": l.material([Color8(54, 54, 66), Color8(88, 86, 94), Color8(126, 120, 120), Color8(170, 160, 148)], false, false,
			func(uv: Vector2) -> float: return float(estrato.call(uv)) + 0.07 * sin(uv.y * 0.7 + uv.x * 0.09)),
		"nieve": l.material([Color8(150, 170, 206), Color8(194, 210, 232), Color8(232, 240, 250), Color8(252, 253, 255)]),
	}


## Altura (en unidades de Lienzo) sobre el punto (a, b) de la casilla, con a, b en -0.5..0.5.
func _altura(a: float, b: float, p: Array, ruido: Callable, fino: Callable) -> float:
	var pie: float = pow(pow(absf(a), 3.0) + pow(absf(b), 3.0), 1.0 / 3.0) * 2.0
	var ventana: float = smoothstep(1.0, 0.72, pie)
	if ventana <= 0.0:
		return 0.0
	var h: float = 0.0
	var vena: float = float(ruido.call(a + 0.5, b + 0.5))
	for k in 2:
		var alto: float = float(p[2]) if k == 0 else float(p[8])
		if alto <= 0.0:
			continue
		var da: float = a - float(p[0] if k == 0 else p[6])
		var db: float = b - float(p[1] if k == 0 else p[7])
		var rp: float = sqrt(da * da + db * db)
		var radial: float = clampf(1.0 - rp * (1.2 if k == 0 else 2.1), 0.0, 1.0)
		if radial <= 0.0:
			continue
		var cresta: float = 0.5 + 0.5 * sin(atan2(db, da) * float(p[9]) + float(p[4]) + vena * 3.0)
		cresta = lerpf(0.5, cresta, smoothstep(0.0, 0.12, rp))
		var perfil: float = pow(radial, float(p[3])) * (0.6 + 0.4 * cresta)
		h = maxf(h, alto * perfil + (float(fino.call(a + 0.5, b + 0.5)) - 0.5) * 7.0 * radial)
	h *= ventana
	return h if h > 0.6 else 0.0


func _cerro(l: Lienzo, p: Array) -> void:
	var ruido: Callable = Texturas.ruido_periodico(4, int(p[4]))
	var fino: Callable = Texturas.ruido_periodico(9, int(p[4]) + 5)
	var nieve: Callable = Texturas.ruido_periodico(6, int(p[4]) + 9)
	var tope: float = maxf(float(p[2]), float(p[8]))
	var v: Array = []
	var e: float = 0.5 / N
	for j in N + 1:
		for i in N + 1:
			var a: float = -0.5 + float(i) / N
			var b: float = -0.5 + float(j) / N
			var h: float = _altura(a, b, p, ruido, fino)
			var da: float = (_altura(a + e, b, p, ruido, fino) - _altura(a - e, b, p, ruido, fino)) / (2.0 * e)
			var db: float = (_altura(a, b + e, p, ruido, fino) - _altura(a, b - e, p, ruido, fino)) / (2.0 * e)
			# x = 32 (a - b), y = 32 (a + b): derivadas respecto a x e y.
			var dx: float = (da - db) / 64.0
			var dy: float = (da + db) / 64.0
			v.append({"p": Vector3(32.0 * K * (a - b), 32.0 * K * (a + b), h), "n": Vector3(-dx, -dy, 1.0).normalized(),
				"uv": Vector2(32.0 * (a - b), h), "a": a, "b": b})
	for j in N:
		for i in N:
			var q00: Dictionary = v[j * (N + 1) + i]
			var q10: Dictionary = v[j * (N + 1) + i + 1]
			var q01: Dictionary = v[(j + 1) * (N + 1) + i]
			var q11: Dictionary = v[(j + 1) * (N + 1) + i + 1]
			_triangulo(l, [q00, q10, q11], tope, p, nieve)
			_triangulo(l, [q00, q11, q01], tope, p, nieve)


func _triangulo(l: Lienzo, q: Array, tope: float, p: Array, nieve: Callable) -> void:
	var alto: float = (q[0]["p"].z + q[1]["p"].z + q[2]["p"].z) / 3.0
	if q[0]["p"].z + q[1]["p"].z + q[2]["p"].z < 2.4:
		return
	var plano: float = (q[0]["n"].z + q[1]["n"].z + q[2]["n"].z) / 3.0
	var a: float = (q[0]["a"] + q[1]["a"] + q[2]["a"]) / 3.0
	var b: float = (q[0]["b"] + q[1]["b"] + q[2]["b"]) / 3.0
	var cubre: float = alto / tope - float(p[5]) + (float(nieve.call(a + 0.5, b + 0.5)) - 0.5) * 0.3 + (plano - 0.6) * 0.35
	var mat: String = "nieve" if cubre > 0.0 else "roca"
	l.triangulo([q[0]["p"], q[1]["p"], q[2]["p"]], [q[0]["n"], q[1]["n"], q[2]["n"]], [q[0]["uv"], q[1]["uv"], q[2]["uv"]],
		_m[mat], mat)
