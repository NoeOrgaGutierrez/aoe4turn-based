# Unidades, selección, movimiento y órdenes

El jugador controla grupos de cuatro aldeanos (recogen, construyen, cultivan) y exploradores (rápidos, ven lejos, no trabajan).
Las órdenes se dan durante el turno: la unidad anda al recibirlas y el resto se resuelve al terminarlo (ver `turnos.md`).

## Unidades (`data/units.json`)

| Unidad | Movimiento/turno | Visión | Carga | Recolecta | Coste | Turnos | Vida/ataque |
|---|---|---|---|---|---|---|---|
| Aldeanos (`villager`) | 4,0 | 4 | 10 | 6 de comida y 5 de lo demás por turno | 50 comida | 4 el grupo | 12 / 3 |
| Explorador (`scout`) | 8,0 | 8 | 0 | no | 80 comida | 3 | 16 / 0 |
| Lancero (`spearman`, #220) | 4,0 | 5 | 0 | no | 60 comida + 20 madera | 3 | 25 / 8 |
| Arquero (`archer`, #221, partes 1-3: datos, producción, arte propio y disparo a distancia con `range` 4) | 4,0 | 6 | 0 | no | 30 comida + 40 madera | 3 | 15 / 5, alcance 4 |
| Jinete (`horseman`, #221, partes 4-6: datos, producción, arte propio, golpe y caída, bonus ×1,5 contra arqueros) | 7,0 | 6 | 0 | no | 80 comida + 60 oro | 4 | 39 / 9 |
| Comerciante (`trader`) | 7,0 | 4 | 200 | no | 60 comida + 60 madera | 3 | 24 / 0; va solo, ver `comercio.md` |

El coste, la vida, el ataque y la carga de tropas y aldeanos en la tabla son **por figura**; ver "Escuadras".

## Escuadras

Pedido de Noe (29 dic 2026), al estilo de Rise of Nations: se recluta un grupo y funciona como una sola unidad.

- `squad` en `data/units.json` dice cuántas figuras tiene: **4** la infantería, los lanceros y los tiradores; **2** la caballería. Los
  tanques, cazas, cañones y héroes (el kan) van de uno en uno. Los **aldeanos** van también de cuatro en
  cuatro (Noe, 30 dic 2026; ver `economia.md`). Exploradores y comerciantes van de uno en uno.
- Una escuadra es **una** `Unit`: se selecciona, se mueve, recibe órdenes y se cura entera. Se llama en plural («Lanceros»).
- **Vida común**: `hp` y `max_hp` son la suma de las figuras. Quedan en pie `ceil(hp × figuras / max_hp)` (`Unit.figures`); al bajar la vida
  van cayendo y la escuadra pega menos, y al curarse vuelven.
- **Precio**: cuesta como sus figuras juntas (`GameData.unit_cost`).
- **Población**: una escuadra cuenta **1**, igual que un grupo de aldeanos (`Population.current`): una casilla, una unidad, una plaza. El
  tope de la partida es 100 (`population_cap`).
- **Una unidad por casilla**, sea tropa, grupo de aldeanos, explorador o comerciante (Noe, 30 dic 2026: «1 unidad 1 casilla»).
- **Tiempo**: cada figura de más añade un tercio del tiempo de una (`squad_extra_turns`): cuatro lanceros tardan 6 turnos (uno solo, 3) y dos
  jinetes, 5 (uno solo, 4); cuatro aldeanos, 4.
- **Principio de la partida**: se empieza con una escuadra de garroteros, y el centro urbano da 10 de población: los 4 del principio (dos
  grupos de aldeanos, explorador y garroteros) y seis más antes de la primera casa.
- La **producción doble** de los mongoles hace dos escuadras y cuesta la piedra de todas sus figuras. La **escuela militar** otomana entrega una
  escuadra entera, pero cada `every` turnos **por figura** (32 la infantería, 16 la caballería): al mismo ritmo que antes.
- Las estadísticas de la partida (tropas hechas, bajas) y los visires cuentan figuras.
- Las partidas guardadas de antes (versión 8 o menos) se convierten al cargar: `Squads.gather` junta las tropas iguales y cercanas, sumando su vida.
  Con las de la versión 9 o menos hace lo mismo con los aldeanos.

Vida, ataque, daño y muerte: ver `combate.md`. Arqueros y jinetes (#221): son soldados como el lancero
(`military`, no trabajan, atacan solos inactivos); el arquero dispara a distancia (`range` 4) y el jinete es rápido
(7 casillas por turno, caro en comida y oro). El triángulo lancero > jinete > arquero > lancero y el ataque a
distancia están en `combate.md`. En un grupo mixto con orden `attack` cada unidad se coloca a su alcance. El panel de selección muestra ataque,
vida y alcance (`ataque 5 · alcance 4`; hecho en la parte 2 de #221, para toda unidad militar).
Arte del jinete (parte 5, `art/codigo/unidades/horseman.gd`): caballo pardo de crines y cola oscuras con manta del color del
jugador bajo la silla; jinete con casco de hierro, casaca del color del jugador sobre cuero, capa corta y lanza corta. Mide
un poco más que el aldeano de alto (escala 1,1) y casi el doble de largo. Hojas quieto (cola y respiración) y andando (paso en diagonal)
(`unit/horseman_idle`/`_walk`), retrato e iconos de perfil (`ui/portrait_horseman`, `icon/horseman`, `ui/horseman`). Parte 6: hoja de golpe
(`unit/horseman_attack`, 4 fotogramas: alza la lanza, la baja al frente, embiste con el caballo encabritado y recoge; no se repite) y de
caída (`unit/horseman_die`, 5 fotogramas: vuelca de costado con el jinete, hacia el lado que mira al jugador, y la lanza queda en el suelo).
Triángulo (parte 6): `class` en `data/units.json` (`spear` lancero, `archer`, `cavalry`; el resto `infantry`) y `bonus` (lancero ×1,5 contra
`cavalry`, arquero contra `spear`, jinete contra `archer`). Ver `combate.md`.
Arte del arquero (parte 2): capucha verde, jubón corto del color del jugador sobre cuero, calzas pardas, carcaj a la espalda
y arco largo en la mano; hojas quieto y andando (`unit/archer_idle`/`_walk`), disparo (`unit/archer_attack`, 4 fotogramas: tensa con la flecha
puesta, tira a fondo, suelta y recoge; no se repite) y caída hacia atrás con el arco soltado en el suelo (`unit/archer_die`, 5 fotogramas; parte 3), retrato e iconos (`ui/portrait_archer`, `icon/archer`, `ui/archer`). El lancero es un soldado (`military: true`): no
recolectan ni construyen (`can_work: false`) y atacan solos si están inactivos. El lancero se produce en el cuartel (cola y punto de reunión como el centro urbano). Arte (parte 3): casco de hierro
con cresta, sobreveste del color del jugador sobre cuero, calzas pardas y lanza de asta de madera con punta de hierro;
tiene hojas de quieto, andando, golpe y muerte (`unit/spearman_idle`/`_walk`/`_attack`/`_die`).

Se mueven por casillas (ver "Movimiento por casillas"). El explorador no puede
recolectar, construir, trabajar en granjas ni depositar (`can_work: false`): esas órdenes se rechazan con un
motivo y el HUD no las ofrece. Se empieza con uno y se crean más en el centro urbano desde la primera edad,
sin límite propio (ocupan población). Produce el centro urbano (aldeanos y exploradores) y, con #220, el cuartel (lanceros).

## En reposo

Pedido de Noe (30 dic 2026): que las tropas paradas no parezcan estatuas, sobre todo el caza, que se quedaba clavado en el aire.
Es solo dibujo: no cambia ninguna regla ni la casilla de nadie.

- **El caza no se para**: da vueltas sobre su casilla (una cada 4,5 s, a 0,8 casillas del centro), inclinado hacia dentro y con la sombra debajo.
  Al recibir una orden sale de la vuelta girando hacia donde va, y al llegar la abre poco a poco desde el centro. Su aro de selección no
  sale de la casilla; se selecciona pulsando en la casilla o en el propio avión. Se dibuja por encima de árboles y edificios.
- **Los demás** respiran y de vez en cuando hacen un gesto a cada lado, cada unidad y cada figura a su aire: a pie miran y cambian el peso
  de pierna; los caballos bajan la cabeza, rascan el suelo y sacuden la cola; los sirvientes de cañones y catapultas otean con la mano en la
  frente; el tanque gira la torreta, el lanzacohetes mueve los tubos, el todoterreno y el camión tiemblan con el motor en marcha.
- El reposo sigue mientras se anima el turno para quien no hace nada.
- Código: `src/ui/unit_rest.gd`; orden de las poses, `rest_sequence` en `data/visual_states.json`; cómo se dibujan, `docs/ART.md`.

## Selección y órdenes

- Clic para seleccionar una unidad, arrastre para varias; clic en vacío para deseleccionar.
- Clic derecho en un punto: mover (manteniéndolo y arrastrando, las tropas quedan mirando hacia allí). En un recurso: recolectar. En una obra: construir. En una granja: cultivar.
  En un **enemigo** visible (#220): atacar (orden `attack`, persistente; ver `combate.md`).
- Antes de dar una orden de mover se ven la ruta prevista, dónde acaba cada turno y cuántos tarda (ver `interfaz.md`).
- Las órdenes son persistentes: siguen turno tras turno hasta completarse o cambiarse.
- **Encolar órdenes con Mayús** (Noe, 29 dic 2026: «encolar ordenes en los turnos a las unidades manteniendo pulsado el shift al
  clickar»; `GameSession.order_next`, `Unit.queue`): con `Mayús` pulsado, el clic derecho no cambia la orden, sino que pone otra detrás. Vale
  para mover, atacar a una tropa o edificio y el botón de exploración automática.
  - La siguiente empieza sola al acabar la anterior. Entre destinos **no se para**: si le queda movimiento ese turno, sigue
    hacia el siguiente. Un ataque encolado empieza el turno después de llegar.
  - Si un objetivo encolado ya ha caído, se salta; si al tocarle el turno se ha ido y no se le alcanza, la tropa pide
    otra orden (`turnos_por_orden.md`, «Órdenes que ya no valen»).
  - Un clic sin `Mayús`, o `Supr`, borra la cola. Explorar y comerciar no acaban: lo que se encola detrás los sustituye.
  - Atacar con `Mayús` manda a todas las tropas elegidas, no solo a las que bastan. Como mucho 12 en cola (`Unit.QUEUE_MAX`).
  - Los aldeanos encolan obras, recursos y granjas (`economia.md`). La máquina decide de nuevo cada turno para cada tropa, así que no le hace falta.
  - Criterio: dada una unidad con movimiento 4 y dos destinos a 2 y a 6 casillas de ruta, cuando acaba el turno, entonces ha andado 4 y
    sigue hacia el segundo. Se guarda con la partida y vale en red. Tests en `tests/test_order_queue.gd`.
- **Exploración automática** (solo explorador, `can_explore` en `data/units.json`, orden `explore`): cada turno,
  antes de moverse, elige el punto al que llega dentro de su movimiento (`move_per_turn` pasos de ruta: 8 casillas de ruta, 8 vecinas, sin cortar esquinas) desde el que su
  visión descubre más casillas nunca vistas (`explored == 0`); a igualdad, el más cercano y luego el de menor
  índice. No elige casillas a tiro de una torre o un centro urbano enemigos que conozca. Si a su alcance no hay nada nuevo, avanza hacia la casilla nunca vista más cercana por ruta. Las
  casillas inalcanzables (agua, cercadas) no cuentan. Cuando no queda nada alcanzable por descubrir, vuelve al
  centro urbano y la orden termina al llegar. Cualquier otra orden la cancela. Se guarda con la partida. Lógica
  en `ScoutExplorer` (`src/sim/scout_explorer.gd`), sin azar. Es codiciosa: mejor de cada turno, no recorrido óptimo.
- **Estado de la exploración** (#205): el botón "Exploración automática" se ve **activado** (fondo resaltado y marco
  dorado) cuando el explorador seleccionado tiene la orden `explore`, y **desactivado** (aspecto normal) si no. Con
  varios exploradores, activado solo si todos la tienen. Cualquier otra orden la cancela y el botón se apaga.
- Durante la resolución del turno las órdenes se ignoran sin mensaje (cursor de espera).

## Ejércitos

- Con dos o más tropas seleccionadas, «Formar ejército» las junta (`Unit.army`, `GameSession.set_army`). Desde entonces
  un clic en una **selecciona a todas** (con `Mayús` se quita o se añade una sola) y con una orden se mueven todas.
- **Van siempre juntas y en formación** (Noe, 30 dic 2026: «que al formar ejército traten de ir siempre juntos, y pone a las unidades de largo
  alcance al final, a los melee al principio»; `ArmyMarch`, números en `army` de `data/game_config.json`):
  - Filas de 5 como mucho: delante las de cuerpo a cuerpo y detrás las que tiran de lejos. La casilla que se pulsa es el centro de la
    primera fila. Miran al soldado enemigo a la vista más cercano, si está a 8 casillas o menos del ejército; si no, hacia donde van.
  - Cada turno avanza la primera fila lo que pueda sin dejar atrás a nadie: ya formadas, las casillas de la más lenta; al principio
    menos, mientras se colocan. No esperan a la que está a más de 3 turnos de marcha: esa las sigue y se une al alcanzarlas.
  - Donde no caben las filas (un paso, casas, un bosque) van en columna, a paso entero y sin separarse. Se vuelven a formar cuando el camino
    se abre (a 4, 8 y 12 pasos caben las filas) o al llegar.
  - En cada destino encolado se paran a formarse.
  - Antes de dar la orden se ve el puesto de cada una: espada delante, arco detrás (`interfaz.md`).
- **Orientarlas** (Noe, 30 dic 2026: «si mantengo el clic derecho y apunto hacia alguna zona, que se me orienten hacia esa zona»;
  `Order.look`): se pulsa en el destino, se arrastra hacia donde tienen que mirar y se suelta. Es una de las 8 direcciones.
  - El ejército se forma hacia ese lado, con las de cuerpo a cuerpo delante, y se queda mirando allí. Durante la marcha mira como siempre.
  - Vale también para girarlo sin irse del sitio (gasta los pasos que haga falta), al encolar con `Mayús` y con el botón «Mover».
  - Lo que dice el jugador manda sobre el enemigo más cercano, también al cerrar filas con «Defenderse», hasta que se dé otra orden de mover.
  - Las tropas sueltas también se quedan mirando hacia allí. No cambia el combate: solo quién queda delante. La máquina no lo necesita: ya se encara al enemigo.
- **Atacar.** Si alguna llega este turno al objetivo, cada una hace lo de siempre (`turnos_por_orden.md`): las de más alcance primero. Si no
  llega ninguna, se acercan en formación y atacan cuando lleguen.
- **«Defenderse»** vale para el ejército entero aunque se elija a una sola. Con un enemigo a la vista a 8 casillas o menos, además
  **cierra filas** mirándolo, con 3 pasos por tropa como mucho, y eso no les quita la defensa. Solo si ninguna ha hecho nada este turno, ninguna
  está pegada a un enemigo y todas llegan a su puesto; si no, se defienden donde están. Que los arqueros disparen no quita la defensa a las de delante.
- **Se apoyan**: si atacan a una, las que se defienden y llegan al atacante le pegan también (`turnos_por_orden.md`, «Apoyo del ejército»).
- La máquina marcha y cierra filas igual (`ia.md`). El caza no entra en las filas. Tests en `tests/test_army_march.gd`.
- **Las escuadras a medias se juntan** (Noe, 30 dic 2026: «si quedan 2 y 2 soldados, que se fueran fusionando, también 1-3»;
  `Squads.merge`, tests en `tests/test_escuadras_juntas.gd`): dentro de un ejército, dos escuadras de la misma tropa que caben en una
  y están a 3 pasos o menos (`merge_steps`) pasan a ser una sola.
  - Cuándo: al empezar el turno de su dueño, y al formar el ejército si aún no han hecho nada este turno. Así nadie anda ni pega dos veces.
  - Se queda la que tiene más soldados, en su casilla. La otra desaparece y deja libres su casilla y su población; no cuenta como baja.
  - Los soldados se suman siempre: 2 y 2 son 4. La vida se suma; si con ella faltara un soldado, se completa la justa para que siga
    en pie, que es menos de la vida de uno.
  - Si no caben (3 y 2) no pasa nada. Quien iba a por la que desaparece va a por la que queda. Sale en las novedades del turno.
- Para sumar tropas se seleccionan junto al ejército y se vuelve a formar; «Deshacer ejército» las suelta. Aldeanos y
  exploradores no entran.
- **Tropas nuevas a un ejército**: con un edificio seleccionado, clic derecho sobre un ejército (`GameSession.set_rally_army`). Las
  tropas que salgan se unen a él y van a donde esté en ese momento. Si el ejército se rehace, siguen yendo a él; si desaparece,
  van a la casilla que se marcó. Los aldeanos no van.
- Un ejército sin órdenes las pide una sola vez, aunque esté repartido (`turnos.md`). Se guarda con la partida y vale en red.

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
- **Capacidad**: **una unidad por casilla** (`Squads.full`), del tipo que sea. Sin colisión entre las propias: se atraviesan casillas ocupadas,
  sin bloquearse ni empujarse. El límite solo cuenta **al terminar el turno**.
- **Fin del turno en casilla llena**: si el movimiento del turno acabaría a medio camino en una casilla sin hueco para
  ella, la unidad **retrocede por su ruta** hasta la última casilla con hueco (puede ser la que ya ocupa) y
  sigue el turno siguiente. Las unidades se resuelven por prioridad rotatoria entre bandos (#243: cada turno va primero otro bando) y, dentro de un bando, por id ascendente, así que ese bando ocupa antes el hueco.
- **Marcha en fila**: una escuadra puede entrar en la casilla que otra suya deja libre ese turno: se resuelve antes la de delante
  (`TurnResolver._front_first`).
- **Destino común**: en un grupo con el mismo destino una acaba en él y las demás alrededor, cada una en la
  casilla con hueco más cercana al destino, por ruta (desempate: menor y, menor x). Una unidad que llega al
  destino y lo encuentra lleno pasa a esa casilla en el mismo turno (esos pasos de más cuentan como llegada) y
  se da por llegada: no reintenta, así que el grupo queda quieto en un número finito de turnos, sin bloqueos.
  Al dar la orden, el reparto se hace igual (la primera al destino, el resto a la casilla con hueco más
  cercana), contando las unidades que no reciben la orden.
- **Alcance para actuar** (recolectar, depositar, construir, cultivar): la unidad debe estar en la casilla del
  objetivo (granja) o en una **adyacente (8 vecinas)** a la huella del objetivo. Recursos y edificios bloquean su
  casilla, así que es siempre una adyacente. `reach` y `radius` desaparecen de `data/units.json`. Si la casilla
  de trabajo está ocupada, busca otra adyacente con hueco; si no hay, espera.
- **Nacer**: una unidad producida aparece en una casilla adyacente al edificio con hueco (la más cercana al punto
  de reunión; sin él, menor y, menor x). Si todas las adyacentes están ocupadas, en la casilla con hueco más cercana
  por ruta a ellas; si no hay ninguna, el encargo espera conservando su progreso.
- **Representación**: el sprite se mueve **suavemente** de casilla en casilla (interpolación entre centros, sin
  saltos bruscos) en el modo normal; la lógica solo conoce casillas. Las figuras de una escuadra o de un grupo de aldeanos se dibujan en
  formación dentro de su casilla, con un solo aro; la que cae deja su cuerpo. En cada casilla se ve **una sola barra de vida**, grande y sin divisiones, con la
  vida sumada de todos los de un bando que están en ella, aldeanos incluidos (`IsoMapView.health_groups`). En una **granja**,
  los cuatro se reparten por sus 3×3 casillas. Los dos **jinetes** van uno al lado del otro
  miren hacia donde miren, cada uno en una de las dos columnas de la formación de cuatro, y giran juntos al cambiar de rumbo,
  con el sprite a escala 1,1. Un clic en la casilla de una escuadra la señala aunque le falten figuras. Sin cuadrícula visible.
- Las unidades de la IA (cuando exista) usan las mismas reglas.
- Visión y niebla: se miden desde el centro de la casilla de la unidad (ver `mapa.md`).
- Exploración automática: su alcance sigue siendo 8 pasos de ruta; se calcula con el nuevo coste de ruta.
- Guardado: la posición de cada unidad es una casilla entera y las rutas son listas de casillas. Los guardados
  del movimiento libre no se cargan.

- El movimiento va **por pasos** y entrar junto a un soldado enemigo **detiene** a la unidad ese turno (zona de control): `turnos.md`.

## Plan del turno siguiente (#205)

- Las órdenes se hacen al darlas (`turnos_por_orden.md`); el plan enseña lo que queda para el turno siguiente.
- **Qué se ve:** al seleccionar una unidad con orden activa se dibuja su **rastro**: la línea hasta la casilla a la
  que llegará el turno siguiente (resaltada, con la casilla final marcada) y, si le queda ruta, el resto atenuado.
  Vale para mover, recolectar (incluida la ida al depósito y la vuelta), construir, cultivar y exploración automática.
- **Cómo se calcula:** `TurnResolver.preview_unit` ejecuta la resolución de esa unidad sobre una copia del estado y
  devuelve las casillas andadas (`turn`) y el resto de la ruta (`rest`). Solo lectura: no se guarda ni cambia el
  estado; es la misma lógica que la resolución, así que coincide con el resultado. Puede variar si otras unidades
  cambian lo que hay al terminar el turno.
- **Obras:** si una unidad seleccionada va a construir una obra que aún no se ha visto (se ha colocado este turno),
  se dibuja la obra en su **fase más temprana, semitransparente**, junto al rastro del aldeano: indica que el turno
  siguiente irá a construirla.
- **Construir sobre unidades:** las unidades de la huella de un edificio se apartan solas (ver `edificios.md`).

- **Plan con pasos (#243, diseño)**: se calcula solo con lo que ve el jugador (enemigos visibles quietos donde se ven) y marca dónde se
  parará por zona de control (ver `turnos.md`).
- **Atacar en el plan** (#220): el rastro de una unidad con `attack` termina junto al objetivo, que se marca (ver `combate.md`).

## Criterios de aceptación

- (#221) Dado un grupo mixto seleccionado, cuando se hace clic derecho en un enemigo visible, entonces todos reciben
  `attack` y en el plan cada uno acaba a su alcance (arqueros a distancia).
- (#221) Dado un arquero o jinete seleccionado, entonces el panel muestra ataque y alcance.
- (#220) Dado un lancero seleccionado, cuando se hace clic derecho en un enemigo visible, entonces recibe la orden
  `attack` y se ve en su plan; un explorador la rechaza con un motivo.

- (#205) Dado un explorador con exploración activa, cuando se selecciona, entonces el botón está activado; sin la
  orden, desactivado; si se le da otra orden, pasa a desactivado.
- (#205) Dada una unidad con una orden, cuando se selecciona, entonces se ve su rastro hasta la casilla del turno
  siguiente, que es donde acaba al terminar el turno; dar la orden no la mueve y el estado no cambia.
- (#205) Dada una unidad que va a construir una obra recién colocada, cuando se selecciona, entonces se ve la obra
  transparente en su primera fase junto al rastro.

- Dada una unidad con orden de mover, cuando se resuelve el turno, entonces avanza casilla a casilla (8
  direcciones), como mucho su movimiento por turno en pasos, y acaba el turno en una casilla; continúa los
  turnos siguientes si no llega.
- Dado un paso diagonal con una o dos casillas laterales bloqueadas, entonces no se corta la esquina y la ruta rodea.
- Dado un edificio, recurso, obra o agua en una casilla, entonces las unidades no pasan por ella y la rodean.
- Dada una casilla con una escuadra, cuando otra quiere acabar en ella, entonces se queda en la más cercana libre.
- Dadas unidades que atraviesan una casilla ocupada (incluso llena) sin acabar en ella, entonces no se bloquean
  ni se empujan.
- Dadas varias unidades con el mismo destino, entonces una acaba en él y el resto en las casillas libres
  más cercanas, quietas, en turnos finitos y sin bloqueos.
- Dado el mismo estado y la misma semilla, entonces el resultado es idéntico; guardar y cargar a mitad de un
  movimiento no cambia el resultado.
- Dadas las acciones (recolectar, depositar, construir, cultivar, exploración automática) y la niebla, entonces
  funcionan con el movimiento por casillas.
- Dada una orden de recolectar al explorador, entonces se rechaza con un motivo y el estado no cambia.

## Decisiones

- **Escuadras** (29 dic 2026): Noe aprobó una escuadra por casilla, la vida común, el reparto de golpes sobrantes y que cañones y héroes vayan
  solos. Descartó una tropa suelta por casilla. Elegido por Claude, a confirmar: el tiempo de entrenamiento y empezar con una escuadra de garroteros.
- **Barra y población** (29 dic 2026): Noe pidió una sola barra por casilla y que cada casilla cuente 1 de población. Elegido por Claude, a
  confirmar: el tope de 100.
- **Aldeanos de cuatro en cuatro** (30 dic 2026): Noe pidió mandarlos a mano, en grupos, con una unidad por casilla siempre. Sustituye a las
  casillas con hasta 4 civiles.

- #205: Noe descartó el movimiento inmediato al dar la orden: todo se resuelve al terminar el turno, y al seleccionar
  una unidad se ve su plan (rastro y, en obras, la obra transparente). Sin cancelar movimiento: rectificar es dar otra orden.

- Movimiento libre (#165) descartado: Noe lo considera un error. Se vuelve a casillas en 8 direcciones (#190) con
  4 unidades por casilla y sin colisión entre unidades; la constitución (Restricciones técnicas) se enmienda.
- Un edificio bloquea su casilla entera: se revierte "siempre se puede pasar entre edificios" (#165).
- Propuestas por defecto de #190 adoptadas (a confirmar por Noe): la diagonal cuesta 1; no se cortan esquinas;
  se atraviesan casillas llenas; tipos mezclados; alcance = casilla del objetivo o adyacente (8 vecinas); destino
  lleno → casilla con hueco más cercana por ruta, desempate por id menor.
