# Contrato: GameSession (delta de 003)

Se suma a los contratos de 001 y 002. Las acciones se rechazan con `is_resolving == true` (motivo `resolving`).

| Método | Descripción |
|--------|-------------|
| `population() -> Dictionary` | `{current: int, max: int}`; el HUD lo lee |
| `can_build(unit_id: int, kind: String, origin: Vector2i) -> Dictionary` | `{ok, reason}` sin cambiar estado. Motivos: `resolving`, `not_buildable`, `no_resources`, `out_of_bounds`, `blocked`, `unit_in_the_way`, `unreachable` |
| `order_build(unit_ids: Array[int], kind: String, origin: Vector2i) -> Dictionary` | Valida con el primer aldeano, paga el coste, crea la obra (ocupa la huella) y da orden `build` a todos los ids. Devuelve `{ok, reason, building_id}` |
| `order_help_build(unit_ids: Array[int], building_id: int) -> Dictionary` | Orden `build` sobre una obra existente. Motivos: `not_a_site`, `site_full` (≥ `max_builders` aldeanos con orden activa) |
| `cancel_construction(building_id: int) -> bool` | Cancela una obra; reembolso íntegro solo si `progress == 0` |

Cambios en métodos existentes:

- `can_queue` / `queue_unit`: nuevo motivo `population_cap` cuando `current >= max`; no descuenta recursos.

Señales y eventos: `state_changed` tras cada acción válida. El resolutor añade el evento `{type: "built", building_id, pos}` al completarse una casa.
