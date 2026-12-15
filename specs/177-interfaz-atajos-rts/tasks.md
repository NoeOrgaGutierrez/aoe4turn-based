# Tasks: Interfaz y atajos de teclado estilo RTS clásico (QoL)

**Input**: `specs/177-interfaz-atajos-rts/` (spec.md, plan.md, research.md, data-model.md, contracts/ui-commands.md, quickstart.md)

**Tests**: Obligatorios (principio III, FR-012, SC-006): framework propio `tests/test_*.gd`, ejecutado con
`godot --headless --script tests/run_tests.gd`. Se escriben junto con la lógica de cada historia.

**Organización**: una fase por historia de usuario; **un PR por historia** (orden 1 → 2 y 3 → 4 y 5; la 6 en paralelo a la 3 y se integra después).

## Formato: `[ID] [P?] [Story] Descripción con ruta`

- **[P]**: se puede hacer en paralelo (archivos distintos, sin dependencias pendientes)
- Antes de cada PR de código: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` en verde (FR-015).

---

## Phase 1: Setup

- [ ] T001 Crear la carpeta `src/ui/logic/` (el runner `tests/run_tests.gd` descubre solo los `tests/test_*.gd`, no hay que registrarlos)
- [ ] T002 [P] Crear `data/hotkeys.json` con `grid` (4×3, teclas `Q W E R A S D F Z X C V`) y `actions[]` (`end_turn` con `Enter` y `Space`, `cancel`, `help`, `idle_villager`, `town_center`, `center_selection`, `last_alert`, `select_same_type`, `group_select_1..9`, `group_assign_1..9` con `Mayús+1..9`), con `label` y `group` en español (campos `grid.columns`, `grid.rows`, `grid.keys`, `actions[].id`, `actions[].keys`, `actions[].label`, `actions[].group` de data-model.md `data/hotkeys.json`)

---

## Phase 2: Foundational

**Propósito**: nada bloquea hoy a las historias más allá de la Setup; la lógica sin nodos de cada historia vive en su fase.

- [ ] T003 Confirmar en `src/ui/main.gd` y `src/sim/` (solo lectura) los nombres reales de la fachada `GameSession` (`queue_unit`, `cancel_queued`, `order_build`, `end_turn`, `turn_resolved`, `state_changed`) y ajustar los contratos de las tareas siguientes si difieren

**Checkpoint**: estructura y datos de atajos listos.

---

## Phase 3: User Story 1 - Atajos básicos y ayuda (P1) 🎯 MVP

**Goal**: dar órdenes, fin de turno, cancelar y mover la cámara con teclado; F1 con la lista de atajos.

**Independent Test**: pulsar `Q` con un aldeano/centro urbano seleccionado equivale al clic en su botón; `F1` lista todos los atajos.

### Tests (US1)

- [ ] T004 [P] [US1] `tests/test_hotkey_map.gd`: `resolve` de acciones y casillas, `key_text_for_slot`, `validate()` devuelve `[]` con los datos entregados (sin duplicados ni teclas reservadas del navegador, FR-014)
- [ ] T005 [P] [US1] `tests/test_help_data.gd`: `help_sections()` incluye el 100 % de acciones y casillas de `data/hotkeys.json` (SC-005)
- [ ] T006 [P] [US1] `tests/test_alert_log.gd`: `AlertLog` guarda la última alerta con posición y queda vacío si no hay ninguna

### Implementación (US1)

- [ ] T007 [US1] `src/ui/logic/hotkey_map.gd`: `load_default`, `resolve`, `key_text_for_slot`, `help_sections`, `validate` según contracts/ui-commands.md
- [ ] T008 [P] [US1] `src/ui/logic/alert_log.gd`: última alerta con posición, alimentada desde `GameSession.turn_resolved`
- [ ] T009 [P] [US1] `src/ui/camera_controller.gd`: añadir `focus_on(world, smooth := true)` con interpolación y `_clamp()`, y teclas `Inicio`/`Fin`; mantener flechas y bordes
- [ ] T010 [US1] `src/ui/hotkey_router.gd`: Node con `_unhandled_key_input`, `physical_keycode`, señales `action_triggered(id)` y `slot_triggered(index)`; ignora eventos con foco en `LineEdit`/`TextEdit` y con la ayuda abierta (salvo `F1`/`Esc`)
- [ ] T011 [P] [US1] `src/ui/help_overlay.gd`: overlay `F1` generado desde `HotkeyMap.help_sections()`, con `toggle()`
- [ ] T012 [US1] `src/ui/main.gd` y `src/ui/hud.gd`: cablear el router: casillas → botones actuales de construir/encargar, `end_turn`, `cancel`, `help`, `center_selection` y `last_alert`; mostrar la tecla en cada botón actual; atajo sobre orden no disponible no hace nada y avisa como el botón deshabilitado
- [ ] T013 [US1] Ejecutar import y tests; corregir hasta que pasen

**Checkpoint**: US1 jugable y probada de forma independiente.

---

## Phase 4: User Story 2 - Selección rápida y grupos (P2)

**Goal**: grupos de control, selección por tipo, `Shift`+clic, aldeano inactivo y centro urbano.

**Independent Test**: `Mayús+1` asigna, `1` recupera, `1 1` centra la cámara.

### Tests (US2)

- [ ] T014 [P] [US2] `tests/test_selection_model.gd`: `set_units`, `toggle` (añadir/quitar), `select_same_kind` (solo propias y vistas), `prune`, exclusión unidades/edificio
- [ ] T015 [P] [US2] `tests/test_control_groups.gd`: `assign`, `recall`, doble pulsación con `now_ms` inyectado (≤ 350 ms), grupo con muertos, grupo vacío sin cambio de selección
- [ ] T016 [P] [US2] `tests/test_idle_cycler.gd`: siguiente inactivo cíclico por id, `-1` sin aldeanos inactivos

### Implementación (US2)

- [ ] T017 [P] [US2] `src/ui/logic/selection_model.gd` según contrato
- [ ] T018 [P] [US2] `src/ui/logic/control_groups.gd` según contrato (`DOUBLE_PRESS_MS := 350`, sin serializar)
- [ ] T019 [P] [US2] `src/ui/logic/idle_cycler.gd` según contrato
- [ ] T020 [US2] `src/ui/selection_controller.gd`: usar `SelectionModel`; doble clic (`double_click`) selecciona el mismo tipo; `Shift`+clic añade o quita
- [ ] T021 [US2] `src/ui/main.gd`: cablear acciones `group_assign_N`, `group_select_N` (con centrado en doble pulsación), `select_same_type`, `idle_villager` y `town_center` (selecciona y `focus_on`)
- [ ] T022 [US2] Ejecutar import y tests; corregir hasta que pasen

**Checkpoint**: US1 + US2 funcionan.

---

## Phase 5: User Story 3 - Rediseño del HUD (P3)

**Goal**: disposición clásica, órdenes desde datos, panel de selección y tooltips.

**Independent Test**: seleccionar unidad y edificio y comprobar nombre, retrato, estadísticas y órdenes con atajo; añadir una unidad en datos sin tocar código del panel.

### Tests (US3)

- [ ] T023 [P] [US3] `tests/test_ui_content_data.gd`: todas las unidades y edificios de `data/units.json` y `data/buildings.json` tienen `display_name`, `description` e `icon` (existente en `assets/art/catalog.json`); `slot` 0..11 sin repetir dentro de cada productor/aldeano
- [ ] T024 [P] [US3] `tests/test_command_catalog.gd`: órdenes `build`/`train`/`cancel_site` desde datos, `enabled`/`disabled_reason` reutilizando `GameSession.can_queue`, el explorador no recibe `build`, y una unidad ficticia añadida solo en datos aparece sin cambiar código (SC-007)

### Implementación (US3)

- [ ] T025 [US3] Añadir `display_name`, `description`, `slot`, `icon` a todas las entradas de `data/units.json` y `data/buildings.json` citando data-model.md `units/buildings.display_name`, `description`, `slot` (int 0..11) e `icon` (clave de `assets/art/catalog.json`)
- [ ] T026 [US3] `src/ui/logic/command_catalog.gd`: `commands_for(selection, state, data, session)` según contrato
- [ ] T027 [P] [US3] `src/ui/command_panel.gd/.tscn`: cuadrícula 4×3, tecla visible por botón, tooltip con nombre, descripción, coste y atajo, señal `command_pressed`
- [ ] T028 [P] [US3] `src/ui/selection_panel.gd/.tscn`: nombre, retrato/icono provisional, estadísticas y lista de unidades seleccionadas (FR-008); absorbe `building_panel`
- [ ] T029 [US3] `src/ui/hud.gd/.tscn`: barra superior (recursos, población, fin de turno, velocidad, mensajes), panel de selección centrado abajo, órdenes abajo a la izquierda, hueco para minimapa abajo a la derecha sin solaparse en ventana pequeña; eliminar `BUILD_NAMES`, `BUILDING_NAMES`, `UNIT_NAME`, `UNIT_KIND`
- [ ] T030 [US3] `src/ui/main.gd`: enrutar `slot_triggered` y `command_pressed` a `GameSession`; borrar `building_panel.gd/.tscn` y referencias
- [ ] T031 [US3] Ejecutar import y tests; corregir hasta que pasen

**Checkpoint**: HUD nuevo completo.

---

## Phase 6: User Story 4 - Cola de producción (P4)

**Goal**: cola con iconos, progreso y cancelación por clic.

**Independent Test**: encolar 3 aldeanos, cancelar uno con clic y ver el reembolso.

- [ ] T032 [P] [US4] `tests/test_command_catalog.gd`: añadir casos de elementos de cola (`unit_kind`, `remaining`, `total`, `icon`) y reembolso íntegro vía `GameSession.cancel_queued`
- [ ] T033 [US4] `src/ui/logic/command_catalog.gd`: función de vista de cola desde `Building.queue` (solo lectura; `total` = `train_turns` del dato)
- [ ] T034 [US4] `src/ui/selection_panel.gd`: dibujar cola con iconos y progreso del elemento actual; clic llama a `GameSession.cancel_queued(id, index)`
- [ ] T035 [US4] Ejecutar import y tests; corregir hasta que pasen

---

## Phase 7: User Story 5 - Minimapa (P5)

**Goal**: minimapa isométrico con niebla, clic y arrastre.

**Independent Test**: clic/arrastre centra la cámara; sin enemigos ocultos.

- [ ] T036 [P] [US5] `tests/test_minimap_projection.gd`: ida y vuelta `px_to_cell(cell_to_px(c)) ≈ c`, acotado al borde del rombo, polígono de vista
- [ ] T037 [US5] `src/ui/logic/minimap_projection.gd`: `cell_to_px`, `px_to_cell`, `view_polygon`
- [ ] T038 [US5] `src/ui/minimap.gd`: `Control` con textura de terreno generada una vez, edificios y unidades por color de jugador, rectángulo de vista, niebla vía `Vision.cell_state` (enemigos solo en casillas visibles; edificios con `knows_building`), redibujo solo con `state_changed`/cambio de cámara; clic y arrastre llaman a `CameraController.focus_on(world, false)` (sin suavizado al arrastrar)
- [ ] T039 [US5] Colocar el minimapa en `src/ui/hud.tscn` (abajo a la derecha) y cablearlo en `src/ui/main.gd`
- [ ] T040 [US5] Test headless de niebla: ninguna entidad enemiga no visible entra en la lista de puntos del minimapa (extraer el filtrado a una función sin nodos en `minimap_projection.gd` o `minimap.gd` testeable) en `tests/test_minimap_projection.gd`
- [ ] T041 [US5] Ejecutar import y tests; corregir hasta que pasen

---

## Phase 8: User Story 6 - Arte de la interfaz (P6)

**Goal**: marcos, iconos de órdenes y recursos, retratos y cursor propios. Seguir el **bucle de arte** de `CLAUDE.md` (mínimo 2 rondas) y `docs/ART.md`; abrir `art/reference/estilo-isometrico.png` antes de empezar.

- [ ] T042 [P] [US6] `art/codigo/interfaz/marcos.gd`: marcos de panel (selección, órdenes, minimapa, barra superior) → `assets/art/ui/`; generar, validar, revisar vistas y anotar `.arte/revision.md`
- [ ] T043 [P] [US6] `art/codigo/interfaz/iconos_ordenes.gd`: un icono por orden (casas, edificios, unidades, cancelar) con las `icon` de `data/*.json`
- [ ] T044 [P] [US6] `art/codigo/interfaz/iconos_recursos.gd`: iconos de recursos y población de la barra superior
- [ ] T045 [P] [US6] `art/codigo/interfaz/retratos.gd`: retratos de unidades y edificios para el panel de selección
- [ ] T046 [P] [US6] `art/codigo/interfaz/cursor.gd`: cursor propio
- [ ] T047 [US6] Registrar los PNG en `assets/art/catalog.json`, sustituir marcadores provisionales en HUD y comprobar `tests/test_no_placeholders` y `art/codigo/validar.gd`
- [ ] T048 [US6] Actualizar `CREDITS.md` solo si se usa algún recurso externo
- [ ] T049 [US6] Ejecutar import y tests; resumir las rondas de arte en la descripción del PR

---

## Phase 9: Polish

- [ ] T050 [P] Actualizar `docs/` (atajos y disposición del HUD) con un enlace a `data/hotkeys.json` como origen único
- [ ] T051 Recorrer la validación manual de `quickstart.md` en escritorio y en la exportación web (teclas `Mayús+1..9`, sin choques con el navegador)
- [ ] T052 Comprobar rendimiento (60 fps con HUD y minimapa) y que `GameState` no cambió (FR-015)

---

## Dependencias y orden

- Setup (T001-T002) → Foundational (T003) → historias.
- US1 primero (MVP). US2 y US3 dependen de US1 y pueden ir en paralelo. US4 y US5 dependen de US3. US6 va en paralelo a US3 y se integra (T047) tras US3.
- `main.gd`, `hud.gd` y `selection_controller.gd` se tocan en varias historias: no hacerlo en paralelo entre PR, fusionar en orden.

## Paralelo (ejemplo US1)

```text
T004, T005, T006 (tests)   |   T008, T009, T011 (alert_log, cámara, ayuda)
```

## Estrategia

- **MVP**: Phase 1-3 (US1). Validar con `quickstart.md` H1 y fusionar antes de seguir.
- Entrega incremental: un PR por historia, cada uno deja el juego arrancando con todos los tests en verde.
