# Implementation Plan: Niebla de guerra y exploración

**Branch**: `feature/007-niebla-guerra-exploracion` (trabajo en `feature/issue-23-plan-20261213-2000`) | **Date**: 2026-12-13 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/007-niebla-guerra-exploracion/spec.md`

## Summary

Séptima porción (versión 0.3 Presentación). Enfoque técnico:

- **Simulación** (principio II): clase nueva `Vision` (`src/sim/vision.gd`, `RefCounted`) en `GameState.vision`. Guarda,
  por casilla, un mapa de bytes `explored` y otro `visible`, más la **memoria** de lo visto (recursos y edificios tal
  como estaban la última vez). `Vision.update(state, data)` recalcula todo y se llama al final de
  `TurnResolver.resolve` (con las posiciones ya resueltas), al generar la partida y al cargar. Radio circular
  (`dx²+dy² ≤ r²`) sin línea de visión, recortado al mapa; un edificio mide desde la casilla de su huella más cercana.
- **Datos** (principio IV): `vision` en `units.json` y `buildings.json`; `site_vision` (obra) e `initial_scouts` en
  `game_config.json`; unidad nueva `scout` (explorador) con `can_work: false`.
- **Reglas**: las órdenes se validan contra la visión en `GameSession` y `Building.can_build`; el explorador rechaza las
  órdenes económicas; `TurnResolver._next_resource` solo elige recursos ya conocidos (si no, la reasignación automática
  filtraría la posición de recursos nunca vistos). El pathfinding no cambia (mapa real).
- **Presentación**: capa de niebla (`TileMapLayer`) con tiles por estado y máscara de vecinos para fronteras suaves;
  `IsoMapView` dibuja recursos y edificios desde la memoria donde no hay visión actual; el HUD no muestra lo desconocido.
  El arte (niebla y explorador) lo dibuja la IA de los runners en historias aparte.

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7.2 estable (igual que 001–006)

**Primary Dependencies**: ninguna externa

**Storage**: `data/units.json` (`scout`, `vision`, `can_work`), `data/buildings.json` (`vision`), `data/game_config.json` (`site_vision`, `initial_scouts`); `GameState.to_dict()` gana la clave `vision` (exploradas en base64 + memoria)

**Testing**: runner propio (`godot --headless --script tests/run_tests.gd`); tests nuevos `tests/test_vision.gd` y `tests/test_scout.gd`; ajustes a tests existentes (research §9)

**Target Platform**: escritorio (Windows, Linux) y web HTML5 (`PackedByteArray` y `Marshalls` funcionan en web)

**Project Type**: juego de escritorio/web (proyecto Godot)

**Performance Goals**: turno completo en mapa 64×64 con todas las unidades y edificios < 2 s (SC-008); coste de `Vision.update` ≈ O(entidades × r²) (≤ 289 casillas por unidad con r = 8)

**Constraints**: determinismo total (sin azar nuevo); simulación sin dependencias de escena; contratos 001–006 intactos salvo `order_gather` (de `void` a `Dictionary`, compatible con quien ignore el resultado); FR-015 (comportamiento idéntico en zonas vistas)

**Scale/Scope**: 1 clase de simulación + 1 unidad nueva por datos + 4 campos de datos + validación en 4 sitios + capa de niebla y memoria en la vista + 2 historias de arte

## Constitution Check

| Principio | Cumplimiento |
|-----------|--------------|
| I. Originalidad | «Explorador» y su arte son propios; niebla dibujada por la IA de los runners; sin recursos externos. ✅ |
| II. Reglas separadas | `Vision` y las validaciones viven en `src/sim` y `GameSession`; la vista solo lee `state.vision`. Serializable y determinista. ✅ |
| III. Reglas probadas | `test_vision.gd` y `test_scout.gd` cubren FR-001..FR-015 y SC-001..SC-008 (ver quickstart). ✅ |
| IV. Datos | Radios, movimiento y capacidades del explorador salen de JSON; añadir una unidad no cambia código. ✅ |
| V. Incremental y simple | Una sola clase nueva; sin línea de visión, sin producción del explorador; memoria solo de recursos y edificios (el terreno no cambia). ✅ |
| Restricciones técnicas | Godot 4.7, GDScript tipado, compatible con web; turno < 2 s medido en test. ✅ |

Sin violaciones; no se requiere Complexity Tracking. Re-evaluado tras la Fase 1: sigue cumpliendo.

## Project Structure

### Documentation (this feature)

```text
specs/007-niebla-guerra-exploracion/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── game-session.md   # delta sobre 001–006
├── checklists/
│   └── requirements.md
└── tasks.md              # lo genera /speckit-tasks
```

### Source Code (repository root)

```text
data/
├── units.json            # + scout; + vision y can_work
├── buildings.json        # + vision por edificio
└── game_config.json      # + site_vision, initial_scouts
src/sim/
├── vision.gd             # NUEVO: estados, radio, memoria, (de)serialización
├── game_state.gd         # + vision; to_dict/from_dict
├── game_data.gd          # + vision_radius(), site_vision(), can_work(), validación
├── map_generator.gd      # + explorador inicial; Vision.update al final
├── turn_resolver.gd      # + Vision.update al final; _next_resource solo conocidos
└── building.gd           # can_build: unidad capaz + huella explorada
src/game_session.gd       # order_* validan visión y capacidad; order_gather devuelve Dictionary
src/ui/
├── iso_map_view.gd       # capa de niebla; recursos/edificios desde la memoria
├── selection_controller.gd # no selecciona lo desconocido; explorador sin acciones económicas
├── hud.gd                # oculta lo desconocido; explorador distinto del aldeano
└── art/fog_layer.gd      # NUEVO: tiles de niebla por estado y máscara de vecinos
art/ia/                   # niebla y explorador (historias de arte, pedido.txt)
tests/
├── test_vision.gd        # NUEVO
├── test_scout.gd         # NUEVO
├── test_performance.gd   # + turno 64×64 con niebla (SC-008)
├── base_test.gd          # + helper reveal_all(state)
└── …                     # ajustes menores (research §9)
```

**Structure Decision**: se mantiene la estructura de 001–006. Un archivo nuevo de simulación (`vision.gd`) y uno de vista (`fog_layer.gd`).

## Fases de diseño

- **Fase 0** → [research.md](research.md): radio, recálculo, memoria, serialización, órdenes, niebla suave, arte, rendimiento.
- **Fase 1** → [data-model.md](data-model.md), [contracts/game-session.md](contracts/game-session.md), [quickstart.md](quickstart.md).

## Orden de historias sugerido para `tasks.md`

1. US1 + US2: núcleo `Vision`, datos, recálculo, memoria y serialización, con niebla de tonos planos generada en código (en `tasks.md`: Setup, Foundational, US1 y US2 por separado). El anillo inicial de `MapGenerator` debe admitir aldeanos + exploradores.
2. US3: explorador por datos, rechazo de órdenes económicas, HUD.
3. US4: validación de órdenes con niebla y `_next_resource` filtrado.
4. US5 en **dos historias de arte pequeñas e independientes**, cada una con su tarea de `art/ia/pedido.txt` y seguidas: (a) hoja de niebla; (b) explorador quieto y andando con la paleta del aldeano de 014.
