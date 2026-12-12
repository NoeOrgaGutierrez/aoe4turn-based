# Quickstart: validar 014

Requisitos: Blender 4.2.0 en el PATH y Godot 4.7 (`godot`).

1. Generar: `art/build_art.sh` (o `art/build_art.sh villager`). Si Blender falta, la tarea queda pendiente; no se sustituye por dibujo 2D.
2. Hoja de muestra (historia 1): `blender --background --python art/showcase.py` → imágenes en `specs/014-arte-estilo-caballero/showcase/` a 64×32 y 128×64.
3. Repetibilidad: `art/check_repro.sh` → «OK» (menos de un 1 % de píxeles distintos).
4. Importar y probar: `godot --headless --import` y `godot --headless --script tests/run_tests.gd` → todo pasa.
5. Revisión visual: abrir cada PNG nuevo; sin recortes, huecos ni piezas flotando; bordes nítidos y sin semitransparencias.
6. Peso web: exportar y comprobar < 60 MB.
7. Partida: jugar unos turnos y ver cada animación, etapa de obra y estado de recurso.
