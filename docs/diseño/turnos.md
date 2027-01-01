# Turnos, determinismo y guardado

Este archivo dice cómo se resuelve lo que hace cada unidad. Quién mueve y cuándo (las tropas por bandos, la base de todos a la vez al
cerrar la ronda) está en `turnos_por_orden.md`.

## Reglas

- Las tropas y los aldeanos andan, y las tropas pegan, en cuanto se les manda. Al terminar el turno juegan los demás bandos y se cierra
  la ronda: economía, producción y obras de todos. Las órdenes que se dan mientras se resuelve se ignoran.
- **Ver lo que va a pasar (#205):** al seleccionar una unidad con orden, la pantalla dibuja lo que hará el turno siguiente (ver `unidades.md`,
  "Plan del turno siguiente"). No hay una simulación aparte: la previsualización ejecuta la misma resolución de esa
  unidad sobre una **copia** del estado (`TurnResolver.preview_unit`), así que el resultado es el mostrado, no
  modifica el estado real y no se guarda (constitución II).
- La visión (niebla) se recalcula cada vez que se mueve o pega alguien.
- **Rival con IA (#222, ver `ia.md`)**: da sus órdenes al llegar el turno de su bando, con las mismas funciones que la interfaz y usando
  solo su propia visión, y se hacen seguidas. Recursos, población y visión son **por jugador**. Sus órdenes son deterministas (RNG de la
  partida con su semilla).
- **Cierre de la ronda** (`TurnResolver.resolve`), en este orden: se quitan los muertos; los aldeanos y comerciantes de todos andan por pasos lo que
  les quede y recolectan, depositan, construyen y cultivan, por prioridad rotatoria entre bandos y luego id; producción y obras; visión; y
  todas las tropas recuperan su movimiento y su golpe.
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

- El turno completo con 100 unidades, incluido el pronóstico de recursos del HUD, tarda menos de un segundo en la
  prueba headless de rendimiento (`tests/test_performance.gd`).

- (#205) Dada una unidad con una orden, cuando se pide su plan del turno siguiente, entonces el estado no cambia y,
  al terminar el turno, la unidad acaba en la última casilla del plan.

- Dados dos estados iguales con la misma semilla, cuando se resuelven N turnos, entonces son idénticos.
- Dada una partida guardada a mitad de un movimiento, cuando se carga y se resuelve el turno, entonces el
  resultado es el mismo que sin guardar.

- (#222) Dado el fin de turno del jugador, cuando hay un rival, entonces la IA juega su turno; con la misma semilla y las mismas
  órdenes del jugador el resultado es idéntico, también tras guardar y cargar a mitad (incluida la memoria de la IA).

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
- Perder el primer centro urbano no tiene plazo ni castigo propio (Noe, 30 dic 2026: quitó la cuenta atrás de la capital).
- Con más de dos, quien cae queda fuera (`state.eliminated`, evento `eliminated` y aviso grande, `interfaz.md`): sus tropas desaparecen, sus edificios
  quedan en ruinas y los demás siguen. Si ya no queda **ninguna persona**, la partida acaba y gana, de los equipos sin
  personas, el que más unidades y edificios tiene: rendirse con una máquina aliada en pie es Derrota. Una partida de un solo jugador no acaba nunca.
- Con ganador, la partida queda congelada: `resolve` no cambia nada, `end_turn` se ignora y no se aceptan órdenes
  (`GameSession.is_resolving` se queda activo). La señal `GameSession.game_over(winner)` sale al acabar las
  animaciones del turno (`finish_resolution`), no antes.
- **Rendirse**: `GameSession.surrender()` elimina al jugador al instante, sin resolver (con dos, gana el otro). La IA se rinde sola
  cuando ya no puede ganar (`ia.md`). La pantalla final lo dice.
- **Estadísticas** (`state.stats`, por jugador): `gathered` por tipo, `produced`, `lost`, `killed`. Se cuentan desde los
  eventos del turno (`gathered`, `spawned`, `killed`) y empiezan en 0 (las unidades iniciales no son «producidas»).
  Turnos jugados = `turn - 1`. Se guardan con la partida (`SAVE_VERSION` 7; v6 migra las civilizaciones de #273).
- **Cuánto dura**: entre 100 y 200 turnos (Noe, 30 dic 2026), alrededor de una hora (33 s por turno, estimados: 20 para mirar
  y pensar, 4 por orden y 1 por golpe). Medido con 168 partidas entre máquinas, en varios mapas, normal y difícil: el 88 % acaba entre esos turnos, el 5 %
  antes y el 7 % después; la típica, en el 120. Antes de estos cambios era el 62 %.
  Lo que las alargaba no era la vida de las tropas (con un 35 % más duraban lo mismo) ni la de los edificios, sino que el que ganaba no remataba:
  de 40 a 80 turnos con el rival ya sin ejército. Por eso la IA se rinde si sigue aplastada (`ia.md`). Las eras 3 a 6 cuestan un 30 % menos,
  para llegar a verlas en ese tiempo. Se mide con `tools/audit.gd`, mezclando mapas y dificultades.
- Tests en `tests/test_victory.gd` y `tests/test_surrender.gd`.

## Movimiento por pasos

`TurnResolver._move_phase` mueve juntas a las unidades que actúan a la vez: una tropa al darle una orden, un grupo que anda, o los aldeanos
de todos al cerrar la ronda. Las demás se quedan quietas.

1. **Paso 0**: quien ataca y ya tiene a su objetivo a alcance **apunta su golpe** y no se mueve.
2. Las que andan **planean** su recorrido sobre una copia del estado (`_plan_walks`), por prioridad rotatoria entre bandos.
3. **Pasos 1 a N**: todas avanzan **una casilla a la vez** decidiendo con las posiciones del final del paso anterior, sin que importen los
   ids. Quien ataca se para y apunta en el paso en que su objetivo entra a alcance: llegar con 4 de 4 casillas golpea igual.
   Para disparar cuenta lo que veía su bando al final del paso anterior (`_sight_pos`); un compañero que lo ve basta.
4. **Economía** después de los pasos: cada aldeano hace lo que le dé tiempo con las casillas que ha andado. El ritmo de recolección no
   depende de los pasos (`test_gathering_rhythm_does_not_change_with_steps`).
5. **Casilla llena**: una unidad por casilla al acabar. Quien acaba en una ocupada retrocede por su recorrido hasta la última con hueco. Entre los que
   se mueven a la vez, el bando que va primero rota cada turno.

**Zona de control** (`_in_zoc`): los soldados (no los aldeanos, los exploradores ni los edificios) paran a cualquier enemigo que **entra** en su
casilla o en una vecina. Empezar dentro no impide irse: solo para al entrar en otra casilla de la zona. Quien se para conserva su orden y
sigue el turno siguiente; una tropa parada aún puede pegar. Las unidades propias se atraviesan.

**Perseguir sin trampas**: mientras anda, quien ataca va hacia el objetivo mientras su bando lo ve; si lo pierde, a la última casilla donde se vio, y
si al llegar no está, la orden acaba.

**Plan** (`preview_unit`): la misma fase sobre una copia con solo esa unidad moviéndose y solo con lo que ve su bando: nunca revela posiciones de la
niebla. `zoc_stop` dice dónde la parará un enemigo, y la pantalla lo marca con un rombo naranja con una barra.

El evento `moved` trae una casilla por paso en `path`; `attacked` lleva en `from` la casilla desde la que se apuntó y en `step`, el paso.

## Animación por pasos (parte 2 de #243, hecha)

Implementada en `TurnAnimator` (`src/ui/turn_animator.gd`), solo presentación (no toca el estado):

- **Cada paso dura lo mismo para todas las unidades** (`step_time`: 0,25 s; si el turno tiene muchos pasos se acorta para
  que pasos + acción quepan en `turn_animation` de `data/visual_states.json`). En el instante `k · step_time` cada unidad
  está en la casilla de su paso `k` (la del evento `moved`, que trae una casilla por paso), igual que en la simulación; la que
  ya ha acabado de andar espera en su última casilla. Antes, todas iban a la misma velocidad en píxeles y una diagonal
  (más corta o más larga en pantalla) las desfasaba de los pasos.
- **El golpe sale en su paso**: el evento `attacked` lleva `step` (0 = paso 0; k = tras el paso k) y el golpe (y la flecha
  del arquero) empieza en `k · step_time` y dura lo mismo que la fase de acción. La unidad mira, y la flecha vuela, hacia la
  casilla en que estaba la víctima en ese paso. Sin `step` (eventos antiguos), golpea al acabar de andar.
- **Entre acabar un turno y empezar el siguiente nadie se queda congelado** (Noe, 30 dic 2026). Si se acaba el turno con alguien aún andando
  por la última orden, se espera a que llegue (segundo y medio como mucho; pedirlo otra vez no espera; los golpes no se esperan). Entre lo
  que juega cada equipo y la base de todos se dibuja al menos un fotograma (`GameSession.phase_empty`), y los gestos que se repiten (andar, talar,
  picar) siguen de una fase a otra en vez de volver a empezar (`IsoMapView._gesture_clock`).
- La muerte, el trabajo (talar, minar...) y los efectos siguen saliendo al acabar de andar todos, como antes; el daño se
  aplica a la vez en la fase de golpes; la barra de vida baja cuando se ve llegar cada golpe.
- **Quien muere no acaba su paseo** (Noe, 27 dic 2026): da su golpe, si lo da, y cae en la casilla en la que da o recibe el último,
  y ahí sigue su resto hasta el turno siguiente; si ya lo tenían a tiro al empezar, ni se mueve
  (`TurnAnimator.halt_fallen`). Solo cambia lo que se ve: la simulación sigue resolviendo los golpes después de andar.

## Silueta en el destino

- Lo que se manda mientras mueven otros (en línea) y los viajes de varios turnos se ven como una **silueta semitransparente** que hace lo
  mandado una y otra vez: anda hasta donde acabará y, si llega a su objetivo, pega o dispara (`IsoMapView._loops`, Noe, 27 dic 2026).
- Sale de `TurnResolver.preview_side`: el mismo movimiento por pasos sobre una copia de lo que sabe el jugador. Da también el daño previsto a
  cada enemigo («−16», «Cae»).
- Hasta que le toque a su bando se puede **cambiar de idea** sin coste. Los tesoros se cogen al pasar por ellos (`Treasures.claim`).

## Tropas sin órdenes

- El turno no termina mientras quede alguien propio sin nada que hacer: tropas, exploradores y grupos de aldeanos inactivos.
  El botón de terminar turno se convierte en un aviso naranja («!») y cada pulsación (o `Intro`) selecciona y centra a
  la siguiente, **de una en una** (Noe, 27 dic 2026): la más cercana que no se haya visto, sin repetir hasta verlas todas. Mientras quede algo, debajo del aviso sale otro
  botón con el icono de terminar turno que lo termina de todas formas, sin preguntar (Noe, 29 dic 2026); `Mayús+Intro` hace lo mismo. Lógica en `PendingOrders` (`src/ui/pending_orders.gd`).
- **Aldeanos** (Noe, 30 dic 2026): un grupo parado es una unidad más de la lista y se atiende igual. No lo son los que esperan a
  que pase un peligro para volver a lo suyo ni los que se ponen a salvo.
- Un **centro urbano sin nada en cola** que podría entrenar algo se recuerda una vez por turno, después de las unidades: así no se olvida
  encargar aldeanos. Con «Crear sin parar» no hace falta.
- Para que una unidad quieta a propósito deje de salir: «Defenderse» (`Unit.guard`, `GameSession.defend`), hasta que reciba otra orden.

## Avanzar hasta que pase algo

(Aprobado por Noe, 1 ene 2027: al principio hay turnos en los que no hay nada que decidir.) Cuando no queda nada por ordenar, un botón debajo de
«Terminar turno» (o `Ctrl+Intro`) acaba los turnos solo, uno tras otro y con su animación, y al parar dice el motivo (`SkipAhead`). Se para al empezar un turno si:

- alguien pide órdenes o hay un centro urbano parado: lleva hasta ello, como el «!»;
- te atacan, pierdes algo, hay aldeanos en peligro o a salvo sin trabajar, o se ha anulado una orden;
- se ve a un enemigo o un edificio enemigo que no se había visto desde que se empezó a avanzar: lleva la cámara;
- acaba una obra, una mejora o la cola de un edificio, o cae un enemigo;
- alguien avanza de era o queda fuera, toca elegir gobierno, llega un envío o se recoge una reliquia;
- ya se puede pagar el avance de era, o la población llega al máximo;
- han pasado 10 turnos (`SkipAhead.MOST`), para no dejar recursos sin gastar.

Un aldeano nuevo que va solo a su trabajo no lo para. `Esc`, `Intro`, el mismo botón o un clic en el mapa lo dejan en el turno en curso. También vale en red: solo
acaba los turnos de quien lo pulsa. En tiempo real no existe. Tests: `tests/test_skip_ahead.gd`.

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
  Solo cambia cómo se cuenta: el daño es el mismo.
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
  del turno con todos los combates (`FightLog`, `FightReport`).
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

- Cada orden se manda al darla; el servidor las numera y todos los navegadores las aplican en ese orden.
- Guardar/Cargar de ranuras no se usan en red; la partida se reconstruye desde el servidor (semilla + jugadas) o desde la copia local por sala.
- Criterio: con las mismas jugadas, todos los navegadores tienen la misma suma de control.
