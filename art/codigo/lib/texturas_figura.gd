extends RefCounted
## Texturas de materiales de personajes (pelaje, cota de malla, tela acolchada...) para `Lienzo.material()`.
## En un `torno`, (u, v) = (lado del anillo, altura en píxeles); en un elipsoide, (u, v) están entre -1 y 1.

const Texturas := preload("res://art/codigo/lib/texturas.gd")


## Mechones de pelo de animal: rayas verticales claras y oscuras y un borde inferior desflecado.
static func pelaje(fuerza: float = 0.55) -> Callable:
	return func(p: Vector2) -> float:
		var mechon: float = Texturas.azar(int(floorf(p.x)), int(floorf(p.y / 2.4)), 3)
		var punta: float = fposmod(p.y, 2.4)
		return (mechon - 0.5) * fuerza - (0.26 if punta < 0.8 else 0.0)


## Piel de leopardo o de oso pardo: pelo con manchas oscuras.
static func manchas() -> Callable:
	return func(p: Vector2) -> float:
		var mancha: float = Texturas.azar(int(floorf(p.x / 1.5)), int(floorf(p.y / 1.8)), 5)
		return (-0.42 if mancha > 0.80 else 0.0) + (Texturas.azar(int(floorf(p.x)), int(floorf(p.y)), 7) - 0.5) * 0.18


## Anillos de cota de malla: hileras finas y un moteado claro y oscuro.
static func cota() -> Callable:
	return func(p: Vector2) -> float:
		var fila: float = fposmod(p.y, 1.5)
		var fino: float = (Texturas.azar(int(floorf(p.x)), int(floorf(p.y / 1.5)), 9) - 0.5) * 0.34
		return fino + (-0.22 if fila < 0.55 else 0.05)


## Tela acolchada: costuras verticales y horizontales cada pocos píxeles.
static func acolchado(ancho: float = 2.0, alto: float = 3.2) -> Callable:
	return func(p: Vector2) -> float:
		if fposmod(p.y, alto) < 0.8 or fposmod(p.x, ancho) < 0.5:
			return -0.30
		return (Texturas.azar(int(floorf(p.x / ancho)), int(floorf(p.y / alto)), 11) - 0.5) * 0.22


## Lana o lino: moteado muy suave.
static func tela(fuerza: float = 0.14) -> Callable:
	return Texturas.ruido(fuerza, 1.0)


## Cuero: veta fina y alguna arruga.
static func cuero(fuerza: float = 0.16) -> Callable:
	return func(p: Vector2) -> float:
		return (Texturas.azar(int(floorf(p.x)), int(floorf(p.y / 1.6)), 13) - 0.5) * fuerza * 2.0


## Tiras verticales (faldón de cuero con pteruges): una línea oscura entre tira y tira.
static func tiras(ancho: float = 2.0, fuerza: float = 0.30) -> Callable:
	return func(p: Vector2) -> float:
		var t: float = fposmod(p.x, ancho)
		return -fuerza if t < 0.7 else (Texturas.azar(int(floorf(p.x / ancho)), 0, 15) - 0.5) * 0.2


## Madera con nudos y veta a lo largo (u va de un extremo a otro en una cápsula).
static func veta(fuerza: float = 0.22) -> Callable:
	return func(p: Vector2) -> float:
		var nudo: float = Texturas.azar(int(floorf(p.x * 9.0)), 0, 17)
		return (-0.34 if nudo > 0.90 else 0.0) + (Texturas.azar(int(floorf(p.x * 16.0)), 1, 19) - 0.5) * fuerza


## Cuadros o rayas de tela basta.
static func listas(ancho: float = 3.0, fuerza: float = 0.22) -> Callable:
	return func(p: Vector2) -> float:
		return -fuerza if fposmod(p.y, ancho) < 1.0 else 0.0
