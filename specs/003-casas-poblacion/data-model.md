# Data Model: Casas y límite de población

## Datos (JSON)

`data/buildings.json`:

```json
{
  "town_center": { "size": [3, 3], "produces": ["villager"], "queue_capacity": 5, "population": 5 },
  "house": { "size": [2, 2], "cost": { "wood": 50 }, "effort": 6, "population": 5, "max_builders": 5, "buildable": true }
}
```

`data/game_config.json`: se añade `"population_cap": 200` y `initial_villagers` pasa a 3 (ver research.md §8).

Validación (`GameData`): `size` > 0; edificios `buildable`: `cost` no vacío con recursos conocidos y > 0, `effort` > 0, `max_builders` > 0; `population` ≥ 0; `population_cap` > 0; `initial_villagers` ≤ población máxima inicial.

## Entidades

### Building (ampliado)

| Campo | Tipo | Notas |
|-------|------|-------|
| `kind` | String | `town_center` o `house` |
| `size` | Vector2i | de datos; casa 2×2 |
| `effort` | int | esfuerzo total copiado de datos al ordenar; 0 en el centro urbano |
| `progress` | int | 0..effort |
| `complete` | bool | true en centro urbano y casas terminadas; false = obra |

`to_dict()`/`from_dict()` incluyen `effort`, `progress`, `complete` (por defecto `complete = true` si faltan, compatible con guardados de 002).

Reglas: una obra (`complete == false`) no aporta población, no produce y ocupa sus casillas. Transición obra → casa cuando `progress >= effort`. Solo se cancela una obra.

### Order (ampliada)

`type = "build"` y `target_building_id: int` (−1 si no aplica). Pasa a `completed` al terminar la obra y a `cancelled` si la obra se cancela.

### Population (derivada, no persistida)

- `current` = unidades vivas + suma de la longitud de todas las colas
- `maximum` = min(`population_cap`, suma de `population` de edificios con `complete`)

## Relaciones

- Aldeano —(orden build)→ Building obra. Por turno solo aportan los primeros `max_builders` aldeanos adyacentes (id ascendente).
- Population lee `state.units`, `state.buildings` y `GameData`.

## Transiciones del aldeano

Ordenar casa → camina → construye (+1/turno) → inactivo al terminar. Si recibe otra orden o muere, la obra conserva el progreso.
