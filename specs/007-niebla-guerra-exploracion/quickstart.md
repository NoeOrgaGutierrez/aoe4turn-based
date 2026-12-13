# Quickstart: validar Niebla de guerra y exploración

## Prerrequisitos
`godot` instalado; ejecutar desde la raíz del repositorio.

## Comprobación automática

```bash
godot --headless --import
godot --headless --script tests/run_tests.gd
```

Debe pasar todo, incluidos `test_vision.gd` y `test_scout.gd`.

| Escenario | Resultado esperado | Test |
|-----------|--------------------|------|
| Partida nueva (semilla 42) | Solo son visibles las casillas dentro del radio de las unidades y edificios iniciales; misma semilla, mismo resultado (US1, SC-001) | `test_vision` |
| Mover una unidad a una zona nueva y acabar el turno | Casillas del radio final → visibles y exploradas; al alejarse pasan a exploradas, nunca a nunca vistas (US2, SC-002) | `test_vision` |
| Recurso agotado fuera de vista | La memoria lo conserva hasta volver a verlo (US2) | `test_vision` |
| Explorador | Hay uno inicial; recorre ≥ 2× casillas por turno que un aldeano; rechaza recolectar, construir, trabajar y depositar con `cannot_work` (US3, SC-003) | `test_scout` |
| Construir sobre casillas nunca vistas | Rechazado con `unexplored` sin gastar recursos; moverse a ellas se acepta; recolectar un recurso desconocido se rechaza (US4, SC-004) | `test_scout` |
| Guardar y cargar | Exploradas y memoria idénticas; `visible` recalculado (SC-005) | `test_vision` |
| Misma semilla y órdenes | Mismo `explored` al final de cada turno (SC-006) | `test_vision` |
| Turno 64×64 con todas las unidades | < 2 s (SC-008) | `test_performance` |

## Comprobación manual (Godot con ventana o exportación web)

1. Iniciar partida: el mapa está en negro salvo el entorno del centro urbano y de la gente.
2. Seleccionar el explorador, clic derecho lejos y terminar turno: descubre más que un aldeano y lo que queda atrás se ve oscurecido, sin volver al negro.
3. Intentar construir sobre una zona negra: mensaje de rechazo y sin gasto.
4. Con el explorador seleccionado, el HUD solo ofrece moverlo.
5. Tras las historias de arte: la frontera de la niebla es suave y el explorador tiene arte propio, quieto y andando.
