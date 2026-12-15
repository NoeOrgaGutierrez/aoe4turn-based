# Data Model: Interfaz y atajos de teclado estilo RTS clásico

Nada de esto forma parte de `GameState` ni se guarda con la partida (salvo los campos de contenido en JSON, que son datos estáticos).

## Datos de contenido (JSON)

### `data/hotkeys.json` (nuevo) — Mapa de atajos

| Campo | Tipo | Descripción |
|---|---|---|
| `grid.columns` / `grid.rows` | int | Cuadrícula de órdenes (4×3) |
| `grid.keys` | `Array[String]` | Tecla por casilla, en orden por filas: `Q W E R A S D F Z X C V` |
| `actions[]` | objeto | Atajos globales |
| `actions[].id` | String | `end_turn`, `cancel`, `help`, `idle_villager`, `town_center`, `center_selection`, `last_alert`, `select_same_type`, `group_select_1..9`, `group_assign_1..9` |
| `actions[].keys[]` | `{key, ctrl?, shift?, alt?}` | Una o varias combinaciones (p. ej. `end_turn`: `Enter` y `Space`) |
| `actions[].label` | String | Texto de la ayuda (español) |
| `actions[].group` | String | Sección de la ayuda: «Órdenes», «Selección», «Cámara», «Partida» |

Validación: sin combinación duplicada entre acciones; ninguna en la lista de reservadas del navegador; cada `keys` de la cuadrícula única.

### `data/units.json` y `data/buildings.json` — campos nuevos

| Campo | Tipo | Aplica a | Descripción |
|---|---|---|---|
| `display_name` | String | todos | Nombre mostrado (sustituye `BUILDING_NAMES`, `UNIT_NAME`) |
| `description` | String | todos | Texto del tooltip |
| `slot` | int 0..11 | unidades producibles y edificios construibles | Casilla de su orden en la cuadrícula del productor / aldeano |
| `icon` | String | todos | Clave en `assets/art/catalog.json` (p. ej. `ui/house`) |

## Estado de interfaz (en memoria)

### Orden con atajo (`Command`)
`{id: String, kind: "build"|"train"|"cancel_site"|"rally", target: String, slot: int, key_text: String, name: String, description: String, cost: Dictionary, icon: String, enabled: bool, disabled_reason: String}`. Calculada por `CommandCatalog` a partir de la selección + datos + estado (no se persiste).

### Selección (`SelectionModel`)
`unit_ids: Array[int]` (ordenadas) · `building_id: int` (-1 si no hay). Exclusión mutua unidades/edificio (como hoy).
Operaciones: `set_units`, `toggle(id)` (Shift+clic), `select_same_kind(id, candidates)`, `prune(alive_ids)`.

### Grupo de control (`ControlGroups`)
`groups: Dictionary` (1..9 → `Array[int]` de ids) · `_last_press: {slot: int, at_ms: int}`. Reglas:
- `assign(n, ids)` sustituye el grupo.
- `recall(n, alive_ids, now_ms)` devuelve `{ids, center: bool}`; `center` es true si es la misma tecla dentro de `DOUBLE_PRESS_SEC` (0,35 s). Filtra los ids que ya no existen; grupo vacío ⇒ `ids = []` y no hay cambio de selección.
- No se serializa.

### Aldeano inactivo (`IdleCycler`)
`_cursor: int`. `next(units)` devuelve el siguiente `id` con `can_work` y `state == IDLE`, por id ascendente y cíclico; `-1` si no hay.

### Última alerta (`AlertLog`)
`last: {pos: Vector2, text: String}` o vacío. Se alimenta de eventos de `turn_resolved` que ya existan.

### Elemento de cola (vista de `Building.queue[i]`)
`{unit_kind, remaining, total (= train_turns), icon, cancelable}`. Solo lectura; la cancelación llama a `GameSession.cancel_queued`.

### Proyección del minimapa (`MinimapProjection`)
`size: Vector2` (px) · `map_size: Vector2i` (casillas). `cell_to_px(Vector2) -> Vector2`, `px_to_cell(Vector2) -> Vector2`, `view_polygon(camera_rect_in_cells) -> PackedVector2Array`. Rombo isométrico, `px_to_cell(cell_to_px(c)) ≈ c`, y los píxeles fuera del rombo se acotan al borde.
