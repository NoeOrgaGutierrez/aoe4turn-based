# Unidades, selección, movimiento y órdenes

El jugador controla aldeanos (recogen, construyen, cultivan) y un explorador (rápido, ve lejos, no trabaja).
Las órdenes se dan durante el turno y se ejecutan al terminarlo.

## Unidades (`data/units.json`)

| Unidad | Movimiento/turno | Visión | Carga | Recolecta | Coste | Turnos |
|---|---|---|---|---|---|---|
| Aldeano (`villager`) | 4,0 | 4 | 10 | 5 por turno de cada tipo | 50 comida | 2 |
| Explorador (`scout`) | 8,0 | 8 | 0 | no | 80 comida | 3 |

Se mueven por casillas (ver "Movimiento por casillas"). El explorador no puede
recolectar, construir, trabajar en granjas ni depositar (`can_work: false`): esas órdenes se rechazan con un
motivo y el HUD no las ofrece. Hoy solo el centro urbano produce, y solo aldeanos.

## Selección y órdenes

- Clic para seleccionar una unidad, arrastre para varias; clic en vacío para deseleccionar.
- Clic derecho en un punto: mover. En un recurso: recolectar. En una obra: construir. En una granja: cultivar.
- Al dar una orden de mover se ve la ruta prevista y los turnos estimados.
- Las órdenes son persistentes: siguen turno tras turno hasta completarse o cambiarse.
- **Exploración automática** (solo explorador, `can_explore` en `data/units.json`, orden `explore`): cada turno,
  antes de moverse, elige el punto al que llega dentro de su movimiento (`move_per_turn` pasos de ruta: 8 casillas de ruta, 8 vecinas, sin cortar esquinas) desde el que su
  visión descubre más casillas nunca vistas (`explored == 0`); a igualdad, el más cercano y luego el de menor
  índice. Si a su alcance no hay nada nuevo, avanza hacia la casilla nunca vista más cercana por ruta. Las
  casillas inalcanzables (agua, cercadas) no cuentan. Cuando no queda nada alcanzable por descubrir, vuelve al
  centro urbano y la orden termina al llegar. Cualquier otra orden la cancela. Se guarda con la partida. Lógica
  en `ScoutExplorer` (`src/sim/scout_explorer.gd`), sin azar. Es codiciosa: mejor de cada turno, no recorrido óptimo.
- Durante la resolución del turno las órdenes se ignoran sin mensaje (cursor de espera).

## Movimiento por casillas

