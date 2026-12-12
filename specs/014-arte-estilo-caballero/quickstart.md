# Quickstart: validar 014

Requisitos: Blender 4.2.0 en el PATH y Godot 4.7 (`godot`).

1. Generar: `art/build_art.sh` (o `art/build_art.sh villager`).
2. Reproducibilidad: `art/check_repro.sh` → "OK".
3. Importar y probar: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` → todo pasa.
4. Revisión visual: abrir cada PNG nuevo y la hoja de muestra; sin recortes, huecos ni piezas flotando.
5. Peso web: exportar y comprobar < 60 MB.
6. Partida: jugar unos turnos y ver cada animación, etapa de obra y estado de recurso.
