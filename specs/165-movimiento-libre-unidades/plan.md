# Implementation Plan: Movimiento libre de unidades

**Branch**: `feature/issue-165-plan-20261215-1000` | **Date**: 2026-12-15 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/165-movimiento-libre-unidades/spec.md`

## Summary

Las unidades pasan de posición entera de casilla (`Vector2i`, A* de 8 direcciones, coste 1 por paso) a
**posición continua** (`Vector2`, en unidades de casilla). El movimiento se mide en distancia real.
La navegación usa una **rejilla fina invisible** (4×4 subceldas por casilla) para A*, seguida de un
**suavizado por línea de visión** con un círculo del radio de la unidad. Los obstáculos son
**rectángulos reducidos** (edificios) o círculos (recursos) calculados para que el hueco entre dos
edificios contiguos sea siempre ≥ diámetro de la unidad. Las unidades colisionan como círculos y se
procesan en orden de id (determinista). La cuadrícula lógica se mantiene para colocar edificios,
terreno, recursos y niebla. Se entrega en 4 historias (PR por historia, ver spec) y requiere una
**enmienda MINOR de la constitución** (1.0.0 → 1.1.0) antes o junto con la primera.

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7

**Primary Dependencies**: ninguna nueva (A* propio, como `src/sim/pathfinder.gd` actual)

**Storage**: guardado JSON del estado (`GameState.to_dict`); versión de guardado nueva con migración de
posiciones enteras (`pos + (0.5, 0.5)`) y rutas vaciadas

**Testing**: framework propio headless (`godot --headless --script tests/run_tests.gd`), `tests/test_*.gd`

**Target Platform**: escritorio (Windows/Linux) y web (HTML5); solo `Vector2`/`float`, sin APIs nativas

**Project Type**: juego de escritorio/web (simulación en `src/sim/`, presentación en `src/ui/`)

**Performance Goals**: turno de IA en mapa estándar (64×64) < 2 s (SC-006); grupo de 20 unidades < 10 turnos

**Constraints**: determinismo a partir de estado + semilla (FR-017); simulación sin nodos (principio II);
valores como datos (principio IV)

**Scale/Scope**: mapa 64×64 (256×256 subceldas = 65 536 nodos); decenas de unidades; ~13 archivos tocan `pos`
(`turn_resolver.gd` 42 usos, `iso_map_view.gd` 33, `selection_controller.gd` 13, `turn_animator.gd` 13)

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio / restricción | Estado | Notas |
|---|---|---|
| I. Originalidad | ✔ | Sin recursos externos. |
| II. Reglas separadas de la presentación | ✔ | Navegación y colisión en `src/sim/` sin nodos; la UI solo interpola las posiciones que emite el turno. Serializable (FR-018). |
| III. Reglas probadas primero | ✔ | Tests por historia, ver `quickstart.md`; se adaptan `test_movement`, `test_pathfinder`, `test_vision`, `test_serialization`, etc. |
| IV. Contenido basado en datos | ✔ | `move_per_turn` (float), `radius`, `reach`, `obstacle_inset` y `nav_subdivision` en `data/*.json`. |
| V. Incremental y simple | ⚠ justificado | Se elige la opción más simple que cumple (rejilla fina + suavizado; sin malla de navegación ni visibility graph). Ver Complexity Tracking. |
| Restricción técnica «movimiento en 8 direcciones sobre casillas cuadradas lógicas» | ✘ → **enmienda** | Este cambio la contradice (FR-019/FR-020). Se enmienda por PR (abajo). |
| Web / rendimiento IA | ✔ | Solo GDScript puro; presupuesto de A* medido en `test_performance`. |

**Enmienda propuesta** (a `.specify/memory/constitution.md`): sustituir la parte final de la restricción de Mapa por
«… las casillas cuadradas lógicas se usan para colocar edificios, terreno, recursos y niebla; las unidades se
mueven con **posición continua** sobre el mapa, con colisión circular y rutas calculadas sobre una rejilla de
navegación fina y determinista». **Versión MINOR (1.1.0)**: es una restricción técnica, no un principio; no se
elimina ni se redefine ninguno de los cinco principios (la gobernanza reserva MAJOR para eso). Noe debe confirmarlo.
La enmienda va en el PR de la historia 1 (`implement:`), no en este PR de plan.

**Re-evaluación post-diseño**: sin cambios; la complejidad añadida (rejilla fina + suavizado) está justificada y
acotada. Gate superado, a falta de la enmienda.

## Project Structure

### Documentation (this feature)

```text
specs/165-movimiento-libre-unidades/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── movement-api.md
└── spec.md
```

### Source Code (repository root)

```text
src/sim/
├── unit.gd              # pos: Vector2, radius, reach, path: Array[Vector2]
├── pathfinder.gd        # sustituido por navegación fina + suavizado (find_path / nearest_free con Vector2)
├── nav_grid.gd          # NUEVO: obstáculos (rects/círculos), subceldas libres, barrido círculo-vs-obstáculos
├── turn_resolver.gd     # _move_unit/_walk por distancia; colisión entre unidades; acciones por alcance
├── vision.gd            # radio medido desde pos real
├── game_data.gd         # move_per_turn float, radius, reach, obstacle_inset
├── game_state.gd        # versión de guardado + migración
└── building.gd          # forma de obstáculo (rect reducido) y punto de aparición continuo
src/ui/
├── turn_animator.gd     # interpola por el camino continuo emitido (sin saltos de casilla)
├── iso_map_view.gd      # dibuja y selecciona con posición continua; sin cuadrícula salvo al colocar
└── selection_controller.gd  # órdenes con punto continuo
data/                    # units.json (radius, reach, move_per_turn), game_config.json (nav_subdivision, obstacle_inset)
tests/                   # test_movement, test_pathfinder, test_collision (nuevo), test_vision, test_serialization…
```

**Structure Decision**: se mantiene la separación sim/ui existente; solo se añade `nav_grid.gd`. Reutiliza el heap
binario y el estilo de desempates del `pathfinder.gd` actual.

## Decisiones clave (resumen; detalle en `research.md`)

1. **Posición**: `Vector2` en unidades de casilla, redondeada a 1/1000 tras cada paso (guardado y determinismo estables).
2. **Navegación**: A* sobre rejilla fina 4×4 por casilla con 8 vecinos y coste euclídeo; una subcelda es libre si un círculo
   de radio `radius` centrado en ella no solapa obstáculos; después, suavizado por barrido de círculo (string-pulling).
3. **Obstáculos**: edificios no transitables = rectángulo de su huella **reducido `obstacle_inset` por lado**
   (`inset ≥ radius`, así el hueco entre contiguos ≥ 2·inset ≥ diámetro); recursos = círculo; agua = casilla completa; granjas
   (transitables) no bloquean.
4. **Colisión entre unidades**: unidades procesadas en orden de id; cada una avanza hasta tocar otra (distancia < 2·radius)
   y entonces replanifica una vez con las demás como obstáculos circulares; si no hay rodeo, espera. Destino ocupado →
   punto libre más cercano en espiral sobre la rejilla fina (desempate y menor, luego x).
5. **Acciones**: se actúa a distancia ≤ `reach` del borde real del objetivo (recurso: círculo; edificio: huella completa).
6. **Niebla**: casilla visible si el centro de la casilla está a distancia euclídea ≤ visión de la posición real.
7. **Guardado**: nueva versión, migración de `pos` entero → centro de casilla y `path` vacía.
8. **Eventos**: `moved` emite `path: Array[Vector2]` (waypoints) y `from`/`to` continuos; la UI interpola por longitud de arco.
9. **Niebla en tiempo real**: la niebla se descubre mientras la unidad se desliza, no al acabar el turno. La función pura de
   visibilidad (punto 6) se evalúa desde la UI con la posición interpolada del sprite en cada fotograma y marca como
   exploradas las casillas nuevas **solo en la capa visual**; el estado de la simulación sigue calculándose igual al final
   del turno con las posiciones finales (mismo resultado, determinismo intacto, principio II). Se cubre con waypoints
   de `moved`: la unión de la visibilidad a lo largo del camino es la que ve el jugador al terminar la animación.

## Complexity Tracking

| Complejidad | Por qué hace falta | Alternativa más simple rechazada |
|---|---|---|
| Rejilla fina + suavizado | Pasar por huecos de ~0,5 casilla y movimiento no limitado a 8 direcciones | Mantener A* por casillas y solo interpolar el sprite: no cumple el paso entre edificios contiguos (FR-008) |
| `nav_grid.gd` nuevo | Aislar geometría (barrido círculo-rect) y probarla sin turnos | Meter la geometría en `turn_resolver.gd` (ya 445 líneas) |
| Enmienda de constitución | La restricción actual lo prohíbe | Ninguna: es requisito (FR-020) |

## Riesgos

- **Rendimiento** de A* en 65 k nodos por unidad: mitigado con ruta cacheada en `u.path` (se recalcula solo si cambia el
  mapa de obstáculos), y con test de rendimiento antes de dar la historia 2 por buena.
- **Determinismo de floats** entre plataformas: mitigado con redondeo a 1/1000 y desempates por índice entero; solo se
  usan `+ - * /` y `sqrt` en la simulación.
- **Radio de `obstacle_inset`** demasiado grande hace que los edificios "se coman" visualmente la casilla: valor inicial
  0,25 con radio 0,2; ajustable por datos y revisable con Noe.
