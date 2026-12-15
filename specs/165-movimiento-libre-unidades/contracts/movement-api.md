# Contrato interno: movimiento (GameSession ↔ UI ↔ simulación)

El proyecto no expone API externa; este contrato fija las interfaces internas que cambian.

## GameSession
- `order_move(unit_ids: Array[int], target: Vector2) -> void` — antes `Vector2i`. El punto se lleva al mapa válido más cercano.
- `preview_path(unit_id: int, target: Vector2) -> Dictionary` — `{ "path": Array[Vector2], "length": float, "reachable": bool }`;
  sin efectos en el estado.

## NavGrid (src/sim/nav_grid.gd)
- `static build(map: GameMap, obstacles: Array, radius: float, subdivision: int) -> NavGrid`
- `find_path(from: Vector2, to: Vector2, extra_circles: Array = []) -> Array[Vector2]` — sin incluir `from`; vacío si no hay ruta.
- `nearest_free(target: Vector2, extra_circles: Array = []) -> Vector2` — `NO_POINT` si no hay ninguno.
- `sweep_clear(from: Vector2, to: Vector2) -> bool` — el círculo de la unidad recorre el segmento sin tocar obstáculos.

## TurnResolver
- Orden de procesado: id ascendente. Una unidad avanza como máximo `move_per_turn` de longitud de arco.
- Eventos `moved` con `path: Array[Vector2]` (waypoints recorridos, el último = `to`). La UI no modifica estado.

## Garantías (probadas)
1. Dos unidades nunca a distancia < 2·radius al terminar un turno.
2. Ninguna posición dentro de un obstáculo.
3. Mismo estado + semilla ⇒ mismos eventos y posiciones (comparación exacta tras redondeo a 1/1000).
4. Guardar/cargar conserva `pos`, `path` y `target_pos` exactos.
