# Turnos, determinismo y guardado

> **#243:** la resolución por pasos simultáneos y el golpe al primer alcance (**parte 1**), con todas las unidades andando
> en los pasos y la visión del paso anterior para disparar, la animación por pasos (**parte 2**) la zona de control (**parte 3**) y la persecución sin información oculta (**parte 4**) ya están hechos y descritos en "Resolución por pasos (parte 1 de #243)", "Animación por pasos (parte 2 de #243)" y "Reglas del paso". Las posturas, el contraataque (parte 5) y avanzar atacando (parte 6) están en `combate.md`. #243 está
> completo; lo que queda abajo es el diseño original como referencia.

El juego es por turnos: el jugador da órdenes con el tiempo parado y al pulsar "Terminar turno" se resuelven todas.

## Reglas

- Las órdenes se dan durante el turno y nada se mueve hasta terminarlo: se ve la previsión (ver "Silueta en el destino") y todo,
  movimientos, golpes, economía, producción y obras, se resuelve a la vez. Las órdenes que se dan mientras se resuelve se
  ignoran.
- **Ver lo que va a pasar (#205):** al seleccionar una unidad con orden, la pantalla dibuja lo que hará el turno siguiente (ver `unidades.md`,
  "Plan del turno siguiente"). No hay una simulación aparte: la previsualización ejecuta la misma resolución de esa
  unidad sobre una **copia** del estado (`TurnResolver.preview_unit`), así que el resultado es el mostrado, no
  modifica el estado real y no se guarda (constitución II).
