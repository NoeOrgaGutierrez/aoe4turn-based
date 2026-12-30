# Economía: recursos, recolección, depósitos, granjas y población

Los aldeanos trabajan en **grupos de cuatro** que manda el jugador. Recogen comida, madera, oro y piedra y la llevan a un punto de depósito; solo entonces cuenta en las
reservas, que se gastan en aldeanos y edificios. La población limita cuántas unidades se pueden tener.

## Reglas

- Reservas iniciales: 350 de comida y 200 de cada otro recurso (`initial_stocks`, `data/game_config.json`) para que
  la partida arranque con más decisiones económicas. El HUD muestra siempre las
  reservas, el turno y la población actual / máxima.
- Recolectar: el grupo junto al recurso recoge `gather_rate` por cada aldeano en pie y turno (6 de comida, 5 de lo demás: 24 y 20 un
  grupo entero) hasta llenar `carry_capacity` (10 por aldeano, 40 el grupo). El turno que la llena se recoge entero, aunque pase un poco de 10: así las mejoras de recogida
  (+20 %...) se notan siempre. Con la carga llena va solo al punto de depósito, deposita y vuelve al mismo recurso.
- Si llega con movimiento sobrante al recurso o al depósito, actúa en ese mismo turno.
- Si se le manda recolectar otro tipo con carga parcial, primero deposita lo que lleva.
- Al agotarse un recurso, los grupos del jugador siguen solos con el siguiente del mismo tipo a `next_resource_range` (10) casillas o menos, el
  que mejor pille del depósito. Si no lo hay, dejan la carga y piden órdenes: no cruzan el mapa por su cuenta.
- Si a un recurso no le queda casilla libre al lado, el grupo que no cabe va a otro igual cercano.
- Si se agota la comida, buscan una granja propia terminada, accesible y sin nadie; la más cercana (empate por id menor).
- Las reservas solo cambian al depositar.
- No hay textos flotantes en el juego (ni "+N" al recolectar, ni "N Oro" al depositar, ni "-N" de daño, ni "¡Obra terminada!"); la reserva del HUD y las animaciones ya lo muestran. Solo quedan partículas (polvo, astillas, chispas).

## Grupos de aldeanos (`src/sim/hand_work.gd`)

Pedido de Noe (30 dic 2026): «hacer que tengas que manejar a los aldeanos», sin el panel de + y − pero con el desglose, y que salgan «de 4 en
4» para que siempre se cumpla «1 unidad 1 casilla». Sustituye a los aldeanos autónomos, que ahora solo usa la máquina.

- Un grupo es **una unidad** de cuatro figuras (`squad` 4 en `data/units.json`), como una escuadra: cuesta, aguanta, recoge, carga y construye como
  cuatro, ocupa una casilla y cuenta 1 de población. Al perder vida caen figuras y trabaja menos.
- Se empieza con **4 grupos** (`initial_villagers`; Noe, 30 dic 2026: con 2, los primeros turnos eran esperar). Los demás se encargan en el centro urbano (200 de comida, 4 turnos), que puede **repetir** el
  encargo solo y tiene punto de reunión: si es un recurso, los nuevos se ponen a recogerlo.
- El jugador los selecciona y manda (`interfaz.md`): a un recurso, a una granja, a una obra o a una casilla. **La orden dura**: siguen con ella
  hasta que se les da otra, sin repetirla cada turno.
- **Lo interrumpido se retoma** (`Unit.queue`): tras una obra o ponerse a salvo vuelven solos a su recurso o su granja.
- **Construir** pide pocos clics: con grupos seleccionados van esos, el más cercano primero y como mucho los que caben; los demás siguen con lo
  suyo. En un **campamento o un molino**, los que no caben no se quedan atrás (Noe, 30 dic 2026): van al recurso más cercano a la obra de los
  que se dejan en ella, a 10 casillas como mucho (`auto_work_range`) y al que puedan llegar. Quien ya recoge uno de esos sigue con él. Vale
  igual al mandarlos a una obra ya colocada, aunque esté llena, y al encolar (`GameSession._spare_to_resource`). Sin aldeanos seleccionados no se puede elegir qué construir (Noe, 30 dic 2026). Al reparar unas ruinas va el grupo parado más
  cercano y, si todos trabajan, el más cercano.
- **Encolar** (`Mayús`): varias obras seguidas (`GameSession.build_next`) y, detrás, un recurso o una granja. Recoger y cultivar no acaban: lo que
  se encola detrás empieza ya, y si es una obra, después se vuelve.
- Un grupo sin nada que hacer pide órdenes y no deja terminar el turno (`turnos.md`). El que espera a que se vaya un enemigo, no.
- El panel de recursos dice **cuántos grupos trabajan en cada cosa**; no tiene botones de + y −.

## Reparto automático de la máquina (`src/sim/work_split.gd`)

Solo lo usa la IA (`GameState.work_split`), que manda por grupos: dice cuántos quiere en cada recurso y en cada obra (`Building.crew`).

