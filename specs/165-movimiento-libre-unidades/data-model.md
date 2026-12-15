# Data Model: Movimiento libre de unidades

Coordenadas: unidades de casilla; el centro de la casilla (x, y) es `(x + 0.5, y + 0.5)`.

## Unit (cambia)
| Campo | Tipo | Notas |
|---|---|---|
| `pos` | Vector2 | Antes `Vector2i`. Redondeado a 1/1000. |
| `path` | Array[Vector2] | Waypoints restantes; vacío = recalcular. |
| `move_per_turn` | float | Distancia real por turno (aldeano 4.0, explorador 8.0). |
| `radius` | float | Dato, 0.2 para todas. Debe ser < 0.5. |
| `reach` | float | Dato, 0.6. Distancia al borde del objetivo para actuar. |

Validación: `radius > 0`, `reach ≥ radius`, `move_per_turn > 0`. Serialización: `pos` y `path` como pares `[x, y]`.

## Order (cambia poco)
`target_pos` pasa a `Vector2` (punto pedido); `target_resource_id`/`target_building_id` no cambian. Al terminar un movimiento,
`target_pos` puede ajustarse al punto libre más cercano (FR-005).

## Obstacle (nuevo, derivado, no se serializa)
| Campo | Tipo | Notas |
|---|---|---|
| `shape` | `rect` \| `circle` | Edificio/agua → rect; recurso → círculo. |
| `rect` / `center`+`r` | Rect2 / Vector2+float | Edificio: huella reducida `obstacle_inset`. |
| `owner` | `building` \| `resource` \| `terrain` | Para el alcance de acción. |

Se reconstruye en `rebuild_occupancy` junto con `GameMap.blocked`. Los edificios `walkable` (granjas) no generan obstáculo.

## NavGrid (nuevo, derivado)
Rejilla de `width·n × height·n` subceldas (`n = nav_subdivision`, 4). Cada subcelda: libre si un círculo de `radius` en su
centro no solapa ningún obstáculo ni sale del mapa. Se recalcula al cambiar edificios/recursos.

## Configuración (datos)
- `data/units.json`: `move_per_turn` (float), `radius`, `reach`, `vision` (casillas).
- `data/game_config.json`: `nav_subdivision` (4), `obstacle_inset` (0.25), `resource_radius` (0.3).
Invariante: `obstacle_inset ≥ radius` (se valida al cargar y en `test_game_data`).

## Eventos del turno (cambian)
`moved`: `{type, unit_id, from: Vector2, to: Vector2, path: Array[Vector2]}`. `gathered`/`deposited`: `pos` continuo.

## Guardado
Versión nueva. Migración de la anterior: `pos = pos + (0.5, 0.5)`, `path = []`, `order.target_pos = target_pos + (0.5, 0.5)`
para órdenes de movimiento.

## Transiciones de estado
Sin cambios en `Unit.State`; la condición "llegó" pasa de `pos == target` a `distancia ≤ ε (0.001)` o, para acciones, `≤ reach`.
