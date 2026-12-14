# Quickstart: validar una historia de arte

Requisitos: Godot 4.7 (`godot`) en el PATH. Sustituye `<asset>` por el nombre del script (p. ej. `aldeano`, `casa`).

1. Generar: `godot --headless --script art/codigo/generar.gd -- <asset>` (deja vistas en `.arte/`).
2. Validar: `godot --headless --script art/codigo/validar.gd -- <asset>`.
3. Abrir cada vista de `.arte/*.png` y compararla con `art/reference/estilo-isometrico.png`, con el explorador y con lo ya redibujado; apuntar la crítica en `.arte/revision.md`. Repetir hasta que no quede nada (mínimo 2 rondas).
4. Importar: `godot --headless --import`.
5. Tests: `godot --headless --script tests/run_tests.gd` (deben pasar sin cambios de reglas).
6. Edificios: actualizar sus sumas en `tests/data/building_checksums.json` y decirlo en el PR.
7. Validación global: `godot --headless --script art/codigo/validar.gd`.

**Resultado esperado**: validación y tests en verde; el asset junto al explorador y a un aldeano comparte contorno, luz, tonos y escala (SC-002); mismas medidas y anclas que antes.
