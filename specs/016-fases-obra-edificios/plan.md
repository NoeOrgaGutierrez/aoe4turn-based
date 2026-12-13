# Implementation Plan: Fases de obra propias de cada edificio

**Branch**: `feature/issue-108-plan-*` (PR a `develop`) | **Date**: 2026-12-13 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/016-fases-obra-edificios/spec.md` (issue #108)

## Summary

Rehacer con el flujo de arte con IA existente (`art/ia/`, feature 014) las fases 1 (media obra) y 2 (obra avanzada) de
casa, aserradero, campamento minero, molino y centro urbano, y redibujar el campamento minero terminado (oro y piedra).
No hay cambios de reglas ni de código del juego: se tocan guías (`guides.py`), descripciones (`buildings.py`), un modo
nuevo de «solo obra» que conserva intactas las celdas 0 y 3 de la hoja actual, y los PNG de `assets/art/building/`.
Una historia = un PR, en el orden casa, aserradero, campamento minero; molino y centro urbano comparten el último PR y se dibujan a la vez (FR-009).

## Technical Context

**Language/Version**: GDScript (Godot 4.7) para el juego y tests; Python 3 (numpy, Pillow) para `art/ia/`

**Primary Dependencies**: las existentes (ComfyUI + FLUX.2 klein 4B en el workflow *Arte IA*). Ninguna nueva.

**Storage**: PNG en `assets/art/building/` y `assets/art/ui/` + `assets/art/catalog.json`

**Testing**: `godot --headless --script tests/run_tests.gd` (`test_art_catalog.gd`, `test_art_frames.gd`) + test nuevo de
«mismos píxeles» (research R3) + revisión visual de cada imagen

**Target Platform**: escritorio y web (sin cambios; mismas hojas)

**Project Type**: juego (Godot) con herramienta de arte offline

**Performance Goals**: N/A (mismas dimensiones de hoja que hoy)

**Constraints**: mismas claves, `frame_size`, `anchor` y número de fotogramas (4); ≤ ~100 imágenes por `pedido.txt`;
centro urbano (>1,3 Mpx) se dibuja reducido y se amplía; sin sustituir por dibujo 2D a mano

**Scale/Scope**: 11 imágenes de IA en total (2 por edificio + 1 extra del campamento minero terminado), 5 PR

## Constitution Check

| Principio | Estado |
|---|---|
| I. Originalidad | OK. Arte propio generado; sin recursos externos nuevos (si los hubiera, a `CREDITS.md`). |
| II. Reglas separadas | OK. No se toca la simulación (FR-007). |
| III. Reglas probadas | OK. No hay reglas nuevas; se mantienen y amplían los tests de integridad de arte. |
| IV. Datos | OK. Catálogo JSON sin cambios de estructura. |
| V. Incremental y simple | OK. Un edificio por PR; el juego arranca tras cada uno. La única pieza de código nueva (modo «solo obra») se justifica en research R2. |

Re-evaluado tras el diseño: sin violaciones.

## Project Structure

### Documentation (this feature)

```text
specs/016-fases-obra-edificios/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/art-sheets.md
└── tasks.md             # /speckit-tasks (no se crea aquí)
```

### Source Code (repository root)

```text
art/ia/guides.py         # guías nuevas de fases 1 y 2 (y mining_camp fase 3 con piedra)
art/ia/buildings.py      # descripciones por edificio y fase; modo «solo obra» (--obra) y --terminado (mining_camp: celdas 1, 2 y 3)
art/ia/pedido.txt        # órdenes por historia (lo borra el flujo al terminar)
assets/art/building/     # <edificio>.png y _mask.png (celdas 1 y 2; mining_camp también 3 y _anim)
assets/art/ui/           # solo mining_camp: icono y retrato
tests/test_building_phases.gd       # nuevo: «mismos píxeles» y celdas 1 y 2 dentro de su celda (R3)
tests/data/building_checksums.json  # sumas de verificación de los edificios terminados, tomadas de develop (R3)
tests/test_art_catalog.gd           # sin cambios: sigue comprobando claves y tamaños
CREDITS.md               # solo si aparece un recurso externo
```

**Structure Decision**: sin carpetas nuevas; se extiende `art/ia/` y se actualizan los PNG existentes.

## Diseño por historia

Cada historia sigue el ciclo de `CLAUDE.md` (sección Arte): guía y descripción → `pedido.txt` → comprobar guías con
`trabajos.py planificar` → PR → *Arte IA* dibuja → *revisar* sube las hojas.

| # | Edificio | Imágenes IA | Guía de fase 1 | Guía de fase 2 |
|---|---|---|---|---|
| 1 | house | 2 | zócalo de piedra y entramado de madera a media altura | muros de entramado completos y armazón del tejado a dos aguas (sin cubierta) |
| 2 | lumber_camp | 2 | postes gruesos y troncos apilados, sin muros | postes altos y armazón del tejado del cobertizo, vigas completas |
| 3 | mining_camp | 3 (fases 1, 2 y 3) | muros bajos de piedra y montones de piedra | muros de piedra a altura completa y cerchas del tejado; fase 3 con oro y piedra equilibrados |
| 4 | mill | 2 | base circular de piedra que empieza a subir | torre redonda a media altura y armazón cónico del tejado |
| 5 | town_center | 2 (reducidas y ampliadas) | planta ancha con muros bajos y arranque de torre | planta ancha casi cerrada y torre a medias, sin ser más alta que ancha |

Las guías de fase 1/2 dejan de usar `_site` para estos edificios (comparten solo `_posts` y el solar). La fase 0 y el
resto del edificio no cambian. Alturas y huella salen de la guía terminada del mismo edificio, para anticipar su silueta.

## Complexity Tracking

| Cambio | Por qué hace falta | Alternativa descartada |
|---|---|---|
| Modo `--obra` en `buildings.py` | `build()` rehace las 4 celdas y la 3 sale de una imagen cruda que no está en el repo; regenerarla cambiaría píxeles (FR-004) | Regenerar todo: rompe SC-003 |
