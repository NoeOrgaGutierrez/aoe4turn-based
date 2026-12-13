# Quickstart: validar 014

Para revisar basta con Godot 4.7 (`godot`). Para generar, prepara el PC como dice `docs/ART.md`.

1. Importar y probar: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` → todo pasa.
2. Partida: jugar unos turnos y ver cada animación del aldeano, etapa de obra, estado de granja y etapa de recurso.
3. Revisión visual: abrir los PNG de `assets/art/`; sin recortes, huecos ni piezas flotando.
4. Peso web: exportar y comprobar < 60 MB.
5. Generar (opcional): con ComfyUI arrancado, `python art/ia/nature.py --raw CARPETA stone_mine` rehace una hoja.
