# Research: Interfaz y atajos de teclado estilo RTS clásico

No quedan `NEEDS CLARIFICATION`. Decisiones tomadas tras leer `hud.gd`, `building_panel.gd`,
`selection_controller.gd`, `camera_controller.gd`, `main.gd`, `user_settings.gd` y `data/*.json`.

## R1. Dónde vive la lógica sin nodos

- **Decisión**: clases `RefCounted` en `src/ui/logic/`, consumidas por los nodos.
- **Razón**: FR-012 y principios II/III. Hoy `selection_controller.gd` mezcla ratón, selección y órdenes; no es testeable en headless.
- **Alternativas**: poner la lógica en `src/sim/` (descartado: son datos de interfaz, no de partida; no deben guardarse ni afectar al determinismo); dejarla en los nodos (no testeable).

## R2. Origen de los atajos

- **Decisión**: `data/hotkeys.json` define la cuadrícula 4×3 (`Q W E R / A S D F / Z X C V`) y los atajos
  globales. `HotkeyMap` lo carga y genera tanto la resolución de teclas como el texto de F1.
- **Razón**: un único origen impide ayuda obsoleta (SC-005); letras por orden de la cuadrícula (spec).
- **Alternativas**: `InputMap` de Godot (descartado: no expresa «tecla según casilla visible» ni genera la ayuda; y los eventos
  de `InputMap` no son fáciles de probar en headless); tabla en código (diverge de la ayuda).

## R3. Atajos de órdenes: por casilla, no por orden

- **Decisión**: cada orden declara `slot` (0..11) en los datos de su unidad/edificio; el atajo es la tecla de esa casilla. En una
  selección mixta se usa el panel visible (spec, borde «misma letra»).
- **Razón**: sin colisiones y sin lógica por tipo (FR-003). Añadir un edificio solo requiere elegir `slot`.
- **Alternativas**: letra libre por orden en los datos (colisiones posibles entre contenidos, hay que validarlas).

## R4. Teclas físicas y distribución española

- **Decisión**: `InputEventKey.physical_keycode` para letras, dígitos y `.`; el botón muestra `OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(...))`.
- **Razón**: la forma de la cuadrícula se conserva en AZERTY/QWERTZ. En web `physical_keycode` está soportado.
- **Alternativas**: `keycode` (cambia la forma de la cuadrícula).

## R5. Teclas reservadas y web

- **Decisión**: no se usan `Ctrl+W/T/N/R/Q`, `F5`, `F11`, `F12`, `Alt+←/→`, etc. `Ctrl+1..9` se descarta porque
  Chrome/Firefox lo reservan para cambiar de pestaña y `preventDefault` no lo evita. Los grupos se asignan con `Mayús+1..9`
  **en escritorio y en web**, para que las teclas sean las mismas en ambas; la ayuda muestra solo esa combinación.
- **Razón**: FR-014 exige que la versión web funcione igual, y Noe pidió las mismas teclas en navegador y con `godot`.
- **Alternativas**: `Ctrl` en escritorio y `Mayús` en web (teclas distintas, descartado por Noe).

## R6. Cola de producción y cancelación

- **Decisión**: la cola ya está en `Building.queue` (`{unit_kind, cost, remaining}`) y `GameSession.cancel_queued(id, index)`
  reembolsa íntegro. La UI solo dibuja iconos y progreso (`remaining` frente a `train_turns` del dato) y llama a esa fachada.
- **Razón**: FR-010 sin reglas nuevas (FR-015).

## R7. Minimapa

- **Decisión**: `Control` que dibuja un rombo isométrico (coherente con el mapa) con una `ImageTexture` de terreno
  creada una vez desde `GameMap`, y capas dinámicas con `_draw()`: edificios y unidades por color de jugador, rectángulo de vista. La niebla usa
  `Vision.cell_state` (oculto / explorado / visible), igual que `fog_layer.gd`: solo se pintan entidades enemigas en casillas visibles,
  y edificios con `knows_building`. La proyección celda↔píxel y el rectángulo de la vista están en `MinimapProjection` (testeable).
- **Razón**: FR-011; barato (redibuja con `state_changed` o cambio de cámara).
- **Alternativas**: segundo `SubViewport` con cámara cenital (más coste y revelaría lo que la niebla oculta si no se filtra).

## R8. Cámara

- **Decisión**: `CameraController.focus_on(world_pos)` interpola con `lerp` por fotograma hacia un objetivo y reutiliza `_clamp()`;
  las flechas ya existen (`ui_left/right/up/down`). `Inicio` centra en la selección y `Fin` en la última alerta.
- **Razón**: «con suavidad y dentro de los límites» (FR-006) con el mínimo código.

## R9. Doble pulsación y doble clic

- **Decisión**: intervalo fijo de 0,35 s (`const DOUBLE_PRESS_SEC`) medido con `Time.get_ticks_msec()` inyectado como parámetro
  en `ControlGroups` y `SelectionController` para poder probarlo; el doble clic usa `InputEventMouseButton.double_click`.
- **Razón**: spec («intervalo corto fijo»); determinista en tests.

## R10. Foco y menús

- **Decisión**: `HotkeyRouter` ignora el evento si `get_viewport().gui_get_focus_owner()` es un `LineEdit`/`TextEdit` o si la ayuda está abierta
  (salvo `F1`/`Esc`). Usa `_unhandled_key_input` para que los controles con foco consuman antes.

## R11. Arte de la interfaz

- **Decisión**: historia 6 con `art/codigo/interfaz/` (ya existen `iconos.gd` y `paneles.gd`), estilo de
  `art/reference/estilo-isometrico.png`, marcadores provisionales (iconos actuales de `assets/art/ui/`) hasta integrarlo. Bucle de arte de `CLAUDE.md`.
