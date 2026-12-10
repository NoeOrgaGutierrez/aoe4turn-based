# Implementation Plan: Producir aldeanos en el centro urbano

**Branch**: `feature/002-produccion-aldeanos` (trabajo en `feature/issue-18-20261210-1946`) | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/002-produccion-aldeanos/spec.md`

## Summary

Segunda porción jugable de la versión 0.2 Economía: el centro urbano se selecciona, encarga aldeanos
pagando comida, los produce en una cola que avanza al resolver cada turno y los hace aparecer junto
al edificio, con un punto de reunión opcional. Enfoque técnico: ampliar la simulación pura de 001
(`src/sim`) con una cola de producción dentro de `Building`, un paso `_produce` en `TurnResolver`
(después de mover/recolectar, para que los nacidos reciban órdenes desde el turno siguiente), nuevos
métodos en la fachada `GameSession` (`queue_unit`, `cancel_queued`, `set_rally_point`) y un panel de
UI que solo lee el estado y llama a la fachada. Coste, tiempo y capacidad de cola pasan a datos JSON.

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7.2 estable (igual que 001)

**Primary Dependencies**: ninguna externa (sin addons)

**Storage**: datos en JSON (`data/units.json`, `data/buildings.json`); cola y punto de reunión viajan en `Building.to_dict()` dentro del estado serializable

**Testing**: runner propio de 001 (`godot --headless --script tests/run_tests.gd`); tests nuevos `tests/test_production.gd` y `tests/test_rally_point.gd`

**Target Platform**: escritorio (Windows, Linux) y web HTML5; sin APIs específicas de plataforma

**Project Type**: juego de escritorio/web (proyecto Godot)

**Performance Goals**: resolver un turno con cola llena y todos los aldeanos activos < 2 s (SC-006); el paso de producción es O(casillas adyacentes) por edificio, despreciable

**Constraints**: determinismo total (FR-013, SC-005); nunca dos unidades en una casilla (FR-014); simulación independiente de la escena; sin romper el contrato de 001

**Scale/Scope**: 1 centro urbano, cola de 5, 1 tipo de unidad producible (aldeano); la estructura de datos admite más tipos y edificios en specs posteriores

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio | Cumplimiento |
|-----------|--------------|
| I. Originalidad | Panel, cola y marcador del punto de reunión con formas simples propias; textos genéricos ("Aldeano"); cualquier recurso externo irá a `CREDITS.md`. ✅ |
| II. Reglas separadas | Cola, progreso, pago, reembolso y aparición viven en `src/sim` (`Building`, `TurnResolver`); `GameSession` valida y delega; el panel solo lee `state` y llama a la fachada. Cola y punto de reunión se serializan en `Building.to_dict()`. Sin azar: determinista. ✅ |
| III. Reglas probadas | Un test por cada FR/SC/escenario de aceptación (coste exacto, reembolso, tiempo T, orden de aparición, cola llena, bloqueo sin casilla, rally a casilla/recurso/recurso agotado, determinismo, serialización). ✅ |
| IV. Datos | `produces` y `queue_capacity` en `buildings.json`; `cost`, `train_turns` en `units.json`; validados en `GameData`. Añadir una unidad producible no exige cambiar código. ✅ |
| V. Incremental y simple | Cola como `Array` de diccionarios dentro de `Building`; sin clases nuevas de gestor ni ECS ni dependencias. Solo aldeano y solo comida (el coste es un `Dictionary`, ya genérico). ✅ |
| Restricciones técnicas | Godot 4.7, GDScript tipado, 8 direcciones, compatible con web. ✅ |

Sin violaciones; no se requiere Complexity Tracking. Re-evaluado tras el diseño de Fase 1: sigue cumpliendo.

## Project Structure

### Documentation (this feature)

```text
specs/002-produccion-aldeanos/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── game-session.md   # delta sobre el contrato de 001
├── checklists/
│   └── requirements.md
└── tasks.md              # lo genera /speckit-tasks
```

### Source Code (repository root)

Cambios sobre la estructura de 001 (solo se listan archivos nuevos o modificados):

```text
data/
├── units.json            # MOD: villager.cost {"food": 50}, villager.train_turns 2
└── buildings.json        # MOD: town_center.produces ["villager"], queue_capacity 5
src/
├── sim/
│   ├── building.gd       # MOD: queue, rally (to_dict/from_dict)
│   ├── game_data.gd      # MOD: accesores unit_cost, train_turns, queue_capacity, produces + validación
│   ├── turn_resolver.gd  # MOD: paso _produce tras procesar unidades; evento "spawned"
│   └── order.gd          # sin cambios (se reutilizan TYPE_MOVE / TYPE_GATHER)
├── game_session.gd       # MOD: queue_unit, cancel_queued, set_rally_point, can_queue
└── ui/
    ├── building_panel.tscn / building_panel.gd   # NUEVO: acción "Aldeano", coste, cola, cancelar
    ├── selection_controller.gd                   # MOD: seleccionar el centro urbano; clic derecho = punto de reunión
    ├── iso_map_view.gd                           # MOD: resaltado del edificio y marcador del punto de reunión
    └── main.tscn / main.gd                       # MOD: instanciar y enlazar el panel
tests/
├── test_production.gd    # NUEVO
├── test_rally_point.gd   # NUEVO
├── test_game_data.gd     # MOD: validación de los campos nuevos
├── test_serialization.gd # MOD: ida y vuelta con cola y punto de reunión
└── test_determinism.gd   # MOD: partida con encargos
```

**Structure Decision**: se mantiene la separación `src/sim` / `src/ui` de 001. La producción no crea
carpeta ni clase nueva en la simulación: es estado del edificio (`Building`) y un paso del resolutor.

## Complexity Tracking

Sin violaciones de la constitución.
