# Implementation Plan: Apartado gráfico (sprites isométricos y animaciones)

**Branch**: `feature/006-apartado-grafico` (trabajo en `feature/issue-22-plan-20261212-1400`) | **Date**: 2026-12-12 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/006-apartado-grafico/spec.md`

## Summary

Primera porción de la versión 0.3 Presentación. Sustituye las formas provisionales (rombos, círculos) por arte
isométrico propio, **solo en la capa de presentación** (`src/ui/`); la simulación (`src/sim/`, `GameSession`) no cambia.
Enfoque técnico:

1. **Pipeline de arte** (`art/`): scripts de Blender en modo `--background` (Python, `bpy`) que renderizan cada modelo
   con una cámara ortográfica común (inclinación 60°, giro 45°), la misma escala, luz principal + contorno y paleta.
   Salida: hojas PNG + máscaras de equipo + `catalog.json` (anclaje, fotogramas, fps) bajo `assets/art/`,
   **versionada**. Un comando (`art/build_art.sh [modelo]`) y un workflow manual (`art-regenerate.yml`) lo ejecutan.
   El juego y el CI nunca necesitan Blender (FR-004).
2. **Capa de arte en Godot** (`src/ui/art/`): `ArtCatalog` carga el catálogo y expone texturas/animaciones por clave;
   `SpriteAnimator` reproduce hojas; un shader `team_color` aplica el color de equipo sobre una máscara sin duplicar
   imágenes por jugador (FR-007).
3. **Estados visuales derivados de datos**: umbrales (recurso, etapas de obra, granja) en `data/visual_states.json`;
   función pura `VisualState.stage(...)` determinista en el borde.
4. **Animación de turno solo visual**: `TurnAnimator` consume los eventos que ya emite `turn_resolved`, interpola
   casilla a casilla y encola efectos/textos. El estado ya está resuelto antes de animar; "saltar" solo termina la cola
   (FR-033/034). Al cargar una partida no se anima.
5. **Orden de profundidad** con `y_sort_enabled` y anclaje en la casilla más baja de la huella.
6. **Interfaz**: iconos y paneles propios mediante `Theme` de Godot y `Tween`s breves.

Orden de implementación (por prioridades): pipeline+terreno+recursos (US1) → edificios (US2) → aldeano y animación de
turno (US3) → respuesta visual (US4) → interfaz (US5) → efectos, regeneración y rendimiento (US6).

## Technical Context

**Language/Version**: GDScript con tipado estático, Godot 4.7.2 estable; scripts de arte en Python con Blender 4.x (solo para regenerar arte; no en juego ni CI)

**Primary Dependencies**: Blender como herramienta de desarrollo fuera del runtime (las imágenes generadas no heredan su licencia); ninguna dependencia en el juego

**Storage**: PNG/hojas y `catalog.json` versionados en `assets/art/`; `data/visual_states.json` (umbrales y duraciones); sin cambios en el guardado de partidas

**Testing**: runner propio (`godot --headless --script tests/run_tests.gd`); tests nuevos `test_visual_state.gd` (umbrales y borde determinista), `test_art_catalog.gd` (integridad: toda clave usada existe, huellas y anclajes), `test_turn_animation.gd` (la cola es pura; el estado tras animar/saltar es idéntico), `test_art_determinism.gd` (variaciones por semilla). Los tests de 001–005 no se modifican (SC-011). La regeneración idéntica se verifica por hash de PNG en el flujo manual

**Target Platform**: escritorio (Windows, Linux) y web HTML5

**Project Type**: juego de escritorio/web (proyecto Godot) + herramienta de arte offline

**Performance Goals**: 60 fps escritorio / ≥30 fps web en el mapa inicial (64×64), incluida la animación de turno (SC-007); animación de turno ≤1,5 s (SC-005); build web <60 MB (SC-008)

**Constraints**: simulación determinista e intacta; la presentación nunca escribe en el estado; arte propio sin terceros (FR-035); casillas 64×32; atlas por categoría para pocos draw calls; shader simple compatible con el renderer de compatibilidad web

**Scale/Scope**: 6 edificios × 2–4 etapas, 4 recursos × 3–4 etapas, terreno (3 hierbas, tierra, agua + transiciones), aldeano (8 direcciones × 8 animaciones), efectos, iconos y paneles

## Constitution Check

| Principio | Cumplimiento |
|-----------|--------------|
| I. Originalidad | Todo el arte se genera con scripts propios; sin recursos de AoE ni de terceros; `CREDITS.md` se actualiza. ✅ |
| II. Reglas separadas | Solo se toca `src/ui/` y se añade `art/`; `TurnAnimator` lee eventos y estado, nunca los modifica; `src/sim` no cambia. ✅ |
| III. Reglas probadas | No hay reglas nuevas; la lógica de presentación (etapas por umbral, cola de animación, variaciones por semilla, integridad del catálogo) tiene tests headless. ✅ |
| IV. Datos | Umbrales, duraciones y claves de arte salen de JSON. ✅ |
| V. Incremental y simple | Entrega por historias priorizadas; la complejidad añadida se justifica abajo. ✅ |
| Restricciones técnicas | Godot 4.7, GDScript tipado, `TileMapLayer` isométrico, compatible con web. ✅ |

Sin violaciones. Re-evaluado tras la Fase 1: sigue cumpliendo.

## Project Structure

### Documentation (this feature)

```text
specs/006-apartado-grafico/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── art-pipeline.md
├── checklists/
│   └── requirements.md
└── tasks.md              # lo genera /speckit-tasks
```

### Source Code (repository root)

```text
art/                         # NUEVO: herramienta de arte (solo desarrolladores)
├── build_art.sh             # todo o un modelo
├── BLENDER_VERSION          # versión fijada
├── common.py                # cámara, luz, paleta y escala compartidas
└── models/                  # un script por modelo
assets/art/                  # NUEVO: salida versionada
├── catalog.json
└── */*.png
assets/ui/theme.tres         # NUEVO: Theme del juego (US5)
data/
└── visual_states.json       # NUEVO: umbrales y duraciones
docs/
└── ART.md                   # NUEVO: guía para añadir un modelo
src/ui/
├── art/                     # NUEVO: art_catalog.gd, sprite_animator.gd, visual_state.gd, team_color.gdshader
├── turn_animator.gd         # NUEVO: cola de animación del turno (rutas a velocidad constante con tope de duración total)
├── iso_map_view.gd          # MODIFICA: sprites, y-sort, transiciones de terreno
├── hud.gd, building_panel.gd, *.tscn   # MODIFICA: iconos, retratos, animaciones de UI
└── selection_controller.gd  # MODIFICA: marcadores de orden y ruta prevista
.github/workflows/art-regenerate.yml    # NUEVO: flujo manual que propone el arte
tests/                       # tests nuevos de presentación
```

**Structure Decision**: fuente del arte en `art/`, resultado versionado en `assets/art/`; toda la presentación nueva
en `src/ui/`; `src/sim/` y `GameSession` sin cambios.

## Complexity Tracking

| Elemento | Por qué es necesario | Alternativa más simple descartada |
|----------|----------------------|-----------------------------------|
| Pipeline con Blender fuera del juego | FR-001/002/003: luz y cámara únicas, reproducible; acordado en la spec | Dibujar con `_draw()` en GDScript: sin volumen ni luz coherente |
| Shader de color de equipo + máscara | FR-007: no duplicar hojas por jugador | Una hoja por color: multiplica el peso web (SC-008) |
| `TurnAnimator` separado de `IsoMapView` | `iso_map_view.gd` ya tiene 427 líneas; la cola con velocidades y salto debe poder probarse aislada | Ampliar `IsoMapView`: más difícil de testear |
