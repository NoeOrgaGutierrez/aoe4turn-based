class_name UiScale
extends RefCounted
## Tamaño de la interfaz según la pantalla: está dibujada para 1920×1080 y en una ventana más grande (1440p, 4K) se amplía
## todo, interfaz y mapa, para que se vea igual de grande que en 1080p. En ventanas menores se queda como está.

const REFERENCE := Vector2(1920, 1080)
## La ampliación va a saltos, para que letras y filetes no bailen al estirar la ventana.
const STEP: float = 0.25


static func factor(window: Vector2) -> float:
	return maxf(1.0, snappedf(minf(window.x / REFERENCE.x, window.y / REFERENCE.y), STEP))


## Ajusta la ventana a su tamaño actual. Devuelve si ha cambiado.
static func fit(window: Window) -> bool:
	var f: float = factor(Vector2(window.size))
	if is_equal_approx(f, window.content_scale_factor):
		return false
	window.content_scale_factor = f
	return true


## Lo que hay que ampliar el cursor, que lo pinta el sistema. El navegador ya lo amplía con el zoom de la pantalla.
static func cursor_factor(window: Window) -> float:
	var done: float = DisplayServer.screen_get_scale() if OS.has_feature("web") else 1.0
	return maxf(1.0, window.content_scale_factor / maxf(done, 1.0))
