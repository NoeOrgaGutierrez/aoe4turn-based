# Constitución de aoe4turn-based

## Core Principles

### I. Originalidad (NO NEGOCIABLE)
El juego es un título de estrategia por turnos original inspirado en el género RTS histórico, con un modo aparte en tiempo real
(`docs/diseño/tiempo_real.md`).
- NO se usan nombres, textos, arte, audio, iconos, mapas ni otros recursos de Age of Empires
  ni de ningún otro juego comercial.
- Las civilizaciones, unidades y edificios pueden basarse en la historia real, pero sus nombres
  en el juego, sus estadísticas y su representación visual son propios.
- Todo recurso externo DEBE tener una licencia compatible (CC0, CC-BY o propia) registrada en
  `CREDITS.md`.

Razón: evitar problemas legales y construir una identidad propia.

### II. Reglas separadas de la presentación
La simulación (mapa, recursos, unidades, combate, turnos e IA) vive en clases de GDScript
que NO dependen de nodos de escena, de la UI ni del render.
- El estado de la partida DEBE poder serializarse y restaurarse (guardar y cargar).
- La resolución de turnos DEBE ser determinista a partir del estado y de una semilla aleatoria.
- Las escenas solo leen el estado y envían órdenes; nunca modifican el estado directamente.

Razón: permite tests sin interfaz, partidas guardadas, repeticiones e IA.

### III. Reglas probadas primero
Toda regla de juego (coste, producción, daño, movimiento, condición de victoria) DEBE tener
un test automático que se ejecute en modo headless en el CI.
- Los tests se escriben a partir de los criterios de aceptación del pedido y del diseño vivo
  (`docs/diseño/`), antes o junto con la implementación.
- Los tests se mantienen rápidos y se ejecutan completos en la fase final de cada issue, no en cada parte
  provisional. Un PR directo ejecuta la suite completa porque es su propia fase final. En un pedido grande,
  solo la última parte queda marcada `fase:cierre` y ejecuta la suite completa antes de fusionarse.
- Ninguna parte puede ocultar una regla nueva sin su test o sin dejar indicado que el test final debe cubrirla.
- Un PR que cambie reglas sin test no se fusiona cuando alcanza su fase final.

Razón: el equilibrio de un juego de estrategia se rompe fácilmente sin red de seguridad.

### IV. Contenido basado en datos
Civilizaciones, unidades, edificios, tecnologías y terrenos se definen como datos
(Resources `.tres` o JSON), no como lógica codificada a mano.
- Añadir una unidad nueva NO DEBE requerir cambiar código salvo que tenga una mecánica nueva.

Razón: facilita el equilibrio, la ampliación y futuros mods.

### V. Incremental y simple
Se construye por porciones jugables: cada funcionalidad fusionada en `develop` deja el juego
en un estado que arranca y se puede probar.
- Se empieza por la versión más simple que cumpla el pedido (YAGNI).
- Cualquier complejidad extra (patrones, capas, dependencias) DEBE justificarse en el plan o en
  la descripción del PR.

Razón: avanzar con un juego siempre jugable reduce el riesgo y mantiene la motivación.

## Restricciones técnicas

- Motor: Godot 4.7 (estable) con GDScript con tipado estático (`var x: int`, funciones tipadas).
- Mapa: cuadrícula isométrica (rombos, estilo RTS clásico) basada en `TileMapLayer` con
  forma de tile isométrica; las casillas cuadradas lógicas se usan para colocar edificios, terreno,
  recursos y niebla; las unidades se mueven **por casillas en 8 direcciones** (siempre están en una
  casilla; al acabar el turno cabe una sola unidad, sea escuadra, grupo de aldeanos o unidad suelta, y las propias se atraviesan) con rutas A* deterministas sobre esa misma
  cuadrícula; solo el dibujo interpola entre casillas.
- Plataformas: escritorio (Windows y Linux) y web (HTML5). Ninguna funcionalidad puede
  depender de algo que no funcione en la exportación web, salvo que se justifique en el plan.
- Tests: un framework de tests de GDScript ejecutable en headless (se elige en el primer plan).
- Dependencias externas (addons) solo con licencia compatible y justificadas en el plan.

## Flujo de desarrollo

- Cada pedido es un issue y se hace según su tamaño: `directo` (un PR), `plan` (plan corto
  aprobado por Noe y luego un PR) o `grande` (diseño aprobado y luego un PR por parte jugable).
  Ningún pedido grande se programa sin su diseño aprobado.
- El diseño vivo del juego está en `docs/diseño/`, un archivo por sistema; todo PR que cambie
  reglas o comportamiento lo actualiza.
- GitFlow: `feature/*` y `bugfix/*` salen de `develop` y vuelven a él por PR; `release/*` y
  `hotfix/*` llegan a `main` con etiqueta de versión SemVer.
- Cada PR enlaza su issue, usa la plantilla de PR y DEBE pasar el CI.
- El flujo completo está descrito en `docs/WORKFLOW.md`.

## Governance

- Esta constitución prevalece sobre cualquier otra práctica del repositorio.
- Las enmiendas se hacen por PR que modifique este archivo, explique el motivo y actualice la
  versión.
- Versionado SemVer: MAJOR al eliminar o redefinir un principio, MINOR al añadir un principio
  o sección, PATCH para aclaraciones.
- Cada plan y cada diseño comprueban el cumplimiento de la constitución; cualquier excepción
  DEBE documentarse allí (o en la descripción del PR) con su justificación.

**Version**: 2.2.2 | **Ratified**: 2026-12-10 | **Last Amended**: 2026-12-30

2.0.0: el flujo SDD con Spec Kit se sustituye por pedidos según su tamaño (directo, plan, grande)
con diseño vivo por sistema en `docs/diseño/`; se redefine el flujo de desarrollo y lo que citaba
`spec`, `plan.md` y `tasks.md` en los principios III y V.

2.1.1: Restricciones técnicas (Mapa): se vuelve al movimiento por casillas en 8 direcciones, con 4 unidades por
casilla y sin colisión entre unidades, en lugar de la posición continua con colisión circular de #165 (issue #190).

2.2.1: Restricciones técnicas (Mapa): las tropas van en escuadras que se mueven y pelean como una sola unidad, una por casilla; los
civiles siguen cabiendo 4 por casilla. Lo pidió Noe para que los combates sean más simples de llevar (`docs/diseño/unidades.md`).

2.2.2: Restricciones técnicas (Mapa): los aldeanos van en grupos de cuatro y cabe una sola unidad por casilla, sea la que sea. Lo pidió Noe
(«1 unidad 1 casilla»; `docs/diseño/economia.md`).
