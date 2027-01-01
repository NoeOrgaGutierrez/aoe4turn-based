class_name WorldMarkers
extends RefCounted
## Marcadores de orden con vida limitada y textos de depósito (FR-026/027). Lógica pura:
## no dibuja ni toca la simulación; la vista consulta `active()` y los dibuja.

const KINDS: Array[String] = ["move", "gather", "build", "rally", "attack", "heal"]
## Segundos que dura cada marcador antes de eliminarse solo.
const LIFETIME := 1.2
const RESOURCE_NAMES := {"wood": "Madera", "food": "Comida", "gold": "Oro", "stone": "Piedra"}

## Cada marcador: {kind: String, cell: Vector2i, age: float}.
var _items: Array[Dictionary] = []


## Añade un marcador del tipo dado; devuelve false (sin añadir) si el tipo es desconocido.
func add(kind: String, cell: Vector2i) -> bool:
	if not KINDS.has(kind):
		push_error("tipo de marcador desconocido: " + kind)
		return false
	_items.append({"kind": kind, "cell": cell, "age": 0.0})
	return true


## Avanza el tiempo y elimina los marcadores caducados.
func advance(delta: float) -> void:
	for m: Dictionary in _items:
		m["age"] = float(m["age"]) + delta
	_items = _items.filter(func(m: Dictionary) -> bool: return float(m["age"]) < LIFETIME)


## Marcadores vivos con progreso `t` en 0..1.
func active() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in _items:
		out.append({"kind": m["kind"], "cell": m["cell"], "t": clampf(float(m["age"]) / LIFETIME, 0.0, 1.0)})
	return out


func is_empty() -> bool:
	return _items.is_empty()


func clear() -> void:
	_items.clear()


## Texto del depósito: cantidad y nombre del recurso ("30 Madera").
static func deposit_text(resource_type: String, amount: int) -> String:
	return "%d %s" % [amount, RESOURCE_NAMES.get(resource_type, resource_type)]
