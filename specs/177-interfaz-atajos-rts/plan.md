# Implementation Plan: Interfaz y atajos de teclado estilo RTS clásico (QoL)

**Branch**: `feature/issue-177-plan-20261215-1200` | **Date**: 2026-12-15 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/177-interfaz-atajos-rts/spec.md`

## Summary

Se reorganiza la interfaz sin tocar la simulación. La lógica nueva (mapa de atajos, grupos de control,
selección por tipo / `Shift`, aldeano inactivo, catálogo de órdenes, proyección del minimapa) vive en clases
`RefCounted` sin nodos en `src/ui/logic/`, con tests headless. Los nodos solo la usan:

- `HotkeyRouter` (Node) traduce `InputEventKey` en acciones del **mapa de atajos** (`data/hotkeys.json`) y las
  despacha a la selección, la cámara, la sesión y la ayuda.
- Las **órdenes** de cada unidad/edificio salen de los datos (`data/units.json`, `data/buildings.json`:
  `display_name`, `description`, `slot`, `icon`); el **atajo** de cada orden lo fija su casilla en la
  cuadrícula (`Q W E R / A S D F / Z X C V`), definida en `data/hotkeys.json`. Sustituye `BUILD_NAMES`,
  `BUILDING_NAMES`, `UNIT_NAME` y `UNIT_KIND` hardcodeados en `hud.gd` y `building_panel.gd`.
- Nuevos nodos de HUD: `CommandPanel` (cuadrícula con tooltip), `SelectionPanel` (retrato, estadísticas,
  lista multi-selección, cola de producción), `Minimap` y `HelpOverlay` (F1). `Hud` queda como barra
  superior + fin de turno + velocidad + mensajes.
- `CameraController` gana `focus_on(pos)` suave y cámara por teclado con límites.
- Arte propio con `art/codigo/` (marcos, iconos de órdenes, retratos, cursor) en una historia aparte.

Se entrega en las 6 historias de la spec, un PR por historia (orden: 1 → 2 y 3 → 4 y 5; 6 en paralelo a 3).

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7

**Primary Dependencies**: ninguna nueva

**Storage**: `data/hotkeys.json` (nuevo) y campos nuevos en `data/units.json` y `data/buildings.json`. Los grupos
de control **no** se guardan (estado de interfaz, `GameState` no cambia). `UserSettings` no cambia (sin remapeo).

**Testing**: framework propio headless (`godot --headless --script tests/run_tests.gd`), `tests/test_*.gd`

**Target Platform**: escritorio (Windows/Linux) y web (HTML5); solo API de Godot soportadas en web

**Project Type**: juego de escritorio/web (simulación en `src/sim/`, presentación en `src/ui/`)

**Performance Goals**: 60 fps con HUD y minimapa; el minimapa solo redibuja con `state_changed`, cambio de
cámara o niebla, no cada fotograma; textura de terreno generada una vez

**Constraints**: ninguna regla de simulación cambia (FR-015); la UI solo lee el estado y llama a la
fachada `GameSession` (principio II); sin teclas reservadas del navegador (FR-014); recursos propios (principio I)

**Scale/Scope**: mapa 64×64; decenas de unidades; ~6 tipos de edificio y 2 de unidad; 12 casillas de órdenes

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio / restricción | Estado | Notas |
|---|---|---|
| I. Originalidad | ✔ | Se copian solo organización y atajos (convenciones del género). Nombres, textos, iconos, arte, fuentes y audio propios; arte dibujado con `art/codigo/`. |
| II. Reglas separadas de la presentación | ✔ | Lógica de grupos, selección, inactivos, atajos y proyección del minimapa en `src/ui/logic/` (`RefCounted`, sin nodos). Los nodos leen estado y llaman a `GameSession`. No se modifica `GameState`. |
| III. Reglas probadas primero | ✔ | Tests headless por historia (ver `quickstart.md`); FR-012. No hay reglas de simulación nuevas. |
| IV. Contenido basado en datos | ✔ | Nombres, descripciones, casilla, icono y producibles salen de JSON; añadir una unidad/edificio no toca código del panel (FR-003, SC-007). |
| V. Incremental y simple | ⚠ justificado | Ver Complexity Tracking. |
| Plataformas / web | ✔ | Mismas teclas en escritorio y web: grupos con `Mayús+1..9` (`Ctrl+1..9` lo captura el navegador). Ver Decisiones a revisar. |
| Rendimiento IA < 2 s | ✔ | No se toca la IA ni la resolución del turno. |

**Re-check post-diseño**: sin cambios; sin violaciones injustificadas.

## Decisiones a revisar por Noe

1. **Grupos de control, mismas teclas en web y escritorio**: Chrome/Firefox reservan `Ctrl+1..9` (cambiar de pestaña) y el
   juego no lo recibe. Para que escritorio (`godot`) y navegador usen **las mismas teclas**, los grupos se asignan con
   `Mayús+1..9` en ambas plataformas (no se usa `Ctrl+1..9`) y se seleccionan con `1..9`. La ayuda muestra solo esa
   combinación. Esto concreta el `Ctrl+número` de la spec (FR-004) sustituyéndolo por `Mayús+número`.
2. **Atajos globales concretos** (la spec fija solo algunos): cámara con flechas (ya existen) y bordes;
   `Inicio` centra en la selección; `Fin` va a la última alerta; `Mayús+T` selecciona todas las unidades del
   mismo tipo (además del doble clic); `.` aldeano inactivo; `H` centro urbano; `Intro`/`Espacio` fin de turno;
   `Esc` cancela; `F1` ayuda. No se usan WASD porque chocan con la cuadrícula de órdenes.
3. **Teclas físicas**: se usan `physical_keycode` para que la cuadrícula de letras tenga la misma forma
   en cualquier distribución (el texto del botón muestra la tecla impresa).
4. **Cuadrícula 4×3** (12 casillas) para el panel de órdenes; si en el futuro hacen falta más, se amplía
   en `data/hotkeys.json`.
5. **«Última alerta»**: hoy no existe un registro de alertas. Se usa el último mensaje con posición que ya
   emita el juego (p. ej. fin de obra/unidad producida) si lo hay; si no, no hace nada (spec, Supuestos).
   El plan lo implementa como un `AlertLog` mínimo en la UI alimentado por `GameSession.turn_resolved`.

## Project Structure

### Documentation (this feature)

```text
specs/177-interfaz-atajos-rts/
├── plan.md              # Este archivo
├── research.md          # Fase 0
├── data-model.md        # Fase 1
├── quickstart.md        # Fase 1
├── contracts/
│   └── ui-commands.md   # Fase 1: datos de atajos/órdenes y API de la lógica de UI
└── tasks.md             # /speckit-tasks (no lo crea /speckit-plan)
```

### Source Code (repository root)

```text
data/
├── hotkeys.json                 # NUEVO: cuadrícula de órdenes y atajos globales
├── units.json                   # + display_name, description, slot, icon
└── buildings.json               # + display_name, description, slot, icon

