# Implementation Plan: Arte pixel art con IA local

**Branch**: `feature/issue-85-arte-ia-local` | **Date**: 2026-12-13 | **Spec**: [spec.md](spec.md)

**Input**: `specs/014-arte-estilo-caballero/spec.md` (sesión «IA local» de Clarifications)

## Summary

Todo el arte del mapa y de la interfaz se renueva con una **IA ejecutada en el PC de Noe**: una guía
propia con la forma y la huella exactas → **FLUX.2 klein 4B** en ComfyUI la redibuja → **conversión a pixel
art** a 64×32 → hojas PNG + `catalog.json`. Para el aldeano, la guía es un render de Blender con
los modelos y animaciones CC0 que ya había. Cambia **solo el arte**; reglas, interfaz y claves no cambian.

## Technical Context

**Language/Version**: Python 3.11+ (`art/ia/`), Blender 4.2.0 solo para las poses; GDScript tipado (Godot 4.7).

**Primary Dependencies**: herramientas de generación, que no se exportan ni usa el CI: ComfyUI, FLUX.2 klein 4B (Apache 2.0), `numpy` y `Pillow`.

**Storage**: PNG en `assets/art/**` + `assets/art/catalog.json` (formato sin cambios). Las imágenes grandes de la IA no se guardan en el repositorio.

**Testing**: `tests/run_tests.gd`: `test_art_frames` (celdas, bordes, alfa 0/255, ≤ 32 colores por personaje y **huella de edificios**), `test_art_catalog` (claves).

**Target Platform**: Windows, Linux y Web; el arte son PNG.

**Performance Goals**: sin impacto en la simulación; 60 fps.

**Constraints**: web < 60 MB (SC-008); generación en local con 8 GB de memoria gráfica; licencias registradas (FR-017, FR-019).

**Scale/Scope**: aldeano (11 animaciones × 8 direcciones, 416 fotogramas), 6 edificios con etapas y estados, terreno, 6 recursos con 4 etapas, iconos, retratos y paneles.

## Constitution Check

| Principio | Estado |
|-----------|--------|
| I. Originalidad | OK: guías propias y modelos CC0; IA con licencia Apache 2.0 registrada en `CREDITS.md`; sin imágenes ni nombres de otros juegos en las descripciones. |
| II. Reglas separadas | OK: no se toca la simulación (FR-013). |
| III. Reglas probadas | OK: no hay reglas nuevas; más tests de integridad del arte. |
| IV. Datos | OK: el catálogo sigue siendo datos; claves conservadas. |
| V. Incremental | Excepción pedida por Noe: las historias 1–4 van en un solo PR. El juego sigue siendo jugable. La IA añade complejidad solo a la generación, no al juego (research.md R11). |
| Restricciones (web, Godot 4.7) | OK; peso web vigilado (SC-008). |

## Project Structure

```text
art/
├── ia/                  # NUEVO
│   ├── iso.py           # maquetas isométricas a 64×32 (cámara y huella exactas)
│   ├── guides.py        # guías de edificios por etapa
│   ├── comfy.py         # cliente de ComfyUI en 127.0.0.1
│   ├── pixel.py         # imagen de la IA → pixel art y máscara de equipo
│   ├── sheets.py        # hojas, catálogo, humo, banderas y aspas
│   ├── buildings.py, nature.py, icons.py, villager.py
│   └── poses.py         # poses del aldeano (Blender)
├── models/villager.py, villager_props.py   # poses, herramientas y cargas
├── character.py, common.py, style.py, kit.py, pixelize.py   # usados por poses.py o del flujo anterior
└── source/quaternius/   # modelos y animaciones CC0
assets/art/**            # PNG regenerados + catalog.json
tests/test_art_frames.gd # ampliado
```

Se eliminan `art/gen_us1.gd`, `gen_us2.gd`, `gen_us5.gd`, `art/showcase.py` y
`art/models/{building,farm,icons,resources,terrain}.py` (FR-012).

## Decisiones clave (detalle en [research.md](research.md))

1. **IA** (R11): FLUX.2 klein 4B, por licencia, calidad y porque cabe en 8 GB.
2. **Guía + edición** (R12): la IA redibuja una maqueta en vez de inventar desde texto; así respeta cámara, huella y etapas.
3. **Aldeano** (R13): un fotograma por imagen, con la misma semilla y descripción, y una paleta común a todas las hojas.
4. **Color de equipo** (R14): lo azul de la imagen pasa a ser la máscara.
5. **Terreno** (R15): la IA da la textura; el rombo y las 16 orillas se recortan por código para que encajen.
6. **Regeneración en GitHub** (US5): no es viable sin tarjeta gráfica; queda pendiente de que Noe decida si se descarta.
