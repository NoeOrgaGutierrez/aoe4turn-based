# Contrato: pipeline de arte

- `art/build_art.sh [modelo]`: genera PNG y catálogo con Blender 4.2.0 (render + `pixelize.py`); falla si falta o la versión no coincide; nunca recurre a dibujo 2D.
- `art/check_repro.sh`: dos generaciones difieren en menos de un 1 % de píxeles (FR-016).
- `blender --background --python art/showcase.py`: genera la hoja de muestra a 64×32 y 128×64 (US1).
- `pixelize(rgba, mask, palette)`: entrada float RGBA a `RENDER_OVERSAMPLE`×; salida con alfa 0/255, solo colores de la paleta y contorno de 1 px.
- Modelo: módulo con `CATEGORY` y `build(ctx)`, o personaje montado por `character.py` desde `art/source/quaternius/`; cámara, luz y paleta solo de `style.py`.
- Catálogo: formato de `ArtCatalog.validate_entry` sin cambios; las claves existentes son obligatorias (test de regresión).
- Tests: `godot --headless --script tests/run_tests.gd` incluye `test_art_frames.gd` (celdas, alfa binario, ≤ 32 colores).
- Licencias: todo archivo externo en `art/source/` consta en `CREDITS.md` (CC0 o CC-BY).
