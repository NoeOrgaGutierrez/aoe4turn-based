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
- **Estado de la exploración** (#205): el botón "Exploración automática" se ve **activado** (fondo resaltado y marco
  dorado) cuando el explorador seleccionado tiene la orden `explore`, y **desactivado** (aspecto normal) si no. Con
  varios exploradores, activado solo si todos la tienen. Cualquier otra orden la cancela y el botón se apaga.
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

## Movimiento manual inmediato y cancelable (#205)

**Estado (#205):** la parte 3 (movimiento inmediato en la simulación, casilla de inicio de turno, marca de movida,
guardado y visión desde la casilla de inicio) está hecha; faltan cancelar (parte 4) y la línea del turno siguiente (parte 5).
El movimiento inmediato no teletransporta: la unidad ya está en su casilla en la simulación, pero la pantalla la
anima andando casilla a casilla desde donde estaba (con la velocidad de animación elegida; con "saltar", sin animar).
Si una unidad va a depositar antes de recolectar (carga llena o de otro tipo), no se previsualiza ese viaje.

- **Qué cuenta como manual:** la orden de mover dada por el jugador (botón "Mover" o clic derecho en el suelo) y el
  desplazamiento de una orden de recolectar, construir o cultivar dada a mano. **No** cuenta la exploración automática
  ni el viaje solo a depositar: esos se resuelven al terminar el turno, sin previsualizar.
- **Al dar la orden**, la simulación mueve ya a la unidad a la casilla a la que llegará **este turno** (hasta su
  `move_per_turn` en pasos por su ruta, con las reglas de siempre: capacidad de 4 al acabar, retroceso por la ruta,
  reparto del destino lleno). Si el destino queda más lejos, la ruta completa sigue guardada y se dibuja entera; se
  muestra la casilla de este turno, no el destino final. **La niebla NO se actualiza al dar la orden ni al cancelar**: la visión se recalcula solo al terminar el turno (ver "Sin ventaja por la previsualización").
- **Marca de movida:** la unidad guarda su **casilla de inicio de turno** y que ya se movió este turno. Mientras
  está marcada, la resolución no la mueve más ese turno (sí actúa). Un grupo se mueve en orden de id ascendente,
  contando las casillas ya ocupadas, igual que en la resolución.
- **Cancelar movimiento:** una unidad movida vuelve a su casilla de inicio de turno, pierde la marca y la ruta, y
  conserva la orden que tenía antes; puede recibir otra. Un grupo se cancela por id ascendente; si la casilla de
  inicio está llena, vuelve a la más cercana con hueco. Una orden nueva sobre una unidad ya movida equivale a cancelar
  y dar la nueva desde la casilla de inicio.
- **Sin ventaja por la previsualización (#205):** mover o cancelar no revela nada. La visión, la niebla y lo que se
  ve de las unidades enemigas se calculan solo con el estado de **inicio de turno** (donde estaban las unidades antes
  de moverse) y se recalculan al terminar el turno. Así no se puede mandar una unidad, mirar, cancelar y saber qué
  había allí; vale igual contra la IA y contra jugadores futuros. Una unidad movida a una casilla sin explorar o en
  niebla se dibuja solo como **silueta con contorno** (el mismo que se ve tras un edificio), sin revelar el terreno
  de alrededor. La simulación no usa la casilla de llegada provisional para visión ni para decisiones de la IA.
- **Obras visibles desde el primer turno:** la obra se crea al colocar y los constructores, al moverse ya, aparecen
  junto a ella ese mismo turno; al terminar el turno aportan su progreso como siempre.
- **Línea del siguiente turno** (solo lectura, no se guarda): al seleccionar un explorador con exploración
  automática, o un aldeano recolectando (incluida la ida al depósito y la vuelta), se dibuja una línea desde su casilla
  hasta la casilla a la que llegará **el turno siguiente**, calculada con las mismas funciones que la resolución
  (`ScoutExplorer` y el paso de movimiento) sin modificar el estado. Es una guía: puede variar si otras unidades
  cambian lo que hay al terminar el turno. No mueve nada.
- **Construir sobre unidades:** las unidades de la huella de un edificio se apartan solas (ver `edificios.md`).

## Criterios de aceptación

- (#205) Dado un explorador con exploración activa, cuando se selecciona, entonces el botón está activado; sin la
  orden, desactivado; si se le da otra orden, pasa a desactivado.
- (#205) Dada una unidad y una orden manual de mover, cuando termina de darse, entonces está en la casilla de llegada
  de este turno (a lo sumo `move_per_turn` pasos por la ruta), con su ruta completa guardada.
- (#205) Dada una unidad movida, cuando se cancela, entonces vuelve a su casilla de inicio de turno, conserva su orden
  anterior y admite otra.
- (#205) Dado un grupo con el mismo destino, cuando se da la orden, entonces el reparto (4 por casilla) es el mismo
  que daría la resolución.
- (#205) Dado un explorador con autoexploración o un aldeano recolectando, cuando se pide su línea del siguiente
  turno, entonces acaba en la casilla donde estará tras el siguiente turno y el estado no cambia.
- (#205) Dada una unidad movida hacia la niebla, cuando se da la orden o se cancela, entonces la niebla y las unidades
  enemigas visibles no cambian hasta terminar el turno; la unidad se ve como silueta con contorno.
- (#205) Dada una exploración automática o un viaje a depositar, entonces no se mueven al dar la orden.
- (#205) Dada una orden de construir, cuando se da, entonces los aldeanos están junto a la obra ese mismo turno.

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

- #205: "moverse visualmente" = el movimiento **se aplica de verdad** al dar la orden (misma función que la
  resolución) y se puede cancelar; no hay una previsualización aparte que pueda diferir del resultado (a confirmar
  por Noe). La niebla no se resuelve hasta terminar el turno (pedido de Noe: sin ventaja al mover y cancelar). Un movimiento largo muestra la casilla de este turno con la ruta completa dibujada.

- Movimiento libre (#165) descartado: Noe lo considera un error. Se vuelve a casillas en 8 direcciones (#190) con
  4 unidades por casilla y sin colisión entre unidades; la constitución (Restricciones técnicas) se enmienda.
- Un edificio bloquea su casilla entera: se revierte "siempre se puede pasar entre edificios" (#165).
- Propuestas por defecto de #190 adoptadas (a confirmar por Noe): la diagonal cuesta 1; no se cortan esquinas;
  se atraviesan casillas llenas; tipos mezclados; alcance = casilla del objetivo o adyacente (8 vecinas); destino
  lleno → casilla con hueco más cercana por ruta, desempate por id menor.
