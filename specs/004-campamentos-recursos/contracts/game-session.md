# Contrato: GameSession (delta de 004)

Se suma a 001–003. `can_build`, `order_build`, `order_help_build` y `cancel_construction` no cambian: aceptan cualquier `kind` con `buildable: true`.

| Método | Descripción |
|--------|-------------|
| `buildable_kinds() -> Array[String]` | Tipos construibles en orden estable (id alfabético); lo usa el HUD. Solo lectura |

Comportamiento del resolutor:

- Depósito: edificio terminado más cercano que acepte el tipo de carga (empate: menor id). El evento `deposited` no cambia.
- Sin depósito válido: el aldeano conserva carga y orden y reintenta cada turno (en 001 se cancelaba la orden).
- El evento `built` (003) se emite también al terminar un campamento.

Datos: `buildings.json` gana `accepts` (ver [data-model.md](../data-model.md)).
