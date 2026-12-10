# Contrato: GameSession (fachada entre UI y simulación)

La UI no modifica el estado: solo llama a estos métodos y lee `state`.

## Métodos
- `new_game(seed: int) -> void`: genera mapa, centro urbano y 6 aldeanos; turno 1.
- `order_move(unit_ids: Array[int], target: Vector2i) -> void`: registra orden de mover (destino no transitable → casilla libre más cercana).
- `order_gather(unit_ids: Array[int], resource_id: int) -> void`: registra orden de recolectar.
- `preview_path(unit_id: int, target: Vector2i) -> Dictionary`: `{path: Array[Vector2i], turns: int}` sin cambiar el estado.
- `end_turn() -> void`: resuelve todas las órdenes de forma determinista y sube `turn`. Ignorada si `is_resolving`.
- `finish_resolution() -> void`: la UI la llama al acabar las animaciones (solo si `hold_resolution` es true; si no, `end_turn` la llama solo). Reabre las órdenes y emite `turn_started`.
- `to_dict() -> Dictionary` / `load_dict(d: Dictionary) -> void`: serialización.

## Propiedades de solo lectura
- `state: GameState`, `is_resolving: bool`.

## Señales
- `state_changed`
- `turn_resolved(events: Array[Dictionary])`: eventos para animar (`moved`, `gathered`, `deposited`, `depleted`).
- `turn_started(turn: int)`

## Garantías
- Mismo estado + mismas órdenes ⇒ mismo resultado (FR-016).
- Órdenes durante la resolución se ignoran sin mensaje.
