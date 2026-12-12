# Contrato: pipeline de arte y catálogo

## Comando de regeneración

- `art/build_art.sh` regenera todo; `art/build_art.sh <modelo>` regenera solo ese (p. ej. `house`).
- Requisitos: Blender (versión fijada en `art/BLENDER_VERSION`). Sin red.
- Salida: `assets/art/<categoría>/<modelo>_<estado>.png` (+ máscara `_mask.png`) y su entrada en `assets/art/catalog.json`.
- Garantía: misma entrada y misma versión → mismos bytes (FR-003, SC-009).

## Script de modelo (`art/models/<modelo>.py`)

Expone `build(ctx)` (geometría con la cámara, luz y paleta de `common.py`) y `STATES` (estados/animaciones y fotogramas). No importa nada de `src/`.

## Consumo en Godot

- `ArtCatalog.get_entry(key) -> Dictionary`: falla de forma explícita si la clave no existe (test de integridad).
- `SpriteAnimator.play(key, direction, speed)`.
- La presentación NO escribe en `GameSession`: solo lee estado y eventos de `turn_resolved`.

## Flujo manual (`art-regenerate.yml`)

`workflow_dispatch` → instala Blender → ejecuta `art/build_art.sh` → abre un PR `chore:` con los cambios de `assets/art/`.

## Guía

`docs/ART.md`: cómo añadir un modelo (script, estados, catálogo, uso en `src/ui`, test de integridad).