- **Los que faltan se crean solos**: cada centro urbano encarga uno (nunca dos a la vez) y lo paga; al nacer va a lo que más falta. Si ya no hace
  falta, el encargo se anula y se devuelve la comida.
- **Qué sitio eligen**: el recurso conocido al que se llega, con menos pasos andando hasta un depósito que lo acepte (`distance_weight`, 20 por
  paso); después cuenta lo que tarda el grupo en ir (1 por casilla). Lo que hay alrededor del depósito (`around_radius` 5, hasta `around_max` 12)
  solo desempata. Vale igual para todos los recursos.
- **Cuántos en cada recurso**: hasta `per_resource` (1) sin más; cada uno de más cuenta como un paso más de distancia (`crowd_weight`, 20). Así se
  reparten por un bosque, pero en una mina suelta junto al centro urbano se quedan los que quepan (uno por casilla de alrededor).
- **Las granjas, antes que otra comida**: mientras haya una granja libre, los de comida van a ella.
- Al acabar un depósito, quienes lo han construido se quedan en lo que tenga más cerca, si hacen falta en ese recurso.
- Al acabar cada turno, hasta `moves_per_turn` (2) por recurso se pasan a un sitio mejor si gana `move_gain` (40: dos pasos por viaje).
- **Peligro**: no van a un sitio con un enemigo a la vista a `danger_radius` (6), ni si el viaje pasa cerca de él; si aparece uno, se van a otro.
- Si cerca no queda sitio, van al más cercano a un depósito de los que se han **descubierto**, por lejos que esté. En la base de un enemigo que
  conocen (`EnemyBase`: a 14 casillas de su centro urbano o a 6 de otro edificio, y más cerca de él que de uno propio), solo si hay un depósito
  propio a `around_radius` (5). No es una regla: no se ve ni limita dónde construir. Si no se conoce ninguno, ayudan en otro recurso.

## Aldeanos en peligro (`src/sim/flee.gd`)

- Los aldeanos del jugador **no huyen solos** (Noe, 30 dic 2026; sustituye a lo del 27 dic): con un enemigo al lado, o si les pegan, siguen con lo
  que se les mandó hasta que el jugador los mueve o da «Poner a salvo».
- **Peligro** es una tropa enemiga a la vista a `danger_radius` (6; si dispara más lejos, su alcance + 1) o una torre enemiga conocida a tiro. Al
  empezar el turno, las novedades dicen cuántos grupos están así («En peligro 2», `HandWork.in_danger`); un clic lleva a ellos.
- Quien termina una obra o sale del centro urbano no va a un trabajo con peligro: **espera**, sin pedir órdenes, y vuelve cuando el enemigo se
  va. El panel dice cuántos esperan.
- **La máquina** aparta a los suyos al acabar el turno, viendo lo mismo que vería un jugador; también a quien acaba de recibir un golpe de alguien a
  quien no ve. Dejan lo que hacen (también las obras) y corren a su paso, 4 casillas, a la que más los aleja de los enemigos, hasta `flee_margin`
  (4) de sobra, y mejor cuanto más cerca de un centro urbano propio sin enemigos. Conservan la carga; acorralados, se quedan quietos.
  Mientras dura el peligro trabajan en otro sitio seguro. «Poner a salvo» manda sobre la huida.

## Ponerse a salvo (`src/sim/refuge.gd`)

- El centro urbano (`shelters` en `data/buildings.json`) tiene el botón **Poner a salvo**: todos los aldeanos del jugador, también
  los que construyen, dejan lo que hacen y van al centro urbano en pie más cercano. Los que nacen con el aviso dado van también.
- Entran al acabar el turno en que llegan a la puerta, **después de los golpes**: por el camino y en la puerta aún les pueden pegar.
  Si llevaban carga, la dejan. No hay límite de sitio.
- Dentro (`Building.inside`) no están en el mapa: ni trabajan, ni dan visión, ni les pueden atacar. Cuentan en la población y no se
  encargan otros en su lugar. No añaden defensa al edificio ni se curan.
- El mismo botón pasa a **Volver al trabajo**: los de camino vuelven ya; los de dentro salen al resolver el turno y se ponen en
  marcha en él, cada uno a lo que hacía.
- Si el centro urbano cae, salen vivos junto a las ruinas y van a otro; si no queda ninguno, se acaba el aviso.
- Con el aviso dado no se pueden colocar obras.

## Depósitos (`accepts` en `data/buildings.json`)

| Edificio | Acepta |
|---|---|
| Centro urbano | comida, madera, oro, piedra |
| Campamento maderero (`lumber_camp`) | madera |
| Molino (`mill`) | comida |
| Campamento minero (`mining_camp`) | oro y piedra |

- El aldeano lleva la carga al depósito **terminado** que acepte ese recurso y esté más cerca por ruta (empate con
  criterio determinista fijo). Si no hay ninguno accesible, conserva la carga y reintenta.
- Un depósito nuevo es solo cuestión de datos (otra lista `accepts`).

## Granjas

