# Modelo de datos: arte del catálogo

No cambian los datos de juego. Solo se regeneran las entradas del catálogo.

## Dibujo del catálogo (`assets/art/catalog.json`)
Clave `categoria/nombre` → `sheet`, `mask`, `frame_size`, `anchor`, `frames`, `directions`, `fps`, `loop`. **Todos los valores
de una clave redibujada deben coincidir con los actuales** (salvo `sheet`/`mask`, que son los PNG nuevos).

| Categoría | Claves | Medida de celda | Fotogramas / direcciones |
|---|---|---|---|
| `unit` | `villager_{idle,walk,walk_food,walk_wood,walk_gold,walk_stone,chop,mine,build,berries,farm}` | 64×72, ancla 32,56 | 2/4/6 × 8 |
| `building` | `house`, `lumber_camp`, `mining_camp`, `mill` (+`_anim`) | 128×160, ancla 64,128 | 4 (3 en `_anim`) × 1 |
| `building` | `town_center` (+`_anim`) | 192×192, ancla 96,144 | 4 (3) × 1 |
| `building` | `farm` (4), `farm_planted`, `farm_growing`, `farm_ready`, `farm_depleted` | 192×112, ancla 96,64 | 1–4 × 1 |
| `resource` | `tree_0..2`, `berry_bush`, `gold_mine`, `stone_mine` | 64×96 / 64×64 | 4 etapas |
| `terrain` | `grass_0..2`, `dirt` (1), `water` (16), `fog` (32) | 64×32, ancla 32,16 | |
| `ui` / `icon` | iconos 24×24, retratos y paneles 48×48, `icon/villager` | | 1 |

## Script de arte
`art/codigo/<categoria>/<nombre>.gd`: `hojas()` y `fotograma(clave, dirección, índice)`. Salida determinista (misma hoja en cada ejecución).

## Suma de edificio (`tests/data/building_checksums.json`)
Por edificio: `anim`, `anim_mask`, `cell3`, `icon`, `mask3`, `portrait`. Se recalculan cuando se redibuja el edificio.
