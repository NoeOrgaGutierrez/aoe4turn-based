# Modelo de datos: Granjas

## Datos (`data/buildings.json`)

| Clave | Tipo | Notas |
|-------|------|-------|
| `walkable` | bool | Si es `true`, las casillas del edificio no bloquean el movimiento (la granja). Por defecto `false`. Se serializa en `Building` |
| `place_near` | Array de String | Opcional y no usado por la granja: tipos de edificio **terminado** junto a cuya huella debe colocarse. Ausente = sin restricción |
| `food_rate` | int ≥ 1 | Comida producida por turno por el trabajador. Su presencia hace al edificio "cultivable" |
| `workers` | int ≥ 1 | Trabajadores simultáneos (1 en la granja). Obligatorio si hay `food_rate` |

Entrada nueva (provisional): `farm` — `size [3,3]`, `cost {wood:60}`, `effort 3`, `max_builders = effort`, `population 0`, `buildable true`, `walkable true`, `food_rate 2`, `workers 1`.

## Estado

- `Building`: campo nuevo `walkable` (serializado); el resto sin cambios (`kind`, `origin`, `size`, `progress`, `effort`, `complete` de 003). No hay cantidad restante: la granja no se agota.
- `Order`: nuevo tipo `farm` (`TYPE_FARM = "farm"`) con `target_building_id`; el resto de campos como en 003. Ya se serializa.
- `Unit`: sin campos nuevos; la comida producida se acumula en `carry_type = "food"` / `carry_amount`.

## Reglas

- `GameData.validate`: `place_near` es un array de tipos de edificio existentes sin repetidos; `food_rate` y `workers` son enteros ≥ 1 y aparecen siempre juntos.
- Colocación válida(farm, origen) = reglas de `can_build` de 003 (sin condición de cercanía; la huella no puede solaparse con otro edificio).
- Ocupante(granja) = aldeanos con orden `farm` activa sobre ella; se puede asignar otro solo si `count < workers`.
- Cultivar: solo granjas con `complete == true`.
- Producción por turno = `min(food_rate, carry_capacity − carry_amount)` si el aldeano está sobre la granja y su carga es comida o está vacía.
- Depósito: `_depot(state, data, pos, "food")` de 004; `stocks.food += carga` solo al depositar.

## Transiciones

- Obra (003): `progress` 0→`effort`, `complete` false→true.
- Aldeano cultivador: `IDLE` → `MOVING_TO_TARGET` (a la granja) → `GATHERING` (produce) → `RETURNING` → `DEPOSITING` → de nuevo `GATHERING`, hasta recibir otra orden (entonces la granja queda libre).
