# Contrato: atajos, órdenes y lógica de interfaz

Interfaces internas entre datos, lógica sin nodos (`src/ui/logic/`) y nodos. Todo es de solo lectura sobre `GameState`;
las acciones que cambian la partida van a `GameSession` (`queue_unit`, `cancel_queued`, `order_build`, `end_turn`, …), sin API nueva en la simulación.

## `HotkeyMap` (RefCounted)

```gdscript
static func load_default() -> HotkeyMap                          # lee res://data/hotkeys.json
func resolve(keycode: Key, ctrl: bool, shift: bool, alt: bool) -> Dictionary
    # {"type": "action", "id": String}  | {"type": "slot", "index": int} | {} (sin coincidencia)
func key_text_for_slot(index: int) -> String                     # texto impreso del botón, p. ej. "Q"
func help_sections() -> Array[Dictionary]                        # [{title, entries:[{keys: String, label: String}]}]
func validate() -> Array[String]                                 # errores: duplicados, teclas reservadas
```

Garantías: `resolve` es pura; `help_sections()` incluye el 100 % de las acciones y casillas (SC-005);
`validate()` devuelve `[]` con los datos entregados (FR-014).

## `CommandCatalog` (RefCounted)

```gdscript
func commands_for(selection: SelectionModel, state: GameState, data: GameData, session: GameSession) -> Array[Dictionary]
    # Command (ver data-model.md), ordenados por slot; solo lo que el contenido declara.
```

- Selección con aldeanos ⇒ órdenes `build` de `buildable_kinds()` con su `slot` (el explorador no recibe `build`).
- Edificio terminado que produce ⇒ órdenes `train` de sus `produces`.
- Obra ⇒ `cancel_site`.
- `enabled` y `disabled_reason` reutilizan `GameSession.can_queue` / el chequeo de recursos actual; no se duplican reglas.

## `SelectionModel` (RefCounted)

```gdscript
func set_units(ids: Array[int]) -> void
func toggle(id: int) -> void                                     # Shift+clic: añade o quita
func select_same_kind(id: int, units: Dictionary) -> void        # misma unit.kind, solo propias y vistas
func prune(alive: Dictionary) -> void
var unit_ids: Array[int]; var building_id: int
```

## `ControlGroups` (RefCounted)

```gdscript
const DOUBLE_PRESS_MS := 350
func assign(n: int, ids: Array[int]) -> void
func recall(n: int, alive: Dictionary, now_ms: int) -> Dictionary   # {"ids": Array[int], "center": bool}
```

## `IdleCycler` (RefCounted)

```gdscript
func next(units: Dictionary, data: GameData) -> int              # id o -1
```

## `MinimapProjection` (RefCounted)

```gdscript
func _init(map_size: Vector2i, px_size: Vector2)
func cell_to_px(cell: Vector2) -> Vector2
func px_to_cell(px: Vector2) -> Vector2
```

## Nodos

- `HotkeyRouter` — señales: `action_triggered(id: String)`, `slot_triggered(index: int)`. Ignora eventos con foco en texto y con la ayuda abierta (salvo `F1`/`Esc`).
- `CommandPanel` — `set_commands(Array[Dictionary])`; señal `command_pressed(command: Dictionary)`; tooltip con nombre, descripción, coste y atajo.
- `SelectionPanel` — `bind(session)`, `set_selection(model)`; cola con `cancel_queued` al clic.
- `Minimap` — `bind(session, camera, view)`; clic/arrastre llama a `CameraController.focus_on`/`position`.
- `CameraController` — nuevo `focus_on(world: Vector2, smooth: bool = true)`.
- `HelpOverlay` — `toggle()`; contenido de `HotkeyMap.help_sections()`.
