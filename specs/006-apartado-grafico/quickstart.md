# Quickstart: validar el apartado gráfico

## Prerrequisitos

- Godot 4.7 como `godot`. Blender solo si se va a regenerar arte.

## Validación

1. `godot --headless --import` y `godot --headless --script tests/run_tests.gd`: todo pasa, incluidos los tests de 001–005 sin modificar (SC-011).
2. Abrir el juego: el mapa inicial no muestra rombos de color ni círculos (SC-001); árboles, minas y bayas se distinguen (SC-002).
3. Generar el mapa dos veces con la misma semilla: misma distribución de terreno y árboles (SC-003).
4. Resolver un turno con varias unidades: se mueven a la vez en ≤1,5 s; probar "rápida" y "saltar" y comprobar que el estado final es idéntico (SC-005, SC-006).
5. Colocar cada edificio: previsualización verde/roja, etapas de obra y estados de la granja.
6. `art/build_art.sh` dos veces (con Blender): `git status` sin cambios (SC-009).
7. Exportar a web: tamaño <60 MB y ≥30 fps (SC-007, SC-008).
