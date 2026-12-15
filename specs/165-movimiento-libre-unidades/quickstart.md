# Quickstart: validar el movimiento libre

## Requisitos
Godot 4.7 instalado como `godot`; ejecutar desde la raíz del repo.

## Comandos
```bash
godot --headless --import
godot --headless --script tests/run_tests.gd
```

## Escenarios (cada uno con su test en `tests/`)
| # | Escenario | Resultado esperado | Spec |
|---|---|---|---|
| 1 | Mapa vacío; mover a (10.37, 5.81) | Llega con error < 0.1; distancia/turno ≤ `move_per_turn`; diagonal y ortogonal de igual longitud consumen igual | US1, FR-002/003, SC-001 |
| 2 | Destino a distancia = alcance | Llega ese mismo turno | Edge case |
| 3 | Dos edificios en casillas contiguas, cruzar | Ruta pasa entre ellos; longitud ≥ 30 % menor que rodear | US2, SC-002 |
| 4 | Destino rodeado | Termina en el punto alcanzable más cercano, sin bloqueo | FR-009 |
| 5 | 2 unidades al mismo punto | La de id menor en el punto; la otra pegada; sin solape | US3, FR-010 |
| 6 | 20 unidades al mismo punto | Todas quietas en < 10 turnos, sin solapes | SC-004 |
| 7 | Recolectar/depositar/construir/cultivar | Igual que specs 001–005 con alcance `reach` | US4 |
| 8 | Niebla con posición no centrada | Visibles = centros a distancia ≤ visión | FR-015 |
| 9 | Guardar/cargar a mitad de camino; cargar guardado antiguo | Estado exacto / migrado | FR-018 |
| 10 | Mismo estado y semilla dos veces | Resultados idénticos | SC-005 |
| 11 | Turno de IA 64×64 | < 2 s | SC-006 |

## Comprobación visual
Abrir el juego, ordenar mover un aldeano a un punto cualquiera: el sprite se desliza sin saltos y no hay cuadrícula
visible; al colocar un edificio aparece la cuadrícula solo durante la colocación (SC-008).
