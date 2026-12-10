# Quickstart: validar la producción de aldeanos

## Requisitos

- Godot 4.7.x instalado como `godot`.
- Rama con la feature implementada (tras `/speckit-implement`).

## 1. Importar y ejecutar los tests (headless)

```bash
godot --headless --import
godot --headless --script tests/run_tests.gd
```

Resultado esperado: `Tests: N correctos, 0 fallidos`, con `test_production.gd` y `test_rally_point.gd`
entre los ejecutados.

## 2. Escenarios automáticos (referencia a la spec)

| Escenario | Qué comprueba | Spec |
|-----------|---------------|------|
| Encargo con comida suficiente | `food` baja exactamente en el coste; la cola tiene 1 elemento con `remaining = 2` | US1-2, FR-003 |
| Comida insuficiente / cola llena | `can_queue` devuelve `no_resources` / `queue_full`; `queue_unit` no cambia el estado | US1-3/5, FR-004 |
| Comida igual al coste | se acepta y `food` queda en 0 | Edge cases |
| Cancelar | reembolso exacto; si era el primero, el siguiente conserva su `remaining` | US1-6, SC-002 |
| Aparición tras T resoluciones | tras 1 resolución no aparece; tras 2 aparece adyacente al centro urbano | US2-1/2, SC-003 |
| Cola de varios | aparecen de uno en uno y en orden | US2-5 |
| Sin casilla libre | no aparece, no pierde progreso, aparece al liberarse | US2-3, FR-008 |
| Punto de reunión en casilla / recurso / recurso agotado | orden `move` o `gather` del nacido; recurso agotado → el más cercano del mismo tipo o inactivo | US3, SC-004 |
| Determinismo | misma semilla y mismas órdenes ⇒ mismo estado serializado cada turno | SC-005 |
| Serialización | `to_dict`/`from_dict` conserva cola y `rally`; un guardado de 001 se carga | FR-012 |
| Rendimiento | turno con cola llena y aldeanos activos < 2 s | SC-006 |

## 3. Comprobación manual (juego)

1. `godot` → abrir el proyecto y ejecutar la escena principal.
2. Clic izquierdo sobre el centro urbano: queda resaltado y aparece el panel con "Aldeano" y su coste.
3. Pulsar "Aldeano": la comida baja 50 y la cola muestra el aldeano con 2 turnos.
4. Gastar la comida (encargar hasta quedarse sin ella): el botón se desactiva y sigue mostrando el coste.
5. Clic derecho sobre un árbol con el centro urbano seleccionado: aparece el marcador del punto de reunión.
6. "Terminar turno" dos veces: aparece el aldeano junto al centro urbano y se pone a recolectar madera.
7. Cancelar un encargo de la cola: la comida se reembolsa por completo.

## Criterios de aceptación del issue

Todos cubiertos por los escenarios 2 y por la comprobación manual 3–7.