- Edificio de 3×3 (`farm`), 200 de madera, esfuerzo 8 (2 turnos de un grupo). Se construye como cualquier edificio y en cualquier zona
  válida, sin necesidad de molino cerca. Es transitable.
- Admite **un grupo** (`workers` 1), que se reparte por sus casillas (Noe, 30 dic 2026: «vale, esta bien si»). Rinde como cuatro
  aldeanos: `food_rate` (5) por cada uno, 20 de comida por turno, que lleva al depósito de comida más cercano.
- Con varios grupos seleccionados, el clic derecho en una granja manda allí al más cercano y a los demás, a otras granjas propias libres.
- No se agota. Sin trabajador no produce; una granja en obra no admite trabajadores.
- Al terminar la obra, el constructor (de id menor) empieza a cultivarla solo; los demás vuelven a lo suyo (#201).

## Población

- Población actual = unidades vivas + las que están en cola (un grupo de aldeanos, 1). Máxima = suma de `population` de los
  edificios terminados (centro urbano 10, casa 5), con tope absoluto `population_cap` (100).
- Con la población llena, producir se rechaza sin cobrar y el botón se muestra desactivado con el motivo.
- **La casa que se acaba este turno ya cuenta para encargar** (Noe, 30 dic 2026): si un grupo la está haciendo y se termina al cerrar el
  turno, contando el camino (`Population.maximum` con `soon`), se puede encargar sin esperar. La barra lo enseña: `10/10 +5`. Vale
  para todos los edificios que dan población y para las máquinas.
- La unidad encargada así no sale mientras no quepa (`needs_room` en su encargo): si la casa no llega a terminarse, espera acabada en
  la cola, sin perder nada, y sale cuando haya población. Se puede cancelar y devuelve el coste. Lo encargado con sitio sale siempre,
  aunque después se pierdan casas.

## Caza y rutas comerciales (#273, parte 2)

- El efecto `hunt_bounty` entrega oro cuando se agota por completo un recurso de fauna del tipo indicado. Rus
  obtiene 60 al agotar un bisonte y 15 al agotar un ciervo, y ese oro sube su recolección de comida por niveles.
- Al terminar el turno se cobran los ingresos propios (`CivIncome`): cabaña de caza (rus), funcionario (chinos) y
  ovoo (mongoles). Reglas y números en `civilizaciones.md`.
- El efecto `trade_route` activa rutas automáticas entre un centro urbano y cada depósito propio terminado que tenga
  un camino transitable de al menos 12 casillas. Por ruta y turno se obtiene 1 de oro por aldeano vivo, hasta 10
  aldeanos; no hace falta asignar órdenes ni se crea una unidad comerciante. Sin ruta válida no hay ingreso.

## Criterios de aceptación (#273, parte 2)

- Dado un bisonte agotado por Rus, entonces se reciben 60 de oro una sola vez y suben 60 los puntos de caza.
- Dada una ruta española válida con 12 aldeanos, entonces da 10 de oro en el turno; dos rutas válidas dan el ingreso
  de cada ruta, mientras que una distancia menor o un camino bloqueado no da oro.

## Criterios de aceptación

- Dado un grupo con 40 de madera junto a un campamento maderero, cuando se resuelve el turno, entonces las
  reservas de madera suben 40 y el grupo vuelve al árbol.
- Dado un aldeano con oro, entonces nunca deposita en un molino o en un campamento maderero.
- Dada una granja con un grupo, cuando pasan 5 turnos, entonces ha producido 100 de comida.
- Dada la población al máximo, cuando se encarga un aldeano, entonces se rechaza y no se descuenta comida.
- Dada la población al máximo y una casa que un grupo termina este turno, cuando se encarga una tropa, entonces entra en la cola; si
  a la casa le falta más de un turno o nadie la construye, se rechaza.
- Dada una tropa encargada así, cuando la casa se cancela, entonces la tropa no sale hasta que haya población.
- Dado un aldeano que agota la comida, cuando deposita su carga, entonces empieza a cultivar en la granja libre
  más cercana; si todas están ocupadas o inaccesibles, queda inactivo.
- Dado un grupo que recoge oro, cuando se le manda una casa, entonces la hace y vuelve solo a la misma mina.
- Dado un grupo con tres casas encoladas, entonces las hace una detrás de otra y vuelve a su trabajo.
- Dado un grupo que trabaja, cuando se acerca una tropa enemiga, entonces se aparta, espera sin pedir órdenes y vuelve al mismo sitio al irse.
- Dada una partida guardada con aldeanos sueltos (versión 9), cuando se carga, entonces se juntan de cuatro en cuatro y los manda el jugador.

Tests en `tests/test_hand_work.gd`, `tests/test_flee.gd` y `tests/test_refuge.gd`; los del reparto de la máquina, en `tests/test_work_split.gd`.

## Decisiones

- Elegido por Claude, a confirmar por Noe: 200 de comida y 4 turnos por grupo, la granja a 200 de madera, que cada grupo
  cuente 1 de población y que vuelvan solos a lo que hacían.