src/ui/
├── logic/                       # NUEVO: RefCounted sin nodos (principio II)
│   ├── hotkey_map.gd            #   carga hotkeys.json; resuelve (tecla+modificadores) → acción; texto de ayuda
│   ├── command_catalog.gd       #   órdenes disponibles para una selección, desde datos
│   ├── selection_model.gd       #   selección múltiple, por tipo, Shift añadir/quitar
│   ├── control_groups.gd        #   grupos 1..9, doble pulsación
│   ├── idle_cycler.gd           #   siguiente aldeano inactivo
│   ├── alert_log.gd             #   última alerta con posición
│   └── minimap_projection.gd    #   celda ↔ píxel del minimapa y rectángulo de la vista
├── hotkey_router.gd             # NUEVO: Node; InputEventKey → acciones
├── command_panel.gd/.tscn       # NUEVO: cuadrícula de órdenes + tooltip
├── selection_panel.gd/.tscn     # NUEVO: retrato, estadísticas, lista, cola (absorbe building_panel)
├── minimap.gd                   # NUEVO: Control; dibuja y mueve la cámara
├── help_overlay.gd              # NUEVO: F1, generado desde HotkeyMap
├── hud.gd / hud.tscn            # barra superior y composición; pierde build_box/info_label
├── building_panel.gd/.tscn      # se sustituye por selection_panel (historia 3/4)
├── camera_controller.gd         # + focus_on(), teclas
├── selection_controller.gd      # usa SelectionModel; doble clic y Shift+clic
└── main.gd                      # cableado

art/codigo/interfaz/             # marcos, iconos de órdenes, retratos, cursor (historia 6)
assets/art/ui/                   # PNG generados
tests/
├── test_hotkey_map.gd
├── test_command_catalog.gd
├── test_selection_model.gd
├── test_control_groups.gd
├── test_idle_cycler.gd
├── test_alert_log.gd
├── test_minimap_projection.gd
├── test_help_data.gd
└── test_ui_content_data.gd      # campos de datos presentes en todas las unidades/edificios
```

**Structure Decision**: se mantiene la separación actual `src/sim` / `src/ui`; se añade `src/ui/logic/` para
la lógica de interfaz sin nodos, de modo que sea testeable en headless (FR-012) sin mezclarla con la simulación.

## Reparto por historia (un PR por historia)

| Historia | Contenido | Archivos principales |
|---|---|---|
| 1 (P1) | `HotkeyMap`, `HotkeyRouter`, `AlertLog`, cámara por teclado y `focus_on`, `HelpOverlay`, `data/hotkeys.json`; atajos sobre los botones **actuales** (construir, encargar, fin de turno, `Esc`) | `logic/hotkey_map.gd`, `hotkey_router.gd`, `help_overlay.gd`, `camera_controller.gd` |
| 2 (P2) | `SelectionModel`, `ControlGroups`, `IdleCycler`, doble clic, `Shift`+clic, `H`, `.` | `logic/*`, `selection_controller.gd` |
| 3 (P3) | Campos de datos, `CommandCatalog`, `CommandPanel`, `SelectionPanel`, nuevo `hud.tscn` y disposición; elimina nombres hardcodeados | `data/*.json`, `command_*`, `selection_panel.*` |
| 4 (P4) | Cola con iconos, progreso y cancelación por clic dentro de `SelectionPanel` | `selection_panel.gd` |
| 5 (P5) | `MinimapProjection`, `Minimap` con niebla | `logic/minimap_projection.gd`, `minimap.gd` |
| 6 (P6) | Arte propio con bucle de arte; sustituye marcadores provisionales | `art/codigo/interfaz/*`, `assets/art/ui/*`, `CREDITS.md` si procede |

## Complexity Tracking

| Elemento | Por qué | Alternativa más simple descartada |
|---|---|---|
| Carpeta `src/ui/logic/` con 7 clases pequeñas | FR-012 exige lógica sin nodos y testeable en headless | Dejarla en los controladores de nodos: no se puede testear sin escena |
| `data/hotkeys.json` | Un único origen para atajos, botones y ayuda (FR-002, SC-005) | Constantes en código: la ayuda y los atajos podrían divergir |
| Atajo por **casilla** de cuadrícula (no por orden) | Atajos estables y sin colisiones; sale de datos (FR-003) | Una letra por orden: obliga a gestionar colisiones por unidad |
| `AlertLog` mínimo | «Última alerta» necesita un origen; evita acoplar la cámara a eventos de turno | Omitir el atajo: la spec lo pide |