(Vuelve el movimiento por casillas, revirtiendo el movimiento libre de #165; issue #190.)

**Estado de la implementación** (#190, por partes): la parte 1 (casillas enteras, 8 direcciones, A* sin esquinas
cortadas, pasos por turno, sprite suave, guardado versión 3) y la parte 2 (capacidad de 4 por casilla, sin
colisión, reparto del destino lleno y dibujo de hasta 4 unidades) están hechas. La parte 3 deja cerradas las
acciones (recolectar, depositar, construir, cultivar) con alcance por casilla adyacente y el nacimiento en la
casilla con hueco más próxima (con tests en `tests/test_action_tiles.gd`). La parte 4 cierra la exploración
automática (alcance en pasos de ruta, varios exploradores por casilla), la niebla (la visión parte de la casilla de
cada unidad; apilar unidades no cambia lo visto) y la limpieza de datos: `radius`, `reach`, `resource_radius`,
`obstacle_inset` y `nav_subdivision` ya no existen en `data/` ni en el código.

Al terminar de construir un edificio con `auto_work`, los constructores pasan solos a cultivar o recolectar (#201;
ver `edificios.md`, Construcción).

- Cada unidad está siempre **en una casilla** (posición entera): acaba el turno en una casilla, nunca entre dos.
  Viaja de casilla en casilla en **8 direcciones** (4 ortogonales y 4 diagonales).
- **Coste de un paso**: ortogonal y diagonal cuestan 1. El movimiento por turno (aldeano 4, explorador 8) son
  pasos de casilla; si no llega, sigue en los turnos siguientes.
- **Esquinas**: un paso diagonal exige que las dos casillas laterales sean transitables (no se cortan esquinas).
- **Bloqueo**: el agua, los edificios y obras (cada casilla de su huella) y los recursos bloquean su casilla
  entera; las unidades rodean por las casillas libres. Las granjas son transitables. Un recurso agotado libera
  su casilla. Desaparecen `resource_radius`, `obstacle_inset` y "siempre se puede pasar entre edificios".
- **Ruta**: la más corta en pasos (8 vecinas, A* determinista); entre rutas igual de cortas gana la de **menos giros**
  (cambios de dirección; si la meta está en línea recta y despejada, va recta). Un giro nunca alarga la ruta: solo
  desempata. Si aún empatan, orden fijo de vecinos. Sin rejilla fina ni `nav_subdivision`.
- **Capacidad**: hasta **4 unidades por casilla** (`tile_capacity` 4 en `data/game_config.json`), de cualquier
  tipo mezclado (aldeanos y exploradores). Sin colisión entre unidades: se atraviesan casillas ocupadas, incluso
  llenas, sin bloquearse ni empujarse. El límite solo cuenta **al terminar el turno**.
- **Fin del turno en casilla llena**: si el movimiento del turno acabaría a medio camino en una casilla con 4
  unidades, la unidad **retrocede por su ruta** hasta la última casilla con hueco (puede ser la que ya ocupa) y
  sigue el turno siguiente. Las unidades se resuelven por id ascendente, así que la de id menor ocupa antes el hueco.
- **Destino común**: un grupo con el mismo destino acaba en él hasta 4 (las de id menor) y el resto en la
  casilla con hueco más cercana al destino, por ruta (desempate: menor y, menor x). Una unidad que llega al
  destino y lo encuentra lleno pasa a esa casilla en el mismo turno (esos pasos de más cuentan como llegada) y
  se da por llegada: no reintenta, así que el grupo queda quieto en un número finito de turnos, sin bloqueos.
  Al dar la orden, el reparto se hace igual (las primeras 4 al destino, el resto a la casilla con hueco más
  cercana), contando las unidades que no reciben la orden.
- **Alcance para actuar** (recolectar, depositar, construir, cultivar): la unidad debe estar en la casilla del
  objetivo (granja) o en una **adyacente (8 vecinas)** a la huella del objetivo. Recursos y edificios bloquean su
  casilla, así que es siempre una adyacente. `reach` y `radius` desaparecen de `data/units.json`. Si la casilla
  de trabajo está llena (4), busca otra adyacente con hueco; si no hay, espera.
- **Nacer**: una unidad producida aparece en una casilla adyacente al edificio con hueco (la más cercana al punto
  de reunión; sin él, menor y, menor x). Si todas las adyacentes están llenas, en la casilla con hueco más cercana
  por ruta a ellas; si no hay ninguna, el encargo espera conservando su progreso.
- **Representación**: el sprite se mueve **suavemente** de casilla en casilla (interpolación entre centros, sin
  saltos bruscos) en el modo normal; la lógica solo conoce casillas. En una casilla con hasta 4 unidades cada una
  se dibuja en su sitio de una cuadrícula de 2×2 dentro de la casilla, rellenada en orden de id (1.ª arriba, 2.ª
  derecha, 3.ª izquierda, 4.ª abajo en pantalla; una unidad sola va centrada; `UnitSlots`). Sin cuadrícula visible.
- Las unidades de la IA (cuando exista) usan las mismas reglas.
- Visión y niebla: se miden desde el centro de la casilla de la unidad (ver `mapa.md`).
- Exploración automática: su alcance sigue siendo 8 pasos de ruta; se calcula con el nuevo coste de ruta.
- Guardado: la posición de cada unidad es una casilla entera y las rutas son listas de casillas. Los guardados
  del movimiento libre no se cargan.

## Criterios de aceptación

- Dada una unidad con orden de mover, cuando se resuelve el turno, entonces avanza casilla a casilla (8
  direcciones), como mucho su movimiento por turno en pasos, y acaba el turno en una casilla; continúa los
  turnos siguientes si no llega.
- Dado un paso diagonal con una o dos casillas laterales bloqueadas, entonces no se corta la esquina y la ruta rodea.
- Dado un edificio, recurso, obra o agua en una casilla, entonces las unidades no pasan por ella y la rodean.
- Dada una casilla con menos de 4 unidades, cuando otra quiere acabar en ella, entonces puede; con 4, se queda
  en la casilla con hueco más cercana.
- Dadas unidades que atraviesan una casilla ocupada (incluso llena) sin acabar en ella, entonces no se bloquean
  ni se empujan.
- Dadas varias unidades con el mismo destino, entonces hasta 4 acaban en él y el resto en las casillas con hueco
  más cercanas, quietas, en turnos finitos y sin bloqueos.
- Dadas hasta 4 unidades en una casilla, entonces se dibujan en 4 posiciones distintas dentro de ella.
- Dado el mismo estado y la misma semilla, entonces el resultado es idéntico; guardar y cargar a mitad de un
  movimiento no cambia el resultado.
- Dadas las acciones (recolectar, depositar, construir, cultivar, exploración automática) y la niebla, entonces
  funcionan con el movimiento por casillas.
- Dada una orden de recolectar al explorador, entonces se rechaza con un motivo y el estado no cambia.

## Decisiones

- Movimiento libre (#165) descartado: Noe lo considera un error. Se vuelve a casillas en 8 direcciones (#190) con
  4 unidades por casilla y sin colisión entre unidades; la constitución (Restricciones técnicas) se enmienda.
- Un edificio bloquea su casilla entera: se revierte "siempre se puede pasar entre edificios" (#165).
- Propuestas por defecto de #190 adoptadas (a confirmar por Noe): la diagonal cuesta 1; no se cortan esquinas;
  se atraviesan casillas llenas; tipos mezclados; alcance = casilla del objetivo o adyacente (8 vecinas); destino
  lleno → casilla con hueco más cercana por ruta, desempate por id menor.
