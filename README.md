# aoe4turn-based

Juego de estrategia por turnos original, inspirado en el género RTS histórico. Hecho con Godot 4.7 y GDScript.

## Estado actual (feature 001)
Mapa isométrico con centro urbano y 6 aldeanos. Se mueven por turnos (4 casillas por turno) y recolectan comida, madera, oro y piedra.

## Requisitos
- Godot 4.7 (`godot` en el PATH).

## Ejecutar el juego
1. Abre la carpeta en el editor de Godot (o ejecuta `godot --import` una vez).
2. Lanza `src/ui/main.tscn` (es la escena principal: F5).

Controles:
- Clic o arrastre izquierdo: seleccionar aldeanos. Clic en vacío: deseleccionar.
- Clic derecho en una casilla: mover. Clic derecho en un recurso: recolectar.
- Botón central (arrastrar), flechas, bordes de pantalla y rueda: cámara.
- Botón "Terminar turno": resuelve el turno.

## Ejecutar los tests
```bash
godot --headless --import
godot --headless --script tests/run_tests.gd
```
El proceso termina con código 0 si todos pasan. Más comprobaciones en [quickstart](specs/001-escenario-inicial/quickstart.md).
El apartado gráfico (isométrico, sprites propios) está descrito en [specs/006-apartado-grafico](specs/006-apartado-grafico/quickstart.md).

## Cómo trabajamos

Guía completa del flujo (SDD + GitFlow + Claude en GitHub): [docs/WORKFLOW.md](docs/WORKFLOW.md)

Barreras automáticas que impiden saltarse pasos: [docs/GUARDRAILS.md](docs/GUARDRAILS.md)
