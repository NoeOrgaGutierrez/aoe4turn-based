extends RefCounted
## Texturas para `Lienzo.material()`: aclaran u oscurecen la superficie según (u, v) en píxeles. Deterministas.


## Moteado suave: tierra, cal, paja.
static func ruido(fuerza: float, grano: float = 2.0) -> Callable:
	return func(p: Vector2) -> float: return (_azar(floorf(p.x / grano), floorf(p.y / grano)) - 0.5) * 2.0 * fuerza


## Sillares de `w`×`h` a rompejunta, cada uno con su tono y la junta oscura.
static func silleria(w: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		var fila := floorf(p.y / h)
		var x: float = p.x / w + fposmod(fila, 2.0) * 0.5
		if fposmod(p.y, h) < 1.0 or fposmod(x, 1.0) * w < 1.0:
			return -0.30
		return (_azar(floorf(x), fila) - 0.5) * 0.28


## Hileras de tejas: borde inferior en sombra y cada teja con su tono.
static func tejas(w: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		var fila := floorf(p.y / h)
		var x: float = p.x / w + fposmod(fila, 2.0) * 0.5
		var tono: float = (_azar(floorf(x), fila) - 0.5) * 0.36 - 0.16
		if fposmod(p.y, h) < 1.4:
			return -0.46
		return tono - (0.16 if fposmod(x, 1.0) * w < 1.0 else 0.0)


## Paja o brezo: hebras largas siguiendo la pendiente y un atado oscuro cada `h` píxeles.
static func paja(w: float, h: float) -> Callable:
	return func(p: Vector2) -> float:
		if fposmod(p.y, h) < 1.2:
			return -0.34
		var hebra: float = (_azar(floorf(p.x / w), floorf(p.y / (h * 2.0))) - 0.5) * 0.38
		return hebra - (0.14 if fposmod(p.x, w) < 1.0 else 0.0)


## Tablas verticales de ancho `w`.
static func tablas(w: float) -> Callable:
	return func(p: Vector2) -> float:
		return -0.30 if fposmod(p.x, w) < 1.0 else (_azar(floorf(p.x / w), 0.0) - 0.5) * 0.2


static func _azar(a: float, b: float) -> float:
	var n: int = (int(a) * 73856093) ^ (int(b) * 19349663) ^ 83492791
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
