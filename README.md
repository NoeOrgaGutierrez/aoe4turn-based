# aoe4turn-based

Juego de estrategia por turnos original, inspirado en el género RTS histórico. Hecho con Godot 4.7 y GDScript.

## Estado actual (feature 001)
Mapa isométrico con centro urbano y 6 aldeanos. Se mueven por turnos y en libertad, sin cuadrícula (hasta 4 unidades de distancia por turno) y recolectan comida, madera, oro y piedra.

## Niebla de guerra y exploración (feature 007)
El mapa empieza oculto: solo se ve el entorno de las unidades y edificios. Lo ya explorado queda oscurecido (con memoria de recursos y edificios) y lo nunca visto, en negro. Hay un explorador inicial que recorre más distancia por turno, pero no recolecta ni construye. No se puede construir sobre casillas sin explorar. Detalles en [quickstart](specs/007-niebla-guerra-exploracion/quickstart.md).

## Requisitos
- Godot 4.7 (`godot` en el PATH).

## Ejecutar el juego
1. Abre la carpeta en el editor de Godot (o ejecuta `godot --import` una vez).
2. Lanza `src/ui/main.tscn` (es la escena principal: F5).

Controles:
- Clic o arrastre izquierdo: seleccionar aldeanos. Clic en vacío: deseleccionar.
- Clic derecho en un punto del mapa: mover (movimiento libre; ver [spec 165](specs/165-movimiento-libre-unidades/spec.md)). Clic derecho en un recurso: recolectar.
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

Guía completa del flujo (pedidos según su tamaño + GitFlow + Claude en GitHub; diseño vivo en [docs/diseño](docs/diseño/README.md)): [docs/WORKFLOW.md](docs/WORKFLOW.md)

Barreras automáticas que impiden saltarse pasos: [docs/GUARDRAILS.md](docs/GUARDRAILS.md)
