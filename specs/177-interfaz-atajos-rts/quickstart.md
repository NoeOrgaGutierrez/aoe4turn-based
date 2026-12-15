# Quickstart: validar la interfaz y los atajos

## Prerrequisitos

```bash
godot --headless --import
godot --headless --script tests/run_tests.gd
```

Al terminar cada historia, todos los tests (los existentes y los nuevos) deben pasar (SC-006, FR-015).

## Tests automáticos por historia

| Historia | Tests nuevos | Qué comprueban |
|---|---|---|
| 1 | `test_hotkey_map`, `test_help_data` | resolución de teclas y casillas, sin duplicados ni reservadas (FR-014), ayuda completa (SC-005) |
| 2 | `test_selection_model`, `test_control_groups`, `test_idle_cycler` | asignar/recuperar, doble pulsación, grupo con muertos o vacío, `Shift` añadir/quitar, mismo tipo, inactivo cíclico |
| 3 | `test_command_catalog`, `test_ui_content_data` | órdenes desde datos, unidad nueva sin tocar código (SC-007), todos los `display_name/slot/icon` presentes |
| 4 | `test_command_catalog` (cola) | elementos de cola y reembolso al cancelar usando la fachada actual |
| 5 | `test_minimap_projection` | ida y vuelta celda↔píxel, límites, rectángulo de vista; sin enemigos fuera de visión |
| 6 | `test_no_placeholders` (existente) + `art/codigo/validar.gd` | arte propio y validado |

## Validación manual (escritorio y web)

1. **H1**: seleccionar un aldeano, pulsar `Q` → entra en modo colocación de la primera orden; `Esc` cancela. Seleccionar el centro urbano, pulsar `Q` → encarga aldeano. `Intro` y `Espacio` terminan el turno. `F1` abre y cierra la ayuda. Flechas, `Inicio` y `Fin` mueven la cámara con suavidad sin salir del mapa.
2. **H2**: seleccionar 3 aldeanos, `Ctrl+1` (o `Mayús+1`), deseleccionar, `1` → se recuperan; `1 1` → la cámara se centra. Doble clic sobre un aldeano → todos los aldeanos. `Mayús`+clic quita/añade. `.` recorre inactivos; `H` va al centro urbano.
3. **H3**: recursos y población arriba, minimapa abajo a la derecha, selección centrada abajo, órdenes abajo a la izquierda; tooltip con coste y atajo.
4. **H4**: encolar 3 aldeanos, ver iconos y progreso, clic en uno → desaparece y se reembolsa.
5. **H5**: clic/arrastre en el minimapa mueve la cámara; con niebla no aparecen unidades enemigas ocultas.
6. **H6**: arte con el bucle de `CLAUDE.md`; comparar con `art/reference/estilo-isometrico.png` y `assets/art/`.
7. **Web**: exportar y comprobar que `Ctrl+1..9` o su alternativa `Mayús+1..9` funcionan y que ningún atajo choca con el navegador.
