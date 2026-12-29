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


## Ruido de valores que se repite cada 1.0 en u y en v (`celdas` por lado, `semilla` fija): devuelve 0..1. Con él, dos losas
## vecinas de terreno enlazan sin costura, porque en el borde de una empieza justo lo que acaba en la de al lado.
static func ruido_periodico(celdas: int, semilla: int) -> Callable:
	return func(u: float, v: float) -> float:
		var x: float = fposmod(u, 1.0) * celdas
		var y: float = fposmod(v, 1.0) * celdas
		var x0: int = floori(x)
		var y0: int = floori(y)
		var fx: float = smoothstep(0.0, 1.0, x - x0)
		var fy: float = smoothstep(0.0, 1.0, y - y0)
		var a: float = _azar(posmod(x0, celdas) + semilla * 101, posmod(y0, celdas) + semilla * 37)
		var b: float = _azar(posmod(x0 + 1, celdas) + semilla * 101, posmod(y0, celdas) + semilla * 37)
		var c: float = _azar(posmod(x0, celdas) + semilla * 101, posmod(y0 + 1, celdas) + semilla * 37)
		var d: float = _azar(posmod(x0 + 1, celdas) + semilla * 101, posmod(y0 + 1, celdas) + semilla * 37)
		return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


## Ruido de una dimensión periódico (para que una orilla siga igual de una losa a la siguiente): 0..1.
static func ruido_linea(celdas: int, semilla: int) -> Callable:
	return func(t: float) -> float:
		var x: float = fposmod(t, 1.0) * celdas
		var x0: int = floori(x)
		var f: float = smoothstep(0.0, 1.0, x - x0)
		return lerpf(_azar(posmod(x0, celdas) + semilla * 53, semilla), _azar(posmod(x0 + 1, celdas) + semilla * 53, semilla), f)


## Azar determinista 0..1 por casilla de píxel (no depende del generador global).
static func azar(a: int, b: int, semilla: int = 0) -> float:
	return _azar(float(a + semilla * 7919), float(b))


static func _azar(a: float, b: float) -> float:
	var n: int = (int(a) * 73856093) ^ (int(b) * 19349663) ^ 83492791
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
