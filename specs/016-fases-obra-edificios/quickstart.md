# Quickstart: validar una historia

Prerrequisitos: `godot`, Python 3 con numpy y Pillow.

1. Guías: `python3 art/ia/trabajos.py planificar /tmp/plan` y abrir `/tmp/plan/guias/`. Comprobar que las fases 1 y 2 se
   distinguen entre edificios y que no hay vigas cortadas. Luego `git checkout -- assets/art` y borrar lo nuevo.
2. Tras el dibujo (flujo *Arte IA*): abrir cada PNG nuevo de `assets/art/building/`; sin recortes, vacíos ni piezas flotantes.
3. `godot --headless --import` y `godot --headless --script tests/run_tests.gd`: todos pasan, incluido «mismos píxeles».
4. En el juego: construir el edificio y ver solar → media obra → obra avanzada → terminado sin salto de forma.
5. Noe aprueba con `/aprobar` en el issue (SC-004). SC-001 y SC-002: prueba informal con las imágenes mezcladas.

## Comprobaciones manuales (sin casilla en tasks.md)

- SC-001: prueba informal con las fases de los cinco edificios mezcladas y sin texto; anotar el resultado en el issue #108.
- Recorrido en el juego (paso 4) con los cinco edificios, sin salto de forma entre fases.
