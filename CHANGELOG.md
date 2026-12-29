# Changelog

Formato basado en [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y versionado [SemVer](https://semver.org/lang/es/).

## [0.1.0] - 2026-12-10

Primera versión jugable: escenario inicial y recolección básica (`specs/001-escenario-inicial`, #3).

### Añadido

- Partida nueva en un mapa isométrico de 64×64 con centro urbano, 6 aldeanos y reservas iniciales de 200
  de comida, madera, oro y piedra.
- Bosques, bayas, mina de oro y mina de piedra garantizados cerca del centro urbano.
- Cámara con desplazamiento y zoom.
- Selección de uno o varios aldeanos y órdenes de movimiento con ruta y turnos estimados.
- Sistema de turnos: las órdenes se ejecutan al pulsar "Terminar turno" y persisten entre turnos.
- Recolección con capacidad de carga, vuelta automática al centro urbano, depósito y regreso al recurso.
- Simulación determinista y serializable, separada de la interfaz.
- Tests headless ejecutados en el CI.

### Notas

- Arte provisional (formas dibujadas por código); se sustituirá en la feature 006.
