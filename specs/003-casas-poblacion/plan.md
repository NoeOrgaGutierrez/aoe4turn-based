# Implementation Plan: Casas y límite de población

**Branch**: `feature/003-casas-poblacion` (trabajo en `feature/issue-19-plan-20261211-0700`) | **Date**: 2026-12-11 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/003-casas-poblacion/spec.md`

## Summary

Tercera porción de la versión 0.2 Economía: la población pasa a tener un límite que se amplía
construyendo casas. Enfoque técnico: reutilizar `Building` para la casa (edificio con huella 2×2
definida en datos y estado de obra: `progress`, `effort`, `complete`), añadir la orden `build` a
`Order`, un paso `_build` en `TurnResolver` (tras mover/recolectar y antes de producir), y un cálculo
puro de población (`Population`) usado por `Building.can_queue` (nuevo motivo `population_cap`) y por
el HUD. La fachada `GameSession` suma `order_build`, `order_help_build`, `cancel_construction`,
`can_build` y `population`. Coste, esfuerzo, población aportada, máximo de constructores, población
inicial y tope pasan a datos JSON.

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7.2 estable (igual que 001/002)

**Primary Dependencies**: ninguna externa (sin addons)

**Storage**: datos en JSON (`data/buildings.json`, `data/game_config.json`); estado de obra en `Building.to_dict()` dentro del estado serializable; la orden `build` en `Order.to_dict()`

**Testing**: runner propio (`godot --headless --script tests/run_tests.gd`); tests nuevos `tests/test_population.gd` y `tests/test_construction.gd`

**Target Platform**: escritorio (Windows, Linux) y web HTML5; sin APIs específicas de plataforma

**Project Type**: juego de escritorio/web (proyecto Godot)

**Performance Goals**: turno con varias obras y todos los aldeanos activos < 2 s (SC-007); el paso `_build` es O(aldeanos) por turno

**Constraints**: determinismo total (FR-014, SC-006); nunca dos entidades en una casilla; simulación independiente de la escena; no romper los contratos de 001/002

**Scale/Scope**: un tipo de edificio construible (casa), tope de población 200; la estructura de datos admite más edificios en specs posteriores

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio | Cumplimiento |
|-----------|--------------|
| I. Originalidad | Casa y barra de progreso con formas simples propias; textos genéricos ("Casa", "Construir casa"); cualquier recurso externo irá a `CREDITS.md`. ✅ |
| II. Reglas separadas | Población, colocación, pago, reembolso, progreso y fin de obra viven en `src/sim` (`Population`, `Building`, `TurnResolver`); `GameSession` valida y delega; HUD y panel solo leen `state` y llaman a la fachada. Obra y orden se serializan. Sin azar. ✅ |
| III. Reglas probadas | Un test por cada FR/SC/escenario (HUD n/m, rechazo sin gasto, cola reserva hueco, coste exacto, huella 2×2, ⌈E/N⌉ turnos, tope de constructores, cancelación con/sin progreso, máximo +5 con tope 200, determinismo, serialización). ✅ |
| IV. Datos | `cost`, `effort`, `population`, `max_builders`, `size` en `buildings.json`; `population_cap` en `game_config.json`; validados en `GameData`. Añadir otro edificio construible no exige cambiar código. ✅ |
| V. Incremental y simple | La casa es un `Building` más (sin clase `Construction`, sin gestor ni ECS). Población es una función pura, no estado duplicado. Sin dependencias. ✅ |
| Restricciones técnicas | Godot 4.7, GDScript tipado, 8 direcciones, compatible con web. ✅ |

Sin violaciones; no se requiere Complexity Tracking. Re-evaluado tras el diseño de Fase 1: sigue cumpliendo.

## Project Structure

### Documentation (this feature)

```text
specs/003-casas-poblacion/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── game-session.md   # delta sobre los contratos de 001 y 002
├── checklists/
│   └── requirements.md
└── tasks.md              # lo genera /speckit-tasks
```

### Source Code (repository root)

Solo archivos nuevos o modificados:

```text
data/
├── buildings.json        # MOD: town_center.population 5; house (size [2,2], cost wood 50, effort 6, population 5, max_builders = effort)
└── game_config.json      # MOD: population_cap 200
src/
├── sim/
│   ├── population.gd     # NUEVO: current(), maximum() (funciones puras)
│   ├── building.gd       # MOD: progress/effort/complete en to_dict/from_dict; can_queue → "population_cap"; colocar/cancelar obra
│   ├── order.gd          # MOD: TYPE_BUILD + target_building_id
│   ├── game_data.gd      # MOD: accesores y validación de los campos nuevos
│   └── turn_resolver.gd  # MOD: _process_unit gestiona build (ir junto a la huella); paso _build; evento "built"
├── game_session.gd       # MOD: order_build, order_help_build, cancel_construction, can_build, population
└── ui/
    ├── hud.gd / hud.tscn            # MOD: población actual/máxima
    ├── building_panel.gd / .tscn    # MOD: botón desactivado con motivo "Población al máximo – construye casas"; botón "Cancelar obra" (FR-010)
    ├── selection_controller.gd      # MOD: acción "Construir casa", colocación 2×2, clic derecho sobre obra = ayudar
    └── iso_map_view.gd              # MOD: obra con barra de progreso y casa terminada
tests/
├── test_population.gd    # NUEVO
├── test_construction.gd  # NUEVO
├── test_game_data.gd     # MOD
├── base_test.gd          # MOD: helper para añadir casas terminadas a un estado de prueba
├── test_map_generator.gd # MOD: 3 aldeanos iniciales en vez de 6
├── test_performance.gd   # MOD: turno con varias obras (SC-007)
├── test_production.gd    # MOD: rechazo por población; colas llenas con casas añadidas
├── test_serialization.gd # MOD: obra y orden build
└── test_determinism.gd   # MOD: partida con construcciones
```

**Structure Decision**: se mantiene la separación `src/sim` / `src/ui`. Solo se añade un archivo de
simulación (`population.gd`); la obra es estado de `Building` y un paso del resolutor.

## Complexity Tracking

Sin violaciones de la constitución.
