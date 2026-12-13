# Data Model: Niebla de guerra y exploración

## Vision (nuevo, `src/sim/vision.gd`, parte de `GameState`)

| Campo | Tipo | Notas |
|-------|------|-------|
| `width`, `height` | int | = mapa |
| `explored` | PackedByteArray (w·h) | 1 = alguna vez visible; **monótono**, nunca vuelve a 0 |
| `visible` | PackedByteArray (w·h) | 1 = visible ahora; `visible ⊆ explored`; no se serializa |
| `seen_resources` | Dictionary id → `{type, pos, remaining}` | última instantánea vista |
| `seen_buildings` | Dictionary id → `{kind, origin, size, complete, progress, effort}` | última instantánea vista |

Estado derivado de una casilla: `UNSEEN` (0), `EXPLORED` (1), `VISIBLE` (2).

Funciones: `static create(w, h)`, `update(state, data)`, `cell_state(p)`, `is_visible(p)`, `is_explored(p)`, `knows_resource(id)`, `knows_building(id)`, `footprint_explored(origin, size)`, `to_dict()`, `static from_dict(d)`.

Reglas de `update`:
1. `visible` se pone a 0.
2. Para cada unidad y edificio propios con radio `r` (datos; obra: `site_vision`) se marcan `visible` y `explored` las casillas con `dx²+dy² ≤ r²` dentro del mapa (edificio: desde la casilla de huella más cercana).
3. Memoria: recurso o edificio con alguna casilla visible → instantánea nueva; id ausente del estado y casilla visible → se borra de la memoria.

Invariantes: la exploración no decrece; `visible ⊆ explored`; mismo estado y órdenes ⇒ mismo `Vision` (sin azar).

## Cambios en entidades existentes

- **GameState**: `var vision: Vision`; `to_dict()["vision"]`; `from_dict` lo restaura y llama a `update`.
- **Unit**: sin campos nuevos (radio y `can_work` se leen de datos por `kind`). El explorador es una `Unit` con `kind = "scout"`.
- **Building**: sin campos nuevos (radio por `kind`; radio de obra si `complete == false`).

## Datos

`data/units.json` (añadir):

```json
"villager": { "...": "...", "vision": 4, "can_work": true },
"scout": { "move_per_turn": 8, "carry_capacity": 0,
           "gather_rate": { "food": 0, "wood": 0, "gold": 0, "stone": 0 },
           "cost": { "food": 80 }, "train_turns": 3, "vision": 8, "can_work": false }
```

`data/buildings.json`: `"vision"` por edificio (`town_center` 8; `house`, `lumber_camp`, `mill`, `mining_camp`, `farm` 3).
`data/game_config.json`: `"site_vision": 2`, `"initial_scouts": 1`.

Validación (`GameData._validate`): `vision` entero ≥ 1 en toda unidad y edificio; `can_work` booleano; `scout.move_per_turn ≥ 2 × villager.move_per_turn` (SC-003); `scout.carry_capacity == 0` y `can_work == false`; ningún edificio produce `scout` en esta feature. La validación actual exige `cost`/`train_turns` solo del aldeano; no cambia.

## Motivos de rechazo nuevos

`cannot_work` (el explorador no recolecta, construye, trabaja ni deposita), `unexplored` (objetivo o huella nunca vistos), `not_a_builder` (en `Building.can_build`).
