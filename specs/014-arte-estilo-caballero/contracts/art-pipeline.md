# Contrato: pipeline de arte

- `art/build_art.sh [modelo]`: genera PNG y catálogo con Blender 4.2.0; falla si falta o la versión no coincide; nunca recurre a dibujo 2D.
- `art/check_repro.sh`: dos generaciones dan hashes idénticos (SC-009).
- `blender --background --python art/showcase.py`: genera la hoja de muestra (US1).
- Modelo: módulo con `CATEGORY` y `build(ctx)`; usa solo `style.py` y `kit.py` para cámara, luz y materiales.
- Catálogo: formato de `ArtCatalog.validate_entry` sin cambios; las claves existentes son obligatorias (test de regresión de claves).
- Tests: `godot --headless --script tests/run_tests.gd` incluye `test_art_frames.gd`.
