# Unidades, selección, movimiento y órdenes

El jugador controla aldeanos (recogen, construyen, cultivan) y un explorador (rápido, ve lejos, no trabaja).
Las órdenes se dan durante el turno y se ejecutan al terminarlo.

## Unidades (`data/units.json`)

| Unidad | Movimiento/turno | Visión | Carga | Recolecta | Coste | Turnos |
|---|---|---|---|---|---|---|
| Aldeano (`villager`) | 4,0 | 4 | 10 | 5 por turno de cada tipo | 50 comida | 2 |
| Explorador (`scout`) | 8,0 | 8 | 0 | no | 80 comida | 3 |

Todas tienen radio de colisión `radius` 0,2 y alcance `reach` 0,6 (en casillas). El explorador no puede
recolectar, construir, trabajar en granjas ni depositar (`can_work: false`): esas órdenes se rechazan con un
motivo y el HUD no las ofrece. Hoy solo el centro urbano produce, y solo aldeanos.

## Selección y órdenes

- Clic para seleccionar una unidad, arrastre para varias; clic en vacío para deseleccionar.
- Clic derecho en un punto: mover. En un recurso: recolectar. En una obra: construir. En una granja: cultivar.
- Al dar una orden de mover se ve la ruta prevista y los turnos estimados.
- Las órdenes son persistentes: siguen turno tras turno hasta completarse o cambiarse.
- **Exploración automática** (solo explorador, `can_explore` en `data/units.json`, orden `explore`): cada turno,
  antes de moverse, elige el punto al que llega dentro de su movimiento (8 casillas de ruta) desde el que su
  visión descubre más casillas nunca vistas (`explored == 0`); a igualdad, el más cercano y luego el de menor
  índice. Si a su alcance no hay nada nuevo, avanza hacia la casilla nunca vista más cercana por ruta. Las
  casillas inalcanzables (agua, cercadas) no cuentan. Cuando no queda nada alcanzable por descubrir, vuelve al
  centro urbano y la orden termina al llegar. Cualquier otra orden la cancela. Se guarda con la partida. Lógica
  en `ScoutExplorer` (`src/sim/scout_explorer.gd`), sin azar. Es codiciosa: mejor de cada turno, no recorrido óptimo.
- Durante la resolución del turno las órdenes se ignoran sin mensaje (cursor de espera).

## Movimiento libre

- Posición continua, no ligada al centro de una casilla. La unidad va en línea recta o por la ruta más corta,
  sin limitarse a 8 direcciones. El movimiento por turno se mide como distancia real recorrida.
- Rutas sobre una rejilla de navegación fina y determinista (`nav_subdivision` 2 subdivisiones por casilla).
- Las unidades son círculos que no se solapan entre sí ni con obstáculos. Un edificio bloquea solo lo que ocupa:
  su huella se encoge `obstacle_inset` (0,25) por cada lado, así que **siempre se puede pasar entre dos
  edificios**, aunque estén en casillas contiguas. Las granjas son transitables.
- Al llegar, la unidad se queda en el punto pedido; si está ocupado o no es alcanzable, en el punto libre
  alcanzable más cercano. Si varias van al mismo sitio, la primera se queda en el punto y las demás pegadas a ella
  (desempate: id menor). Un grupo con destino común acaba quieto sin solaparse en un número finito de turnos.
- Una unidad actúa (recolecta, deposita, construye, cultiva) cuando está a distancia `reach` del objetivo.
- El sprite se mueve sin saltos; en el modo normal no se ve ninguna cuadrícula.
- Las unidades de la IA (cuando exista) usan las mismas reglas.

## Criterios de aceptación

- Dada una unidad y un punto que no es el centro de una casilla ni está en las 8 direcciones, cuando se resuelven
  los turnos necesarios, entonces llega exactamente a ese punto recorriendo como mucho su movimiento por turno.
- Dados dos edificios en casillas contiguas, entonces una unidad puede pasar entre ellos sin atravesarlos.
- Dadas varias unidades con el mismo destino, entonces acaban quietas, sin solaparse, en turnos finitos.
- Dada una orden de recolectar al explorador, entonces se rechaza con un motivo y el estado no cambia.

## Decisiones

- Movimiento libre en vez de casillas (issue #165): más parecido a un RTS clásico; constitución enmendada.
- Las unidades siempre pueden pasar entre edificios (decisión de Noe, #165).
