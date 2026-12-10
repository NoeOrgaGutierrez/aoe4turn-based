# Quickstart: validar la feature

## Requisitos
- Godot 4.7.2 (`godot` en el PATH).

## Comprobaciones automáticas
```bash
godot --headless --import
godot --headless --check-only --quit
godot --headless --script tests/run_tests.gd
```
Esperado: todos los tests pasan y el proceso termina con código 0.

## Validación manual
1. Abrir el proyecto y ejecutar `src/ui/main.tscn`.
2. Ver mapa isométrico, centro urbano, 6 aldeanos, recursos cercanos y HUD con turno 1 y reservas 200/200/200/200 (US1).
3. Seleccionar un aldeano, clic derecho en una casilla lejana: ruta y turnos estimados; "Terminar turno" y comprobar avance de 4 casillas (US2).
4. Clic derecho en un árbol; pasar turnos: la carga sube 5 por turno, al llegar a 10 vuelve, deposita y regresa (US3).
5. Tras 10 turnos, comprobar que lo depositado coincide con lo extraído (SC-002).

## Correspondencia con criterios
Tests y criterios: ver [spec.md](spec.md); modelo: [data-model.md](data-model.md); API: [contracts/game-session.md](contracts/game-session.md).

## Resultados de la validación (fase Polish)

- **T046**: los pasos automáticos del quickstart se ejecutaron sin errores (`--import` y tests: 46 correctos). `main.tscn` arranca en headless sin errores. Los pasos 2–4 de la validación manual (aspecto, ruta prevista, animación y textos flotantes) **no se han podido comprobar visualmente** desde el entorno del CI; los cubre la lógica probada en tests, pero falta verlos en el editor.
- **T047 (SC-003)**: la resolución del turno, en el peor caso (6 aldeanos con orden de moverse a la esquina opuesta, 20 turnos), tarda unos 24 ms en el runner de CI (`tests/test_performance.gd`, que falla si pasa de 500 ms). La animación dura como máximo 1 s (4 casillas × 0,25 s). Total estimado: ~1,03 s < 2 s. La animación no se ha medido en pantalla.
- **T051 (SC-001)**: **pendiente**. Requiere que una persona que no conoce el juego lo pruebe; no se puede hacer desde la automatización.
