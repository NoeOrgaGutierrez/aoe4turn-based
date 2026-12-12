# Implementation Plan: Arte con el estilo del caballero (Blender)

**Branch**: `feature/issue-85-plan-*` | **Date**: 2026-12-12 | **Spec**: [spec.md](spec.md)

**Input**: `specs/014-arte-estilo-caballero/spec.md`

## Summary

Rehacer el arte del juego como modelos 3D creados por código y renderizados con Blender 4.2.0
(headless), con el estilo del caballero de `art/reference/` (piezas con bisel, materiales,
luz principal + contorno, articulaciones). Se reutiliza el pipeline de la 006
(`art/build_art.sh`, `art/common.py`, `assets/art/catalog.json`, claves de catálogo) y se
cambia **solo la capa de arte**: el motor de render pasa de Workbench a Cycles en
CPU (el del caballero), con el estilo común centralizado, y se rehacen los modelos de `art/models/`. Se entrega
en 5 PR (uno por historia); el aldeano va primero con hoja de muestra y bloquea el resto hasta
que Noe lo apruebe. Reglas, UI y claves de catálogo no cambian.

## Technical Context

**Language/Version**: Python 3.11 (Blender 4.2.0 `bpy`, fijado en `art/BLENDER_VERSION`) para el arte; GDScript tipado (Godot 4.7) para juego y tests.

**Primary Dependencies**: Blender 4.2.0 (herramienta de build, no se exporta). Pillow/numpy solo en `art/reference/`.

**Storage**: PNG en `assets/art/**` + `assets/art/catalog.json` (formato sin cambios).

**Testing**: `tests/run_tests.gd` headless. Nuevo `tests/test_art_frames.gd` (celdas no vacías y sin tocar el borde, FR-010); se mantienen `test_art_catalog`, `test_art_determinism`, `test_no_placeholders`. `art/check_repro.sh` para SC-009.

**Target Platform**: Windows, Linux y Web (HTML5); el arte son PNG.

**Project Type**: juego de escritorio/web con pipeline de arte offline.

**Performance Goals**: sin impacto en la simulación; 60 fps en mapa estándar.

**Constraints**: web < 60 MB (SC-008); render determinista; sin red; sin sustitutos 2D.

**Scale/Scope**: aldeano (11 animaciones × 8 direcciones), 6 edificios con etapas/estados, ~8 terrenos/recursos con etapas, efectos, iconos, retratos y marcadores.

## Constitution Check

| Principio | Estado |
|-----------|--------|
| I. Originalidad | OK: modelos propios hechos por código; registro en `CREDITS.md` (FR-017). |
| II. Reglas separadas | OK: no se toca la simulación (FR-013); solo PNG y catálogo. |
| III. Reglas probadas | OK: no hay reglas nuevas; tests de integridad de arte y regresión existentes. |
| IV. Datos | OK: el catálogo sigue siendo datos; claves conservadas. |
| V. Incremental | OK: el arte 006 se mantiene hasta que cada historia lo sustituye; un PR por historia. |
| Restricciones (web, Godot 4.7) | OK; peso web vigilado (SC-008). |

Sin violaciones; no hay Complexity Tracking. Re-evaluado tras el diseño: sin violaciones.

## Project Structure

### Documentation

```text
specs/014-arte-estilo-caballero/
├── plan.md, research.md, data-model.md, quickstart.md
├── contracts/art-pipeline.md
└── tasks.md   # /speckit-tasks (no se crea aquí)
```

### Source Code

```text
art/
├── style.py          # NUEVO: cámara, luz, escala, paleta y materiales comunes (FR-009)
├── kit.py            # NUEVO: helpers de modelado extraídos de reference/knight.py
├── common.py         # render (motor, rejilla, máscara de equipo, catálogo); usa style.py
├── showcase.py       # NUEVO: hoja de muestra aldeano + caballero (FR-004)
├── models/           # se rehacen por historia: villager, building, farm, terrain, resources, effects, icons, ui_world
├── build_art.sh, check_repro.sh, BLENDER_VERSION
├── gen_us*.gd        # se eliminan al completar cada historia (FR-012): gen_us3=aldeano (US1), gen_us2=edificios (US2), gen_us1=terreno/recursos (US3), gen_us5=iconos/UI (US4)
(docs/ART.md y CREDITS.md se actualizan en cada historia; FR-017)
└── reference/        # sin cambios
assets/art/**         # PNG regenerados + catalog.json
tests/test_art_frames.gd   # NUEVO
```

**Structure Decision**: se mantiene el pipeline existente y se añaden `style.py` y `kit.py` para que el estilo viva en un único sitio; sin dependencias nuevas.

## Decisiones clave (detalle en [research.md](research.md))

1. **Motor**: Cycles en CPU con los ajustes de `art/reference/knight.py` y semilla fija; sol + relleno + contorno. Reproducibilidad y tiempo se validan en la historia 1.
2. **Resolución (FR-014)**: se propone **renderizar al doble (casilla 128×64) y mostrar a escala 0,5**; un único parámetro `TILE_SCALE` en `style.py`. **Decisión pendiente de Noe**: la hoja de muestra se genera a ambas resoluciones.
3. **Reproducibilidad**: semilla fija, verificada con `check_repro.sh`.
4. **Orden**: US1 aldeano (+ muestra, parada hasta aprobación) → US2 edificios → US3 terreno/recursos → US4 efectos/iconos → US5 workflow de regeneración (lo sube Noe).
