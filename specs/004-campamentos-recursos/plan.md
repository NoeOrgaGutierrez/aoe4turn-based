# Implementation Plan: Campamentos de recursos como puntos de depósito

**Branch**: `feature/004-campamentos-recursos` (trabajo en `feature/issue-20-plan-20261212-0945`) | **Date**: 2026-12-12 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/004-campamentos-recursos/spec.md`

## Summary

Cuarta porción de la versión 0.2 Economía. Enfoque técnico: los tres campamentos son `Building` definidos
solo por datos (`buildable: true` como la casa, más un campo nuevo `accepts` con los recursos que admiten
depósito). La construcción reutiliza íntegramente `can_build`/`place_site`/`_build` de 003. El único cambio
de reglas es `TurnResolver._depot`, que hoy busca solo `town_center`: pasa a filtrar por edificios
**terminados** cuyo `accepts` contenga el tipo de carga, eligiendo el más cercano (empate: menor id). El
menor número de turnos por ciclo sale de la distancia, sin bonificaciones. La UI sustituye el botón fijo
"Construir casa" por una lista de edificios construibles tomada de los datos.

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7.2 estable (igual que 001–003)

**Primary Dependencies**: ninguna externa

**Storage**: `data/buildings.json` (campo nuevo `accepts`); obras y campamentos ya se serializan vía `Building.to_dict()`

**Testing**: runner propio (`godot --headless --script tests/run_tests.gd`); test nuevo `tests/test_depots.gd`

**Target Platform**: escritorio (Windows, Linux) y web HTML5

**Project Type**: juego de escritorio/web (proyecto Godot)

**Performance Goals**: turno con varios campamentos y todos los aldeanos activos < 2 s (SC-007); `_depot` es O(edificios) por depósito

**Constraints**: determinismo total; nunca dos entidades en una casilla; simulación independiente de la escena; sin romper contratos de 001–003; FR-012 (sin campamentos, comportamiento idéntico)

**Scale/Scope**: 3 edificios nuevos por datos + 1 cambio de regla (selección de depósito) + selector de construcción en el HUD

## Constitution Check

| Principio | Cumplimiento |
|-----------|--------------|
| I. Originalidad | Nombres descriptivos propios y formas simples dibujadas por código; sin recursos externos. ✅ |
| II. Reglas separadas | Aceptación y selección de depósito en `src/sim` (`GameData`, `TurnResolver._depot`); la UI solo lee y llama a `GameSession`. Sin azar; todo serializable. ✅ |
| III. Reglas probadas | `test_depots.gd` cubre cada FR/SC y escenario (aceptación por tipo, obra no válida, más cercano, empate, carga sin depósito, ciclo ≥40% más corto, coste/cancelación, determinismo, serialización). ✅ |
| IV. Datos | Los tres campamentos y el centro urbano declaran `accepts` en JSON; añadir otro depósito no exige código (FR-011). ✅ |
| V. Incremental y simple | Sin clase nueva ni gestor: se reutiliza `Building` y el flujo de obra de 003. Un solo cambio de lógica (`_depot`). ✅ |
| Restricciones técnicas | Godot 4.7, GDScript tipado, compatible con web. ✅ |

Sin violaciones; no se requiere Complexity Tracking. Re-evaluado tras Fase 1: sigue cumpliendo.

## Project Structure

### Documentation (this feature)

```text
specs/004-campamentos-recursos/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── game-session.md   # delta sobre 001–003
├── checklists/
│   └── requirements.md
└── tasks.md              # lo genera /speckit-tasks
```

### Source Code (repository root)

```text
data/
└── buildings.json        # MOD: accepts en town_center; lumber_camp, mill, mining_camp (2x2, madera 100, esfuerzo 4)
src/
├── sim/
│   ├── game_data.gd      # MOD: accepts(kind), validación de `accepts`, buildable_kinds()
│   └── turn_resolver.gd  # MOD: _depot(state, data, pos, type): solo terminados que aceptan el tipo; sin depósito no cancela la orden
├── game_session.gd       # MOD: buildable_kinds() (lectura, para la UI)
└── ui/
    ├── hud.gd / hud.tscn         # MOD: un botón de construcción por tipo construible (coste; desactivado sin madera)
    ├── selection_controller.gd   # MOD: tipo a colocar parametrizado (hoy fijo "house")
    └── iso_map_view.gd           # MOD: dibujo por tipo y obra con barra de progreso
tests/
├── test_depots.gd        # NUEVO
├── test_game_data.gd     # MOD: validación de accepts
├── test_construction.gd  # MOD: casos con campamentos
├── test_serialization.gd # MOD
├── test_determinism.gd   # MOD
└── test_performance.gd   # MOD
```

**Structure Decision**: se mantiene `src/sim` / `src/ui`; no se añaden archivos de simulación.

## Decisiones a revisar por Noe

1. **Distancia**: se mantiene la distancia Chebyshev aldeano→huella que ya usa `_depot` (exacta sin obstáculos en 8 direcciones) en vez de calcular una ruta A* por candidato. Difiere de "distancia de ruta" (FR-005) solo con obstáculos de por medio (ver research.md R2).
2. **Sin depósito accesible** (FR-008): hoy el resolutor cancela la orden; se cambia a conservar carga y orden y reintentar (research.md R4).
3. **Destino fijo o recalculado** (edge case de la spec): `_gather_unit` no guarda destino y recalcula el depósito cada turno, así que un aldeano en ruta al centro urbano podría desviarse a un campamento recién terminado; la spec dice que mantiene su destino hasta depositar. Se implementa lo más simple (recalcular cada turno) salvo que Noe pida guardar el destino en la orden.
4. **Nombres/valores provisionales**: `lumber_camp`, `mill`, `mining_camp`; coste 100 de madera, esfuerzo 4.

## Complexity Tracking

Sin violaciones de la constitución.
