# Contrato: pipeline de arte

- `python art/ia/{buildings,nature,icons}.py --raw CARPETA [...]` y `art/ia/villager.py --poses POSES --raw CARPETA`: generan PNG y catálogo. Solo hablan con ComfyUI en `127.0.0.1:8188`. Si ComfyUI no responde, fallan; nunca recurren a otro dibujo.
- `blender --background --python art/ia/poses.py -- POSES [animación]`: tiras de poses del aldeano.
- `--raw`: una imagen que ya existe no se repite; borrarla la regenera.
- `pixel.sprite(...)`: devuelve `(rgba, máscara)` al tamaño del fotograma, con alfa 0/255 y contorno de 1 px.
- `sheets.write(...)` / `write_grid(...)`: única vía para escribir en `assets/art/` y `catalog.json`.
- Catálogo: formato de `ArtCatalog.validate_entry` sin cambios; las claves existentes son obligatorias (test de regresión).
- Tests: `godot --headless --script tests/run_tests.gd` incluye `test_art_frames.gd` (celdas, alfa binario, ≤ 32 colores por personaje, huella de edificios).
- Licencias: los recursos y las herramientas de generación constan en `CREDITS.md`.
