# Implementation Plan: Escenario inicial y recolección básica

**Branch**: `feature/001-escenario-inicial` (trabajo en `feature/issue-3-20261210-1821`) | **Date**: 2026-12-10 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/001-escenario-inicial/spec.md`

## Summary

Primera porción jugable: mapa isométrico de 64×64 con centro urbano, 6 aldeanos y recursos; órdenes de
mover y recolectar que se resuelven de forma simultánea y determinista al pulsar "Terminar turno".
Enfoque técnico: una capa de simulación en GDScript puro (`RefCounted`, sin nodos) con estado
serializable a diccionarios, datos en JSON, y una capa de presentación en escenas (`TileMapLayer`
isométrico, cámara, HUD) que solo lee el estado y envía órdenes mediante una fachada (`GameSession`).
Tests headless con un runner propio mínimo, sin addons.

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7.2 estable

**Primary Dependencies**: ninguna externa (sin addons)

**Storage**: datos de contenido en JSON (`data/*.json`); estado de partida serializable a `Dictionary`/JSON (guardar/cargar fuera de alcance de la UI en esta feature, pero el estado ya es serializable)

**Testing**: runner propio headless (`tests/run_tests.gd`, `extends SceneTree`), ejecutado con `godot --headless --script tests/run_tests.gd`; sale con código ≠ 0 si falla algún test

**Target Platform**: escritorio (Windows, Linux) y web HTML5; sin APIs específicas de plataforma

**Project Type**: juego de escritorio/web (proyecto Godot)

**Performance Goals**: resolución de turno + animaciones < 2 s (SC-003); la resolución lógica con 6 unidades en 64×64 debe ser de milisegundos

**Constraints**: determinismo total (FR-016, SC-004); sin dos unidades en una casilla (FR-014); simulación independiente de la escena

**Scale/Scope**: 1 jugador, 6 unidades, ~64×64 casillas, 3 tipos de entidad (aldeano, centro urbano, nodo de recurso)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio | Cumplimiento |
|-----------|--------------|
| I. Originalidad | Arte provisional con formas simples/CC0 propio; nombres genéricos ("aldeano", "centro urbano"); cualquier recurso externo irá a `CREDITS.md`. ✅ |
| II. Reglas separadas | `src/sim/` sin dependencias de nodos; `GameState.to_dict()/from_dict()`; `TurnResolver` determinista con `RandomNumberGenerator` sembrado; escenas solo envían órdenes vía `GameSession`. ✅ |
| III. Reglas probadas | Tests por cada FR/SC en `tests/`, en headless y en CI. ✅ |
| IV. Datos | Valores de unidades, recursos y mapa en `data/*.json`. ✅ |
| V. Incremental y simple | Sin addons, sin ECS ni patrones extra; un solo jugador. ✅ |
| Restricciones técnicas | Godot 4.7, GDScript tipado, `TileMapLayer` isométrico, 8 direcciones, compatible con web. ✅ |

Sin violaciones; no se requiere Complexity Tracking. Re-evaluado tras el diseño de Fase 1: sigue cumpliendo.

## Project Structure

### Documentation (this feature)

```text
specs/001-escenario-inicial/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── game-session.md
└── tasks.md             # lo genera /speckit-tasks
```

### Source Code (repository root)

```text
project.godot
CREDITS.md               # créditos del arte provisional (principio I)
data/
├── units.json           # aldeano: movimiento, capacidad, tasas
├── resources.json       # tipos de recurso y cantidad por nodo
├── buildings.json       # centro urbano: tamaño 3×3
└── game_config.json     # tamaño de mapa, reservas iniciales, nº de aldeanos
src/
├── sim/                 # lógica pura (RefCounted), sin nodos
│   ├── game_state.gd    # incluye Player (reservas)
│   ├── game_map.gd
│   ├── resource_node.gd
│   ├── unit.gd
│   ├── building.gd
│   ├── order.gd
│   ├── map_generator.gd
│   ├── pathfinder.gd
│   ├── turn_resolver.gd
│   └── game_data.gd     # carga de los JSON
├── game_session.gd      # fachada: órdenes + fin de turno + señales
└── ui/
    ├── main.tscn / main.gd
    ├── iso_map_view.gd  # TileMapLayer + sprites de entidades
    ├── camera_controller.gd
    ├── selection_controller.gd
    └── hud.tscn / hud.gd
tests/
├── run_tests.gd
├── test_map_generator.gd
├── test_pathfinder.gd
├── test_movement.gd
├── test_gathering.gd
├── test_determinism.gd
├── test_game_data.gd
└── test_serialization.gd
```

**Contigüidad (A1)**: un bosque son ≥8 árboles conectados por 8 vecinos (diagonales incluidas), coherente con el movimiento en 8 direcciones.

**Structure Decision**: separación estricta `src/sim` (reglas) y `src/ui` (presentación) según el principio II; los datos JSON en `data/` según el IV; los tests en `tests/` con el runner propio.

## Complexity Tracking

Sin violaciones de la constitución.
