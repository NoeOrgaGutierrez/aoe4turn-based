# Contrato: GameSession — ampliación 002 (producción)

Delta sobre `specs/001-escenario-inicial/contracts/game-session.md`. Todo lo de 001 sigue vigente.
La UI sigue sin modificar el estado: solo llama a estos métodos y lee `state`.

## Métodos nuevos
- `can_queue(building_id: int, unit_kind: String) -> Dictionary`: `{ok: bool, reason: String}` sin cambiar el estado. `reason` ∈ `""`, `"resolving"`, `"not_producible"`, `"queue_full"`, `"no_resources"`. La UI lo usa para activar/desactivar el botón y mostrar el motivo.
- `queue_unit(building_id: int, unit_kind: String) -> bool`: si `can_queue` es ok, descuenta el coste de `state.stocks`, añade el encargo al final de la cola y emite `state_changed`. Devuelve `false` y no cambia nada si no se puede.
- `cancel_queued(building_id: int, index: int) -> bool`: quita el encargo `index` de la cola y reembolsa su `cost` íntegro. Falso si el índice no existe o `is_resolving`.
- `set_rally_point(building_id: int, target: Vector2i, resource_id: int = -1) -> bool`: fija el punto de reunión. Con `resource_id >= 0` y existente, el punto es el recurso; si no, una casilla (no transitable → casilla libre más cercana). Falso fuera del mapa, con edificio inexistente o `is_resolving`.
- `clear_rally_point(building_id: int) -> void`: elimina el punto de reunión.

## Propiedades de solo lectura (vía `state`)
- `state.buildings[id].queue`, `.rally` (ver `data-model.md`).

## Señales
- `state_changed`: también tras encargar, cancelar y fijar/borrar el punto de reunión.
- `turn_resolved(events)`: nuevo evento `spawned` `{unit_id, building_id, pos}`.

## Garantías
- Encargar descuenta exactamente `cost`; cancelar reembolsa exactamente el `cost` pagado (SC-002).
- Un encargo con `train_turns = T` y cola previa vacía aparece tras exactamente T resoluciones si hay casilla libre (SC-003).
- El aldeano nacido no actúa hasta la resolución siguiente a su aparición.
- Mismo estado + mismas órdenes (incluidos encargos y cancelaciones) ⇒ mismo resultado (FR-013, SC-005).
- Órdenes durante la resolución se ignoran sin mensaje (devuelven `false`).
- Un guardado de 001 (sin `queue`/`rally`) se carga con cola vacía y sin punto de reunión.
