# Implementation Plan: Granjas

**Branch**: `feature/005-granjas` (trabajo en `feature/issue-21-plan-20261212-1035`) | **Date**: 2026-12-12 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/005-granjas/spec.md`

## Summary

Quinta porción de la versión 0.2 Economía. Enfoque técnico: la granja es un `Building` más definido por datos
(`buildable: true`, 3×3, madera 60, esfuerzo 3, `max_builders` 1) con tres campos nuevos: `place_near` (tipos de
edificio terminado junto a los que debe colocarse), `food_rate` y `workers` (la hacen "cultivable"). La
construcción reutiliza `can_build`/`place_site`/`_build`/`cancel_site` de 003, con una sola regla añadida a
`can_build` (adyacencia a un molino o centro urbano terminado). El cultivo es una orden nueva `granja`
(`Order.TYPE_FARM`, con `target_building_id`) y una función nueva `TurnResolver._farm_unit`: el aldeano camina al
borde de la granja, produce `food_rate` de comida por turno como carga y deposita con el `_depot` de 004 cuando
la carga se llena. El límite de un trabajador se deduce del estado (aldeanos con orden `granja` activa sobre esa
granja), sin campo nuevo. La granja nunca se agota porque no tiene cantidad restante. El HUD reutiliza la lista
de construibles de 004 (la granja aparece sola) y añade «trabajar en granja» con clic derecho.

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7.2 estable (igual que 001–004)

**Primary Dependencies**: ninguna externa

**Storage**: `data/buildings.json` (campos nuevos `place_near`, `food_rate`, `workers`); la orden `granja` y la granja ya se serializan vía `Order.to_dict()` / `Building.to_dict()`

**Testing**: runner propio (`godot --headless --script tests/run_tests.gd`); test nuevo `tests/test_farms.gd`

**Target Platform**: escritorio (Windows, Linux) y web HTML5

**Project Type**: juego de escritorio/web (proyecto Godot)

**Performance Goals**: turno con varias granjas y todos los aldeanos activos < 2 s (SC-008); `_farm_unit` es O(1) por aldeano más el `_depot` existente

**Constraints**: determinismo total; nunca dos entidades en una casilla; simulación independiente de la escena; sin romper contratos de 001–004; FR-012 (sin granjas, comportamiento idéntico)

**Scale/Scope**: 1 edificio nuevo por datos + 1 regla de colocación + 1 orden nueva (`granja`) + 1 función de resolución + HUD

## Constitution Check

| Principio | Cumplimiento |
|-----------|--------------|
| I. Originalidad | Nombre descriptivo propio y forma simple dibujada por código; sin recursos externos. ✅ |
| II. Reglas separadas | Colocación en `Building.can_build`, cultivo en `TurnResolver`, orden en `GameSession`; la UI solo lee y llama a `GameSession`. Sin azar; todo serializable. ✅ |
| III. Reglas probadas | `test_farms.gd` cubre cada FR/SC y escenario (coste, adyacencia, huella, un trabajador, producción sostenida ≥100 turnos, depósito exacto, cancelación, determinismo, serialización). ✅ |
| IV. Datos | Coste, huella, esfuerzo, tasa, trabajadores y tipos de edificio vecinos salen de JSON (FR-011). ✅ |
| V. Incremental y simple | Sin clase nueva ni gestor: se reutiliza `Building`, `Order` y el flujo de obra/depósito. Sin campo de ocupante (se deduce de las órdenes). ✅ |
| Restricciones técnicas | Godot 4.7, GDScript tipado, compatible con web. ✅ |

Sin violaciones; no se requiere Complexity Tracking. Re-evaluado tras Fase 1: sigue cumpliendo.

## Project Structure

### Documentation (this feature)

```text
specs/005-granjas/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── game-session.md   # delta sobre 001–004
├── checklists/
│   └── requirements.md
└── tasks.md              # lo genera /speckit-tasks
```

### Source Code (repository root)

```text
data/
└── buildings.json        # MOD: granja (3x3, madera 60, esfuerzo 3, max_builders 1, place_near, food_rate 2, workers 1)
src/
├── sim/
│   ├── game_data.gd      # MOD: place_near(kind), food_rate(kind), workers(kind), is_farm(kind); validación
│   ├── building.gd       # MOD: can_build añade "not_near_dropoff"
│   ├── order.gd          # MOD: TYPE_FARM
│   └── turn_resolver.gd  # MOD: _farm_unit (caminar al borde, producir, depositar con _depot)
├── game_session.gd       # MOD: order_farm(unit_ids, building_id)
└── ui/
    ├── selection_controller.gd   # MOD: clic derecho sobre granja terminada = order_farm
    ├── hud.gd                    # MOD: textos de los motivos de rechazo nuevos
    └── iso_map_view.gd           # MOD: dibujo de granja en obra / libre / ocupada
tests/
├── test_farms.gd         # NUEVO
├── test_game_data.gd     # MOD: validación de campos nuevos
├── test_serialization.gd # MOD
├── test_determinism.gd   # MOD
└── test_performance.gd   # MOD
```

**Structure Decision**: se mantiene `src/sim` / `src/ui`; no se añaden archivos de simulación.

## Decisiones a revisar por Noe

1. **Cultivar desde el borde**: el aldeano trabaja en una casilla adyacente a la granja, como los constructores; la huella 3×3 permanece bloqueada para el movimiento (más simple que permitir pisarla; la spec admite "sobre ella o en su borde"). Ver research.md R3.
2. **Un trabajador deducido de las órdenes**: no hay campo `worker_id`; "ocupada" = existe un aldeano con orden `granja` activa sobre ella. Si Noe prefiere un campo explícito, es un cambio pequeño. Ver R2.
3. **Selección múltiple**: si se ordena cultivar con varios aldeanos seleccionados, solo se asigna el de menor id y el resto no cambia (se informa en la respuesta). Alternativa: rechazar toda la orden.
4. **"Misma granja en el mismo turno"**: las órdenes se validan al emitirse (fase de planificación), no al resolver; la primera emitida gana y la segunda recibe `farm_occupied`. Es el criterio ya usado en 003 (`site_full`) y cumple SC-003.
5. **Carga distinta**: un aldeano con carga de otro recurso, al ser asignado, deposita primero esa carga (si hay depósito) y después cultiva (R4).
6. **Orden de resolución vs. emisión** (detectado en `/speckit-analyze`): la spec (US3-2) habla de "orden de
   resolución" y el plan valida al emitir la orden (punto 4). Ambos dan el mismo resultado observable (solo
   una orden gana, la otra recibe rechazo); se mantiene la validación al emitir salvo indicación de Noe.
7. **Valores provisionales**: `granja`, 60 de madera, esfuerzo 3, tasa 2 de comida/turno, 1 trabajador, `place_near: [town_center, mill]`.

## Complexity Tracking

Sin violaciones de la constitución.
