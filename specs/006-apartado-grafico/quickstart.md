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

## Resultados de la validación (T046–T048)

- Tests: 229 correctos, 0 fallidos; los de 001–005 sin modificar (SC-011).
- SC-001: eliminado el dibujo provisional de aldeano y de iconos de recurso en `iso_map_view.gd`; `tests/test_no_placeholders.gd` lo vigila. Los `draw_circle` restantes son partículas y marcadores, no entidades.
- SC-007/008 (tamaño): `assets/` ≈ 1 MB y el repositorio completo ≈ 3 MB, muy por debajo de 60 MB.
- SC-007/008 (fps): **pendiente de medir a mano** (60 fps escritorio / ≥30 web). El CI headless no tiene GPU; la resolución del turno sigue bajo presupuesto (`test_performance.gd`).