- La visión (niebla) se recalcula solo al terminar el turno.
- **Rival con IA (#222, ver `ia.md`)**: al pulsar "Terminar turno", **antes** de resolver, la IA del rival da sus órdenes
  con las mismas funciones que la interfaz y usando solo su propia visión; después se resuelve todo a la vez (las
  unidades de los dos jugadores por id ascendente, sin ventaja para nadie en la fase de ataque). Recursos, población y
  visión son **por jugador** y la resolución calcula la visión de cada uno al final. Las órdenes del rival son
  deterministas (sin `randi()` global: RNG de la partida con su semilla) y no se ven hasta que se resuelven.
- Orden de resolución dentro del turno: ver "Resolución por pasos (parte 1 de #243)" (todas las unidades andan por pasos
  simultáneos; después, las acciones de economía por prioridad rotatoria entre bandos y luego id, que decide también quién
  ocupa los huecos de una casilla llena): recolecta, deposita, construye, cultiva. Después avanzan la producción y las obras, y al final se recalcula la visión.
  Con combate (#220) el orden es: 1) se eliminan las unidades muertas del turno anterior; 2) cada unidad (id
  ascendente) elige objetivo si está inactiva y es militar (ataque automático), se mueve y actúa; 3) **fase de ataque
  simultánea**: se calcula todo el daño con la vida de ese instante y se aplica de golpe; 4) las de vida 0 quedan
  muertas y los edificios con vida 0, en ruinas; 5) producción y obras; 6) visión. Ver `combate.md`. La orden `attack` (parte 4; también contra edificios, #222) se procesa por pasos (ver abajo): la unidad avanza hacia su objetivo y lo marca para la fase de ataque en el paso en que lo tiene a alcance; el plan del turno (#205) la muestra.
  Una unidad que nace en un turno puede recibir órdenes desde el siguiente.
- La resolución es determinista: el mismo estado y la misma semilla dan siempre el mismo resultado. Los desempates
  son fijos (id menor; en casillas, menor y y luego menor x).
- Todo el estado de la partida (mapa, recursos, unidades con su casilla, destino y ruta (lista de casillas), edificios, obras, colas,
  puntos de reunión, granjas, población, vida, bando, objetivos de ataque, niebla y turno; con #222 también las reservas, población y visión de cada jugador, la dificultad y la memoria de la IA) se puede guardar y restaurar exactamente: una partida
  guardada a mitad de camino continúa idéntica.
- La versión 7 conserva la civilización elegida y su edad; la cultura se deriva de ambos datos. Los guardados v6 se
  aceptan y normalizan: `valle→inglaterra`, `norte→rus`, `dunas→mongolia`, `costa→china`, `espana→francia`, `eeuu→inglaterra`; los ids desconocidos usan la
  civilización predeterminada. Se recalculan sus bonos sin perder la proporción de daño de edificios; versiones anteriores
  siguen siendo incompatibles.
- La simulación (`src/sim/`) no depende de escenas ni de la interfaz (constitución II); la pantalla solo lee el
  estado y envía órdenes.

## Criterios de aceptación

- (#220) Dados dos unidades que se pueden matar, cuando se resuelve el turno, entonces el resultado no depende del
  orden de id y el combate es idéntico con la misma semilla, también tras guardar y cargar a mitad.
- El turno completo con 100 unidades, incluido el pronóstico de recursos del HUD, tarda menos de un segundo en la
  prueba headless de rendimiento (`tests/test_performance.gd`).

- (#205) Dada una unidad con una orden, cuando se pide su plan del turno siguiente, entonces el estado no cambia y,
  al terminar el turno, la unidad acaba en la última casilla del plan.

- Dados dos estados iguales con la misma semilla, cuando se resuelven N turnos, entonces son idénticos.
- Dada una partida guardada a mitad de un movimiento, cuando se carga y se resuelve el turno, entonces el
  resultado es el mismo que sin guardar.

- (#222) Dado el fin de turno del jugador, cuando hay un rival, entonces la IA da sus órdenes antes de resolver y todo
  se resuelve a la vez; con la misma semilla y las mismas órdenes del jugador el resultado es idéntico, también tras
  guardar y cargar a mitad (incluida la memoria de la IA).
- (#222) Dados dos jugadores, cuando se resuelve el turno, entonces el resultado no depende de quién tiene el id menor
  en la fase de ataque y la visión de cada uno se calcula con sus propias unidades.

## Equipos

(Noe, 27 dic 2026: «indicar el equipo, que puedas ponerlo por números desde el 1 al 8».)

- Cada jugador, persona o máquina, lleva un número de equipo del 1 al 8. **Mismo número = aliados.** De serie cada uno tiene el suyo, así
  que sin tocar nada es todos contra todos. No se puede empezar con todos en el mismo equipo.
- Los aliados **no se atacan** (ni con órdenes, ni solos, ni las torres, ni de rebote), no se frenan con la zona de control, se **abren
  las puertas**, **comparten lo que ven** (también para disparar) y **ganan juntos**. Conocen la base del otro desde el turno 1.
- Se pueden mandar recursos con el Mercado (`comercio.md`). No comparten población, depósitos, ejércitos ni auras o curas: cada uno lleva lo suyo.
- La IA solo busca y ataca a los de otros equipos. Acude a defender a su aliado si ve el ataque y puede ganarlo.
- **Cómo está hecho**: `GameState.teams` (bando → número; vacío = todos contra todos, se guarda con la partida) y `allied(a, b)`, que es lo
  que se pregunta para saber si algo es enemigo. Tests en `tests/test_teams.gd`.

## Victoria, derrota y resumen (#223)

- **Eliminado** = sin centro urbano en pie (ni los arruinados ni las obras cuentan) y sin aldeanos vivos, aunque queden soldados.
  Se comprueba al final de `TurnResolver.resolve` (tras producción, obras y visión), solo si todos los bandos
  tienen o tuvieron un centro urbano. Gana el último **equipo** en pie (`state.winner` = el primero de los suyos que queda,
  y ganan con él todos sus aliados, también los que ya habían caído: `winner_for`); si caen a la vez los que quedaban, `"draw"` (empate, cuenta como derrota). Evento `game_over`.
- **Capital** (`src/sim/capital.gd`): es el primer centro urbano de cada uno y no cambia. Si cae, su dueño tiene `capital_turns` (10,
  según el ritmo) turnos para tenerla otra vez en pie; si no, queda **eliminado** aunque le queden otros centros, aldeanos o tropas. Los
  demás centros no abren cuenta. No se puede eliminar ni quitar sus ruinas, solo repararla: va de golpe la cuadrilla que la acaba en la
  mitad del plazo. Los turnos que quedan se ven en la lista de jugadores (la de todos) y en un aviso (la propia). Eventos `capital_lost` y
  `capital_recovered`. Elegido por Noe (29 dic 2026): antes el que ya había perdido aguantaba decenas de turnos escondiendo aldeanos.
- Con más de dos, quien cae queda fuera (`state.eliminated`, evento `eliminated` y aviso): sus tropas desaparecen, sus edificios
  quedan en ruinas y los demás siguen. Si ya no queda **ninguna persona**, la partida acaba y gana, de los equipos sin
  personas, el que más unidades y edificios tiene: rendirse con una máquina aliada en pie es Derrota. Una partida de un solo jugador no acaba nunca.
- Con ganador, la partida queda congelada: `resolve` no cambia nada, `end_turn` se ignora y no se aceptan órdenes
  (`GameSession.is_resolving` se queda activo). La señal `GameSession.game_over(winner)` sale al acabar las
  animaciones del turno (`finish_resolution`), no antes.
- **Rendirse**: `GameSession.surrender()` elimina al jugador al instante, sin resolver (con dos, gana el otro). La IA se rinde sola
  cuando ya no puede ganar (`ia.md`). La pantalla final dice si fue eso o la capital.
- **Estadísticas** (`state.stats`, por jugador): `gathered` por tipo, `produced`, `lost`, `killed`. Se cuentan desde los
  eventos del turno (`gathered`, `spawned`, `killed`) y empiezan en 0 (las unidades iniciales no son «producidas»).
  Turnos jugados = `turn - 1`. Se guardan con la partida (`SAVE_VERSION` 7; v6 migra las civilizaciones de #273).
- **Cuánto dura** (16 partidas entre máquinas en normal, Continental de 72, 29 dic 2026, `tools/audit.gd`): 11 acaban antes del turno 204 y
  6 antes del 150; antes, 26 de 504 llegaban a acabar en el 200. Con la capital caída la partida acaba en unos 4 turnos.
- Tests en `tests/test_victory.gd` y `tests/test_capital.gd`.

## Resolución por pasos (parte 1 de #243, hecha)

Implementada en `TurnResolver._move_phase`. Lo que ya vale (el resto del diseño de abajo sigue pendiente):

1. Se quitan los muertos. Cada unidad con **orden `attack`** o **ataque automático** (soldado inactivo) es un *perseguidor*.
2. **Paso 0**: el perseguidor que ya tiene a su objetivo a alcance **apunta su golpe** y no se mueve (huir de un enemigo
   pegado cuesta el golpe).
3. Las demás unidades (mover, recolectar, cultivar, construir, explorar, volver a casa; aldeanos incluidos) **planean** su
   recorrido del turno sobre una copia del estado (`_plan_walks`, no cambia nada), por prioridad rotatoria.
4. **Pasos 1 a N** (N = el mayor movimiento de las que andan): **todas** avanzan **una casilla a la vez** decidiendo con las
   posiciones del final del paso anterior (el resultado no depende de los ids): las de economía, por su recorrido; los
   perseguidores, hacia su objetivo. Recalculan la ruta
   hacia donde está su objetivo en ese paso solo si el objetivo se ha movido. Tras cada paso, quien tiene a su objetivo a
   alcance **apunta su golpe y se para**. El golpe se aplica en la fase de golpes aunque el objetivo se aleje después.
   Se acabó «golpea solo si le sobra movimiento»: llegar con 4 de 4 casillas golpea igual.
   **Visión para disparar** (a distancia): en el paso 0, con las posiciones del inicio del turno; en los pasos 1 a N, con las
   del **final del paso anterior** (`_sight_pos`): el arquero que entra a alcance y a la vista en el mismo paso dispara en
   el siguiente. La niebla guardada sigue recalculándose solo al acabar el turno.
4b. **Acciones de economía** (recolectar, depositar, construir, cultivar), **después de los pasos** y antes de los golpes,
   por prioridad (bando rotatorio, luego id): cada unidad repite su turno desde su casilla de inicio con las casillas que ha
   andado en los pasos (si nada la ha parado, su turno entero), así que acaba donde se paró y el **ritmo de recolección no
   cambia** (lo comprueba `test_gathering_rhythm_does_not_change_with_steps` contra el turno de antes). Con la zona de
   control (parte 3), quien se pare antes solo hará lo que le dé tiempo con lo andado. Rendimiento: las rutas de planear se
   reutilizan al actuar (caché de la fase, `_route`).
5. **Casilla llena**: al acabar el turno, el perseguidor que acaba en una casilla sin hueco (una escuadra, o 4 civiles) retrocede por su recorrido hasta la
   última con hueco. La prioridad **rota cada turno entre bandos** (`(turno) mod n` sobre los bandos ordenados por nombre;
   dentro del bando, id menor) y se usa también para el resto de unidades.
6. El evento `moved` conserva su forma (una casilla por paso en `path`); el evento `attacked` lleva en `from` la casilla desde
   la que se apuntó el golpe.
7. **Plan del turno** (`preview_unit`): ejecuta esta misma fase sobre una copia con **solo esa unidad moviéndose** (el resto,
   quieto donde está). **Sin trampas** (parte 4, hecha): en la copia desaparecen las unidades de otros bandos que el bando
   de la unidad no ve (niebla guardada); su objetivo, si está oculto, se pone en la última casilla donde se vio. El círculo
   del objetivo se dibuja ahí. Así el plan nunca revela posiciones de la niebla (puede no coincidir con el resultado).
8. **Zona de control** (parte 3, hecha; reglas en "Reglas del paso"): tras cada paso, quien no ha apuntado golpe y ha
   entrado en la casilla de un soldado enemigo o en una vecina se para (`_zoc_stopped`); las de economía hacen después
   solo lo que les dio tiempo con lo andado. El plan del turno devuelve `zoc_stop` (la casilla) y la pantalla la marca con
   un rombo naranja con una barra. Dos soldados que avanzan uno contra otro a distancia par entran a la vez en la misma
   casilla y se paran ahí (cuenta como zona y como alcance); a distancia impar, frente a frente.

## Animación por pasos (parte 2 de #243, hecha)

Implementada en `TurnAnimator` (`src/ui/turn_animator.gd`), solo presentación (no toca el estado):

- **Cada paso dura lo mismo para todas las unidades** (`step_time`: 0,25 s; si el turno tiene muchos pasos se acorta para
  que pasos + acción quepan en `turn_animation` de `data/visual_states.json`). En el instante `k · step_time` cada unidad
  está en la casilla de su paso `k` (la del evento `moved`, que trae una casilla por paso), igual que en la simulación; la que
  ya ha acabado de andar espera en su última casilla. Antes, todas iban a la misma velocidad en píxeles y una diagonal
  (más corta o más larga en pantalla) las desfasaba de los pasos.
- **El golpe sale en su paso**: el evento `attacked` lleva `step` (0 = paso 0; k = tras el paso k) y el golpe (y la flecha
  del arquero) empieza en `k · step_time` y dura lo mismo que la fase de acción. La unidad mira, y la flecha vuela, hacia la
  casilla en que estaba la víctima en ese paso, aunque luego siga andando (huir de un enemigo pegado se ve: el golpe sale al
  principio y la víctima se va). Sin `step` (eventos antiguos), golpea al acabar de andar.
- La muerte, el trabajo (talar, minar...) y los efectos siguen saliendo al acabar de andar todos, como antes; el daño se
  aplica a la vez en la fase de golpes; la barra de vida baja cuando se ve llegar cada golpe.
- **Quien muere no acaba su paseo** (Noe, 27 dic 2026): da su golpe, si lo da, y cae en la casilla en la que da o recibe el último,
  y ahí sigue su resto hasta el turno siguiente; si ya lo tenían a tiro al empezar, ni se mueve
  (`TurnAnimator.halt_fallen`). Solo cambia lo que se ve: la simulación sigue resolviendo los golpes después de andar.

## Silueta en el destino

- Al dar una orden a una tropa o a un explorador, la unidad se queda en su sitio y su **silueta semitransparente** hace lo
  mandado una y otra vez, como un holograma: anda hasta donde acabará este turno y, si llega a su objetivo, pega o dispara; espera un
  momento y vuelve a empezar (`IsoMapView._loops`). Vale para mover, atacar, explorar y avanzar atacando. Sigue ahí aunque se deje de seleccionar, y
  también con las órdenes de varios turnos. Los aldeanos no la llevan: van solos.
- Sale de `TurnResolver.preview_side`: la misma resolución por pasos, con todas las órdenes del jugador juntas, sobre una copia de lo
  que él sabe. Da también el daño previsto a cada enemigo («−16», «Cae»).
- Hasta terminar el turno se puede **cambiar de idea** sin coste. El mapa se descubre y los tesoros se cogen al resolver, por
  todo el recorrido (`Treasures.claim`).
- La unidad se mueve de verdad **una sola vez**, al resolver, con todos los bandos a la vez y paso a paso: si la unidad se encuentra con
  alguien por el camino, se para ahí aunque la silueta estuviera más lejos.
- Criterio: dada una unidad con movimiento 4 y una orden a 25 casillas, cuando se da, entonces la unidad no se mueve y su silueta
  sale a 4 casillas; con otra orden, la silueta cambia y al resolver vale la última.
- Sustituye (27 dic 2026) a andar en el momento de dar la orden: al cruzarse con el rival, la unidad parecía volver atrás y andar otra vez.
- El bucle (Noe, 27 dic 2026) sustituye a la silueta quieta en el destino: así se ve qué se le ha mandado.

## Tropas sin órdenes

- El turno no termina mientras quede alguien propio sin nada que hacer: tropas y exploradores inactivos, y aldeanos parados (ver abajo).
  El botón de terminar turno se convierte en un aviso naranja («!») y cada pulsación (o `Intro`) selecciona y centra a
  la siguiente, **de una en una** (Noe, 27 dic 2026): la más cercana que no se haya visto, sin repetir hasta verlas todas. Un ejército
  formado cuenta como una y se selecciona entero, esté donde esté. Mientras quede algo, debajo del aviso sale otro
  botón con el icono de terminar turno que lo termina de todas formas, sin preguntar (Noe, 29 dic 2026); `Mayús+Intro` hace lo mismo. Lógica en `PendingOrders` (`src/ui/pending_orders.gd`).
- **Aldeanos bien repartidos** (Noe, 27 dic 2026): tampoco termina, y se atiende después de las tropas, si
  - **no se conoce ningún sitio de un recurso** para aldeanos que lo piden («Sin oro: explora», «Sin comida: haz granjas»;
    `WorkSplit.without_place`). Se arregla en el mismo turno bajando su número;
  - **hay aldeanos sin hacer nada** que se pondrían a trabajar al subir un número (`WorkSplit.idle`). La cámara va a uno.
  Cada pulsación dice qué hacer y destaca los números. No lo impiden los que el jugador no puede arreglar: con un enemigo cerca, yendo
  a ponerse a salvo o, con los números ya bajados, sin ningún sitio seguro. Tampoco que falten aldeanos por nacer.
- Para dejar a una unidad quieta a propósito: **Montar guardia** (`Unit.guard` = `guard`, hasta que reciba otra orden) y
  **Descansar** (`rest`, solo este turno). No cambian lo que hace: un soldado de guardia ataca y contraataca según su
  postura. Se guardan con la partida y van en el registro de órdenes de la red (`set_guard`).

## La cámara enseña el turno

- Tras resolver, `TurnScenes` (`src/ui/turn_scenes.gd`) elige las escenas (hasta 12) entre lo que ve el jugador, la más
  importante primero: avanzar de edad, edificios destruidos, bajas propias, bajas enemigas, enemigos que aparecen, edificios
  terminados que entrenan o defienden y combates. Lo que pasa a 7 casillas o menos, o con las mismas unidades, es una escena.
- `TurnShow` (`src/ui/turn_show.gd`, un `TurnAnimator` con un reloj por escena) hace que cada escena empiece cuando llega la
  cámara: hasta entonces sus unidades esperan. Lo demás se anima a la vez que la primera. La barra de vida baja con cada golpe, no antes.
- **Cada golpe, en su sitio** (Noe, 27 dic 2026): sale con los dos en la casilla en la que estaban al darse. Andan hasta ella, esperan
  a que les toque, se ve el golpe entero y después siguen su camino o caen.
- **Un orden que se entienda** (Noe, 27 dic 2026: «que tengan sentido el orden de los ataques»; `TurnAnimator.blow_groups`): se acaba con
  un enemigo antes de pasar al siguiente. Detrás de cada golpe va la respuesta de quien lo recibe. **Nadie pega después de caer**: quien muere
  da antes lo suyo y cae con el último golpe que recibe; si se matan entre ellos, pegan a la vez. Los arqueros que tiran al mismo en el
  mismo paso disparan juntos. Un choque nuevo empieza por lo que pasó antes y, a igual paso, por los disparos; las torres, al final.
  Solo cambia cómo se cuenta: el daño es el mismo y sigue siendo simultáneo.
- **Con escuadras** (Noe, 29 dic 2026: «que tengan sentido las animaciones»): cada figura mira y se lanza hacia el enemigo al que pega, y las
  flechas salen de quien las tira. Una escuadra no pierde figuras hasta que todas han dado su golpe: si dos se hacen bajas la una a la
  otra, chocan a la vez. Las respuestas salen de los que quedan. Caen los del lado del que viene el golpe y los demás cierran filas. Quien
  espera su turno planta cara a su enemigo, y la barra de vida de quien va a morir se ve hasta que cae.
- **Como en el cine** (Noe, 27 dic 2026: «más cinemáticos»): en los turnos con combate los paneles se apartan y entran dos franjas negras
  (`Hud.set_cinema`); quedan el rótulo, «Saltar» y los golpes. Primero se ve la batalla entera y después la cámara se acerca a cada
  choque (×2,3 como mucho, y solo si hace falta moverse). Quien pega cuerpo a cuerpo se echa encima y quien recibe retrocede. Los golpes
  de un choque van seguidos y hay un respiro al pasar a otro. El golpe que tumba al último en caer va a cámara lenta (solo a velocidad normal), y el
  rótulo no dice las bajas hasta entonces. Al acabar vuelven los paneles y lo último se corre a donde no lo tapan. Mirando una
  partida entre máquinas los paneles y los mandos se quedan.
- **Combates golpe a golpe**: los golpes de un combate se enseñan de uno en uno (cada uno con su respuesta detrás; si son muchos
  van más seguidos) y abajo a la derecha, sobre el minimapa, salen los tres últimos en pequeño y sin recuadro, para no tapar el combate: quién pega a quién, cuánto le quita y cómo queda («Tu lancero 1 →
  arquero rival: −8, le quedan 7»). Verde si pega lo tuyo, rojo si te pegan. El botón «Combates», encima de «Repetir», abre el parte
  del turno con todos los combates (`FightLog`, `FightReport`). El daño sigue siendo simultáneo: solo cambia cómo se cuenta.
- **Enemigos a la vista** (Noe, 27 dic 2026): los que no se veían al empezar el turno y se ven al acabarlo, vengan ellos o los descubra el
  jugador al moverse. Cuando la cámara llega, la niebla de su alrededor ya está abierta. No se anuncia a quien no se verá después.
- **Encuadre** (Noe, 27 dic 2026): en cada escena la cámara va hasta ella y se acerca o se aleja para que quepa todo lo que
  ocurre: quién pega a quién, por dónde andan y los edificios enteros, sin que lo tapen los paneles. Un duelo se ve de cerca (×1,6
  como mucho) y una batalla repartida, de lejos. Al acabar **se queda en el último suceso**, con ese mismo zoom; al saltar, donde esté. Mientras
  enseña el turno, ni las flechas ni el ratón la mueven: se ven todas las escenas. Un turno sin nada destacable se ve como siempre, con la cámara quieta.
- Rótulo arriba con lo que pasa y botón «Saltar» (o `Espacio`; las demás teclas no hacen nada). El botón «Repetir», junto al de terminar
  turno, vuelve a enseñar el último turno. En Opciones se puede quitar («La cámara enseña el turno»).
- Es solo presentación: no cambia el estado ni el resultado.

## Que no se trabe

- Mientras el rival da sus órdenes (o se aplican las de los dos en red), la pantalla no se refresca: lo hace una vez, al resolver.
- Lo que cambiará cada reserva sale de simular el turno, así que se calcula cuando el jugador lleva 0,35 s sin dar órdenes y solo
  con sus aldeanos y edificios (`GameSession.forecast_stock_delta`).
- `Pathfinder` guarda las zonas conectadas y las distancias por lo que se puede pisar, también para las copias del mapa. Con el
  mismo mapa y las mismas órdenes, el resultado es idéntico al de antes.

## Resolución por pasos simultáneos (diseño de #243; resto pendiente, se marca por partes)

**Estado:** ⏳ diseño. Hasta que se haga cada parte, vale lo de arriba ("Orden de resolución dentro del turno"). Al hacerse una
parte, se actualiza arriba y se borra de aquí. Sustituye a "cada unidad se mueve entera, una tras otra por id".

Problemas que arregla: perseguir dependía del id; los ejércitos se atravesaban; huir de un enemigo pegado no costaba nada;
"golpea solo si le sobra movimiento" era poco intuitivo; la persecución usaba la posición real de un objetivo en la niebla (y
el plan la dibujaba); la última plaza de una casilla llena la ganaba siempre el id menor. Sigue siendo **WEGO** (los dos
bandos dan órdenes a la vez; no hay turnos alternos ni bolsa de puntos de acción: movimiento + un ataque por turno).

### Cómo se resuelve un turno

1. Los bandos dan órdenes a la vez (el rival con su IA antes de resolver, como hoy).
2. Se quitan los muertos del turno anterior.
3. **Paso 0.** Cada unidad que ya tiene a su objetivo **a alcance** (con vista, si es a distancia) **apunta su golpe** y no se
   mueve este turno. Las unidades inactivas eligen objetivo según su postura (ver `combate.md`) y, si lo tienen a alcance,
   también apuntan.
4. **Pasos 1 a N** (N = el mayor movimiento por turno de las unidades que se mueven; hoy 8). En cada paso **todas** las
   unidades con movimiento pendiente avanzan **una casilla a la vez**. Quien persigue recalcula su ruta hacia donde está
   (o se vio por última vez) su objetivo en ese paso. Al terminar cada paso, para cada unidad que se ha movido:
   - si ha entrado en una casilla **vecina (8) a un soldado enemigo, o en la misma casilla que uno**, se detiene el resto del turno (**zona de control**);
   - si tiene a su objetivo a alcance, **apunta su golpe** y se detiene.
   **Todas** las unidades con movimiento, aldeanos incluidos, andan dentro de estos pasos (✅ hecho): sufren la zona de
   control y el golpe del paso 0 como cualquiera.
   Una unidad detenida no gasta más movimiento ese turno ni se mueve en los pasos siguientes.
5. **Golpes.** Todo el daño apuntado se aplica a la vez con la vida del inicio de esta fase (dos unidades pueden matarse a la
   vez; una unidad que muere en este turno sí golpea). Un ataque por unidad y turno.
6. **Contraataque.** Segunda ola simultánea: ver `combate.md`.
7. Muertes y ruinas; producción, obras y visión, como hoy.
   Los aldeanos **andan en los pasos** (como el resto); solo sus **acciones de economía** (recolectar, depositar, construir,
   cultivar) se resuelven por prioridad (bando rotatorio, luego id) **después** de los pasos y **antes de los golpes** (✅ hecho),
   con el aldeano en la casilla donde haya acabado (no cambia el reparto ni el ritmo de recursos; un aldeano que muere en el
   turno aún entrega lo que llevaba, como antes). La niebla se abre según andan las unidades propias (ver `mapa.md`).

### Reglas del paso

- **Golpe al primer alcance**: el golpe se apunta en el paso en que el objetivo entra a alcance y **se aplica aunque el
  objetivo se aleje después en ese mismo turno** (si no, huir de un enemigo pegado seguiría siendo gratis). Se acabó
  "golpea solo si le sobra movimiento": llegar con 4 de 4 casillas golpea igual que con 3 de 4.
- **Simultaneidad real**: en cada paso todos deciden con las posiciones del final del paso anterior y se mueven a la vez; el
  resultado no depende de los ids. Dos perseguidores de bandos distintos dan el mismo resultado si se intercambian sus ids.
- **Perseguir**: un perseguidor con más movimiento que su objetivo lo alcanza y golpea en el turno en que entra a alcance,
  aunque gaste todo su movimiento.
- **Zona de control** (✅ hecha, parte 3; `TurnResolver._in_zoc`):
  - la **crean** los soldados (unidades militares con `attack` > 0 y no aldeanas: lancero, arquero, jinete); los
    aldeanos y los exploradores no. Los edificios no (pregunta abierta con las torres, #227);
  - la **sufre** cualquier unidad que **entra** en una casilla vecina **o en la misma casilla** que un soldado enemigo
    (aldeanos y exploradores también; compartir casilla con un soldado enemigo cuenta igual que estar a su lado);
  - empezar el turno dentro de una zona **no impide moverse**: solo parar al **entrar** en una casilla de zona. Salir de la
    zona hacia fuera es posible, pero con el golpe del paso 0 si el enemigo te tiene como objetivo (**huir cuesta**); salir
    a otra casilla vecina al enemigo te para tras ese paso;
  - las unidades propias se atraviesan (una escuadra o 4 civiles por casilla al acabar, sin bloquear); la zona **para**, no **bloquea**: no se
    amplía la constitución (sigue sin colisión entre unidades);
  - la unidad detenida conserva su orden y su ruta y sigue el turno siguiente.
- **Casilla llena y empates** (una escuadra y 4 civiles por casilla): se comprueba al final del turno como hoy (retrocede por su ruta hasta
  la última casilla con hueco). El orden de quien se queda con el hueco **rota cada turno entre todos los
  bandos** (jugador, rival y neutral): el bando que va primero es `(turno + k) mod n`, con los bandos ordenados por número
  y n = bandos con unidades; los demás siguen en ese orden circular; dentro de un bando, id menor. Mismo estado y semilla → mismo resultado
  (el número de turno forma parte del estado, ya guardado).
- **Visión para atacar a distancia** (✅ hecho, ver arriba): en el **paso 0** cuenta la visión de cada bando al **empezar el turno** (la ya
  calculada). En los **pasos 1 a N** cuenta la visión del bando calculada con las posiciones del **final del paso anterior**
  (todos deciden con lo mismo, sin depender de ids). Un compañero que ve al objetivo basta. Solo se recalcula para los
  bandos que tienen unidades a distancia con objetivo; la niebla guardada sigue recalculándose solo al acabar el turno.
- **Rendimiento**: solo se recalcula ruta en un paso a quien persigue a una unidad que se ha movido (ver `rendimiento.md`).
- **Guardado** (sube la versión; los guardados antiguos se cargan con valores por defecto): última casilla vista del
  objetivo, postura y destino de "avanzar atacando" (ver `combate.md`).

### Plan del turno (#205) con pasos

- Se calcula **solo con lo que ve el jugador**: las unidades enemigas visibles se suponen **quietas donde se ven** y las
  ocultas no existen para el plan. Nunca revela posiciones de la niebla (en multijugador sería trampa, #230).
- Usa la misma resolución por pasos sobre una copia (`TurnResolver.preview_unit`), así que **muestra dónde se parará por zona
  de control** (marcador distinto del de fin de ruta). Puede no coincidir con el resultado real si el enemigo se mueve:
  es un plan, no una promesa.

### Animación

- ✅ Hecha (parte 2, ver arriba). Que dos que se juntan se paren frente a frente llega con la zona de control (parte 3).

### Criterios de aceptación (#243)

- Dadas dos unidades de bandos distintos que se persiguen, cuando se resuelve el turno, entonces el resultado es el mismo
  si se intercambian sus ids.
- Dado un perseguidor más rápido que su objetivo, cuando este huye, entonces lo alcanza y le golpea en el turno en que
  entra en alcance, aunque gaste todo su movimiento.
- Dada una unidad que empieza el turno junto a un enemigo que la tiene como objetivo, cuando se aleja, entonces recibe el
  golpe (paso 0).
- Dada una unidad que se mueve, cuando entra en una casilla vecina a un soldado enemigo, entonces se detiene ese turno;
  las propias se atraviesan y los aldeanos y exploradores enemigos no crean zona.
- Dados dos grupos que avanzan uno contra otro, cuando se cruzan, entonces se paran al contactar y no acaban uno
  detrás del otro.
- Dada una casilla con una sola plaza para dos unidades de bandos distintos, entonces la plaza depende del número de
  turno y no del id; con tres bandos (jugador, rival y neutral) la prioridad rota entre los tres.
- Dado un aldeano que anda, cuando pasa junto a un soldado enemigo, entonces se para por zona de control y sus acciones de
  economía se resuelven después, por id, desde donde se ha parado.
- Dada una unidad que entra en la casilla de un soldado enemigo, entonces se detiene igual que si entrara a su lado.
- Dado un arquero que apunta a una unidad que solo ve en un paso intermedio, entonces dispara según la visión del paso
  anterior, no la del final del turno.
- Dado el plan del turno, entonces no usa ni revela unidades que el jugador no ve, y marca dónde se para por zona de control.
- La animación coincide con la simulación paso a paso.
- Mismo estado y semilla dan el mismo resultado, también tras guardar y cargar a mitad; los tests de determinismo
  existentes siguen pasando o se adaptan.

## Guardar y cargar desde el juego (#225)

- `SaveManager` (`src/save_manager.gd`, sin interfaz) guarda cada ranura como JSON en `user://saves/slotN.json` (en la web
  `user://` persiste en el navegador). El archivo es un envoltorio `{name, time (unix), turn, state}` donde `state` es
  `GameState.to_dict()`. Ranuras: 1 a 5 manuales y 0 = autoguardado.
- **Autoguardado**: en cada `GameSession.turn_started` (el estado ya resuelto, nunca a mitad de resolución), en la ranura 0;
  no pisa las manuales. No se autoguarda con la partida acabada.
- **Cargar**: `GameSession.load_game(state)` sustituye el estado y sigue idéntico (mismo turno, órdenes, niebla y semilla).
  Con ganador, la partida queda congelada.
- **Continuar** = la ranura legible más reciente (autoguardado incluido; con la misma fecha gana el número mayor).
- **Incompatibles**: JSON roto, sin los campos básicos o con `version` distinta de `SAVE_VERSION` dan `status: "incompatible"`
  y `load_slot` devuelve `{ok: false, reason}` sin lanzar errores; la interfaz avisa y el juego sigue.
- Las opciones (volumen, velocidad de animación) están en `user://opciones.cfg`, fuera de las partidas.
- Criterio: guardar, cargar y seguir jugando da el mismo resultado que sin guardar (`test_continue_same_result`).

## Multijugador en red (#230, hecho)

Detalle en `multijugador.md`. Lo que cambia en los turnos:

- Con dos humanos no hay IA (`rival_ai_enabled = false`): las órdenes del `rival` llegan por la red. La simulación no cambia.
- La sesión apunta cada orden aceptada en el **registro del turno** (`OrderLog`). Al resolver, se vuelve al estado del
  **inicio del turno** y se aplican el registro de `player` y luego el de `rival`, en los dos navegadores igual; después
  `TurnResolver.resolve` como siempre.
- **Suma de control** por turno: SHA-256 del JSON de `GameState.to_dict()` con las claves ordenadas, al empezar cada turno.
  Dos sumas distintas = desincronización (se avisa, no se sigue).
- Guardar/Cargar de ranuras no se usan en red; la partida se reconstruye desde el servidor (semilla + órdenes de cada
  turno) o desde la copia local por sala.
- Criterio: dados dos clientes con el mismo estado y los mismos registros, cuando resuelven N turnos, entonces sus sumas
  de control son iguales en cada turno, sea cual sea el orden en que llegaron los registros.
