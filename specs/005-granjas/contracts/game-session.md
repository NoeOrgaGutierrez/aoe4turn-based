# Contrato: GameSession (delta de 005)

Se suma a 001–004. `can_build`, `order_build`, `order_help_build` y `cancel_construction` no cambian de firma: aceptan `farm` por ser `buildable: true`.

## Cambios en métodos existentes

| Método | Cambio |
|--------|--------|
| `can_build(unit_id, kind, origin)` / `order_build(...)` | La granja se coloca en cualquier zona válida; solo `blocked`/límites/recursos la rechazan. La razón `not_near_dropoff` solo aplica a tipos con `place_near` (no la granja). No gasta madera |

## Método nuevo

| Método | Descripción |
|--------|-------------|
| `order_farm(unit_ids: Array[int], building_id: int) -> Dictionary` | Asigna un aldeano a una granja terminada. Devuelve `{ok, reason, assigned_id}` |

Razones de rechazo de `order_farm` (sin cambiar el estado): `resolving`, `not_a_farm` (no existe, no es cultivable o está en obra), `farm_occupied` (ya hay `workers` aldeanos con orden `farm` activa sobre ella, sin contar al propio solicitante), `unreachable` (ninguna casilla de la granja es accesible).

Con varios aldeanos solo se asigna el de menor id (`assigned_id`); los demás conservan su orden.

## Orden `farm`

`Order.TYPE_FARM` con `target_building_id`. Dura hasta recibir otra orden; no se completa sola.

## Comportamiento del resolutor

- `_farm_unit`: camina a las casillas de la granja (transitables); produce `food_rate` por turno como carga de comida; con la carga llena deposita en el depósito terminado más cercano que acepte comida (004) y regresa. Sin depósito válido conserva carga y orden y reintenta.
- Eventos: `moved` y `deposited` sin cambios; la producción emite `gathered` con `resource_type: "food"` y `resource_id: -1` (no hay nodo de recurso). `built` se emite al terminar la obra de granja.

Datos: ver [data-model.md](../data-model.md).
