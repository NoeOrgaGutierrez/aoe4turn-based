# Implementation Plan: Arte pixel art a partir de modelos 3D libres (Blender)

**Branch**: `feature/issue-85-plan-*` | **Date**: 2026-12-12 | **Spec**: [spec.md](spec.md)

**Input**: `specs/014-arte-estilo-caballero/spec.md` (versión pixel art, tras el rechazo del aldeano de la PR #95)

## Summary

El arte pasa a ser **pixel art isométrico** obtenido así: modelos y animaciones 3D CC0 de Quaternius
(`art/source/quaternius/`) → render con Blender 4.2.0 headless con la cámara y luces comunes → **conversión
a pixel art** (reducción por promedio, alfa de todo o nada, paleta común sin tramado, contorno oscuro de 1 px)
→ hojas PNG + `catalog.json`. Se reutiliza el pipeline de la 006 (`art/build_art.sh`, `art/common.py`,
catálogo y claves) y la fase Foundational ya fusionada (`style.py`, `kit.py`, tests de fotogramas y claves).
Cambia **solo la capa de arte**; reglas, UI y claves de catálogo no cambian. Cinco PR (uno por historia):
la casilla es de **64×32** (decidido por Noe); el aldeano va primero con hoja de muestra y bloquea el resto hasta que Noe lo apruebe.

## Technical Context

**Language/Version**: Python 3.11 (Blender 4.2.0 `bpy`, fijado en `art/BLENDER_VERSION`); GDScript tipado (Godot 4.7).

**Primary Dependencies**: Blender 4.2.0 (herramienta de build, no se exporta) con su `numpy` incluido para la conversión a pixel art. **Sin Pillow** ni otras dependencias nuevas (no están en el CI). Modelos CC0 de Quaternius ya guardados.

**Storage**: PNG en `assets/art/**` + `assets/art/catalog.json` (formato sin cambios). Fuentes 3D en `art/source/**` (solo lo usado, FR-018).

**Testing**: `tests/run_tests.gd` headless: `test_art_frames` (celda no vacía y sin tocar borde, FR-010; se amplía con **píxeles opacos o transparentes y ≤ 32 colores por personaje**, SC-009, y huella de edificios, SC-005), `test_art_catalog` (regresión de claves), `test_no_placeholders`. `art/check_repro.sh` ya no exige hashes idénticos (FR-016): comprueba que dos generaciones difieren en menos de un 1 % de píxeles.

**Target Platform**: Windows, Linux y Web; el arte son PNG.

**Project Type**: juego con pipeline de arte offline.

**Performance Goals**: sin impacto en la simulación; 60 fps.

**Constraints**: web < 60 MB (SC-008); sin red; sin sustitutos 2D; licencias CC0/CC-BY registradas (FR-017).

**Scale/Scope**: aldeano (11 animaciones × 8 direcciones), 6 edificios con etapas/estados, ~8 terrenos/recursos con etapas, efectos, iconos, retratos y marcadores.

## Constitution Check

| Principio | Estado |
|-----------|--------|
| I. Originalidad | OK: solo recursos CC0 (Quaternius) registrados en `CREDITS.md`; nada de AoE ni de juegos comerciales. |
| II. Reglas separadas | OK: no se toca la simulación (FR-013); solo PNG y catálogo. |
| III. Reglas probadas | OK: no hay reglas nuevas; tests de integridad de arte y regresión. |
| IV. Datos | OK: el catálogo sigue siendo datos; claves conservadas. |
| V. Incremental | OK: el arte 006 se mantiene hasta que cada historia lo sustituye; un PR por historia. Complejidad añadida (conversión a pixel art) justificada en research.md R2. |
| Restricciones (web, Godot 4.7) | OK; peso web vigilado (SC-008). |

Sin violaciones; no hay Complexity Tracking. Re-evaluado tras el diseño: sin violaciones.

## Project Structure

### Documentation

```text
specs/014-arte-estilo-caballero/
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/art-pipeline.md
├── showcase/        # hojas de muestra de la historia 1
└── tasks.md         # /speckit-tasks (rehecho para pixel art)
```

### Source Code

```text
art/
├── style.py        # existente: cámara, luz, escala; se añaden parámetros de pixel art (paleta, contorno, colores máx.)
├── kit.py          # existente: helpers de modelado (edificios, props, herramientas)
├── pixelize.py     # NUEVO: render → pixel art (numpy): promedio, alfa binario, cuantización, contorno
├── character.py    # NUEVO: monta ropa + cabeza + pelo + animaciones de Quaternius y sujeta herramientas/cargas
├── models/villager_props.py  # NUEVO: herramientas y cargas del aldeano (kit.py)
├── common.py       # render y catálogo; llama a pixelize antes de guardar
├── showcase.py     # NUEVO: hoja de muestra del aldeano sobre el mapa, a 64×32 (FR-004)
├── models/         # villager (character.py), building, farm, terrain, resources, effects, icons, ui_world
├── source/quaternius/   # existente (modelos y animaciones CC0)
├── build_art.sh, check_repro.sh, BLENDER_VERSION
└── gen_us*.gd      # se eliminan al terminar cada historia (FR-012): gen_us3=aldeano, gen_us2=edificios, gen_us1=terreno/recursos, gen_us5=iconos/UI
art/reference/      # pixel-art-prueba.png es la referencia de estilo; el caballero queda como histórico
assets/art/**       # PNG regenerados + catalog.json
tests/test_art_frames.gd   # ampliado
```

**Structure Decision**: pipeline existente + `pixelize.py` y `character.py`; sin dependencias nuevas.

## Decisiones clave (detalle en [research.md](research.md))

1. **Conversión a pixel art** (`pixelize.py`): render a 4× del tamaño final → reducción por promedio → alfa a todo o nada → paleta común de 20–28 colores sin tramado → contorno oscuro de 1 px. Es la receta de `art/reference/pixel-art-prueba.png`.
2. **Personaje**: ropa `Legacy` de campesino + cabeza del cuerpo base (vértices filtrados) + pelo, con las animaciones UAL1/UAL2 sin retargeting. Herramientas y cargas se modelan con `kit.py` y se sujetan al hueso de la mano. Picar y construir se adaptan (`TreeChopping_Loop` con pico; `Fixing_Kneeling` con martillo).
3. **Resolución (FR-014)**: **64×32 para todo el arte**, decidido por Noe en el issue #85. `TILE_SCALE = 1` en `style.py` (se mantiene como parámetro único). El aldeano mide ~40 px de alto: se compensa con paleta y contorno de 1 px, sin subir la resolución.
4. **Color de equipo**: segunda pasada con materiales de ropa en blanco como máscara; tras la conversión la máscara se binariza.
5. **Edificios y recursos**: modelados con `kit.py` (low-poly con la misma cámara/paleta); si hay packs CC0 de Quaternius adecuados (Medieval Village, Nature) se evalúan en la historia 2/3 y se registran en `CREDITS.md`; si no, queda propio.
6. **Reproducibilidad**: semilla fija; no se exige igualdad exacta (FR-016); el arte bueno vive en el repositorio.
7. **Orden**: US1 aldeano (+ muestra, parada hasta aprobación) → US2 edificios → US3 terreno/recursos → US4 efectos/iconos → US5 workflow de regeneración (lo sube Noe).
8. **`tasks.md`**: rehecho para este enfoque. Cimientos nuevos (T008–T012): parámetros de pixel art en `style.py`, `pixelize.py`, `common.py` con sobremuestreo 4× y `check_repro.sh` con tolerancia < 1 %.
