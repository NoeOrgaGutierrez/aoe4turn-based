# Contrato: GameSession (delta sobre 001–006)

Solo se listan los cambios. La UI sigue leyendo `GameSession.state` y enviando órdenes; nunca escribe en `Vision`.

## Lectura (solo lectura)

- `state.vision.cell_state(p: Vector2i) -> int`: `0` nunca vista, `1` explorada sin visión, `2` visible. Fuera del mapa devuelve `0`.
- `state.vision.is_visible(p)`, `is_explored(p)`.
- `state.vision.seen_resources` y `seen_buildings`: instantáneas para dibujar lo recordado.
- `state.vision.knows_resource(id)`, `knows_building(id)`.

## Órdenes

| Función | Cambio |
|---------|--------|
| `order_move(unit_ids, target)` | Sin cambios de regla: acepta casillas nunca vistas (FR-012) y al explorador. |
| `order_gather(unit_ids, resource_id) -> Dictionary` | Ahora devuelve `{ok, reason}` (antes `void`). Rechaza `unexplored` si el recurso no está en la memoria y `cannot_work` si todas las unidades son exploradores; las unidades capaces de la selección reciben la orden y las demás se omiten. |
| `order_build(unit_ids, kind, origin)` | Filtra exploradores (sin aldeanos capaces → `cannot_work`); huella con alguna casilla nunca vista → `unexplored`, sin gastar recursos. |
| `order_help_build`, `order_farm` | Mismo filtro de capacidad; edificio no conocido → `unexplored`. |
| `can_build(unit_id, kind, origin)` | `Building.can_build` añade `not_a_builder` (unidad sin `can_work`) y `unexplored` (después de `out_of_bounds`). |
| `set_rally_point` | Un `resource_id` desconocido se trata como casilla; no revela recursos. |
| `queue_unit` | Sin cambios (el explorador no se produce). |

Motivos nuevos: `cannot_work`, `unexplored`, `not_a_builder`.

## Señales y turno

- `end_turn()` / `turn_resolved`: sin cambios de firma. `Vision.update` se ejecuta al final de la resolución; los eventos no incluyen la visión y la UI la lee del estado al terminar la animación, para no adelantar la revelación.
- `new_game(seed)`: la visión inicial ya está calculada al emitir `turn_started`.

## Guardado y carga

`GameState.to_dict()` incluye `vision.explored` (base64) y las memorias; `from_dict` las restaura y recalcula `visible`. Un guardado sin `vision` carga con la niebla recalculada desde cero.
