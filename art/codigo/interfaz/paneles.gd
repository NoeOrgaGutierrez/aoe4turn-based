extends RefCounted
## Paneles de la interfaz (017): `ui/panel_wood` (paneles y menús) y `ui/panel_stone` (botones). 48×48 para estirar en
## 9 trozos con margen de 6 (`assets/ui/theme.tres`): las esquinas y los bordes se conservan y el centro se estira, así
## que el centro es una textura suave y oscura sobre la que el texto crema se lee bien.
## Mismo estilo que el mapa: contorno oscuro de 1 píxel, luz arriba a la izquierda, 3-5 tonos por material.

const Plano := preload("res://art/codigo/lib/plano.gd")
const Lienzo := preload("res://art/codigo/lib/lienzo.gd")
const Texturas := preload("res://art/codigo/lib/texturas.gd")

const LADO := 48
const MARGEN := 6
const HOJA := {"fotogramas": 1, "fps": 1.0, "bucle": false, "direcciones": 1, "tamano": Vector2i(LADO, LADO),
	"ancla": Vector2i(LADO / 2, LADO / 2)}
## Marco de madera: de oscuro a claro. Fondo: tablas oscuras.
const MARCO_MADERA := [Color8(70, 46, 28), Color8(104, 70, 42), Color8(138, 96, 58), Color8(172, 126, 78)]
const FONDO_MADERA := [Color8(52, 35, 24), Color8(66, 45, 30), Color8(80, 55, 36)]
const MARCO_PIEDRA := [Color8(66, 68, 76), Color8(98, 101, 110), Color8(132, 135, 142), Color8(168, 170, 172)]
const FONDO_PIEDRA := [Color8(58, 60, 70), Color8(70, 73, 84), Color8(82, 85, 96)]
const CLAVO := Color8(190, 190, 184)


func hojas() -> Dictionary:
	return {"ui/panel_wood": HOJA, "ui/panel_stone": HOJA}


func fotograma(clave: String, _d: int, _i: int) -> Plano:
	var p := Plano.new(LADO, LADO)
	if clave == "ui/panel_wood":
		_madera(p)
	else:
		_piedra(p)
	return p


## Contorno de 1 píxel con las esquinas recortadas, como el resto del arte.
func _contorno(p: Plano) -> void:
	for i in range(1, LADO - 1):
		for q: Vector2i in [Vector2i(i, 0), Vector2i(i, LADO - 1), Vector2i(0, i), Vector2i(LADO - 1, i)]:
			p.poner(q.x, q.y, Lienzo.CONTORNO)


## Marco de 4 píxeles (x 1..4) con luz arriba a la izquierda: los lados de arriba e izquierda claros y los de abajo y
## derecha en sombra; la última línea interior en sombra separa el marco del fondo.
func _marco(p: Plano, rampa: Array, veta: Callable) -> void:
	for y in range(1, LADO - 1):
		for x in range(1, LADO - 1):
			var borde: int = mini(mini(x, y), mini(LADO - 1 - x, LADO - 1 - y)) # 1..
			if borde > MARGEN - 2:
				continue
			var arriba: bool = y <= x and y <= LADO - 1 - x
			var izquierda: bool = x < y and x <= LADO - 1 - y
			var t: int
			if borde == MARGEN - 2: # línea interior en sombra
				t = 0
			elif arriba or izquierda:
				t = 3 if borde == 1 else 2
			else:
				t = 1 if borde > 1 else 0
			var v: float = veta.call(x, y)
			if t in [1, 2] and v > 0.78:
				t = clampi(t + 1, 0, rampa.size() - 1)
			elif t in [1, 2] and v < 0.16:
				t -= 1
			p.poner(x, y, rampa[t])


func _fondo(p: Plano, rampa: Array, tono: Callable) -> void:
	for y in range(MARGEN - 1, LADO - MARGEN + 1):
		for x in range(MARGEN - 1, LADO - MARGEN + 1):
			p.poner(x, y, rampa[tono.call(x, y)])


## Un clavo de cabeza clara con su sombra, en cada esquina.
func _clavos(p: Plano, c: Color, sombra: Color) -> void:
	for q: Vector2i in [Vector2i(3, 3), Vector2i(LADO - 4, 3), Vector2i(3, LADO - 4), Vector2i(LADO - 4, LADO - 4)]:
		p.poner(q.x, q.y, c)
		p.poner(q.x + 1, q.y + 1, sombra)


func _madera(p: Plano) -> void:
	_contorno(p)
	# Veta del marco: hebras horizontales en los lados de arriba/abajo y verticales en los demás.
	_marco(p, MARCO_MADERA, func(x: int, y: int) -> float:
		var largo: bool = mini(x, LADO - 1 - x) > mini(y, LADO - 1 - y)
		return Texturas.azar(x / 5 if largo else x, y if largo else y / 5, 3))
	# Tablas horizontales de 8 píxeles, con junta oscura y vetas cortas. En el 9 trozos solo se estira el centro.
	_fondo(p, FONDO_MADERA, func(x: int, y: int) -> int:
		var fila: int = (y - MARGEN) / 8
		if (y - MARGEN) % 8 == 0:
			return 0
		var t: int = 1 + (1 if Texturas.azar(fila, 0, 5) > 0.5 else 0)
		if Texturas.azar(x / 6, y, 9) > 0.95: # veta clara
			t = mini(t + 1, 2)
		return t)
	_clavos(p, CLAVO, MARCO_MADERA[0])


func _piedra(p: Plano) -> void:
	_contorno(p)
	# Sillares del marco: juntas oscuras cada 8 píxeles en los lados de arriba/abajo y en los de izquierda/derecha.
	_marco(p, MARCO_PIEDRA, func(x: int, y: int) -> float:
		var largo: bool = mini(x, LADO - 1 - x) > mini(y, LADO - 1 - y)
		var junta: bool = ((x if largo else y) + 3) % 8 == 0
		return 0.0 if junta else Texturas.azar(x / 4, y / 4, 4))
	_fondo(p, FONDO_PIEDRA, func(x: int, y: int) -> int:
		var r: float = Texturas.azar(x / 3, y / 3, 6)
		return 0 if r < 0.07 else (2 if r > 0.90 else 1))
	_clavos(p, MARCO_PIEDRA[3], MARCO_PIEDRA[0])
